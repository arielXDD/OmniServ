<script lang="ts">
  import { ArrowLeft, Plus, Minus, X, Check, Search, Clock } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, appLook, isDarkPaper, type Look } from '../lib/studioLook';
  import AppStudio, { loadApp, type AppLook } from '../lib/AppStudio.svelte';

  // Plantilla "Apartados para recoger": el cliente aparta desde el celular, el stock se reserva por unas horas
  // y paga en mostrador al recoger. Artículos y existencias de ejemplo.
  interface Props { tenantName?: string; onBack?: () => void; onClosePortal?: () => void }
  let { tenantName = 'Ferretería La Paloma', onBack, onClosePortal }: Props = $props();
  const handleExit = () => (onBack ? onBack() : onClosePortal?.());

  const featureCatalog = [
    { id: 'buscador', label: 'Buscador y categorías' },
    { id: 'sucursal', label: 'Elegir sucursal de retiro' },
    { id: 'vigencia', label: 'Vigencia del apartado' },
  ];
  const storageKey = 'omniserv.plantilla.encargo-pickup';
  const defaultLook: Look = {
    font: 'sans', palette: 'omniserv', ink: '#151515', paper: '#f7f6f1', accent: '#151515',
    radius: 14, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: tenantName, tagline: 'Aparta y recoge sin hacer fila',
    logo: '', cover: '',
    features: { buscador: true, sucursal: true, vigencia: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }
  // Identidad de la app (ícono, arranque, tema, letra grande, vibración): panel "App".
  let app = $state<AppLook>(loadApp('encargo', defaultLook.businessName, isDarkPaper(defaultLook.paper)));
  const skin = $derived(appLook(look, app.dark));

  const branches = [
    { id: 'centro', name: 'Centro', zone: 'Mercado Hidalgo', ready: 'Listo en 20 min', hours: 'Hoy hasta 19:30' },
    { id: 'norte', name: 'Norte', zone: 'Av. Constitución', ready: 'Listo en 40 min', hours: 'Hoy hasta 18:30' },
    { id: 'sur', name: 'Sur', zone: 'Blvd. Las Torres', ready: 'Listo mañana 9:00', hours: 'Hoy hasta 19:00' },
  ];
  const holds = [{ id: 2, label: '2 h' }, { id: 4, label: '4 h' }, { id: 24, label: '24 h' }];
  type Item = { id: string; name: string; cat: string; price: number; stock: number; img: string; alt: string };
  const items: Item[] = [
    { id: 'pinza', name: 'Pinza de electricista 8"', cat: 'Herramienta', price: 189, stock: 24, img: '/plantillas/fotos/ferre-pinzas.webp', alt: 'Pinzas en exhibidor' },
    { id: 'juego', name: 'Juego de herramienta, 48 piezas', cat: 'Herramienta', price: 1290, stock: 2, img: '/plantillas/fotos/ferre-herramientas.webp', alt: 'Herramientas ordenadas sobre una mesa' },
    { id: 'manguera', name: 'Manguera flexible 40 cm', cat: 'Plomería', price: 68, stock: 41, img: '/plantillas/fotos/ferre-mangueras.webp', alt: 'Mangueras enrolladas en exhibidor' },
    { id: 'lampara', name: 'Lámpara LED de techo 18 W', cat: 'Eléctrico', price: 249, stock: 8, img: '/plantillas/fotos/ferre-lamparas.webp', alt: 'Lámparas encendidas en anaqueles' },
  ];
  const cats = ['Todo', ...new Set(items.map((i) => i.cat))];
  const peso = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: 0 });

  let cat = $state('Todo');
  let query = $state('');
  let cart = $state<Record<string, number>>({ pinza: 1 });
  let sheet = $state(false);
  let branch = $state('centro');
  let hold = $state(4);
  let name = $state('');
  let phone = $state('');
  let errors = $state<Record<string, string>>({});
  let code = $state('');

  const shown = $derived(items.filter((i) => (cat === 'Todo' || i.cat === cat) && (!query.trim() || i.name.toLowerCase().includes(query.trim().toLowerCase()))));
  const lines = $derived(items.filter((i) => (cart[i.id] ?? 0) > 0));
  const count = $derived(lines.reduce((s, i) => s + cart[i.id], 0));
  const total = $derived(lines.reduce((s, i) => s + i.price * cart[i.id], 0));
  const b = $derived(branches.find((x) => x.id === branch)!);

  function step(id: string, d: number) {
    const max = items.find((i) => i.id === id)!.stock;
    cart[id] = Math.max(0, Math.min(max, (cart[id] ?? 0) + d));
  }
  function confirm(e: SubmitEvent) {
    e.preventDefault();
    const next: Record<string, string> = {};
    if (name.trim().length < 2) next.name = 'Escribe el nombre de quien recoge.';
    if (phone.replace(/\D/g, '').length < 10) next.phone = 'Escribe un celular de 10 dígitos.';
    errors = next;
    if (Object.keys(next).length) return;
    code = `${4800 + count * 7 + name.trim().length}`;
    sheet = false;
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,500;12..96,700&family=Inter+Tight:wght@400;500;600&display=swap" />
</svelte:head>

<div class="aparta" style={lookStyle(skin)} {...lookData(skin)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar apartados" />
  <AppStudio id="encargo" bind:app name={look.businessName} tagline={look.tagline} logo={look.logo} ink={skin.ink} paper={skin.paper} accent={skin.accent} />
  {#if onBack || onClosePortal}
    <div class="demo">
      <button type="button" onclick={handleExit}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
      <a class="edit-link" href="?editor=apartados">Editar este sitio</a>
      <span>Plantilla de ejemplo · Apartados para recoger</span>
    </div>
  {/if}

  <div class="app" data-app-root style:zoom={app.bigText ? 1.12 : 1}>
    {#if code}
      <section class="done" aria-labelledby="done-t">
        <p class="eyebrow">{look.businessName}</p>
        <h1 id="done-t">Apartado listo.</h1>
        <div class="ticket">
          <p class="t-label">Código de retiro</p>
          <p class="t-code" aria-label="Código {code}">{code}</p>
          <dl>
            <div><dt>Sucursal</dt><dd>{b.name} · {b.zone}</dd></div>
            <div><dt>Recoge</dt><dd>{name}</dd></div>
            <div><dt>Artículos</dt><dd>{count}</dd></div>
            <div><dt>Pagas en caja</dt><dd>{peso(total)}</dd></div>
          </dl>
          {#if on('vigencia')}<p class="t-hold"><Clock size={16} aria-hidden="true" /> Lo guardamos {hold} horas. Después vuelve a la venta.</p>{/if}
        </div>
        <p class="note">Di el código en el mostrador de apartados; no necesitas hacer fila en caja.</p>
        <button type="button" class="btn block ghost" onclick={() => { code = ''; cart = {}; }}>Hacer otro apartado</button>
      </section>
    {:else}
      <header class="head">
        <span class="brand">{#if look.logo}<img src={look.logo} alt="" class="brand-logo" />{/if}{look.businessName}</span>
        <h1>{look.tagline}.</h1>
        <p class="sub">Apartamos las piezas en la sucursal que elijas y pagas al recoger.</p>
      </header>

      {#if on('buscador')}
        <div class="tools">
          <label class="search"><Search size={18} aria-hidden="true" /><span class="sr-only">Buscar</span><input type="search" bind:value={query} placeholder="Buscar artículo" /></label>
          <div class="chips" role="group" aria-label="Categoría">
            {#each cats as c (c)}<button type="button" aria-pressed={cat === c} onclick={() => (cat = c)}>{c}</button>{/each}
          </div>
        </div>
      {/if}

      <ul class="list">
        {#each shown as i (i.id)}
          <li>
            <figure class="thumb"><img src={i.img} alt={i.alt} loading="lazy" /></figure>
            <div class="info">
              <span class="name">{i.name}</span>
              <span class="price">{peso(i.price)}</span>
              <span class="stock" class:low={i.stock <= 5}>{i.stock <= 5 ? `Quedan ${i.stock}` : 'Hay existencias'}</span>
            </div>
            {#if cart[i.id]}
              <div class="stepper">
                <button type="button" onclick={() => step(i.id, -1)} aria-label="Quitar uno de {i.name}"><Minus size={15} /></button>
                <output>{cart[i.id]}</output>
                <button type="button" onclick={() => step(i.id, 1)} disabled={cart[i.id] >= i.stock} aria-label="Sumar uno de {i.name}"><Plus size={15} /></button>
              </div>
            {:else}
              <button type="button" class="add" onclick={() => step(i.id, 1)} aria-label="Apartar {i.name}"><Plus size={18} /></button>
            {/if}
          </li>
        {/each}
      </ul>
      <p class="credits">Fotos: Pittigrilli (CC BY 4.0), Wilfredor (CC0), vía Wikimedia Commons.</p>

      {#if count > 0}
        <button type="button" class="bar" onclick={() => (sheet = true)}>
          Apartar {count} {count === 1 ? 'artículo' : 'artículos'} <span>{peso(total)}</span>
        </button>
      {/if}
    {/if}
  </div>

  {#if sheet}
    <div class="overlay" role="presentation" onclick={() => (sheet = false)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="sheet" role="dialog" aria-modal="true" aria-labelledby="sh-t" tabindex="-1" onclick={(e) => e.stopPropagation()}>
      <form class="sheet-form" onsubmit={confirm} novalidate>
        <button type="button" class="close" onclick={() => (sheet = false)} aria-label="Cerrar"><X size={20} /></button>
        <h2 id="sh-t">¿Dónde lo recoges?</h2>
        {#if on('sucursal')}
          <div class="branches">
            {#each branches as x (x.id)}
              <label class="branch" class:on={branch === x.id}>
                <input type="radio" name="suc" value={x.id} bind:group={branch} />
                <span class="b-main"><strong>{x.name}</strong><small>{x.zone} · {x.hours}</small></span>
                <span class="b-ready">{x.ready}</span>
              </label>
            {/each}
          </div>
        {/if}
        {#if on('vigencia')}
          <fieldset class="holds">
            <legend>Guárdalo por</legend>
            {#each holds as h (h.id)}<label class:on={hold === h.id}><input type="radio" name="hold" value={h.id} bind:group={hold} />{h.label}</label>{/each}
          </fieldset>
        {/if}
        <label class="field"><span>Nombre de quien recoge</span><input bind:value={name} autocomplete="name" aria-invalid={!!errors.name} aria-describedby="e-n" />{#if errors.name}<small id="e-n" class="err">{errors.name}</small>{/if}</label>
        <label class="field"><span>Celular</span><input type="tel" bind:value={phone} autocomplete="tel" inputmode="tel" aria-invalid={!!errors.phone} aria-describedby="e-p" />{#if errors.phone}<small id="e-p" class="err">{errors.phone}</small>{/if}</label>
        <button type="submit" class="btn block">Confirmar apartado · {peso(total)}</button>
        <p class="note center">Sin pago en línea. Pagas en caja al recoger.</p>
      </form>
      </div>
    </div>
  {/if}
</div>

<style>
  .aparta { --sans: 'Inter Tight', system-ui, sans-serif; --display: 'Bricolage Grotesque', var(--sans); --soft: color-mix(in srgb, var(--ink) 6%, var(--paper)); --yellow: #f3c623; min-height: 100vh; background: color-mix(in srgb, var(--ink) 10%, var(--paper)); color: var(--ink); font-family: var(--sans); font-size: 16px; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; }
  :is(button, input):focus-visible { outline: 2px solid var(--ink); outline-offset: 2px; }
  h1, h2 { margin: 0; font-family: var(--display); font-weight: 700; letter-spacing: -0.03em; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }
  .edit-link:hover { background: #333; }

  .app { position: relative; max-width: 520px; min-height: calc(100vh - 44px); margin: 0 auto; padding: 0 20px 112px; background: var(--paper); }
  .head { padding: 28px 0 8px; }
  .brand { display: inline-flex; align-items: center; gap: 8px; padding: 6px 12px; border-radius: 999px; background: var(--yellow); font-family: var(--display); font-weight: 700; font-size: 0.95rem; }
  .brand-logo { width: 22px; height: 22px; border-radius: 999px; object-fit: cover; }
  .head h1 { margin-top: 22px; font-size: 2.6rem; line-height: 0.98; }
  .sub { margin: 12px 0 0; color: var(--muted); line-height: 1.5; }

  .tools { position: sticky; top: 0; z-index: 4; margin: 0 -20px; padding: 16px 20px 12px; background: var(--paper); }
  .search { display: flex; align-items: center; gap: 10px; min-height: 52px; padding: 0 16px; border: 1.5px solid var(--ink); border-radius: var(--radius); background: var(--surface); }
  .search:focus-within { box-shadow: 0 0 0 4px var(--yellow); }
  .search input { flex: 1; min-width: 0; min-height: 48px; padding: 0; border: 0; outline: 0; box-shadow: none; background: transparent; font: inherit; font-size: 16px; color: var(--ink); }
  .chips { display: flex; gap: 6px; overflow-x: auto; margin-top: 10px; scrollbar-width: none; }
  .chips button { flex: none; min-height: 40px; padding: 0 14px; border: 1px solid var(--line); border-radius: 999px; background: transparent; color: var(--ink); font: 500 0.9rem var(--sans); cursor: pointer; }
  .chips button[aria-pressed='true'] { background: var(--ink); border-color: var(--ink); color: var(--paper); }

  .list { list-style: none; margin: 4px 0 0; padding: 0; }
  .list li { display: grid; grid-template-columns: 76px 1fr auto; align-items: center; gap: 14px; padding: 14px 0; border-bottom: 1px solid var(--line); }
  .thumb { margin: 0; width: 76px; height: 76px; overflow: hidden; border-radius: calc(var(--radius) - 4px); background: var(--soft); }
  .thumb img { display: block; width: 100%; height: 100%; object-fit: cover; }
  .info { display: flex; flex-direction: column; gap: 2px; min-width: 0; }
  .name { font-weight: 600; line-height: 1.3; }
  .price { font-family: var(--display); font-weight: 500; font-size: 1.1rem; }
  .stock { font-size: 0.82rem; color: #1e6b3e; }
  .stock.low { color: #8a5a00; }
  .add { display: grid; place-items: center; width: 44px; height: 44px; border: 1.5px solid var(--ink); border-radius: 999px; background: transparent; color: var(--ink); cursor: pointer; transition: background-color 150ms, color 150ms; }
  .add:hover { background: var(--ink); color: var(--paper); }
  .stepper { display: inline-flex; align-items: center; border-radius: 999px; background: var(--ink); color: var(--paper); }
  .stepper button { display: grid; place-items: center; width: 40px; height: 44px; border: 0; background: transparent; color: inherit; cursor: pointer; }
  .stepper button:disabled { opacity: 0.35; cursor: not-allowed; }
  .stepper output { min-width: 18px; text-align: center; font-weight: 600; font-variant-numeric: tabular-nums; }
  .credits { margin: 20px 0 0; font-size: 0.75rem; color: var(--muted); }

  .bar { position: fixed; left: 50%; bottom: 16px; z-index: 20; transform: translateX(-50%); display: flex; align-items: center; justify-content: space-between; width: min(488px, calc(100% - 32px)); min-height: 58px; padding: 0 22px; border: 0; border-radius: var(--radius); background: var(--yellow); color: #151515; font: 700 1rem var(--sans); cursor: pointer; box-shadow: 0 16px 32px -16px rgba(0, 0, 0, 0.5); animation: up 240ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .bar span { font-variant-numeric: tabular-nums; }
  @keyframes up { from { transform: translate(-50%, 20px); opacity: 0; } to { transform: translateX(-50%); opacity: 1; } }

  .overlay { position: fixed; inset: 0; z-index: 60; display: flex; align-items: flex-end; justify-content: center; background: rgba(15, 15, 15, 0.5); }
  .sheet-form { display: grid; gap: 16px; }
  .sheet { position: relative; width: min(520px, 100%); max-height: 90vh; overflow: auto; padding: 26px 20px 24px; background: var(--paper); border-radius: 22px 22px 0 0; animation: rise 260ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  @keyframes rise { from { transform: translateY(30px); opacity: 0; } to { transform: none; opacity: 1; } }
  .sheet h2 { font-size: 1.7rem; padding-right: 48px; }
  .close { position: absolute; top: 14px; right: 14px; display: grid; place-items: center; width: 44px; height: 44px; border: 0; border-radius: 999px; background: transparent; color: var(--ink); cursor: pointer; }
  .branches { display: grid; gap: 8px; }
  .branch { display: flex; justify-content: space-between; align-items: center; gap: 12px; padding: 14px 16px; border: 1px solid var(--line); border-radius: calc(var(--radius) - 4px); cursor: pointer; transition: border-color 150ms; }
  .branch.on { border-color: var(--ink); box-shadow: inset 0 0 0 1px var(--ink); }
  .branch input, .holds input { position: absolute; opacity: 0; pointer-events: none; width: 1px; }
  .branch:has(input:focus-visible), .holds label:has(input:focus-visible) { outline: 2px solid var(--ink); outline-offset: 2px; }
  .b-main { display: flex; flex-direction: column; }
  .b-main small { color: var(--muted); font-size: 0.85rem; }
  .b-ready { font-size: 0.85rem; font-weight: 600; text-align: right; }
  .holds { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; margin: 0; padding: 0; border: 0; }
  .holds legend { margin-bottom: 8px; font-size: 0.88rem; font-weight: 600; }
  .holds label { display: grid; place-items: center; min-height: 46px; border: 1px solid var(--line); border-radius: 999px; font-weight: 600; cursor: pointer; }
  .holds label.on { background: var(--ink); border-color: var(--ink); color: var(--paper); }
  .field { display: flex; flex-direction: column; gap: 6px; }
  .field > span { font-size: 0.88rem; font-weight: 600; }
  .field input { min-height: 50px; padding: 0 14px; border: 1px solid var(--line); border-radius: calc(var(--radius) - 4px); box-shadow: none; background: var(--surface); font: inherit; font-size: 16px; color: var(--ink); }
  .field input:focus { border-color: var(--ink); box-shadow: none; }
  .err { color: #b42318; font-size: 0.85rem; }
  .note { margin: 0; font-size: 0.88rem; color: var(--muted); line-height: 1.5; }
  .center { text-align: center; }

  .done { padding: 36px 0 40px; }
  .eyebrow { margin: 0 0 8px; font-size: 0.9rem; color: var(--muted); }
  .done h1 { font-size: 2.8rem; }
  .ticket { margin: 24px 0 16px; padding: 24px 22px; border-radius: var(--radius); background: var(--yellow); color: #151515; }
  .t-label { margin: 0; font-size: 0.85rem; font-weight: 600; }
  .t-code { margin: 4px 0 18px; font-family: var(--display); font-size: 4.6rem; font-weight: 700; line-height: 1; letter-spacing: 0.04em; font-variant-numeric: tabular-nums; }
  .ticket dl { margin: 0; border-top: 1.5px dashed rgba(0, 0, 0, 0.4); }
  .ticket dl div { display: flex; justify-content: space-between; gap: 12px; padding: 10px 0; border-bottom: 1px solid rgba(0, 0, 0, 0.15); }
  .ticket dd { margin: 0; font-weight: 600; text-align: right; }
  .t-hold { display: flex; align-items: center; gap: 8px; margin: 14px 0 0; font-size: 0.9rem; font-weight: 500; }
  .done .btn { margin-top: 20px; }

  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 54px; padding: 0 20px; border: 1px solid var(--btn-bg); border-radius: var(--radius); background: var(--btn-bg); color: var(--btn-fg); font: 700 1rem var(--sans); cursor: pointer; transition: opacity 150ms, transform 120ms; }
  .btn:hover { opacity: 0.88; }
  .btn:active { transform: scale(0.98); }
  .btn.block { width: 100%; }
  .btn.ghost { background: transparent; color: var(--ink); border-color: var(--line); }
  @media (max-width: 520px) { .demo span { display: none; } }
  @media (prefers-reduced-motion: reduce) { .bar, .sheet { animation: none; } .add, .btn { transition: none; } }
</style>
