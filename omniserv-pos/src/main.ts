import { mount } from 'svelte';
import App from './App.svelte';
import Plataforma from './views/Plataforma.svelte';
import './lib/app.css';

// POS y gestión del negocio. Las plantillas y "Arma tu plan" están en omniserv-web.

// El panel del superadmin (PA.2) es una app aparte: no carga la sesión ni los datos del negocio.
const isPlatform = location.pathname.replace(/\/+$/, '') === '/plataforma';
mount(isPlatform ? Plataforma : App, { target: document.getElementById('app')! });
