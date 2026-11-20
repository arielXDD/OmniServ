// Reusable customization store & definitions for all templates
export interface Look {
  font: string;
  palette: string;
  ink: string;
  paper: string;
  accent: string;
  radius: number;
  mode: 'foco' | 'lista' | 'tablero';
  // Personalizaciones ampliadas (opcionales: los look antiguos siguen siendo válidos)
  theme?: 'claro' | 'oscuro';
  density?: 'compacto' | 'comodo' | 'amplio';
  buttons?: 'relleno' | 'contorno';
  shadow?: 'plano' | 'suave' | 'elevado';
  businessName: string;
  tagline: string;
  logo: string;
  cover: string;
  features: Record<string, boolean>;
}

export const studioFonts = [
  { id: 'sans', label: 'Plus Jakarta', family: 'var(--font-sans, "Plus Jakarta Sans", sans-serif)' },
  { id: 'mono', label: 'Monoespaciada', family: 'var(--font-mono, "JetBrains Mono", monospace)' },
  { id: 'fraunces', label: 'Fraunces', family: '"Fraunces", Georgia, serif' },
  { id: 'literata', label: 'Literata', family: '"Literata", Georgia, serif' },
  { id: 'newsreader', label: 'Newsreader', family: '"Newsreader", Georgia, serif' },
  { id: 'outfit', label: 'Outfit', family: '"Outfit", sans-serif' },
  { id: 'spacegrotesk', label: 'Space Grotesk', family: '"Space Grotesk", sans-serif' },
  { id: 'dmserif', label: 'DM Serif', family: '"DM Serif Display", Georgia, serif' },
];

export const studioPalettes = [
  // Los id se conservan para que los diseños guardados sigan funcionando; los tonos son más sobrios.
  { id: 'omniserv', label: 'Grafito y azul', ink: '#16181d', paper: '#f5f5f2', accent: '#2b59c3' },
  { id: 'emerald', label: 'Bosque', ink: '#14261d', paper: '#f2f4ef', accent: '#2f6b4f' },
  { id: 'amber', label: 'Barro', ink: '#2b1d12', paper: '#f6f0e6', accent: '#a9561e' },
  { id: 'indigo', label: 'Tinta', ink: '#161a2e', paper: '#f1f2f6', accent: '#3b4cc0' },
  { id: 'rose', label: 'Arcilla', ink: '#2a1416', paper: '#f7f0ee', accent: '#b04a4a' },
  { id: 'teal', label: 'Clínica', ink: '#10292a', paper: '#eef4f3', accent: '#1f7a74' },
  { id: 'violet', label: 'Pizarra', ink: '#1d2329', paper: '#eef0f2', accent: '#4a5d70' },
  { id: 'graphite', label: 'Industrial', ink: '#1c1a17', paper: '#f2f1ee', accent: '#c2531a' },
  { id: 'dark', label: 'Noche', ink: '#ededec', paper: '#141518', accent: '#8fb3ff' },
];

export const studioDensities = [
  { id: 'compacto', label: 'Compacto' },
  { id: 'comodo', label: 'Cómodo' },
  { id: 'amplio', label: 'Amplio' },
] as const;

export const studioButtons = [
  { id: 'relleno', label: 'Relleno' },
  { id: 'contorno', label: 'Contorno' },
] as const;

export const studioShadows = [
  { id: 'plano', label: 'Plano' },
  { id: 'suave', label: 'Suave' },
  { id: 'elevado', label: 'Elevado' },
] as const;

// Campos de personalización ampliados con sus valores por defecto. Se mezclan
// sobre lo que cada plantilla guarde, para que los `look` antiguos sigan válidos.
export const lookExtras: Required<Pick<Look, 'theme' | 'density' | 'buttons' | 'shadow'>> = {
  theme: 'claro',
  density: 'comodo',
  buttons: 'relleno',
  shadow: 'suave',
};

const fontFamilyOf = (id: string) => studioFonts.find((f) => f.id === id)?.family ?? studioFonts[0].family;

export function isDarkPaper(hex: string): boolean {
  const m = /^#?([0-9a-f]{6})$/i.exec(hex.trim());
  if (!m) return false;
  const n = parseInt(m[1], 16);
  const r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255;
  // luminancia relativa aproximada
  return 0.2126 * r + 0.7152 * g + 0.0722 * b < 128;
}

/** Variables CSS que cada plantilla aplica en su elemento raíz (style={lookStyle(look)}). */
export function lookStyle(look: Look): string {
  const theme = look.theme ?? lookExtras.theme;
  const density = look.density ?? lookExtras.density;
  const buttons = look.buttons ?? lookExtras.buttons;
  const shadow = look.shadow ?? lookExtras.shadow;
  const dark = theme === 'oscuro' || isDarkPaper(look.paper);
  const surface = dark
    ? 'color-mix(in srgb, var(--paper) 86%, #ffffff 14%)'
    : '#ffffff';
  const muted = 'color-mix(in srgb, var(--ink) 55%, var(--paper))';
  const line = 'color-mix(in srgb, var(--ink) 18%, var(--paper))';
  const accentInk = isDarkPaper(look.accent) ? '#ffffff' : '#0b1220';
  // shortcut: la densidad se aplica escalando el font-size raíz (afecta tamaños en rem),
  // no los paddings fijos en px; subir a tokens de espaciado si se quiere control fino.
  const fontScale = density === 'compacto' ? '14.5px' : density === 'amplio' ? '17.5px' : '16px';
  const shadowOffset = shadow === 'plano' ? '0px' : shadow === 'elevado' ? '5px' : '3px';
  const btnBg = buttons === 'contorno' ? 'transparent' : 'var(--accent)';
  const btnFg = buttons === 'contorno' ? 'var(--accent)' : accentInk;
  return [
    `--font:${fontFamilyOf(look.font)}`,
    `--ink:${look.ink}`,
    `--paper:${look.paper}`,
    `--accent:${look.accent}`,
    `--accent-ink:${accentInk}`,
    `--radius:${look.radius}px`,
    `--surface:${surface}`,
    `--muted:${muted}`,
    `--line:${line}`,
    `--shadow-offset:${shadowOffset}`,
    `--btn-bg:${btnBg}`,
    `--btn-fg:${btnFg}`,
    `font-size:${fontScale}`,
  ].join(';');
}

/** Atributos data-* para selectores por modo/densidad/etc. */
export function lookData(look: Look): Record<string, string> {
  return {
    'data-mode': look.mode,
    'data-theme': (look.theme ?? lookExtras.theme) === 'oscuro' || isDarkPaper(look.paper) ? 'oscuro' : 'claro',
    'data-density': look.density ?? lookExtras.density,
    'data-buttons': look.buttons ?? lookExtras.buttons,
    'data-shadow': look.shadow ?? lookExtras.shadow,
  };
}

/** Carga un look guardado mezclando defaults (incluye los campos nuevos). */
// Versión del diseño guardado. Un diseño de antes del rediseño de noviembre de 2026 (sin `rev`) conserva
// nombre, eslogan, logo, portada y funciones del negocio, pero toma los colores y letras nuevos.
export const LOOK_REV = 2;
export function migrateLook<T extends Look>(saved: Partial<T> & { rev?: number }, defaults: T): T {
  if ((saved.rev ?? 0) >= LOOK_REV) return { ...defaults, ...lookExtras, ...saved };
  const { businessName, tagline, logo, cover, features } = saved;
  return {
    ...defaults,
    ...(businessName !== undefined && { businessName }),
    ...(tagline !== undefined && { tagline }),
    ...(logo !== undefined && { logo }),
    ...(cover !== undefined && { cover }),
    ...(features && { features: { ...defaults.features, ...features } }),
  };
}

export function loadLook(storageKey: string, defaults: Look): Look {
  try {
    const raw = localStorage.getItem(storageKey);
    if (!raw) return { ...defaults };
    return migrateLook(JSON.parse(raw), defaults);
  } catch {
    return { ...defaults };
  }
}

export function saveLook(storageKey: string, look: Look) {
  try {
    localStorage.setItem(storageKey, JSON.stringify({ ...look, rev: LOOK_REV }));
  } catch {
    /* almacenamiento lleno o modo privado */
  }
}

/** Look para la app móvil: si el tema pedido (oscuro o claro) no coincide con el papel, se invierten tinta y papel. */
export function appLook(look: Look, dark: boolean): Look {
  return dark === isDarkPaper(look.paper) ? look : { ...look, ink: look.paper, paper: look.ink, theme: dark ? 'oscuro' : 'claro' };
}
