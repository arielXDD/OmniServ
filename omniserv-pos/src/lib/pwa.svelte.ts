// Estado de la PWA compartido por las vistas (PWA.1 y PWA.4):
// - instalación: guarda el evento `beforeinstallprompt` para mostrar un botón propio "Instalar app";
// - versión nueva: el service worker nuevo queda en espera hasta que la persona acepta actualizar.
//
// `registrarPWA()` se llama una sola vez desde main.ts, antes de montar la app, para no perder
// el evento `beforeinstallprompt` (el navegador lo dispara muy pronto).
import { isTauriEnvironment } from './native';

interface BeforeInstallPromptEvent extends Event {
  prompt: () => Promise<void>;
  userChoice: Promise<{ outcome: 'accepted' | 'dismissed' }>;
}

export const pwa = $state({
  /** El navegador ofrece instalar (Chrome, Edge, Android). */
  puedeInstalar: false,
  /** Ya corre como app instalada (ventana propia). */
  instalada: false,
  /** iPhone/iPad: no hay `beforeinstallprompt`; se explica "Compartir → Agregar a inicio". */
  esIOS: false,
  /** Hay un service worker nuevo esperando (PWA.4). */
  versionNueva: false,
});

let promptGuardado: BeforeInstallPromptEvent | null = null;
let registro: ServiceWorkerRegistration | null = null;

function modoApp(): boolean {
  return (
    window.matchMedia?.('(display-mode: standalone)').matches ||
    (navigator as Navigator & { standalone?: boolean }).standalone === true
  );
}

/** Abre el diálogo de instalación del navegador. Devuelve true si la persona aceptó. */
export async function instalarApp(): Promise<boolean> {
  if (!promptGuardado) return false;
  const ev = promptGuardado;
  promptGuardado = null;
  pwa.puedeInstalar = false;
  await ev.prompt();
  const { outcome } = await ev.userChoice;
  return outcome === 'accepted';
}

/** Activa el service worker en espera; la página se recarga sola al tomar el control. */
export function actualizarVersion(): void {
  registro?.waiting?.postMessage({ type: 'SKIP_WAITING' });
}

/** Pide al service worker borrar los datos guardados de la API (al cerrar sesión, PWA.3). */
export function borrarCacheDatos(): void {
  navigator.serviceWorker?.controller?.postMessage({ type: 'BORRAR_DATOS' });
}

function vigilarVersion(reg: ServiceWorkerRegistration): void {
  registro = reg;
  // Ya había uno esperando (se descargó en una visita anterior).
  if (reg.waiting && navigator.serviceWorker.controller) pwa.versionNueva = true;
  reg.addEventListener('updatefound', () => {
    const nuevo = reg.installing;
    nuevo?.addEventListener('statechange', () => {
      // "installed" con un controlador activo = actualización (no la primera instalación).
      if (nuevo.state === 'installed' && navigator.serviceWorker.controller) pwa.versionNueva = true;
    });
  });
  // Busca versiones nuevas al volver a la pestaña y cada hora.
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') reg.update().catch(() => {});
  });
  setInterval(() => reg.update().catch(() => {}), 60 * 60 * 1000);
}

export function registrarPWA(): void {
  pwa.instalada = modoApp();
  pwa.esIOS = /iphone|ipad|ipod/i.test(navigator.userAgent) && !modoApp();

  window.addEventListener('beforeinstallprompt', (e) => {
    e.preventDefault();
    promptGuardado = e as BeforeInstallPromptEvent;
    pwa.puedeInstalar = true;
  });
  window.addEventListener('appinstalled', () => {
    promptGuardado = null;
    pwa.puedeInstalar = false;
    pwa.instalada = true;
  });

  // En la app de escritorio no hace falta (los archivos ya vienen dentro) y en desarrollo
  // estorbaría a Vite.
  if (!import.meta.env.PROD || isTauriEnvironment() || !('serviceWorker' in navigator)) return;

  let recargando = false;
  navigator.serviceWorker.addEventListener('controllerchange', () => {
    // Solo recarga si fue una actualización aceptada (había versión nueva esperando).
    if (recargando || !pwa.versionNueva) return;
    recargando = true;
    location.reload();
  });

  // En /negocio/ (modo presentación, D.30) o /<repo>/ (GitHub Pages) el service worker y su
  // alcance van bajo esa ruta.
  navigator.serviceWorker
    .register(`${import.meta.env.BASE_URL}sw.js`, { scope: import.meta.env.BASE_URL })
    .then(vigilarVersion)
    .catch((err) => console.warn('No se pudo registrar el service worker:', err));
}
