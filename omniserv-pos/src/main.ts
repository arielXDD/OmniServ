import { mount } from 'svelte';
import App from './App.svelte';
import Plataforma from './views/Plataforma.svelte';
import './lib/app.css';
import { registrarPWA } from './lib/pwa.svelte';
import AvisoVersion from './lib/AvisoVersion.svelte';

// POS y gestión del negocio. Las plantillas y "Arma tu plan" están en omniserv-web.

// PWA (D.19, PWA.1): antes de montar, para no perder `beforeinstallprompt`; registra el
// service worker que guarda la app para abrir sin internet.
registrarPWA();

// El panel del superadmin (PA.2) es una app aparte: no carga la sesión ni los datos del negocio.
const isPlatform = location.pathname.replace(/\/+$/, '') === `${import.meta.env.BASE_URL}plataforma`;
mount(isPlatform ? Plataforma : App, { target: document.getElementById('app')! });
// Aviso "Hay una versión nueva" (PWA.4): fuera de la app para verse en cualquier pantalla.
mount(AvisoVersion, { target: document.body });
