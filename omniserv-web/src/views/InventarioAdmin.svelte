<script lang="ts">
  import {
    ArrowLeft, LayoutDashboard, Boxes, ClipboardList, PackageCheck, ScanLine, Truck, Search, X, Minus, Plus, Check,
    Send, ArrowRightLeft, AlertTriangle, BrickWall, PaintBucket, Lightbulb, Droplet, Wrench, TrendingUp, TrendingDown,
    ChevronRight, CircleCheck, Clock, MessageCircle,
  } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, appLook, isDarkPaper, type Look } from '../lib/studioLook';
  import { money } from '../lib/format';
  import { weightedCost, marginPct, toCents } from '../lib/posCalc';

  // Plantilla "Inventario y compras" para una ferretería con dos sucursales: qué se acaba antes de que el
  // proveedor alcance a surtir, pedidos en múltiplos de caja enviados por WhatsApp, recepción contra la orden
  // (faltantes, dañados, alza de costo), traspasos, conteo a ciegas y desempeño de proveedores. Datos de ejemplo.
  let { onBack }: { onBack: () => void } = $props();
  const m = (c: number) => money(c / 100);
  const m0 = (c: number) => money(Math.round(c / 100)).replace(/\.00$/, '');

  const featureCatalog = [
    { id: 'sucursales', label: 'Dos sucursales y traspasos' },
    { id: 'recibir', label: 'Recepción contra la orden' },
    { id: 'conteo', label: 'Conteo a ciegas por pasillo' },
    { id: 'precio', label: 'Sugerir precio cuando sube el costo' },
  ];
  const storageKey = 'omniserv.plantilla.inventario-admin.v2';
  const defaultLook: Look = {
    font: 'outfit', palette: 'custom', ink: '#12161c', paper: '#f3f4f6', accent: '#e0561f',
    radius: 10, mode: 'tablero', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'suave',
    businessName: 'El Tornillo', tagline: 'Ferretería y materiales', logo: '', cover: '',
    features: { sucursales: true, recibir: true, conteo: true, precio: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }
  const L = $derived(appLook(look, look.theme === 'oscuro' || isDarkPaper(look.paper)));

  // ——— Catálogo ———
  type CatId = 'fij' | 'pin' | 'con' | 'ele' | 'plo';
  const cats: Record<CatId, { name: string; icon: typeof Wrench; tone: string }> = {
    fij: { name: 'Tornillería', icon: Wrench, tone: '#5b6b85' },
    pin: { name: 'Pinturas', icon: PaintBucket, tone: '#b2577a' },
    con: { name: 'Construcción', icon: BrickWall, tone: '#a0703a' },
    ele: { name: 'Eléctrico', icon: Lightbulb, tone: '#c49a12' },
    plo: { name: 'Plomería', icon: Droplet, tone: '#2f7fa6' },
  };
  const branches = ['Centro', 'Norte'] as const;
  type Branch = (typeof branches)[number];
  type Supplier = { id: string; name: string; contact: string; lead: number; phone: string; terms: string; balance: number; due: string; fill: number; onTime: number };
  const suppliers: Supplier[] = [
    { id: 'fij', name: 'Fijaciones del Bajío', contact: 'Ramiro Téllez', lead: 3, phone: '477 210 4455', terms: 'Crédito 30 días', balance: 1854000, due: 'el 4 de diciembre', fill: 97, onTime: 92 },
    { id: 'col', name: 'Colores y Recubrimientos', contact: 'Sofía Navarro', lead: 5, phone: '33 3615 2290', terms: 'Crédito 15 días', balance: 2730000, due: 'el viernes', fill: 88, onTime: 74 },
    { id: 'mat', name: 'Materiales Hernández', contact: 'José Hernández', lead: 1, phone: '442 118 7302', terms: 'Contado', balance: 0, due: '', fill: 100, onTime: 98 },
    { id: 'ele', name: 'Eléctrica del Norte', contact: 'Carla Méndez', lead: 4, phone: '81 8340 1177', terms: 'Crédito 30 días', balance: 960000, due: 'el 12 de diciembre', fill: 93, onTime: 85 },
    { id: 'plo', name: 'Hidráulica Prado', contact: 'Ulises Prado', lead: 2, phone: '55 5682 0915', terms: 'Crédito 15 días', balance: 412000, due: 'el lunes', fill: 95, onTime: 90 },
  ];
  const sup = (id: string) => suppliers.find((s) => s.id === id)!;

  type Product = { sku: string; name: string; cat: CatId; aisle: string; supplier: string; cost: number; price: number; stock: Record<Branch, number>; daily: number; pack: number; unit: string };
  let products = $state<Product[]>([
    { sku: 'TOR-0612', name: 'Tornillo para madera 1/4" × 2"', cat: 'fij', aisle: 'Pasillo 1', supplier: 'fij', cost: 8900, price: 14500, stock: { Centro: 34, Norte: 12 }, daily: 3.1, pack: 10, unit: 'caja' },
    { sku: 'TAQ-0008', name: 'Taquete plástico 5/16"', cat: 'fij', aisle: 'Pasillo 1', supplier: 'fij', cost: 3100, price: 5500, stock: { Centro: 8, Norte: 4 }, daily: 4.4, pack: 20, unit: 'bolsa' },
    { sku: 'ANC-1210', name: 'Ancla expansiva 3/8"', cat: 'fij', aisle: 'Pasillo 1', supplier: 'fij', cost: 650, price: 1200, stock: { Centro: 140, Norte: 90 }, daily: 9, pack: 50, unit: 'pza' },
    { sku: 'PIN-V19', name: 'Pintura vinílica blanca 19 L', cat: 'pin', aisle: 'Pasillo 3', supplier: 'col', cost: 128000, price: 189000, stock: { Centro: 6, Norte: 3 }, daily: 1.1, pack: 1, unit: 'cubeta' },
    { sku: 'PIN-E04', name: 'Esmalte negro brillante 4 L', cat: 'pin', aisle: 'Pasillo 3', supplier: 'col', cost: 41500, price: 64900, stock: { Centro: 11, Norte: 7 }, daily: 0.6, pack: 4, unit: 'galón' },
    { sku: 'BRO-0003', name: 'Brocha de cerda 3"', cat: 'pin', aisle: 'Pasillo 3', supplier: 'col', cost: 3800, price: 6900, stock: { Centro: 2, Norte: 0 }, daily: 1.8, pack: 12, unit: 'pza' },
    { sku: 'CEM-50', name: 'Cemento gris 50 kg', cat: 'con', aisle: 'Patio', supplier: 'mat', cost: 21500, price: 27900, stock: { Centro: 48, Norte: 60 }, daily: 12, pack: 1, unit: 'bulto' },
    { sku: 'VAR-38', name: 'Varilla corrugada 3/8"', cat: 'con', aisle: 'Patio', supplier: 'mat', cost: 14200, price: 18900, stock: { Centro: 85, Norte: 30 }, daily: 6, pack: 1, unit: 'pza' },
    { sku: 'CAB-12', name: 'Cable THW calibre 12, 100 m', cat: 'ele', aisle: 'Pasillo 2', supplier: 'ele', cost: 98000, price: 139000, stock: { Centro: 4, Norte: 5 }, daily: 0.8, pack: 1, unit: 'rollo' },
    { sku: 'CON-DUP', name: 'Contacto dúplex polarizado', cat: 'ele', aisle: 'Pasillo 2', supplier: 'ele', cost: 2400, price: 4500, stock: { Centro: 66, Norte: 41 }, daily: 3.5, pack: 10, unit: 'pza' },
    { sku: 'FOC-LED9', name: 'Foco LED 9 W luz cálida', cat: 'ele', aisle: 'Pasillo 2', supplier: 'ele', cost: 2100, price: 3900, stock: { Centro: 120, Norte: 18 }, daily: 5.2, pack: 24, unit: 'pza' },
    { sku: 'LLA-MEZ', name: 'Llave mezcladora para lavabo', cat: 'plo', aisle: 'Pasillo 4', supplier: 'plo', cost: 38500, price: 59900, stock: { Centro: 5, Norte: 2 }, daily: 0.5, pack: 1, unit: 'pza' },
    { sku: 'TUB-CPVC', name: 'Tubo CPVC 1/2" × 6 m', cat: 'plo', aisle: 'Pasillo 4', supplier: 'plo', cost: 8700, price: 13500, stock: { Centro: 22, Norte: 9 }, daily: 2.9, pack: 10, unit: 'tramo' },
    { sku: 'CIN-TEF', name: 'Cinta teflón 1/2"', cat: 'plo', aisle: 'Pasillo 4', supplier: 'plo', cost: 450, price: 1000, stock: { Centro: 210, Norte: 160 }, daily: 11, pack: 100, unit: 'pza' },
  ]);
  const bySku = (sku: string) => products.find((p) => p.sku === sku)!;
  let branch = $state<'Ambas' | Branch>('Ambas');
  const qty = (p: Product) => (branch === 'Ambas' || !on('sucursales') ? p.stock.Centro + (on('sucursales') ? p.stock.Norte : 0) : p.stock[branch]);

  // Serie de ventas diarias de 30 días, determinista para que la demo no cambie entre visitas.
  const rnd = (n: number) => { const x = Math.sin(n * 12.9898) * 43758.5453; return x - Math.floor(x); };
  const series = (p: Product) => Array.from({ length: 30 }, (_, i) => Math.max(0, Math.round(p.daily * (0.45 + rnd(i + p.sku.length * 7 + p.cost) * 1.1) * (i % 7 === 6 ? 0.4 : 1))));
  // Promedio móvil de 5 días: sin él, los domingos flojos hacen ver la línea como ruido.
  const smooth = (v: number[]) => v.map((_, i) => { const w = v.slice(Math.max(0, i - 2), i + 3); return w.reduce((a, b) => a + b, 0) / w.length; });
  const plural: Record<string, string> = { caja: 'cajas', bolsa: 'bolsas', pza: 'pzas', cubeta: 'cubetas', 'galón': 'galones', bulto: 'bultos', rollo: 'rollos', tramo: 'tramos' };
  const u = (p: Product, n: number) => (n === 1 ? p.unit : plural[p.unit] ?? p.unit);
  const initialsOf = (name: string) => name.split(' ').filter((w) => /^[A-ZÁÉÍÓÚÑ]/.test(w)).map((w) => w[0]).slice(0, 2).join('');
  const spark = (vals: number[], w = 100, h = 30) => {
    const max = Math.max(...vals), min = Math.min(...vals);
    return vals.map((v, i) => `${i ? 'L' : 'M'}${((i / (vals.length - 1)) * w).toFixed(1)},${(h - ((v - min) / (max - min || 1)) * (h - 2) - 1).toFixed(1)}`).join(' ');
  };

  // ——— Pedidos ———
  type POLine = { sku: string; qty: number; got: number; damaged: number; cost: number };
  type PO = { id: string; supplier: string; status: 'borrador' | 'enviada' | 'parcial' | 'recibida'; eta: string; created: string; lines: POLine[] };
  const dayName = (plus: number) => { const d = new Date(); d.setDate(d.getDate() + plus); return plus === 0 ? 'hoy' : plus === 1 ? 'mañana' : d.toLocaleDateString('es-MX', { weekday: 'long', day: 'numeric' }); };
  let orders = $state<PO[]>([
    { id: 'OC-0313', supplier: 'col', status: 'enviada', eta: 'hoy', created: 'lunes', lines: [{ sku: 'PIN-V19', qty: 8, got: 0, damaged: 0, cost: 128000 }, { sku: 'PIN-E04', qty: 8, got: 0, damaged: 0, cost: 41500 }] },
    { id: 'OC-0314', supplier: 'ele', status: 'parcial', eta: 'mañana', created: 'martes', lines: [{ sku: 'FOC-LED9', qty: 96, got: 48, damaged: 0, cost: 2050 }, { sku: 'CAB-12', qty: 4, got: 4, damaged: 0, cost: 98000 }] },
    { id: 'OC-0312', supplier: 'mat', status: 'recibida', eta: 'ayer', created: 'lunes', lines: [{ sku: 'CEM-50', qty: 60, got: 60, damaged: 0, cost: 21500 }] },
  ]);
  let poSeq = 315;
  const onOrder = (sku: string) => orders.filter((o) => o.status === 'enviada' || o.status === 'parcial').flatMap((o) => o.lines).filter((l) => l.sku === sku).reduce((s, l) => s + l.qty - l.got, 0);
  const coverage = (p: Product) => (p.daily > 0 ? qty(p) / p.daily : 99);
  const SAFETY = 3, REVIEW = 14, SCALE = 30;
  const urgent = (p: Product) => coverage(p) < sup(p.supplier).lead + SAFETY && onOrder(p.sku) < p.daily * (sup(p.supplier).lead + SAFETY);
  const suggest = (p: Product) => { const need = p.daily * (sup(p.supplier).lead + REVIEW) - qty(p) - onOrder(p.sku); return Math.max(p.pack, Math.ceil(need / p.pack) * p.pack); };
  const poTotal = (o: PO) => o.lines.reduce((s, l) => s + l.qty * l.cost, 0);
  const inDraft = (sku: string) => orders.some((o) => o.status === 'borrador' && o.lines.some((l) => l.sku === sku));

  let toast = $state<{ text: string; ok?: boolean } | null>(null);
  function flash(text: string, ok = true) { toast = { text, ok }; setTimeout(() => { if (toast?.text === text) toast = null; }, 3000); }

  function addToDraft(p: Product) {
    let po = orders.find((o) => o.supplier === p.supplier && o.status === 'borrador');
    if (!po) { po = { id: `OC-0${poSeq++}`, supplier: p.supplier, status: 'borrador', eta: '', created: 'hoy', lines: [] }; orders.unshift(po); }
    if (po.lines.some((l) => l.sku === p.sku)) return;
    po.lines.push({ sku: p.sku, qty: suggest(p), got: 0, damaged: 0, cost: p.cost });
    flash(`${p.name} va en el pedido a ${sup(p.supplier).name}.`);
  }
  function sendPO(o: PO) { o.status = 'enviada'; o.eta = dayName(sup(o.supplier).lead); flash(`${o.id} enviada por WhatsApp. Llega ${o.eta}.`); }

  // ——— Recepción ———
  let recvId = $state<string | null>(null);
  const recv = $derived(orders.find((o) => o.id === recvId) ?? null);
  let draftRecv = $state<Record<string, { got: number; damaged: number; cost: string; checked: boolean }>>({});
  let updatePrice = $state<Record<string, boolean>>({});
  function startRecv(o: PO) {
    recvId = o.id; view = 'recibir';
    draftRecv = Object.fromEntries(o.lines.filter((l) => l.got < l.qty).map((l) => [l.sku, { got: l.qty - l.got, damaged: 0, cost: (l.cost / 100).toFixed(2), checked: false }]));
  }
  const costUp = (sku: string) => { const c = toCents(draftRecv[sku]?.cost ?? ''); const base = bySku(sku).cost; return c && c > base * 1.05 ? Math.round(((c - base) / base) * 100) : 0; };
  const newPrice = (p: Product, c: number) => Math.ceil((p.price * c) / p.cost / 50) * 50;
  const checkedN = $derived(Object.values(draftRecv).filter((d) => d.checked).length);
  function confirmRecv() {
    const o = recv!; let any = 0;
    for (const l of o.lines) {
      const d = draftRecv[l.sku]; if (!d) continue;
      const arrived = Math.min(Math.max(0, d.got), l.qty - l.got);
      const good = Math.max(0, arrived - d.damaged);
      const p = bySku(l.sku); const c = toCents(d.cost) || l.cost;
      if (good) {
        if (on('precio') && updatePrice[l.sku] && costUp(l.sku)) p.price = newPrice(p, c);
        p.cost = weightedCost(p.stock.Centro + p.stock.Norte, p.cost, good, c);
        p.stock.Centro += good; any += good;
        moves.unshift({ sku: p.sku, kind: 'Entrada', qty: good, branch: 'Centro', note: o.id, at: 'Hoy' });
      }
      if (d.damaged) moves.unshift({ sku: p.sku, kind: 'Rechazo', qty: 0, branch: 'Centro', note: `${d.damaged} dañados, devueltos`, at: 'Hoy' });
      l.got += good; l.damaged += d.damaged; l.cost = c;
    }
    o.status = o.lines.every((l) => l.got >= l.qty) ? 'recibida' : 'parcial';
    flash(o.status === 'recibida' ? `${o.id} completa: entraron ${any} piezas.` : `${o.id}: entraron ${any}; lo que falta sigue pendiente con el proveedor.`);
    recvId = null; updatePrice = {};
  }

  // ——— Movimientos ———
  type Move = { sku: string; kind: string; qty: number; branch: Branch; note: string; at: string };
  let moves = $state<Move[]>([
    { sku: 'FOC-LED9', kind: 'Entrada', qty: 48, branch: 'Norte', note: 'OC-0314 parcial', at: 'Hoy' },
    { sku: 'TAQ-0008', kind: 'Merma', qty: -2, branch: 'Centro', note: 'Bolsa rota', at: 'Ayer' },
    { sku: 'CEM-50', kind: 'Entrada', qty: 60, branch: 'Centro', note: 'OC-0312', at: 'Ayer' },
    { sku: 'BRO-0003', kind: 'Traspaso', qty: -4, branch: 'Norte', note: 'A Centro', at: 'Lun' },
    { sku: 'TAQ-0008', kind: 'Venta', qty: -30, branch: 'Centro', note: 'Mostrador', at: 'Sáb' },
  ]);

  // ——— Ficha y traspaso ———
  let openSku = $state<string | null>(null);
  const open = $derived(openSku ? bySku(openSku) : null);
  let trQty = $state('');
  let trFrom = $state<Branch>('Centro');
  function transfer() {
    const p = open!; const n = Math.floor(Number(trQty)); const to: Branch = trFrom === 'Centro' ? 'Norte' : 'Centro';
    if (!(n > 0)) return;
    if (n > p.stock[trFrom]) { flash(`En ${trFrom} solo hay ${p.stock[trFrom]}.`, false); return; }
    p.stock[trFrom] -= n; p.stock[to] += n;
    moves.unshift({ sku: p.sku, kind: 'Traspaso', qty: n, branch: to, note: `De ${trFrom}`, at: 'Hoy' });
    trQty = ''; flash(`${n} ${u(p, n)} van de ${trFrom} a ${to}.`);
  }

  // ——— Conteo a ciegas ———
  const aisles = [...new Set(products.map((p) => p.aisle))].sort((a, b) => a.localeCompare(b, 'es', { numeric: true }));
  let aisle = $state(aisles[0]);
  let counts = $state<Record<string, string>>({});
  let compared = $state(false);
  const aisleItems = $derived(products.filter((p) => p.aisle === aisle));
  const diffs = $derived(aisleItems.map((p) => {
    const raw = counts[p.sku];
    const counted = raw === undefined || raw === '' ? null : Math.max(0, Math.floor(Number(raw)));
    return { p, counted, sys: p.stock.Centro, diff: counted === null ? 0 : counted - p.stock.Centro };
  }));
  const countedN = $derived(diffs.filter((d) => d.counted !== null).length);
  const diffValue = $derived(diffs.reduce((s, r) => s + r.diff * r.p.cost, 0));
  function applyCount() {
    for (const r of diffs) if (r.counted !== null && r.diff) { r.p.stock.Centro = r.counted; moves.unshift({ sku: r.p.sku, kind: 'Ajuste', qty: r.diff, branch: 'Centro', note: `Conteo de ${aisle}`, at: 'Hoy' }); }
    flash(`Inventario de ${aisle} ajustado. Diferencia de ${m(Math.abs(diffValue))} a costo.`);
    counts = {}; compared = false;
  }

  // ——— Vista ———
  type View = 'resumen' | 'productos' | 'pedidos' | 'recibir' | 'conteo' | 'proveedores';
  let view = $state<View>('resumen');
  let q = $state('');
  let catFilter = $state<'todas' | 'bajo' | CatId>('todas');
  const urgentList = $derived(products.filter(urgent).sort((a, b) => coverage(a) - sup(a.supplier).lead - (coverage(b) - sup(b.supplier).lead)));
  const arriving = $derived(orders.filter((o) => o.status === 'enviada' || o.status === 'parcial'));
  const drafts = $derived(orders.filter((o) => o.status === 'borrador'));
  const shown = $derived(products.filter((p) => (catFilter === 'todas' || (catFilter === 'bajo' ? urgent(p) : p.cat === catFilter)) && (!q.trim() || `${p.sku} ${p.name}`.toLowerCase().includes(q.trim().toLowerCase()))));
  const stockValue = $derived(products.reduce((s, p) => s + qty(p) * p.cost, 0));
  const valueTrend = $derived(Array.from({ length: 30 }, (_, i) => stockValue * (0.9 + i * 0.004 + rnd(i + 3) * 0.03)));
  const cogs30 = $derived(products.reduce((s, p) => s + series(p).reduce((a, b) => a + b, 0) * p.cost, 0));
  const cogsTrend = $derived(smooth(Array.from({ length: 30 }, (_, i) => products.reduce((s, p) => s + series(p)[i] * p.cost, 0))));
  const avgDays = $derived(Math.round(products.reduce((s, p) => s + Math.min(coverage(p), 60), 0) / products.length));
  const owed = suppliers.reduce((s, x) => s + x.balance, 0);
  const catValue = $derived((Object.keys(cats) as CatId[]).map((c) => ({ c, v: products.filter((p) => p.cat === c).reduce((s, p) => s + qty(p) * p.cost, 0) })).sort((a, b) => b.v - a.v));
  const donut = $derived.by(() => { let acc = 0; const total = catValue.reduce((s, x) => s + x.v, 0) || 1; return catValue.map((x) => { const from = acc; acc += (x.v / total) * 100; return `${cats[x.c].tone} ${from}% ${acc}%`; }).join(', '); });
  const nav = $derived([
    { id: 'resumen', label: 'Resumen', icon: LayoutDashboard, n: 0 },
    { id: 'productos', label: 'Productos', icon: Boxes, n: urgentList.length },
    { id: 'pedidos', label: 'Pedidos', icon: ClipboardList, n: drafts.length + arriving.length },
    ...(on('recibir') ? [{ id: 'recibir', label: 'Recepción', icon: PackageCheck, n: arriving.length }] : []),
    ...(on('conteo') ? [{ id: 'conteo', label: 'Conteos', icon: ScanLine, n: 0 }] : []),
    { id: 'proveedores', label: 'Proveedores', icon: Truck, n: 0 },
  ] as { id: View; label: string; icon: typeof Boxes; n: number }[]);
  const titles: Record<View, string> = { resumen: 'Resumen', productos: 'Productos', pedidos: 'Pedidos de compra', recibir: 'Recepción de mercancía', conteo: 'Conteo de inventario', proveedores: 'Proveedores' };
  let openPo = $state<string | null>('OC-0313');
  const po = $derived(orders.find((o) => o.id === openPo) ?? null);
  const poStep = (o: PO) => ({ borrador: 0, enviada: 1, parcial: 2, recibida: 3 })[o.status];
  const waText = (o: PO) => [`Hola ${sup(o.supplier).contact.split(' ')[0]}, te comparto el pedido ${o.id} de ${look.businessName}:`, ...o.lines.map((l) => `${l.qty} ${u(bySku(l.sku), l.qty)} de ${bySku(l.sku).name}`), '¿Me confirmas la fecha de entrega? Gracias.'];
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Geist:wght@400;500;600&display=swap" />
</svelte:head>
<svelte:window onkeydown={(e) => { if (e.key === 'Escape') openSku = null; }} />

{#snippet thumb(p: Product, size = 36)}
  {@const C = cats[p.cat].icon}
  <span class="thumb" style="--t:{cats[p.cat].tone}; --s:{size}px"><C size={Math.round(size * 0.48)} /></span>
{/snippet}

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

  <aside class="side">
    <div class="ws">
      <button type="button" class="ico" onclick={onBack} aria-label="Volver a plantillas"><ArrowLeft size={16} /></button>
      {#if look.logo}<img class="ws-logo" src={look.logo} alt="" />{:else}<span class="ws-logo">{look.businessName.slice(0, 2).toUpperCase()}</span>{/if}
      <span class="ws-t"><strong>{look.businessName}</strong><small>{look.tagline}</small></span>
    </div>
    {#if on('sucursales')}
      <div class="branch" role="radiogroup" aria-label="Sucursal">
        {#each ['Ambas', ...branches] as b (b)}<button type="button" role="radio" aria-checked={branch === b} class:on={branch === b} onclick={() => (branch = b as typeof branch)}>{b}</button>{/each}
      </div>
    {/if}
    <nav aria-label="Secciones">
      {#each nav as n (n.id)}
        <button type="button" class:on={view === n.id} aria-current={view === n.id ? 'page' : undefined} onclick={() => (view = n.id)}>
          <n.icon size={17} /><span>{n.label}</span>{#if n.n}<i class:hot={n.id === 'productos'}>{n.n}</i>{/if}
        </button>
      {/each}
    </nav>
    <div class="side-card" style="background-image:linear-gradient(180deg, #0000 30%, #000b), url(/plantillas/fotos/mayoreo-almacen.webp)">
      <strong>Almacén Centro</strong>
      <small>{products.reduce((s, p) => s + p.stock.Centro, 0).toLocaleString('es-MX')} piezas en {aisles.length} zonas</small>
    </div>
    <div class="me"><span class="me-av">EG</span><span><strong>Ernesto Gil</strong><small>Compras</small></span></div>
  </aside>

  <main class="main">
    <header class="top">
      <h1>{titles[view]}</h1>
      <label class="search"><Search size={15} /><span class="sr-only">Buscar producto</span><input bind:value={q} placeholder="Buscar producto o SKU" onfocus={() => (view = 'productos')} /><kbd>/</kbd></label>
    </header>

    <div class="content">
    {#if view === 'resumen'}
      <section class="kpis">
        <article class="kpi">
          <span class="k-l">Valor del inventario</span>
          <strong class="k-v num">{m0(stockValue)}</strong>
          <span class="delta up"><TrendingUp size={13} /> 4.1% en 30 días</span>
          <svg viewBox="0 0 100 30" preserveAspectRatio="none" aria-hidden="true"><path d="{spark(valueTrend)} L100,30 L0,30 Z" class="area" /><path d={spark(valueTrend)} class="line" /></svg>
        </article>
        <article class="kpi">
          <span class="k-l">Salidas a costo, 30 días</span>
          <strong class="k-v num">{m0(cogs30)}</strong>
          <span class="delta up"><TrendingUp size={13} /> 7.8% contra el mes pasado</span>
          <svg viewBox="0 0 100 30" preserveAspectRatio="none" aria-hidden="true"><path d="{spark(cogsTrend)} L100,30 L0,30 Z" class="area" /><path d={spark(cogsTrend)} class="line" /></svg>
        </article>
        <article class="kpi">
          <span class="k-l">Días de inventario, promedio</span>
          <strong class="k-v num">{avgDays} <small>días</small></strong>
          <span class="delta down"><TrendingDown size={13} /> 3 días menos que octubre</span>
          <div class="k-foot">{urgentList.length} productos debajo del tiempo de entrega</div>
        </article>
        <article class="kpi">
          <span class="k-l">Por pagar a proveedores</span>
          <strong class="k-v num">{m0(owed)}</strong>
          <span class="delta warn"><Clock size={13} /> Colores vence el viernes</span>
          <div class="k-foot">{suppliers.filter((s) => s.balance).length} proveedores con saldo</div>
        </article>
      </section>

      <section class="row2">
        <article class="card restock">
          <header class="c-head">
            <div><h2>Reabastecer ahora</h2><p class="soft">Se acaban antes de que el proveedor alcance a surtir. La marca es su tiempo de entrega.</p></div>
            <button type="button" class="btn ghost sm" onclick={() => { catFilter = 'bajo'; view = 'productos'; }}>Ver todos <ChevronRight size={14} /></button>
          </header>
          {#each urgentList as p (p.sku)}
            <div class="r-row">
              {@render thumb(p)}
              <span class="r-name"><strong>{p.name}</strong><small class="soft">{qty(p)} {u(p, qty(p))}, vendes {p.daily.toLocaleString('es-MX')} al día. {sup(p.supplier).name}</small></span>
              {@render cover(p)}
              {#if inDraft(p.sku)}<span class="in"><CircleCheck size={15} /> En pedido</span>
              {:else}<button type="button" class="btn primary sm" onclick={() => addToDraft(p)}>Pedir {suggest(p)}</button>{/if}
            </div>
          {:else}
            <p class="empty">Todo alcanza hasta la siguiente entrega.</p>
          {/each}
          {#if drafts.length}
            <footer class="c-foot"><span>{drafts.length} {drafts.length === 1 ? 'pedido listo' : 'pedidos listos'} para enviar</span><button type="button" class="btn ghost sm" onclick={() => { openPo = drafts[0].id; view = 'pedidos'; }}>Revisar y enviar <ChevronRight size={14} /></button></footer>
          {/if}
        </article>

        <article class="card mix">
          <h2>Dónde está el dinero</h2>
          <div class="donut-wrap">
            <div class="donut" style="background:conic-gradient({donut})"><span><strong class="num">{m0(stockValue)}</strong><small>a costo</small></span></div>
            <ul class="legend">
              {#each catValue as c (c.c)}<li><i style="background:{cats[c.c].tone}"></i><span>{cats[c.c].name}</span><b class="num">{Math.round((c.v / (stockValue || 1)) * 100)}%</b></li>{/each}
            </ul>
          </div>
        </article>
      </section>

      <section class="row2 even">
        <article class="card">
          <header class="c-head"><h2>Llegan esta semana</h2></header>
          {#each arriving as o (o.id)}
            <div class="arr">
              <span class="day-chip"><small>{o.eta === 'hoy' ? 'Hoy' : o.eta === 'mañana' ? 'Mañana' : o.eta}</small></span>
              <span class="arr-t"><strong>{sup(o.supplier).name}</strong><small class="soft">{o.id}, {o.lines.length} {o.lines.length === 1 ? 'producto' : 'productos'}, {m0(poTotal(o))}{o.status === 'parcial' ? ', resto de una entrega parcial' : ''}</small></span>
              {#if on('recibir')}<button type="button" class="btn ghost sm" onclick={() => startRecv(o)}><PackageCheck size={14} /> Recibir</button>{/if}
            </div>
          {:else}<p class="empty">No hay entregas pendientes.</p>{/each}
        </article>
        <article class="card">
          <header class="c-head"><h2>Movimientos recientes</h2></header>
          <ol class="feed">
            {#each moves.slice(0, 5) as mv, i (i)}
              <li>
                {@render thumb(bySku(mv.sku), 30)}
                <span><strong>{bySku(mv.sku).name}</strong><small class="soft">{mv.kind}, {mv.note}, {mv.branch}</small></span>
                <span class="mv num" class:neg={mv.qty < 0} class:pos={mv.qty > 0}>{mv.qty > 0 ? '+' : ''}{mv.qty || '—'}</span>
                <small class="soft">{mv.at}</small>
              </li>
            {/each}
          </ol>
        </article>
      </section>

    {:else if view === 'productos'}
      <div class="filters">
        <button type="button" class:on={catFilter === 'todas'} onclick={() => (catFilter = 'todas')}>Todos <b>{products.length}</b></button>
        <button type="button" class:on={catFilter === 'bajo'} class="hot" onclick={() => (catFilter = 'bajo')}>Por reabastecer <b>{urgentList.length}</b></button>
        <span class="sep"></span>
        {#each Object.entries(cats) as [id, c] (id)}<button type="button" class:on={catFilter === id} onclick={() => (catFilter = id as CatId)}><i style="background:{c.tone}"></i>{c.name}</button>{/each}
      </div>
      <div class="card table">
        <table>
          <thead><tr><th>Producto</th><th>Existencia</th><th>Alcanza</th><th class="r">Costo</th><th class="r">Precio</th><th class="r">Margen</th><th>Ventas 30 días</th></tr></thead>
          <tbody>
            {#each shown as p (p.sku)}
              {@const total = p.stock.Centro + p.stock.Norte}
              <tr class:sel={openSku === p.sku} onclick={() => { openSku = p.sku; trQty = ''; }}>
                <td><button type="button" class="p-cell" onclick={(e) => { e.stopPropagation(); openSku = p.sku; trQty = ''; }}>
                  {@render thumb(p)}<span><strong>{p.name}</strong><small class="soft">{p.sku}, {cats[p.cat].name}</small></span>
                </button></td>
                <td>
                  <span class="stk"><b class="num">{qty(p)}</b> <small class="soft">{u(p, qty(p))}</small></span>
                  {#if on('sucursales') && branch === 'Ambas'}<span class="split" title="Centro {p.stock.Centro}, Norte {p.stock.Norte}"><i style="width:{total ? (p.stock.Centro / total) * 100 : 0}%"></i></span>{/if}
                </td>
                <td>{@render cover(p)}</td>
                <td class="r num">{m(p.cost)}</td>
                <td class="r num">{m(p.price)}</td>
                <td class="r"><span class="mg num" class:low={marginPct(p.price, p.cost) < 20}>{marginPct(p.price, p.cost)}%</span></td>
                <td><svg class="mini" viewBox="0 0 100 24" preserveAspectRatio="none" aria-hidden="true"><path d={spark(smooth(series(p)), 100, 24)} /></svg></td>
              </tr>
            {:else}
              <tr><td colspan="7" class="empty">Nada coincide con la búsqueda.</td></tr>
            {/each}
          </tbody>
        </table>
      </div>

    {:else if view === 'pedidos'}
      <div class="po-grid">
        <ul class="po-list">
          {#each orders as o (o.id)}
            <li><button type="button" class:on={openPo === o.id} onclick={() => (openPo = o.id)}>
              <span class="po-l1"><strong>{sup(o.supplier).name}</strong><span class="pill st-{o.status}">{({ borrador: 'Por enviar', enviada: 'En camino', parcial: 'Entrega parcial', recibida: 'Recibida' })[o.status]}</span></span>
              <span class="po-l2 soft"><span>{o.id}, {o.lines.length} {o.lines.length === 1 ? 'producto' : 'productos'}</span><span class="num">{m0(poTotal(o))}</span></span>
            </button></li>
          {/each}
        </ul>
        {#if po}
          {@const s = sup(po.supplier)}
          <article class="card po">
            <header class="po-h">
              <span class="sup-av">{initialsOf(s.name)}</span>
              <span><h2>{s.name}</h2><small class="soft">{po.id}, {s.contact}, {s.terms.toLowerCase()}</small></span>
            </header>
            <ol class="stepper" aria-label="Estado del pedido">
              {#each ['Borrador', 'Enviado', 'Entrega parcial', 'Recibido'] as st, i (st)}
                <li class:done={poStep(po) >= i} class:cur={poStep(po) === i}><span>{#if poStep(po) > i}<Check size={12} />{:else}{i + 1}{/if}</span>{st}</li>
              {/each}
            </ol>
            <table class="lines">
              <thead><tr><th>Producto</th><th class="r">Cantidad</th><th class="r">Recibido</th><th class="r">Costo</th><th class="r">Importe</th></tr></thead>
              <tbody>
                {#each po.lines as l (l.sku)}
                  {@const p = bySku(l.sku)}
                  <tr>
                    <td><span class="p-cell">{@render thumb(p, 30)}<span><strong>{p.name}</strong><small class="soft">Caja de {p.pack}</small></span></span></td>
                    <td class="r">
                      {#if po.status === 'borrador'}
                        <span class="step">
                          <button type="button" class="ico" onclick={() => (l.qty = Math.max(p.pack, l.qty - p.pack))} aria-label="Una caja menos"><Minus size={14} /></button>
                          <b class="num">{l.qty}</b>
                          <button type="button" class="ico" onclick={() => (l.qty += p.pack)} aria-label="Una caja más"><Plus size={14} /></button>
                        </span>
                      {:else}<span class="num">{l.qty}</span>{/if}
                    </td>
                    <td class="r num" class:ok-t={l.got >= l.qty}>{l.got}</td>
                    <td class="r num">{m(l.cost)}</td>
                    <td class="r num">{m(l.qty * l.cost)}</td>
                  </tr>
                {/each}
              </tbody>
            </table>
            <div class="po-foot">
              {#if po.status === 'borrador'}
                <div class="wa-prev" aria-label="Mensaje para el proveedor">
                  <span class="wa-h"><MessageCircle size={14} /> Mensaje a {s.contact.split(' ')[0]}</span>
                  <div class="bubble">{#each waText(po) as line, i (i)}<p>{line}</p>{/each}<small>Ahora</small></div>
                </div>
              {/if}
              <dl class="tot">
                <div><dt>Subtotal</dt><dd class="num">{m(poTotal(po))}</dd></div>
                <div><dt>IVA</dt><dd class="num">{m(Math.round(poTotal(po) * 0.16))}</dd></div>
                <div class="big"><dt>Total</dt><dd class="num">{m(Math.round(poTotal(po) * 1.16))}</dd></div>
                <div class="acts">
                  {#if po.status === 'borrador'}
                    <button type="button" class="btn ghost" onclick={() => { orders = orders.filter((o) => o.id !== po.id); openPo = orders[0]?.id ?? null; }}>Descartar</button>
                    <button type="button" class="btn primary" onclick={() => sendPO(po)}><Send size={15} /> Enviar por WhatsApp</button>
                  {:else if po.status !== 'recibida' && on('recibir')}
                    <button type="button" class="btn primary" onclick={() => startRecv(po)}><PackageCheck size={15} /> Recibir mercancía</button>
                  {/if}
                </div>
              </dl>
            </div>
          </article>
        {/if}
      </div>

    {:else if view === 'recibir'}
      {#if recv}
        {@const total = Object.keys(draftRecv).length}
        <article class="card recv">
          <header class="c-head">
            <div><h2>{sup(recv.supplier).name}</h2><p class="soft">{recv.id}. Cuenta lo que bajó del camión y compara el costo de la factura.</p></div>
            <span class="progress"><span class="num">{checkedN} de {total} revisados</span><i><b style="width:{total ? (checkedN / total) * 100 : 0}%"></b></i></span>
          </header>
          {#each recv.lines.filter((l) => draftRecv[l.sku]) as l (l.sku)}
            {@const p = bySku(l.sku)}
            {@const d = draftRecv[l.sku]}
            {@const up = costUp(l.sku)}
            <div class="rl" class:checked={d.checked}>
              <label class="tick"><input type="checkbox" bind:checked={d.checked} /><span><Check size={14} /></span><span class="sr-only">Revisado</span></label>
              {@render thumb(p, 40)}
              <span class="rl-n"><strong>{p.name}</strong><small class="soft">Pedido {l.qty - l.got} {u(p, l.qty - l.got)}</small></span>
              <label class="f">Llegó
                <span class="step boxed">
                  <button type="button" class="ico" onclick={() => (d.got = Math.max(0, d.got - 1))} aria-label="Uno menos"><Minus size={14} /></button>
                  <input class="num" type="number" min="0" max={l.qty - l.got} bind:value={d.got} />
                  <button type="button" class="ico" onclick={() => (d.got = Math.min(l.qty - l.got, d.got + 1))} aria-label="Uno más"><Plus size={14} /></button>
                </span>
              </label>
              <label class="f">Dañado<input class="num box sm" type="number" min="0" max={d.got} bind:value={d.damaged} /></label>
              <label class="f">Costo factura<input class="num box" bind:value={d.cost} inputmode="decimal" /></label>
              {#if d.got < l.qty - l.got || up}
                <div class="flags">
                  {#if d.got < l.qty - l.got}<span class="flag"><Clock size={13} /> Faltan {l.qty - l.got - d.got}; quedan pendientes</span>{/if}
                  {#if up}
                    <span class="flag hot"><AlertTriangle size={13} /> El costo subió {up}%</span>
                    {#if on('precio')}<label class="chk"><input type="checkbox" bind:checked={updatePrice[l.sku]} /> Subir el precio de {m(p.price)} a <b>{m(newPrice(p, toCents(d.cost)))}</b> para conservar el margen</label>{/if}
                  {/if}
                </div>
              {/if}
            </div>
          {/each}
          <footer class="c-foot"><button type="button" class="btn ghost" onclick={() => (recvId = null)}>Cancelar</button><button type="button" class="btn primary" onclick={confirmRecv}><Check size={15} /> Dar entrada al inventario</button></footer>
        </article>
      {:else}
        <div class="cards">
          {#each arriving as o (o.id)}
            <article class="card pick">
              <span class="pill st-{o.status}">{o.status === 'parcial' ? 'Entrega parcial' : `Llega ${o.eta}`}</span>
              <h2>{sup(o.supplier).name}</h2>
              <p class="soft">{o.id}, {o.lines.reduce((s, l) => s + l.qty - l.got, 0)} piezas por recibir</p>
              <button type="button" class="btn primary" onclick={() => startRecv(o)}><PackageCheck size={15} /> Empezar a recibir</button>
            </article>
          {:else}<p class="empty">No hay mercancía por recibir.</p>{/each}
        </div>
      {/if}

    {:else if view === 'conteo'}
      <div class="count-head">
        <div class="tabs">{#each aisles as a (a)}<button type="button" class:on={aisle === a} aria-pressed={aisle === a} onclick={() => { aisle = a; counts = {}; compared = false; }}>{a}</button>{/each}</div>
        <span class="progress"><span class="num">{countedN} de {aisleItems.length} contados</span><i><b style="width:{(countedN / aisleItems.length) * 100}%"></b></i></span>
      </div>
      <article class="card">
        <p class="blind"><ScanLine size={15} /> Conteo a ciegas: escribe lo que hay en el anaquel sin ver lo que dice el sistema. Al terminar, compara.</p>
        {#each diffs as r (r.p.sku)}
          <div class="cl" class:off={compared && r.diff !== 0} class:match={compared && r.counted !== null && r.diff === 0}>
            {@render thumb(r.p)}
            <span class="rl-n"><strong>{r.p.name}</strong><small class="soft">{r.p.sku}, en {r.p.unit}</small></span>
            <input class="num box" type="number" min="0" inputmode="numeric" bind:value={counts[r.p.sku]} placeholder="Contado" aria-label="Contado de {r.p.name}" disabled={compared} />
            {#if compared}
              <span class="cmp num"><small class="soft">Sistema {r.sys}</small>{#if r.counted !== null}<b class:neg={r.diff < 0} class:pos={r.diff > 0}>{r.diff === 0 ? 'Cuadra' : `${r.diff > 0 ? '+' : ''}${r.diff}`}</b>{/if}</span>
            {/if}
          </div>
        {/each}
        <footer class="c-foot">
          {#if compared}
            <span class="dv num" class:neg={diffValue < 0}>Diferencia {diffValue < 0 ? '−' : ''}{m(Math.abs(diffValue))} a costo</span>
            <button type="button" class="btn ghost" onclick={() => (compared = false)}>Volver a contar</button>
            <button type="button" class="btn primary" onclick={applyCount}>Ajustar inventario</button>
          {:else}
            <button type="button" class="btn primary" onclick={() => (compared = true)} disabled={!countedN}>Comparar con el sistema</button>
          {/if}
        </footer>
      </article>

    {:else}
      <div class="cards">
        {#each suppliers as s (s.id)}
          {@const prods = products.filter((p) => p.supplier === s.id)}
          <article class="card sup">
            <header><span class="sup-av">{initialsOf(s.name)}</span><span><h2>{s.name}</h2><small class="soft">{s.contact}, {s.phone}</small></span></header>
            <div class="gauges">
              <div class="gauge" style="--p:{s.fill}"><span class="num">{s.fill}%</span><small>surte completo</small></div>
              <div class="gauge" style="--p:{s.onTime}"><span class="num">{s.onTime}%</span><small>llega a tiempo</small></div>
            </div>
            <dl class="facts">
              <div><dt>Entrega</dt><dd>{s.lead} {s.lead === 1 ? 'día' : 'días'}</dd></div>
              <div><dt>Condiciones</dt><dd>{s.terms}</dd></div>
              <div><dt>Saldo</dt><dd class="num" class:neg={s.balance > 0}>{m0(s.balance)}{#if s.due}<small class="soft due">Vence {s.due}</small>{/if}</dd></div>
              <div><dt>Productos</dt><dd>{prods.length}{#if prods.some(urgent)}<small class="hot-t">{prods.filter(urgent).length} por pedir</small>{/if}</dd></div>
            </dl>
          </article>
        {/each}
      </div>
    {/if}
    </div>
  </main>

  {#if open}
    {@const total = open.stock.Centro + open.stock.Norte}
    {@const ser = series(open)}
    <div class="scrim" role="presentation" onclick={() => (openSku = null)}></div>
    <div class="drawer" role="dialog" aria-modal="true" aria-labelledby="dr-t">
      <header class="dr-hero" style="--t:{cats[open.cat].tone}">
        <button type="button" class="ico light" onclick={() => (openSku = null)} aria-label="Cerrar"><X size={18} /></button>
        {@render thumb(open, 56)}
        <h2 id="dr-t">{open.name}</h2>
        <p>{open.sku}, {cats[open.cat].name}, {open.aisle}</p>
      </header>
      <div class="dr-body">
        <dl class="facts four">
          <div><dt>Existencia</dt><dd class="num">{total} <small>{u(open, total)}</small></dd></div>
          <div><dt>Vende al día</dt><dd class="num">{open.daily.toLocaleString('es-MX')}</dd></div>
          <div><dt>En camino</dt><dd class="num">{onOrder(open.sku)}</dd></div>
          <div><dt>Margen</dt><dd class="num">{marginPct(open.price, open.cost)}%</dd></div>
        </dl>
        <h3>Alcanza</h3>
        {@render cover(open)}
        <h3>Ventas de los últimos 30 días</h3>
        <svg class="bars" viewBox="0 0 300 80" preserveAspectRatio="none" aria-label="Ventas diarias">
          {#each ser as v, i (i)}<rect x={i * 10 + 1} y={80 - (v / Math.max(...ser, 1)) * 76} width="8" height={(v / Math.max(...ser, 1)) * 76} rx="2" class:last={i >= 23} />{/each}
        </svg>
        <p class="soft small">{ser.reduce((a, b) => a + b, 0)} {u(open, 2)} vendidas, {m0(ser.reduce((a, b) => a + b, 0) * open.price)} en venta.</p>
        {#if on('sucursales')}
          <h3>Por sucursal</h3>
          {#each branches as b (b)}
            <div class="br"><span>{b}</span><span class="track"><i style="width:{total ? (open.stock[b] / total) * 100 : 0}%"></i></span><b class="num">{open.stock[b]}</b></div>
          {/each}
          <div class="tr">
            <select bind:value={trFrom} aria-label="Desde">{#each branches as b (b)}<option>{b}</option>{/each}</select>
            <ArrowRightLeft size={15} />
            <span>{trFrom === 'Centro' ? 'Norte' : 'Centro'}</span>
            <input class="num" type="number" min="1" bind:value={trQty} placeholder="Cantidad" aria-label="Cantidad a traspasar" />
            <button type="button" class="btn ghost sm" onclick={transfer} disabled={!(Number(trQty) > 0)}>Traspasar</button>
          </div>
        {/if}
        <h3>Movimientos</h3>
        <ol class="feed tight">
          {#each moves.filter((x) => x.sku === open.sku) as mv, i (i)}
            <li><span><strong>{mv.kind}</strong><small class="soft">{mv.note}, {mv.branch}</small></span><span class="mv num" class:neg={mv.qty < 0} class:pos={mv.qty > 0}>{mv.qty > 0 ? '+' : ''}{mv.qty || '—'}</span><small class="soft">{mv.at}</small></li>
          {:else}<li class="soft">Sin movimientos recientes.</li>{/each}
        </ol>
        {#if !inDraft(open.sku)}<button type="button" class="btn primary wide" onclick={() => addToDraft(open)}>Pedir {suggest(open)} {u(open, suggest(open))} a {sup(open.supplier).name}</button>{/if}
      </div>
    </div>
  {/if}

  {#if toast}<div class="toast" class:bad={!toast.ok} role="status">{#if toast.ok}<CircleCheck size={16} />{:else}<AlertTriangle size={16} />{/if}{toast.text}</div>{/if}
</div>

<style>
  .inv {
    --ui: 'Geist', system-ui, sans-serif; --bad: #c2362f; --good: #1e8a5a; --warn: #b7791f;
    --card: var(--surface); --sunk: color-mix(in srgb, var(--ink) 4%, var(--paper));
    --shadow: 0 1px 2px color-mix(in srgb, var(--ink) 7%, transparent), 0 10px 30px -18px color-mix(in srgb, var(--ink) 30%, transparent);
    position: fixed; inset: 0; display: grid; grid-template-columns: 248px minmax(0, 1fr); background: var(--paper); color: var(--ink);
    font: 400 0.9rem/1.45 var(--ui); overflow: hidden; -webkit-font-smoothing: antialiased;
  }
  .inv :global(*) { box-sizing: border-box; }
  .num { font-variant-numeric: tabular-nums; }
  .soft { color: var(--muted); }
  .small { font-size: 0.82rem; }
  .neg { color: var(--bad) !important; }
  .pos { color: var(--good); }
  .r { text-align: right !important; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }
  button, input, select { font: inherit; color: inherit; }
  input, select { padding: 0; box-shadow: none !important; }
  button { cursor: pointer; }
  button:disabled { opacity: 0.4; cursor: not-allowed; }
  :is(button, input, select):focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
  h1, h2, .k-v, .donut strong, .gauge span, .dr-hero h2 { font-family: var(--font); letter-spacing: -0.015em; }
  h1 { margin: 0; font-size: 1.35rem; font-weight: 600; }
  h2 { margin: 0; font-size: 1.05rem; font-weight: 600; }
  h3 { margin: 1.4rem 0 0.6rem; font-size: 0.78rem; font-weight: 600; color: var(--muted); }

  .ico { width: 32px; height: 32px; flex: none; display: grid; place-items: center; border: 0; border-radius: 8px; background: none; color: var(--muted); }
  .ico:hover:not(:disabled) { background: var(--sunk); color: var(--ink); }
  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 0.4rem; min-height: 36px; padding: 0 0.9rem; border: 1px solid var(--line); border-radius: 8px; background: var(--card); font-weight: 500; white-space: nowrap; transition: border-color 140ms, transform 140ms, box-shadow 140ms; }
  .btn.primary { border-color: var(--accent); background: var(--btn-bg); color: var(--btn-fg); box-shadow: 0 1px 0 color-mix(in srgb, #fff 25%, transparent) inset, 0 4px 12px -6px color-mix(in srgb, var(--accent) 80%, transparent); }
  .btn.primary:hover:not(:disabled) { transform: translateY(-1px); }
  .btn.ghost:hover:not(:disabled) { border-color: color-mix(in srgb, var(--ink) 28%, transparent); }
  .btn.sm { min-height: 30px; padding: 0 0.7rem; font-size: 0.82rem; }
  .btn.wide { width: 100%; margin-top: 1.4rem; min-height: 42px; }
  .pill { display: inline-flex; align-items: center; padding: 0.12rem 0.55rem; border-radius: 99px; font-size: 0.74rem; font-weight: 600; background: var(--sunk); color: var(--muted); white-space: nowrap; }
  .st-borrador { background: color-mix(in srgb, var(--accent) 13%, var(--card)); color: var(--accent); }
  .st-enviada { background: color-mix(in srgb, #3b6fd8 12%, var(--card)); color: #3b6fd8; }
  .st-parcial { background: color-mix(in srgb, var(--warn) 14%, var(--card)); color: var(--warn); }
  .st-recibida { background: color-mix(in srgb, var(--good) 12%, var(--card)); color: var(--good); }
  .thumb { width: var(--s); height: var(--s); flex: none; display: grid; place-items: center; border-radius: calc(var(--s) * 0.28); background: linear-gradient(145deg, color-mix(in srgb, var(--t) 22%, var(--card)), color-mix(in srgb, var(--t) 8%, var(--card))); color: var(--t); box-shadow: inset 0 0 0 1px color-mix(in srgb, var(--t) 22%, transparent); }

  /* ——— Lateral ——— */
  .side { display: flex; flex-direction: column; gap: 1.1rem; padding: 0.9rem 0.8rem; border-right: 1px solid var(--line); background: var(--card); overflow-y: auto; }
  .ws { display: flex; align-items: center; gap: 0.55rem; }
  .ws-logo { width: 34px; height: 34px; flex: none; display: grid; place-items: center; border-radius: 9px; background: var(--ink); color: var(--paper); font: 600 0.8rem var(--font); object-fit: contain; }
  .ws-t { display: flex; flex-direction: column; min-width: 0; }
  .ws-t strong { font: 600 0.98rem/1.2 var(--font); }
  .ws-t small { color: var(--muted); font-size: 0.76rem; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .branch { display: grid; grid-template-columns: repeat(3, 1fr); padding: 3px; border-radius: 9px; background: var(--sunk); }
  .branch button { min-height: 28px; border: 0; border-radius: 6px; background: none; color: var(--muted); font-size: 0.8rem; font-weight: 500; }
  .branch button.on { background: var(--card); color: var(--ink); box-shadow: 0 1px 2px color-mix(in srgb, var(--ink) 15%, transparent); }
  .side nav { display: grid; gap: 1px; }
  .side nav button { display: flex; align-items: center; gap: 0.65rem; height: 36px; padding: 0 0.65rem; border: 0; border-radius: 8px; background: none; color: var(--muted); font-weight: 500; text-align: left; }
  .side nav button:hover { background: var(--sunk); color: var(--ink); }
  .side nav button.on { background: var(--sunk); color: var(--ink); box-shadow: inset 2px 0 0 var(--accent); }
  .side nav i { margin-left: auto; min-width: 20px; padding: 0 0.35rem; border-radius: 99px; background: var(--sunk); color: var(--ink); font: 600 0.72rem/1.25rem var(--ui); font-style: normal; text-align: center; }
  .side nav i.hot { background: var(--accent); color: var(--accent-ink); }
  .side-card { margin-top: auto; display: flex; flex-direction: column; justify-content: flex-end; min-height: 120px; padding: 0.8rem 0.9rem; border-radius: 12px; background-size: cover; background-position: center; color: #fff; }
  .side-card small { opacity: 0.8; font-size: 0.76rem; }
  .me { display: flex; align-items: center; gap: 0.6rem; padding: 0.2rem 0.2rem 3.4rem; font-size: 0.84rem; }
  .me > span:last-child { display: flex; flex-direction: column; }
  .me small { color: var(--muted); }
  .me-av { width: 30px; height: 30px; display: grid; place-items: center; border-radius: 50%; background: color-mix(in srgb, var(--accent) 16%, var(--card)); color: var(--accent); font-size: 0.7rem; font-weight: 700; }

  /* ——— Principal ——— */
  .main { display: flex; flex-direction: column; min-width: 0; min-height: 0; }
  .top { display: flex; align-items: center; gap: 1rem; padding: 0.85rem 1.8rem; border-bottom: 1px solid var(--line); background: color-mix(in srgb, var(--card) 70%, var(--paper)); }
  .search { margin-left: auto; display: flex; align-items: center; gap: 0.5rem; height: 34px; padding: 0 0.6rem 0 0.75rem; border: 1px solid var(--line); border-radius: 8px; background: var(--card); color: var(--muted); }
  .search input { width: 220px; border: 0; outline: none; background: none; color: var(--ink); }
  .search kbd { padding: 0 0.35rem; border: 1px solid var(--line); border-radius: 4px; font: 500 0.72rem var(--ui); color: var(--muted); }
  .content { flex: 1; overflow-y: auto; padding: 1.5rem 1.8rem 5rem; }
  .card { border: 1px solid var(--line); border-radius: 14px; background: var(--card); box-shadow: var(--shadow); }
  .c-head { display: flex; align-items: flex-start; justify-content: space-between; gap: 1rem; padding: 1.1rem 1.2rem 0.8rem; }
  .c-head p { margin: 0.2rem 0 0; font-size: 0.84rem; }
  .c-foot { display: flex; flex-wrap: wrap; align-items: center; justify-content: flex-end; gap: 0.6rem; padding: 0.8rem 1.2rem; border-top: 1px solid var(--line); background: color-mix(in srgb, var(--sunk) 55%, var(--card)); border-radius: 0 0 14px 14px; }
  .c-foot > span:first-child { margin-right: auto; font-weight: 500; }
  .empty { padding: 1.4rem 1.2rem; color: var(--muted); text-align: center; }

  .kpis { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 1rem; margin-bottom: 1rem; }
  .kpi { position: relative; display: flex; flex-direction: column; gap: 0.25rem; min-height: 150px; padding: 1rem 1.1rem 0; overflow: hidden; border: 1px solid var(--line); border-radius: 14px; background: var(--card); box-shadow: var(--shadow); }
  .k-l { color: var(--muted); font-size: 0.8rem; font-weight: 500; }
  .k-v { font-size: 1.75rem; font-weight: 600; line-height: 1.15; }
  .k-v small { font-size: 0.95rem; color: var(--muted); font-weight: 500; }
  .delta { display: inline-flex; align-items: center; gap: 0.3rem; font-size: 0.76rem; font-weight: 600; }
  .delta.up { color: var(--good); } .delta.down { color: var(--good); } .delta.warn { color: var(--warn); }
  .kpi svg { width: calc(100% + 2.2rem); height: 44px; margin: auto -1.1rem 0; display: block; }
  .kpi .area { fill: color-mix(in srgb, var(--accent) 10%, transparent); }
  .kpi .line { fill: none; stroke: var(--accent); stroke-width: 1.4; vector-effect: non-scaling-stroke; }
  .k-foot { margin: auto -1.1rem 0; padding: 0.6rem 1.1rem; border-top: 1px solid var(--line); color: var(--muted); font-size: 0.78rem; }

  .row2 { display: grid; grid-template-columns: minmax(0, 1.7fr) minmax(0, 1fr); gap: 1rem; margin-bottom: 1rem; align-items: start; }
  .row2.even { grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); }
  .r-row { display: grid; grid-template-columns: auto minmax(0, 1fr) minmax(170px, 230px) 110px; align-items: center; gap: 0.9rem; padding: 0.75rem 1.2rem; border-top: 1px solid var(--line); }
  .r-name { display: flex; flex-direction: column; min-width: 0; }
  .r-name strong { font-weight: 500; }
  .r-name small { font-size: 0.78rem; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .r-row .btn, .r-row .in { justify-self: end; }
  .in { display: inline-flex; align-items: center; gap: 0.3rem; color: var(--good); font-size: 0.82rem; font-weight: 600; }

  .cov { display: inline-flex; align-items: center; gap: 0.55rem; width: 100%; min-width: 150px; }
  .cov-bar { position: relative; flex: 1; height: 8px; border-radius: 4px; background: var(--sunk); box-shadow: inset 0 0 0 1px color-mix(in srgb, var(--ink) 5%, transparent); }
  .cov-bar i { position: absolute; inset: 0 auto 0 0; border-radius: 4px; background: color-mix(in srgb, var(--ink) 55%, var(--card)); }
  .cov.short .cov-bar i { background: var(--accent); }
  .cov-bar b { position: absolute; top: -4px; bottom: -4px; width: 2px; margin-left: -1px; border-radius: 1px; background: var(--ink); }
  .cov .num { width: 2.8rem; text-align: right; font-size: 0.8rem; font-weight: 600; color: var(--muted); }
  .cov.short .num { color: var(--accent); }

  .mix { padding: 1.1rem 1.2rem 1.3rem; }
  .donut-wrap { display: flex; align-items: center; gap: 1.4rem; margin-top: 1rem; }
  .donut { position: relative; width: 150px; height: 150px; flex: none; border-radius: 50%; }
  .donut::before { content: ''; position: absolute; inset: 20px; border-radius: 50%; background: var(--card); }
  .donut span { position: absolute; inset: 0; display: grid; place-content: center; text-align: center; }
  .donut strong { font-size: 1.05rem; }
  .donut small { color: var(--muted); font-size: 0.74rem; }
  .legend { flex: 1; margin: 0; padding: 0; list-style: none; display: grid; gap: 0.5rem; }
  .legend li { display: grid; grid-template-columns: 10px minmax(0, 1fr) auto; align-items: center; gap: 0.55rem; font-size: 0.84rem; }
  .legend i { width: 10px; height: 10px; border-radius: 3px; }

  .arr { display: grid; grid-template-columns: 64px minmax(0, 1fr) auto; align-items: center; gap: 0.9rem; padding: 0.75rem 1.2rem; border-top: 1px solid var(--line); }
  .day-chip { display: grid; place-items: center; min-height: 40px; border-radius: 10px; background: var(--sunk); font-weight: 600; text-transform: capitalize; text-align: center; line-height: 1.1; }
  .arr-t { display: flex; flex-direction: column; min-width: 0; }
  .arr-t strong { font-weight: 500; }
  .arr-t small { font-size: 0.78rem; }
  .feed { margin: 0; padding: 0 0 0.4rem; list-style: none; }
  .feed li { display: grid; grid-template-columns: auto minmax(0, 1fr) auto 2.6rem; align-items: center; gap: 0.75rem; padding: 0.6rem 1.2rem; border-top: 1px solid var(--line); }
  .feed li > span:nth-child(2) { display: flex; flex-direction: column; min-width: 0; }
  .feed strong { font-weight: 500; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .feed small { font-size: 0.76rem; }
  .feed .mv { font-weight: 600; text-align: right; }
  .feed.tight li { grid-template-columns: minmax(0, 1fr) auto 2.6rem; padding: 0.55rem 0; }

  .filters { display: flex; flex-wrap: wrap; align-items: center; gap: 0.4rem; margin-bottom: 1rem; }
  .filters button { display: inline-flex; align-items: center; gap: 0.4rem; min-height: 32px; padding: 0 0.75rem; border: 1px solid var(--line); border-radius: 99px; background: var(--card); color: var(--muted); font-weight: 500; font-size: 0.84rem; }
  .filters button.on { border-color: var(--ink); background: var(--ink); color: var(--paper); }
  .filters button.hot:not(.on) b { color: var(--accent); }
  .filters b { font-weight: 600; }
  .filters i { width: 8px; height: 8px; border-radius: 50%; }
  .sep { width: 1px; height: 20px; margin: 0 0.3rem; background: var(--line); }
  .table { overflow-x: auto; }
  .table table, .lines { width: 100%; border-collapse: collapse; }
  .table th, .lines th { padding: 0.7rem 1rem; text-align: left; font-size: 0.75rem; font-weight: 500; color: var(--muted); border-bottom: 1px solid var(--line); white-space: nowrap; background: color-mix(in srgb, var(--sunk) 50%, var(--card)); }
  .table th:first-child { border-radius: 14px 0 0 0; }
  .table th:last-child { border-radius: 0 14px 0 0; }
  .table td, .lines td { padding: 0.65rem 1rem; border-bottom: 1px solid var(--line); white-space: nowrap; vertical-align: middle; }
  .table tbody tr:last-child td { border-bottom: 0; }
  .table tbody tr { cursor: pointer; transition: background 120ms; }
  .table tbody tr:hover, .table tr.sel { background: color-mix(in srgb, var(--accent) 5%, var(--card)); }
  .p-cell { display: flex; align-items: center; gap: 0.7rem; padding: 0; border: 0; background: none; text-align: left; }
  .p-cell > span:last-child { display: flex; flex-direction: column; }
  .p-cell strong { font-weight: 500; }
  .p-cell small { font-size: 0.76rem; }
  .stk b { font-weight: 600; }
  .split { display: block; width: 72px; height: 4px; margin-top: 0.3rem; border-radius: 2px; background: color-mix(in srgb, #3b6fd8 35%, var(--card)); overflow: hidden; }
  .split i { display: block; height: 100%; background: var(--ink); }
  .mg { padding: 0.1rem 0.45rem; border-radius: 6px; background: color-mix(in srgb, var(--good) 10%, var(--card)); color: var(--good); font-weight: 600; font-size: 0.8rem; }
  .mg.low { background: color-mix(in srgb, var(--bad) 10%, var(--card)); color: var(--bad); }
  .mini { width: 96px; height: 24px; display: block; }
  .mini path { fill: none; stroke: color-mix(in srgb, var(--ink) 55%, var(--card)); stroke-width: 1.3; vector-effect: non-scaling-stroke; }

  .po-grid { display: grid; grid-template-columns: 300px minmax(0, 1fr); gap: 1rem; align-items: start; }
  .po-list { margin: 0; padding: 0; list-style: none; display: grid; gap: 0.5rem; }
  .po-list button { width: 100%; display: grid; gap: 0.35rem; padding: 0.85rem 0.95rem; border: 1px solid var(--line); border-radius: 12px; background: var(--card); text-align: left; transition: border-color 140ms, box-shadow 140ms; }
  .po-list button:hover { border-color: color-mix(in srgb, var(--ink) 25%, transparent); }
  .po-list button.on { border-color: var(--accent); box-shadow: 0 0 0 3px color-mix(in srgb, var(--accent) 15%, transparent); }
  .po-l1, .po-l2 { display: flex; justify-content: space-between; align-items: center; gap: 0.6rem; }
  .po-l1 strong { font-weight: 600; }
  .po-l2 { font-size: 0.8rem; }
  .po { overflow: hidden; }
  .po-h { display: flex; align-items: center; gap: 0.8rem; padding: 1.1rem 1.2rem; }
  .po-h > span:last-child { display: flex; flex-direction: column; }
  .po-h small { font-size: 0.8rem; }
  .sup-av { width: 42px; height: 42px; flex: none; display: grid; place-items: center; border-radius: 11px; background: var(--ink); color: var(--paper); font: 600 0.85rem var(--font); }
  .stepper { display: grid; grid-template-columns: repeat(4, 1fr); margin: 0; padding: 0 1.2rem 1.1rem; list-style: none; counter-reset: s; }
  .stepper li { position: relative; display: flex; flex-direction: column; gap: 0.4rem; font-size: 0.76rem; color: var(--muted); }
  .stepper li::before { content: ''; position: absolute; top: 11px; left: 24px; right: 0; height: 2px; background: var(--line); }
  .stepper li:last-child::before { display: none; }
  .stepper li.done::before { background: var(--accent); }
  .stepper li span { position: relative; z-index: 1; width: 24px; height: 24px; display: grid; place-items: center; border-radius: 50%; background: var(--sunk); color: var(--muted); font-size: 0.72rem; font-weight: 600; box-shadow: 0 0 0 3px var(--card); }
  .stepper li.done span { background: var(--accent); color: var(--accent-ink); }
  .stepper li.cur { color: var(--ink); font-weight: 600; }
  .lines td:first-child, .lines th:first-child { padding-left: 1.2rem; }
  .lines td:last-child, .lines th:last-child { padding-right: 1.2rem; }
  .ok-t { color: var(--good); font-weight: 600; }
  .step { display: inline-flex; align-items: center; gap: 0.15rem; }
  .step b { min-width: 2.4rem; text-align: center; font-weight: 600; }
  .step.boxed { border: 1px solid var(--line); border-radius: 8px; background: var(--card); }
  .step.boxed input { width: 48px; height: 32px; border: 0; outline: none; background: none; text-align: center; }
  .po-foot { display: flex; flex-wrap: wrap; align-items: flex-end; justify-content: space-between; gap: 1.4rem; padding: 1.1rem 1.2rem 1.2rem; }
  .wa-prev { flex: 1 1 280px; max-width: 380px; padding: 0.8rem; border-radius: 12px; background: color-mix(in srgb, #25d366 8%, var(--sunk)); }
  .wa-h { display: flex; align-items: center; gap: 0.35rem; margin-bottom: 0.5rem; color: #128c4a; font-size: 0.78rem; font-weight: 600; }
  .bubble { position: relative; padding: 0.55rem 0.7rem 1.1rem; border-radius: 10px 10px 10px 2px; background: var(--card); box-shadow: 0 1px 1px color-mix(in srgb, var(--ink) 10%, transparent); font-size: 0.82rem; }
  .bubble p { margin: 0 0 0.15rem; }
  .bubble small { position: absolute; right: 0.6rem; bottom: 0.25rem; color: var(--muted); font-size: 0.68rem; }
  .tot { margin: 0 0 0 auto; min-width: 260px; }
  .tot div { display: flex; justify-content: space-between; padding: 0.2rem 0; }
  .tot dt { color: var(--muted); }
  .tot dd { margin: 0; }
  .tot .big { margin-top: 0.3rem; padding-top: 0.6rem; border-top: 1px solid var(--line); font-size: 1.2rem; font-weight: 600; }
  .tot .big dt { color: var(--ink); }
  .tot .acts { justify-content: flex-end; gap: 0.5rem; margin-top: 0.9rem; }

  .progress { display: grid; gap: 0.35rem; min-width: 170px; font-size: 0.78rem; color: var(--muted); text-align: right; }
  .progress i { display: block; height: 6px; border-radius: 3px; background: var(--sunk); overflow: hidden; }
  .progress b { display: block; height: 100%; border-radius: 3px; background: var(--good); transition: width 200ms; }
  .rl, .cl { display: grid; grid-template-columns: auto auto minmax(0, 1fr) auto auto auto; align-items: center; gap: 0.9rem; padding: 0.85rem 1.2rem; border-top: 1px solid var(--line); transition: background 140ms; }
  .rl.checked { background: color-mix(in srgb, var(--good) 5%, var(--card)); }
  .rl-n { display: flex; flex-direction: column; min-width: 0; }
  .rl-n strong { font-weight: 500; }
  .rl-n small { font-size: 0.78rem; }
  .tick { position: relative; display: grid; place-items: center; cursor: pointer; }
  .tick input { position: absolute; opacity: 0; width: 22px; height: 22px; margin: 0; cursor: pointer; }
  .tick span:first-of-type { width: 22px; height: 22px; display: grid; place-items: center; border: 1.5px solid var(--line); border-radius: 7px; color: transparent; transition: all 140ms; }
  .tick input:checked + span { border-color: var(--good); background: var(--good); color: #fff; }
  .tick input:focus-visible + span { outline: 2px solid var(--accent); outline-offset: 2px; }
  .f { display: flex; flex-direction: column; gap: 0.25rem; font-size: 0.72rem; font-weight: 500; color: var(--muted); }
  .box { height: 34px; width: 108px; padding: 0 0.6rem; border: 1px solid var(--line); border-radius: 8px; background: var(--card); color: var(--ink); text-align: right; }
  .box.sm { width: 64px; }
  .flags { grid-column: 3 / -1; display: flex; flex-wrap: wrap; align-items: center; gap: 0.5rem 0.9rem; }
  .flag { display: inline-flex; align-items: center; gap: 0.3rem; padding: 0.2rem 0.55rem; border-radius: 6px; background: var(--sunk); color: var(--muted); font-size: 0.78rem; font-weight: 500; }
  .flag.hot { background: color-mix(in srgb, var(--accent) 12%, var(--card)); color: var(--accent); }
  .chk { display: inline-flex; align-items: center; gap: 0.4rem; font-size: 0.82rem; }
  .chk input { width: 16px; height: 16px; accent-color: var(--accent); }
  .cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(290px, 1fr)); gap: 1rem; }
  .pick { display: flex; flex-direction: column; align-items: flex-start; gap: 0.4rem; padding: 1.2rem; }
  .pick h2 { margin-top: 0.4rem; font-size: 1.2rem; }
  .pick p { margin: 0 0 0.8rem; }

  .count-head { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 1rem; margin-bottom: 1rem; }
  .tabs { display: flex; flex-wrap: wrap; gap: 2px; padding: 3px; border-radius: 10px; background: var(--sunk); }
  .tabs button { min-height: 32px; padding: 0 0.85rem; border: 0; border-radius: 7px; background: none; color: var(--muted); font-weight: 500; font-size: 0.85rem; }
  .tabs button.on { background: var(--card); color: var(--ink); box-shadow: 0 1px 2px color-mix(in srgb, var(--ink) 15%, transparent); }
  .blind { display: flex; align-items: center; gap: 0.5rem; margin: 0; padding: 0.9rem 1.2rem; color: var(--muted); font-size: 0.84rem; }
  .cl { grid-template-columns: auto minmax(0, 1fr) auto 150px; }
  .cl.off { background: color-mix(in srgb, var(--accent) 6%, var(--card)); }
  .cl.match { background: color-mix(in srgb, var(--good) 5%, var(--card)); }
  .cmp { display: flex; justify-content: space-between; gap: 0.6rem; }
  .cmp b { font-weight: 600; color: var(--good); }
  .dv { margin-right: auto; font-weight: 600; font-size: 1rem; }

  .sup { padding: 1.2rem; }
  .sup header { display: flex; align-items: center; gap: 0.8rem; }
  .sup header > span:last-child { display: flex; flex-direction: column; min-width: 0; }
  .sup header small { font-size: 0.78rem; }
  .gauges { display: grid; grid-template-columns: 1fr 1fr; gap: 0.8rem; margin: 1.2rem 0; }
  .gauge { --p: 0; position: relative; display: grid; place-content: center; justify-items: center; padding: 0.9rem 0 1.1rem; border: 1px solid var(--line); border-radius: 12px; background: var(--card); overflow: hidden; }
  .gauge::before { content: ''; position: absolute; left: 12px; right: 12px; bottom: 10px; height: 4px; border-radius: 2px; background: linear-gradient(90deg, var(--good) calc(var(--p) * 1%), var(--sunk) 0); }
  .gauge span { font-size: 1.5rem; font-weight: 600; }
  .gauge small { color: var(--muted); font-size: 0.74rem; }
  .facts { display: grid; grid-template-columns: 1fr 1fr; gap: 0.8rem 1rem; margin: 0; }
  .facts dt { color: var(--muted); font-size: 0.74rem; }
  .facts dd { margin: 0.1rem 0 0; font-weight: 500; }
  .facts small { font-weight: 400; font-size: 0.74rem; }
  .hot-t { display: inline-block; margin-left: 0.4rem; padding: 0 0.45rem; border-radius: 99px; background: color-mix(in srgb, var(--accent) 12%, var(--card)); color: var(--accent); font-weight: 600 !important; }
  .due { display: block; }
  .facts.four { grid-template-columns: repeat(4, 1fr); padding: 0.9rem 0; border-bottom: 1px solid var(--line); }
  .facts.four dd { font: 600 1.15rem/1.2 var(--font); }
  .facts.four small { font-family: var(--ui); color: var(--muted); }

  .scrim { position: fixed; inset: 0; z-index: 30; background: color-mix(in srgb, var(--ink) 35%, transparent); backdrop-filter: blur(2px); animation: fade 160ms; }
  @keyframes fade { from { opacity: 0; } }
  .drawer { position: fixed; top: 0; right: 0; bottom: 0; z-index: 31; width: min(100%, 480px); overflow-y: auto; background: var(--card); box-shadow: -24px 0 60px -20px #0005; animation: slide 220ms cubic-bezier(.2, .8, .2, 1); }
  @keyframes slide { from { transform: translateX(40px); opacity: 0; } }
  .dr-hero { position: relative; padding: 1.4rem 1.5rem 1.3rem; background: linear-gradient(160deg, color-mix(in srgb, var(--t) 22%, var(--card)), var(--card) 75%); border-bottom: 1px solid var(--line); }
  .dr-hero .ico { position: absolute; top: 0.8rem; right: 0.8rem; }
  .dr-hero h2 { margin: 0.9rem 0 0.2rem; font-size: 1.35rem; }
  .dr-hero p { margin: 0; color: var(--muted); font-size: 0.82rem; }
  .dr-body { padding: 0.4rem 1.5rem 2rem; }
  .bars { width: 100%; height: 80px; display: block; }
  .bars rect { fill: color-mix(in srgb, var(--ink) 18%, var(--card)); }
  .bars rect.last { fill: var(--accent); }
  .br { display: grid; grid-template-columns: 60px minmax(0, 1fr) 40px; align-items: center; gap: 0.7rem; padding: 0.3rem 0; font-size: 0.86rem; }
  .br b { text-align: right; font-weight: 600; }
  .track { height: 6px; border-radius: 3px; background: var(--sunk); overflow: hidden; }
  .track i { display: block; height: 100%; border-radius: 3px; background: var(--ink); }
  .tr { display: flex; flex-wrap: wrap; align-items: center; gap: 0.45rem; margin-top: 0.7rem; padding: 0.6rem; border-radius: 10px; background: var(--sunk); color: var(--muted); font-size: 0.85rem; }
  .tr select, .tr input { height: 30px; padding: 0 0.5rem; border: 1px solid var(--line); border-radius: 7px; background: var(--card); color: var(--ink); }
  .tr input { width: 90px; }
  .tr span { color: var(--ink); font-weight: 500; }
  .toast { position: fixed; left: 50%; bottom: 1.4rem; transform: translateX(-50%); z-index: 60; display: inline-flex; align-items: center; gap: 0.5rem; max-width: min(92vw, 560px); padding: 0.7rem 1.1rem; border-radius: 10px; background: var(--ink); color: var(--paper); font-weight: 500; box-shadow: 0 16px 40px -12px #0006; animation: up 180ms ease-out; }
  .toast :global(svg) { color: #7fd6a4; flex: none; }
  .toast.bad :global(svg) { color: #ff9c8f; }
  @keyframes up { from { transform: translate(-50%, 8px); opacity: 0; } }

  @media (max-width: 1200px) {
    .kpis { grid-template-columns: repeat(2, minmax(0, 1fr)); }
    .row2, .row2.even { grid-template-columns: minmax(0, 1fr); }
  }
  @media (max-width: 900px) {
    .inv { grid-template-columns: minmax(0, 1fr); grid-template-rows: auto minmax(0, 1fr); }
    .side { flex-direction: row; flex-wrap: wrap; align-items: center; gap: 0.6rem; padding: 0.6rem 0.8rem; border-right: 0; border-bottom: 1px solid var(--line); overflow: visible; }
    .ws-t small, .side-card, .me { display: none; }
    .branch { width: 190px; }
    .side nav { display: flex; flex-basis: 100%; overflow-x: auto; }
    .side nav button { flex: none; }
    .top { padding: 0.7rem 0.9rem; }
    .search input { width: 120px; }
    .search kbd { display: none; }
    .content { padding: 1rem 0.9rem 5rem; }
    .po-grid { grid-template-columns: minmax(0, 1fr); }
    .r-row { grid-template-columns: auto minmax(0, 1fr) auto; }
    .r-row .cov { grid-column: 2 / -1; grid-row: 2; }
    .rl { grid-template-columns: auto auto minmax(0, 1fr); }
    .rl .f { grid-column: span 1; }
    .flags { grid-column: 1 / -1; }
    .cl { grid-template-columns: auto minmax(0, 1fr) 96px; }
    .cl .cmp { grid-column: 2 / -1; }
  }
  @media (max-width: 560px) {
    .kpis { grid-template-columns: minmax(0, 1fr); }
    .donut-wrap { flex-direction: column; align-items: stretch; }
    .donut { align-self: center; }
    .facts.four { grid-template-columns: 1fr 1fr; }
    .arr { grid-template-columns: 56px minmax(0, 1fr); }
    .arr .btn { grid-column: 2; justify-self: start; }
    .feed li { grid-template-columns: auto minmax(0, 1fr) auto; }
    .feed li > small { display: none; }
  }
  /* Con el panel del producto abierto, el botón flotante de Personalizar no tapa sus acciones. */
  .inv.modal :global(.studio-launcher) { display: none; }
  @media (prefers-reduced-motion: reduce) { .inv :global(*) { animation: none !important; transition: none !important; } }
</style>
