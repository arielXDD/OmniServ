/**
 * OmniServ Browser Outbox Sync
 * Provee almacenamiento y sincronización offline en localStorage/IndexedDB para navegadores web estándar,
 * delegando a NativePOS en Tauri desktop.
 */
import { api, getAccessToken } from './api';
import { NativePOS } from './native';

export interface OutboxItem {
  id: string;
  eventType: string;
  payload: Record<string, unknown>;
  createdAt: string;
}

const STORAGE_KEY = 'omniserv_outbox_queue';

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
    localStorage.setItem(STORAGE_KEY, JSON.stringify(queue));
  } catch (err) {
    console.error('Error saving web outbox to localStorage:', err);
  }
}

export const WebOutbox = {
  async enqueue(eventType: string, payload: Record<string, unknown>): Promise<string> {
    if (NativePOS.isNative()) {
      const id = await NativePOS.enqueueSale(payload);
      return id || crypto.randomUUID();
    }
    const item: OutboxItem = {
      id: crypto.randomUUID(),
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

  async sync(): Promise<{ total: number; synced: number; errors: string[] }> {
    if (NativePOS.isNative()) {
      const token = getAccessToken() || '';
      const res = await NativePOS.syncOutbox(window.location.origin, token, 'pos-desktop');
      return res || { total: 0, synced: 0, errors: [] };
    }

    const queue = getStoredQueue();
    if (queue.length === 0) {
      return { total: 0, synced: 0, errors: [] };
    }

    const events = queue.map((q) => ({
      event_id: (q.payload.event_id as string) || q.id,
      event_type: q.eventType,
      payload: q.payload,
    }));

    try {
      const res = await api<{ processed: number; rejected: number; results?: { event_id: string; status: string; error?: string }[] }>(
        '/sync/batch',
        'POST',
        { events }
      );

      // Limpiamos los sincronizados con éxito
      if (res && res.processed > 0) {
        localStorage.removeItem(STORAGE_KEY);
      }

      return {
        total: queue.length,
        synced: res?.processed ?? 0,
        errors: res?.rejected ? [`${res.rejected} eventos rechazados por el servidor`] : [],
      };
    } catch (err) {
      return {
        total: queue.length,
        synced: 0,
        errors: [err instanceof Error ? err.message : 'Error desconocido al sincronizar'],
      };
    }
  },
};
