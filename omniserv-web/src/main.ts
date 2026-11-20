import { mount } from 'svelte';
import GaleriaPlantillas from './views/GaleriaPlantillas.svelte';
import NotFound from './views/NotFound.svelte';
import './lib/app.css';
import './lib/theme.css';

// omniserv-web es solo la galería de plantillas y "Arma tu plan"; el POS vive en omniserv-pos.
const path = location.pathname.replace(/\/+$/, '') || '/';
const target = document.getElementById('app')!;
if (path === '/' || path === '/index.html') {
  mount(GaleriaPlantillas, { target });
} else {
  mount(NotFound, { target, props: { onHome: () => location.assign('/') } });
}
