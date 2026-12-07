// Dónde se abre o descarga cada instalable. El POS vive en otro dominio (APP_DOMAIN);
// Android y Windows se publican aparte. Sin URL, la web dice "En preparación".
export const posUrl: string = import.meta.env.VITE_POS_URL || (import.meta.env.DEV ? 'http://localhost:5174' : '');
export const androidUrl: string = import.meta.env.VITE_ANDROID_URL || '';

/**
 * "Entrar a mi negocio" con el correo ya escrito (D.35). Va en el fragmento (#correo=), que
 * el navegador no manda al servidor ni queda en sus registros; el POS lo lee y lo borra.
 */
export function posUrlCon(email?: string | null): string {
  if (!posUrl || !email) return posUrl;
  return `${posUrl.split('#')[0]}#correo=${encodeURIComponent(email.trim())}`;
}

// APK por plantilla (D.14): omniserv-mobile/scripts/build-plantillas.sh deja una app por
// plantilla (omniserv-<app>.apk) que Caddy sirve en /descargas/plantillas/.
// Con VITE_ANDROID_PLANTILLAS_URL=/descargas/plantillas cada plantilla descarga la suya;
// sin ella se usa la app general (VITE_ANDROID_URL).
// En la PC (pnpm dev) se usan las de ../descargas/plantillas, igual que Windows.
const androidPlantillasUrl: string = (import.meta.env.VITE_ANDROID_PLANTILLAS_URL || (import.meta.env.DEV ? '/descargas/plantillas' : '')).replace(/\/+$/, '');

/** Las apps que se entregan: una por plantilla. El sitio no tiene app propia (D.25). */
export type AppPlantilla = 'salon' | 'mostrador' | 'restaurante' | 'inventario';

/** Qué app corresponde a cada plantilla o giro de la galería. */
const appPorPlantilla: Record<string, AppPlantilla> = {
  'agenda-salon': 'salon',
  'portal-citas': 'salon',
  'pos-mostrador': 'mostrador',
  mostrador: 'mostrador',
  ferreteria: 'mostrador',
  refaccionaria: 'mostrador',
  abarrotes: 'mostrador',
  farmacia: 'mostrador',
  boutique: 'mostrador',
  taller: 'mostrador',
  'pos-restaurante': 'restaurante',
  'menu-qr': 'restaurante',
  'inventario-movil': 'inventario',
  'inventario-admin': 'inventario',
};

export function appDePlantilla(templateId: string | undefined): AppPlantilla | undefined {
  return templateId ? appPorPlantilla[templateId] : undefined;
}

/**
 * La plantilla más cercana a un plan armado a mano (D.25), según sus servicios:
 * con agenda, Salón; con inventario y sin caja, Inventario; si no, Mostrador.
 * Restaurante no tiene un servicio propio: se entrega al elegir esa plantilla o el giro.
 */
export function appCercana(serviceIds: readonly string[]): AppPlantilla {
  const tiene = (id: string) => serviceIds.includes(id);
  if (tiene('agenda')) return 'salon';
  if (tiene('inventario') && !tiene('caja')) return 'inventario';
  return 'mostrador';
}

/** La app de un plan: la de su plantilla o giro y, si no tiene, la más cercana a sus servicios. */
export function appDelPlan(templateIds: readonly (string | undefined)[], serviceIds: readonly string[]): AppPlantilla {
  for (const id of templateIds) {
    const app = appDePlantilla(id);
    if (app) return app;
  }
  return appCercana(serviceIds);
}

/** Enlace de descarga de la app de Android para una plantilla ('' si no está publicada). */
export function androidUrlFor(templateId?: string): string {
  // La APK general sigue existiendo en Android (la mantiene el equipo de la app móvil).
  if (androidPlantillasUrl) return `${androidPlantillasUrl}/omniserv-${appDePlantilla(templateId) ?? 'general'}.apk`;
  return androidUrl;
}

// .exe por plantilla (D.24): omniserv-pos/scripts/build-plantillas-windows.mjs deja un instalador
// por plantilla (OmniServ-<app>-setup.exe) en descargas/windows/. Con
// VITE_WINDOWS_PLANTILLAS_URL=/descargas/windows cada plantilla descarga el suyo. No hay
// instalador general: sin esa variable la web dice "En preparación".
// En la PC (pnpm dev) el servidor sirve ../descargas igual que Caddy (D.28, vite.config.ts).
const windowsPlantillasUrl: string = (import.meta.env.VITE_WINDOWS_PLANTILLAS_URL || (import.meta.env.DEV ? '/descargas/windows' : '')).replace(/\/+$/, '');

/** Hay un .exe por plantilla publicado. */
export const windowsPorPlantilla = Boolean(windowsPlantillasUrl);

/** Enlace del instalador de Windows de una app ('' si no está publicado). */
export function windowsUrlFor(app: AppPlantilla): string {
  return windowsPlantillasUrl ? `${windowsPlantillasUrl}/OmniServ-${app}-setup.exe` : '';
}

/** Nombre con el que se instala cada app (el mismo de la APK y del .exe). */
export const nombreApp: Record<AppPlantilla, string> = {
  salon: 'OmniServ Salón',
  restaurante: 'OmniServ Restaurante',
  mostrador: 'OmniServ Mostrador',
  inventario: 'OmniServ Inventario',
};
