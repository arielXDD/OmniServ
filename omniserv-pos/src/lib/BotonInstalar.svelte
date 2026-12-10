<script lang="ts">
  // Botón "Instalar app" (PWA.1, C6). En Chrome/Edge/Android usa el diálogo del navegador;
  // en iPhone explica cómo agregarla a la pantalla de inicio. Ya instalada, no se muestra.
  import { Download, Share } from 'lucide-svelte';
  import { pwa, instalarApp } from './pwa.svelte';

  let { compacto = false }: { compacto?: boolean } = $props();
  let ayudaIOS = $state(false);
</script>

{#if !pwa.instalada && pwa.puedeInstalar}
  <button type="button" class="instalar" class:compacto onclick={instalarApp}>
    <Download size={16} /> Instalar app
  </button>
{:else if !pwa.instalada && pwa.esIOS}
  <button type="button" class="instalar" class:compacto onclick={() => (ayudaIOS = !ayudaIOS)}>
    <Download size={16} /> Instalar en el iPhone
  </button>
  {#if ayudaIOS}
    <p class="ayuda">
      Toca <Share size={14} /> <strong>Compartir</strong> en Safari y luego <strong>Agregar a pantalla de inicio</strong>.
    </p>
  {/if}
{/if}

<style>
  .instalar {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    width: 100%;
    padding: 11px 16px;
    border-radius: 12px;
    border: 1px solid #0f172a;
    background: #0f172a;
    color: #fff;
    font: inherit;
    font-weight: 700;
    cursor: pointer;
  }
  .instalar:hover { background: #1e293b; }
  .instalar.compacto { width: auto; padding: 8px 14px; font-size: 0.85rem; }
  .ayuda {
    margin: 8px 0 0;
    font-size: 0.85rem;
    color: #475569;
    line-height: 1.5;
  }
</style>
