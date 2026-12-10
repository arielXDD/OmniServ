// Render en el servidor de la ficha pública (PWA.6, C5). Lo compila `pnpm build:ssr`
// (vite build --ssr) a dist-ssr/entry-server.js y lo usa server/ssr.mjs.
import { render } from 'svelte/server';
import FichaNegocio, { type Ficha } from './FichaNegocio.svelte';

export type { Ficha };

export function renderFicha(ficha: Ficha): { head: string; body: string } {
  const { head, body } = render(FichaNegocio, { props: { ficha } });
  return { head, body };
}
