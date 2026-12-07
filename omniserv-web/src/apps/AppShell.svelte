<script lang="ts">
  import type { Snippet } from 'svelte';
  import { ShoppingBag } from 'lucide-svelte';
  import { abrirPlan, tap } from './app';

  // Armazón común de las apps.
  // En el teléfono: encabezado con el negocio y "Mi plan" arriba, y las secciones como pestañas
  // (en carrusel si no caben). No hay barra de abajo.
  // En la computadora (.exe o navegador, 1024 px o más; D.26): barra lateral con el negocio, las
  // secciones y "Mi plan", y arriba del contenido el título de la sección con sus filtros.
  type Tab = { id: string; label: string; icon?: typeof ShoppingBag; badge?: number };
  let {
    name, subtitle = '', mark, theme, tabs = [], tab = $bindable(''), children, sub, aside,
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
    /** Panel a la derecha en la computadora (p. ej., el ticket de la caja). En el teléfono no se muestra. */
    aside?: Snippet;
  } = $props();

  const style = $derived(Object.entries(theme).map(([k, v]) => `${k}:${v}`).join(';'));
  const actual = $derived(tabs.find((t) => t.id === tab));
  let tabsEl = $state<HTMLElement>();

  // La pestaña elegida se desplaza a la vista cuando el carrusel no cabe en la pantalla.
  $effect(() => {
    const el = tabsEl?.querySelector<HTMLElement>(`[data-tab="${tab}"]`);
    el?.scrollIntoView({ block: 'nearest', inline: 'center', behavior: 'smooth' });
  });

  function ir(id: string) { tap(); tab = id; }
</script>

{#snippet marca()}
  <span class="mark" aria-hidden="true">{mark}</span>
  <span class="who">
    <strong>{name}</strong>
    {#if subtitle}<small>{subtitle}</small>{/if}
  </span>
{/snippet}

<div class="app" {style}>
  <!-- Computadora: barra lateral. -->
  <aside class="side" aria-label="Menú de {name}">
    <div class="side-brand">{@render marca()}</div>
    {#if tabs.length}
      <nav class="side-nav" aria-label="Secciones">
        {#each tabs as t (t.id)}
          {@const I = t.icon}
          <button type="button" class:on={tab === t.id} aria-current={tab === t.id ? 'page' : undefined} onclick={() => ir(t.id)}>
            {#if I}<I size={19} />{/if}
            <span>{t.label}</span>
            {#if t.badge}<b>{t.badge}</b>{/if}
          </button>
        {/each}
      </nav>
    {/if}
    <button type="button" class="side-plan" onclick={() => { tap(); abrirPlan(); }}>
      <ShoppingBag size={19} />
      <span><strong>Mi plan</strong><small>Tu negocio y tus funciones</small></span>
    </button>
  </aside>

  <div class="col">
    <header class="top">
      <!-- Teléfono: negocio y "Mi plan". -->
      <div class="row">
        {@render marca()}
        <button type="button" class="bag" onclick={() => { tap(); abrirPlan(); }} aria-label="Mi plan: ver y actualizar">
          <ShoppingBag size={20} />
          <span>Mi plan</span>
        </button>
      </div>
      {#if tabs.length}
        <nav class="tabs" aria-label="Secciones" bind:this={tabsEl}>
          {#each tabs as t (t.id)}
            {@const I = t.icon}
            <button type="button" data-tab={t.id} class:on={tab === t.id} aria-current={tab === t.id ? 'page' : undefined} onclick={() => ir(t.id)}>
              {#if I}<I size={17} />{/if}
              <span>{t.label}</span>
              {#if t.badge}<b>{t.badge}</b>{/if}
            </button>
          {/each}
        </nav>
      {/if}
      <!-- Computadora: título de la sección. -->
      <div class="titulo">
        <h1>{actual?.label ?? name}</h1>
        {#if !actual && subtitle}<small>{subtitle}</small>{/if}
      </div>
      {#if sub}<div class="sub">{@render sub()}</div>{/if}
    </header>
    <main class="body">{@render children()}</main>
  </div>
  {#if aside}<aside class="panel">{@render aside()}</aside>{/if}
</div>

<style>
  :global(html), :global(body) { margin: 0; padding: 0; overscroll-behavior-y: none; -webkit-text-size-adjust: 100%; text-size-adjust: 100%; }
  :global(body) { touch-action: pan-x pan-y; -webkit-tap-highlight-color: transparent; }
  .app {
    --r: 16px;
    min-height: 100dvh; display: flex;
    background: var(--paper); color: var(--ink);
    font-family: 'Plus Jakarta Sans', system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif;
    font-size: 1rem; line-height: 1.35;
  }
  .app :global(:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }
  .col { flex: 1; min-width: 0; display: flex; flex-direction: column; }

  .mark {
    flex: none; display: grid; place-items: center; width: 42px; height: 42px; border-radius: 12px;
    background: var(--accent); color: var(--on-accent); font-weight: 800; font-size: 1.15rem;
    box-shadow: inset 0 -2px 0 rgba(0, 0, 0, 0.12);
  }
  .who { flex: 1; min-width: 0; display: grid; }
  .who strong { font-size: 1.12rem; font-weight: 800; letter-spacing: -0.01em; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .who small { font-size: 0.82rem; color: var(--muted); overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }

  /* ——— Teléfono y tableta ——— */
  .side, .titulo { display: none; }
  /* Márgenes seguros del iPhone (muesca, barra de inicio); en el resto valen 0. */
  .top { position: sticky; top: 0; z-index: 30; background: var(--surface); border-bottom: 1px solid var(--line); padding-top: env(safe-area-inset-top); }
  .row { display: flex; align-items: center; gap: 12px; padding: 12px max(16px, env(safe-area-inset-right)) 10px max(16px, env(safe-area-inset-left)); }
  .bag {
    flex: none; display: inline-flex; align-items: center; gap: 7px; min-height: 44px; padding: 0 14px;
    border: 1px solid var(--line); border-radius: 999px; background: var(--paper); cursor: pointer; font-weight: 700; font-size: 0.9rem;
  }
  .bag:active { transform: scale(0.96); }

  .tabs { display: flex; gap: 4px; padding: 0 10px; overflow-x: auto; scroll-snap-type: x proximity; scrollbar-width: none; }
  .tabs::-webkit-scrollbar { display: none; }
  .tabs button {
    position: relative; flex: none; scroll-snap-align: start; display: inline-flex; align-items: center; gap: 7px;
    min-height: 46px; padding: 0 12px; border: 0; background: none; cursor: pointer; color: var(--muted); font-weight: 600; font-size: 0.95rem; white-space: nowrap;
  }
  .tabs button.on { color: var(--ink); }
  .tabs button.on::after { content: ''; position: absolute; left: 10px; right: 10px; bottom: 0; height: 3px; border-radius: 3px 3px 0 0; background: var(--accent); }
  .app :is(.tabs, .side-nav) b { min-width: 20px; height: 20px; padding: 0 6px; border-radius: 999px; background: var(--accent); color: var(--on-accent); font-size: 0.72rem; display: inline-grid; place-items: center; }
  .sub { padding: 0 0 10px; }
  .body {
    flex: 1; min-width: 0; width: 100%; box-sizing: border-box; max-width: 900px; margin: 0 auto;
    padding: 14px max(16px, env(safe-area-inset-right)) calc(32px + env(safe-area-inset-bottom)) max(16px, env(safe-area-inset-left));
  }
  .panel { display: none; }

  /* ——— Computadora (D.26) ——— */
  @media (min-width: 1024px) {
    .side {
      position: sticky; top: 0; height: 100dvh; flex: none; width: 248px; display: flex; flex-direction: column; gap: 18px;
      padding: 18px 14px; background: var(--surface); border-right: 1px solid var(--line);
    }
    .side-brand { display: flex; align-items: center; gap: 12px; padding: 4px 6px 14px; border-bottom: 1px solid var(--line); }
    .side-brand .who strong { font-size: 1.02rem; white-space: normal; line-height: 1.2; }
    .side-brand .who small { font-size: 0.78rem; white-space: normal; margin-top: 2px; }
    .side-nav { display: grid; gap: 2px; }
    .side-nav button {
      display: flex; align-items: center; gap: 12px; min-height: 44px; padding: 0 12px; border: 0; border-radius: 10px;
      background: none; cursor: pointer; color: var(--muted); font-weight: 600; font-size: 0.95rem; text-align: left;
      transition: background-color 120ms ease, color 120ms ease;
    }
    .side-nav button span { flex: 1; }
    .side-nav button:hover { background: color-mix(in srgb, var(--ink) 5%, transparent); color: var(--ink); }
    .side-nav button.on { background: color-mix(in srgb, var(--accent) 12%, var(--surface)); color: var(--accent); font-weight: 700; }
    .side-plan {
      margin-top: auto; display: flex; align-items: center; gap: 12px; padding: 12px; border: 1px solid var(--line); border-radius: 12px;
      background: var(--paper); cursor: pointer; text-align: left; transition: border-color 120ms ease;
    }
    .side-plan:hover { border-color: var(--accent); }
    .side-plan span { display: grid; }
    .side-plan strong { font-size: 0.92rem; }
    .side-plan small { font-size: 0.75rem; color: var(--muted); }

    .row, .tabs { display: none; }
    .top { background: color-mix(in srgb, var(--paper) 88%, transparent); backdrop-filter: blur(10px); border-bottom: 1px solid var(--line); }
    .titulo { display: flex; align-items: baseline; gap: 12px; padding: 18px 28px 12px; }
    .titulo h1 { margin: 0; font-size: 1.45rem; font-weight: 800; letter-spacing: -0.02em; }
    .titulo small { color: var(--muted); font-size: 0.9rem; }
    .sub { padding: 0 28px 12px; }
    .sub :global(.carousel) { margin: 0; padding: 2px 0; }
    .body { max-width: 1280px; margin: 0; padding: 22px 28px 40px; }
    .panel {
      display: flex; flex-direction: column; position: sticky; top: 0; height: 100dvh; flex: none; width: 380px;
      border-left: 1px solid var(--line); background: var(--surface);
    }
  }
</style>
