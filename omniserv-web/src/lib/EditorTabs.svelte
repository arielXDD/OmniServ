<script lang="ts">
  // Pestañas "Vista previa | Personalizar" para los editores de plantilla en pantallas angostas,
  // donde el panel y la vista previa ya no caben lado a lado. En escritorio no se muestran.
  import { Eye, SlidersHorizontal, PencilLine } from 'lucide-svelte';

  let { tab = $bindable('preview') }: { tab?: 'preview' | 'edit' } = $props();
  let el: HTMLElement;

  function pick(next: 'preview' | 'edit') {
    tab = next;
    // Si ya se bajó en la página, vuelve al inicio de la sección elegida.
    const top = el.getBoundingClientRect().top + window.scrollY;
    if (window.scrollY > top) window.scrollTo({ top });
  }
</script>

<div class="editor-tabs" bind:this={el}>
  <div class="tabs" role="tablist" aria-label="Modo del editor">
    <button type="button" role="tab" aria-selected={tab === 'preview'} onclick={() => pick('preview')}>
      <Eye size={16} aria-hidden="true" /> Vista previa
    </button>
    <button type="button" role="tab" aria-selected={tab === 'edit'} onclick={() => pick('edit')}>
      <SlidersHorizontal size={16} aria-hidden="true" /> Personalizar
    </button>
  </div>
  {#if tab === 'edit'}
    <p class="note" role="status">
      <PencilLine size={15} aria-hidden="true" />
      <span><b>Modo edición.</b> Cambia nombre, logo, colores y módulos; toca <b>Vista previa</b> para ver el resultado.</span>
    </p>
  {/if}
</div>

<style>
  .editor-tabs { display: none; }
  @media (max-width: 960px) {
    .editor-tabs {
      display: block; position: sticky; top: 0; z-index: 40;
      padding: 10px 14px; background: #ffffff; border-bottom: 2px solid #0f172a;
    }
  }
  .tabs {
    display: grid; grid-template-columns: 1fr 1fr; gap: 4px; padding: 4px;
    border: 2px solid #0f172a; border-radius: 12px; background: #f1f5f9;
  }
  .tabs button {
    display: inline-flex; align-items: center; justify-content: center; gap: 7px; min-height: 44px;
    border: 0; border-radius: 8px; background: transparent; cursor: pointer;
    font: inherit; font-size: 0.92rem; font-weight: 700; color: #475569;
    transition: background-color 180ms, color 180ms;
  }
  .tabs button[aria-selected='true'] { background: #0f172a; color: #ffffff; }
  .tabs button:focus-visible { outline: 2px solid #2563eb; outline-offset: 2px; }
  .note {
    display: flex; align-items: flex-start; gap: 8px; margin: 10px 0 0; padding: 9px 11px;
    border: 2px solid #0f172a; border-radius: 10px; background: #fef3c7; color: #0f172a;
    font-size: 0.84rem; line-height: 1.4;
  }
  .note :global(svg) { flex-shrink: 0; margin-top: 1px; }
  @media (prefers-reduced-motion: reduce) { .tabs button { transition: none; } }
</style>
