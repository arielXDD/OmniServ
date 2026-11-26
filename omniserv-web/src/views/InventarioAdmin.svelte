<script lang="ts">
  import { ArrowLeft, X, Search, Minus, Plus, Check, Send, PackageCheck, ArrowRightLeft, AlertTriangle } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, appLook, isDarkPaper, type Look } from '../lib/studioLook';
  import { money } from '../lib/format';
  import { weightedCost, marginPct, toCents } from '../lib/posCalc';

  // Plantilla "Inventario y compras" para una ferretería con dos sucursales, como trabaja el encargado:
  // ve qué se acaba antes de que el proveedor alcance a surtir, arma el pedido en múltiplos de caja,
  // recibe contra la orden (faltantes, dañados, alza de costo) y cuenta un pasillo a ciegas. Datos de ejemplo.
  let { onBack }: { onBack: () => void } = $props();
  const m = (c: number) => money(c / 100);

  const featureCatalog = [
    { id: 'sucursales', label: 'Dos sucursales y traspasos' },
    { id: 'recibir', label: 'Recepción contra la orden' },
    { id: 'conteo', label: 'Conteo a ciegas por pasillo' },
    { id: 'precio', label: 'Sugerir precio cuando sube el costo' },
  ];
  const storageKey = 'omniserv.plantilla.inventario-admin';
  const defaultLook: Look = {
    font: 'outfit', palette: 'graphite', ink: '#1c1a17', paper: '#f2f1ee', accent: '#c2531a',
    radius: 6, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: 'Ferretería El Tornillo', tagline: 'Compras e inventario', logo: '', cover: '',
    features: { sucursales: true, recibir: true, conteo: true, precio: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }
  const L = $derived(appLook(look, look.theme === 'oscuro' || isDarkPaper(look.paper)));

  const branches = ['Centro', 'Norte'] as const;
  type Branch = (typeof branches)[number];
  type Supplier = { id: string; name: string; lead: number; phone: string; terms: string };
  const suppliers: Supplier[] = [
    { id: 'fij', name: 'Fijaciones del Bajío', lead: 3, phone: '477 210 4455', terms: 'Crédito 30 días' },
    { id: 'col', name: 'Colores y Recubrimientos', lead: 5, phone: '33 3615 2290', terms: 'Crédito 15 días' },
    { id: 'mat', name: 'Materiales Hernández', lead: 1, phone: '442 118 7302', terms: 'Contado' },
    { id: 'ele', name: 'Eléctrica del Norte', lead: 4, phone: '81 8340 1177', terms: 'Crédito 30 días' },
    { id: 'plo', name: 'Hidráulica Prado', lead: 2, phone: '55 5682 0915', terms: 'Crédito 15 días' },
  ];
  const sup = (id: string) => suppliers.find((s) => s.id === id)!;

  // daily: venta promedio por día de los últimos 30 días. pack: cuánto trae la caja del proveedor.
  type Product = { sku: string; name: string; aisle: string; supplier: string; cost: number; price: number; stock: Record<Branch, number>; daily: number; pack: number; unit: string };
  let products = $state<Product[]>([
    { sku: 'TOR-0612', name: 'Tornillo para madera 1/4" × 2"', aisle: 'Pasillo 1', supplier: 'fij', cost: 8900, price: 14500, stock: { Centro: 34, Norte: 12 }, daily: 3.1, pack: 10, unit: 'caja' },
    { sku: 'TAQ-0008', name: 'Taquete plástico 5/16"', aisle: 'Pasillo 1', supplier: 'fij', cost: 3100, price: 5500, stock: { Centro: 8, Norte: 4 }, daily: 4.4, pack: 20, unit: 'bolsa' },
    { sku: 'ANC-1210', name: 'Ancla expansiva 3/8"', aisle: 'Pasillo 1', supplier: 'fij', cost: 650, price: 1200, stock: { Centro: 140, Norte: 90 }, daily: 9, pack: 50, unit: 'pza' },
    { sku: 'PIN-V19', name: 'Pintura vinílica blanca 19 L', aisle: 'Pasillo 3', supplier: 'col', cost: 128000, price: 189000, stock: { Centro: 6, Norte: 3 }, daily: 1.1, pack: 1, unit: 'cubeta' },
    { sku: 'PIN-E04', name: 'Esmalte negro brillante 4 L', aisle: 'Pasillo 3', supplier: 'col', cost: 41500, price: 64900, stock: { Centro: 11, Norte: 7 }, daily: 0.6, pack: 4, unit: 'galón' },
    { sku: 'BRO-0003', name: 'Brocha de cerda 3"', aisle: 'Pasillo 3', supplier: 'col', cost: 3800, price: 6900, stock: { Centro: 2, Norte: 0 }, daily: 1.8, pack: 12, unit: 'pza' },
    { sku: 'CEM-50', name: 'Cemento gris 50 kg', aisle: 'Patio', supplier: 'mat', cost: 21500, price: 27900, stock: { Centro: 48, Norte: 60 }, daily: 12, pack: 1, unit: 'bulto' },
    { sku: 'VAR-38', name: 'Varilla corrugada 3/8"', aisle: 'Patio', supplier: 'mat', cost: 14200, price: 18900, stock: { Centro: 85, Norte: 30 }, daily: 6, pack: 1, unit: 'pza' },
    { sku: 'CAB-12', name: 'Cable THW calibre 12, rollo 100 m', aisle: 'Pasillo 2', supplier: 'ele', cost: 98000, price: 139000, stock: { Centro: 4, Norte: 5 }, daily: 0.8, pack: 1, unit: 'rollo' },
    { sku: 'CON-DUP', name: 'Contacto dúplex polarizado', aisle: 'Pasillo 2', supplier: 'ele', cost: 2400, price: 4500, stock: { Centro: 66, Norte: 41 }, daily: 3.5, pack: 10, unit: 'pza' },
    { sku: 'FOC-LED9', name: 'Foco LED 9 W luz cálida', aisle: 'Pasillo 2', supplier: 'ele', cost: 2100, price: 3900, stock: { Centro: 120, Norte: 18 }, daily: 5.2, pack: 24, unit: 'pza' },
    { sku: 'LLA-MEZ', name: 'Llave mezcladora para lavabo', aisle: 'Pasillo 4', supplier: 'plo', cost: 38500, price: 59900, stock: { Centro: 5, Norte: 2 }, daily: 0.5, pack: 1, unit: 'pza' },
    { sku: 'TUB-CPVC', name: 'Tubo CPVC 1/2" × 6 m', aisle: 'Pasillo 4', supplier: 'plo', cost: 8700, price: 13500, stock: { Centro: 22, Norte: 9 }, daily: 2.9, pack: 10, unit: 'tramo' },
    { sku: 'CIN-TEF', name: 'Cinta teflón 1/2"', aisle: 'Pasillo 4', supplier: 'plo', cost: 450, price: 1000, stock: { Centro: 210, Norte: 160 }, daily: 11, pack: 100, unit: 'pza' },
  ]);
  const bySku = (sku: string) => products.find((p) => p.sku === sku)!;
  let branch = $state<'Ambas' | Branch>('Ambas');
  const qty = (p: Product) => (branch === 'Ambas' || !on('sucursales') ? p.stock.Centro + (on('sucursales') ? p.stock.Norte : 0) : p.stock[branch]);

  // ——— Órdenes ———
  type POLine = { sku: string; qty: number; got: number; damaged: number; cost: number };
  type PO = { id: string; supplier: string; status: 'borrador' | 'enviada' | 'parcial' | 'recibida'; eta: string; lines: POLine[] };
  const dayName = (plus: number) => { const d = new Date(); d.setDate(d.getDate() + plus); return plus === 0 ? 'hoy' : plus === 1 ? 'mañana' : d.toLocaleDateString('es-MX', { weekday: 'long', day: 'numeric' }); };
  let orders = $state<PO[]>([
    { id: 'OC-0313', supplier: 'col', status: 'enviada', eta: 'hoy', lines: [{ sku: 'PIN-V19', qty: 8, got: 0, damaged: 0, cost: 128000 }, { sku: 'PIN-E04', qty: 8, got: 0, damaged: 0, cost: 41500 }] },
    { id: 'OC-0314', supplier: 'ele', status: 'parcial', eta: 'mañana', lines: [{ sku: 'FOC-LED9', qty: 96, got: 48, damaged: 0, cost: 2050 }, { sku: 'CAB-12', qty: 4, got: 4, damaged: 0, cost: 98000 }] },
  ]);
  let poSeq = 315;
  const onOrder = (sku: string) => orders.filter((o) => o.status === 'enviada' || o.status === 'parcial').flatMap((o) => o.lines).filter((l) => l.sku === sku).reduce((s, l) => s + l.qty - l.got, 0);
  const coverage = (p: Product) => (p.daily > 0 ? qty(p) / p.daily : 99);
  const SAFETY = 3; // días de colchón sobre el tiempo de entrega
  const REVIEW = 14; // se pide para dos semanas
  const urgent = (p: Product) => coverage(p) < sup(p.supplier).lead + SAFETY && onOrder(p.sku) < p.daily * (sup(p.supplier).lead + SAFETY);
  const suggest = (p: Product) => { const need = p.daily * (sup(p.supplier).lead + REVIEW) - qty(p) - onOrder(p.sku); return Math.max(p.pack, Math.ceil(need / p.pack) * p.pack); };

  let toast = $state('');
  function flash(t: string) { toast = t; setTimeout(() => { if (toast === t) toast = ''; }, 2800); }

  function addToDraft(p: Product) {
    let po = orders.find((o) => o.supplier === p.supplier && o.status === 'borrador');
    if (!po) { po = { id: `OC-0${poSeq++}`, supplier: p.supplier, status: 'borrador', eta: '', lines: [] }; orders.unshift(po); }
    const ex = po.lines.find((l) => l.sku === p.sku);
    if (ex) { flash(`${p.name} ya está en el pedido a ${sup(p.supplier).name}.`); return; }
    po.lines.push({ sku: p.sku, qty: suggest(p), got: 0, damaged: 0, cost: p.cost });
    flash(`Agregado al pedido de ${sup(p.supplier).name}.`);
  }
  const inDraft = (sku: string) => orders.some((o) => o.status === 'borrador' && o.lines.some((l) => l.sku === sku));
  const poTotal = (o: PO) => o.lines.reduce((s, l) => s + l.qty * l.cost, 0);
  function sendPO(o: PO) {
    o.status = 'enviada'; o.eta = dayName(sup(o.supplier).lead);
    flash(`${o.id} enviada por WhatsApp a ${sup(o.supplier).name}. Llega ${o.eta}.`);
  }
  const waText = (o: PO) => [`Hola, pedido ${o.id} de ${look.businessName}:`, ...o.lines.map((l) => `• ${l.qty} ${bySku(l.sku).unit} ${bySku(l.sku).name} (${l.sku})`), 'Gracias.'].join('\n');

  // ——— Recepción ———
  let recvId = $state<string | null>(null);
  const recv = $derived(orders.find((o) => o.id === recvId) ?? null);
  let draftRecv = $state<Record<string, { got: number; damaged: number; cost: string }>>({});
  function startRecv(o: PO) {
    recvId = o.id; view = 'recibir';
    draftRecv = Object.fromEntries(o.lines.map((l) => [l.sku, { got: l.qty - l.got, damaged: 0, cost: (l.cost / 100).toFixed(2) }]));
  }
  const costUp = (l: POLine) => { const c = toCents(draftRecv[l.sku]?.cost ?? ''); return c && c > bySku(l.sku).cost * 1.05 ? Math.round(((c - bySku(l.sku).cost) / bySku(l.sku).cost) * 100) : 0; };
  // Mantiene el margen actual con el costo nuevo, redondeado a 50 centavos como se etiqueta en piso.
  const newPrice = (p: Product, c: number) => Math.ceil((p.price * c) / p.cost / 50) * 50;
  let updatePrice = $state<Record<string, boolean>>({});
  function confirmRecv() {
    const o = recv!; let any = 0;
    for (const l of o.lines) {
      const d = draftRecv[l.sku]; if (!d) continue;
      const good = Math.max(0, Math.min(d.got, l.qty - l.got) - d.damaged);
      const p = bySku(l.sku); const c = toCents(d.cost) || l.cost;
      if (good) {
        if (on('precio') && updatePrice[l.sku] && costUp(l)) p.price = newPrice(p, c);
        p.cost = weightedCost(p.stock.Centro + p.stock.Norte, p.cost, good, c);
        p.stock.Centro += good; any += good;
        moves.push({ sku: p.sku, kind: 'Entrada', qty: good, branch: 'Centro', note: o.id, at: 'hoy' });
      }
      if (d.damaged) moves.push({ sku: p.sku, kind: 'Rechazo', qty: 0, branch: 'Centro', note: `${d.damaged} dañados devueltos al proveedor`, at: 'hoy' });
      l.got += Math.min(d.got, l.qty - l.got) - d.damaged; l.damaged += d.damaged; l.cost = c;
    }
    o.status = o.lines.every((l) => l.got >= l.qty) ? 'recibida' : 'parcial';
    flash(o.status === 'recibida' ? `${o.id} completa: ${any} piezas al inventario.` : `${o.id}: entraron ${any}; lo faltante sigue pendiente con el proveedor.`);
    recvId = null; updatePrice = {};
  }

  // ——— Kardex, ajustes y traspasos ———
  type Move = { sku: string; kind: string; qty: number; branch: Branch; note: string; at: string };
  let moves = $state<Move[]>([
    { sku: 'TAQ-0008', kind: 'Entrada', qty: 40, branch: 'Centro', note: 'OC-0311', at: 'jue' },
    { sku: 'TAQ-0008', kind: 'Venta', qty: -30, branch: 'Centro', note: 'Mostrador', at: 'sáb' },
    { sku: 'TAQ-0008', kind: 'Merma', qty: -2, branch: 'Centro', note: 'Bolsa rota', at: 'ayer' },
    { sku: 'BRO-0003', kind: 'Traspaso', qty: -4, branch: 'Norte', note: 'A Centro', at: 'lun' },
  ]);
  let openSku = $state<string | null>(null);
  const open = $derived(openSku ? bySku(openSku) : null);
  let trQty = $state('');
  let trFrom = $state<Branch>('Centro');
  function transfer() {
    const p = open!; const n = Math.floor(Number(trQty)); const to: Branch = trFrom === 'Centro' ? 'Norte' : 'Centro';
    if (!(n > 0)) return;
    if (n > p.stock[trFrom]) { flash(`En ${trFrom} solo hay ${p.stock[trFrom]}.`); return; }
    p.stock[trFrom] -= n; p.stock[to] += n;
    moves.push({ sku: p.sku, kind: 'Traspaso', qty: -n, branch: trFrom, note: `A ${to}`, at: 'hoy' }, { sku: p.sku, kind: 'Traspaso', qty: n, branch: to, note: `De ${trFrom}`, at: 'hoy' });
    trQty = ''; flash(`${n} ${p.unit} van de ${trFrom} a ${to}.`);
  }

  // ——— Conteo a ciegas ———
  const aisles = [...new Set(products.map((p) => p.aisle))].sort((a, b) => a.localeCompare(b, 'es', { numeric: true }));
  let aisle = $state(aisles[0]);
  let counts = $state<Record<string, string>>({});
  let compared = $state(false);
  const aisleItems = $derived(products.filter((p) => p.aisle === aisle));
  const diffs = $derived(aisleItems.map((p) => ({ p, counted: counts[p.sku] === undefined || counts[p.sku] === '' ? null : Math.max(0, Math.floor(Number(counts[p.sku]))), sys: p.stock.Centro }))
    .map((r) => ({ ...r, diff: r.counted === null ? 0 : r.counted - r.sys })));
  const diffValue = $derived(diffs.reduce((s, r) => s + r.diff * r.p.cost, 0));
  function applyCount() {
    for (const r of diffs) if (r.counted !== null && r.diff) { r.p.stock.Centro = r.counted; moves.push({ sku: r.p.sku, kind: 'Ajuste', qty: r.diff, branch: 'Centro', note: `Conteo ${aisle}`, at: 'hoy' }); }
    flash(`Conteo de ${aisle} aplicado. Diferencia de ${m(Math.abs(diffValue))} a costo.`);
    counts = {}; compared = false;
  }

  // ——— Vista ———
  type View = 'hoy' | 'productos' | 'pedidos' | 'recibir' | 'conteo';
  let view = $state<View>('hoy');
  let q = $state('');
  const urgentList = $derived(products.filter(urgent).sort((a, b) => coverage(a) - sup(a.supplier).lead - (coverage(b) - sup(b.supplier).lead)));
  const arriving = $derived(orders.filter((o) => (o.status === 'enviada' || o.status === 'parcial')));
  const drafts = $derived(orders.filter((o) => o.status === 'borrador'));
  const shown = $derived(products.filter((p) => !q.trim() || `${p.sku} ${p.name}`.toLowerCase().includes(q.trim().toLowerCase())));
  const stockValue = $derived(products.reduce((s, p) => s + qty(p) * p.cost, 0));
  const SCALE = 30; // la barra de cobertura muestra 30 días
  const tabs = $derived([
    { id: 'hoy', label: 'Hoy' }, { id: 'productos', label: 'Productos' }, { id: 'pedidos', label: `Pedidos${drafts.length ? ` (${drafts.length})` : ''}` },
    ...(on('recibir') ? [{ id: 'recibir', label: 'Recibir' }] : []), ...(on('conteo') ? [{ id: 'conteo', label: 'Conteo' }] : []),
  ] as { id: View; label: string }[]);
</script>

{#snippet cover(p: Product)}
  {@const c = coverage(p)}
  {@const lead = sup(p.supplier).lead}
  <span class="cov" class:short={c < lead + SAFETY} title="Alcanza {c.toFixed(1)} días; el proveedor tarda {lead}">
    <span class="cov-bar"><i style="width:{Math.min(100, (c / SCALE) * 100)}%"></i><b style="left:{(lead / SCALE) * 100}%"></b></span>
    <span class="num">{c >= SCALE ? `+${SCALE}` : c.toFixed(c < 10 ? 1 : 0)} d</span>
  </span>
{/snippet}

<div class="inv" class:modal={!!open} style={lookStyle(L)} {...lookData(L)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar inventario" />

  <header class="bar">
    <button type="button" class="ico" onclick={onBack} aria-label="Volver a plantillas"><ArrowLeft size={18} /></button>
    <span class="brand">{#if look.logo}<img src={look.logo} alt="" />{/if}<strong>{look.businessName}</strong><span>{look.tagline}</span></span>
    {#if on('sucursales')}
      <label class="branch"><span class="sr-only">Sucursal</span>
        <select bind:value={branch}><option>Ambas</option>{#each branches as b (b)}<option>{b}</option>{/each}</select>
      </label>
    {/if}
  </header>
  <nav class="tabs" aria-label="Secciones">
    {#each tabs as t (t.id)}<button type="button" class:on={view === t.id} aria-current={view === t.id ? 'page' : undefined} onclick={() => (view = t.id)}>{t.label}</button>{/each}
  </nav>

  <main class="body">
    {#if view === 'hoy'}
      <section class="lead">
        <h1>{urgentList.length ? `${urgentList.length} productos se acaban antes de que llegue el surtido` : 'Nada se acaba antes de que llegue el surtido'}</h1>
        <p class="soft">La barra es cuántos días alcanza lo que tienes con lo que vendes al día. La marca es lo que tarda el proveedor en entregar.</p>
      </section>
      <ul class="urgent">
        {#each urgentList as p (p.sku)}
          <li>
            <span class="u-name"><strong>{p.name}</strong><small class="soft">{qty(p)} {p.unit}, vendes {p.daily.toLocaleString('es-MX')} al día. {sup(p.supplier).name} tarda {sup(p.supplier).lead} {sup(p.supplier).lead === 1 ? 'día' : 'días'}.</small></span>
            {@render cover(p)}
            {#if inDraft(p.sku)}<span class="ok"><Check size={15} /> En el pedido</span>
            {:else}<button type="button" class="btn" onclick={() => addToDraft(p)}>Pedir {suggest(p)}</button>{/if}
          </li>
        {/each}
      </ul>
      <div class="cols">
        <section>
          <h2>En camino</h2>
          {#each arriving as o (o.id)}
            <div class="row-l">
              <span><strong>{sup(o.supplier).name}</strong><small class="soft">{o.id}, {o.lines.length} productos, llega {o.eta}</small></span>
              {#if on('recibir')}<button type="button" class="btn ghost" onclick={() => startRecv(o)}><PackageCheck size={16} /> Recibir</button>{/if}
            </div>
          {:else}<p class="soft">No hay pedidos en camino.</p>{/each}
        </section>
        <section>
          <h2>Inventario</h2>
          <dl class="facts">
            <div><dt>Valor a costo</dt><dd class="num">{m(stockValue)}</dd></div>
            <div><dt>Productos</dt><dd class="num">{products.length}</dd></div>
            <div><dt>Pedidos por enviar</dt><dd class="num">{drafts.length}</dd></div>
          </dl>
          {#if on('conteo')}<button type="button" class="link" onclick={() => (view = 'conteo')}>Toca contar {aisles[0]} esta semana</button>{/if}
        </section>
      </div>

    {:else if view === 'productos'}
      <div class="tools">
        <label class="search"><Search size={16} /><span class="sr-only">Buscar</span><input bind:value={q} placeholder="SKU o nombre" /></label>
        <span class="soft">{shown.length} productos</span>
      </div>
      <div class="tbl-wrap">
        <table class="tbl">
          <thead><tr><th>Producto</th>{#if on('sucursales') && branch === 'Ambas'}<th class="r">Centro</th><th class="r">Norte</th>{:else}<th class="r">Existencia</th>{/if}<th>Alcanza</th><th class="r">Costo</th><th class="r">Precio</th><th class="r">Margen</th></tr></thead>
          <tbody>
            {#each shown as p (p.sku)}
              <tr onclick={() => { openSku = p.sku; trQty = ''; }} class:sel={openSku === p.sku}>
                <td><button type="button" class="link name" onclick={(e) => { e.stopPropagation(); openSku = p.sku; trQty = ''; }}>{p.name}</button><small class="soft">{p.sku}, {p.aisle}</small></td>
                {#if on('sucursales') && branch === 'Ambas'}<td class="r num">{p.stock.Centro}</td><td class="r num">{p.stock.Norte}</td>{:else}<td class="r num">{qty(p)}</td>{/if}
                <td>{@render cover(p)}</td>
                <td class="r num">{m(p.cost)}</td>
                <td class="r num">{m(p.price)}</td>
                <td class="r num" class:bad={marginPct(p.price, p.cost) < 20}>{marginPct(p.price, p.cost)}%</td>
              </tr>
            {/each}
          </tbody>
        </table>
      </div>

    {:else if view === 'pedidos'}
      {#each orders.filter((o) => o.status !== 'recibida') as o (o.id)}
        <article class="po">
          <header>
            <span><strong>{sup(o.supplier).name}</strong><small class="soft">{o.id}, {sup(o.supplier).terms}, entrega en {sup(o.supplier).lead} {sup(o.supplier).lead === 1 ? 'día' : 'días'}</small></span>
            <span class="st st-{o.status}">{o.status === 'borrador' ? 'Por enviar' : o.status === 'enviada' ? `Llega ${o.eta}` : `Falta parte, llega ${o.eta}`}</span>
          </header>
          <ul>
            {#each o.lines as l (l.sku)}
              {@const p = bySku(l.sku)}
              <li>
                <span>{p.name}<small class="soft">caja de {p.pack}, {m(l.cost)} c/u</small></span>
                {#if o.status === 'borrador'}
                  <span class="step">
                    <button type="button" class="ico" onclick={() => (l.qty = Math.max(p.pack, l.qty - p.pack))} aria-label="Una caja menos"><Minus size={15} /></button>
                    <b class="num">{l.qty}</b>
                    <button type="button" class="ico" onclick={() => (l.qty += p.pack)} aria-label="Una caja más"><Plus size={15} /></button>
                    <button type="button" class="ico" onclick={() => { o.lines = o.lines.filter((x) => x.sku !== l.sku); if (!o.lines.length) orders = orders.filter((x) => x.id !== o.id); }} aria-label="Quitar {p.name}"><X size={15} /></button>
                  </span>
                {:else}<span class="num">{l.got} de {l.qty}</span>{/if}
                <span class="num r">{m(l.qty * l.cost)}</span>
              </li>
            {/each}
          </ul>
          <footer>
            <span class="num">{m(poTotal(o))} <small class="soft">más IVA</small></span>
            {#if o.status === 'borrador'}
              <details class="wa"><summary>Ver mensaje</summary><pre>{waText(o)}</pre></details>
              <button type="button" class="btn" onclick={() => sendPO(o)}><Send size={15} /> Enviar por WhatsApp</button>
            {:else if on('recibir')}<button type="button" class="btn ghost" onclick={() => startRecv(o)}><PackageCheck size={16} /> Recibir</button>{/if}
          </footer>
        </article>
      {:else}
        <p class="soft">No hay pedidos abiertos. Agrega productos desde Hoy.</p>
      {/each}

    {:else if view === 'recibir'}
      {#if recv}
        <section class="lead"><h1>Recibiendo {recv.id} de {sup(recv.supplier).name}</h1><p class="soft">Cuenta lo que bajó del camión y compara el costo de la factura.</p></section>
        <ul class="recv">
          {#each recv.lines.filter((l) => l.got < l.qty) as l (l.sku)}
            {@const p = bySku(l.sku)}
            {@const d = draftRecv[l.sku]}
            {@const up = costUp(l)}
            <li>
              <span class="r-name"><strong>{p.name}</strong><small class="soft">Pedido {l.qty - l.got} {p.unit}</small></span>
              <label class="r-f">Llegó
                <span class="step">
                  <button type="button" class="ico" onclick={() => (d.got = Math.max(0, d.got - 1))} aria-label="Uno menos"><Minus size={15} /></button>
                  <input class="num" type="number" min="0" max={l.qty - l.got} bind:value={d.got} />
                  <button type="button" class="ico" onclick={() => (d.got = Math.min(l.qty - l.got, d.got + 1))} aria-label="Uno más"><Plus size={15} /></button>
                </span>
              </label>
              <label class="r-f">Dañado<input class="num small" type="number" min="0" max={d.got} bind:value={d.damaged} /></label>
              <label class="r-f">Costo factura<input class="num" bind:value={d.cost} inputmode="decimal" /></label>
              {#if d.got < l.qty - l.got}<p class="flag">Faltan {l.qty - l.got - d.got}; quedan pendientes con el proveedor.</p>{/if}
              {#if up}
                <p class="flag hot"><AlertTriangle size={15} /> El costo subió {up}%.
                  {#if on('precio')}<label class="chk"><input type="checkbox" bind:checked={updatePrice[l.sku]} /> Subir el precio de {m(p.price)} a {m(newPrice(p, toCents(d.cost)))} para conservar el margen</label>{/if}
                </p>
              {/if}
            </li>
          {/each}
        </ul>
        <div class="end"><button type="button" class="btn ghost" onclick={() => (recvId = null)}>Cancelar</button><button type="button" class="btn" onclick={confirmRecv}><Check size={16} /> Dar entrada</button></div>
      {:else}
        <section class="lead"><h1>¿Qué llegó?</h1><p class="soft">Elige el pedido que estás recibiendo.</p></section>
        {#each arriving as o (o.id)}
          <div class="row-l"><span><strong>{sup(o.supplier).name}</strong><small class="soft">{o.id}, llega {o.eta}</small></span><button type="button" class="btn" onclick={() => startRecv(o)}>Recibir</button></div>
        {:else}<p class="soft">No hay pedidos por recibir.</p>{/each}
      {/if}

    {:else}
      <section class="lead">
        <h1>Conteo de {aisle}</h1>
        <p class="soft">Cuenta sin ver lo que dice el sistema; al terminar, compara. Así el conteo es honesto.</p>
      </section>
      <div class="chips">{#each aisles as a (a)}<button type="button" class:on={aisle === a} aria-pressed={aisle === a} onclick={() => { aisle = a; counts = {}; compared = false; }}>{a}</button>{/each}</div>
      <ul class="count">
        {#each diffs as r (r.p.sku)}
          <li class:off={compared && r.diff !== 0}>
            <span><strong>{r.p.name}</strong><small class="soft">{r.p.sku}</small></span>
            <input class="num" type="number" min="0" inputmode="numeric" bind:value={counts[r.p.sku]} placeholder="Contado" aria-label="Contado de {r.p.name}" disabled={compared} />
            {#if compared}
              <span class="num cmp">Sistema {r.sys}{#if r.counted !== null}<b class:bad={r.diff < 0} class:good={r.diff > 0}>{r.diff > 0 ? '+' : ''}{r.diff}</b>{/if}</span>
            {/if}
          </li>
        {/each}
      </ul>
      <div class="end">
        {#if compared}
          <span class="num" class:bad={diffValue < 0}>Diferencia {diffValue < 0 ? '−' : ''}{m(Math.abs(diffValue))} a costo</span>
          <button type="button" class="btn ghost" onclick={() => (compared = false)}>Volver a contar</button>
          <button type="button" class="btn" onclick={applyCount}>Ajustar inventario</button>
        {:else}
          <button type="button" class="btn" onclick={() => (compared = true)} disabled={!Object.values(counts).some((v) => v !== '' && v !== undefined)}>Comparar con el sistema</button>
        {/if}
      </div>
    {/if}
  </main>

  {#if open}
    <div class="scrim" role="presentation" onclick={() => (openSku = null)}></div>
    <div class="drawer" role="dialog" aria-modal="true" aria-labelledby="dr-t">
      <div class="dr-h"><span><small class="soft">{open.sku}, {open.aisle}</small><h2 id="dr-t">{open.name}</h2></span><button type="button" class="ico" onclick={() => (openSku = null)} aria-label="Cerrar"><X size={18} /></button></div>
      <dl class="facts">
        {#each branches as b (b)}{#if on('sucursales') || b === 'Centro'}<div><dt>{b}</dt><dd class="num">{open.stock[b]} {open.unit}</dd></div>{/if}{/each}
        <div><dt>Vendes al día</dt><dd class="num">{open.daily.toLocaleString('es-MX')}</dd></div>
        <div><dt>Viene en camino</dt><dd class="num">{onOrder(open.sku)}</dd></div>
      </dl>
      {@render cover(open)}
      {#if on('sucursales')}
        <h3>Traspasar</h3>
        <div class="tr">
          <select bind:value={trFrom} aria-label="Desde">{#each branches as b (b)}<option>{b}</option>{/each}</select>
          <ArrowRightLeft size={16} />
          <span>{trFrom === 'Centro' ? 'Norte' : 'Centro'}</span>
          <input class="num" type="number" min="1" bind:value={trQty} placeholder="Cantidad" aria-label="Cantidad a traspasar" />
          <button type="button" class="btn" onclick={transfer} disabled={!(Number(trQty) > 0)}>Mover</button>
        </div>
      {/if}
      <h3>Movimientos</h3>
      <ul class="kardex">
        {#each moves.filter((x) => x.sku === open.sku).slice().reverse() as mv, i (i)}
          <li><span>{mv.kind}<small class="soft">{mv.note}, {mv.branch}</small></span><span class="soft">{mv.at}</span><b class="num" class:bad={mv.qty < 0}>{mv.qty > 0 ? '+' : ''}{mv.qty || ''}</b></li>
        {:else}<li class="soft">Sin movimientos recientes.</li>{/each}
      </ul>
      {#if !inDraft(open.sku)}<button type="button" class="btn ghost wide" onclick={() => addToDraft(open)}>Pedir {suggest(open)} {open.unit} a {sup(open.supplier).name}</button>{/if}
    </div>
  {/if}

  {#if toast}<div class="toast" role="status">{toast}</div>{/if}
</div>

<style>
  .inv {
    --bad: #b8322a; --good: #2f7a4b;
    position: fixed; inset: 0; display: grid; grid-template-rows: auto auto minmax(0, 1fr); background: var(--paper); color: var(--ink); font-family: var(--font); line-height: 1.45; overflow: hidden;
  }
  .inv :global(*) { box-sizing: border-box; }
  .num { font-variant-numeric: tabular-nums; }
  .soft { color: var(--muted); }
  .bad { color: var(--bad); }
  .good { color: var(--good); }
  .r { text-align: right !important; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }
  button, input, select { font: inherit; color: inherit; }
  input, select { padding: 0; box-shadow: none !important; }
  button { cursor: pointer; }
  button:disabled { opacity: 0.4; cursor: not-allowed; }
  :is(button, input, select, summary):focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

  .bar { display: flex; align-items: center; gap: 0.8rem; padding: 0.7rem 1.6rem 0.2rem; }
  .brand { display: flex; align-items: baseline; gap: 0.7rem; min-width: 0; }
  .brand img { width: 28px; height: 28px; object-fit: contain; align-self: center; }
  .brand strong { font-size: 1.1rem; font-weight: 600; white-space: nowrap; }
  .brand span { color: var(--muted); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .branch { margin-left: auto; }
  .branch select { height: 38px; padding: 0 0.8rem; border: 1px solid var(--line); border-radius: var(--radius); background: var(--surface); }
  .tabs { display: flex; gap: 1.6rem; padding: 0 1.6rem; border-bottom: 1px solid var(--line); overflow-x: auto; }
  .tabs button { flex: none; padding: 0.75rem 0; border: 0; background: none; color: var(--muted); font-weight: 500; }
  .tabs button.on { color: var(--ink); box-shadow: inset 0 -2px 0 var(--accent); }
  .ico { width: 36px; height: 36px; flex: none; display: grid; place-items: center; border: 0; border-radius: var(--radius); background: none; color: var(--muted); }
  .ico:hover { background: var(--line); color: var(--ink); }
  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 0.4rem; min-height: 42px; padding: 0 1rem; border: 1.5px solid var(--accent); border-radius: var(--radius); background: var(--btn-bg); color: var(--btn-fg); font-weight: 500; white-space: nowrap; }
  .btn.ghost { border-color: var(--line); background: var(--surface); color: var(--ink); }
  .btn.ghost:hover:not(:disabled) { border-color: var(--ink); }
  .btn.wide { width: 100%; margin-top: 1.4rem; }
  .link { border: 0; padding: 0; background: none; color: var(--accent); text-align: left; text-decoration: underline; text-underline-offset: 3px; }
  .link.name { color: var(--ink); text-decoration-color: var(--line); font-weight: 500; }

  .body { overflow-y: auto; padding: 1.8rem 1.6rem 5rem; }
  .lead { max-width: 46rem; margin-bottom: 1.4rem; }
  h1 { margin: 0; font-size: clamp(1.5rem, 2.6vw, 2.2rem); font-weight: 600; line-height: 1.15; letter-spacing: -0.02em; text-wrap: balance; }
  .lead p { margin: 0.5rem 0 0; }
  h2 { margin: 0 0 0.8rem; font-size: 1.1rem; font-weight: 600; }
  h3 { margin: 1.6rem 0 0.6rem; font-size: 1rem; font-weight: 600; }

  /* Barra de cobertura: días que alcanza contra días de entrega. */
  .cov { display: inline-flex; align-items: center; gap: 0.6rem; min-width: 190px; }
  .cov-bar { position: relative; flex: 1; height: 10px; border-radius: 5px; background: repeating-linear-gradient(90deg, var(--line) 0 calc(100% / 30 * 7 - 1px), var(--paper) 0 calc(100% / 30 * 7)); }
  .cov-bar i { position: absolute; inset: 0 auto 0 0; border-radius: 5px; background: var(--ink); }
  .cov.short .cov-bar i { background: var(--accent); }
  .cov-bar b { position: absolute; top: -5px; bottom: -5px; width: 2px; margin-left: -1px; background: var(--ink); }
  .cov-bar b::after { content: ''; position: absolute; top: -5px; left: -4px; border: 5px solid transparent; border-top-color: var(--ink); }
  .cov .num { width: 3.2rem; text-align: right; font-size: 0.9rem; }
  .cov.short .num { color: var(--accent); font-weight: 600; }

  .urgent { margin: 0 0 2.4rem; padding: 0; list-style: none; border-top: 1.5px solid var(--ink); }
  .urgent li { display: grid; grid-template-columns: minmax(0, 1fr) minmax(190px, 280px) 130px; align-items: center; gap: 1.6rem; padding: 1rem 0; border-bottom: 1px solid var(--line); }
  .u-name { display: flex; flex-direction: column; }
  .u-name small { font-size: 0.88rem; }
  .ok { display: inline-flex; align-items: center; gap: 0.3rem; justify-self: end; color: var(--good); font-weight: 500; }
  .urgent .btn { justify-self: end; }
  .cols { display: grid; grid-template-columns: minmax(0, 1.2fr) minmax(0, 1fr); gap: 3rem; }
  .row-l { display: flex; align-items: center; justify-content: space-between; gap: 1rem; padding: 0.8rem 0; border-bottom: 1px solid var(--line); }
  .row-l span { display: flex; flex-direction: column; }
  .facts { display: grid; grid-template-columns: repeat(auto-fit, minmax(120px, 1fr)); gap: 1rem; margin: 0 0 1rem; }
  .facts dt { color: var(--muted); font-size: 0.88rem; }
  .facts dd { margin: 0.1rem 0 0; font-size: 1.35rem; font-weight: 600; }

  .tools { display: flex; align-items: center; gap: 1rem; margin-bottom: 1rem; }
  .search { display: flex; align-items: center; gap: 0.5rem; height: 42px; padding: 0 0.9rem; border: 1px solid var(--line); border-radius: var(--radius); background: var(--surface); color: var(--muted); }
  .search input { width: 220px; border: 0; outline: none; background: none; color: var(--ink); }
  .tbl-wrap { overflow-x: auto; }
  .tbl { width: 100%; border-collapse: collapse; }
  .tbl th { padding: 0.6rem 0.8rem 0.6rem 0; text-align: left; font-weight: 500; color: var(--muted); border-bottom: 1.5px solid var(--ink); white-space: nowrap; }
  .tbl td { padding: 0.75rem 0.8rem 0.75rem 0; border-bottom: 1px solid var(--line); vertical-align: middle; white-space: nowrap; }
  .tbl td small { display: block; font-size: 0.82rem; }
  .tbl tbody tr { cursor: pointer; }
  .tbl tbody tr:hover, .tbl tr.sel { background: color-mix(in srgb, var(--accent) 7%, transparent); }

  .po { margin-bottom: 1.6rem; border: 1px solid var(--line); border-radius: var(--radius); background: var(--surface); }
  .po header, .po footer { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 0.8rem; padding: 0.9rem 1.1rem; }
  .po header span:first-child { display: flex; flex-direction: column; }
  .po footer { border-top: 1px solid var(--line); }
  .po footer > .num { margin-right: auto; font-size: 1.2rem; font-weight: 600; }
  .po ul { margin: 0; padding: 0 1.1rem; list-style: none; }
  .po li { display: grid; grid-template-columns: minmax(0, 1fr) auto 110px; align-items: center; gap: 1rem; padding: 0.6rem 0; border-top: 1px solid var(--line); }
  .po li > span:first-child { display: flex; flex-direction: column; }
  .po small { font-size: 0.85rem; }
  .st { padding: 0.2rem 0.7rem; border-radius: 99px; font-size: 0.85rem; background: var(--line); }
  .st-borrador { background: var(--accent); color: var(--accent-ink); }
  .step { display: inline-flex; align-items: center; gap: 0.2rem; }
  .step b { min-width: 2.6rem; text-align: center; }
  .wa summary { cursor: pointer; color: var(--muted); }
  .wa pre { margin: 0.5rem 0 0; padding: 0.8rem; border-radius: var(--radius); background: var(--paper); font: inherit; font-size: 0.88rem; white-space: pre-wrap; }

  .recv { margin: 0; padding: 0; list-style: none; border-top: 1.5px solid var(--ink); }
  .recv li { display: grid; grid-template-columns: minmax(0, 1fr) auto auto auto; align-items: end; gap: 1.2rem; padding: 1rem 0; border-bottom: 1px solid var(--line); }
  .r-name { display: flex; flex-direction: column; align-self: center; }
  .r-f { display: flex; flex-direction: column; gap: 0.25rem; font-size: 0.85rem; color: var(--muted); }
  .r-f input, .count input, .tr input, .tr select { height: 40px; padding: 0 0.6rem; border: 1px solid var(--line); border-radius: var(--radius); background: var(--surface); color: var(--ink); }
  .r-f input { width: 110px; text-align: right; }
  .r-f input.small { width: 70px; }
  .step input { width: 64px; text-align: center; }
  .flag { grid-column: 1 / -1; display: flex; flex-wrap: wrap; align-items: center; gap: 0.5rem; margin: 0; color: var(--muted); }
  .flag.hot { color: var(--accent); font-weight: 500; }
  .chk { display: inline-flex; align-items: center; gap: 0.4rem; color: var(--ink); font-weight: 400; }
  .chk input { width: 18px; height: 18px; accent-color: var(--accent); }
  .end { display: flex; flex-wrap: wrap; align-items: center; justify-content: flex-end; gap: 0.8rem; margin-top: 1.4rem; }
  .end > .num { margin-right: auto; font-weight: 600; font-size: 1.1rem; }

  .chips { display: flex; flex-wrap: wrap; gap: 0.4rem; margin-bottom: 1.2rem; }
  .chips button { min-height: 38px; padding: 0 1rem; border: 1px solid var(--line); border-radius: var(--radius); background: var(--surface); }
  .chips button.on { border-color: var(--ink); background: var(--ink); color: var(--paper); }
  .count { margin: 0; padding: 0; list-style: none; border-top: 1.5px solid var(--ink); }
  .count li { display: grid; grid-template-columns: minmax(0, 1fr) 120px 170px; align-items: center; gap: 1rem; padding: 0.75rem 0; border-bottom: 1px solid var(--line); }
  .count li > span:first-child { display: flex; flex-direction: column; }
  .count input { text-align: right; }
  .count li.off { background: color-mix(in srgb, var(--accent) 8%, transparent); }
  .cmp { display: flex; justify-content: space-between; color: var(--muted); }
  .cmp b { font-weight: 600; }

  .scrim { position: fixed; inset: 0; z-index: 30; background: color-mix(in srgb, var(--ink) 30%, transparent); }
  .drawer { position: fixed; top: 0; right: 0; bottom: 0; z-index: 31; width: min(100%, 460px); overflow-y: auto; padding: 1.4rem 1.6rem 2rem; background: var(--paper); box-shadow: -20px 0 50px #0003; animation: slide 200ms ease-out; }
  @keyframes slide { from { transform: translateX(30px); opacity: 0; } }
  .dr-h { display: flex; justify-content: space-between; gap: 1rem; margin-bottom: 1.2rem; }
  .dr-h h2 { margin: 0.1rem 0 0; font-size: 1.4rem; }
  .drawer .cov { width: 100%; }
  .tr { display: flex; flex-wrap: wrap; align-items: center; gap: 0.5rem; }
  .tr input { width: 100px; }
  .kardex { margin: 0; padding: 0; list-style: none; }
  .kardex li { display: grid; grid-template-columns: minmax(0, 1fr) auto 3rem; gap: 0.8rem; align-items: center; padding: 0.6rem 0; border-bottom: 1px solid var(--line); }
  .kardex li > span:first-child { display: flex; flex-direction: column; }
  .kardex small { font-size: 0.82rem; }
  .kardex b { text-align: right; font-weight: 600; }
  .toast { position: fixed; left: 50%; bottom: 1.4rem; transform: translateX(-50%); z-index: 60; max-width: min(92vw, 540px); padding: 0.8rem 1.2rem; border-radius: var(--radius); background: var(--ink); color: var(--paper); box-shadow: 0 10px 30px #0003; }

  @media (max-width: 900px) {
    .urgent li { grid-template-columns: minmax(0, 1fr) auto; gap: 0.6rem 1rem; }
    .urgent .cov { grid-column: 1 / -1; grid-row: 2; }
    .cols { grid-template-columns: minmax(0, 1fr); gap: 2rem; }
    .recv li { grid-template-columns: repeat(3, auto); }
    .r-name { grid-column: 1 / -1; }
  }
  @media (max-width: 600px) {
    .bar, .tabs { padding-left: 0.9rem; padding-right: 0.9rem; }
    .brand span { display: none; }
    .tabs { gap: 1.1rem; }
    .body { padding: 1.2rem 0.9rem 5rem; }
    .search input { width: 150px; }
    .po li { grid-template-columns: minmax(0, 1fr) auto; }
    .po li > .r { grid-column: 1 / -1; text-align: left !important; }
    .count li { grid-template-columns: minmax(0, 1fr) 96px; }
    .count .cmp { grid-column: 1 / -1; }
    .recv li { grid-template-columns: 1fr 1fr; }
  }
  /* Con un diálogo abierto, el botón flotante de Personalizar no tapa sus acciones. */
  .inv.modal :global(.studio-launcher) { display: none; }
  @media (prefers-reduced-motion: reduce) { .inv :global(*) { animation: none !important; } }
</style>
