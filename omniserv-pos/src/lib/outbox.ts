/**
 * OmniServ Browser Outbox Sync
 * Cola de ventas hechas sin internet. En el navegador vive en localStorage; en la app de
 * escritorio (Tauri) la guarda SQLite y la envía Rust.
 *
 * El servidor (`POST /sync/batch`) exige por evento `payload_hash` (SHA-256 del JSON del
 * payload, tal como viaja) y `client_time`, y una sesión ligada a un dispositivo vinculado
 * (claim `did`, F2.11). Responde `applied`, `duplicates`, `rejected` y `rejected_items` (QA.16).
 */
import { API_BASE, api, getAccessToken, getDeviceId } from './api';
import { NativePOS } from './native';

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

const STORAGE_KEY = 'omniserv_outbox_queue';
/** Mismo tope que `SYNC_MAX_BATCH_SIZE` por defecto en la API. */
const MAX_BATCH = 500;

function getStoredQueue(): OutboxItem[] {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    return raw ? JSON.parse(raw) : [];
  } catch {
    return [];
  }
}

function saveStoredQueue(queue: OutboxItem[]): void {
  try {
    if (queue.length === 0) localStorage.removeItem(STORAGE_KEY);
    else localStorage.setItem(STORAGE_KEY, JSON.stringify(queue));
  } catch (err) {
    console.error('Error saving web outbox to localStorage:', err);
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
    const item: OutboxItem = {
      id: (payload.event_id as string) || crypto.randomUUID(),
      eventType,
      payload,
      createdAt: new Date().toISOString(),
    };
    const queue = getStoredQueue();
    queue.push(item);
    saveStoredQueue(queue);
    return item.id;
  },

  async getPendingCount(): Promise<number> {
    if (NativePOS.isNative()) {
      return await NativePOS.getPendingCount();
    }
    return getStoredQueue().length;
  },

  async sync(): Promise<OutboxSyncResult> {
    if (NativePOS.isNative()) {
      // Rust envía a la API real (VITE_API_URL), no al origen de la ventana (D.4).
      const res = await NativePOS.syncOutbox(API_BASE, getAccessToken() || '', getDeviceId());
      return res || { total: 0, synced: 0, errors: ['No se pudo sincronizar desde la app de escritorio'] };
    }

    const queue = getStoredQueue();
    if (queue.length === 0) {
      return { total: 0, synced: 0, errors: [] };
    }
    const batch = queue.slice(0, MAX_BATCH);

    // El hash se calcula sobre el mismo JSON que viaja dentro del cuerpo: JSON.stringify
    // del payload produce exactamente esos bytes dentro de JSON.stringify del lote.
    const events = await Promise.all(
      batch.map(async (q) => ({
        event_id: (q.payload.event_id as string) || q.id,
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
    const done = new Set(
      batch.map((q) => (q.payload.event_id as string) || q.id).filter((id) => !retry.has(id)),
    );
    saveStoredQueue(getStoredQueue().filter((q) => !done.has((q.payload.event_id as string) || q.id)));

    const errors = (res.rejected_items || []).map((r) => `Venta ${r.event_id.slice(0, 8)} rechazada: ${r.reason}`);
    return {
      total: batch.length,
      synced: res.applied + res.duplicates,
      errors,
    };
  },
};
