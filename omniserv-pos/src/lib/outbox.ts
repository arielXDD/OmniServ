/**
 * OmniServ Browser Outbox Sync
 * Cola de ventas hechas sin internet. En el navegador vive en IndexedDB (PWA.2, C7; antes en
 * localStorage, se migra sola) y el service worker la envía con Background Sync (C8) aunque
 * la página esté cerrada; en la app de escritorio (Tauri) la guarda SQLite y la envía Rust.
 *
 * Sin duplicados: cada venta lleva un `event_id` (UUID) que no cambia entre reintentos y el
 * servidor (`POST /sync/batch`) registra cada evento una sola vez; si llega dos veces (la
 * página y el service worker a la vez, o un reintento tras un corte) responde `duplicates`.
 * El servidor exige por evento `payload_hash` (SHA-256 del JSON del payload, tal como viaja)
 * y `client_time`, y una sesión ligada a un dispositivo vinculado (claim `did`, F2.11).
 */
import { API_BASE, api, getAccessToken, getDeviceId } from './api';
import { NativePOS } from './native';
import { idb, idbDisponible } from './idb';

export interface OutboxItem {
  id: string;
  eventType: string;
  payload: Record<string, unknown>;
  createdAt: string;
}

export interface OutboxSyncResult {
  total: number;
  synced: number;
  errors: string[];
}

interface SyncBatchResponse {
  batch_id: string;
  received: number;
  applied: number;
  duplicates: number;
  rejected: number;
  rejected_items?: { event_id: string; reason: string }[];
}

/** Cola antigua (antes de PWA.2): se pasa a IndexedDB la primera vez. */
const STORAGE_KEY = 'omniserv_outbox_queue';
/** Mismo tope que `SYNC_MAX_BATCH_SIZE` por defecto en la API. */
const MAX_BATCH = 500;
/** Etiqueta del Background Sync; el service worker escucha la misma (scripts/sw.mjs). */
export const SYNC_TAG = 'omniserv-outbox';

function leerColaVieja(): OutboxItem[] {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    return raw ? JSON.parse(raw) : [];
  } catch {
    return [];
  }
}

function guardarColaVieja(queue: OutboxItem[]): void {
  try {
    if (queue.length === 0) localStorage.removeItem(STORAGE_KEY);
    else localStorage.setItem(STORAGE_KEY, JSON.stringify(queue));
  } catch (err) {
    console.error('No se pudo guardar la cola de ventas en localStorage:', err);
  }
}

let migrada = false;
/** Pasa la cola de localStorage a IndexedDB (una sola vez por carga). */
async function migrar(): Promise<void> {
  if (migrada) return;
  migrada = true;
  const vieja = leerColaVieja();
  if (vieja.length === 0) return;
  for (const item of vieja) await idb.poner('outbox', item);
  guardarColaVieja([]);
}

/** Si no hay IndexedDB (modo privado estricto), la cola sigue en localStorage. */
async function leerCola(): Promise<OutboxItem[]> {
  if (!idbDisponible()) return leerColaVieja();
  try {
    await migrar();
    const todos = await idb.todos<OutboxItem>('outbox');
    return todos.sort((a, b) => a.createdAt.localeCompare(b.createdAt));
  } catch {
    return leerColaVieja();
  }
}

async function agregarACola(item: OutboxItem): Promise<void> {
  if (idbDisponible()) {
    try {
      await idb.poner('outbox', item);
      return;
    } catch {
      /* cae a localStorage */
    }
  }
  guardarColaVieja([...leerColaVieja(), item]);
}

async function quitarDeCola(ids: Set<string>): Promise<void> {
  if (idbDisponible()) {
    try {
      for (const id of ids) await idb.borrar('outbox', id);
    } catch {
      /* se intenta también en localStorage */
    }
  }
  const vieja = leerColaVieja();
  if (vieja.length) guardarColaVieja(vieja.filter((q) => !ids.has(itemId(q))));
}

function itemId(q: OutboxItem): string {
  return (q.payload.event_id as string) || q.id;
}

/** Pide al navegador enviar la cola cuando haya red, aunque la página se cierre (C8). */
export async function pedirEnvioEnSegundoPlano(): Promise<boolean> {
  try {
    if (!('serviceWorker' in navigator)) return false;
    const reg = (await navigator.serviceWorker.ready) as ServiceWorkerRegistration & {
      sync?: { register: (tag: string) => Promise<void> };
    };
    if (!reg.sync) return false; // Safari/Firefox: se envía al volver la red con la página abierta
    await reg.sync.register(SYNC_TAG);
    return true;
  } catch {
    return false;
  }
}

async function sha256Hex(text: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, '0')).join('');
}

/** Error de red (sin respuesta del servidor), a diferencia de un rechazo 4xx/5xx. */
export function isNetworkError(err: unknown): boolean {
  return err instanceof TypeError;
}

export const WebOutbox = {
  async enqueue(eventType: string, payload: Record<string, unknown>): Promise<string> {
    if (NativePOS.isNative()) {
      const id = await NativePOS.enqueueSale(payload);
      if (!id) throw new Error('No se pudo guardar la venta en la base local');
      return id;
    }
    // El event_id se fija aquí y viaja igual en cada reintento: es la llave contra duplicados.
    const id = (payload.event_id as string) || crypto.randomUUID();
    const item: OutboxItem = {
      id,
      eventType,
      payload: { ...payload, event_id: id },
      createdAt: new Date().toISOString(),
    };
    await agregarACola(item);
    void pedirEnvioEnSegundoPlano();
    return item.id;
  },

  async getPendingCount(): Promise<number> {
    if (NativePOS.isNative()) {
      return await NativePOS.getPendingCount();
    }
    return (await leerCola()).length;
  },

  async sync(): Promise<OutboxSyncResult> {
    if (NativePOS.isNative()) {
      // Rust envía a la API real (VITE_API_URL), no al origen de la ventana (D.4).
      const res = await NativePOS.syncOutbox(API_BASE, getAccessToken() || '', getDeviceId());
      return res || { total: 0, synced: 0, errors: ['No se pudo sincronizar desde la app de escritorio'] };
    }

    const queue = await leerCola();
    if (queue.length === 0) {
      return { total: 0, synced: 0, errors: [] };
    }
    const batch = queue.slice(0, MAX_BATCH);

    // El hash se calcula sobre el mismo JSON que viaja dentro del cuerpo: JSON.stringify
    // del payload produce exactamente esos bytes dentro de JSON.stringify del lote.
    const events = await Promise.all(
      batch.map(async (q) => ({
        event_id: itemId(q),
        event_type: q.eventType,
        payload: q.payload,
        payload_hash: await sha256Hex(JSON.stringify(q.payload)),
        client_time: q.createdAt,
      })),
    );

    let res: SyncBatchResponse;
    try {
      res = await api<SyncBatchResponse>('/sync/batch', 'POST', { events });
    } catch (err) {
      // Lote no procesado (sin red, sesión sin dispositivo, etc.): la cola queda intacta.
      return {
        total: queue.length,
        synced: 0,
        errors: [err instanceof Error ? err.message : 'Error desconocido al sincronizar'],
      };
    }

    // El servidor ya procesó cada evento del lote: aplicados, duplicados (enviados antes)
    // y rechazados quedan registrados en sync_events, así que salen de la cola. Un
    // rechazo no se arregla reenviando; se informa para revisarlo. La excepción es un
    // error interno del servidor al registrarlo: ese evento se conserva para reintentar.
    const retry = new Set(
      (res.rejected_items || []).filter((r) => r.reason.startsWith('error interno')).map((r) => r.event_id),
    );
    const done = new Set(batch.map(itemId).filter((id) => !retry.has(id)));
    await quitarDeCola(done);

    const errors = (res.rejected_items || []).map((r) => `Venta ${r.event_id.slice(0, 8)} rechazada: ${r.reason}`);
    return {
      total: batch.length,
      synced: res.applied + res.duplicates,
      errors,
    };
  },
};
