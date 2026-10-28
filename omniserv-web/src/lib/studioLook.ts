// Reusable customization store & definitions for all templates
export interface Look {
  font: string;
  palette: string;
  ink: string;
  paper: string;
  accent: string;
  radius: number;
  mode: 'foco' | 'lista' | 'tablero';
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
];

export const studioPalettes = [
  { id: 'omniserv', label: 'OmniServ Slate', ink: '#0f172a', paper: '#f8fafc', accent: '#0284c7' },
  { id: 'emerald', label: 'Negocio Verde', ink: '#064e3b', paper: '#f0fdf4', accent: '#059669' },
  { id: 'amber', label: 'Mostrador Cálido', ink: '#451a03', paper: '#fffbeb', accent: '#d97706' },
  { id: 'indigo', label: 'Gestión Pro', ink: '#1e1b4b', paper: '#eef2ff', accent: '#4f46e5' },
  { id: 'dark', label: 'Modo Oscuro', ink: '#f8fafc', paper: '#0f172a', accent: '#38bdf8' },
];

