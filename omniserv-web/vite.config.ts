import { defineConfig, type Connect, type Plugin } from 'vite';
import { svelte } from '@sveltejs/vite-plugin-svelte';
import { createReadStream, statSync } from 'node:fs';
import { basename, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

// D.28: en la PC (pnpm dev y pnpm preview) /descargas/* sale de ../descargas, como lo hace Caddy
// en producción (Caddyfile, bloque WEB_DOMAIN). No entra en el build: producción no cambia.
const DESCARGAS = resolve(fileURLToPath(new URL('.', import.meta.url)), '../descargas');
const tipos: Record<string, string> = { '.exe': 'application/vnd.microsoft.portable-executable', '.apk': 'application/vnd.android.package-archive' };

function descargas(): Plugin {
  const servir: Connect.NextHandleFunction = (req, res, next) => {
    const url = decodeURIComponent((req.url || '').split('?')[0]);
    if (!url.startsWith('/descargas/')) return next();
    const ruta = resolve(DESCARGAS, '.' + url.slice('/descargas'.length));
    // Solo archivos dentro de descargas/ (nada de ../).
    if (!ruta.startsWith(DESCARGAS + sep)) { res.statusCode = 403; return res.end(); }
    let tam = 0;
    try { const st = statSync(ruta); if (!st.isFile()) throw new Error(); tam = st.size; } catch { res.statusCode = 404; return res.end('No existe'); }
    const ext = ruta.slice(ruta.lastIndexOf('.')).toLowerCase();
    res.setHeader('Content-Type', tipos[ext] || 'application/octet-stream');
    res.setHeader('Content-Length', String(tam));
    res.setHeader('Content-Disposition', `attachment; filename="${basename(ruta)}"`);
    createReadStream(ruta).pipe(res);
  };
  return {
    name: 'omniserv-descargas',
    configureServer: (s) => { s.middlewares.use(servir); },
    configurePreviewServer: (s) => { s.middlewares.use(servir); },
  };
}

export default defineConfig({
  plugins: [svelte(), descargas()],
  // Config de PostCSS vacía: evita que Vite use un postcss/tailwind.config.js de carpetas superiores.
  css: { postcss: {} },
  server: {
    port: 5173,
    proxy: {
      '/api': {
        target: 'http://localhost:8080',
        changeOrigin: true,
      },
    },
  },
  // Modo presentación (D.30, demo.ps1 -Presentacion): `vite preview` sirve la web compilada con
  // el POS en /negocio/, /api y /descargas en una sola dirección, como Caddy en producción.
  // Así funciona igual en localhost, en la red local y por el túnel HTTPS del celular.
  preview: {
    port: 5173,
    strictPort: true,
    allowedHosts: ['.trycloudflare.com'],
    proxy: {
      '/api': {
        target: 'http://localhost:8080',
        changeOrigin: true,
        // La API de desarrollo acepta "Mi cuenta" solo desde localhost (contra CSRF). Una petición
        // que viene de esta misma página por la red local o el túnel se presenta como local; una
        // de otro sitio conserva su Origin y la API la rechaza.
        configure: (proxy) => {
          proxy.on('proxyReq', (pr, req) => {
            const origin = req.headers.origin;
            const host = req.headers['x-forwarded-host'] || req.headers.host;
            if (origin && host && (origin === `https://${host}` || origin === `http://${host}`)) {
              pr.setHeader('origin', 'http://localhost:5173');
            }
          });
        },
      },
    },
  },
});
