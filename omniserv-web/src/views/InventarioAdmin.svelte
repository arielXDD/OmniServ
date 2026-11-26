<script lang="ts">
  import {
    ArrowLeft, LayoutDashboard, Boxes, ClipboardList, Truck, Search, X, AlertTriangle, ArrowDownToLine,
    ArrowUpFromLine, ArrowRightLeft, PackageCheck, Plus, Check, FileText, Phone, Sparkles,
  } from 'lucide-svelte';
  import { money } from '../lib/format';
  import { weightedCost, marginPct, toCents } from '../lib/posCalc';

  // Plantilla "Inventario y compras": existencias por sucursal, kardex, ajustes, traspasos,
  // órdenes de compra con recepción parcial y costo promedio, y proveedores. Datos de ejemplo.
  let { onBack }: { onBack: () => void } = $props();
  const m = (c: number) => money(c / 100);
  const branches = ['Centro', 'Norte'] as const;
  type Branch = (typeof branches)[number];

  type Product = { sku: string; name: string; cat: string; supplier: string; cost: number; price: number; stock: Record<Branch, number>; min: number; max: number; unit: string };
  let products = $state<Product[]>([
    { sku: 'TOR-0612', name: 'Tornillo para madera 1/4" × 2" (caja 100)', cat: 'Tornillería', supplier: 'fij', cost: 8900, price: 14500, stock: { Centro: 34, Norte: 12 }, min: 20, max: 80, unit: 'caja' },
    { sku: 'TAQ-0008', name: 'Taquete plástico 5/16" (bolsa 50)', cat: 'Tornillería', supplier: 'fij', cost: 3100, price: 5500, stock: { Centro: 8, Norte: 4 }, min: 25, max: 90, unit: 'bolsa' },
    { sku: 'ANC-1210', name: 'Ancla expansiva 3/8"', cat: 'Tornillería', supplier: 'fij', cost: 650, price: 1200, stock: { Centro: 140, Norte: 90 }, min: 100, max: 400, unit: 'pza' },
    { sku: 'PIN-V19', name: 'Pintura vinílica blanca 19 L', cat: 'Pinturas', supplier: 'col', cost: 128000, price: 189000, stock: { Centro: 6, Norte: 3 }, min: 6, max: 20, unit: 'cubeta' },
    { sku: 'PIN-E04', name: 'Esmalte negro brillante 4 L', cat: 'Pinturas', supplier: 'col', cost: 41500, price: 64900, stock: { Centro: 11, Norte: 7 }, min: 6, max: 18, unit: 'galón' },
    { sku: 'BRO-0003', name: 'Brocha de cerda 3"', cat: 'Pinturas', supplier: 'col', cost: 3800, price: 6900, stock: { Centro: 2, Norte: 0 }, min: 15, max: 50, unit: 'pza' },
    { sku: 'CEM-50', name: 'Cemento gris 50 kg', cat: 'Construcción', supplier: 'mat', cost: 21500, price: 27900, stock: { Centro: 48, Norte: 60 }, min: 40, max: 150, unit: 'bulto' },
    { sku: 'VAR-38', name: 'Varilla corrugada 3/8" × 12 m', cat: 'Construcción', supplier: 'mat', cost: 14200, price: 18900, stock: { Centro: 85, Norte: 30 }, min: 50, max: 200, unit: 'pza' },
    { sku: 'CAB-12', name: 'Cable THW calibre 12 (rollo 100 m)', cat: 'Eléctrico', supplier: 'ele', cost: 98000, price: 139000, stock: { Centro: 4, Norte: 5 }, min: 5, max: 15, unit: 'rollo' },
    { sku: 'CON-DUP', name: 'Contacto dúplex polarizado', cat: 'Eléctrico', supplier: 'ele', cost: 2400, price: 4500, stock: { Centro: 66, Norte: 41 }, min: 30, max: 120, unit: 'pza' },
    { sku: 'FOC-LED9', name: 'Foco LED 9 W luz cálida', cat: 'Eléctrico', supplier: 'ele', cost: 2100, price: 3900, stock: { Centro: 120, Norte: 18 }, min: 40, max: 200, unit: 'pza' },
    { sku: 'LLA-MEZ', name: 'Llave mezcladora para lavabo', cat: 'Plomería', supplier: 'plo', cost: 38500, price: 59900, stock: { Centro: 5, Norte: 2 }, min: 4, max: 12, unit: 'pza' },
    { sku: 'TUB-CPVC', name: 'Tubo CPVC 1/2" × 6 m', cat: 'Plomería', supplier: 'plo', cost: 8700, price: 13500, stock: { Centro: 22, Norte: 9 }, min: 20, max: 60, unit: 'tramo' },
    { sku: 'CIN-TEF', name: 'Cinta teflón 1/2"', cat: 'Plomería', supplier: 'plo', cost: 450, price: 1000, stock: { Centro: 210, Norte: 160 }, min: 100, max: 400, unit: 'pza' },
  ]);
  const cats = ['Todas', ...new Set(products.map((p) => p.cat))];
  const bySku = (sku: string) => products.find((p) => p.sku === sku)!;
  const total = (p: Product) => branches.reduce((s, b) => s + p.stock[b], 0);
  const low = (p: Product) => total(p) <= p.min;

  type Supplier = { id: string; name: string; contact: string; phone: string; days: number; balance: number; leadDays: number };
  const suppliers: Supplier[] = [
    { id: 'fij', name: 'Fijaciones del Bajío', contact: 'Ing. Ramiro Téllez', phone: '477 210 4455', days: 30, balance: 1854000, leadDays: 3 },
    { id: 'col', name: 'Colores y Recubrimientos MX', contact: 'Sofía Navarro', phone: '33 3615 2290', days: 15, balance: 2730000, leadDays: 5 },
    { id: 'mat', name: 'Materiales Hernández', contact: 'José Hernández', phone: '442 118 7302', days: 0, balance: 0, leadDays: 1 },
    { id: 'ele', name: 'Eléctrica Industrial del Norte', contact: 'Carla Méndez', phone: '81 8340 1177', days: 30, balance: 960000, leadDays: 4 },
    { id: 'plo', name: 'Hidráulica Prado', contact: 'Ulises Prado', phone: '55 5682 0915', days: 15, balance: 412000, leadDays: 2 },
  ];
  const sup = (id: string) => suppliers.find((s) => s.id === id)!;

  type MoveKind = 'compra' | 'venta' | 'ajuste+' | 'ajuste-' | 'merma' | 'traspaso';
  type Move = { sku: string; at: string; kind: MoveKind; qty: number; branch: Branch; note: string; balance: number };
  const d = (daysAgo: number, h = '10:30') => { const x = new Date(); x.setDate(x.getDate() - daysAgo); return `${x.toLocaleDateString('es-MX', { day: '2-digit', month: 'short' })} ${h}`; };
  let moves = $state<Move[]>([
    { sku: 'TAQ-0008', at: d(6), kind: 'compra', qty: 40, branch: 'Centro', note: 'OC-0311', balance: 52 },
    { sku: 'TAQ-0008', at: d(4, '12:10'), kind: 'venta', qty: -30, branch: 'Centro', note: 'Ventas del día', balance: 22 },
    { sku: 'TAQ-0008', at: d(2, '17:45'), kind: 'venta', qty: -12, branch: 'Centro', note: 'Ventas del día', balance: 10 },
    { sku: 'TAQ-0008', at: d(1, '09:05'), kind: 'merma', qty: -2, branch: 'Centro', note: 'Bolsa rota', balance: 8 },
    { sku: 'BRO-0003', at: d(5), kind: 'venta', qty: -9, branch: 'Centro', note: 'Ventas del día', balance: 2 },
    { sku: 'BRO-0003', at: d(3), kind: 'traspaso', qty: -4, branch: 'Norte', note: 'A Centro', balance: 0 },
    { sku: 'PIN-V19', at: d(2), kind: 'compra', qty: 4, branch: 'Centro', note: 'OC-0309', balance: 6 },
    { sku: 'CAB-12', at: d(1, '13:20'), kind: 'ajuste-', qty: -1, branch: 'Centro', note: 'Conteo cíclico', balance: 4 },
    { sku: 'FOC-LED9', at: d(0, '08:40'), kind: 'compra', qty: 100, branch: 'Centro', note: 'OC-0312', balance: 120 },
  ]);
  const kindName: Record<MoveKind, string> = { compra: 'Compra', venta: 'Venta', 'ajuste+': 'Ajuste +', 'ajuste-': 'Ajuste −', merma: 'Merma', traspaso: 'Traspaso' };
  const stamp = () => d(0, new Date().toLocaleTimeString('es-MX', { hour: '2-digit', minute: '2-digit' }));

  type POLine = { sku: string; qty: number; received: number; cost: number };
  type PO = { id: string; supplier: string; branch: Branch; created: string; eta: string; status: 'borrador' | 'enviada' | 'parcial' | 'recibida'; lines: POLine[] };
  let orders = $state<PO[]>([
    { id: 'OC-0313', supplier: 'col', branch: 'Centro', created: d(3), eta: d(-2).split(" ")[0], status: 'enviada', lines: [{ sku: 'PIN-V19', qty: 8, received: 0, cost: 128000 }, { sku: 'BRO-0003', qty: 30, received: 0, cost: 3650 }] },
    { id: 'OC-0314', supplier: 'ele', branch: 'Norte', created: d(2), eta: d(-2).split(" ")[0], status: 'parcial', lines: [{ sku: 'FOC-LED9', qty: 120, received: 60, cost: 2050 }, { sku: 'CAB-12', qty: 6, received: 6, cost: 98000 }] },
    { id: 'OC-0312', supplier: 'ele', branch: 'Centro', created: d(5), eta: d(0).split(" ")[0], status: 'recibida', lines: [{ sku: 'FOC-LED9', qty: 100, received: 100, cost: 2100 }] },
  ]);
  let poSeq = 315;
  const poTotal = (o: PO) => o.lines.reduce((s, l) => s + l.qty * l.cost, 0);
  const statusName = { borrador: 'Borrador', enviada: 'Enviada', parcial: 'Recibida en parte', recibida: 'Recibida' };

  type Tab = 'resumen' | 'productos' | 'compras' | 'proveedores';
  let tab = $state<Tab>('resumen');
  let toast = $state('');
  function flash(t: string) { toast = t; setTimeout(() => { if (toast === t) toast = ''; }, 2800); }

  // ——— Productos ———
  let q = $state('');
  let cat = $state('Todas');
  let onlyLow = $state(false);
  let branchView = $state<'Todas' | Branch>('Todas');
  const shown = $derived(products.filter((p) => (cat === 'Todas' || p.cat === cat) && (!onlyLow || low(p)) && (!q.trim() || `${p.sku} ${p.name}`.toLowerCase().includes(q.trim().toLowerCase()))));
  let openSku = $state<string | null>(null);
  const open = $derived(openSku ? bySku(openSku) : null);
  const openMoves = $derived(moves.filter((x) => x.sku === openSku).slice().reverse());
  let drawerTab = $state<'kardex' | 'ajuste' | 'traspaso'>('kardex');
  let adjKind = $state<'ajuste+' | 'ajuste-' | 'merma'>('ajuste+');
  let adjBranch = $state<Branch>('Centro');
  let adjQty = $state('');
  let adjNote = $state('');
  let trFrom = $state<Branch>('Centro');
  let trQty = $state('');
  function openProduct(sku: string) { openSku = sku; drawerTab = 'kardex'; adjQty = ''; adjNote = ''; trQty = ''; }
  function adjust() {
    const p = open!; const n = Math.floor(Number(adjQty));
    if (!(n > 0) || !adjNote.trim()) return;
    const delta = adjKind === 'ajuste+' ? n : -n;
    if (p.stock[adjBranch] + delta < 0) { flash(`En ${adjBranch} solo hay ${p.stock[adjBranch]}.`); return; }
    p.stock[adjBranch] += delta;
    moves.push({ sku: p.sku, at: stamp(), kind: adjKind, qty: delta, branch: adjBranch, note: adjNote.trim(), balance: p.stock[adjBranch] });
    adjQty = ''; adjNote = ''; drawerTab = 'kardex';
    flash('Ajuste registrado en el kardex.');
  }
  const trTo = $derived<Branch>(trFrom === 'Centro' ? 'Norte' : 'Centro');
  function transfer() {
    const p = open!; const n = Math.floor(Number(trQty));
    if (!(n > 0)) return;
    if (n > p.stock[trFrom]) { flash(`En ${trFrom} solo hay ${p.stock[trFrom]}.`); return; }
    p.stock[trFrom] -= n; p.stock[trTo] += n;
    moves.push({ sku: p.sku, at: stamp(), kind: 'traspaso', qty: -n, branch: trFrom, note: `A ${trTo}`, balance: p.stock[trFrom] });
    moves.push({ sku: p.sku, at: stamp(), kind: 'traspaso', qty: n, branch: trTo, note: `De ${trFrom}`, balance: p.stock[trTo] });
    trQty = ''; drawerTab = 'kardex';
    flash(`${n} ${p.unit} pasaron de ${trFrom} a ${trTo}.`);
  }

  // ——— Compras ———
  let openPo = $state<string | null>(null);
  const po = $derived(orders.find((o) => o.id === openPo) ?? null);
  let receiving = $state<Record<string, string>>({});
  let recvCost = $state<Record<string, string>>({});
  // Sugerido: lo que está en o bajo el mínimo, pedido hasta el máximo y agrupado por proveedor.
  const suggested = $derived.by(() => {
    const g = new Map<string, { sku: string; qty: number }[]>();
    for (const p of products) {
      const onOrder = orders.filter((o) => o.status !== 'recibida').flatMap((o) => o.lines).filter((l) => l.sku === p.sku).reduce((s, l) => s + l.qty - l.received, 0);
      if (total(p) + onOrder > p.min) continue;
      g.set(p.supplier, [...(g.get(p.supplier) ?? []), { sku: p.sku, qty: p.max - total(p) - onOrder }]);
    }
    return [...g.entries()];
  });
  function draftFrom(supplierId: string, lines: { sku: string; qty: number }[]) {
    const id = `OC-0${poSeq++}`;
    orders.unshift({ id, supplier: supplierId, branch: 'Centro', created: stamp(), eta: d(-sup(supplierId).leadDays).split(" ")[0], status: 'borrador', lines: lines.map((l) => ({ ...l, received: 0, cost: bySku(l.sku).cost })) });
    openPo = id; tab = 'compras';
    flash(`${id} creada como borrador.`);
  }
  function startReceive(o: PO) {
    receiving = Object.fromEntries(o.lines.map((l) => [l.sku, String(l.qty - l.received)]));
    recvCost = Object.fromEntries(o.lines.map((l) => [l.sku, (l.cost / 100).toFixed(2)]));
  }
  function receive() {
    const o = po!;
    let any = false;
    for (const l of o.lines) {
      const n = Math.min(Math.max(Math.floor(Number(receiving[l.sku]) || 0), 0), l.qty - l.received);
      if (!n) continue;
      const p = bySku(l.sku);
      const c = toCents(recvCost[l.sku]) || l.cost;
      p.cost = weightedCost(total(p), p.cost, n, c);
      p.stock[o.branch] += n;
      l.received += n; l.cost = c;
      moves.push({ sku: l.sku, at: stamp(), kind: 'compra', qty: n, branch: o.branch, note: o.id, balance: p.stock[o.branch] });
      any = true;
    }
    if (!any) { flash('Captura cuánto llegó de al menos un producto.'); return; }
    o.status = o.lines.every((l) => l.received >= l.qty) ? 'recibida' : 'parcial';
    receiving = {};
    flash(o.status === 'recibida' ? `${o.id} recibida completa. Existencias y costo actualizados.` : `${o.id} recibida en parte; lo pendiente sigue abierto.`);
  }
  const isReceiving = $derived(Object.keys(receiving).length > 0);

  // ——— Resumen ———
  const stockValue = $derived(products.reduce((s, p) => s + total(p) * p.cost, 0));
  const lowList = $derived(products.filter(low));
  const openOrders = $derived(orders.filter((o) => o.status === 'enviada' || o.status === 'parcial'));
  const owed = suppliers.reduce((s, x) => s + x.balance, 0);
  const catValue = $derived(cats.slice(1).map((c) => ({ c, v: products.filter((p) => p.cat === c).reduce((s, p) => s + total(p) * p.cost, 0) })).sort((a, b) => b.v - a.v));

  const tabs: { id: Tab; label: string; icon: typeof Boxes }[] = [
    { id: 'resumen', label: 'Resumen', icon: LayoutDashboard },
    { id: 'productos', label: 'Productos', icon: Boxes },
    { id: 'compras', label: 'Compras', icon: ClipboardList },
    { id: 'proveedores', label: 'Proveedores', icon: Truck },
  ];
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Geist:wght@400;500;600;700&family=Geist+Mono:wght@400;500&display=swap" />
</svelte:head>
<svelte:window onkeydown={(e) => { if (e.key === 'Escape') { openSku = null; } }} />

<div class="inv">
  <aside class="side">
    <button type="button" class="back" onclick={onBack}><ArrowLeft size={16} /> Plantillas</button>
    <div class="org"><span class="org-logo">ET</span><div><strong>Ferretería El Tornillo</strong><small>2 sucursales</small></div></div>
    <nav aria-label="Secciones">
      {#each tabs as x (x.id)}
        <button type="button" class:on={tab === x.id} aria-current={tab === x.id ? 'page' : undefined} onclick={() => (tab = x.id)}>
          <x.icon size={18} /> {x.label}
          {#if x.id === 'productos' && lowList.length}<i>{lowList.length}</i>{/if}
          {#if x.id === 'compras' && openOrders.length}<i class="n">{openOrders.length}</i>{/if}
        </button>
      {/each}
    </nav>
    <p class="side-foot">Los cambios de esta demostración se quedan en tu navegador.</p>
  </aside>

  <main class="main">
    {#if tab === 'resumen'}
      <header class="ph"><div><h1>Resumen de inventario</h1><p>{products.length} productos en {cats.length - 1} categorías</p></div></header>
      <div class="kpis">
        <div class="kpi"><span>Valor a costo</span><strong class="mono">{m(stockValue)}</strong><small>Centro y Norte</small></div>
        <div class="kpi warn"><span>Bajo mínimo</span><strong class="mono">{lowList.length}</strong><small>productos por resurtir</small></div>
        <div class="kpi"><span>Órdenes en camino</span><strong class="mono">{openOrders.length}</strong><small>{m(openOrders.reduce((s, o) => s + poTotal(o), 0))}</small></div>
        <div class="kpi"><span>Por pagar a proveedores</span><strong class="mono">{m(owed)}</strong><small>{suppliers.filter((s) => s.balance).length} proveedores</small></div>
      </div>
      <div class="grid2">
        <section class="card">
          <div class="card-h"><h2><Sparkles size={17} /> Pedido sugerido</h2><span>Hasta el máximo, descontando lo que ya viene</span></div>
          {#each suggested as [sid, lines] (sid)}
            <div class="sug">
              <div class="sug-h"><strong>{sup(sid).name}</strong><span class="mono">{m(lines.reduce((s, l) => s + l.qty * bySku(l.sku).cost, 0))}</span></div>
              <ul>{#each lines as l (l.sku)}<li><span>{bySku(l.sku).name}</span><span class="mono">{l.qty} {bySku(l.sku).unit}</span></li>{/each}</ul>
              <button type="button" class="btn" onclick={() => draftFrom(sid, lines)}><FileText size={15} /> Crear orden de compra</button>
            </div>
          {:else}
            <p class="empty">Todo está por encima del mínimo o ya viene en camino.</p>
          {/each}
        </section>
        <div class="stack">
          <section class="card">
            <div class="card-h"><h2>Valor por categoría</h2></div>
            <ul class="bars">
              {#each catValue as c (c.c)}<li><span>{c.c}</span><span class="track"><i style="width:{(c.v / catValue[0].v) * 100}%"></i></span><span class="mono">{m(c.v)}</span></li>{/each}
            </ul>
          </section>
          <section class="card">
            <div class="card-h"><h2>Últimos movimientos</h2></div>
            <ul class="feed">
              {#each moves.slice(-6).reverse() as mv, i (i)}
                <li>
                  <span class="k k-{mv.kind.replace(/[+-]/, '')}">{kindName[mv.kind]}</span>
                  <button type="button" class="link" onclick={() => { tab = 'productos'; openProduct(mv.sku); }}>{bySku(mv.sku).name}</button>
                  <span class="mono" class:neg={mv.qty < 0}>{mv.qty > 0 ? '+' : ''}{mv.qty}</span>
                </li>
              {/each}
            </ul>
          </section>
        </div>
      </div>

    {:else if tab === 'productos'}
      <header class="ph">
        <div><h1>Productos</h1><p>{shown.length} de {products.length}</p></div>
        <div class="tools">
          <label class="search"><Search size={16} aria-hidden="true" /><span class="sr-only">Buscar</span><input bind:value={q} placeholder="SKU o nombre" /></label>
          <select bind:value={cat} aria-label="Categoría">{#each cats as c (c)}<option>{c}</option>{/each}</select>
          <select bind:value={branchView} aria-label="Sucursal"><option>Todas</option>{#each branches as b (b)}<option>{b}</option>{/each}</select>
          <label class="chk"><input type="checkbox" bind:checked={onlyLow} /> Bajo mínimo</label>
        </div>
      </header>
      <div class="tbl-wrap">
        <table class="tbl">
          <thead><tr><th>SKU</th><th>Producto</th>{#if branchView === 'Todas'}{#each branches as b (b)}<th class="r">{b}</th>{/each}{/if}<th class="r">{branchView === 'Todas' ? 'Total' : branchView}</th><th class="r">Mín / Máx</th><th class="r">Costo prom.</th><th class="r">Precio</th><th class="r">Margen</th></tr></thead>
          <tbody>
            {#each shown as p (p.sku)}
              <tr class:sel={openSku === p.sku} onclick={() => openProduct(p.sku)}>
                <td class="mono muted">{p.sku}</td>
                <td><button type="button" class="link strong" onclick={(e) => { e.stopPropagation(); openProduct(p.sku); }}>{p.name}</button><small class="muted">{p.cat}</small></td>
                {#if branchView === 'Todas'}{#each branches as b (b)}<td class="r mono">{p.stock[b]}</td>{/each}{/if}
                <td class="r mono"><span class="qty" class:low={low(p)}>{#if low(p)}<AlertTriangle size={13} />{/if}{branchView === 'Todas' ? total(p) : p.stock[branchView]}</span></td>
                <td class="r mono muted">{p.min} / {p.max}</td>
                <td class="r mono">{m(p.cost)}</td>
                <td class="r mono">{m(p.price)}</td>
                <td class="r mono" class:neg={marginPct(p.price, p.cost) < 20}>{marginPct(p.price, p.cost)}%</td>
              </tr>
            {/each}
          </tbody>
        </table>
      </div>

    {:else if tab === 'compras'}
      <header class="ph"><div><h1>Órdenes de compra</h1><p>{openOrders.length} en camino · {orders.filter((o) => o.status === 'borrador').length} en borrador</p></div></header>
      <div class="po-layout">
        <ul class="po-list">
          {#each orders as o (o.id)}
            <li>
              <button type="button" class:on={openPo === o.id} onclick={() => { openPo = o.id; receiving = {}; }}>
                <span class="po-top"><strong class="mono">{o.id}</strong><span class="st st-{o.status}">{statusName[o.status]}</span></span>
                <span>{sup(o.supplier).name}</span>
                <span class="po-bot muted"><span>{o.branch} · llega {o.eta}</span><span class="mono">{m(poTotal(o))}</span></span>
              </button>
            </li>
          {/each}
        </ul>
        <section class="card po-detail">
          {#if po}
            <div class="card-h">
              <div><h2 class="mono">{po.id}</h2><span>{sup(po.supplier).name} · entrega en {po.branch} · crédito {sup(po.supplier).days ? `${sup(po.supplier).days} días` : 'de contado'}</span></div>
              <span class="st st-{po.status}">{statusName[po.status]}</span>
            </div>
            <table class="tbl flat">
              <thead><tr><th>Producto</th><th class="r">Pedido</th><th class="r">Recibido</th><th class="r">Costo</th>{#if isReceiving}<th class="r">Llegó</th><th class="r">Costo factura</th>{:else}<th class="r">Importe</th>{/if}</tr></thead>
              <tbody>
                {#each po.lines as l (l.sku)}
                  <tr>
                    <td>{bySku(l.sku).name}{#if po.status === 'borrador'}<small class="muted">Existencia {total(bySku(l.sku))} · mín {bySku(l.sku).min}</small>{/if}</td>
                    <td class="r">{#if po.status === 'borrador'}<input class="cell mono" type="number" min="1" bind:value={l.qty} aria-label="Cantidad de {bySku(l.sku).name}" />{:else}<span class="mono">{l.qty}</span>{/if}</td>
                    <td class="r mono" class:done={l.received >= l.qty}>{l.received}</td>
                    <td class="r mono">{m(l.cost)}</td>
                    {#if isReceiving}
                      <td class="r"><input class="cell mono" type="number" min="0" max={l.qty - l.received} bind:value={receiving[l.sku]} disabled={l.received >= l.qty} aria-label="Cantidad recibida de {bySku(l.sku).name}" /></td>
                      <td class="r"><input class="cell mono" bind:value={recvCost[l.sku]} disabled={l.received >= l.qty} aria-label="Costo de factura de {bySku(l.sku).name}" /></td>
                    {:else}
                      <td class="r mono">{m(l.qty * l.cost)}</td>
                    {/if}
                  </tr>
                {/each}
              </tbody>
            </table>
            <div class="po-foot">
              <div class="po-sum"><span>Subtotal</span><strong class="mono">{m(poTotal(po))}</strong><span>IVA 16%</span><strong class="mono">{m(Math.round(poTotal(po) * 0.16))}</strong><span>Total</span><strong class="mono big">{m(Math.round(poTotal(po) * 1.16))}</strong></div>
              <div class="po-acts">
                {#if po.status === 'borrador'}
                  <button type="button" class="btn ghost" onclick={() => { orders = orders.filter((o) => o.id !== po.id); openPo = null; }}>Descartar</button>
                  <button type="button" class="btn" onclick={() => { po.status = 'enviada'; flash(`${po.id} enviada a ${sup(po.supplier).name}.`); }}><Check size={16} /> Enviar al proveedor</button>
                {:else if po.status !== 'recibida'}
                  {#if isReceiving}
                    <button type="button" class="btn ghost" onclick={() => (receiving = {})}>Cancelar</button>
                    <button type="button" class="btn" onclick={receive}><PackageCheck size={16} /> Guardar recepción</button>
                  {:else}
                    <button type="button" class="btn" onclick={() => startReceive(po)}><PackageCheck size={16} /> Recibir mercancía</button>
                  {/if}
                {/if}
              </div>
            </div>
            {#if isReceiving}<p class="hint">El costo promedio de cada producto se recalcula con lo que llega y su costo de factura.</p>{/if}
          {:else}
            <p class="empty">Elige una orden para ver su detalle, o crea una desde el pedido sugerido del resumen.</p>
          {/if}
        </section>
      </div>

    {:else}
      <header class="ph"><div><h1>Proveedores</h1><p>{suppliers.length} activos · {m(owed)} por pagar</p></div></header>
      <div class="sup-grid">
        {#each suppliers as s (s.id)}
          {@const prods = products.filter((p) => p.supplier === s.id)}
          <article class="card sup">
            <h2>{s.name}</h2>
            <p class="muted">{s.contact}</p>
            <a class="tel" href="tel:{s.phone.replace(/\s/g, '')}"><Phone size={14} /> {s.phone}</a>
            <dl>
              <div><dt>Crédito</dt><dd>{s.days ? `${s.days} días` : 'Contado'}</dd></div>
              <div><dt>Entrega</dt><dd>{s.leadDays} {s.leadDays === 1 ? 'día' : 'días'}</dd></div>
              <div><dt>Saldo</dt><dd class="mono" class:neg={s.balance > 0}>{m(s.balance)}</dd></div>
              <div><dt>Productos</dt><dd class="mono">{prods.length}</dd></div>
            </dl>
            {#if prods.some(low)}<p class="alert"><AlertTriangle size={14} /> {prods.filter(low).length} por resurtir</p>{/if}
          </article>
        {/each}
      </div>
    {/if}
  </main>

  {#if open}
    <div class="scrim" role="presentation" onclick={() => (openSku = null)}></div>
    <div class="drawer" role="dialog" aria-modal="true" aria-labelledby="dr-t">
      <header class="dr-h">
        <div><span class="mono muted">{open.sku}</span><h2 id="dr-t">{open.name}</h2><span class="muted">{open.cat} · {sup(open.supplier).name}</span></div>
        <button type="button" class="icon" onclick={() => (openSku = null)} aria-label="Cerrar"><X size={18} /></button>
      </header>
      <div class="dr-stock">
        {#each branches as b (b)}<div><span>{b}</span><strong class="mono">{open.stock[b]}</strong><small>{open.unit}</small></div>{/each}
        <div class:lowbox={low(open)}><span>Total</span><strong class="mono">{total(open)}</strong><small>mín {open.min}</small></div>
      </div>
      <div class="dr-tabs" role="tablist">
        <button type="button" role="tab" aria-selected={drawerTab === 'kardex'} class:on={drawerTab === 'kardex'} onclick={() => (drawerTab = 'kardex')}>Kardex</button>
        <button type="button" role="tab" aria-selected={drawerTab === 'ajuste'} class:on={drawerTab === 'ajuste'} onclick={() => (drawerTab = 'ajuste')}>Ajuste</button>
        <button type="button" role="tab" aria-selected={drawerTab === 'traspaso'} class:on={drawerTab === 'traspaso'} onclick={() => (drawerTab = 'traspaso')}>Traspaso</button>
      </div>
      {#if drawerTab === 'kardex'}
        <ul class="kardex">
          {#each openMoves as mv, i (i)}
            <li>
              <span class="k k-{mv.kind.replace(/[+-]/, '')}">{#if mv.qty > 0}<ArrowDownToLine size={13} />{:else}<ArrowUpFromLine size={13} />{/if}{kindName[mv.kind]}</span>
              <span><strong>{mv.note}</strong><small class="muted">{mv.at} · {mv.branch}</small></span>
              <span class="mono r"><b class:neg={mv.qty < 0}>{mv.qty > 0 ? '+' : ''}{mv.qty}</b><small class="muted">queda {mv.balance}</small></span>
            </li>
          {:else}
            <li class="empty">Sin movimientos registrados.</li>
          {/each}
        </ul>
      {:else if drawerTab === 'ajuste'}
        <div class="form">
          <div class="seg" role="radiogroup" aria-label="Tipo de ajuste">
            {#each [['ajuste+', 'Entrada'], ['ajuste-', 'Salida'], ['merma', 'Merma']] as [k, l] (k)}
              <button type="button" role="radio" aria-checked={adjKind === k} class:on={adjKind === k} onclick={() => (adjKind = k as typeof adjKind)}>{l}</button>
            {/each}
          </div>
          <label>Sucursal<select bind:value={adjBranch}>{#each branches as b (b)}<option>{b}</option>{/each}</select></label>
          <label>Cantidad ({open.unit})<input type="number" min="1" bind:value={adjQty} /></label>
          <label>Motivo<input bind:value={adjNote} maxlength="60" placeholder={adjKind === 'merma' ? 'Dañado, caducado, robo…' : 'Conteo cíclico, devolución…'} /></label>
          <button type="button" class="btn" onclick={adjust} disabled={!(Number(adjQty) > 0) || !adjNote.trim()}>Registrar ajuste</button>
        </div>
      {:else}
        <div class="form">
          <div class="tr">
            <label>De<select bind:value={trFrom}>{#each branches as b (b)}<option>{b}</option>{/each}</select></label>
            <ArrowRightLeft size={18} />
            <label>A<input value={trTo} disabled /></label>
          </div>
          <label>Cantidad (disponible {open.stock[trFrom]} {open.unit})<input type="number" min="1" max={open.stock[trFrom]} bind:value={trQty} /></label>
          <button type="button" class="btn" onclick={transfer} disabled={!(Number(trQty) > 0)}>Traspasar</button>
        </div>
      {/if}
      {#if low(open)}
        <button type="button" class="btn ghost dr-cta" onclick={() => { const p = open; openSku = null; draftFrom(p.supplier, [{ sku: p.sku, qty: p.max - total(p) }]); }}><Plus size={16} /> Pedir {open.max - total(open)} {open.unit} a {sup(open.supplier).name}</button>
      {/if}
    </div>
  {/if}

  {#if toast}<div class="toast" role="status">{toast}</div>{/if}
</div>

<style>
  .inv {
    --bg: #f6f7f9; --panel: #fff; --ink: #0f172a; --ink-2: #5b6478; --line: #e3e6ec; --accent: #3b4fd8; --accent-soft: #eceffd;
    --warn: #b45309; --warn-soft: #fdf3e2; --bad: #c0262d; --good: #13795b; --r: 10px;
    --sans: 'Geist', system-ui, sans-serif; --mono: 'Geist Mono', ui-monospace, monospace;
    position: fixed; inset: 0; display: grid; grid-template-columns: 248px minmax(0, 1fr); background: var(--bg); color: var(--ink); font: 400 14.5px/1.45 var(--sans); overflow: hidden;
  }
  .inv :global(*) { box-sizing: border-box; }
  .mono { font-family: var(--mono); font-variant-numeric: tabular-nums; }
  .muted { color: var(--ink-2); }
  .neg { color: var(--bad) !important; }
  .r { text-align: right !important; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }
  button { font: inherit; color: inherit; cursor: pointer; }
  button:disabled { opacity: 0.45; cursor: not-allowed; }
  input, select { font: inherit; color: inherit; }
  button:focus-visible, input:focus-visible, select:focus-visible, a:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

  .side { display: flex; flex-direction: column; gap: 18px; padding: 16px 14px; border-right: 1px solid var(--line); background: var(--panel); }
  .back { align-self: flex-start; display: inline-flex; align-items: center; gap: 6px; height: 34px; padding: 0 10px; border: 0; border-radius: 8px; background: transparent; color: var(--ink-2); font-size: 13.5px; }
  .back:hover { background: var(--bg); color: var(--ink); }
  .org { display: flex; align-items: center; gap: 10px; padding: 0 6px; }
  .org-logo { width: 38px; height: 38px; border-radius: 9px; background: var(--ink); color: #fff; display: grid; place-items: center; font: 600 14px var(--mono); }
  .org strong { display: block; font-size: 14px; }
  .org small { color: var(--ink-2); }
  .side nav { display: grid; gap: 2px; }
  .side nav button { display: flex; align-items: center; gap: 10px; height: 40px; padding: 0 12px; border: 0; border-radius: 8px; background: transparent; color: var(--ink-2); font-weight: 500; text-align: left; }
  .side nav button:hover { background: var(--bg); color: var(--ink); }
  .side nav button.on { background: var(--accent-soft); color: var(--accent); }
  .side nav i { margin-left: auto; min-width: 22px; height: 20px; padding: 0 6px; border-radius: 10px; background: var(--warn-soft); color: var(--warn); font: 500 12px/20px var(--mono); font-style: normal; text-align: center; }
  .side nav i.n { background: var(--accent-soft); color: var(--accent); }
  .side-foot { margin-top: auto; font-size: 12px; color: var(--ink-2); padding: 0 6px; }

  .main { overflow-y: auto; padding: 26px 32px 48px; }
  .ph { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: flex-end; gap: 14px; margin-bottom: 20px; }
  .ph h1 { margin: 0; font-size: 24px; font-weight: 600; letter-spacing: -0.02em; }
  .ph p { margin: 2px 0 0; color: var(--ink-2); }
  .tools { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
  .search { display: flex; align-items: center; gap: 8px; height: 38px; padding: 0 12px; border: 1px solid var(--line); border-radius: 8px; background: var(--panel); color: var(--ink-2); }
  .search input { width: 180px; border: 0; outline: none; background: transparent; color: var(--ink); }
  .tools select { height: 38px; padding: 0 10px; border: 1px solid var(--line); border-radius: 8px; background: var(--panel); }
  .chk { display: flex; align-items: center; gap: 6px; font-size: 13.5px; }
  .chk input { width: 16px; height: 16px; accent-color: var(--accent); }

  .kpis { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; margin-bottom: 18px; }
  .kpi { padding: 16px 18px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); display: flex; flex-direction: column; gap: 2px; }
  .kpi span, .kpi small { font-size: 13px; color: var(--ink-2); }
  .kpi strong { font-size: 26px; font-weight: 500; letter-spacing: -0.02em; }
  .kpi.warn strong { color: var(--warn); }
  .grid2 { display: grid; grid-template-columns: 1.15fr 1fr; gap: 16px; align-items: start; }
  .stack { display: grid; gap: 16px; }
  .card { padding: 18px 20px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); }
  .card-h { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: flex-start; gap: 8px; margin-bottom: 12px; }
  .card-h h2 { display: flex; align-items: center; gap: 8px; margin: 0; font-size: 16px; font-weight: 600; }
  .card-h span { font-size: 13px; color: var(--ink-2); }
  .sug { padding: 14px 0; border-top: 1px solid var(--line); }
  .sug-h { display: flex; justify-content: space-between; margin-bottom: 6px; }
  .sug ul { margin: 0 0 10px; padding: 0; list-style: none; }
  .sug li { display: flex; justify-content: space-between; gap: 12px; padding: 3px 0; font-size: 13.5px; color: var(--ink-2); }
  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 7px; min-height: 40px; padding: 0 14px; border: 0; border-radius: 8px; background: var(--accent); color: #fff; font-weight: 500; }
  .btn:hover:not(:disabled) { background: #2f41bb; }
  .btn.ghost { border: 1px solid var(--line); background: var(--panel); color: var(--ink); }
  .btn.ghost:hover:not(:disabled) { border-color: var(--ink-2); background: var(--panel); }
  .empty { color: var(--ink-2); margin: 8px 0; }
  .bars { margin: 0; padding: 0; list-style: none; }
  .bars li { display: grid; grid-template-columns: 100px 1fr 110px; align-items: center; gap: 10px; padding: 6px 0; font-size: 13.5px; }
  .bars .mono { text-align: right; }
  .track { height: 8px; border-radius: 4px; background: var(--bg); overflow: hidden; }
  .track i { display: block; height: 100%; border-radius: 4px; background: var(--accent); }
  .feed { margin: 0; padding: 0; list-style: none; }
  .feed li { display: grid; grid-template-columns: 90px 1fr auto; align-items: center; gap: 10px; padding: 7px 0; border-bottom: 1px solid var(--line); font-size: 13.5px; }
  .feed li:last-child { border-bottom: 0; }
  .k { display: inline-flex; align-items: center; gap: 4px; justify-self: start; padding: 2px 8px; border-radius: 99px; font-size: 12px; font-weight: 500; background: var(--bg); color: var(--ink-2); white-space: nowrap; }
  .k-compra { background: #e3f4ec; color: var(--good); }
  .k-venta { background: var(--accent-soft); color: var(--accent); }
  .k-merma { background: #fbe4e5; color: var(--bad); }
  .k-traspaso { background: #f1e8fb; color: #6d3fc0; }
  .k-ajuste { background: var(--warn-soft); color: var(--warn); }
  .link { border: 0; padding: 0; background: none; color: var(--ink); text-align: left; text-decoration: underline; text-decoration-color: var(--line); text-underline-offset: 3px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .link:hover { text-decoration-color: var(--accent); color: var(--accent); }
  .link.strong { font-weight: 500; display: block; white-space: normal; }

  .tbl-wrap { overflow-x: auto; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); }
  .tbl { width: 100%; border-collapse: collapse; }
  .tbl th { position: sticky; top: 0; padding: 10px 14px; background: #fafbfc; text-align: left; font-size: 12px; font-weight: 500; color: var(--ink-2); border-bottom: 1px solid var(--line); white-space: nowrap; }
  .tbl td { padding: 11px 14px; border-bottom: 1px solid var(--line); vertical-align: top; }
  .tbl td small { display: block; font-size: 12px; }
  .tbl tbody tr:last-child td { border-bottom: 0; }
  .tbl:not(.flat) tbody tr { cursor: pointer; }
  .tbl:not(.flat) tbody tr:hover { background: #fafbff; }
  .tbl tr.sel { background: var(--accent-soft) !important; }
  .tbl.flat th { background: transparent; position: static; padding: 8px 6px; }
  .tbl.flat td { padding: 10px 6px; }
  .qty { display: inline-flex; align-items: center; gap: 4px; }
  .qty.low { color: var(--warn); font-weight: 500; }
  .done { color: var(--good); }
  .cell { width: 90px; height: 34px; padding: 0 8px; border: 1px solid var(--line); border-radius: 6px; text-align: right; background: #fff; }

  .po-layout { display: grid; grid-template-columns: 320px 1fr; gap: 16px; align-items: start; }
  .po-list { margin: 0; padding: 0; list-style: none; display: grid; gap: 8px; }
  .po-list button { width: 100%; display: grid; gap: 4px; padding: 12px 14px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); text-align: left; }
  .po-list button:hover { border-color: #c5cad6; }
  .po-list button.on { border-color: var(--accent); box-shadow: 0 0 0 3px var(--accent-soft); }
  .po-top, .po-bot { display: flex; justify-content: space-between; gap: 8px; font-size: 13px; }
  .st { padding: 2px 9px; border-radius: 99px; font-size: 12px; font-weight: 500; background: var(--bg); color: var(--ink-2); white-space: nowrap; }
  .st-enviada { background: var(--accent-soft); color: var(--accent); }
  .st-parcial { background: var(--warn-soft); color: var(--warn); }
  .st-recibida { background: #e3f4ec; color: var(--good); }
  .po-detail h2 { font-size: 20px; }
  .po-foot { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: flex-end; gap: 16px; margin-top: 16px; padding-top: 14px; border-top: 1px solid var(--line); }
  .po-sum { display: grid; grid-template-columns: auto auto; gap: 2px 18px; font-size: 13.5px; color: var(--ink-2); }
  .po-sum strong { text-align: right; color: var(--ink); font-weight: 500; }
  .po-sum .big { font-size: 18px; }
  .po-acts { display: flex; gap: 8px; }
  .hint { margin: 12px 0 0; font-size: 13px; color: var(--ink-2); }

  .sup-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 14px; }
  .sup h2 { margin: 0; font-size: 16px; font-weight: 600; }
  .sup p { margin: 2px 0 8px; }
  .tel { display: inline-flex; align-items: center; gap: 6px; color: var(--accent); text-decoration: none; font-size: 13.5px; }
  .sup dl { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; margin: 14px 0 0; }
  .sup dt { font-size: 12px; color: var(--ink-2); }
  .sup dd { margin: 0; font-weight: 500; }
  .alert { display: flex; align-items: center; gap: 6px; margin: 12px 0 0 !important; padding: 6px 10px; border-radius: 6px; background: var(--warn-soft); color: var(--warn); font-size: 13px; font-weight: 500; }

  .scrim { position: fixed; inset: 0; z-index: 30; background: #0f172a40; animation: fade 140ms; }
  @keyframes fade { from { opacity: 0; } }
  .drawer { position: fixed; top: 0; right: 0; bottom: 0; z-index: 31; width: min(100%, 460px); overflow-y: auto; padding: 20px 22px 28px; background: var(--panel); box-shadow: -20px 0 50px #0f172a26; animation: slide 200ms ease-out; }
  @keyframes slide { from { transform: translateX(30px); opacity: 0; } }
  .dr-h { display: flex; justify-content: space-between; gap: 12px; }
  .dr-h h2 { margin: 2px 0; font-size: 19px; font-weight: 600; letter-spacing: -0.01em; }
  .dr-h span { font-size: 13px; }
  .icon { width: 36px; height: 36px; flex: none; display: grid; place-items: center; border: 0; border-radius: 8px; background: transparent; color: var(--ink-2); }
  .icon:hover { background: var(--bg); }
  .dr-stock { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; margin: 18px 0; }
  .dr-stock div { padding: 10px 12px; border-radius: 8px; background: var(--bg); display: flex; flex-direction: column; }
  .dr-stock span, .dr-stock small { font-size: 12px; color: var(--ink-2); }
  .dr-stock strong { font-size: 22px; font-weight: 500; }
  .dr-stock .lowbox { background: var(--warn-soft); }
  .dr-stock .lowbox strong { color: var(--warn); }
  .dr-tabs, .seg { display: flex; padding: 3px; border-radius: 8px; background: var(--bg); margin-bottom: 14px; }
  .dr-tabs button, .seg button { flex: 1; height: 34px; border: 0; border-radius: 6px; background: transparent; color: var(--ink-2); font-weight: 500; }
  .dr-tabs button.on, .seg button.on { background: var(--panel); color: var(--ink); box-shadow: 0 1px 2px #0f172a1f; }
  .kardex { margin: 0; padding: 0; list-style: none; }
  .kardex li { display: grid; grid-template-columns: 96px 1fr auto; align-items: center; gap: 10px; padding: 10px 0; border-bottom: 1px solid var(--line); font-size: 13.5px; }
  .kardex li > span:nth-child(2), .kardex .r { display: flex; flex-direction: column; }
  .kardex small { font-size: 12px; }
  .kardex b { font-weight: 500; color: var(--good); }
  .form { display: grid; gap: 12px; }
  .form label { display: grid; gap: 4px; font-size: 13px; color: var(--ink-2); }
  .form input, .form select { height: 40px; padding: 0 10px; border: 1px solid var(--line); border-radius: 8px; background: #fff; color: var(--ink); }
  .form .seg { margin-bottom: 0; }
  .tr { display: grid; grid-template-columns: 1fr auto 1fr; align-items: end; gap: 10px; color: var(--ink-2); }
  .tr :global(svg) { margin-bottom: 11px; }
  .dr-cta { width: 100%; margin-top: 18px; }

  .toast { position: fixed; left: 50%; bottom: 24px; transform: translateX(-50%); z-index: 50; max-width: min(92vw, 480px); padding: 12px 18px; border-radius: 10px; background: var(--ink); color: #fff; box-shadow: 0 12px 30px #0f172a40; }

  @media (max-width: 1100px) {
    .kpis { grid-template-columns: repeat(2, minmax(0, 1fr)); }
    .grid2, .po-layout { grid-template-columns: minmax(0, 1fr); }
  }
  @media (max-width: 760px) {
    .inv { grid-template-columns: minmax(0, 1fr); grid-template-rows: auto minmax(0, 1fr); }
    .side nav { min-width: 0; }
    .side { flex-direction: row; flex-wrap: wrap; align-items: center; gap: 8px; padding: 8px 10px; border-right: 0; border-bottom: 1px solid var(--line); }
    .org, .side-foot { display: none; }
    .side nav { display: flex; flex: 1; overflow-x: auto; }
    .side nav button { flex: none; padding: 0 10px; }
    .main { padding: 16px 14px 40px; }
    .kpi strong { font-size: 20px; }
    .search input { width: 120px; }
    .bars li { grid-template-columns: 90px 1fr 90px; }
  }
  @media (prefers-reduced-motion: reduce) { .inv :global(*) { animation: none !important; } }
</style>
