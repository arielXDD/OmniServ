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
  { id: 'omniserv', label: 'OmniServ Slate', ink: '#0f172a', paper: '#f8fafc', accent: '#0284c7' },
  { id: 'emerald', label: 'Negocio Verde', ink: '#064e3b', paper: '#f0fdf4', accent: '#059669' },
  { id: 'amber', label: 'Mostrador Cálido', ink: '#451a03', paper: '#fffbeb', accent: '#d97706' },
  { id: 'indigo', label: 'Gestión Pro', ink: '#1e1b4b', paper: '#eef2ff', accent: '#4f46e5' },
  { id: 'rose', label: 'Boutique Rosa', ink: '#4c0519', paper: '#fff1f2', accent: '#e11d48' },
  { id: 'teal', label: 'Clínica Teal', ink: '#042f2e', paper: '#f0fdfa', accent: '#0d9488' },
  { id: 'violet', label: 'Estudio Violeta', ink: '#2e1065', paper: '#f5f3ff', accent: '#7c3aed' },
  { id: 'graphite', label: 'Industrial Grafito', ink: '#1c1917', paper: '#fafaf9', accent: '#ea580c' },
  { id: 'dark', label: 'Modo Oscuro', ink: '#f8fafc', paper: '#0f172a', accent: '#38bdf8' },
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

function isDarkPaper(hex: string): boolean {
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
export function loadLook(storageKey: string, defaults: Look): Look {
  try {
    const raw = localStorage.getItem(storageKey);
    if (!raw) return { ...defaults };
    return { ...defaults, ...lookExtras, ...JSON.parse(raw) };
  } catch {
    return { ...defaults };
  }
}

export function saveLook(storageKey: string, look: Look) {
  try {
    localStorage.setItem(storageKey, JSON.stringify(look));
  } catch {
    /* almacenamiento lleno o modo privado */
  }
}
