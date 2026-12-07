<script lang="ts">
  // Aviso de versión nueva (PWA.4, C9): el service worker nuevo ya se descargó y espera.
  // "Actualizar" lo activa y la página se recarga con la versión publicada.
  import { RefreshCw } from 'lucide-svelte';
  import { pwa, actualizarVersion } from './pwa.svelte';

  let luego = $state(false);
</script>

{#if pwa.versionNueva && !luego}
  <div class="aviso" role="alert">
    <RefreshCw size={18} />
    <p><strong>Hay una versión nueva</strong> de la app.</p>
    <button type="button" class="si" onclick={actualizarVersion}>Actualizar</button>
    <button type="button" class="no" onclick={() => (luego = true)}>Después</button>
  </div>
{/if}

<style>
  .aviso {
    position: fixed;
    left: 50%;
    bottom: 20px;
    transform: translateX(-50%);
    z-index: 1000;
    display: flex;
    align-items: center;
    gap: 12px;
    max-width: calc(100vw - 32px);
    padding: 12px 14px 12px 16px;
    border-radius: 14px;
    background: #0f172a;
    color: #fff;
    box-shadow: 0 12px 32px rgba(15, 23, 42, 0.3);
    font-size: 0.92rem;
  }
  p { margin: 0; }
  button {
    border: 0;
    border-radius: 10px;
    padding: 8px 12px;
    font: inherit;
    font-weight: 700;
    cursor: pointer;
    white-space: nowrap;
  }
  .si { background: #fff; color: #0f172a; }
  .no { background: transparent; color: #cbd5e1; }
  @media (max-width: 520px) {
    .aviso { flex-wrap: wrap; bottom: 12px; }
  }
</style>
