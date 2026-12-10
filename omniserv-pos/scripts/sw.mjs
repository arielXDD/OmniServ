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

/** Genera dist/sw.js a partir del build (se exporta aparte de swSource para las pruebas). */
export function generar(carpeta) {
  const dist = carpeta ? resolve(carpeta) : fileURLToPath(new URL('../dist/', import.meta.url));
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
}

// Solo al ejecutarlo (`node scripts/sw.mjs`), no al importarlo desde test/pwa.test.mjs.
if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) generar(process.argv[2]);

export function swSource({ prefijo, version, precache, base = '/' }) {
  return `// Generado por scripts/sw.mjs: no editar a mano.
const CACHE = '${prefijo}-${version}';
const RUNTIME = '${prefijo}-runtime';
// Datos de la API (PWA.3, C4): caché aparte, se borra al cerrar sesión.
const DATOS = '${prefijo}-datos';
const PRECACHE = ${JSON.stringify(precache)};
const BASE = '${base}';
const FUENTES = ['https://fonts.googleapis.com', 'https://fonts.gstatic.com'];

self.addEventListener('install', (e) => {
  // Sin skipWaiting: la versión nueva espera a que la persona toque "Actualizar" (PWA.4, C9),
  // así no cambia la app a media venta.
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(PRECACHE)));
});

self.addEventListener('activate', (e) => {
  e.waitUntil(
    caches.keys()
      .then((ks) => Promise.all(ks.filter((k) => k.startsWith('${prefijo}-') && k !== CACHE && k !== RUNTIME && k !== DATOS).map((k) => caches.delete(k))))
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

// Datos (PWA.3, C4): primero la red, para ver siempre lo último; si no hay red (o tarda más
// de 4 s), la última respuesta guardada. Solo lecturas del negocio; nunca sesión ni pagos.
const DATOS_API = ['/sync/catalog', '/tenant', '/appointments', '/customers', '/inventory'];
const esDato = (ruta) => {
  const r = ruta.slice(ruta.indexOf('/api/v1') + 7);
  return DATOS_API.includes(r) || (r.startsWith('/public/sites/') && !r.slice(14).includes('/'));
};

async function networkFirst(req) {
  const cache = await caches.open(DATOS);
  try {
    const res = await Promise.race([
      fetch(req),
      new Promise((_, rej) => setTimeout(() => rej(new Error('lenta')), 4000)),
    ]);
    if (res.ok) cache.put(req, res.clone());
    return res;
  } catch (err) {
    const hit = await cache.match(req);
    if (hit) return hit;
    throw err;
  }
}

self.addEventListener('message', (e) => {
  if (e.data && e.data.type === 'BORRAR_DATOS') e.waitUntil(caches.delete(DATOS));
  if (e.data && e.data.type === 'SKIP_WAITING') self.skipWaiting();
});

// Responde con lo guardado (si hay) y actualiza en segundo plano.
async function staleWhileRevalidate(req) {
  const cache = await caches.open(RUNTIME);
  const hit = await cache.match(req);
  const red = fetch(req).then((res) => { if (res.ok) cache.put(req, res.clone()); return res; });
  if (hit) { red.catch(() => {}); return hit; }
  return red;
}

// ── Background Sync (PWA.2, C8) ─────────────────────────────────────────────
// Envía la cola de ventas sin internet aunque la página esté cerrada. Lee la misma base
// IndexedDB que src/lib/idb.ts (nombre, versión y almacenes deben coincidir). Sin duplicados:
// cada venta conserva su event_id y el servidor responde "duplicates" si ya la tenía.
const SYNC_TAG = 'omniserv-outbox';
const MAX_BATCH = 500;

function abrirDB() {
  return new Promise((resolve, reject) => {
    const req = indexedDB.open('omniserv-pwa', 1);
    req.onupgradeneeded = () => {
      const db = req.result;
      if (!db.objectStoreNames.contains('outbox')) db.createObjectStore('outbox', { keyPath: 'id' });
      if (!db.objectStoreNames.contains('kv')) db.createObjectStore('kv');
    };
    req.onsuccess = () => resolve(req.result);
    req.onerror = () => reject(req.error);
  });
}

function op(db, almacen, modo, fn) {
  return new Promise((resolve, reject) => {
    const tx = db.transaction(almacen, modo);
    const req = fn(tx.objectStore(almacen));
    tx.oncomplete = () => resolve(req.result);
    tx.onerror = () => reject(tx.error);
  });
}

async function sha256Hex(texto) {
  const d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(texto));
  return Array.from(new Uint8Array(d), (b) => b.toString(16).padStart(2, '0')).join('');
}

async function avisarClientes(msg) {
  const clientes = await self.clients.matchAll({ includeUncontrolled: true, type: 'window' });
  for (const c of clientes) c.postMessage(msg);
}

async function enviarCola() {
  const db = await abrirDB();
  const cola = (await op(db, 'outbox', 'readonly', (s) => s.getAll())).sort((a, b) => a.createdAt.localeCompare(b.createdAt));
  if (cola.length === 0) return;
  const api = await op(db, 'kv', 'readonly', (s) => s.get('api_base'));
  const token = await op(db, 'kv', 'readonly', (s) => s.get('access_token'));
  // Sin sesión guardada no se puede enviar: la página lo hará al iniciar sesión.
  if (!api || !token) return;
  const lote = cola.slice(0, MAX_BATCH);
  const idDe = (q) => (q.payload && q.payload.event_id) || q.id;
  const events = await Promise.all(lote.map(async (q) => ({
    event_id: idDe(q),
    event_type: q.eventType,
    payload: q.payload,
    payload_hash: await sha256Hex(JSON.stringify(q.payload)),
    client_time: q.createdAt,
  })));
  const res = await fetch(api + '/sync/batch', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
    body: JSON.stringify({ events }),
  });
  // Token vencido o terminal sin vincular: no se reintenta en segundo plano; la página
  // renueva la sesión y envía la cola al abrirse.
  if (res.status === 401 || res.status === 403) return;
  // Sin respuesta útil (5xx): se lanza para que el navegador reintente más tarde.
  if (!res.ok) throw new Error('sync ' + res.status);
  const data = await res.json();
  const reintentar = new Set((data.rejected_items || []).filter((r) => String(r.reason).startsWith('error interno')).map((r) => r.event_id));
  for (const q of lote) {
    const id = idDe(q);
    if (!reintentar.has(id)) await op(db, 'outbox', 'readwrite', (s) => s.delete(q.id));
  }
  await avisarClientes({ type: 'COLA_ENVIADA', aplicadas: data.applied || 0, duplicadas: data.duplicates || 0, rechazadas: data.rejected || 0 });
  if (cola.length > MAX_BATCH) throw new Error('quedan ventas por enviar');
}

// ── Notificaciones push (PWA.7, C10) ────────────────────────────────────────
// La API manda { title, body, url, tag } cifrado; aquí se muestra con el ícono de la app.
self.addEventListener('push', (e) => {
  let d = {};
  try { d = e.data ? e.data.json() : {}; } catch { d = { body: e.data ? e.data.text() : '' }; }
  const titulo = d.title || 'OmniServ';
  e.waitUntil(self.registration.showNotification(titulo, {
    body: d.body || 'Tienes un aviso nuevo en tu punto de venta.',
    icon: BASE + 'icons/icon-192.png',
    badge: BASE + 'icons/icon-192.png',
    tag: d.tag || 'omniserv',
    lang: 'es',
    data: { url: d.url || BASE },
  }));
});

// Al tocar la notificación: enfoca la app si ya está abierta; si no, la abre.
self.addEventListener('notificationclick', (e) => {
  e.notification.close();
  const destino = new URL((e.notification.data && e.notification.data.url) || BASE, self.location.origin).href;
  e.waitUntil((async () => {
    const ventanas = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    const abierta = ventanas.find((w) => w.url.startsWith(self.registration.scope));
    if (abierta) return abierta.focus();
    return self.clients.openWindow(destino);
  })());
});

self.addEventListener('sync', (e) => {
  if (e.tag === SYNC_TAG) e.waitUntil(enviarCola());
});

self.addEventListener('fetch', (e) => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (FUENTES.includes(url.origin)) { e.respondWith(staleWhileRevalidate(req)); return; }
  // La API puede estar en otro origen (GitHub Pages + servidor): se reconoce por la ruta.
  if (url.pathname.includes('/api/v1/')) {
    if (esDato(url.pathname)) e.respondWith(networkFirst(req));
    // El resto (sesión, cobros, reportes) siempre de la red, sin guardar.
    return;
  }
  if (url.origin !== self.location.origin) return;
  if (url.pathname === '/health') return;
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
