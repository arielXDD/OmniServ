/**
 * OmniServ Native Bridge
 * Provee la interfaz unificada entre Svelte y Tauri 2 (Rust) cuando corre como POS Local,
 * o fallback elegante al navegador cuando corre en la web normal.
 */

export interface LocalCatalogItem {
  id: string;
  sku?: string;
  name: string;
  item_type: string;
  base_price: number;
  tax_rate_pct: number;
  is_active: boolean;
}

export interface SyncBatchResult {
  total: number;
  synced: number;
  errors: string[];
}

export function isTauriEnvironment(): boolean {
  return typeof window !== 'undefined' && '__TAURI_INTERNALS__' in window;
}

async function invokeTauri<T>(cmd: string, args?: Record<string, unknown>): Promise<T | null> {
  if (!isTauriEnvironment()) return null;
  try {
    const { invoke } = (window as unknown as { __TAURI_INTERNALS__: { invoke: (cmd: string, args?: Record<string, unknown>) => Promise<T> } }).__TAURI_INTERNALS__;
    return await invoke(cmd, args);
  } catch (err) {
    console.warn(`[Tauri Native] Error invoking command "${cmd}":`, err);
    return null;
  }
}

export interface LocalShift {
  shift_id: string;
  cashier_id: string;
  opening_amount: number;
  opened_at: string;
  status: string;
}

export const NativePOS = {
  isNative: isTauriEnvironment,

  async init(): Promise<boolean> {
    if (!isTauriEnvironment()) return false;
    const res = await invokeTauri<string>('init_db');
    return res !== null;
  },

  async cacheCatalog(items: LocalCatalogItem[]): Promise<number> {
    const res = await invokeTauri<number>('cache_catalog', { items });
    return res ?? 0;
  },

  async getLocalCatalog(): Promise<LocalCatalogItem[] | null> {
    return await invokeTauri<LocalCatalogItem[]>('get_local_catalog');
  },

  async saveLocalShift(shift: LocalShift): Promise<boolean> {
    const res = await invokeTauri<void>('save_local_shift', { shift });
    return res !== null;
  },

  async getLocalShift(): Promise<LocalShift | null> {
    return await invokeTauri<LocalShift>('get_local_shift');
  },

  async closeLocalShift(): Promise<boolean> {
    const res = await invokeTauri<void>('close_local_shift');
    return res !== null;
  },

  async enqueueSale(payload: Record<string, unknown>): Promise<string | null> {
    return await invokeTauri<string>('enqueue_outbox_event', {
      eventType: 'sale.create',
      payload: JSON.stringify(payload),
    });
  },

  async getPendingCount(): Promise<number> {
    const res = await invokeTauri<number>('get_pending_outbox_count');
    return res ?? 0;
  },

  async syncOutbox(apiUrl: string, token: string, deviceId: string): Promise<SyncBatchResult | null> {
    return await invokeTauri<SyncBatchResult>('sync_outbox_to_api', {
      apiUrl,
      accessToken: token,
      deviceId,
    });
  },

  async openDrawer(): Promise<boolean> {
    const res = await invokeTauri<string>('open_cash_drawer_raw');
    return res !== null;
  },
};
