// IndexedDB de la PWA (PWA.2, C7). Dos almacenes:
// - `outbox`: ventas hechas sin internet, una por evento (clave = event_id);
// - `kv`: datos que necesita el service worker para enviar la cola en segundo plano
//   (Background Sync, C8): URL de la API, token de acceso vigente e id del dispositivo.
//
// El service worker (scripts/sw.mjs) abre la misma base con el mismo nombre y versión:
// si se cambia el esquema aquí, hay que cambiarlo allá también.
export const DB_NOMBRE = 'omniserv-pwa';
export const DB_VERSION = 1;

let abierta: Promise<IDBDatabase> | null = null;

export function idbDisponible(): boolean {
  try {
    return typeof indexedDB !== 'undefined' && indexedDB !== null;
  } catch {
    return false;
  }
}

function abrir(): Promise<IDBDatabase> {
  if (abierta) return abierta;
  abierta = new Promise((resolve, reject) => {
    const req = indexedDB.open(DB_NOMBRE, DB_VERSION);
    req.onupgradeneeded = () => {
      const db = req.result;
      if (!db.objectStoreNames.contains('outbox')) db.createObjectStore('outbox', { keyPath: 'id' });
      if (!db.objectStoreNames.contains('kv')) db.createObjectStore('kv');
    };
    req.onsuccess = () => resolve(req.result);
    req.onerror = () => {
      abierta = null;
      reject(req.error);
    };
  });
  return abierta;
}

function enTx<T>(almacen: string, modo: IDBTransactionMode, op: (s: IDBObjectStore) => IDBRequest<T>): Promise<T> {
  return abrir().then(
    (db) =>
      new Promise<T>((resolve, reject) => {
        const tx = db.transaction(almacen, modo);
        const req = op(tx.objectStore(almacen));
        tx.oncomplete = () => resolve(req.result);
        tx.onerror = () => reject(tx.error);
        tx.onabort = () => reject(tx.error);
      }),
  );
}

export const idb = {
  todos<T>(almacen: string): Promise<T[]> {
    return enTx<T[]>(almacen, 'readonly', (s) => s.getAll() as IDBRequest<T[]>);
  },
  contar(almacen: string): Promise<number> {
    return enTx<number>(almacen, 'readonly', (s) => s.count());
  },
  poner<T>(almacen: string, valor: T, clave?: IDBValidKey): Promise<IDBValidKey> {
    return enTx<IDBValidKey>(almacen, 'readwrite', (s) => (clave === undefined ? s.put(valor) : s.put(valor, clave)));
  },
  leer<T>(almacen: string, clave: IDBValidKey): Promise<T | undefined> {
    return enTx<T | undefined>(almacen, 'readonly', (s) => s.get(clave) as IDBRequest<T | undefined>);
  },
  borrar(almacen: string, clave: IDBValidKey): Promise<undefined> {
    return enTx<undefined>(almacen, 'readwrite', (s) => s.delete(clave));
  },
};

/** Guarda (o borra, con valor vacío) un dato para el service worker. Nunca lanza. */
export async function guardarParaSW(clave: 'api_base' | 'access_token' | 'device_id', valor: string): Promise<void> {
  if (!idbDisponible()) return;
  try {
    if (valor) await idb.poner('kv', valor, clave);
    else await idb.borrar('kv', clave);
  } catch {
    /* sin IndexedDB (modo privado estricto): solo se pierde el envío en segundo plano */
  }
}
