// Después de `vite build`: genera dist/sw.js, el service worker del POS instalable (D.19).
// Guarda al instalar la página, todo /assets (JS y CSS con hash), el manifest y los íconos,
// así la PWA abre sin internet. La versión es el hash de esos archivos:
// cada build distinto instala una caché nueva y borra la anterior.
// Mismo esquema que omniserv-web/scripts/sw.mjs.
//
// Uso: node scripts/sw.mjs [carpeta]   (por defecto dist/). La ruta base (/ en producción,
// /negocio/ en el modo presentación, D.30) se lee del index.html compilado.
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, relative, resolve } from 'node:path';
import { createHash } from 'node:crypto';
import { fileURLToPath } from 'node:url';

const dist = process.argv[2] ? resolve(process.argv[2]) : fileURLToPath(new URL('../dist/', import.meta.url));
const base = readFileSync(join(dist, 'index.html'), 'utf8').match(/src="([^"]*?)assets\//)?.[1] ?? '/';
const SUELTOS = ['index.html', 'manifest.webmanifest', 'favicon-64.png', 'apple-touch-icon.png'];

function archivos(dir) {
  return readdirSync(dir, { withFileTypes: true }).flatMap((e) =>
    e.isDirectory() ? archivos(join(dir, e.name)) : [join(dir, e.name)],
  );
}

const relativos = archivos(dist)
  .map((f) => relative(dist, f).replace(/\\/g, '/'))
  .filter((u) => u.startsWith('assets/') || u.startsWith('icons/') || SUELTOS.includes(u))
  .sort();
const precache = relativos.map((u) => base + u);

const hash = createHash('sha256');
for (const u of relativos) hash.update(base + u).update(readFileSync(join(dist, u)));
const version = hash.digest('hex').slice(0, 12);

writeFileSync(join(dist, 'sw.js'), swSource({ prefijo: 'omniserv-pos', version, precache, base }));
console.log(`Service worker listo: ${precache.length} archivos en ${base}, versión ${version}`);

export function swSource({ prefijo, version, precache, base = '/' }) {
  return `// Generado por scripts/sw.mjs: no editar a mano.
const CACHE = '${prefijo}-${version}';
const RUNTIME = '${prefijo}-runtime';
const PRECACHE = ${JSON.stringify(precache)};
const BASE = '${base}';
const FUENTES = ['https://fonts.googleapis.com', 'https://fonts.gstatic.com'];

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(PRECACHE)).then(() => self.skipWaiting()));
});

self.addEventListener('activate', (e) => {
  e.waitUntil(
    caches.keys()
      .then((ks) => Promise.all(ks.filter((k) => k.startsWith('${prefijo}-') && k !== CACHE && k !== RUNTIME).map((k) => caches.delete(k))))
      .then(() => self.clients.claim()),
  );
});

// Primero la caché; si no está, la red y se guarda para la próxima vez.
async function cacheFirst(req) {
  const hit = await caches.match(req);
  if (hit) return hit;
  const res = await fetch(req);
  if (res.ok) (await caches.open(RUNTIME)).put(req, res.clone());
  return res;
}

// Responde con lo guardado (si hay) y actualiza en segundo plano.
async function staleWhileRevalidate(req) {
  const cache = await caches.open(RUNTIME);
  const hit = await cache.match(req);
  const red = fetch(req).then((res) => { if (res.ok) cache.put(req, res.clone()); return res; });
  if (hit) { red.catch(() => {}); return hit; }
  return red;
}

self.addEventListener('fetch', (e) => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (FUENTES.includes(url.origin)) { e.respondWith(staleWhileRevalidate(req)); return; }
  if (url.origin !== self.location.origin) return;
  // La API nunca se guarda: datos y sesión siempre de la red.
  if (url.pathname.startsWith('/api/') || url.pathname === '/health') return;
  if (req.mode === 'navigate') {
    // Páginas: primero la red (siempre la versión publicada); sin red, la página guardada.
    e.respondWith(fetch(req).catch(async () => (await caches.match(req, { ignoreSearch: true })) || caches.match(BASE + 'index.html')));
    return;
  }
  if (url.pathname.startsWith(BASE + 'assets/')) { e.respondWith(cacheFirst(req)); return; }
  e.respondWith(staleWhileRevalidate(req));
});
`;
}
