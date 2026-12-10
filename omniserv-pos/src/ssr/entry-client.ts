// Hidratación de la ficha pública (PWA.6, C5): toma el HTML que llegó del servidor y le
// conecta los eventos, sin volver a dibujarlo. Los datos son los mismos que usó el servidor
// (van en <script type="application/json" id="ficha-datos">), así el HTML coincide.
import { hydrate } from 'svelte';
import FichaNegocio, { type Ficha } from './FichaNegocio.svelte';

const datos = document.getElementById('ficha-datos')?.textContent;
const target = document.getElementById('ficha');
if (datos && target) {
  const ficha = JSON.parse(datos) as Ficha;
  hydrate(FichaNegocio, { target, props: { ficha } });
  document.documentElement.dataset.hidratada = 'si';
}
