// Dónde se abre o descarga cada instalable. El POS vive en otro dominio (APP_DOMAIN);
// Android y Windows se publican aparte. Sin URL, la web dice "En preparación".
export const posUrl: string = import.meta.env.VITE_POS_URL || (import.meta.env.DEV ? 'http://localhost:5174' : '');
export const androidUrl: string = import.meta.env.VITE_ANDROID_URL || '';
export const windowsUrl: string = import.meta.env.VITE_WINDOWS_URL || '';

// APK por plantilla (D.14): omniserv-mobile/scripts/build-plantillas.sh deja una app por
// plantilla (omniserv-<app>.apk) que Caddy sirve en /descargas/plantillas/.
// Con VITE_ANDROID_PLANTILLAS_URL=/descargas/plantillas cada plantilla descarga la suya;
// sin ella se usa la app general (VITE_ANDROID_URL).
const androidPlantillasUrl: string = (import.meta.env.VITE_ANDROID_PLANTILLAS_URL || '').replace(/\/+$/, '');

export type AppPlantilla = 'general' | 'salon' | 'mostrador' | 'restaurante' | 'inventario';

/** Qué app de Android corresponde a cada plantilla o giro de la galería. */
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
  'pos-restaurante': 'restaurante',
  'menu-qr': 'restaurante',
  'inventario-movil': 'inventario',
  'inventario-admin': 'inventario',
};

export function appDePlantilla(templateId: string | undefined): AppPlantilla {
  return (templateId && appPorPlantilla[templateId]) || 'general';
}

/** Enlace de descarga de la app de Android para una plantilla ('' si no está publicada). */
export function androidUrlFor(templateId?: string): string {
  if (androidPlantillasUrl) return `${androidPlantillasUrl}/omniserv-${appDePlantilla(templateId)}.apk`;
  return androidUrl;
}
