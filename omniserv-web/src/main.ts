import { mount } from 'svelte';
import GaleriaPlantillas from './views/GaleriaPlantillas.svelte';
import Legal from './views/Legal.svelte';
import SitioPublico from './views/SitioPublico.svelte';
import NotFound from './views/NotFound.svelte';
import AvisoCookies from './views/AvisoCookies.svelte';
import './lib/app.css';
import './lib/theme.css';

// omniserv-web es la galería de plantillas, "Arma tu plan" y las páginas legales; el POS vive en omniserv-pos.
const path = location.pathname.replace(/\/+$/, '') || '/';
const target = document.getElementById('app')!;
const legal = { '/privacidad': 'privacidad', '/terminos': 'terminos', '/cookies': 'cookies' } as const;
const sitio = new URLSearchParams(location.search).get('sitio');
if ((path === '/' || path === '/index.html') && sitio && /^[a-z0-9][a-z0-9-]{1,62}$/.test(sitio)) {
  // Sitio publicado de un negocio: sin galería ni aviso de la plataforma.
  mount(SitioPublico, { target, props: { slug: sitio } });
} else if (path === '/' || path === '/index.html') {
  mount(GaleriaPlantillas, { target });
} else if (path in legal) {
  mount(Legal, { target, props: { page: legal[path as keyof typeof legal] } });
} else {
  mount(NotFound, { target });
}
if (path !== '/cookies' && !sitio) mount(AvisoCookies, { target: document.body });
