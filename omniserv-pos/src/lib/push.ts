// Notificaciones push de la PWA (PWA.7, C10): pide permiso, se suscribe con la llave VAPID
// de la API y guarda la suscripción para el usuario. El service worker (scripts/sw.mjs)
// muestra lo que llega: { title, body, url }.
import { api } from './api';

export type EstadoPush = 'no-soportado' | 'negado' | 'inactivo' | 'activo';

function soportado(): boolean {
  return 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window;
}

/** La llave llega en base64url; pushManager la quiere como bytes. */
function llaveABytes(b64url: string): Uint8Array<ArrayBuffer> {
  const relleno = '='.repeat((4 - (b64url.length % 4)) % 4);
  const bin = atob((b64url + relleno).replace(/-/g, '+').replace(/_/g, '/'));
  const out = new Uint8Array(new ArrayBuffer(bin.length));
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

function mismaLlave(actual: ArrayBuffer | null, nueva: Uint8Array): boolean {
  if (!actual) return false;
  const a = new Uint8Array(actual);
  return a.length === nueva.length && a.every((b, i) => b === nueva[i]);
}

async function registro():Promise<ServiceWorkerRegistration | null> {
  if (!soportado()) return null;
  return (await navigator.serviceWorker.getRegistration(import.meta.env.BASE_URL)) ?? null;
}

export async function estadoPush(): Promise<EstadoPush> {
  if (!soportado()) return 'no-soportado';
  if (Notification.permission === 'denied') return 'negado';
  const reg = await registro();
  const sub = await reg?.pushManager.getSubscription();
  return sub ? 'activo' : 'inactivo';
}

/** Pide permiso y suscribe este navegador. Devuelve el estado final o lanza con el motivo. */
export async function activarPush(): Promise<EstadoPush> {
  if (!soportado()) return 'no-soportado';
  const reg = await registro();
  if (!reg) throw new Error('Las notificaciones funcionan en la app publicada (con service worker), no en desarrollo.');
  const permiso = await Notification.requestPermission();
  if (permiso !== 'granted') return permiso === 'denied' ? 'negado' : 'inactivo';
  const { public_key } = await api<{ public_key: string }>('/push/clave');
  const llave = llaveABytes(public_key);
  let sub = await reg.pushManager.getSubscription();
  // Si el servidor cambió su llave VAPID (p. ej. la demo de Render la genera al arrancar),
  // la suscripción vieja ya no sirve: se cancela y se crea otra con la llave actual.
  if (sub && !mismaLlave(sub.options.applicationServerKey, llave)) {
    await sub.unsubscribe();
    sub = null;
  }
  if (!sub) {
    sub = await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: llave });
  }
  await api('/push/suscripciones', 'POST', sub.toJSON());
  return 'activo';
}

export async function desactivarPush(): Promise<EstadoPush> {
  const reg = await registro();
  const sub = await reg?.pushManager.getSubscription();
  if (sub) {
    try {
      await api('/push/suscripciones', 'DELETE', { endpoint: sub.endpoint });
    } catch {
      /* sin red: igual se cancela en el navegador */
    }
    await sub.unsubscribe();
  }
  return estadoPush();
}

export async function probarPush(): Promise<number> {
  const r = await api<{ enviadas: number }>('/push/prueba', 'POST', {});
  return r.enviadas;
}
