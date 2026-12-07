import { mount } from 'svelte';
import GaleriaPlantillas from './views/GaleriaPlantillas.svelte';
import Legal from './views/Legal.svelte';
import SitioPublico from './views/SitioPublico.svelte';
import NotFound from './views/NotFound.svelte';
import AvisoCookies from './views/AvisoCookies.svelte';
import { appIds, enEscritorio, type AppId } from './apps/app';
import './lib/app.css';
import './lib/theme.css';

// omniserv-web es la galería de plantillas, "Arma tu plan" y las páginas legales; el POS vive en omniserv-pos.
const path = location.pathname.replace(/\/+$/, '') || '/';
const target = document.getElementById('app')!;
const legal = { '/privacidad': 'privacidad', '/terminos': 'terminos', '/cookies': 'cookies' } as const;
const sitio = new URLSearchParams(location.search).get('sitio');
// Hosts de la plataforma (WEB_DOMAIN). Cualquier otro host es el dominio propio de un negocio
// (Caddy solo da certificado a los activos) y se pregunta a la API qué sitio mostrar.
const host = location.hostname.toLowerCase();
const platformHosts = (import.meta.env.VITE_WEB_HOSTS || '').split(',').map((h: string) => h.trim().toLowerCase()).filter(Boolean);
const isPlatform = host === 'localhost' || host === '127.0.0.1' || platformHosts.includes(host) || Boolean(import.meta.env.VITE_APP_FIJA);

async function slugForHost(): Promise<string | null> {
  if (isPlatform) return null;
  try {
    const r = await fetch(`/api/v1/public/dominios/${encodeURIComponent(host)}`);
    return r.ok ? ((await r.json()) as { slug: string }).slug : null;
  } catch {
    return null;
  }
}

/**
 * PWA de la plantilla (D.18): su manifest (nombre, color e ícono propios, así cada plantilla se
 * instala como una app aparte) y el service worker que la guarda para abrir sin internet.
 * Dentro de la app de Android no hace falta: ahí la web ya viene empaquetada.
 */
/** Nombre y color de cada app, los mismos de su manifest (public/apps/<plantilla>.webmanifest). */
const nombresApp: Record<AppId, { nombre: string; corto: string; color: string }> = {
  salon: { nombre: 'OmniServ Salón', corto: 'Salón', color: '#8a6a3f' },
  restaurante: { nombre: 'OmniServ Restaurante', corto: 'Restaurante', color: '#1f2421' },
  mostrador: { nombre: 'OmniServ Mostrador', corto: 'Mostrador', color: '#f2c40f' },
  inventario: { nombre: 'OmniServ Inventario', corto: 'Inventario', color: '#9be16a' },
};

function instalable(id: AppId) {
  const n = nombresApp[id];
  document.title = n.nombre;
  // En la APK y en el .exe la web ya viene empaquetada: ni manifest ni service worker.
  if (window.OmniApp || enEscritorio()) return;
  const link = document.createElement('link');
  link.rel = 'manifest';
  link.href = `/apps/${id}.webmanifest`;
  document.head.append(link);
  // iPhone y iPad: Safari toma el ícono de apple-touch-icon (no del manifest) y necesita estas
  // etiquetas para abrir la app a pantalla completa con su nombre y color.
  document.querySelector<HTMLLinkElement>('link[rel="apple-touch-icon"]')?.setAttribute('href', `/apps/${id}-apple-180.png`);
  for (const [name, content] of [
    ['apple-mobile-web-app-capable', 'yes'],
    ['mobile-web-app-capable', 'yes'],
    ['apple-mobile-web-app-title', n.corto],
    ['apple-mobile-web-app-status-bar-style', 'default'],
    ['theme-color', n.color],
  ]) {
    const m = document.createElement('meta');
    m.name = name;
    m.content = content;
    document.head.append(m);
  }
  // Pantalla completa en iPhone con muesca: la app se pinta bajo la barra de estado y el
  // armazón (AppShell) deja el margen con env(safe-area-inset-*). Solo en las apps, no en el sitio.
  const vp = document.querySelector<HTMLMetaElement>('meta[name="viewport"]');
  if (vp && !vp.content.includes('viewport-fit')) vp.content += ', viewport-fit=cover';
  if (import.meta.env.PROD && 'serviceWorker' in navigator) {
    navigator.serviceWorker.register('/sw.js').catch((err) => console.warn('No se pudo registrar el service worker:', err));
  }
}

async function start() {
  const isHome = path === '/' || path === '/index.html';
  const slug = isHome && sitio && /^[a-z0-9][a-z0-9-]{1,62}$/.test(sitio) ? sitio : isHome ? await slugForHost() : null;
  if (slug) {
    // Sitio publicado de un negocio: sin galería ni aviso de la plataforma.
    mount(SitioPublico, { target, props: { slug } });
    return;
  }
  // /?app=<plantilla>: la vista de la app de Android, como producto terminado (sin galería ni aviso de cookies).
  // En el .exe de una plantilla (D.24) la web se compila con VITE_APP_FIJA=<plantilla>: abre
  // siempre esa app, sin galería.
  const appId = import.meta.env.VITE_APP_FIJA || new URLSearchParams(location.search).get('app');
  // D.29: el .exe es el POS del negocio del cliente: abre su negocio (o su inicio de sesión) en
  // /negocio/. La demostración de la plantilla queda en /?demo ("Ver la demostración").
  if (import.meta.env.VITE_APP_FIJA && enEscritorio() && isHome && !new URLSearchParams(location.search).has('demo')) {
    location.replace('/negocio/');
    return;
  }
  if (isHome && appId && (appIds as string[]).includes(appId)) {
    instalable(appId as AppId);
    const { default: AppMovil } = await import('./apps/AppMovil.svelte');
    mount(AppMovil, { target, props: { id: appId as AppId } });
    return;
  }
  if (isHome) mount(GaleriaPlantillas, { target });
  else if (path === '/primeros-pasos') {
    // D.8: descargas por plantilla y primeros pasos.
    const { default: Descargas } = await import('./views/Descargas.svelte');
    mount(Descargas, { target });
  } else if (path in legal) mount(Legal, { target, props: { page: legal[path as keyof typeof legal] } });
  else mount(NotFound, { target });
  if (path !== '/cookies') mount(AvisoCookies, { target: document.body });
}
void start();
