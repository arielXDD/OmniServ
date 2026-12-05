<script lang="ts">
  import type { AppId } from './app';
  import './apps.css';

  // /?app=<plantilla>: la app tal como la recibe el dueño, para empaquetarla en Android (D.16).
  let { id }: { id: AppId } = $props();
  const vistas = {
    salon: () => import('./AppSalon.svelte'),
    restaurante: () => import('./AppRestaurante.svelte'),
    mostrador: () => import('./AppMostrador.svelte'),
    inventario: () => import('./AppInventario.svelte'),
  } satisfies Record<AppId, () => Promise<unknown>>;
</script>

{#await vistas[id]()}
  <div class="cargando" role="status" aria-label="Abriendo la app"><span></span></div>
{:then { default: Vista }}
  <Vista />
{/await}

<style>
  .cargando { position: fixed; inset: 0; display: grid; place-items: center; }
  .cargando span { width: 36px; height: 36px; border-radius: 50%; border: 3px solid #ddd; border-top-color: #555; animation: girar 0.8s linear infinite; }
  @keyframes girar { to { transform: rotate(360deg); } }
</style>
