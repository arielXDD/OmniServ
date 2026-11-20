<script lang="ts">
  import { ArrowLeft, Search, MapPin, X, Copy } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  // Plantilla "Vitrina y consulta de existencias": el cliente busca un artículo y ve en qué sucursal hay,
  // cuántas piezas y en qué pasillo. Existencias de ejemplo; en producción salen del inventario por sucursal.
  interface Props { tenantName?: string; onBack?: () => void; onClosePortal?: () => void }
  let { tenantName = 'Ferretería La Paloma', onBack, onClosePortal }: Props = $props();
  const handleExit = () => (onBack ? onBack() : onClosePortal?.());

  const featureCatalog = [
    { id: 'sucursales', label: 'Barra de sucursales' },
    { id: 'busqueda', label: 'Buscador y filtros' },
    { id: 'desglose', label: 'Existencias por sucursal' },
    { id: 'ubicacion', label: 'Pasillo y estante' },
    { id: 'ficha', label: 'Ficha del artículo' },
  ];
  const storageKey = 'omniserv.plantilla.vitrina-stock';
  const defaultLook: Look = {
    font: 'sans', palette: 'omniserv', ink: '#151515', paper: '#fafaf7', accent: '#151515',
    radius: 8, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: tenantName, tagline: 'Revisa existencias antes de venir',
    logo: '', cover: '',
    features: { sucursales: true, busqueda: true, desglose: true, ubicacion: true, ficha: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  type BranchId = 'centro' | 'norte' | 'sur';
  const branches: { id: BranchId; name: string; zone: string; hours: string }[] = [
    { id: 'centro', name: 'Centro', zone: 'Mercado Hidalgo, Centro', hours: 'L–S 8:00–19:30 · D 9:00–15:00' },
    { id: 'norte', name: 'Norte', zone: 'Av. Constitución, Industrial', hours: 'L–S 8:30–18:30' },
    { id: 'sur', name: 'Sur', zone: 'Blvd. Las Torres, Alborada', hours: 'L–S 8:00–19:00 · D 9:00–14:00' },
  ];
  type Item = {
    id: string; sku: string; name: string; cat: string; price: number; img: string; alt: string;
    stock: Record<BranchId, number>; aisle: string; note: string;
  };
  const items: Item[] = [
    { id: 'pinza', sku: '7501031', name: 'Pinza de electricista 8"', cat: 'Herramienta', price: 189, img: '/plantillas/fotos/ferre-pinzas.webp', alt: 'Pinzas colgadas en exhibidor', stock: { centro: 24, norte: 6, sur: 0 }, aisle: 'Pasillo 3 · Muro de pinzas', note: 'Mango aislado a 1000 V.' },
    { id: 'manguera', sku: '7501188', name: 'Manguera flexible para lavabo 40 cm', cat: 'Plomería', price: 68, img: '/plantillas/fotos/ferre-mangueras.webp', alt: 'Mangueras flexibles enrolladas en exhibidor', stock: { centro: 3, norte: 41, sur: 12 }, aisle: 'Pasillo 7 · Estante B', note: 'Conexión 1/2" × 1/2", malla de acero inoxidable.' },
    { id: 'lampara', sku: '7502240', name: 'Lámpara LED de techo 18 W', cat: 'Eléctrico', price: 249, img: '/plantillas/fotos/ferre-lamparas.webp', alt: 'Pasillo con lámparas encendidas en anaqueles', stock: { centro: 0, norte: 0, sur: 8 }, aisle: 'Pasillo 9 · Exhibición iluminada', note: 'Luz neutra 4000 K, 1600 lm.' },
    { id: 'juego', sku: '7503315', name: 'Juego de herramienta mixto, 48 piezas', cat: 'Herramienta', price: 1290, img: '/plantillas/fotos/ferre-herramientas.webp', alt: 'Herramientas de mano ordenadas', stock: { centro: 2, norte: 5, sur: 1 }, aisle: 'Mostrador · Vitrina cerrada', note: 'Estuche rígido, llaves de 8 a 19 mm.' },
    { id: 'llaves', sku: '7503402', name: 'Juego de llaves combinadas, 12 piezas', cat: 'Herramienta', price: 640, img: '/plantillas/fotos/taller-herramientas.webp', alt: 'Muro de taller con llaves y herramientas colgadas', stock: { centro: 9, norte: 0, sur: 4 }, aisle: 'Pasillo 3 · Muro de llaves', note: 'Milimétricas de 8 a 22 mm.' },
  ];
  const cats = ['Todo', ...new Set(items.map((i) => i.cat))];
  const total = (i: Item) => branches.reduce((s, b) => s + i.stock[b.id], 0);
  const level = (n: number) => (n === 0 ? 'agotado' : n <= 5 ? 'pocas' : 'hay');
  const levelText = (n: number) => (n === 0 ? 'Agotado' : n <= 5 ? `Quedan ${n}` : `${n} piezas`);
  const peso = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: 0 });

  let branch = $state<'todas' | BranchId>('todas');
  let cat = $state('Todo');
  let query = $state('');
  let onlyStock = $state(false);
  let detail = $state<Item | null>(null);
  let toast = $state('');

  const here = (i: Item) => (branch === 'todas' ? total(i) : i.stock[branch]);
  const results = $derived(items.filter((i) => {
    const q = query.trim().toLowerCase();
    return (cat === 'Todo' || i.cat === cat) && (!q || i.name.toLowerCase().includes(q) || i.sku.includes(q)) && (!onlyStock || here(i) > 0);
  }));

  async function copySku(sku: string) {
    try { await navigator.clipboard.writeText(sku); toast = `Código ${sku} copiado`; } catch { toast = `Código ${sku}`; }
    setTimeout(() => (toast = ''), 2200);
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,500;12..96,700&family=Inter+Tight:wght@400;500;600&display=swap" />
</svelte:head>

<div class="paloma" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar vitrina de existencias" />

  {#if onBack || onClosePortal}
    <div class="demo">
      <button type="button" onclick={handleExit}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
      <a class="edit-link" href="?editor=vitrina">Editar este sitio</a>
      <span>Plantilla de ejemplo · Vitrina y consulta de existencias</span>
    </div>
  {/if}

  <header class="nav">
    <div class="wrap nav-row">
      <span class="brand">{#if look.logo}<img src={look.logo} alt="" class="brand-logo" />{/if}{look.businessName || tenantName}</span>
      <span class="sync"><span class="pulse" aria-hidden="true"></span>Existencias al momento</span>
    </div>
  </header>

  <main>
    <section class="hero">
      <div class="wrap">
        <h1>¿Lo tenemos? <span>Búscalo antes de venir.</span></h1>
        {#if on('busqueda')}
          <label class="bigsearch">
            <Search size={24} aria-hidden="true" />
            <span class="sr-only">Buscar artículo o código</span>
            <input type="search" bind:value={query} placeholder="Pinza, manguera, lámpara o código" />
          </label>
          <div class="filters">
            <div class="chips" role="group" aria-label="Categoría">
              {#each cats as c (c)}<button type="button" aria-pressed={cat === c} onclick={() => (cat = c)}>{c}</button>{/each}
            </div>
            <label class="check"><input type="checkbox" bind:checked={onlyStock} /> Solo con existencias</label>
          </div>
        {/if}
      </div>
    </section>

    {#if on('sucursales')}
      <section class="branches" aria-label="Sucursal">
        <div class="wrap branch-row" role="radiogroup" aria-label="Sucursal">
          <button type="button" role="radio" aria-checked={branch === 'todas'} onclick={() => (branch = 'todas')}>
            <strong>Todas</strong><small>3 sucursales</small>
          </button>
          {#each branches as b (b.id)}
            <button type="button" role="radio" aria-checked={branch === b.id} onclick={() => (branch = b.id)}>
              <strong>{b.name}</strong><small>{b.zone}</small><small>{b.hours}</small>
            </button>
          {/each}
        </div>
      </section>
    {/if}

    <section class="results" aria-labelledby="res-t">
      <div class="wrap">
        <h2 id="res-t" class="count">{results.length} {results.length === 1 ? 'artículo' : 'artículos'}{branch !== 'todas' ? ` en ${branches.find((b) => b.id === branch)?.name}` : ''}</h2>
        {#if results.length === 0}<p class="empty">No encontramos ese artículo. Prueba con otra palabra o quita el filtro de existencias.</p>{/if}
        <ul class="list">
          {#each results as i (i.id)}
            {@const n = here(i)}
            <li class="item">
              <figure class="thumb"><img src={i.img} alt={i.alt} loading="lazy" /></figure>
              <div class="info">
                <button type="button" class="sku" onclick={() => copySku(i.sku)} aria-label="Copiar código {i.sku}">{i.sku} <Copy size={13} aria-hidden="true" /></button>
                <h3>{i.name}</h3>
                <p class="price">{peso(i.price)}</p>
                {#if on('ubicacion')}<p class="aisle"><MapPin size={15} aria-hidden="true" /> {i.aisle}</p>{/if}
                {#if on('ficha')}<button type="button" class="link" onclick={() => (detail = i)}>Ver ficha</button>{/if}
              </div>
              <div class="stock">
                <span class="badge {level(n)}">{levelText(n)}</span>
                {#if on('desglose')}
                  <dl class="per">
                    {#each branches as b (b.id)}
                      <div class:mine={branch === b.id}><dt>{b.name}</dt><dd class={level(i.stock[b.id])}>{i.stock[b.id]}</dd></div>
                    {/each}
                  </dl>
                {/if}
              </div>
            </li>
          {/each}
        </ul>
      </div>
    </section>
  </main>

  <footer class="foot">
    <div class="wrap foot-row">
      <span>{look.businessName || tenantName}</span>
      <span class="credits">Fotos: Pittigrilli (CC BY 4.0), Wilfredor (CC0), ProjectManhattan (CC BY-SA 3.0), vía Wikimedia Commons.</span>
    </div>
  </footer>

  {#if detail}
    <div class="overlay" role="presentation" onclick={() => (detail = null)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="dialog" role="dialog" aria-modal="true" aria-labelledby="d-t" tabindex="-1" onclick={(e) => e.stopPropagation()}>
        <button type="button" class="close" onclick={() => (detail = null)} aria-label="Cerrar"><X size={20} /></button>
        <figure class="d-photo"><img src={detail.img} alt={detail.alt} /></figure>
        <h2 id="d-t">{detail.name}</h2>
        <p class="price">{peso(detail.price)}</p>
        <p class="d-note">{detail.note}</p>
        <dl class="per wide">
          {#each branches as b (b.id)}<div><dt>{b.name}<small>{b.hours}</small></dt><dd class={level(detail.stock[b.id])}>{levelText(detail.stock[b.id])}</dd></div>{/each}
        </dl>
      </div>
    </div>
  {/if}

  {#if toast}<div class="toast" role="status">{toast}</div>{/if}
</div>

<style>
  .paloma {
    --sans: 'Inter Tight', system-ui, sans-serif;
    --display: 'Bricolage Grotesque', var(--sans);
    --soft: color-mix(in srgb, var(--ink) 5%, var(--paper));
    --yellow: #f3c623;
    min-height: 100vh; background: var(--paper); color: var(--ink); font-family: var(--sans); font-size: 16px;
  }
  .wrap { width: min(1160px, 100% - 64px); margin-inline: auto; }
  h1, h2, h3 { margin: 0; font-family: var(--display); font-weight: 700; letter-spacing: -0.03em; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; }
  :is(button, input):focus-visible { outline: 2px solid var(--ink); outline-offset: 3px; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }
  .edit-link:hover { background: #333; }

  .nav { border-bottom: 1px solid var(--line); }
  .nav-row { display: flex; align-items: center; justify-content: space-between; min-height: 64px; }
  .brand { display: inline-flex; align-items: center; gap: 10px; font-family: var(--display); font-size: 1.3rem; font-weight: 700; letter-spacing: -0.02em; }
  .brand-logo { width: 32px; height: 32px; border-radius: 6px; object-fit: cover; }
  .sync { display: inline-flex; align-items: center; gap: 8px; font-size: 0.88rem; color: var(--muted); }
  .pulse { width: 8px; height: 8px; border-radius: 999px; background: #2f9e62; box-shadow: 0 0 0 0 rgba(47, 158, 98, 0.5); animation: pulse 2.6s ease-out infinite; }
  @keyframes pulse { 0% { box-shadow: 0 0 0 0 rgba(47, 158, 98, 0.45); } 70%, 100% { box-shadow: 0 0 0 10px rgba(47, 158, 98, 0); } }

  .hero { padding: 72px 0 40px; }
  h1 { max-width: 15ch; font-size: clamp(2.8rem, 6.4vw, 5.6rem); line-height: 0.95; animation: rise 640ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  h1 span { color: color-mix(in srgb, var(--ink) 45%, var(--paper)); }
  @keyframes rise { from { opacity: 0; transform: translateY(14px); } to { opacity: 1; transform: none; } }
  .bigsearch {
    display: flex; align-items: center; gap: 14px; margin-top: 40px; padding: 0 22px; min-height: 72px;
    border: 2px solid var(--ink); border-radius: calc(var(--radius) + 6px); background: var(--surface); transition: box-shadow 200ms;
  }
  .bigsearch:focus-within { box-shadow: 0 0 0 5px var(--yellow); }
  .bigsearch input { flex: 1; min-width: 0; min-height: 64px; padding: 0; border: 0; outline: 0; box-shadow: none; background: transparent; font: 500 1.25rem var(--sans); color: var(--ink); }
  .filters { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 12px; margin-top: 18px; }
  .chips { display: flex; flex-wrap: wrap; gap: 6px; }
  .chips button { min-height: 44px; padding: 0 16px; border: 1px solid var(--line); border-radius: 999px; background: transparent; color: var(--ink); font: 500 0.92rem var(--sans); cursor: pointer; transition: background-color 150ms, color 150ms, border-color 150ms; }
  .chips button:hover { border-color: var(--ink); }
  .chips button[aria-pressed='true'] { background: var(--ink); border-color: var(--ink); color: var(--paper); }
  .check { display: inline-flex; align-items: center; gap: 10px; min-height: 44px; font-size: 0.95rem; cursor: pointer; }
  .check input { width: 20px; height: 20px; accent-color: var(--ink); box-shadow: none; }

  .branches { border-top: 1px solid var(--line); border-bottom: 1px solid var(--line); background: var(--soft); }
  .branch-row { display: grid; grid-template-columns: 0.7fr 1fr 1fr 1fr; }
  .branch-row button {
    display: flex; flex-direction: column; align-items: flex-start; gap: 2px; min-height: 92px; padding: 16px 20px;
    border: 0; border-left: 1px solid var(--line); background: transparent; color: var(--ink); text-align: left; font: inherit; cursor: pointer;
    transition: background-color 160ms;
  }
  .branch-row button:first-child { border-left: 0; }
  .branch-row button:hover { background: color-mix(in srgb, var(--ink) 4%, var(--paper)); }
  .branch-row button[aria-checked='true'] { background: var(--ink); color: var(--paper); }
  .branch-row strong { font-family: var(--display); font-size: 1.25rem; }
  .branch-row small { font-size: 0.82rem; opacity: 0.7; }

  .results { padding: 48px 0 96px; }
  .count { font-family: var(--sans); font-size: 0.95rem; font-weight: 500; letter-spacing: 0; color: var(--muted); margin-bottom: 12px; }
  .empty { color: var(--muted); }
  .list { list-style: none; margin: 0; padding: 0; border-top: 1px solid var(--ink); }
  .item { display: grid; grid-template-columns: 132px minmax(0, 1fr) minmax(260px, 340px); gap: 28px; align-items: center; padding: 22px 0; border-bottom: 1px solid var(--line); }
  .thumb { margin: 0; aspect-ratio: 1; overflow: hidden; border-radius: var(--radius); background: var(--soft); }
  .thumb img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 600ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .item:hover .thumb img { transform: scale(1.03); }
  .info h3 { margin: 4px 0 2px; font-size: 1.45rem; line-height: 1.1; }
  .sku { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0; border: 0; background: none; color: var(--muted); font: 500 0.82rem ui-monospace, monospace; cursor: pointer; }
  .sku:hover { color: var(--ink); }
  .price { margin: 4px 0 0; font-family: var(--display); font-size: 1.3rem; font-weight: 500; }
  .aisle { display: flex; align-items: center; gap: 6px; margin: 8px 0 0; font-size: 0.92rem; }
  .link { min-height: 40px; padding: 0; border: 0; background: none; color: var(--ink); font: 600 0.92rem var(--sans); text-decoration: underline; text-underline-offset: 4px; text-decoration-color: var(--line); cursor: pointer; transition: text-decoration-color 160ms; }
  .link:hover { text-decoration-color: var(--ink); }
  .stock { display: flex; flex-direction: column; gap: 10px; align-items: stretch; }
  .badge { align-self: flex-start; padding: 6px 12px; border-radius: 999px; font-size: 0.88rem; font-weight: 600; }
  .badge.hay { background: #e3f1e7; color: #1e6b3e; }
  .badge.pocas { background: #fdf1c9; color: #7a5300; }
  .badge.agotado { background: #f3e3e1; color: #9b2c1c; }
  .per { display: grid; grid-template-columns: repeat(3, 1fr); margin: 0; border: 1px solid var(--line); border-radius: var(--radius); overflow: hidden; }
  .per div { padding: 8px 10px; }
  .per div + div { border-left: 1px solid var(--line); }
  .per div.mine { background: color-mix(in srgb, var(--yellow) 30%, var(--paper)); }
  .per dt { font-size: 0.78rem; color: var(--muted); }
  .per dd { margin: 2px 0 0; font-weight: 600; font-variant-numeric: tabular-nums; }
  .per dd.agotado { color: #9b2c1c; }
  .per.wide { grid-template-columns: 1fr; margin-top: 20px; }
  .per.wide div { display: flex; justify-content: space-between; align-items: center; gap: 12px; padding: 12px 14px; }
  .per.wide div + div { border-left: 0; border-top: 1px solid var(--line); }
  .per.wide dt { display: flex; flex-direction: column; font-size: 0.95rem; color: var(--ink); font-weight: 600; }
  .per.wide dt small { font-weight: 400; color: var(--muted); font-size: 0.8rem; }

  .foot { padding: 28px 0; border-top: 1px solid var(--line); font-size: 0.85rem; color: var(--muted); }
  .foot-row { display: flex; flex-wrap: wrap; justify-content: space-between; gap: 8px 24px; }
  .credits { font-size: 0.8rem; }

  .overlay { position: fixed; inset: 0; z-index: 60; display: grid; place-items: center; padding: 20px; background: rgba(15, 15, 15, 0.5); }
  .dialog { position: relative; width: min(500px, 100%); max-height: calc(100vh - 40px); overflow: auto; padding: 24px; background: var(--paper); border-radius: calc(var(--radius) + 6px); box-shadow: 0 30px 80px -30px rgba(0, 0, 0, 0.5); }
  .d-photo { margin: 0 0 18px; aspect-ratio: 16 / 9; overflow: hidden; border-radius: var(--radius); }
  .d-photo img { display: block; width: 100%; height: 100%; object-fit: cover; }
  .dialog h2 { font-size: 1.8rem; line-height: 1.05; }
  .d-note { margin: 8px 0 0; color: var(--muted); line-height: 1.5; }
  .close { position: absolute; top: 34px; right: 34px; z-index: 1; display: grid; place-items: center; width: 44px; height: 44px; border: 0; border-radius: 999px; background: var(--paper); color: var(--ink); cursor: pointer; }

  .toast { position: fixed; left: 50%; bottom: 24px; z-index: 70; transform: translateX(-50%); padding: 12px 18px; border-radius: 999px; background: var(--ink); color: var(--paper); font-size: 0.92rem; }

  @media (max-width: 900px) {
    .wrap { width: calc(100% - 40px); }
    .branch-row { grid-template-columns: 1fr 1fr; }
    .branch-row button:nth-child(3) { border-left: 0; }
    .branch-row button:nth-child(n + 3) { border-top: 1px solid var(--line); }
    .item { grid-template-columns: 100px minmax(0, 1fr); }
    .stock { grid-column: 1 / -1; }
  }
  @media (max-width: 520px) {
    .wrap { width: calc(100% - 32px); }
    .demo span, .sync { display: none; }
    .hero { padding: 40px 0 28px; }
    .bigsearch { min-height: 60px; padding: 0 16px; }
    .bigsearch input { font-size: 1.05rem; min-height: 56px; }
    .item { grid-template-columns: 80px minmax(0, 1fr); gap: 16px; }
  }
  @media (prefers-reduced-motion: reduce) {
    h1, .pulse { animation: none; }
    .thumb img, .branch-row button, .chips button { transition: none; }
    .item:hover .thumb img { transform: none; }
  }
</style>
