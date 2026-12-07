// Pruebas automáticas de la PWA (PWA.8): manifest instalable, splash sin salto de color y
// comportamiento del service worker generado. Sin dependencias: `pnpm test` (node --test).
//
// El service worker se ejecuta en un sandbox (node:vm) con `self`, `caches` y `clients`
// falsos, y se le disparan los eventos como lo haría el navegador.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';
import { swSource } from '../scripts/sw.mjs';

const leer = (ruta) => readFileSync(new URL(`../${ruta}`, import.meta.url), 'utf8');
const manifest = JSON.parse(leer('public/manifest.webmanifest'));

// ── C1/C2: manifest e instalación ───────────────────────────────────────────

test('manifest instalable: standalone, rutas relativas y nombre', () => {
  assert.equal(manifest.display, 'standalone');
  assert.ok(manifest.name && manifest.short_name, 'faltan name/short_name');
  assert.equal(manifest.lang, 'es');
  // Rutas relativas: la misma build sirve en / y en /<repo>/ (GitHub Pages).
  for (const campo of ['start_url', 'scope', 'id']) {
    assert.ok(!manifest[campo].startsWith('/'), `${campo} debe ser relativo`);
  }
});

test('manifest con íconos 192 y 512 (normales y maskable)', () => {
  const tiene = (tam, uso) => manifest.icons.some((i) => i.sizes === tam && i.purpose === uso);
  for (const tam of ['192x192', '512x512']) {
    assert.ok(tiene(tam, 'any'), `falta ícono ${tam} any`);
    assert.ok(tiene(tam, 'maskable'), `falta ícono ${tam} maskable`);
  }
  for (const i of manifest.icons) {
    assert.ok(!i.src.startsWith('/'), `ícono con ruta absoluta: ${i.src}`);
    readFileSync(new URL(`../public/${i.src}`, import.meta.url)); // existe
  }
});

test('splash: background_color del manifest = --bg-main de la app (sin destello)', () => {
  const css = leer('src/lib/app.css');
  const bg = css.match(/--bg-main:\s*(#[0-9a-fA-F]{3,8})/)?.[1];
  assert.ok(bg, 'no se encontró --bg-main');
  assert.equal(manifest.background_color.toLowerCase(), bg.toLowerCase());
  assert.match(leer('src/lib/Splash.svelte'), /--bg-main/);
});

test('index.html enlaza el manifest y trae metadatos de iOS', () => {
  const html = leer('index.html');
  assert.match(html, /<link rel="manifest" href="[^"]*manifest\.webmanifest"/);
  assert.match(html, /name="theme-color" content="#0f172a"/);
  assert.equal(manifest.theme_color, '#0f172a');
  assert.match(html, /apple-touch-icon/);
  assert.match(html, /apple-mobile-web-app-capable/);
});

// ── Service worker en sandbox ───────────────────────────────────────────────

function cargarSW({ base = '/OmniServ/' } = {}) {
  const oyentes = {};
  const llamadas = { skipWaiting: 0, borradas: [], precache: null, notificaciones: [], abiertas: [] };
  const self = {
    location: { origin: 'https://usuario.github.io' },
    registration: {
      scope: `https://usuario.github.io${base}`,
      showNotification: async (titulo, opciones) => { llamadas.notificaciones.push({ titulo, opciones }); },
    },
    clients: {
      matchAll: async () => [],
      openWindow: async (url) => { llamadas.abiertas.push(url); },
      claim: async () => {},
    },
    addEventListener: (tipo, fn) => { oyentes[tipo] = fn; },
    skipWaiting: () => { llamadas.skipWaiting++; return Promise.resolve(); },
  };
  const caches = {
    open: async () => ({ addAll: async (lista) => { llamadas.precache = lista; } }),
    keys: async () => [],
    delete: async (nombre) => { llamadas.borradas.push(nombre); return true; },
    match: async () => undefined,
  };
  const codigo = swSource({ prefijo: 'omniserv-pos', version: 'prueba', precache: [`${base}index.html`, `${base}assets/a.js`], base });
  vm.runInNewContext(codigo, { self, caches, URL, Response, fetch: async () => new Response('') , setTimeout, console });
  /** Dispara un evento y espera lo que el SW pase a waitUntil. */
  async function disparar(tipo, extra = {}) {
    const esperas = [];
    const e = { waitUntil: (p) => esperas.push(p), respondWith: (p) => esperas.push(p), ...extra };
    oyentes[tipo](e);
    await Promise.all(esperas);
    return e;
  }
  return { oyentes, llamadas, disparar, codigo };
}

test('SW: registra install, activate, fetch, message, sync, push y notificationclick', () => {
  const { oyentes } = cargarSW();
  for (const tipo of ['install', 'activate', 'fetch', 'message', 'sync', 'push', 'notificationclick']) {
    assert.equal(typeof oyentes[tipo], 'function', `falta el evento ${tipo}`);
  }
});

test('SW (C9): instalar NO activa solo; precarga y espera a "Actualizar"', async () => {
  const { llamadas, disparar } = cargarSW();
  await disparar('install');
  assert.equal(llamadas.skipWaiting, 0, 'install no debe llamar skipWaiting');
  assert.deepEqual([...llamadas.precache], ['/OmniServ/index.html', '/OmniServ/assets/a.js']);
  await disparar('message', { data: { type: 'SKIP_WAITING' } });
  assert.equal(llamadas.skipWaiting, 1, 'SKIP_WAITING debe activar la versión nueva');
});

test('SW (C4): BORRAR_DATOS vacía la caché de datos de la API al cerrar sesión', async () => {
  const { llamadas, disparar } = cargarSW();
  await disparar('message', { data: { type: 'BORRAR_DATOS' } });
  assert.deepEqual(llamadas.borradas, ['omniserv-pos-datos']);
});

test('SW (C4): estrategias por tipo de petición', () => {
  const { codigo } = cargarSW();
  assert.match(codigo, /function networkFirst/);
  assert.match(codigo, /function cacheFirst/);
  assert.match(codigo, /function staleWhileRevalidate/);
  // Solo GET se cachea; los POST (ventas, cobros) nunca.
  assert.match(codigo, /if \(req\.method !== 'GET'\) return;/);
});

test('SW (C10): push muestra la notificación con el ícono de la app y abre la URL', async () => {
  const { llamadas, disparar } = cargarSW();
  const datos = { title: 'OmniServ · Café', body: 'Nueva solicitud', url: 'https://usuario.github.io/OmniServ/', tag: 't' };
  await disparar('push', { data: { json: () => datos, text: () => JSON.stringify(datos) } });
  assert.equal(llamadas.notificaciones.length, 1);
  const n = llamadas.notificaciones[0];
  assert.equal(n.titulo, 'OmniServ · Café');
  assert.equal(n.opciones.icon, '/OmniServ/icons/icon-192.png');
  await disparar('notificationclick', { notification: { close() {}, data: n.opciones.data } });
  assert.deepEqual(llamadas.abiertas, ['https://usuario.github.io/OmniServ/']);
});

test('SW (C10): push sin datos muestra un aviso genérico', async () => {
  const { llamadas, disparar } = cargarSW();
  await disparar('push', { data: null });
  assert.equal(llamadas.notificaciones[0].titulo, 'OmniServ');
});

test('SW (C7): la sincronización solo atiende la etiqueta de la cola de ventas', async () => {
  const { disparar } = cargarSW();
  const e = await disparar('sync', { tag: 'otra-cosa' });
  assert.ok(e, 'un tag ajeno no debe fallar');
  assert.match(leer('src/lib/outbox.ts'), /SYNC_TAG = 'omniserv-outbox'/);
  assert.match(cargarSW().codigo, /omniserv-outbox/);
});
