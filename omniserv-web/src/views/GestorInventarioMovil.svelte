<script lang="ts">
  import { ArrowLeft, Search, ScanLine, Boxes, History, ClipboardCheck, Plus, Minus, X, Check, KeyRound, MapPin } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, appLook, isDarkPaper, type Look } from '../lib/studioLook';
  import AppStudio, { loadApp, type AppLook } from '../lib/AppStudio.svelte';

  // Plantilla "Inventario y almacén móvil": simulador de la app del teléfono para abarrotes y carnes.
  // No canjea códigos reales (eso pasa en la app OmniServ con POST /activation/redeem; hallazgo C4):
  // aquí solo se recorre una demostración. Productos, existencias y lotes son de ejemplo.
  interface Props { tenantName?: string; onBack?: () => void; onClosePortal?: () => void }
  let { tenantName = 'Abarrotes La Esmeralda', onBack, onClosePortal }: Props = $props();
  const handleExit = () => (onBack ? onBack() : onClosePortal?.());

  const featureCatalog = [
    { id: 'escaner', label: 'Escáner de códigos' },
    { id: 'kardex', label: 'Movimientos (kardex)' },
    { id: 'conteo', label: 'Conteo cíclico' },
    { id: 'lotes', label: 'Lote y caducidad' },
  ];
  const storageKey = 'omniserv.plantilla.inventario-movil';
  const defaultLook: Look = {
    font: 'sans', palette: 'dark', ink: '#eceee8', paper: '#121411', accent: '#a6e36a',
    radius: 14, mode: 'lista', theme: 'oscuro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: tenantName, tagline: 'Almacén · Matriz Centro',
    logo: '', cover: '',
    features: { escaner: true, kardex: true, conteo: true, lotes: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }
  // Identidad de la app (ícono, arranque, tema, letra grande, vibración): panel "App".
  let app = $state<AppLook>(loadApp('inventario-movil', defaultLook.businessName, isDarkPaper(defaultLook.paper)));
  const skin = $derived(appLook(look, app.dark));

  type Unit = 'kg' | 'pza' | 'caja';
  type Item = { id: string; code: string; name: string; cat: string; unit: Unit; stock: number; min: number; cost: number; place: string; lot?: string; exp?: string };
  let items = $state<Item[]>([
    { id: 'arr', code: '750100234001', name: 'Arrachera marinada', cat: 'Carnes', unit: 'kg', stock: 14.8, min: 25, cost: 175, place: 'Cámara fría 1 · A', lot: 'L-0922', exp: '29 nov' },
    { id: 'rib', code: '750100234002', name: 'Rib eye corte grueso', cat: 'Carnes', unit: 'kg', stock: 32.4, min: 15, cost: 290, place: 'Vitrina 2', lot: 'L-0920', exp: '4 dic' },
    { id: 'mol', code: '750100234003', name: 'Carne molida 90/10', cat: 'Carnes', unit: 'kg', stock: 8.2, min: 12, cost: 140, place: 'Cámara fría 1 · B', lot: 'L-0925', exp: '23 nov' },
    { id: 'ace', code: '750100234004', name: 'Aceite vegetal 1 L', cat: 'Abarrotes', unit: 'caja', stock: 18, min: 6, cost: 336, place: 'Pasillo 3 · Estante 2' },
    { id: 'arz', code: '750100234005', name: 'Arroz súper extra 25 kg', cat: 'Abarrotes', unit: 'pza', stock: 9, min: 4, cost: 610, place: 'Bodega · Tarima 1' },
    { id: 'qso', code: '750100234006', name: 'Queso Oaxaca de hebra', cat: 'Lácteos', unit: 'kg', stock: 6.5, min: 8, cost: 128, place: 'Refrigerador 3', lot: 'L-0918', exp: '26 nov' },
  ]);
  type Move = { id: number; item: string; kind: 'entrada' | 'salida' | 'merma'; qty: number; unit: Unit; who: string; when: string; note: string };
  let moves = $state<Move[]>([
    { id: 3, item: 'Arrachera marinada', kind: 'salida', qty: 4.2, unit: 'kg', who: 'Mostrador', when: 'Hoy 11:40', note: 'Venta del turno' },
    { id: 2, item: 'Aceite vegetal 1 L', kind: 'entrada', qty: 10, unit: 'caja', who: 'Recepción', when: 'Hoy 9:15', note: 'OC-1082' },
    { id: 1, item: 'Queso Oaxaca de hebra', kind: 'merma', qty: 0.6, unit: 'kg', who: 'Almacén', when: 'Ayer 19:02', note: 'Caducidad' },
  ]);
  const cats = ['Todo', 'Carnes', 'Abarrotes', 'Lácteos'];

  // Activación (demostración)
  // ?app: dentro de la app de Android (D.16) se abre directo la app, sin portada ni marco.
  const enApp = typeof location !== 'undefined' && new URLSearchParams(location.search).has('app');
  let active = $state(enApp);
  let key = $state('');
  let keyMsg = $state('');
  let installing = $state(0);
  async function demo() {
    keyMsg = '';
    for (const p of [18, 46, 74, 100]) { installing = p; await new Promise((r) => setTimeout(r, 420)); }
    active = true;
    installing = 0;
  }
  function tryKey() {
    keyMsg = key.trim() ? 'Los códigos reales se canjean en la app OmniServ del teléfono. Aquí puedes ver la demostración.' : 'Escribe tu código o abre la demostración.';
  }

  // App
  type Tab = 'stock' | 'scan' | 'moves' | 'count';
  let tab = $state<Tab>('stock');
  let cat = $state('Todo');
  let query = $state('');
  let lowOnly = $state(false);
  let sheet = $state<Item | null>(null);
  let kind = $state<Move['kind']>('entrada');
  let qty = $state(1);
  let note = $state('');
  let toast = $state('');
  let counted = $state<Record<string, number>>({});

  const fmt = (n: number, u: Unit) => `${u === 'kg' ? n.toFixed(1) : Math.round(n)} ${u}`;
  const low = (i: Item) => i.stock < i.min;
  const shown = $derived(items.filter((i) => (cat === 'Todo' || i.cat === cat) && (!lowOnly || low(i)) && (!query.trim() || i.name.toLowerCase().includes(query.trim().toLowerCase()) || i.code.includes(query.trim()))));
  const value = $derived(items.reduce((s, i) => s + i.stock * i.cost, 0));
  const lowCount = $derived(items.filter(low).length);
  const countDone = $derived(Object.keys(counted).length);

  function open(i: Item) { sheet = i; kind = 'entrada'; qty = i.unit === 'kg' ? 1 : 1; note = ''; }
  function apply() {
    if (!sheet || qty <= 0) return;
    const i = items.find((x) => x.id === sheet!.id)!;
    i.stock = Math.max(0, kind === 'entrada' ? i.stock + qty : i.stock - qty);
    moves = [{ id: moves.length + 1, item: i.name, kind, qty, unit: i.unit, who: 'Tú', when: 'Ahora', note: note.trim() || (kind === 'merma' ? 'Sin motivo' : '') }, ...moves];
    say(`${kind === 'entrada' ? 'Entrada' : kind === 'salida' ? 'Salida' : 'Merma'} de ${fmt(qty, i.unit)} en ${i.name}`);
    sheet = null;
  }
  function scan(i: Item) { say(`Leído ${i.code}`); open(i); }
  function say(m: string) { toast = m; setTimeout(() => (toast = ''), 2400); }
  const peso = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: 0 });
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sora:wght@400;500;600;700&display=swap" />
</svelte:head>

<div class="inv-page" class:en-app={enApp}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar inventario móvil" />
  <AppStudio id="inventario-movil" bind:app name={look.businessName} tagline={look.tagline} logo={look.logo} ink={skin.ink} paper={skin.paper} accent={skin.accent} hasTabs />
  {#if onBack || onClosePortal}
    <div class="demo-bar">
      <button type="button" onclick={handleExit}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
      <span>Plantilla de ejemplo · Inventario y almacén móvil</span>
    </div>
  {/if}

  <div class="stage">
    <div class="intro">
      <h1>Inventario en la mano, también en la cámara fría.</h1>
      <p>Existencias contra el mínimo, entradas y mermas con el lector, kardex y conteo cíclico. Funciona sin conexión y sincroniza al volver la señal.</p>
    </div>

    <div class="device-frame" style={lookStyle(skin)} {...lookData(skin)}>
      <div class="status-bar"><span>9:41</span><span class="island" aria-hidden="true"></span><span>5G</span></div>
      <div class="app" data-app-root style:zoom={app.bigText ? 1.12 : 1}>
        {#if !active}
          <section class="gate">
            <span class="gate-ico" aria-hidden="true"><KeyRound size={26} /></span>
            <h2>Activa este teléfono</h2>
            <p>Escribe el código que te dio OmniServ al contratar. El teléfono descarga los módulos de tu plan.</p>
            <label class="field"><span class="sr-only">Código de activación</span><input bind:value={key} placeholder="OMNI-XXXX-XXXX-XXXX" class="mono" /></label>
            <button type="button" class="btn ghost" onclick={tryKey}>Activar</button>
            {#if keyMsg}<p class="gate-msg" role="status">{keyMsg}</p>{/if}
            <div class="sep"><span>o</span></div>
            {#if installing}
              <div class="install" role="status"><span class="bar"><span style="width: {installing}%"></span></span><small>Descargando módulos · {installing}%</small></div>
            {:else}
              <button type="button" class="btn" onclick={demo}>Ver demostración: Inventario</button>
            {/if}
          </section>
        {:else}
          <header class="top">
            <div>
              <strong>{look.businessName || tenantName}</strong>
              <small>{look.tagline}</small>
            </div>
            <span class="sync" title="Sincronizado"><span aria-hidden="true"></span>En línea</span>
          </header>

          <main class="screen">
            {#if tab === 'stock'}
              <dl class="kpis">
                <div><dt>Valor en almacén</dt><dd>{peso(value)}</dd></div>
                <div class:warn={lowCount > 0}><dt>Bajo mínimo</dt><dd>{lowCount}</dd></div>
              </dl>
              <label class="search"><Search size={17} aria-hidden="true" /><span class="sr-only">Buscar</span><input type="search" bind:value={query} placeholder="Producto o código" /></label>
              <div class="chips">
                {#each cats as c (c)}<button type="button" aria-pressed={cat === c} onclick={() => (cat = c)}>{c}</button>{/each}
                <button type="button" aria-pressed={lowOnly} onclick={() => (lowOnly = !lowOnly)}>Bajo mínimo</button>
              </div>
              <ul class="list">
                {#each shown as i (i.id)}
                  <li>
                    <button type="button" class="row" onclick={() => open(i)}>
                      <span class="r-main">
                        <strong>{i.name}</strong>
                        <small><MapPin size={12} aria-hidden="true" /> {i.place}</small>
                        {#if on('lotes') && i.lot}<small class="lot">{i.lot} · caduca {i.exp}</small>{/if}
                      </span>
                      <span class="r-stock" class:low={low(i)}>
                        <b>{fmt(i.stock, i.unit)}</b>
                        <span class="gauge" aria-hidden="true"><span style="width: {Math.min(100, (i.stock / (i.min * 2)) * 100)}%"></span><i style="left: 50%"></i></span>
                        <small>mín. {fmt(i.min, i.unit)}</small>
                      </span>
                    </button>
                  </li>
                {/each}
              </ul>
              {#if shown.length === 0}<p class="empty">Nada coincide.</p>{/if}
            {:else if tab === 'scan'}
              <section class="scanner">
                <div class="viewfinder" aria-hidden="true"><span class="laser"></span><span class="c tl"></span><span class="c tr"></span><span class="c bl"></span><span class="c br"></span></div>
                <p class="scan-hint">Apunta al código de barras. En la demostración, toca uno:</p>
                <ul class="codes">
                  {#each items.slice(0, 4) as i (i.id)}
                    <li><button type="button" onclick={() => scan(i)}><span class="mono">{i.code}</span><small>{i.name}</small></button></li>
                  {/each}
                </ul>
              </section>
            {:else if tab === 'moves'}
              <h2 class="h">Movimientos</h2>
              <ol class="moves">
                {#each moves as m (m.id)}
                  <li class={m.kind}>
                    <span class="mv-sign">{m.kind === 'entrada' ? '+' : '−'}</span>
                    <span class="mv-main"><strong>{m.item}</strong><small>{m.when} · {m.who}{m.note ? ` · ${m.note}` : ''}</small></span>
                    <span class="mv-qty">{fmt(m.qty, m.unit)}</span>
                  </li>
                {/each}
              </ol>
            {:else}
              <h2 class="h">Conteo de hoy</h2>
              <div class="count-prog"><span class="bar"><span style="width: {(countDone / items.length) * 100}%"></span></span><small>{countDone} de {items.length} contados</small></div>
              <ul class="count">
                {#each items as i (i.id)}
                  {@const c = counted[i.id]}
                  <li class:done={c !== undefined}>
                    <span class="r-main"><strong>{i.name}</strong><small>Sistema: {fmt(i.stock, i.unit)}</small></span>
                    <span class="stepper sm">
                      <button type="button" onclick={() => (counted = { ...counted, [i.id]: Math.max(0, (c ?? Math.round(i.stock)) - 1) })} aria-label="Restar"><Minus size={14} /></button>
                      <output>{c ?? '—'}</output>
                      <button type="button" onclick={() => (counted = { ...counted, [i.id]: (c ?? Math.round(i.stock)) + 1 })} aria-label="Sumar"><Plus size={14} /></button>
                    </span>
                    {#if c !== undefined}<span class="d" class:bad={c !== Math.round(i.stock)}>{c - Math.round(i.stock) > 0 ? '+' : ''}{c - Math.round(i.stock)}</span>{/if}
                  </li>
                {/each}
              </ul>
            {/if}
          </main>

          <nav class="tabs tabs-{app.tabs}" aria-label="Secciones">
            <button type="button" aria-current={tab === 'stock' ? 'page' : undefined} onclick={() => (tab = 'stock')}><Boxes size={20} />Existencias</button>
            {#if on('escaner')}<button type="button" class="scan-tab" aria-current={tab === 'scan' ? 'page' : undefined} onclick={() => (tab = 'scan')}><ScanLine size={22} />Escanear</button>{/if}
            {#if on('kardex')}<button type="button" aria-current={tab === 'moves' ? 'page' : undefined} onclick={() => (tab = 'moves')}><History size={20} />Kardex</button>{/if}
            {#if on('conteo')}<button type="button" aria-current={tab === 'count' ? 'page' : undefined} onclick={() => (tab = 'count')}><ClipboardCheck size={20} />Conteo</button>{/if}
          </nav>

          {#if sheet}
            <div class="sheet-wrap" role="presentation" onclick={() => (sheet = null)}>
              <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
              <div class="sheet" role="dialog" aria-modal="true" aria-labelledby="sh-t" tabindex="-1" onclick={(e) => e.stopPropagation()}>
                <button type="button" class="close" onclick={() => (sheet = null)} aria-label="Cerrar"><X size={18} /></button>
                <span class="mono sub">{sheet.code}</span>
                <h2 id="sh-t">{sheet.name}</h2>
                <p class="sub">Hay {fmt(sheet.stock, sheet.unit)} · {sheet.place}</p>
                <div class="seg" role="radiogroup" aria-label="Tipo de movimiento">
                  {#each ['entrada', 'salida', 'merma'] as k (k)}
                    <button type="button" role="radio" aria-checked={kind === k} class={k} onclick={() => (kind = k as Move['kind'])}>{k[0].toUpperCase() + k.slice(1)}</button>
                  {/each}
                </div>
                <div class="qty">
                  <button type="button" onclick={() => (qty = Math.max(sheet?.unit === 'kg' ? 0.5 : 1, +(qty - (sheet?.unit === 'kg' ? 0.5 : 1)).toFixed(1)))} aria-label="Menos"><Minus size={20} /></button>
                  <output>{fmt(qty, sheet.unit)}</output>
                  <button type="button" onclick={() => (qty = +(qty + (sheet?.unit === 'kg' ? 0.5 : 1)).toFixed(1))} aria-label="Más"><Plus size={20} /></button>
                </div>
                <label class="field"><span class="sr-only">Nota</span><input bind:value={note} placeholder={kind === 'merma' ? 'Motivo: caducidad, daño…' : 'Nota u orden de compra'} /></label>
                <button type="button" class="btn" onclick={apply}><Check size={18} aria-hidden="true" /> Registrar {kind}</button>
              </div>
            </div>
          {/if}
          {#if toast}<div class="toast" role="status">{toast}</div>{/if}
        {/if}
      </div>
    </div>
  </div>
</div>

<style>
  .inv-page { min-height: 100vh; background: #e9eae6; color: #161814; font-family: 'Sora', system-ui, sans-serif; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; }
  .mono { font-family: var(--font-mono, ui-monospace, monospace); letter-spacing: 0.02em; }
  .demo-bar { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo-bar button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo-bar button:hover { background: #333; }

  .stage { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 64px; align-items: center; width: min(1100px, 100% - 48px); margin: 0 auto; padding: 48px 0 64px; }
  .intro h1 { margin: 0; max-width: 14ch; font-size: clamp(2.2rem, 4vw, 3.4rem); font-weight: 600; line-height: 1.02; letter-spacing: -0.035em; }
  .intro p { margin: 20px 0 0; max-width: 34ch; font-size: 1.02rem; line-height: 1.6; color: #575a52; }

  /* El teléfono: toda la app usa los colores del diseño elegido (--ink, --paper, --accent). */
  .device-frame {
    --soft: color-mix(in srgb, var(--ink) 7%, var(--paper));
    --soft-2: color-mix(in srgb, var(--ink) 12%, var(--paper));
    --mut: color-mix(in srgb, var(--ink) 55%, var(--paper));
    --ln: color-mix(in srgb, var(--ink) 12%, transparent);
    position: relative; width: 390px; height: 800px; overflow: hidden; display: flex; flex-direction: column;
    background: var(--paper); color: var(--ink); font-family: var(--font); border: 10px solid #0d0e0c; border-radius: 52px;
    box-shadow: 0 0 0 1px rgba(0, 0, 0, 0.4), 0 50px 80px -40px rgba(0, 0, 0, 0.55);
  }
  .status-bar { display: flex; justify-content: space-between; align-items: center; height: 40px; padding: 0 26px; font-size: 13px; font-weight: 600; flex: none; }
  .island { width: 96px; height: 26px; border-radius: 999px; background: #0d0e0c; }
  .app { position: relative; flex: 1; min-height: 0; display: flex; flex-direction: column; }
  :is(button, input):focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; width: 100%; min-height: 52px; border: 0; border-radius: var(--radius); background: var(--accent); color: var(--accent-ink); font: 600 15px var(--font); cursor: pointer; transition: filter 150ms, transform 120ms; }
  .btn:hover { filter: brightness(1.06); }
  .btn:active { transform: scale(0.98); }
  .btn.ghost { background: var(--soft); color: var(--ink); }

  .gate { display: flex; flex-direction: column; gap: 12px; padding: 40px 24px; }
  .gate-ico { display: grid; place-items: center; width: 56px; height: 56px; border-radius: 18px; background: var(--soft-2); color: var(--accent); }
  .gate h2 { margin: 10px 0 0; font-size: 26px; font-weight: 600; letter-spacing: -0.02em; }
  .gate > p { margin: 0 0 8px; font-size: 14px; line-height: 1.55; color: var(--mut); }
  .gate-msg { margin: 0; font-size: 13px; line-height: 1.5; color: var(--accent); }
  .field input { width: 100%; min-height: 50px; padding: 0 14px; border: 1px solid var(--ln); border-radius: var(--radius); box-shadow: none; background: var(--soft); color: var(--ink); font: inherit; font-size: 16px; }
  .field input:focus { border-color: var(--accent); box-shadow: none; }
  .sep { display: flex; align-items: center; gap: 10px; margin: 8px 0; color: var(--mut); font-size: 12px; }
  .sep::before, .sep::after { content: ''; flex: 1; height: 1px; background: var(--ln); }
  .install small { display: block; margin-top: 8px; font-size: 12.5px; color: var(--mut); }
  .bar { display: block; height: 6px; border-radius: 999px; background: var(--soft-2); overflow: hidden; }
  .bar span { display: block; height: 100%; background: var(--accent); border-radius: inherit; transition: width 380ms ease; }

  .top { display: flex; justify-content: space-between; align-items: center; padding: 6px 20px 12px; }
  .top strong { display: block; font-size: 17px; font-weight: 600; letter-spacing: -0.01em; }
  .top small { font-size: 12px; color: var(--mut); }
  .sync { display: inline-flex; align-items: center; gap: 6px; font-size: 12px; color: var(--mut); }
  .sync span { width: 7px; height: 7px; border-radius: 999px; background: var(--accent); }
  .screen { flex: 1; min-height: 0; overflow-y: auto; padding: 4px 20px 20px; scrollbar-width: none; }

  .kpis { display: grid; grid-template-columns: 1.4fr 1fr; gap: 8px; margin: 0 0 14px; }
  .kpis div { padding: 14px; border-radius: var(--radius); background: var(--soft); }
  .kpis div.warn { background: color-mix(in srgb, #e5484d 18%, var(--paper)); }
  .kpis dt { font-size: 11.5px; color: var(--mut); }
  .kpis dd { margin: 4px 0 0; font-size: 22px; font-weight: 600; letter-spacing: -0.02em; font-variant-numeric: tabular-nums; }
  .search { display: flex; align-items: center; gap: 8px; min-height: 46px; padding: 0 14px; border-radius: var(--radius); background: var(--soft); color: var(--mut); }
  .search input { flex: 1; min-width: 0; min-height: 44px; padding: 0; border: 0; outline: 0; box-shadow: none; background: transparent; color: var(--ink); font: inherit; font-size: 16px; }
  .chips { display: flex; gap: 6px; overflow-x: auto; margin: 10px -20px 6px; padding: 0 20px; scrollbar-width: none; }
  .chips button { flex: none; min-height: 34px; padding: 0 12px; border: 1px solid var(--ln); border-radius: 999px; background: transparent; color: var(--ink); font: 500 12.5px var(--font); cursor: pointer; }
  .chips button[aria-pressed='true'] { background: var(--ink); border-color: var(--ink); color: var(--paper); }
  .list, .moves, .count, .codes { list-style: none; margin: 0; padding: 0; }
  .row { display: grid; grid-template-columns: 1fr auto; gap: 12px; width: 100%; padding: 14px 0; border: 0; border-bottom: 1px solid var(--ln); background: transparent; color: var(--ink); font: inherit; text-align: left; cursor: pointer; }
  .r-main { display: flex; flex-direction: column; gap: 3px; min-width: 0; }
  .r-main strong { font-size: 14.5px; font-weight: 600; }
  .r-main small { display: inline-flex; align-items: center; gap: 4px; font-size: 12px; color: var(--mut); }
  .lot { font-family: var(--font-mono, ui-monospace, monospace); font-size: 11px !important; }
  .r-stock { display: flex; flex-direction: column; align-items: flex-end; gap: 4px; }
  .r-stock b { font-size: 15px; font-weight: 600; font-variant-numeric: tabular-nums; }
  .r-stock.low b { color: #ff6b6b; }
  .r-stock small { font-size: 11px; color: var(--mut); }
  .gauge { position: relative; width: 74px; height: 5px; border-radius: 999px; background: var(--soft-2); }
  .gauge > span { display: block; height: 100%; border-radius: inherit; background: var(--accent); }
  .r-stock.low .gauge > span { background: #ff6b6b; }
  .gauge i { position: absolute; top: -3px; width: 1.5px; height: 11px; background: var(--mut); }
  .empty { color: var(--mut); font-size: 14px; }

  .scanner { padding-top: 8px; }
  .viewfinder { position: relative; height: 230px; border-radius: calc(var(--radius) + 6px); background: repeating-linear-gradient(90deg, color-mix(in srgb, var(--ink) 10%, transparent) 0 2px, transparent 2px 7px), #050605; overflow: hidden; }
  .laser { position: absolute; left: 16%; right: 16%; height: 2px; background: #ff4d4d; box-shadow: 0 0 12px 2px rgba(255, 77, 77, 0.7); animation: sweep 2.4s ease-in-out infinite alternate; }
  @keyframes sweep { from { top: 22%; } to { top: 76%; } }
  .c { position: absolute; width: 28px; height: 28px; border: 3px solid var(--accent); }
  .tl { top: 18px; left: 18px; border-right: 0; border-bottom: 0; border-radius: 10px 0 0 0; }
  .tr { top: 18px; right: 18px; border-left: 0; border-bottom: 0; border-radius: 0 10px 0 0; }
  .bl { bottom: 18px; left: 18px; border-right: 0; border-top: 0; border-radius: 0 0 0 10px; }
  .br { bottom: 18px; right: 18px; border-left: 0; border-top: 0; border-radius: 0 0 10px 0; }
  .scan-hint { margin: 16px 0 8px; font-size: 13px; color: var(--mut); }
  .codes { display: grid; gap: 8px; }
  .codes button { display: flex; flex-direction: column; align-items: flex-start; gap: 2px; width: 100%; padding: 12px 14px; border: 1px solid var(--ln); border-radius: var(--radius); background: var(--soft); color: var(--ink); font: inherit; cursor: pointer; }
  .codes button:hover { border-color: var(--accent); }
  .codes small { font-size: 12px; color: var(--mut); }

  .h { margin: 6px 0 12px; font-size: 22px; font-weight: 600; letter-spacing: -0.02em; }
  .moves li { display: grid; grid-template-columns: 30px 1fr auto; align-items: center; gap: 12px; padding: 12px 0; border-bottom: 1px solid var(--ln); }
  .mv-sign { display: grid; place-items: center; width: 30px; height: 30px; border-radius: 10px; font-weight: 700; }
  .entrada .mv-sign { background: color-mix(in srgb, var(--accent) 22%, var(--paper)); color: var(--accent); }
  .salida .mv-sign { background: var(--soft-2); }
  .merma .mv-sign { background: color-mix(in srgb, #ff6b6b 22%, var(--paper)); color: #ff8f8f; }
  .mv-main { display: flex; flex-direction: column; min-width: 0; }
  .mv-main strong { font-size: 14px; font-weight: 600; }
  .mv-main small { font-size: 11.5px; color: var(--mut); }
  .mv-qty { font-size: 13.5px; font-weight: 600; font-variant-numeric: tabular-nums; }
  .count-prog small { display: block; margin: 8px 0 6px; font-size: 12px; color: var(--mut); }
  .count li { display: grid; grid-template-columns: 1fr auto 36px; align-items: center; gap: 10px; padding: 12px 0; border-bottom: 1px solid var(--ln); }
  .count li.done .r-main strong { color: var(--mut); }
  .d { text-align: right; font-size: 13px; font-weight: 700; color: var(--accent); }
  .d.bad { color: #ff8f8f; }
  .stepper { display: inline-flex; align-items: center; border-radius: 999px; background: var(--soft); }
  .stepper button { display: grid; place-items: center; width: 36px; height: 36px; border: 0; background: transparent; color: var(--ink); cursor: pointer; }
  .stepper output { min-width: 26px; text-align: center; font-weight: 600; font-variant-numeric: tabular-nums; font-size: 14px; }

  .tabs { display: grid; grid-auto-flow: column; grid-auto-columns: 1fr; padding: 8px 10px 18px; border-top: 1px solid var(--ln); background: var(--paper); flex: none; }
  .tabs button { display: flex; flex-direction: column; align-items: center; gap: 4px; min-height: 52px; border: 0; background: transparent; color: var(--mut); font: 500 11px var(--font); cursor: pointer; }
  .tabs button[aria-current='page'] { color: var(--ink); }
  .tabs-icons button { font-size: 0; gap: 0; }
  .tabs-floating { margin: 0 14px 14px; padding: 6px; border: 0; border-radius: 22px; background: var(--soft-2); box-shadow: 0 12px 30px -14px rgba(0, 0, 0, 0.6); }
  .tabs-floating button { font-size: 0; gap: 0; min-height: 46px; }
  .tabs .scan-tab :global(svg) { padding: 8px; width: 40px; height: 40px; border-radius: 14px; background: var(--accent); color: var(--accent-ink); margin-top: -12px; }

  .sheet-wrap { position: absolute; inset: 0; z-index: 10; display: flex; align-items: flex-end; background: rgba(0, 0, 0, 0.5); }
  .sheet { position: relative; display: grid; gap: 12px; width: 100%; padding: 22px 20px 26px; background: var(--paper); border-radius: 26px 26px 0 0; animation: up 240ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  @keyframes up { from { transform: translateY(24px); opacity: 0; } to { transform: none; opacity: 1; } }
  .sheet h2 { margin: -6px 0 0; padding-right: 40px; font-size: 21px; font-weight: 600; letter-spacing: -0.02em; }
  .sub { margin: 0; font-size: 12.5px; color: var(--mut); }
  .close { position: absolute; top: 14px; right: 14px; display: grid; place-items: center; width: 40px; height: 40px; border: 0; border-radius: 999px; background: var(--soft); color: var(--ink); cursor: pointer; }
  .seg { display: grid; grid-template-columns: repeat(3, 1fr); gap: 4px; padding: 4px; border-radius: calc(var(--radius) + 2px); background: var(--soft); }
  .seg button { min-height: 40px; border: 0; border-radius: var(--radius); background: transparent; color: var(--mut); font: 600 13px var(--font); cursor: pointer; }
  .seg button[aria-checked='true'] { background: var(--paper); color: var(--ink); box-shadow: 0 1px 3px rgba(0, 0, 0, 0.3); }
  .seg button.merma[aria-checked='true'] { color: #ff8f8f; }
  .qty { display: flex; align-items: center; justify-content: space-between; padding: 6px; border-radius: calc(var(--radius) + 2px); background: var(--soft); }
  .qty button { display: grid; place-items: center; width: 52px; height: 52px; border: 0; border-radius: var(--radius); background: var(--soft-2); color: var(--ink); cursor: pointer; }
  .qty output { font-size: 30px; font-weight: 600; letter-spacing: -0.02em; font-variant-numeric: tabular-nums; }
  .toast { position: absolute; left: 16px; right: 16px; top: 8px; z-index: 20; padding: 12px 14px; border-radius: var(--radius); background: var(--ink); color: var(--paper); font-size: 13px; font-weight: 500; text-align: center; }

  @media (max-width: 900px) {
    .stage { grid-template-columns: 1fr; justify-items: center; gap: 32px; padding-top: 28px; }
    .intro { text-align: center; }
    .intro h1, .intro p { margin-inline: auto; }
  }
  @media (max-width: 440px) {
    .demo-bar span { display: none; }
    .stage { width: 100%; padding: 20px 0 32px; }
    .intro { padding: 0 20px; }
    .device-frame { width: 100%; height: 760px; border: 0; border-radius: 0; box-shadow: none; }
  }
  /* Dentro de la app de Android: solo la app, a pantalla completa. */
  .en-app .intro, .en-app .demo-bar, .en-app .status-bar { display: none; }
  .en-app .stage { display: block; width: 100%; padding: 0; margin: 0; }
  .en-app .device-frame { width: 100%; height: 100dvh; border: 0; border-radius: 0; box-shadow: none; }
  @media (prefers-reduced-motion: reduce) { .laser, .sheet { animation: none; } .bar span, .btn { transition: none; } }
</style>
