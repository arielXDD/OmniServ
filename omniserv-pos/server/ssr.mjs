// Servidor SSR de la ficha pública del negocio (PWA.6, C5). Sin dependencias: solo Node 20+.
//
//   GET /ficha/:slug   → HTML renderizado con Svelte en el servidor + datos para hidratar
//   GET /assets/*      → JS y CSS compilados (dist/assets) para hidratar la ficha
//   GET /salud         → "ok" (para el balanceador o docker)
//
// Lee el sitio publicado de la API (`GET /api/v1/public/sites/:slug`) y lo pinta con el mismo
// componente que luego hidrata el navegador (src/ssr/FichaNegocio.svelte).
//
// Uso (después de `pnpm build && pnpm build:ssr`):
//   API_URL=https://api.tudominio.com PWA_URL=https://usuario.github.io/OmniServ/ node server/ssr.mjs
//
// Variables:
//   API_URL  origen de la API (sin /api/v1). Por defecto http://localhost:8080
//   PWA_URL  URL pública de la PWA del punto de venta (enlace "Abre tu punto de venta")
//   PORT     puerto (por defecto 8090)
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import { join, normalize, extname } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RAIZ = fileURLToPath(new URL('..', import.meta.url));
const DIST = join(RAIZ, 'dist');
const SSR = join(RAIZ, 'dist-ssr', 'entry-server.js');
const API_URL = String(process.env.API_URL || 'http://localhost:8080').replace(/\/+$/, '');
const PWA_URL = String(process.env.PWA_URL || '/');
const PORT = Number(process.env.PORT || 8090);
const SLUG = /^[a-z0-9](?:[a-z0-9-]{0,62}[a-z0-9])?$/;

if (!existsSync(SSR)) {
  console.error('Falta dist-ssr/entry-server.js: corre primero `pnpm build && pnpm build:ssr`.');
  process.exit(1);
}
const { renderFicha } = await import(pathToFileURL(SSR).href);

// Archivos del cliente de la ficha según el manifiesto de Vite (build.manifest).
const manifiesto = JSON.parse(await readFile(join(DIST, '.vite', 'manifest.json'), 'utf8'));
const entrada = manifiesto['src/ssr/entry-client.ts'];
if (!entrada) {
  console.error('El manifiesto de Vite no tiene src/ssr/entry-client.ts: revisa vite.config.ts.');
  process.exit(1);
}
const cssDe = (clave, vistos = new Set()) => {
  const e = manifiesto[clave];
  if (!e || vistos.has(clave)) return [];
  vistos.add(clave);
  return [...(e.css || []), ...(e.imports || []).flatMap((i) => cssDe(i, vistos))];
};
const JS = '/' + entrada.file;
const CSS = [...new Set(cssDe('src/ssr/entry-client.ts'))].map((f) => '/' + f);

const TIPOS = { '.js': 'text/javascript', '.css': 'text/css', '.png': 'image/png', '.svg': 'image/svg+xml', '.woff2': 'font/woff2' };

const escapar = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
// JSON dentro de <script>: sin "</" para que nadie cierre la etiqueta desde los datos.
// (Se arma con fromCharCode para no escribir barras invertidas ni separadores de línea aquí.)
const BS = String.fromCharCode(92);
const LS = String.fromCharCode(0x2028);
const PS = String.fromCharCode(0x2029);
const jsonSeguro = (v) =>
  JSON.stringify(v)
    .split('<').join(BS + 'u003c')
    .split(LS).join(BS + 'u2028')
    .split(PS).join(BS + 'u2029');

function pagina({ titulo, descripcion, head, body, ficha }) {
  return `<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>${escapar(titulo)}</title>
<meta name="description" content="${escapar(descripcion)}" />
<meta property="og:title" content="${escapar(titulo)}" />
<meta property="og:description" content="${escapar(descripcion)}" />
<link rel="preconnect" href="https://fonts.googleapis.com" />
<link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400..800&display=swap" rel="stylesheet" />
${CSS.map((h) => `<link rel="stylesheet" href="${h}" />`).join('\n')}
<style>body{margin:0;background:#faf9f6}</style>
${head}
</head>
<body>
<div id="ficha">${body}</div>
<script type="application/json" id="ficha-datos">${jsonSeguro(ficha)}</script>
<script type="module" src="${JS}"></script>
</body>
</html>`;
}

function enviar(res, estado, cuerpo, tipo = 'text/html; charset=utf-8', extra = {}) {
  res.writeHead(estado, {
    'Content-Type': tipo,
    'X-Content-Type-Options': 'nosniff',
    'Referrer-Policy': 'strict-origin-when-cross-origin',
    ...extra,
  });
  res.end(cuerpo);
}

async function servirFicha(res, slug) {
  if (!SLUG.test(slug)) return enviar(res, 404, '<h1>Negocio no encontrado</h1>');
  let datos;
  try {
    const r = await fetch(`${API_URL}/api/v1/public/sites/${slug}`, { headers: { Accept: 'application/json' } });
    if (r.status === 404) return enviar(res, 404, '<h1>Este negocio no tiene sitio publicado</h1>');
    if (!r.ok) throw new Error('API ' + r.status);
    datos = await r.json();
  } catch (err) {
    console.error('ficha', slug, err);
    return enviar(res, 502, '<h1>No se pudo leer el negocio. Intenta en un momento.</h1>');
  }
  const ficha = {
    slug,
    apiBase: `${API_URL}/api/v1`,
    posUrl: PWA_URL,
    publicado: datos.published_at || '',
    page: datos.page && Array.isArray(datos.page.blocks) ? datos.page : { blocks: [] },
  };
  const { head, body } = renderFicha(ficha);
  const portada = ficha.page.blocks.find((b) => b.type === 'hero')?.data || {};
  const titulo = slug.split('-').map((p) => p[0].toUpperCase() + p.slice(1)).join(' ');
  enviar(res, 200, pagina({ titulo, descripcion: portada.title || portada.text || titulo, head, body, ficha }), undefined, {
    'Cache-Control': 'public, max-age=60',
  });
}

async function servirArchivo(res, ruta) {
  const seguro = normalize(ruta).replace(/^([/\\])+/, '');
  if (!seguro.startsWith('assets') || seguro.includes('..')) return enviar(res, 404, 'No encontrado', 'text/plain');
  try {
    const datos = await readFile(join(DIST, seguro));
    enviar(res, 200, datos, TIPOS[extname(seguro)] || 'application/octet-stream', {
      'Cache-Control': 'public, max-age=31536000, immutable',
    });
  } catch {
    enviar(res, 404, 'No encontrado', 'text/plain');
  }
}

const servidor = createServer(async (req, res) => {
  try {
    const url = new URL(req.url || '/', 'http://localhost');
    if (req.method !== 'GET' && req.method !== 'HEAD') return enviar(res, 405, 'Método no permitido', 'text/plain');
    if (url.pathname === '/salud') return enviar(res, 200, 'ok', 'text/plain');
    const m = url.pathname.match(/^\/ficha\/([^/]+)\/?$/);
    if (m) return await servirFicha(res, decodeURIComponent(m[1]).toLowerCase());
    if (url.pathname.startsWith('/assets/')) return await servirArchivo(res, url.pathname);
    enviar(res, 404, '<h1>No encontrado</h1><p>Usa /ficha/&lt;negocio&gt;</p>');
  } catch (err) {
    console.error(err);
    enviar(res, 500, 'Error interno', 'text/plain');
  }
});

servidor.listen(PORT, () => {
  console.log(`Ficha SSR en http://localhost:${PORT}/ficha/<negocio> (API: ${API_URL})`);
});
