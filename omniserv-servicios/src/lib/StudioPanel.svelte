<script lang="ts">
  import {
    Sliders, Type, Palette, Layout, CheckSquare, Building2, Check,
    RotateCcw, Trash2, X, Sun, Moon, Square, Columns, Sparkles,
  } from 'lucide-svelte';
  import {
    studioFonts, studioPalettes, studioDensities, studioButtons, studioShadows,
    type Look,
  } from './studioLook';

  interface Props {
    look: Look;
    featureCatalog?: { id: string; label: string }[];
    onReset: () => void;
    title?: string;
  }

  let { look = $bindable(), featureCatalog = [], onReset, title = 'Personalizar plantilla' }: Props = $props();

  let open = $state(false);
  let imageError = $state('');

  function patch(partial: Partial<Look>) {
    look = { ...look, ...partial };
  }

  function applyPalette(id: string) {
    const p = studioPalettes.find((item) => item.id === id);
    if (!p) return;
    patch({ palette: p.id, ink: p.ink, paper: p.paper, accent: p.accent });
  }

  function toggleFeature(id: string) {
    const current = look.features[id] !== false;
    patch({ features: { ...look.features, [id]: !current } });
  }

  function onImage(kind: 'logo' | 'cover', file?: File) {
    imageError = '';
    if (!file) return;
    if (file.size > 1_500_000) {
      imageError = 'La imagen debe pesar menos de 1.5 MB para guardarse en la plantilla.';
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      if (typeof reader.result === 'string') patch(kind === 'logo' ? { logo: reader.result } : { cover: reader.result });
    };
    reader.readAsDataURL(file);
  }

  const on = (id: string) => look.features[id] !== false;
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,560;9..144,680&family=Literata:opsz,wght@7..72,560;7..72,680&family=Newsreader:opsz,wght@6..72,500;6..72,650&family=Outfit:wght@500;700&family=Space+Grotesk:wght@500;700&family=DM+Serif+Display&display=swap" />
</svelte:head>

<button type="button" class="studio-launcher" class:hidden={open} onclick={() => (open = true)} title="Personalizar">
  <Sliders size={18} />
  <span>Personalizar</span>
</button>

{#if open}
  <!-- backdrop invisible para cerrar al tocar fuera -->
  <div class="studio-scrim" onclick={() => (open = false)} role="presentation"></div>
{/if}

<aside class="studio-panel" class:open>
  <header class="sp-head">
    <div class="sp-head-title">
      <span class="sp-badge"><Sparkles size={15} /></span>
      <div>
        <h2>{title}</h2>
        <p>Identidad, colores, tipografía y módulos en vivo.</p>
      </div>
    </div>
    <button type="button" class="sp-x" onclick={() => (open = false)} title="Cerrar"><X size={18} /></button>
  </header>

  <div class="sp-body">
    <!-- Identidad -->
    <section class="sp-card">
      <h3><Building2 size={14} /> Identidad del negocio</h3>
      <label class="sp-field">
        <span>Nombre comercial</span>
        <input class="sp-input" maxlength="48" value={look.businessName}
          oninput={(e) => patch({ businessName: (e.currentTarget as HTMLInputElement).value })} placeholder="Mi Negocio" />
      </label>
      <label class="sp-field">
        <span>Eslogan / encabezado</span>
        <input class="sp-input" maxlength="64" value={look.tagline}
          oninput={(e) => patch({ tagline: (e.currentTarget as HTMLInputElement).value })} placeholder="Tu frase aquí" />
      </label>
      <div class="sp-field">
        <span>Logo</span>
        <div class="sp-file-row">
          <input type="file" accept="image/*" class="sp-file" onchange={(e) => onImage('logo', (e.currentTarget as HTMLInputElement).files?.[0])} />
          {#if look.logo}<button type="button" class="sp-del" onclick={() => patch({ logo: '' })} title="Quitar logo"><Trash2 size={13} /></button>{/if}
        </div>
      </div>
      <div class="sp-field">
        <span>Portada / cabecera</span>
        <div class="sp-file-row">
          <input type="file" accept="image/*" class="sp-file" onchange={(e) => onImage('cover', (e.currentTarget as HTMLInputElement).files?.[0])} />
          {#if look.cover}<button type="button" class="sp-del" onclick={() => patch({ cover: '' })} title="Quitar portada"><Trash2 size={13} /></button>{/if}
        </div>
      </div>
      {#if imageError}<p class="sp-err">{imageError}</p>{/if}
    </section>

    <!-- Tipografía -->
    <section class="sp-card">
      <h3><Type size={14} /> Tipografía</h3>
      <div class="sp-grid">
        {#each studioFonts as font (font.id)}
          <button type="button" class="sp-choice" class:on={look.font === font.id}
            style:font-family={font.family} onclick={() => patch({ font: font.id })}>
            {#if look.font === font.id}<Check size={12} />{/if}<span>{font.label}</span>
          </button>
        {/each}
      </div>
    </section>

    <!-- Paletas -->
    <section class="sp-card">
      <h3><Palette size={14} /> Paleta de colores</h3>
      <div class="sp-palettes">
        {#each studioPalettes as p (p.id)}
          <button type="button" class="sp-pal" class:on={look.palette === p.id} onclick={() => applyPalette(p.id)} title={p.label}>
            <span class="sp-swatches">
              <span style:background={p.paper}></span>
              <span style:background={p.ink}></span>
              <span style:background={p.accent}></span>
            </span>
            <span class="sp-pal-name">{p.label}</span>
          </button>
        {/each}
      </div>
      <div class="sp-pickers">
        <span class="sp-sublabel">Ajuste manual</span>
        <div class="sp-pickers-row">
          <label class="sp-chip"><span>Texto</span><input type="color" value={look.ink} oninput={(e) => patch({ palette: 'custom', ink: (e.currentTarget as HTMLInputElement).value })} /></label>
          <label class="sp-chip"><span>Fondo</span><input type="color" value={look.paper} oninput={(e) => patch({ palette: 'custom', paper: (e.currentTarget as HTMLInputElement).value })} /></label>
          <label class="sp-chip"><span>Acento</span><input type="color" value={look.accent} oninput={(e) => patch({ palette: 'custom', accent: (e.currentTarget as HTMLInputElement).value })} /></label>
        </div>
      </div>
    </section>

    <!-- Tema claro/oscuro -->
    <section class="sp-card">
      <h3><Sun size={14} /> Tema</h3>
      <div class="sp-grid">
        <button type="button" class="sp-choice" class:on={(look.theme ?? 'claro') === 'claro'} onclick={() => patch({ theme: 'claro' })}><Sun size={13} /> Claro</button>
        <button type="button" class="sp-choice" class:on={look.theme === 'oscuro'} onclick={() => patch({ theme: 'oscuro' })}><Moon size={13} /> Oscuro</button>
      </div>
    </section>

    <!-- Densidad -->
    <section class="sp-card">
      <h3><Columns size={14} /> Densidad</h3>
      <div class="sp-grid sp-grid-3">
        {#each studioDensities as d (d.id)}
          <button type="button" class="sp-choice" class:on={(look.density ?? 'comodo') === d.id} onclick={() => patch({ density: d.id })}>
            {#if (look.density ?? 'comodo') === d.id}<Check size={12} />{/if}{d.label}
          </button>
        {/each}
      </div>
    </section>

    <!-- Estilo de botones -->
    <section class="sp-card">
      <h3><Square size={14} /> Estilo de botones</h3>
      <div class="sp-grid">
        {#each studioButtons as b (b.id)}
          <button type="button" class="sp-choice" class:on={(look.buttons ?? 'relleno') === b.id} onclick={() => patch({ buttons: b.id })}>
            {#if (look.buttons ?? 'relleno') === b.id}<Check size={12} />{/if}{b.label}
          </button>
        {/each}
      </div>
    </section>

    <!-- Sombras -->
    <section class="sp-card">
      <h3><Layout size={14} /> Sombras</h3>
      <div class="sp-grid sp-grid-3">
        {#each studioShadows as s (s.id)}
          <button type="button" class="sp-choice" class:on={(look.shadow ?? 'suave') === s.id} onclick={() => patch({ shadow: s.id })}>
            {#if (look.shadow ?? 'suave') === s.id}<Check size={12} />{/if}{s.label}
          </button>
        {/each}
      </div>
    </section>

    <!-- Bordes -->
    <section class="sp-card">
      <h3><Square size={14} /> Bordes</h3>
      <div class="sp-grid sp-grid-3">
        <button type="button" class="sp-choice" class:on={look.radius === 0} onclick={() => patch({ radius: 0 })}>Recto</button>
        <button type="button" class="sp-choice" class:on={look.radius === 6} onclick={() => patch({ radius: 6 })}>Suave</button>
        <button type="button" class="sp-choice" class:on={look.radius === 14} onclick={() => patch({ radius: 14 })}>Curvo</button>
      </div>
    </section>

    <!-- Módulos -->
    {#if featureCatalog.length}
      <section class="sp-card">
        <h3><CheckSquare size={14} /> Secciones activas</h3>
        <div class="sp-checks">
          {#each featureCatalog as feat (feat.id)}
            <label class="sp-check" class:active={on(feat.id)}>
              <input type="checkbox" checked={on(feat.id)} onchange={() => toggleFeature(feat.id)} />
              <span class="sp-box">{#if on(feat.id)}✓{/if}</span>
              <span>{feat.label}</span>
            </label>
          {/each}
        </div>
      </section>
    {/if}

    <button type="button" class="sp-reset" onclick={onReset}><RotateCcw size={14} /> Restablecer diseño</button>
  </div>
</aside>

<style>
  .studio-launcher {
    position: fixed;
    left: 18px;
    bottom: 18px;
    z-index: 1400;
    display: inline-flex;
    align-items: center;
    gap: 8px;
    padding: 10px 16px;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 999px;
    font-size: 13px;
    font-weight: 800;
    font-family: 'Plus Jakarta Sans', system-ui, sans-serif;
    box-shadow: 3px 3px 0 rgba(2, 132, 199, 0.9);
    cursor: pointer;
    transition: transform 0.15s ease;
  }
  .studio-launcher:hover { transform: translateY(-2px); }
  .studio-launcher.hidden { display: none; }

  .studio-scrim { position: fixed; inset: 0; z-index: 1399; background: rgba(15, 23, 42, 0.25); }

  .studio-panel {
    position: fixed;
    top: 0;
    left: 0;
    height: 100vh;
    width: min(360px, 90vw);
    background: #f8fafc;
    color: #0f172a;
    border-right: 2px solid #0f172a;
    box-shadow: 6px 0 24px rgba(15, 23, 42, 0.18);
    transform: translateX(-104%);
    transition: transform 0.25s ease;
    z-index: 1401;
    display: flex;
    flex-direction: column;
    font-family: 'Plus Jakarta Sans', system-ui, sans-serif;
  }
  .studio-panel.open { transform: translateX(0); }

  .sp-head {
    display: flex;
    align-items: flex-start;
    justify-content: space-between;
    gap: 10px;
    padding: 16px;
    border-bottom: 2px solid #0f172a;
    background: #fff;
  }
  .sp-head-title { display: flex; gap: 10px; align-items: flex-start; }
  .sp-badge {
    width: 32px; height: 32px; flex: none;
    display: flex; align-items: center; justify-content: center;
    background: #0f172a; color: #fff; border-radius: 6px;
  }
  .sp-head h2 { margin: 0; font-size: 14.5px; font-weight: 800; }
  .sp-head p { margin: 2px 0 0; font-size: 11.5px; color: #64748b; line-height: 1.3; }
  .sp-x {
    flex: none; width: 30px; height: 30px; display: flex; align-items: center; justify-content: center;
    background: #fff; border: 1.5px solid #0f172a; border-radius: 6px; cursor: pointer; color: #0f172a;
  }

  .sp-body { flex: 1; overflow-y: auto; padding: 14px; display: flex; flex-direction: column; gap: 12px; -webkit-overflow-scrolling: touch; }

  .sp-card {
    background: #fff; border: 2px solid #0f172a; border-radius: 8px; padding: 12px;
    box-shadow: 3px 3px 0 #0f172a; display: flex; flex-direction: column; gap: 10px;
  }
  .sp-card h3 {
    margin: 0; font-size: 12.5px; font-weight: 800; display: flex; align-items: center; gap: 7px;
    padding-bottom: 7px; border-bottom: 1px solid #e2e8f0;
  }

  .sp-field { display: flex; flex-direction: column; gap: 4px; }
  .sp-field > span { font-size: 11.5px; font-weight: 700; color: #334155; }
  .sp-input {
    width: 100%; border: 1.5px solid #0f172a; border-radius: 6px; padding: 8px 10px;
    font-size: 13px; font-family: inherit; background: #fff; color: #0f172a; outline: none;
    box-shadow: 1.5px 1.5px 0 #0f172a;
  }
  .sp-input:focus { border-color: #0284c7; box-shadow: 2px 2px 0 #0284c7; }
  .sp-file-row { display: flex; align-items: center; gap: 8px; }
  .sp-file { flex: 1; font-size: 11.5px; color: #475569; border: 1px dashed #0f172a; padding: 6px 8px; border-radius: 6px; background: #f8fafc; }
  .sp-del { padding: 6px 9px; background: #fee2e2; border: 1.5px solid #991b1b; border-radius: 6px; color: #991b1b; cursor: pointer; }
  .sp-err { font-size: 11.5px; color: #b91c1c; font-weight: 600; margin: 0; }

  .sp-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 6px; }
  .sp-grid-3 { grid-template-columns: repeat(3, 1fr); }
  .sp-choice {
    display: inline-flex; align-items: center; justify-content: center; gap: 5px;
    padding: 8px 9px; background: #fff; border: 1.5px solid #0f172a; border-radius: 6px;
    font-size: 11.5px; font-weight: 700; color: #0f172a; cursor: pointer; box-shadow: 1.5px 1.5px 0 #0f172a;
    transition: transform 0.12s ease;
  }
  .sp-choice:hover { transform: translate(-1px, -1px); }
  .sp-choice.on { background: #0f172a; color: #fff; box-shadow: 2px 2px 0 #0284c7; }

  .sp-palettes { display: grid; grid-template-columns: repeat(2, 1fr); gap: 7px; }
  .sp-pal {
    display: flex; flex-direction: column; gap: 5px; padding: 7px;
    background: #fff; border: 1.5px solid #cbd5e1; border-radius: 6px; cursor: pointer;
  }
  .sp-pal.on { border: 2px solid #0f172a; box-shadow: 2.5px 2.5px 0 #0f172a; }
  .sp-swatches { display: flex; gap: 3px; height: 16px; border: 1px solid #0f172a; border-radius: 3px; overflow: hidden; }
  .sp-swatches span { flex: 1; }
  .sp-pal-name { font-size: 10.5px; font-weight: 800; }

  .sp-pickers { margin-top: 2px; border-top: 1px dashed #cbd5e1; padding-top: 8px; }
  .sp-sublabel { font-size: 11px; font-weight: 700; color: #64748b; display: block; margin-bottom: 6px; }
  .sp-pickers-row { display: flex; gap: 6px; }
  .sp-chip {
    flex: 1; display: flex; align-items: center; justify-content: space-between; gap: 4px;
    background: #f8fafc; border: 1px solid #cbd5e1; border-radius: 6px; padding: 4px 6px;
    font-size: 10.5px; font-weight: 700; cursor: pointer;
  }
  .sp-chip input[type='color'] { width: 20px; height: 20px; padding: 0; border: 1px solid #0f172a; border-radius: 3px; cursor: pointer; }

  .sp-checks { display: flex; flex-direction: column; gap: 6px; }
  .sp-check {
    display: flex; align-items: center; gap: 8px; padding: 6px 8px;
    background: #f8fafc; border: 1px solid #e2e8f0; border-radius: 6px; cursor: pointer;
    font-size: 12px; font-weight: 600; color: #334155;
  }
  .sp-check.active { border-color: #0f172a; background: #fff; box-shadow: 1.5px 1.5px 0 #0f172a; color: #0f172a; font-weight: 700; }
  .sp-check input { display: none; }
  .sp-box {
    width: 17px; height: 17px; flex: none; border: 1.5px solid #0f172a; border-radius: 3px;
    display: flex; align-items: center; justify-content: center; font-size: 11px; font-weight: 900; background: #fff;
  }
  .sp-check.active .sp-box { background: #0f172a; color: #fff; }

  .sp-reset {
    display: inline-flex; align-items: center; justify-content: center; gap: 7px; margin-top: 2px;
    padding: 10px; background: #fff; border: 1.5px solid #0f172a; border-radius: 8px;
    font-size: 12.5px; font-weight: 800; color: #0f172a; cursor: pointer; box-shadow: 2px 2px 0 #0f172a;
  }
  .sp-reset:hover { background: #f1f5f9; }
</style>
