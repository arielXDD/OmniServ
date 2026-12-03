// Dónde se abre o descarga cada instalable. El POS vive en otro dominio (APP_DOMAIN);
// Android y Windows se publican aparte. Sin URL, la web dice "En preparación".
export const posUrl: string = import.meta.env.VITE_POS_URL || (import.meta.env.DEV ? 'http://localhost:5174' : '');
export const androidUrl: string = import.meta.env.VITE_ANDROID_URL || '';
export const windowsUrl: string = import.meta.env.VITE_WINDOWS_URL || '';
