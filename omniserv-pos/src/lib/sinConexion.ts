// POS sin internet desde cero (D.20). Decisión del usuario (2026-12-06): si este equipo ya
// inició sesión, el POS abre sin red con la última sesión y los datos guardados; las ventas van
// a la cola (outbox.ts) y se envían al volver la conexión. Cerrar sesión borra la copia.
//
// La copia vive en localStorage del mismo origen (en el .exe, el perfil de WebView2 de esa app;
// en la PWA, el del navegador). No guarda tokens: la sesión real la sigue dando el servidor.
import type { User } from './types';

const CLAVE = 'omniserv_pos_sin_conexion';

export type Foto<T> = { guardada: string; user: User; datos: T };

export function guardarFoto<T>(user: User, datos: T): void {
  try {
    localStorage.setItem(CLAVE, JSON.stringify({ guardada: new Date().toISOString(), user, datos }));
  } catch {
    // Sin espacio o sin almacenamiento: simplemente no habrá modo sin conexión.
  }
}

export function leerFoto<T>(): Foto<T> | null {
  try {
    const raw = localStorage.getItem(CLAVE);
    if (!raw) return null;
    const f = JSON.parse(raw) as Foto<T>;
    return f?.user && f.datos ? f : null;
  } catch {
    return null;
  }
}

export function borrarFoto(): void {
  try { localStorage.removeItem(CLAVE); } catch { /* nada que borrar */ }
}

/** "6 de diciembre, 21:40" para el aviso de datos guardados. */
export function fechaFoto(iso: string): string {
  const d = new Date(iso);
  return d.toLocaleString('es-MX', { day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' });
}
