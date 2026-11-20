import { mount } from 'svelte';
import GaleriaPlantillas from './views/GaleriaPlantillas.svelte';
import Legal from './views/Legal.svelte';
import NotFound from './views/NotFound.svelte';
import AvisoCookies from './views/AvisoCookies.svelte';
import './lib/app.css';
import './lib/theme.css';

// omniserv-web es la galería de plantillas, "Arma tu plan" y las páginas legales; el POS vive en omniserv-pos.
const path = location.pathname.replace(/\/+$/, '') || '/';
const target = document.getElementById('app')!;
const legal = { '/privacidad': 'privacidad', '/terminos': 'terminos', '/cookies': 'cookies' } as const;
if (path === '/' || path === '/index.html') {
  mount(GaleriaPlantillas, { target });
} else if (path in legal) {
  mount(Legal, { target, props: { page: legal[path as keyof typeof legal] } });
} else {
  mount(NotFound, { target });
}
if (path !== '/cookies') mount(AvisoCookies, { target: document.body });
