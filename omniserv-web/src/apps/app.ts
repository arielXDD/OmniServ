// Utilidades del "modo app" (/?app=<plantilla>): la vista que se empaqueta en cada app de Android.
// Es la plantilla como producto terminado: sin galería, sin flecha de regreso y sin el editor.

declare global {
  interface Window {
    /** Canal de la app de Flutter (JavaScriptChannel "OmniApp"). Solo existe dentro de la app. */
    OmniApp?: { postMessage: (msg: string) => void };
  }
}

export type AppId = 'salon' | 'restaurante' | 'mostrador' | 'inventario';
export const appIds: AppId[] = ['salon', 'restaurante', 'mostrador', 'inventario'];

/** La plantilla corre dentro del `.exe` de Windows de su giro (D.24). */
export const enEscritorio = () => typeof window !== 'undefined' && '__TAURI_INTERNALS__' in window;

/**
 * Abre "Tu plan" (la bolsa): en la app de Android lo abre Flutter; en el `.exe` de Windows,
 * el negocio real (el POS empaquetado en /negocio/, con "Más funciones"); en el navegador,
 * la página del plan.
 */
export function abrirPlan() {
  if (window.OmniApp) window.OmniApp.postMessage('plan');
  else if (enEscritorio()) location.href = '/negocio/';
  else location.href = '/?plan';
}

/** Dinero en pesos sin centavos cuando son cero: 1250 → "$1,250". Recibe centavos. */
export function pesos(cents: number): string {
  const v = cents / 100;
  return v.toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: Number.isInteger(v) ? 0 : 2 });
}

export const iniciales = (n: string) => n.split(/\s+/).filter(Boolean).map((w) => w[0]).slice(0, 2).join('').toUpperCase();

/** Vibración corta al tocar (si el teléfono la permite). */
export const tap = () => navigator.vibrate?.(8);
