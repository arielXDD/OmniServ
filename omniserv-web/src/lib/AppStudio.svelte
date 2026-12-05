<script lang="ts" module>
  // Identidad de la app móvil: lo que el negocio ve al instalarla (ícono, nombre, arranque) y cómo se usa.
  export type AppLook = {
    iconShape: 'squircle' | 'round' | 'square';
    iconBg: 'accent' | 'ink' | 'paper';
    iconText: string;
    homeName: string;
    splash: 'accent' | 'ink' | 'paper';
    splashTagline: boolean;
    splashOnOpen: boolean;
    dark: boolean;
    bigText: boolean;
    haptics: boolean;
    tabs: 'labels' | 'icons' | 'floating';
  };
  export const defaultApp = (name: string, dark = false): AppLook => ({
    iconShape: 'squircle', iconBg: 'accent', iconText: initials(name), homeName: name.slice(0, 18),
    splash: 'accent', splashTagline: true, splashOnOpen: true, dark, bigText: false, haptics: true, tabs: 'labels',
  });
  export function initials(name: string) {
    return name.split(/\s+/).filter((w) => w.length > 2 || /^[A-ZÁÉÍÓÚÑ]/.test(w)).slice(0, 2).map((w) => w[0]).join('').toUpperCase() || 'A';
  }
  export function loadApp(id: string, name: string, dark = false): AppLook {
    try {
      const raw = localStorage.getItem(`omniserv.app.${id}`);
      if (raw) return { ...defaultApp(name, dark), ...JSON.parse(raw) };
    } catch { /* sin almacenamiento: valores por defecto */ }
    return defaultApp(name, dark);
  }
</script>

<script lang="ts">
  import { Smartphone, X, Play, RotateCcw } from 'lucide-svelte';
  import { onMount } from 'svelte';

  let { id, app = $bindable(), name, tagline = '', logo = '', ink, paper, accent, hasTabs = false }: {
    id: string; app: AppLook; name: string; tagline?: string; logo?: string; ink: string; paper: string; accent: string; hasTabs?: boolean;
  } = $props();

  let open = $state(false);
  let home = $state(false);
  let splash = $state(false);
  let launching = $state(false);

  $effect(() => {
    try { localStorage.setItem(`omniserv.app.${id}`, JSON.stringify(app)); } catch { /* sin almacenamiento */ }
  });
  const color = (k: AppLook['iconBg']) => (k === 'accent' ? accent : k === 'ink' ? ink : paper);
  const onColor = (k: AppLook['iconBg']) => (k === 'paper' ? ink : k === 'ink' ? paper : '#fff');
  const radius = $derived(app.iconShape === 'round' ? '50%' : app.iconShape === 'square' ? '14%' : '27%');

  function playSplash() {
    splash = true;
    setTimeout(() => (splash = false), 1300);
  }
  function launch() {
    launching = true;
    setTimeout(() => { home = false; launching = false; playSplash(); }, 380);
  }
  onMount(() => {
    if (app.splashOnOpen) playSplash();
    // Vibración corta al tocar botones dentro de la app (si el teléfono la permite).
    const tap = (e: Event) => {
      if (!app.haptics) return;
      const t = e.target as HTMLElement;
      if (t.closest('[data-app-root] button, [data-app-root] [role="button"]')) navigator.vibrate?.(8);
    };
    document.addEventListener('pointerdown', tap);
    return () => document.removeEventListener('pointerdown', tap);
  });
  const patch = (p: Partial<AppLook>) => (app = { ...app, ...p });
  const wall = ['#d7d2c8', '#c5d1cf', '#d9cfcb', '#cfd3dc', '#d3d8c9', '#dad3c3', '#c9cdd6', '#d6cdd0', '#cdd8d3', '#d8d3cc', '#ccd2da'];
</script>

{#snippet icon(size: number)}
  <span class="icon" style="width: {size}px; height: {size}px; border-radius: {radius}; background: {color(app.iconBg)}; color: {onColor(app.iconBg)}; font-size: {size * 0.38}px;">
    {#if logo}<img src={logo} alt="" />{:else}{app.iconText.slice(0, 2)}{/if}
  </span>
{/snippet}

<button type="button" class="launcher" data-studio-launcher onclick={() => (open = !open)} aria-expanded={open}><Smartphone size={17} /> App</button>

{#if open}
  <aside class="panel" aria-label="Personalizar la app">
    <header><h2>Tu app</h2><button type="button" class="x" onclick={() => (open = false)} aria-label="Cerrar"><X size={18} /></button></header>
    <div class="preview">
      {@render icon(64)}
      <span class="home-name">{app.homeName || name}</span>
      <button type="button" class="ghost" onclick={() => { home = true; open = false; }}><Play size={14} /> Ver en el teléfono</button>
    </div>

    <section>
      <h3>Ícono</h3>
      <label class="f"><span>Letras del ícono</span><input value={app.iconText} maxlength="2" oninput={(e) => patch({ iconText: (e.currentTarget as HTMLInputElement).value.toUpperCase() })} /></label>
      <span class="lbl">Forma</span>
      <div class="seg">
        {#each [['squircle', 'Suave'], ['round', 'Círculo'], ['square', 'Recto']] as [v, l] (v)}
          <button type="button" aria-pressed={app.iconShape === v} onclick={() => patch({ iconShape: v as AppLook['iconShape'] })}>{l}</button>
        {/each}
      </div>
      <span class="lbl">Color</span>
      <div class="seg">
        {#each [['accent', 'Acento'], ['ink', 'Oscuro'], ['paper', 'Claro']] as [v, l] (v)}
          <button type="button" aria-pressed={app.iconBg === v} onclick={() => patch({ iconBg: v as AppLook['iconBg'] })}><i style="background: {color(v as AppLook['iconBg'])}"></i>{l}</button>
        {/each}
      </div>
      <label class="f"><span>Nombre bajo el ícono</span><input value={app.homeName} maxlength="18" oninput={(e) => patch({ homeName: (e.currentTarget as HTMLInputElement).value })} /></label>
      {#if logo}<p class="fine">Usa el logo que subiste en "Personalizar".</p>{/if}
    </section>

    <section>
      <h3>Pantalla de arranque</h3>
      <div class="seg">
        {#each [['accent', 'Acento'], ['ink', 'Oscuro'], ['paper', 'Claro']] as [v, l] (v)}
          <button type="button" aria-pressed={app.splash === v} onclick={() => patch({ splash: v as AppLook['splash'] })}>{l}</button>
        {/each}
      </div>
      <label class="check"><input type="checkbox" checked={app.splashTagline} onchange={(e) => patch({ splashTagline: (e.currentTarget as HTMLInputElement).checked })} /> Mostrar el eslogan</label>
      <label class="check"><input type="checkbox" checked={app.splashOnOpen} onchange={(e) => patch({ splashOnOpen: (e.currentTarget as HTMLInputElement).checked })} /> Mostrarla al abrir</label>
      <button type="button" class="ghost" onclick={playSplash}><Play size={14} /> Ver arranque</button>
    </section>

    <section>
      <h3>Uso</h3>
      <label class="check"><input type="checkbox" checked={app.dark} onchange={(e) => patch({ dark: (e.currentTarget as HTMLInputElement).checked })} /> Tema oscuro</label>
      <label class="check"><input type="checkbox" checked={app.bigText} onchange={(e) => patch({ bigText: (e.currentTarget as HTMLInputElement).checked })} /> Letra más grande</label>
      <label class="check"><input type="checkbox" checked={app.haptics} onchange={(e) => patch({ haptics: (e.currentTarget as HTMLInputElement).checked })} /> Vibrar al tocar botones</label>
      {#if hasTabs}
        <span class="lbl">Barra de pestañas</span>
        <div class="seg">
          {#each [['labels', 'Con nombres'], ['icons', 'Solo íconos'], ['floating', 'Flotante']] as [v, l] (v)}
            <button type="button" aria-pressed={app.tabs === v} onclick={() => patch({ tabs: v as AppLook['tabs'] })}>{l}</button>
          {/each}
        </div>
      {/if}
    </section>
    <button type="button" class="ghost" onclick={() => (app = defaultApp(name, app.dark))}><RotateCcw size={14} /> Restablecer la app</button>
  </aside>
{/if}

{#if home}
  <div class="home-wrap" role="presentation" onclick={() => (home = false)}>
    <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
    <div class="phone" role="dialog" aria-modal="true" aria-label="Pantalla de inicio del teléfono" tabindex="-1" onclick={(e) => e.stopPropagation()}>
      <div class="wallpaper" class:zoom={launching}>
        <div class="status"><span>9:41</span><span>5G</span></div>
        <div class="grid">
          {#each wall as c, i (i)}<span class="app-slot"><span class="ph" style="background: {c}"></span><small>&nbsp;</small></span>{/each}
          <button type="button" class="app-slot mine" onclick={launch} aria-label="Abrir {app.homeName || name}">
            {@render icon(58)}
            <small>{app.homeName || name}</small>
          </button>
        </div>
        <p class="tip">Toca el ícono para abrir la app</p>
      </div>
    </div>
  </div>
{/if}

{#if splash}
  <div class="splash" style="background: {color(app.splash)}; color: {onColor(app.splash)}" role="status" aria-label="Abriendo {name}">
    <div class="sp-in">
      {@render icon(96)}
      <strong>{name}</strong>
      {#if app.splashTagline && tagline}<small>{tagline}</small>{/if}
    </div>
  </div>
{/if}

<style>
  .launcher { position: fixed; right: 18px; bottom: 18px; z-index: 90; display: inline-flex; align-items: center; gap: 8px; min-height: 44px; padding: 0 16px; border: 0; border-radius: 999px; background: #111; color: #fff; font: 600 14px system-ui, sans-serif; cursor: pointer; box-shadow: 0 10px 24px -10px rgba(0, 0, 0, 0.5); }
  .launcher:hover { background: #222; }
  .panel { position: fixed; right: 18px; bottom: 72px; z-index: 91; width: min(340px, calc(100vw - 36px)); max-height: calc(100vh - 110px); overflow-y: auto; padding: 16px; background: #fff; color: #18191b; border-radius: 16px; box-shadow: 0 30px 70px -30px rgba(0, 0, 0, 0.5), 0 0 0 1px rgba(0, 0, 0, 0.06); font: 14px 'Inter Tight', system-ui, sans-serif; }
  .panel header { display: flex; justify-content: space-between; align-items: center; }
  .panel h2 { margin: 0; font-size: 17px; }
  .x { display: grid; place-items: center; width: 34px; height: 34px; border: 0; border-radius: 8px; background: transparent; cursor: pointer; }
  .x:hover { background: #f1f1ee; }
  .preview { display: grid; justify-items: center; gap: 8px; margin: 12px 0 4px; padding: 18px; border-radius: 14px; background: linear-gradient(160deg, #d9d4ca, #c6cfd0); }
  .home-name { font-size: 12px; font-weight: 600; color: #1b1b1b; }
  section { display: grid; gap: 8px; padding: 14px 0; border-top: 1px solid #ececea; margin-top: 10px; }
  h3 { margin: 0; font-size: 12px; font-weight: 600; letter-spacing: 0.04em; text-transform: uppercase; color: #5d5f63; }
  .lbl { font-size: 12px; font-weight: 600; color: #3b3d41; }
  .f { display: grid; gap: 5px; font-size: 12px; font-weight: 600; }
  .f input { min-height: 36px; padding: 0 10px; border: 1px solid #e4e4e0; border-radius: 8px; font: 400 14px inherit; box-shadow: none; }
  .seg { display: grid; grid-auto-flow: column; grid-auto-columns: 1fr; gap: 2px; padding: 3px; border-radius: 9px; background: #f1f1ee; }
  .seg button { display: inline-flex; align-items: center; justify-content: center; gap: 5px; min-height: 30px; border: 0; border-radius: 7px; background: transparent; color: #5d5f63; font: 500 12px inherit; cursor: pointer; }
  .seg button[aria-pressed='true'] { background: #fff; color: #18191b; box-shadow: 0 1px 2px rgba(0, 0, 0, 0.12); }
  .seg i { width: 10px; height: 10px; border-radius: 99px; box-shadow: 0 0 0 1px rgba(0, 0, 0, 0.15); }
  .check { display: flex; align-items: center; gap: 8px; cursor: pointer; }
  .check input { width: 16px; height: 16px; accent-color: #18191b; }
  .ghost { display: inline-flex; align-items: center; justify-content: center; gap: 6px; min-height: 36px; padding: 0 12px; border: 1px solid #e4e4e0; border-radius: 8px; background: #fff; color: #18191b; font: 500 13px inherit; cursor: pointer; }
  .ghost:hover { border-color: #c9c9c4; }
  .fine { margin: 0; font-size: 12px; color: #5d5f63; }
  :is(button, input):focus-visible { outline: 2px solid #2563eb; outline-offset: 2px; }

  .icon { display: inline-grid; place-items: center; overflow: hidden; font-weight: 700; letter-spacing: -0.02em; box-shadow: 0 6px 14px -8px rgba(0, 0, 0, 0.45), inset 0 0 0 0.5px rgba(0, 0, 0, 0.12); font-family: system-ui, sans-serif; }
  .icon img { width: 100%; height: 100%; object-fit: cover; }

  .home-wrap { position: fixed; inset: 0; z-index: 95; display: grid; place-items: center; background: rgba(10, 10, 10, 0.55); }
  .phone { width: 340px; height: 700px; border: 10px solid #0d0e0c; border-radius: 50px; overflow: hidden; box-shadow: 0 40px 80px -30px rgba(0, 0, 0, 0.7); }
  .wallpaper { position: relative; height: 100%; padding: 14px 20px; background: radial-gradient(120% 80% at 20% 0%, #e7d9c4, transparent 60%), radial-gradient(100% 80% at 100% 100%, #a8bfc2, transparent 60%), #c9c3b8; transition: transform 380ms cubic-bezier(0.3, 0.7, 0.3, 1), opacity 380ms; }
  .wallpaper.zoom { transform: scale(1.6); opacity: 0; }
  .status { display: flex; justify-content: space-between; font: 600 13px system-ui, sans-serif; color: #1b1b1b; }
  .grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 22px 10px; margin-top: 34px; }
  .app-slot { display: flex; flex-direction: column; align-items: center; gap: 6px; padding: 0; border: 0; background: none; font: inherit; }
  .app-slot .ph { width: 58px; height: 58px; border-radius: 27%; opacity: 0.85; box-shadow: inset 0 0 0 0.5px rgba(0, 0, 0, 0.08); }
  .app-slot small { font: 500 11px system-ui, sans-serif; color: #1b1b1b; max-width: 72px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .mine { cursor: pointer; }
  .mine:active :global(.icon) { transform: scale(0.92); }
  .tip { position: absolute; left: 0; right: 0; bottom: 30px; margin: 0; text-align: center; font: 500 13px system-ui, sans-serif; color: #1b1b1b; opacity: 0.75; }

  .splash { position: fixed; inset: 0; z-index: 99; display: grid; place-items: center; animation: fadeout 1300ms ease forwards; pointer-events: none; }
  .sp-in { display: grid; justify-items: center; gap: 12px; animation: pop 700ms cubic-bezier(0.2, 0.9, 0.3, 1.2) both; font-family: system-ui, sans-serif; }
  .sp-in strong { font-size: 22px; letter-spacing: -0.02em; }
  .sp-in small { font-size: 14px; opacity: 0.8; }
  @keyframes pop { from { transform: scale(0.7); opacity: 0; } to { transform: none; opacity: 1; } }
  @keyframes fadeout { 0%, 75% { opacity: 1; } 100% { opacity: 0; } }
  @media (prefers-reduced-motion: reduce) { .splash, .sp-in { animation: none; } .wallpaper { transition: none; } }
</style>
