<script lang="ts">
  import {
    ArrowLeft, Search, ShoppingCart, Receipt, Wallet, Package, Plus, Minus, Trash2, X, Pause, Play,
    User, Banknote, CreditCard, ArrowRightLeft, Layers, Printer, Check, RotateCcw, Percent, AlertTriangle,
    ArrowDownToLine, ArrowUpFromLine,
  } from 'lucide-svelte';
  import { money } from '../lib/format';
  import { totals, change, quickCash, countCents, marginPct, toCents, lineCents, type Line } from '../lib/posCalc';

  // Plantilla "Punto de venta de mostrador": vender, cobrar, ticket, ventas del turno, caja y productos.
  // Productos, clientes y ventas son de ejemplo; nada sale del navegador.
  let { onBack }: { onBack: () => void } = $props();
  const m = (c: number) => money(c / 100);

  type Product = { code: string; name: string; cat: string; price: number; cost: number; stock: number; min: number; unit: 'pza' | 'kg' };
  let products = $state<Product[]>([
    { code: '7501055300846', name: 'Refresco de cola 600 ml', cat: 'Bebidas', price: 2200, cost: 1320, stock: 48, min: 24, unit: 'pza' },
    { code: '7501055310883', name: 'Agua natural 1.5 L', cat: 'Bebidas', price: 1800, cost: 950, stock: 36, min: 12, unit: 'pza' },
    { code: '7501000111206', name: 'Jugo de naranja 1 L', cat: 'Bebidas', price: 3400, cost: 2100, stock: 14, min: 10, unit: 'pza' },
    { code: '7501020565911', name: 'Leche entera 1 L', cat: 'Lácteos', price: 2900, cost: 2050, stock: 30, min: 18, unit: 'pza' },
    { code: '7501020540666', name: 'Yogur natural 900 g', cat: 'Lácteos', price: 4600, cost: 3000, stock: 9, min: 8, unit: 'pza' },
    { code: '2000000000015', name: 'Queso panela', cat: 'Lácteos', price: 15800, cost: 10400, stock: 6.5, min: 3, unit: 'kg' },
    { code: '7501000912345', name: 'Pan de caja grande', cat: 'Panadería', price: 4900, cost: 3300, stock: 18, min: 10, unit: 'pza' },
    { code: '2000000000022', name: 'Bolillo', cat: 'Panadería', price: 300, cost: 140, stock: 120, min: 40, unit: 'pza' },
    { code: '2000000000039', name: 'Tortilla de maíz', cat: 'Panadería', price: 2400, cost: 1500, stock: 22, min: 10, unit: 'kg' },
    { code: '2000000000046', name: 'Jitomate saladet', cat: 'Frutas y verduras', price: 3200, cost: 1900, stock: 15.5, min: 8, unit: 'kg' },
    { code: '2000000000053', name: 'Aguacate Hass', cat: 'Frutas y verduras', price: 7800, cost: 5200, stock: 7, min: 6, unit: 'kg' },
    { code: '2000000000060', name: 'Plátano', cat: 'Frutas y verduras', price: 2600, cost: 1400, stock: 12, min: 6, unit: 'kg' },
    { code: '7501008042953', name: 'Arroz 1 kg', cat: 'Abarrotes', price: 3200, cost: 2200, stock: 25, min: 12, unit: 'pza' },
    { code: '7501008042960', name: 'Frijol negro 1 kg', cat: 'Abarrotes', price: 4100, cost: 2900, stock: 3, min: 12, unit: 'pza' },
    { code: '7501052400123', name: 'Aceite vegetal 1 L', cat: 'Abarrotes', price: 4500, cost: 3200, stock: 16, min: 8, unit: 'pza' },
    { code: '7501059274533', name: 'Atún en agua 140 g', cat: 'Abarrotes', price: 2350, cost: 1500, stock: 40, min: 20, unit: 'pza' },
    { code: '7501030411130', name: 'Café soluble 120 g', cat: 'Abarrotes', price: 9800, cost: 6900, stock: 0, min: 6, unit: 'pza' },
    { code: '7501058611117', name: 'Detergente en polvo 1 kg', cat: 'Limpieza', price: 4300, cost: 2900, stock: 20, min: 8, unit: 'pza' },
    { code: '7501058619991', name: 'Papel higiénico 4 rollos', cat: 'Limpieza', price: 3800, cost: 2500, stock: 28, min: 12, unit: 'pza' },
    { code: '7501058612220', name: 'Cloro 1 L', cat: 'Limpieza', price: 2100, cost: 1200, stock: 11, min: 8, unit: 'pza' },
    { code: '7501011143201', name: 'Papas fritas 45 g', cat: 'Botanas', price: 1900, cost: 1150, stock: 54, min: 24, unit: 'pza' },
    { code: '7501011143218', name: 'Galletas de avena', cat: 'Botanas', price: 2800, cost: 1750, stock: 19, min: 12, unit: 'pza' },
    { code: '7501011143225', name: 'Chocolate de leche', cat: 'Botanas', price: 1700, cost: 950, stock: 33, min: 12, unit: 'pza' },
    { code: '7501011199887', name: 'Cacahuate japonés 100 g', cat: 'Botanas', price: 1500, cost: 850, stock: 5, min: 12, unit: 'pza' },
  ]);
  const cats = ['Todo', ...new Set(products.map((p) => p.cat))];
  const byCode = (code: string) => products.find((p) => p.code === code)!;

  type Customer = { id: string; name: string; rfc?: string; creditCents: number; owedCents: number };
  const customers = $state<Customer[]>([
    { id: 'pg', name: 'Público en general', creditCents: 0, owedCents: 0 },
    { id: 'c1', name: 'Doña Lupita Herrera', creditCents: 150000, owedCents: 42000 },
    { id: 'c2', name: 'Cocina Económica El Sabor', rfc: 'CES180512KJ4', creditCents: 500000, owedCents: 128500 },
    { id: 'c3', name: 'Martín Salgado', creditCents: 0, owedCents: 0 },
  ]);

  // ——— Venta en curso ———
  type CartLine = { code: string; qty: number; discountPct: number };
  let cart = $state<CartLine[]>([]);
  let globalPct = $state(0);
  let customerId = $state('pg');
  let selected = $state<string | null>(null);
  let query = $state('');
  let cat = $state('Todo');
  let notice = $state('');
  let searchEl: HTMLInputElement | undefined = $state();

  const customer = $derived(customers.find((c) => c.id === customerId)!);
  const lines = $derived<Line[]>(cart.map((l) => ({ priceCents: byCode(l.code).price, qty: l.qty, discountPct: l.discountPct })));
  const t = $derived(totals(lines, globalPct));
  const units = $derived(cart.reduce((s, l) => s + (byCode(l.code).unit === 'pza' ? l.qty : 1), 0));
  const shown = $derived(products.filter((p) => {
    const q = query.trim().toLowerCase();
    return (cat === 'Todo' || p.cat === cat) && (!q || p.name.toLowerCase().includes(q) || p.code.includes(q));
  }));

  function flash(text: string) { notice = text; setTimeout(() => { if (notice === text) notice = ''; }, 2600); }
  const inCart = (code: string) => cart.find((l) => l.code === code)?.qty ?? 0;

  function add(p: Product, qty = p.unit === 'kg' ? 0.5 : 1) {
    if (inCart(p.code) + qty > p.stock) { flash(`Sin existencia suficiente de ${p.name} (quedan ${p.stock} ${p.unit}).`); return; }
    const l = cart.find((x) => x.code === p.code);
    if (l) l.qty = round3(l.qty + qty); else cart.push({ code: p.code, qty, discountPct: 0 });
    selected = p.code;
  }
  const round3 = (n: number) => Math.round(n * 1000) / 1000;
  function step(l: CartLine, dir: 1 | -1) {
    const p = byCode(l.code);
    const s = p.unit === 'kg' ? 0.25 : 1;
    if (dir > 0 && l.qty + s > p.stock) { flash(`Solo hay ${p.stock} ${p.unit} de ${p.name}.`); return; }
    l.qty = round3(l.qty + dir * s);
    if (l.qty <= 0) remove(l.code);
  }
  function setQty(l: CartLine, v: string) {
    const p = byCode(l.code);
    const n = Number(v.replace(',', '.'));
    if (!Number.isFinite(n) || n <= 0) return;
    l.qty = round3(Math.min(n, p.stock));
  }
  function remove(code: string) { cart = cart.filter((l) => l.code !== code); if (selected === code) selected = null; }
  function clearSale() { cart = []; globalPct = 0; customerId = 'pg'; selected = null; }

  // Enter en el buscador: si es un código exacto (lector de barras) o hay un solo resultado, se agrega.
  function onSearchKey(e: KeyboardEvent) {
    if (e.key !== 'Enter') return;
    const q = query.trim();
    const exact = products.find((p) => p.code === q);
    const pick = exact ?? (shown.length === 1 ? shown[0] : null);
    if (pick) { if (pick.stock > 0) add(pick); else flash(`${pick.name} está agotado.`); query = ''; }
    else if (q) flash(`No encontré "${q}". Prueba con parte del nombre o el código.`);
  }
  function onKey(e: KeyboardEvent) {
    if (dialog) { if (e.key === 'Escape') dialog = null; return; }
    if (e.key === 'F2' || (e.key === '/' && document.activeElement?.tagName !== 'INPUT')) { e.preventDefault(); tab = 'vender'; searchEl?.focus(); }
    if (e.key === 'F12' && tab === 'vender' && cart.length) { e.preventDefault(); openPay(); }
  }

  // ——— Ventas en espera ———
  type Parked = { id: number; cart: CartLine[]; globalPct: number; customerId: string; at: string };
  let parked = $state<Parked[]>([]);
  let parkSeq = 1;
  function park() {
    if (!cart.length) return;
    parked.push({ id: parkSeq++, cart: cart.map((l) => ({ ...l })), globalPct, customerId, at: now() });
    clearSale();
    flash('Venta en espera. Retómala desde "En espera".');
  }
  function resume(p: Parked) {
    if (cart.length) park();
    cart = p.cart; globalPct = p.globalPct; customerId = p.customerId;
    parked = parked.filter((x) => x.id !== p.id);
    dialog = null;
  }
  const now = () => new Date().toLocaleTimeString('es-MX', { hour: '2-digit', minute: '2-digit' });

  // ——— Cobro ———
  type Method = 'efectivo' | 'tarjeta' | 'transferencia' | 'credito';
  const methodName: Record<Method, string> = { efectivo: 'Efectivo', tarjeta: 'Tarjeta', transferencia: 'Transferencia', credito: 'A crédito' };
  type Pay = { method: Method; cents: number; ref?: string };
  let dialog = $state<null | 'pagar' | 'espera' | 'cliente' | 'movimiento' | 'cancelar'>(null);
  let payMode = $state<Method | 'mixto'>('efectivo');
  let cashText = $state('');
  let mix = $state({ efectivo: '', tarjeta: '', transferencia: '' });
  let cardRef = $state('');
  let payError = $state('');

  const cashCents = $derived(toCents(cashText));
  const mixCents = $derived(toCents(mix.efectivo) + toCents(mix.tarjeta) + toCents(mix.transferencia));
  const creditLeft = $derived(customer.creditCents - customer.owedCents);
  const changeCents = $derived(payMode === 'efectivo' ? change(t.total, cashCents) : payMode === 'mixto' ? change(t.total, mixCents) : 0);

  function openPay() {
    if (!cart.length) return;
    payMode = 'efectivo'; cashText = ''; mix = { efectivo: '', tarjeta: '', transferencia: '' }; cardRef = ''; payError = '';
    dialog = 'pagar';
  }

  function payments(): Pay[] | string {
    if (payMode === 'efectivo') {
      if (cashCents < t.total) return `Faltan ${m(t.total - cashCents)}.`;
      return [{ method: 'efectivo', cents: t.total }];
    }
    if (payMode === 'tarjeta' || payMode === 'transferencia') return [{ method: payMode, cents: t.total, ref: cardRef.trim() || undefined }];
    if (payMode === 'credito') {
      if (customerId === 'pg') return 'Elige un cliente con crédito para vender a crédito.';
      if (t.total > creditLeft) return `El crédito disponible de ${customer.name} es ${m(Math.max(creditLeft, 0))}.`;
      return [{ method: 'credito', cents: t.total }];
    }
    const card = toCents(mix.tarjeta), tr = toCents(mix.transferencia), cash = toCents(mix.efectivo);
    if (card + tr > t.total) return 'Tarjeta y transferencia no pueden pasar del total; el cambio solo se da en efectivo.';
    if (mixCents < t.total) return `Faltan ${m(t.total - mixCents)}.`;
    const out: Pay[] = [];
    if (card) out.push({ method: 'tarjeta', cents: card });
    if (tr) out.push({ method: 'transferencia', cents: tr });
    if (cash) out.push({ method: 'efectivo', cents: t.total - card - tr });
    return out;
  }

  // ——— Ventas del turno ———
  type Sale = {
    folio: number; at: string; customer: string; items: { code: string; name: string; qty: number; unit: string; cents: number }[];
    totals: ReturnType<typeof totals>; pays: Pay[]; received: number; change: number; cancelled?: string;
  };
  const seed = (folio: number, at: string, items: [string, number][], method: Method, cust = 'Público en general'): Sale => {
    const ls = items.map(([code, qty]) => ({ code, qty }));
    const tt = totals(ls.map((l) => ({ priceCents: byCode(l.code).price, qty: l.qty })));
    return {
      folio, at, customer: cust, totals: tt, pays: [{ method, cents: tt.total }], received: tt.total, change: 0,
      items: ls.map((l) => ({ code: l.code, name: byCode(l.code).name, qty: l.qty, unit: byCode(l.code).unit, cents: lineCents({ priceCents: byCode(l.code).price, qty: l.qty }) })),
    };
  };
  let sales = $state<Sale[]>([
    seed(1201, '08:12', [['2000000000022', 10], ['7501020565911', 2]], 'efectivo'),
    seed(1202, '08:40', [['7501055300846', 4], ['7501011143201', 3]], 'tarjeta'),
    seed(1203, '09:05', [['2000000000039', 2], ['2000000000046', 1.5], ['2000000000053', 1]], 'efectivo'),
    seed(1204, '09:31', [['7501008042953', 5], ['7501052400123', 3], ['7501059274533', 12]], 'credito', 'Cocina Económica El Sabor'),
    seed(1205, '10:02', [['7501058611117', 1], ['7501058619991', 2]], 'transferencia'),
    seed(1206, '10:20', [['7501000912345', 1], ['7501020540666', 1]], 'efectivo'),
  ]);
  let lastSale = $state<Sale | null>(null);
  let folioSeq = 1207;
  let salesFilter = $state<'todas' | Method>('todas');
  let openFolio = $state<number | null>(null);
  let cancelReason = $state('');
  const visibleSales = $derived(sales.filter((s) => salesFilter === 'todas' || s.pays.some((p) => p.method === salesFilter)).slice().reverse());
  const openSale = $derived(sales.find((s) => s.folio === openFolio) ?? null);

  function confirmPay() {
    const pays = payments();
    if (typeof pays === 'string') { payError = pays; return; }
    const received = payMode === 'efectivo' ? cashCents : payMode === 'mixto' ? mixCents : t.total;
    const sale: Sale = {
      folio: folioSeq++, at: now(), customer: customer.name, totals: t, pays, received, change: Math.max(received - t.total, 0),
      items: cart.map((l) => {
        const p = byCode(l.code);
        return { code: l.code, name: p.name, qty: l.qty, unit: p.unit, cents: lineCents({ priceCents: p.price, qty: l.qty, discountPct: l.discountPct }) };
      }),
    };
    for (const l of cart) byCode(l.code).stock = round3(byCode(l.code).stock - l.qty);
    if (payMode === 'credito') customers.find((c) => c.id === customerId)!.owedCents += t.total;
    sales.push(sale);
    lastSale = sale;
    dialog = null;
    clearSale();
  }

  function cancelSale() {
    const s = openSale;
    if (!s || s.cancelled) return;
    if (!cancelReason.trim()) return;
    s.cancelled = cancelReason.trim();
    for (const it of s.items) byCode(it.code).stock = round3(byCode(it.code).stock + it.qty);
    cancelReason = '';
    dialog = null;
    flash(`Venta ${s.folio} cancelada; la mercancía regresó al inventario.`);
  }

  // ——— Caja ———
  type Move = { kind: 'entrada' | 'salida'; cents: number; reason: string; at: string };
  const openingCents = 100000;
  let moves = $state<Move[]>([{ kind: 'salida', cents: 35000, reason: 'Pago al repartidor de pan', at: '09:15' }]);
  let moveKind = $state<'entrada' | 'salida'>('salida');
  let moveAmount = $state('');
  let moveReason = $state('');
  const live = $derived(sales.filter((s) => !s.cancelled));
  const byMethod = $derived((['efectivo', 'tarjeta', 'transferencia', 'credito'] as Method[]).map((k) => ({
    k, cents: live.reduce((s, x) => s + x.pays.filter((p) => p.method === k).reduce((a, p) => a + p.cents, 0), 0),
  })));
  const soldCents = $derived(live.reduce((s, x) => s + x.totals.total, 0));
  const inCents = $derived(moves.filter((x) => x.kind === 'entrada').reduce((s, x) => s + x.cents, 0));
  const outCents = $derived(moves.filter((x) => x.kind === 'salida').reduce((s, x) => s + x.cents, 0));
  const expectedCash = $derived(openingCents + byMethod[0].cents + inCents - outCents);
  const dens = [100000, 50000, 20000, 10000, 5000, 2000, 1000, 500, 200, 100, 50];
  let counted = $state<Record<number, number>>({});
  const countedCents = $derived(countCents(counted));
  const diff = $derived(countedCents - expectedCash);
  let closed = $state<null | { at: string; diff: number }>(null);

  function saveMove() {
    const cents = toCents(moveAmount);
    if (!cents || !moveReason.trim()) return;
    if (moveKind === 'salida' && cents > expectedCash) { flash('No hay tanto efectivo en el cajón.'); return; }
    moves.push({ kind: moveKind, cents, reason: moveReason.trim(), at: now() });
    moveAmount = ''; moveReason = ''; dialog = null;
  }

  // ——— Productos ———
  let pQuery = $state('');
  let onlyLow = $state(false);
  const pShown = $derived(products.filter((p) => (!onlyLow || p.stock <= p.min) && (!pQuery.trim() || p.name.toLowerCase().includes(pQuery.trim().toLowerCase()) || p.code.includes(pQuery.trim()))));
  const lowCount = $derived(products.filter((p) => p.stock <= p.min).length);

  type Tab = 'vender' | 'ventas' | 'caja' | 'productos';
  let tab = $state<Tab>('vender');
  let cartOpen = $state(false); // celular: la cuenta se abre como panel
  const tabs: { id: Tab; label: string; icon: typeof Search }[] = [
    { id: 'vender', label: 'Vender', icon: ShoppingCart },
    { id: 'ventas', label: 'Ventas', icon: Receipt },
    { id: 'caja', label: 'Caja', icon: Wallet },
    { id: 'productos', label: 'Productos', icon: Package },
  ];
  const qtyText = (q: number, unit: string) => unit === 'kg' ? `${q.toLocaleString('es-MX', { maximumFractionDigits: 3 })} kg` : `${q}`;
  const methodIcon = { efectivo: Banknote, tarjeta: CreditCard, transferencia: ArrowRightLeft, credito: User, mixto: Layers };
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans:wght@400;500;600;700&family=IBM+Plex+Mono:wght@500;600&display=swap" />
</svelte:head>
<svelte:window onkeydown={onKey} />

<div class="pos">
  <nav class="rail" aria-label="Secciones">
    <button type="button" class="back" onclick={onBack} aria-label="Volver a plantillas"><ArrowLeft size={18} /></button>
    <span class="brand" aria-hidden="true">LE</span>
    {#each tabs as x (x.id)}
      <button type="button" class="tab" class:on={tab === x.id} aria-current={tab === x.id ? 'page' : undefined} onclick={() => (tab = x.id)}>
        <x.icon size={20} /><span>{x.label}</span>
        {#if x.id === 'productos' && lowCount}<i class="dot">{lowCount}</i>{/if}
      </button>
    {/each}
  </nav>

  <header class="top">
    <div>
      <strong>Abarrotes La Esquina</strong>
      <span>Caja 1 · Turno matutino · Rocío Vázquez</span>
    </div>
    <div class="top-r">
      <span class="pill" class:warn={closed}>{closed ? 'Corte cerrado' : 'Caja abierta'}</span>
      <span class="mono">{new Date().toLocaleDateString('es-MX', { weekday: 'short', day: 'numeric', month: 'short' })}</span>
    </div>
  </header>

  <main class="body">
    {#if tab === 'vender'}
      <section class="catalog" aria-label="Catálogo">
        <div class="find">
          <label class="search">
            <Search size={18} aria-hidden="true" />
            <span class="sr-only">Buscar producto o escanear código</span>
            <input bind:this={searchEl} bind:value={query} onkeydown={onSearchKey} placeholder="Escanea o busca un producto  (F2)" autocomplete="off" />
          </label>
          <button type="button" class="ghost" onclick={() => (dialog = 'espera')} disabled={!parked.length}>
            <Pause size={16} /> En espera {#if parked.length}<b>{parked.length}</b>{/if}
          </button>
        </div>
        <div class="chips" role="tablist" aria-label="Categorías">
          {#each cats as c (c)}
            <button type="button" role="tab" aria-selected={cat === c} class:on={cat === c} onclick={() => (cat = c)}>{c}</button>
          {/each}
        </div>
        <div class="grid">
          {#each shown as p (p.code)}
            <button type="button" class="item" class:out={p.stock <= 0} disabled={p.stock <= 0} onclick={() => add(p)}>
              <span class="i-cat">{p.cat}</span>
              <span class="i-name">{p.name}</span>
              <span class="i-foot">
                <strong>{m(p.price)}{#if p.unit === 'kg'}<small>/kg</small>{/if}</strong>
                <span class:low={p.stock <= p.min}>{p.stock <= 0 ? 'Agotado' : `${qtyText(p.stock, p.unit)}${p.unit === 'pza' ? ' pzas' : ''}`}</span>
              </span>
              {#if inCart(p.code)}<span class="badge">{qtyText(inCart(p.code), p.unit)}</span>{/if}
            </button>
          {:else}
            <p class="empty">Nada coincide con "{query}".</p>
          {/each}
        </div>
      </section>

      <aside class="ticket" class:open={cartOpen} aria-label="Cuenta actual">
        <div class="t-head">
          <button type="button" class="cust" onclick={() => (dialog = 'cliente')}>
            <User size={16} /><span>{customer.name}</span>
          </button>
          <button type="button" class="icon close-sheet" onclick={() => (cartOpen = false)} aria-label="Cerrar cuenta"><X size={18} /></button>
        </div>
        {#if cart.length}
          <ul class="lines">
            {#each cart as l (l.code)}
              {@const p = byCode(l.code)}
              <li class:sel={selected === l.code}>
                <button type="button" class="l-main" onclick={() => (selected = selected === l.code ? null : l.code)} aria-expanded={selected === l.code}>
                  <span class="l-name">{p.name}</span>
                  <span class="l-sub mono">{qtyText(l.qty, p.unit)} × {m(p.price)}{#if l.discountPct} · −{l.discountPct}%{/if}</span>
                  <strong class="mono">{m(lineCents({ priceCents: p.price, qty: l.qty, discountPct: l.discountPct }))}</strong>
                </button>
                {#if selected === l.code}
                  <div class="l-edit">
                    <div class="qty">
                      <button type="button" onclick={() => step(l, -1)} aria-label="Quitar uno"><Minus size={15} /></button>
                      <input value={l.qty} onchange={(e) => setQty(l, e.currentTarget.value)} inputmode="decimal" aria-label="Cantidad" />
                      <button type="button" onclick={() => step(l, 1)} aria-label="Agregar uno"><Plus size={15} /></button>
                    </div>
                    <label class="disc"><Percent size={14} /><span class="sr-only">Descuento de la línea</span>
                      <select bind:value={l.discountPct}>
                        {#each [0, 5, 10, 15, 20, 50] as d (d)}<option value={d}>{d ? `−${d}%` : 'Sin desc.'}</option>{/each}
                      </select>
                    </label>
                    <button type="button" class="icon danger" onclick={() => remove(l.code)} aria-label="Quitar {p.name}"><Trash2 size={16} /></button>
                  </div>
                {/if}
              </li>
            {/each}
          </ul>
        {:else}
          <div class="t-empty">
            <ShoppingCart size={28} />
            <p>Escanea un código o toca un producto para empezar.</p>
            <p class="hint mono">F2 buscar · F12 cobrar</p>
          </div>
        {/if}

        <div class="sum">
          <div class="row"><span>Artículos</span><span class="mono">{units.toLocaleString('es-MX', { maximumFractionDigits: 2 })}</span></div>
          <div class="row"><span>Subtotal sin IVA</span><span class="mono">{m(t.base)}</span></div>
          <div class="row"><span>IVA 16%</span><span class="mono">{m(t.iva)}</span></div>
          {#if t.discount}<div class="row save"><span>Ahorro</span><span class="mono">−{m(t.discount)}</span></div>{/if}
          <label class="row gdisc"><span>Descuento general</span>
            <select bind:value={globalPct} disabled={!cart.length}>
              {#each [0, 5, 10, 15] as d (d)}<option value={d}>{d ? `−${d}%` : 'Ninguno'}</option>{/each}
            </select>
          </label>
          <div class="total"><span>Total</span><strong class="mono">{m(t.total)}</strong></div>
          <div class="acts">
            <button type="button" class="ghost" onclick={park} disabled={!cart.length}><Pause size={16} /> Espera</button>
            <button type="button" class="ghost" onclick={clearSale} disabled={!cart.length}><X size={16} /> Vaciar</button>
            <button type="button" class="pay" onclick={openPay} disabled={!cart.length}>Cobrar <span class="mono">F12</span></button>
          </div>
        </div>
      </aside>
      <button type="button" class="cart-bar" onclick={() => (cartOpen = true)} disabled={!cart.length}>
        <ShoppingCart size={18} /> Ver cuenta ({cart.length}) <strong class="mono">{m(t.total)}</strong>
      </button>

    {:else if tab === 'ventas'}
      <section class="page">
        <div class="p-head">
          <div><h1>Ventas del turno</h1><p>{live.length} ventas · {m(soldCents)} vendido</p></div>
          <div class="seg" role="radiogroup" aria-label="Filtrar por forma de pago">
            {#each ['todas', 'efectivo', 'tarjeta', 'transferencia', 'credito'] as f (f)}
              <button type="button" role="radio" aria-checked={salesFilter === f} class:on={salesFilter === f} onclick={() => (salesFilter = f as typeof salesFilter)}>{f === 'todas' ? 'Todas' : methodName[f as Method]}</button>
            {/each}
          </div>
        </div>
        <div class="split">
          <table class="tbl">
            <thead><tr><th>Folio</th><th>Hora</th><th>Cliente</th><th>Pago</th><th class="r">Total</th></tr></thead>
            <tbody>
              {#each visibleSales as s (s.folio)}
                <tr class:sel={openFolio === s.folio} class:void={s.cancelled} onclick={() => (openFolio = s.folio)}>
                  <td class="mono"><button type="button" class="link" onclick={() => (openFolio = s.folio)}>{s.folio}</button></td>
                  <td class="mono">{s.at}</td>
                  <td>{s.customer}</td>
                  <td>{s.cancelled ? 'Cancelada' : s.pays.map((p) => methodName[p.method]).join(' + ')}</td>
                  <td class="r mono">{m(s.totals.total)}</td>
                </tr>
              {/each}
            </tbody>
          </table>
          <div class="detail">
            {#if openSale}
              {@render receipt(openSale)}
              <div class="d-acts">
                <button type="button" class="ghost" onclick={() => { lastSale = openSale; }}><Printer size={16} /> Reimprimir</button>
                {#if !openSale.cancelled}
                  <button type="button" class="ghost danger" onclick={() => { cancelReason = ''; dialog = 'cancelar'; }}><RotateCcw size={16} /> Cancelar venta</button>
                {/if}
              </div>
            {:else}
              <p class="empty">Elige una venta para ver su ticket.</p>
            {/if}
          </div>
        </div>
      </section>

    {:else if tab === 'caja'}
      <section class="page">
        <div class="p-head">
          <div><h1>Caja y corte</h1><p>Fondo inicial {m(openingCents)} · abierta desde las 08:00</p></div>
          <button type="button" class="ghost" onclick={() => (dialog = 'movimiento')} disabled={!!closed}><Wallet size={16} /> Entrada o retiro</button>
        </div>
        <div class="kpis">
          {#each byMethod as b (b.k)}
            {@const Icon = methodIcon[b.k]}
            <div class="kpi"><span><Icon size={16} /> {methodName[b.k]}</span><strong class="mono">{m(b.cents)}</strong></div>
          {/each}
        </div>
        <div class="cols">
          <div class="card">
            <h2>Efectivo esperado</h2>
            <dl class="calc">
              <div><dt>Fondo inicial</dt><dd class="mono">{m(openingCents)}</dd></div>
              <div><dt>Ventas en efectivo</dt><dd class="mono">+ {m(byMethod[0].cents)}</dd></div>
              <div><dt>Entradas</dt><dd class="mono">+ {m(inCents)}</dd></div>
              <div><dt>Retiros</dt><dd class="mono">− {m(outCents)}</dd></div>
              <div class="eq"><dt>Debe haber en el cajón</dt><dd class="mono">{m(expectedCash)}</dd></div>
            </dl>
            <h3>Movimientos</h3>
            <ul class="moves">
              {#each moves as mv, i (i)}
                <li>
                  {#if mv.kind === 'entrada'}<ArrowDownToLine size={15} />{:else}<ArrowUpFromLine size={15} />{/if}
                  <span>{mv.reason}<small class="mono">{mv.at}</small></span>
                  <strong class="mono" class:neg={mv.kind === 'salida'}>{mv.kind === 'salida' ? '−' : '+'}{m(mv.cents)}</strong>
                </li>
              {:else}
                <li class="empty">Sin movimientos.</li>
              {/each}
            </ul>
          </div>
          <div class="card">
            <h2>Conteo del cajón</h2>
            <div class="dens">
              {#each dens as d (d)}
                <label>
                  <span class="mono">{d >= 2000 ? 'Billete' : 'Moneda'} {m(d)}</span>
                  <input type="number" min="0" inputmode="numeric" value={counted[d] ?? ''} disabled={!!closed}
                    oninput={(e) => (counted[d] = Math.max(0, Math.floor(Number(e.currentTarget.value) || 0)))} />
                  <span class="mono sub">{m(d * (counted[d] ?? 0))}</span>
                </label>
              {/each}
            </div>
            <div class="verdict" class:ok={diff === 0} class:short={diff < 0} class:over={diff > 0}>
              <div><span>Contado</span><strong class="mono">{m(countedCents)}</strong></div>
              <div><span>{diff === 0 ? 'Cuadra' : diff < 0 ? 'Faltante' : 'Sobrante'}</span><strong class="mono">{m(Math.abs(diff))}</strong></div>
            </div>
            {#if closed}
              <p class="closed"><Check size={16} /> Corte cerrado a las {closed.at}{closed.diff ? ` con ${closed.diff < 0 ? 'faltante' : 'sobrante'} de ${m(Math.abs(closed.diff))}` : ', cuadrado'}.</p>
            {:else}
              <button type="button" class="pay wide" disabled={!countedCents} onclick={() => (closed = { at: now(), diff })}>Cerrar corte</button>
            {/if}
          </div>
        </div>
      </section>

    {:else}
      <section class="page">
        <div class="p-head">
          <div><h1>Productos</h1><p>{products.length} productos · {lowCount} por resurtir</p></div>
          <div class="p-tools">
            <label class="search sm"><Search size={16} aria-hidden="true" /><span class="sr-only">Buscar producto</span><input bind:value={pQuery} placeholder="Nombre o código" /></label>
            <label class="check"><input type="checkbox" bind:checked={onlyLow} /> Solo por resurtir</label>
          </div>
        </div>
        <div class="tbl-wrap">
          <table class="tbl">
            <thead><tr><th>Código</th><th>Producto</th><th>Categoría</th><th class="r">Costo</th><th class="r">Precio</th><th class="r">Margen</th><th class="r">Existencia</th></tr></thead>
            <tbody>
              {#each pShown as p (p.code)}
                {@const mg = marginPct(p.price, p.cost)}
                <tr>
                  <td class="mono muted">{p.code}</td>
                  <td>{p.name}</td>
                  <td class="muted">{p.cat}</td>
                  <td class="r mono">{m(p.cost)}</td>
                  <td class="r"><input class="cell mono" value={(p.price / 100).toFixed(2)} aria-label="Precio de {p.name}" onchange={(e) => { const c = toCents(e.currentTarget.value); if (c) p.price = c; else e.currentTarget.value = (p.price / 100).toFixed(2); }} /></td>
                  <td class="r mono" class:neg={mg < 15}>{mg}%</td>
                  <td class="r"><span class="stock mono" class:low={p.stock <= p.min}>{#if p.stock <= p.min}<AlertTriangle size={13} />{/if}{qtyText(p.stock, p.unit)}</span></td>
                </tr>
              {/each}
            </tbody>
          </table>
        </div>
      </section>
    {/if}
  </main>

  {#if notice}<div class="toast" role="status">{notice}</div>{/if}

  {#if dialog}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) dialog = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dlg-t">
        {#if dialog === 'pagar'}
          <div class="dlg-h"><h2 id="dlg-t">Cobrar {m(t.total)}</h2><button type="button" class="icon" onclick={() => (dialog = null)} aria-label="Cerrar"><X size={18} /></button></div>
          <div class="methods" role="radiogroup" aria-label="Forma de pago">
            {#each ['efectivo', 'tarjeta', 'transferencia', 'mixto', 'credito'] as k (k)}
              {@const Icon = methodIcon[k as keyof typeof methodIcon]}
              <button type="button" role="radio" aria-checked={payMode === k} class:on={payMode === k} onclick={() => { payMode = k as typeof payMode; payError = ''; }}>
                <Icon size={20} />{k === 'mixto' ? 'Mixto' : methodName[k as Method]}
              </button>
            {/each}
          </div>
          {#if payMode === 'efectivo'}
            <label class="big"><span>Recibido</span><input bind:value={cashText} inputmode="decimal" placeholder="0.00" {@attach (el) => el.focus()} /></label>
            <div class="quick">
              {#each quickCash(t.total) as c (c)}<button type="button" onclick={() => (cashText = (c / 100).toFixed(2))}>{c === t.total ? 'Exacto' : m(c)}</button>{/each}
            </div>
          {:else if payMode === 'tarjeta' || payMode === 'transferencia'}
            <label class="big"><span>{payMode === 'tarjeta' ? 'Últimos 4 dígitos o autorización' : 'Clave de rastreo'} (opcional)</span><input bind:value={cardRef} maxlength="30" /></label>
            <p class="note">Cobra {m(t.total)} en la terminal o confirma la transferencia antes de registrar.</p>
          {:else if payMode === 'mixto'}
            <div class="mix">
              <label><span>Tarjeta</span><input bind:value={mix.tarjeta} inputmode="decimal" placeholder="0.00" /></label>
              <label><span>Transferencia</span><input bind:value={mix.transferencia} inputmode="decimal" placeholder="0.00" /></label>
              <label><span>Efectivo</span><input bind:value={mix.efectivo} inputmode="decimal" placeholder="0.00" /></label>
            </div>
            <p class="note mono">Suma {m(mixCents)} de {m(t.total)}</p>
          {:else}
            <div class="credit">
              {#if customerId === 'pg'}
                <p>Elige el cliente para venderle a crédito.</p>
                <button type="button" class="ghost" onclick={() => (dialog = 'cliente')}><User size={16} /> Elegir cliente</button>
              {:else}
                <p><strong>{customer.name}</strong></p>
                <p class="mono">Límite {m(customer.creditCents)} · Debe {m(customer.owedCents)} · Disponible {m(Math.max(creditLeft, 0))}</p>
              {/if}
            </div>
          {/if}
          {#if (payMode === 'efectivo' || payMode === 'mixto') && changeCents > 0}
            <div class="change"><span>Cambio</span><strong class="mono">{m(changeCents)}</strong></div>
          {/if}
          {#if payError}<p class="err" role="alert">{payError}</p>{/if}
          <button type="button" class="pay wide" onclick={confirmPay}><Check size={18} /> Registrar venta</button>

        {:else if dialog === 'espera'}
          <div class="dlg-h"><h2 id="dlg-t">Ventas en espera</h2><button type="button" class="icon" onclick={() => (dialog = null)} aria-label="Cerrar"><X size={18} /></button></div>
          <ul class="list">
            {#each parked as p (p.id)}
              {@const tt = totals(p.cart.map((l) => ({ priceCents: byCode(l.code).price, qty: l.qty, discountPct: l.discountPct })), p.globalPct)}
              <li>
                <span><strong>Espera {p.id}</strong><small>{p.at} · {p.cart.length} productos · {customers.find((c) => c.id === p.customerId)?.name}</small></span>
                <strong class="mono">{m(tt.total)}</strong>
                <button type="button" class="ghost" onclick={() => resume(p)}><Play size={15} /> Retomar</button>
              </li>
            {/each}
          </ul>

        {:else if dialog === 'cliente'}
          <div class="dlg-h"><h2 id="dlg-t">Cliente de la venta</h2><button type="button" class="icon" onclick={() => (dialog = null)} aria-label="Cerrar"><X size={18} /></button></div>
          <ul class="list">
            {#each customers as c (c.id)}
              <li>
                <span><strong>{c.name}</strong><small>{c.rfc ? `RFC ${c.rfc} · ` : ''}{c.creditCents ? `Crédito disponible ${m(c.creditCents - c.owedCents)}` : 'Sin crédito'}</small></span>
                <button type="button" class:ghost={customerId !== c.id} class:pay={customerId === c.id} onclick={() => { customerId = c.id; dialog = payMode === 'credito' && cart.length ? 'pagar' : null; }}>
                  {customerId === c.id ? 'Elegido' : 'Elegir'}
                </button>
              </li>
            {/each}
          </ul>

        {:else if dialog === 'movimiento'}
          <div class="dlg-h"><h2 id="dlg-t">Movimiento de caja</h2><button type="button" class="icon" onclick={() => (dialog = null)} aria-label="Cerrar"><X size={18} /></button></div>
          <div class="seg full" role="radiogroup" aria-label="Tipo">
            <button type="button" role="radio" aria-checked={moveKind === 'salida'} class:on={moveKind === 'salida'} onclick={() => (moveKind = 'salida')}>Retiro</button>
            <button type="button" role="radio" aria-checked={moveKind === 'entrada'} class:on={moveKind === 'entrada'} onclick={() => (moveKind = 'entrada')}>Entrada</button>
          </div>
          <label class="big"><span>Importe</span><input bind:value={moveAmount} inputmode="decimal" placeholder="0.00" /></label>
          <label class="big"><span>Motivo</span><input bind:value={moveReason} maxlength="60" placeholder="Pago a proveedor, cambio, depósito…" /></label>
          <button type="button" class="pay wide" onclick={saveMove} disabled={!toCents(moveAmount) || !moveReason.trim()}>Guardar movimiento</button>

        {:else if dialog === 'cancelar' && openSale}
          <div class="dlg-h"><h2 id="dlg-t">Cancelar venta {openSale.folio}</h2><button type="button" class="icon" onclick={() => (dialog = null)} aria-label="Cerrar"><X size={18} /></button></div>
          <p class="note">Se devuelven {m(openSale.totals.total)} al cliente y la mercancía regresa al inventario.</p>
          <label class="big"><span>Motivo</span><input bind:value={cancelReason} maxlength="80" placeholder="Producto en mal estado, error de cobro…" /></label>
          <button type="button" class="pay wide danger-bg" onclick={cancelSale} disabled={!cancelReason.trim()}>Cancelar venta</button>
        {/if}
      </div>
    </div>
  {/if}

  {#if lastSale}
    <div class="scrim" role="presentation">
      <div class="dlg receipt-dlg" role="dialog" aria-modal="true" aria-label="Ticket de venta">
        <div class="printable">{@render receipt(lastSale)}</div>
        <div class="d-acts">
          <button type="button" class="ghost" onclick={() => window.print()}><Printer size={16} /> Imprimir</button>
          <button type="button" class="pay" onclick={() => { lastSale = null; searchEl?.focus(); }}>Nueva venta</button>
        </div>
      </div>
    </div>
  {/if}
</div>

{#snippet receipt(s: Sale)}
  <article class="rcpt mono" class:void={s.cancelled}>
    <header>
      <strong>ABARROTES LA ESQUINA</strong>
      <span>Av. Hidalgo 214, Col. Centro</span>
      <span>RFC EJE900101AB1</span>
    </header>
    <div class="r-meta"><span>Folio {s.folio}</span><span>{s.at}</span></div>
    <div class="r-meta"><span>Cliente</span><span>{s.customer}</span></div>
    <hr />
    {#each s.items as it (it.code)}
      <div class="r-item"><span>{it.name}</span></div>
      <div class="r-meta"><span>{qtyText(it.qty, it.unit)} x {m(byCode(it.code).price)}</span><span>{m(it.cents)}</span></div>
    {/each}
    <hr />
    <div class="r-meta"><span>Subtotal</span><span>{m(s.totals.base)}</span></div>
    <div class="r-meta"><span>IVA 16%</span><span>{m(s.totals.iva)}</span></div>
    {#if s.totals.discount}<div class="r-meta"><span>Ahorro</span><span>-{m(s.totals.discount)}</span></div>{/if}
    <div class="r-meta r-total"><span>TOTAL</span><span>{m(s.totals.total)}</span></div>
    {#each s.pays as p, i (i)}<div class="r-meta"><span>{methodName[p.method]}{p.ref ? ` ${p.ref}` : ''}</span><span>{m(p.cents)}</span></div>{/each}
    {#if s.change}<div class="r-meta"><span>Recibido</span><span>{m(s.received)}</span></div><div class="r-meta"><span>Cambio</span><span>{m(s.change)}</span></div>{/if}
    {#if s.cancelled}<p class="r-void">CANCELADA: {s.cancelled}</p>{/if}
    <footer>Gracias por su compra. Factura en cuenta.laesquina.mx con este folio, dentro del mes.</footer>
  </article>
{/snippet}

<style>
  .pos {
    --bg: #f1efe9; --panel: #fbfaf7; --ink: #1d211f; --ink-2: #5c625e; --line: #dcd8ce; --accent: #1f5c46; --accent-ink: #fff;
    --warn: #a6510f; --bad: #b3261e; --good: #1f6f43; --r: 10px;
    --sans: 'IBM Plex Sans', system-ui, sans-serif; --mono: 'IBM Plex Mono', ui-monospace, monospace;
    position: fixed; inset: 0; display: grid; grid-template-columns: 84px minmax(0, 1fr); grid-template-rows: 60px minmax(0, 1fr);
    background: var(--bg); color: var(--ink); font: 400 15px/1.4 var(--sans); overflow: hidden;
  }
  .pos :global(*) { box-sizing: border-box; }
  .mono { font-family: var(--mono); font-variant-numeric: tabular-nums; }
  .muted { color: var(--ink-2); }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); white-space: nowrap; }
  button { font: inherit; color: inherit; cursor: pointer; }
  button:disabled { cursor: not-allowed; opacity: 0.45; }
  button:focus-visible, input:focus-visible, select:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
  input, select { font: inherit; color: inherit; }

  .rail { grid-row: 1 / 3; display: flex; flex-direction: column; align-items: center; gap: 6px; padding: 12px 8px; background: #1d211f; color: #e9e6dd; }
  .back { width: 40px; height: 40px; border: 0; border-radius: 50%; background: transparent; color: #b7b3a8; display: grid; place-items: center; }
  .back:hover { background: #2c312e; color: #fff; }
  .brand { width: 44px; height: 44px; margin: 6px 0 14px; border-radius: 12px; background: #e8c547; color: #1d211f; display: grid; place-items: center; font: 700 15px var(--mono); }
  .tab { position: relative; width: 68px; padding: 10px 0 8px; border: 0; border-radius: 12px; background: transparent; color: #b7b3a8; display: flex; flex-direction: column; align-items: center; gap: 4px; font-size: 12px; font-weight: 500; }
  .tab:hover { color: #fff; background: #2c312e; }
  .tab.on { background: #e9e6dd; color: #1d211f; }
  .dot { position: absolute; top: 4px; right: 10px; min-width: 18px; height: 18px; padding: 0 5px; border-radius: 9px; background: #e0733a; color: #fff; font: 600 11px/18px var(--mono); font-style: normal; }

  .top { display: flex; justify-content: space-between; align-items: center; padding: 0 22px; border-bottom: 1px solid var(--line); background: var(--panel); }
  .top strong { display: block; font-size: 15px; }
  .top span { font-size: 13px; color: var(--ink-2); }
  .top-r { display: flex; align-items: center; gap: 14px; }
  .pill { padding: 4px 10px; border-radius: 99px; background: #dcefe4; color: var(--good) !important; font-weight: 600; font-size: 12px !important; }
  .pill.warn { background: #f6e3d3; color: var(--warn) !important; }

  .body { position: relative; display: grid; grid-template-columns: minmax(0, 1fr) 390px; min-height: 0; }
  .catalog { display: flex; flex-direction: column; min-height: 0; padding: 18px 20px 0; }
  .find { display: flex; gap: 10px; }
  .search { flex: 1; display: flex; align-items: center; gap: 10px; height: 50px; padding: 0 16px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); color: var(--ink-2); }
  .search:focus-within { border-color: var(--accent); box-shadow: 0 0 0 3px #1f5c4622; }
  .search { min-width: 0; }
  .search input { flex: 1; min-width: 0; border: 0; background: transparent; outline: none; font-size: 16px; color: var(--ink); text-overflow: ellipsis; }
  .search.sm { height: 42px; }
  .ghost { display: inline-flex; align-items: center; justify-content: center; gap: 7px; min-height: 44px; padding: 0 14px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); font-weight: 500; white-space: nowrap; }
  .ghost:hover:not(:disabled) { border-color: var(--ink-2); }
  .ghost b { min-width: 20px; height: 20px; border-radius: 10px; background: var(--accent); color: #fff; font: 600 12px/20px var(--mono); }
  .ghost.danger { color: var(--bad); }
  .chips { display: flex; gap: 6px; padding: 14px 0; overflow-x: auto; scrollbar-width: none; }
  .chips button { flex: none; height: 36px; padding: 0 14px; border: 1px solid var(--line); border-radius: 99px; background: transparent; font-size: 14px; color: var(--ink-2); }
  .chips button.on { background: var(--ink); border-color: var(--ink); color: #fff; }
  .grid { flex: 1; overflow-y: auto; display: grid; grid-template-columns: repeat(auto-fill, minmax(168px, 1fr)); gap: 10px; align-content: start; padding-bottom: 24px; }
  .item { position: relative; display: flex; flex-direction: column; gap: 6px; min-height: 120px; padding: 12px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); text-align: left; transition: transform 120ms, border-color 120ms; }
  .item:hover:not(:disabled) { border-color: var(--accent); }
  .item:active:not(:disabled) { transform: scale(0.98); }
  .item.out { background: transparent; }
  .i-cat { font-size: 11px; text-transform: uppercase; letter-spacing: 0.06em; color: var(--ink-2); }
  .i-name { flex: 1; font-weight: 600; line-height: 1.25; }
  .i-foot { display: flex; justify-content: space-between; align-items: baseline; gap: 6px; font-size: 12px; color: var(--ink-2); }
  .i-foot strong { font: 600 16px var(--mono); color: var(--ink); }
  .i-foot small { font-size: 11px; color: var(--ink-2); }
  .low { color: var(--warn) !important; font-weight: 600; }
  .badge { position: absolute; top: 8px; right: 8px; padding: 2px 8px; border-radius: 99px; background: var(--accent); color: #fff; font: 600 12px var(--mono); }
  .empty { color: var(--ink-2); padding: 20px 0; }

  .ticket { display: flex; flex-direction: column; min-height: 0; border-left: 1px solid var(--line); background: var(--panel); }
  .t-head { display: flex; align-items: center; gap: 8px; padding: 12px 14px; border-bottom: 1px solid var(--line); }
  .cust { flex: 1; display: flex; align-items: center; gap: 8px; height: 40px; padding: 0 12px; border: 1px dashed var(--line); border-radius: var(--r); background: transparent; font-weight: 500; text-align: left; }
  .cust span { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .icon { width: 40px; height: 40px; flex: none; display: grid; place-items: center; border: 0; border-radius: var(--r); background: transparent; color: var(--ink-2); }
  .icon:hover { background: var(--bg); }
  .icon.danger { color: var(--bad); }
  .close-sheet { display: none; }
  .lines { flex: 1; overflow-y: auto; margin: 0; padding: 6px 8px; list-style: none; }
  .lines li { border-radius: var(--r); }
  .lines li.sel { background: var(--bg); }
  .l-main { width: 100%; display: grid; grid-template-columns: 1fr auto; gap: 2px 12px; padding: 10px; border: 0; background: transparent; text-align: left; }
  .l-name { font-weight: 600; }
  .l-sub { grid-column: 1; font-size: 12.5px; color: var(--ink-2); }
  .l-main strong { grid-row: 1 / 3; grid-column: 2; align-self: center; font-size: 15px; }
  .l-edit { display: flex; align-items: center; gap: 8px; padding: 0 10px 10px; }
  .qty { display: flex; align-items: center; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); }
  .qty button { width: 38px; height: 38px; border: 0; background: transparent; display: grid; place-items: center; }
  .qty input { width: 56px; height: 38px; border: 0; border-inline: 1px solid var(--line); background: transparent; text-align: center; font-family: var(--mono); }
  .disc { display: flex; align-items: center; gap: 4px; height: 40px; padding: 0 8px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); color: var(--ink-2); }
  .disc select, .gdisc select { border: 0; background: transparent; }
  .l-edit .icon { margin-left: auto; }
  .t-empty { flex: 1; display: grid; place-content: center; justify-items: center; gap: 4px; padding: 24px; text-align: center; color: var(--ink-2); }
  .t-empty p { margin: 0; max-width: 220px; }
  .hint { font-size: 12px; margin-top: 8px !important; }
  .sum { padding: 12px 16px 16px; border-top: 1px solid var(--line); }
  .row { display: flex; justify-content: space-between; align-items: center; font-size: 14px; color: var(--ink-2); padding: 2px 0; }
  .row.save { color: var(--good); }
  .gdisc select { text-align: right; color: var(--ink); }
  .total { display: flex; justify-content: space-between; align-items: baseline; margin: 10px 0 12px; padding-top: 10px; border-top: 1px dashed var(--line); }
  .total span { font-weight: 600; }
  .total strong { font-size: 32px; letter-spacing: -0.02em; }
  .acts { display: grid; grid-template-columns: auto auto 1fr; gap: 8px; }
  .pay { display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 52px; padding: 0 18px; border: 0; border-radius: var(--r); background: var(--accent); color: var(--accent-ink); font-weight: 600; font-size: 16px; }
  .pay:hover:not(:disabled) { background: #174a38; }
  .pay span { font-size: 12px; opacity: 0.7; }
  .pay.wide { width: 100%; margin-top: 14px; }
  .danger-bg { background: var(--bad); }
  .danger-bg:hover:not(:disabled) { background: #8f1e18 !important; }
  .cart-bar { display: none; }

  .page { grid-column: 1 / -1; overflow-y: auto; padding: 24px 28px 40px; }
  .p-head { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: flex-end; gap: 14px; margin-bottom: 18px; }
  .p-head h1 { margin: 0; font-size: 24px; letter-spacing: -0.01em; }
  .p-head p { margin: 2px 0 0; color: var(--ink-2); }
  .p-tools { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; }
  .check { display: flex; align-items: center; gap: 8px; font-size: 14px; }
  .check input { width: 18px; height: 18px; accent-color: var(--accent); }
  .seg { display: inline-flex; padding: 3px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); flex-wrap: wrap; }
  .seg button { min-height: 38px; padding: 0 12px; border: 0; border-radius: 7px; background: transparent; font-size: 14px; color: var(--ink-2); }
  .seg button.on { background: var(--ink); color: #fff; }
  .seg.full { display: flex; margin-bottom: 10px; }
  .seg.full button { flex: 1; }

  .split { display: grid; grid-template-columns: 1fr 340px; gap: 20px; align-items: start; }
  .tbl-wrap { overflow-x: auto; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); }
  .tbl { width: 100%; border-collapse: collapse; background: var(--panel); border-radius: var(--r); overflow: hidden; }
  .split .tbl { border: 1px solid var(--line); }
  .tbl th { padding: 10px 12px; text-align: left; font-size: 12px; font-weight: 600; text-transform: uppercase; letter-spacing: 0.05em; color: var(--ink-2); border-bottom: 1px solid var(--line); white-space: nowrap; }
  .tbl td { padding: 10px 12px; border-bottom: 1px solid #ebe8df; white-space: nowrap; }
  .tbl tr:last-child td { border-bottom: 0; }
  .tbl tbody tr { cursor: default; }
  .split .tbl tbody tr { cursor: pointer; }
  .split .tbl tbody tr:hover { background: #f4f2ec; }
  .tbl tr.sel { background: #e7efe9 !important; }
  .tbl tr.void td { color: var(--ink-2); text-decoration: line-through; }
  .r { text-align: right !important; }
  .neg { color: var(--bad); }
  .link { border: 0; padding: 0; background: none; font: inherit; color: var(--accent); text-decoration: underline; text-underline-offset: 2px; }
  .cell { width: 96px; height: 34px; padding: 0 8px; border: 1px solid transparent; border-radius: 6px; background: transparent; text-align: right; }
  .cell:hover, .cell:focus { border-color: var(--line); background: #fff; }
  .stock { display: inline-flex; align-items: center; gap: 4px; }
  .detail { position: sticky; top: 0; }
  .d-acts { display: flex; gap: 8px; margin-top: 12px; flex-wrap: wrap; }
  .d-acts > * { flex: 1; }

  .rcpt { padding: 18px 18px 14px; background: #fff; border: 1px solid var(--line); border-radius: 4px; font-size: 12.5px; line-height: 1.5; box-shadow: 0 1px 0 var(--line); }
  .rcpt header { display: grid; justify-items: center; text-align: center; margin-bottom: 10px; }
  .rcpt header strong { font-size: 14px; letter-spacing: 0.06em; }
  .rcpt hr { border: 0; border-top: 1px dashed #b9b5ab; margin: 8px 0; }
  .r-meta { display: flex; justify-content: space-between; gap: 12px; }
  .r-item { font-weight: 600; }
  .r-total { font-size: 15px; font-weight: 600; margin: 4px 0; }
  .r-void { color: var(--bad); font-weight: 600; text-align: center; }
  .rcpt.void { opacity: 0.75; }
  .rcpt footer { margin-top: 10px; text-align: center; color: var(--ink-2); font-size: 11.5px; }

  .kpis { display: grid; grid-template-columns: repeat(4, 1fr); gap: 12px; margin-bottom: 18px; }
  .kpi { padding: 14px 16px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); }
  .kpi span { display: flex; align-items: center; gap: 6px; font-size: 13px; color: var(--ink-2); }
  .kpi strong { display: block; margin-top: 6px; font-size: 22px; }
  .cols { display: grid; grid-template-columns: 1fr 1fr; gap: 18px; align-items: start; }
  .card { padding: 18px 20px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); }
  .card h2 { margin: 0 0 12px; font-size: 17px; }
  .card h3 { margin: 18px 0 6px; font-size: 14px; color: var(--ink-2); font-weight: 600; }
  .calc { margin: 0; }
  .calc div { display: flex; justify-content: space-between; padding: 6px 0; }
  .calc dt { color: var(--ink-2); }
  .calc dd { margin: 0; }
  .calc .eq { margin-top: 6px; padding-top: 10px; border-top: 1px solid var(--line); font-weight: 600; font-size: 17px; }
  .calc .eq dt { color: var(--ink); }
  .moves { margin: 0; padding: 0; list-style: none; }
  .moves li { display: flex; align-items: center; gap: 10px; padding: 8px 0; border-bottom: 1px solid #ebe8df; color: var(--ink-2); }
  .moves span { flex: 1; color: var(--ink); display: flex; flex-direction: column; }
  .moves small { font-size: 12px; color: var(--ink-2); }
  .dens { display: grid; grid-template-columns: 1fr 1fr; gap: 6px 16px; }
  .dens label { display: grid; grid-template-columns: 1fr 70px; grid-template-rows: auto auto; align-items: center; gap: 0 8px; padding: 6px 0; border-bottom: 1px solid #ebe8df; }
  .dens label > span:first-child { font-size: 13px; }
  .dens input { grid-row: 1 / 3; grid-column: 2; height: 38px; padding: 0 8px; border: 1px solid var(--line); border-radius: 6px; background: #fff; text-align: right; font-family: var(--mono); }
  .dens .sub { font-size: 12px; color: var(--ink-2); }
  .verdict { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; margin-top: 16px; }
  .verdict div { padding: 12px 14px; border-radius: var(--r); background: var(--bg); }
  .verdict span { font-size: 13px; color: var(--ink-2); }
  .verdict strong { display: block; font-size: 22px; }
  .verdict.ok div:last-child { background: #dcefe4; color: var(--good); }
  .verdict.short div:last-child { background: #f8dedb; color: var(--bad); }
  .verdict.over div:last-child { background: #f6e9cf; color: var(--warn); }
  .closed { display: flex; align-items: center; gap: 8px; margin: 14px 0 0; color: var(--good); font-weight: 600; }

  .toast { position: fixed; left: 50%; bottom: 24px; transform: translateX(-50%); z-index: 40; max-width: min(90vw, 460px); padding: 12px 18px; border-radius: var(--r); background: var(--ink); color: #fff; box-shadow: 0 10px 30px #0003; animation: up 180ms ease-out; }
  @keyframes up { from { opacity: 0; transform: translate(-50%, 8px); } }

  .scrim { position: fixed; inset: 0; z-index: 30; display: grid; place-items: center; padding: 16px; background: #1d211f88; animation: fade 140ms; }
  @keyframes fade { from { opacity: 0; } }
  .dlg { width: min(100%, 480px); max-height: calc(100vh - 32px); overflow-y: auto; padding: 20px; border-radius: 14px; background: var(--panel); box-shadow: 0 24px 60px #0004; }
  .dlg-h { display: flex; justify-content: space-between; align-items: center; margin-bottom: 14px; }
  .dlg-h h2 { margin: 0; font-size: 20px; }
  .methods { display: grid; grid-template-columns: repeat(5, 1fr); gap: 6px; margin-bottom: 14px; }
  .methods button { display: flex; flex-direction: column; align-items: center; gap: 6px; padding: 12px 4px; border: 1px solid var(--line); border-radius: var(--r); background: transparent; font-size: 12.5px; font-weight: 500; }
  .methods button.on { border-color: var(--accent); background: #e7efe9; color: var(--accent); }
  .big { display: grid; gap: 6px; margin-bottom: 10px; font-size: 13px; color: var(--ink-2); }
  .big input { height: 52px; padding: 0 14px; border: 1px solid var(--line); border-radius: var(--r); background: #fff; font: 600 20px var(--mono); color: var(--ink); }
  .quick { display: grid; grid-template-columns: repeat(4, 1fr); gap: 6px; }
  .quick button { min-height: 44px; border: 1px solid var(--line); border-radius: var(--r); background: var(--bg); font: 600 14px var(--mono); }
  .mix { display: grid; gap: 8px; }
  .mix label { display: grid; grid-template-columns: 120px 1fr; align-items: center; gap: 10px; color: var(--ink-2); }
  .mix input { height: 46px; padding: 0 12px; border: 1px solid var(--line); border-radius: var(--r); background: #fff; font: 600 17px var(--mono); }
  .note { color: var(--ink-2); font-size: 14px; margin: 8px 0 0; }
  .credit p { margin: 0 0 8px; }
  .change { display: flex; justify-content: space-between; align-items: baseline; margin-top: 14px; padding: 12px 14px; border-radius: var(--r); background: #dcefe4; color: var(--good); }
  .change strong { font-size: 26px; }
  .err { margin: 12px 0 0; padding: 10px 12px; border-radius: var(--r); background: #f8dedb; color: var(--bad); font-weight: 500; }
  .list { margin: 0; padding: 0; list-style: none; }
  .list li { display: flex; align-items: center; gap: 12px; padding: 12px 0; border-bottom: 1px solid #ebe8df; }
  .list li > span { flex: 1; display: flex; flex-direction: column; }
  .list small { color: var(--ink-2); font-size: 12.5px; }
  .list .pay { min-height: 44px; font-size: 14px; }
  .receipt-dlg { width: min(100%, 360px); background: var(--bg); }

  @media (max-width: 1100px) {
    .body { grid-template-columns: minmax(0, 1fr) 340px; }
    .split { grid-template-columns: minmax(0, 1fr); }
    .detail { position: static; }
    .kpis { grid-template-columns: repeat(2, 1fr); }
    .cols { grid-template-columns: 1fr; }
  }
  @media (max-width: 820px) {
    .pos { grid-template-columns: minmax(0, 1fr); grid-template-rows: 56px minmax(0, 1fr) 66px; }
    .rail { grid-row: 3; flex-direction: row; justify-content: space-around; padding: 6px; }
    .rail .brand { display: none; }
    .rail .back { order: 9; }
    .tab { width: auto; flex: 1; padding: 6px 0; }
    .top { padding: 0 14px; }
    .top-r .mono { display: none; }
    .body { grid-template-columns: minmax(0, 1fr); }
    .catalog { padding: 12px 12px 0; }
    .grid { grid-template-columns: repeat(auto-fill, minmax(140px, 1fr)); padding-bottom: 80px; }
    .ticket { position: fixed; inset: 0 0 66px 0; z-index: 20; transform: translateY(100%); visibility: hidden; transition: transform 220ms ease, visibility 220ms; border: 0; }
    .ticket.open { transform: none; visibility: visible; }
    .close-sheet { display: grid; }
    .cart-bar { position: absolute; left: 12px; right: 12px; bottom: 12px; display: flex; align-items: center; gap: 8px; min-height: 54px; padding: 0 18px; border: 0; border-radius: 14px; background: var(--accent); color: #fff; font-weight: 600; box-shadow: 0 8px 24px #1f5c4655; }
    .cart-bar strong { margin-left: auto; font-size: 17px; }
    .page { padding: 16px 14px 32px; }
    .find .ghost { padding: 0 10px; }
    .methods { grid-template-columns: repeat(3, 1fr); }
    .dens { grid-template-columns: 1fr; }
    .toast { bottom: 84px; }
  }
  @media (prefers-reduced-motion: reduce) { .pos :global(*) { animation: none !important; transition: none !important; } }

  @media print {
    :global(body *) { visibility: hidden; }
    .printable, .printable :global(*) { visibility: visible; }
    .printable { position: fixed; inset: 0 auto auto 0; width: 80mm; }
    .rcpt { border: 0; box-shadow: none; }
  }
</style>
