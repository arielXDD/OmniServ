<script lang="ts">
  import type { Snippet } from 'svelte';
  import { ShoppingBag } from 'lucide-svelte';
  import { abrirPlan, tap } from './app';

  // Armazón común de las apps: encabezado con el negocio y la bolsa del plan (arriba, a la derecha)
  // y las secciones como pestañas arriba (en carrusel si no caben). No hay barra de abajo.
  type Tab = { id: string; label: string; icon?: typeof ShoppingBag; badge?: number };
  let {
    name, subtitle = '', mark, theme, tabs = [], tab = $bindable(''), children, sub,
  }: {
    name: string;
    subtitle?: string;
    /** Letra o icono del logo. */
    mark: string;
    /** Variables de color: --ink, --paper, --surface, --line, --muted, --accent, --on-accent. */
    theme: Record<string, string>;
    tabs?: Tab[];
    tab?: string;
    children: Snippet;
    /** Fila extra bajo las pestañas (filtros, días…), fija con el encabezado. */
    sub?: Snippet;
  } = $props();

  const style = $derived(Object.entries(theme).map(([k, v]) => `${k}:${v}`).join(';'));
  let tabsEl = $state<HTMLElement>();

  // La pestaña elegida se desplaza a la vista cuando el carrusel no cabe en la pantalla.
  $effect(() => {
    const el = tabsEl?.querySelector<HTMLElement>(`[data-tab="${tab}"]`);
    el?.scrollIntoView({ block: 'nearest', inline: 'center', behavior: 'smooth' });
  });
</script>

<div class="app" {style}>
  <header class="top">
    <div class="row">
      <span class="mark" aria-hidden="true">{mark}</span>
      <span class="who">
        <strong>{name}</strong>
        {#if subtitle}<small>{subtitle}</small>{/if}
      </span>
      <button type="button" class="bag" onclick={() => { tap(); abrirPlan(); }} aria-label="Mi plan: ver y actualizar">
        <ShoppingBag size={20} />
        <span>Mi plan</span>
      </button>
    </div>
    {#if tabs.length}
      <nav class="tabs" aria-label="Secciones" bind:this={tabsEl}>
        {#each tabs as t (t.id)}
          {@const I = t.icon}
          <button type="button" data-tab={t.id} class:on={tab === t.id} aria-current={tab === t.id ? 'page' : undefined} onclick={() => { tap(); tab = t.id; }}>
            {#if I}<I size={17} />{/if}
            <span>{t.label}</span>
            {#if t.badge}<b>{t.badge}</b>{/if}
          </button>
        {/each}
      </nav>
    {/if}
    {#if sub}<div class="sub">{@render sub()}</div>{/if}
  </header>
  <main class="body">{@render children()}</main>
</div>

<style>
  :global(html), :global(body) { margin: 0; padding: 0; overscroll-behavior-y: none; -webkit-text-size-adjust: 100%; text-size-adjust: 100%; }
  :global(body) { touch-action: pan-x pan-y; -webkit-tap-highlight-color: transparent; }
  .app {
    --r: 16px;
    min-height: 100dvh; display: flex; flex-direction: column;
    background: var(--paper); color: var(--ink);
    font-family: 'Plus Jakarta Sans', system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif;
    font-size: 1rem; line-height: 1.35;
  }
  .app :global(:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }

  .top { position: sticky; top: 0; z-index: 30; background: var(--surface); border-bottom: 1px solid var(--line); }
  .row { display: flex; align-items: center; gap: 12px; padding: 12px 16px 10px; }
  .mark {
    flex: none; display: grid; place-items: center; width: 42px; height: 42px; border-radius: 12px;
    background: var(--accent); color: var(--on-accent); font-weight: 800; font-size: 1.15rem;
  }
  .who { flex: 1; min-width: 0; display: grid; }
  .who strong { font-size: 1.12rem; font-weight: 800; letter-spacing: -0.01em; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .who small { font-size: 0.82rem; color: var(--muted); overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .bag {
    flex: none; display: inline-flex; align-items: center; gap: 7px; min-height: 44px; padding: 0 14px;
    border: 1px solid var(--line); border-radius: 999px; background: var(--paper); cursor: pointer; font-weight: 700; font-size: 0.9rem;
  }
  .bag:active { transform: scale(0.96); }

  .tabs {
    display: flex; gap: 4px; padding: 0 10px; overflow-x: auto; scroll-snap-type: x proximity; scrollbar-width: none;
  }
  .tabs::-webkit-scrollbar { display: none; }
  .tabs button {
    position: relative; flex: none; scroll-snap-align: start; display: inline-flex; align-items: center; gap: 7px;
    min-height: 46px; padding: 0 12px; border: 0; background: none; cursor: pointer; color: var(--muted); font-weight: 600; font-size: 0.95rem; white-space: nowrap;
  }
  .tabs button.on { color: var(--ink); }
  .tabs button.on::after { content: ''; position: absolute; left: 10px; right: 10px; bottom: 0; height: 3px; border-radius: 3px 3px 0 0; background: var(--accent); }
  .tabs b { min-width: 20px; height: 20px; padding: 0 6px; border-radius: 999px; background: var(--accent); color: var(--on-accent); font-size: 0.72rem; display: inline-grid; place-items: center; }
  .sub { padding: 0 0 10px; }
  .body { flex: 1; width: 100%; max-width: 900px; margin: 0 auto; padding: 14px 16px 32px; }
</style>
