// Tema claro u oscuro de la web pública: lo elegido se guarda; la primera vez sigue al sistema.
export const THEME_KEY = 'omniserv-galeria-tema';

export function initialTheme(): 'light' | 'dark' {
  try {
    const saved = localStorage.getItem(THEME_KEY);
    if (saved === 'light' || saved === 'dark') return saved;
  } catch { /* almacenamiento bloqueado: se usa el del sistema */ }
  return typeof window !== 'undefined' && window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
}
