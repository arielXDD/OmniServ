import { mount } from 'svelte';
import App from './App.svelte';
import Plataforma from './views/Plataforma.svelte';
import './lib/app.css';
import { isTauriEnvironment } from './lib/native';

// POS y gestión del negocio. Las plantillas y "Arma tu plan" están en omniserv-web.

// El panel del superadmin (PA.2) es una app aparte: no carga la sesión ni los datos del negocio.
const isPlatform = location.pathname.replace(/\/+$/, '') === `${import.meta.env.BASE_URL}plataforma`;
mount(isPlatform ? Plataforma : App, { target: document.getElementById('app')! });

// PWA (D.19): el service worker guarda la app para que abra sin internet. En la app de
// escritorio no hace falta (los archivos ya vienen dentro) y en desarrollo estorbaría a Vite.
if (import.meta.env.PROD && !isTauriEnvironment() && 'serviceWorker' in navigator) {
  // En /negocio/ (modo presentación, D.30) el service worker y su alcance van bajo esa ruta.
  navigator.serviceWorker.register(`${import.meta.env.BASE_URL}sw.js`, { scope: import.meta.env.BASE_URL }).catch((err) => console.warn('No se pudo registrar el service worker:', err));
}
