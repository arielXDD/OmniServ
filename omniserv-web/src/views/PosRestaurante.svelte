<script lang="ts">
  import {
    ArrowLeft, LayoutGrid, ChefHat, BarChart3, Users, Clock, Plus, Minus, X, Send, Check, Receipt,
    Banknote, CreditCard, Trash2, ChevronLeft, Flame, Wine, Printer, CheckCheck,
  } from 'lucide-svelte';
  import { money } from '../lib/format';
  import { totals, splitEven, tip, quickCash, toCents } from '../lib/posCalc';

  // Plantilla "Punto de venta de restaurante": plano de mesas, comanda por comensal con modificadores,
  // pantalla de cocina y barra, cuenta dividida con propina y resumen del día. Datos de ejemplo.
  let { onBack }: { onBack: () => void } = $props();
  const m = (c: number) => money(c / 100);

  type Mod = { name: string; price: number };
  type Dish = { id: string; name: string; cat: string; price: number; station: 'cocina' | 'barra'; options?: { title: string; pick: string[] }; extras?: Mod[]; without?: string[] };
  const menu: Dish[] = [
    { id: 'guac', name: 'Guacamole de molcajete', cat: 'Entradas', price: 14500, station: 'cocina', extras: [{ name: 'Chicharrón', price: 3500 }, { name: 'Queso de cabra', price: 4000 }], without: ['Cebolla', 'Chile serrano'] },
    { id: 'tostada', name: 'Tostada de atún', cat: 'Entradas', price: 16500, station: 'cocina', without: ['Mayonesa de chipotle', 'Aguacate'] },
    { id: 'sopa', name: 'Sopa de tortilla', cat: 'Entradas', price: 11000, station: 'cocina', without: ['Crema', 'Chicharrón'] },
    { id: 'pastor', name: 'Tacos al pastor (4)', cat: 'Tacos', price: 13500, station: 'cocina', extras: [{ name: 'Queso gratinado', price: 2500 }], without: ['Piña', 'Cebolla', 'Cilantro'] },
    { id: 'suadero', name: 'Tacos de suadero (4)', cat: 'Tacos', price: 13000, station: 'cocina', without: ['Cebolla', 'Cilantro'] },
    { id: 'gobernador', name: 'Tacos gobernador (3)', cat: 'Tacos', price: 17500, station: 'cocina', without: ['Chile poblano'] },
    { id: 'arrachera', name: 'Arrachera 300 g', cat: 'Fuertes', price: 32000, station: 'cocina', options: { title: 'Término', pick: ['Rojo', 'Medio', 'Tres cuartos', 'Bien cocido'] }, extras: [{ name: 'Nopal asado', price: 2000 }, { name: 'Cebollitas', price: 2500 }] },
    { id: 'mole', name: 'Enchiladas de mole', cat: 'Fuertes', price: 19500, station: 'cocina', options: { title: 'Relleno', pick: ['Pollo', 'Queso', 'Sin relleno'] }, without: ['Ajonjolí', 'Cebolla'] },
    { id: 'pescado', name: 'Pescado zarandeado', cat: 'Fuertes', price: 34500, station: 'cocina', options: { title: 'Guarnición', pick: ['Arroz', 'Ensalada', 'Papas'] } },
    { id: 'agua', name: 'Agua de jamaica', cat: 'Bebidas', price: 4500, station: 'barra', options: { title: 'Tamaño', pick: ['Vaso', 'Jarra +$60'] } },
    { id: 'limonada', name: 'Limonada mineral', cat: 'Bebidas', price: 5500, station: 'barra', without: ['Azúcar'] },
    { id: 'cerveza', name: 'Cerveza artesanal', cat: 'Bebidas', price: 8500, station: 'barra', options: { title: 'Estilo', pick: ['Lager', 'IPA', 'Stout'] }, extras: [{ name: 'Michelada', price: 2000 }] },
    { id: 'mezcal', name: 'Mezcal espadín', cat: 'Bebidas', price: 11000, station: 'barra' },
    { id: 'cafe', name: 'Café de olla', cat: 'Postres', price: 4000, station: 'barra' },
    { id: 'flan', name: 'Flan de cajeta', cat: 'Postres', price: 8500, station: 'cocina' },
    { id: 'churros', name: 'Churros con chocolate', cat: 'Postres', price: 9500, station: 'cocina', extras: [{ name: 'Helado de vainilla', price: 3000 }] },
  ];
  const dishCats = [...new Set(menu.map((d) => d.cat))];
  const dish = (id: string) => menu.find((d) => d.id === id)!;
  const optionPrice = (o?: string) => (o?.includes('+$') ? Number(o.split('+$')[1]) * 100 : 0);

  type Status = 'nuevo' | 'cocina' | 'listo' | 'entregado';
  type Item = { uid: number; dishId: string; seat: number; qty: number; option?: string; extras: Mod[]; without: string[]; note: string; status: Status; sentAt?: number };
  type Table = { id: string; area: 'Salón' | 'Terraza' | 'Barra'; seats: number; guests: number; waiter: string; openedAt?: number; items: Item[]; billAsked?: boolean };
  const waiters = ['Andrea', 'Luis', 'Pamela'];
  let uid = 1;
  const mk = (dishId: string, seat: number, status: Status, minsAgo: number, extra: Partial<Item> = {}): Item =>
    ({ uid: uid++, dishId, seat, qty: 1, extras: [], without: [], note: '', status, sentAt: status === 'nuevo' ? undefined : Date.now() - minsAgo * 60000, ...extra });
  const ago = (min: number) => Date.now() - min * 60000;

  let tables = $state<Table[]>([
    { id: 'S1', area: 'Salón', seats: 2, guests: 0, waiter: '', items: [] },
    { id: 'S2', area: 'Salón', seats: 4, guests: 3, waiter: 'Andrea', openedAt: ago(38), items: [
      mk('guac', 1, 'entregado', 30), mk('pastor', 1, 'listo', 12), mk('arrachera', 2, 'cocina', 12, { option: 'Medio', extras: [{ name: 'Nopal asado', price: 2000 }] }),
      mk('mole', 3, 'cocina', 12, { option: 'Pollo' }), mk('cerveza', 1, 'entregado', 34, { option: 'IPA' }), mk('agua', 2, 'entregado', 34, { option: 'Jarra +$60' }) ] },
    { id: 'S3', area: 'Salón', seats: 4, guests: 0, waiter: '', items: [] },
    { id: 'S4', area: 'Salón', seats: 6, guests: 5, waiter: 'Luis', openedAt: ago(71), billAsked: true, items: [
      mk('tostada', 1, 'entregado', 60), mk('tostada', 2, 'entregado', 60), mk('pescado', 3, 'entregado', 45, { option: 'Arroz' }), mk('suadero', 4, 'entregado', 45, { qty: 2 }),
      mk('gobernador', 5, 'entregado', 45), mk('mezcal', 1, 'entregado', 66, { qty: 3 }), mk('flan', 2, 'entregado', 10), mk('cafe', 5, 'entregado', 10, { qty: 2 }) ] },
    { id: 'S5', area: 'Salón', seats: 2, guests: 2, waiter: 'Andrea', openedAt: ago(9), items: [mk('limonada', 1, 'listo', 4), mk('sopa', 2, 'cocina', 4, { without: ['Crema'] })] },
    { id: 'S6', area: 'Salón', seats: 4, guests: 0, waiter: '', items: [] },
    { id: 'T1', area: 'Terraza', seats: 4, guests: 4, waiter: 'Pamela', openedAt: ago(22), items: [
      mk('cerveza', 1, 'entregado', 20, { option: 'Lager', qty: 2 }), mk('pastor', 3, 'cocina', 16, { qty: 2, without: ['Cebolla'] }), mk('guac', 1, 'cocina', 16, { extras: [{ name: 'Chicharrón', price: 3500 }], note: 'Al centro' }) ] },
    { id: 'T2', area: 'Terraza', seats: 2, guests: 0, waiter: '', items: [] },
    { id: 'T3', area: 'Terraza', seats: 6, guests: 0, waiter: '', items: [] },
    { id: 'T4', area: 'Terraza', seats: 2, guests: 2, waiter: 'Pamela', openedAt: ago(3), items: [] },
    { id: 'B1', area: 'Barra', seats: 1, guests: 1, waiter: 'Luis', openedAt: ago(15), items: [mk('mezcal', 1, 'entregado', 14)] },
    { id: 'B2', area: 'Barra', seats: 1, guests: 0, waiter: '', items: [] },
    { id: 'B3', area: 'Barra', seats: 1, guests: 0, waiter: '', items: [] },
  ]);
  const areas = ['Salón', 'Terraza', 'Barra'] as const;

  let clock = $state(Date.now());
  $effect(() => { const h = setInterval(() => (clock = Date.now()), 15000); return () => clearInterval(h); });
  const mins = (t?: number) => (t ? Math.max(0, Math.floor((clock - t) / 60000)) : 0);

  const itemCents = (i: Item) => (dish(i.dishId).price + optionPrice(i.option) + i.extras.reduce((s, e) => s + e.price, 0)) * i.qty;
  const tableTotal = (tb: Table) => tb.items.reduce((s, i) => s + itemCents(i), 0);
  const tableState = (tb: Table) => (!tb.guests ? 'libre' : tb.billAsked ? 'cuenta' : tb.items.some((i) => i.status === 'listo') ? 'listo' : 'ocupada');

  type View = 'salon' | 'mesa' | 'cocina' | 'resumen';
  let view = $state<View>('salon');
  let currentId = $state<string | null>(null);
  const cur = $derived(tables.find((x) => x.id === currentId) ?? null);
  let toast = $state('');
  function flash(t: string) { toast = t; setTimeout(() => { if (toast === t) toast = ''; }, 2600); }

  // ——— Abrir mesa ———
  let opening = $state<Table | null>(null);
  let openGuests = $state(2);
  let openWaiter = $state(waiters[0]);
  function tapTable(tb: Table) {
    if (!tb.guests) { opening = tb; openGuests = Math.min(2, tb.seats); openWaiter = waiters[0]; return; }
    currentId = tb.id; seat = 1; dishCat = dishCats[0]; view = 'mesa';
  }
  function openTable() {
    if (!opening) return;
    const tb = tables.find((x) => x.id === opening!.id)!;
    tb.guests = openGuests; tb.waiter = openWaiter; tb.openedAt = Date.now(); tb.items = []; tb.billAsked = false;
    opening = null;
    tapTable(tb);
  }

  // ——— Comanda ———
  let seat = $state(1);
  let dishCat = $state(dishCats[0]);
  let picking = $state<Dish | null>(null);
  let pOption = $state('');
  let pExtras = $state<string[]>([]);
  let pWithout = $state<string[]>([]);
  let pNote = $state('');
  let pQty = $state(1);
  function pick(d: Dish) {
    if (!d.options && !d.extras && !d.without) { addItem(d, {}); return; }
    picking = d; pOption = d.options?.pick[0] ?? ''; pExtras = []; pWithout = []; pNote = ''; pQty = 1;
  }
  function addItem(d: Dish, p: Partial<Item>) {
    cur!.items.push({ uid: uid++, dishId: d.id, seat, qty: 1, extras: [], without: [], note: '', status: 'nuevo', ...p });
    cur!.billAsked = false;
  }
  function confirmPick() {
    const d = picking!;
    addItem(d, { qty: pQty, option: pOption || undefined, extras: (d.extras ?? []).filter((e) => pExtras.includes(e.name)), without: [...pWithout], note: pNote.trim() });
    picking = null;
  }
  const toggle = (list: string[], v: string) => (list.includes(v) ? list.filter((x) => x !== v) : [...list, v]);
  const pending = $derived(cur ? cur.items.filter((i) => i.status === 'nuevo') : []);
  function send() {
    if (!cur || !pending.length) return;
    const at = Date.now();
    const n = pending.length; // se cuenta antes: al cambiar el estado, pending queda vacío
    for (const i of cur.items) if (i.status === 'nuevo') { i.status = 'cocina'; i.sentAt = at; }
    flash(`Comanda de ${cur.id} enviada (${n} ${n === 1 ? 'platillo' : 'platillos'}).`);
  }
  function removeItem(i: Item) { cur!.items = cur!.items.filter((x) => x.uid !== i.uid); }
  function deliver(i: Item) { i.status = 'entregado'; }
  const describe = (i: Item) => [i.option?.replace(/ \+\$\d+/, ''), ...i.extras.map((e) => `+ ${e.name}`), ...i.without.map((w) => `sin ${w.toLowerCase()}`), i.note && `“${i.note}”`].filter(Boolean).join(' · ');

  // ——— Cocina ———
  let station = $state<'cocina' | 'barra'>('cocina');
  const tickets = $derived.by(() => {
    const out: { key: string; table: Table; at: number; items: Item[] }[] = [];
    for (const tb of tables) {
      const groups = new Map<number, Item[]>();
      for (const i of tb.items) {
        if ((i.status !== 'cocina' && i.status !== 'listo') || dish(i.dishId).station !== station || !i.sentAt) continue;
        groups.set(i.sentAt, [...(groups.get(i.sentAt) ?? []), i]);
      }
      for (const [at, items] of groups) if (items.some((i) => i.status === 'cocina')) out.push({ key: `${tb.id}-${at}`, table: tb, at, items });
    }
    return out.sort((a, b) => a.at - b.at);
  });
  const age = (at: number) => (mins(at) >= 15 ? 'late' : mins(at) >= 10 ? 'warn' : '');
  function bumpAll(items: Item[]) { for (const i of items) if (i.status === 'cocina') i.status = 'listo'; }
  const kitchenCount = $derived(tables.reduce((s, tb) => s + tb.items.filter((i) => i.status === 'cocina').length, 0));

  // ——— Cuenta ———
  type SplitMode = 'una' | 'comensal' | 'iguales';
  let billOpen = $state(false);
  let splitMode = $state<SplitMode>('una');
  let parts = $state(2);
  let tipPct = $state(10);
  let paidParts = $state<Record<string, { method: string; cents: number }>>({});
  let payingPart = $state<string | null>(null);
  let cashIn = $state('');
  const billTotals = $derived(cur ? totals(cur.items.map((i) => ({ priceCents: itemCents(i), qty: 1 }))) : totals([]));
  const billParts = $derived.by(() => {
    if (!cur) return [] as { key: string; label: string; cents: number }[];
    if (splitMode === 'una') return [{ key: 'todo', label: `Mesa ${cur.id}`, cents: billTotals.total }];
    if (splitMode === 'iguales') return splitEven(billTotals.total, parts).map((c, i) => ({ key: `p${i}`, label: `Parte ${i + 1} de ${parts}`, cents: c }));
    return Array.from({ length: cur.guests }, (_, k) => k + 1)
      .map((s) => ({ key: `c${s}`, label: `Comensal ${s}`, cents: cur!.items.filter((i) => i.seat === s).reduce((a, i) => a + itemCents(i), 0) }))
      .filter((p) => p.cents > 0);
  });
  const allPaid = $derived(billParts.length > 0 && billParts.every((p) => paidParts[p.key]));
  function openBill() { if (!cur?.items.length) return; cur.billAsked = true; billOpen = true; splitMode = 'una'; paidParts = {}; tipPct = 10; parts = Math.min(Math.max(cur.guests, 2), 8); }
  function setSplit(mode: SplitMode) { if (Object.keys(paidParts).length) return; splitMode = mode; }
  function payPart(method: 'Efectivo' | 'Tarjeta') {
    const p = billParts.find((x) => x.key === payingPart)!;
    const withTip = p.cents + tip(p.cents, tipPct);
    if (method === 'Efectivo' && toCents(cashIn) < withTip) { flash(`Faltan ${m(withTip - toCents(cashIn))}.`); return; }
    if (method === 'Efectivo' && toCents(cashIn) > withTip) flash(`Cambio: ${m(toCents(cashIn) - withTip)}`);
    paidParts[p.key] = { method, cents: withTip };
    payingPart = null; cashIn = '';
  }

  // ——— Resumen del día ———
  type Closed = { table: string; waiter: string; cents: number; tipCents: number; items: { dishId: string; qty: number }[]; at: number };
  let closedBills = $state<Closed[]>([
    { table: 'S3', waiter: 'Andrea', cents: 84700, tipCents: 8470, items: [{ dishId: 'pastor', qty: 3 }, { dishId: 'cerveza', qty: 4 }, { dishId: 'guac', qty: 1 }], at: ago(180) },
    { table: 'T2', waiter: 'Pamela', cents: 61000, tipCents: 9150, items: [{ dishId: 'arrachera', qty: 1 }, { dishId: 'mole', qty: 1 }, { dishId: 'agua', qty: 2 }, { dishId: 'flan', qty: 1 }], at: ago(150) },
    { table: 'B2', waiter: 'Luis', cents: 33000, tipCents: 3300, items: [{ dishId: 'mezcal', qty: 3 }], at: ago(120) },
    { table: 'S1', waiter: 'Andrea', cents: 49500, tipCents: 7425, items: [{ dishId: 'tostada', qty: 1 }, { dishId: 'pescado', qty: 1 }], at: ago(95) },
  ]);
  function closeTable() {
    if (!cur || !allPaid) return;
    const tipCents = Object.values(paidParts).reduce((s, p) => s + p.cents, 0) - billTotals.total;
    closedBills.push({ table: cur.id, waiter: cur.waiter, cents: billTotals.total, tipCents, items: cur.items.map((i) => ({ dishId: i.dishId, qty: i.qty })), at: Date.now() });
    cur.guests = 0; cur.waiter = ''; cur.items = []; cur.openedAt = undefined; cur.billAsked = false;
    billOpen = false; view = 'salon'; currentId = null;
    flash('Mesa cobrada y liberada.');
  }
  const daySales = $derived(closedBills.reduce((s, b) => s + b.cents, 0));
  const dayTips = $derived(closedBills.reduce((s, b) => s + b.tipCents, 0));
  const openSales = $derived(tables.reduce((s, tb) => s + tableTotal(tb), 0));
  const byWaiter = $derived(waiters.map((w) => {
    const bs = closedBills.filter((b) => b.waiter === w);
    return { w, tables: bs.length, cents: bs.reduce((s, b) => s + b.cents, 0), tip: bs.reduce((s, b) => s + b.tipCents, 0) };
  }));
  const topDishes = $derived.by(() => {
    const c = new Map<string, number>();
    for (const b of closedBills) for (const i of b.items) c.set(i.dishId, (c.get(i.dishId) ?? 0) + i.qty);
    return [...c.entries()].sort((a, b) => b[1] - a[1]).slice(0, 6);
  });
  const occupied = $derived(tables.filter((tb) => tb.guests).length);
  const guestsNow = $derived(tables.reduce((s, tb) => s + tb.guests, 0));
  const stateName: Record<string, string> = { libre: 'Libre', ocupada: 'Ocupada', listo: 'Platillo listo', cuenta: 'Pidió la cuenta' };
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,400..800&family=DM+Mono:wght@400;500&display=swap" />
</svelte:head>

<div class="rst">
  <header class="bar">
    <button type="button" class="icon" onclick={onBack} aria-label="Volver a plantillas"><ArrowLeft size={20} /></button>
    <div class="logo"><Flame size={20} /><span>Brasa <em>cocina de humo</em></span></div>
    <nav aria-label="Secciones">
      <button type="button" class:on={view === 'salon' || view === 'mesa'} onclick={() => (view = 'salon')}><LayoutGrid size={18} /><span>Salón</span></button>
      <button type="button" class:on={view === 'cocina'} onclick={() => (view = 'cocina')}><ChefHat size={18} /><span>Cocina</span>{#if kitchenCount}<i>{kitchenCount}</i>{/if}</button>
      <button type="button" class:on={view === 'resumen'} onclick={() => (view = 'resumen')}><BarChart3 size={18} /><span>Resumen</span></button>
    </nav>
    <div class="stats mono"><span>{occupied}/{tables.length} mesas</span><span>{guestsNow} comensales</span></div>
  </header>

  {#if view === 'salon'}
    <main class="floor">
      <div class="legend">
        {#each Object.entries(stateName) as [k, v] (k)}<span><i class="sw {k}"></i>{v}</span>{/each}
      </div>
      {#each areas as a (a)}
        <section class="area" aria-label={a}>
          <h2>{a}</h2>
          <div class="tables" class:barra={a === 'Barra'}>
            {#each tables.filter((x) => x.area === a) as tb (tb.id)}
              {@const st = tableState(tb)}
              <button type="button" class="tb {st}" class:big={tb.seats >= 6} class:round={tb.seats <= 2} onclick={() => tapTable(tb)} aria-label="Mesa {tb.id}, {stateName[st]}">
                <span class="tb-id">{tb.id}</span>
                {#if tb.guests}
                  <span class="tb-meta mono"><Users size={13} />{tb.guests} · <Clock size={13} />{mins(tb.openedAt)}′</span>
                  <span class="tb-total mono">{m(tableTotal(tb))}</span>
                  <span class="tb-w">{tb.waiter}</span>
                {:else}
                  <span class="tb-meta">{tb.seats} {tb.seats === 1 ? "lugar" : "lugares"}</span>
                {/if}
              </button>
            {/each}
          </div>
        </section>
      {/each}
    </main>

  {:else if view === 'mesa' && cur}
    <main class="order">
      <section class="menu">
        <div class="m-head">
          <button type="button" class="ghost" onclick={() => (view = 'salon')}><ChevronLeft size={18} /> Salón</button>
          <div class="seats" role="radiogroup" aria-label="Comensal">
            {#each Array.from({ length: cur.guests }, (_, k) => k + 1) as s (s)}
              <button type="button" role="radio" aria-checked={seat === s} class:on={seat === s} onclick={() => (seat = s)}>C{s}</button>
            {/each}
            <button type="button" class="add-seat" onclick={() => { cur.guests++; seat = cur.guests; }} aria-label="Agregar comensal"><Plus size={16} /></button>
          </div>
        </div>
        <div class="cats" role="tablist" aria-label="Categorías del menú">
          {#each dishCats as c (c)}<button type="button" role="tab" aria-selected={dishCat === c} class:on={dishCat === c} onclick={() => (dishCat = c)}>{c}</button>{/each}
        </div>
        <div class="dishes">
          {#each menu.filter((d) => d.cat === dishCat) as d (d.id)}
            <button type="button" class="dish" onclick={() => pick(d)}>
              <span class="d-st">{#if d.station === 'barra'}<Wine size={14} /> Barra{:else}<ChefHat size={14} /> Cocina{/if}</span>
              <span class="d-name">{d.name}</span>
              <span class="d-price mono">{m(d.price)}</span>
            </button>
          {/each}
        </div>
      </section>

      <aside class="check">
        <div class="c-head">
          <div><h2>Mesa {cur.id}</h2><p>{cur.waiter} · {cur.guests} comensales · {mins(cur.openedAt)} min</p></div>
        </div>
        <div class="c-items">
          {#each Array.from({ length: cur.guests }, (_, k) => k + 1) as s (s)}
            {@const its = cur.items.filter((i) => i.seat === s)}
            {#if its.length || s === seat}
              <div class="seat-block" class:cur={s === seat}>
                <h3>Comensal {s}</h3>
                {#each its as i (i.uid)}
                  <div class="it {i.status}">
                    <span class="qty mono">{i.qty}×</span>
                    <span class="it-main"><strong>{dish(i.dishId).name}</strong>{#if describe(i)}<small>{describe(i)}</small>{/if}</span>
                    <span class="it-r">
                      <span class="mono">{m(itemCents(i))}</span>
                      {#if i.status === 'nuevo'}
                        <button type="button" class="icon sm" onclick={() => removeItem(i)} aria-label="Quitar {dish(i.dishId).name}"><Trash2 size={15} /></button>
                      {:else if i.status === 'listo'}
                        <button type="button" class="chip go" onclick={() => deliver(i)}>Llevar</button>
                      {:else}
                        <span class="chip">{i.status === 'cocina' ? 'En cocina' : 'Entregado'}</span>
                      {/if}
                    </span>
                  </div>
                {:else}
                  <p class="none">Toca un platillo para agregarlo a C{s}.</p>
                {/each}
              </div>
            {/if}
          {/each}
        </div>
        <div class="c-foot">
          <div class="c-total"><span>Total</span><strong class="mono">{m(tableTotal(cur))}</strong></div>
          <div class="c-acts">
            <button type="button" class="solid" onclick={send} disabled={!pending.length}><Send size={17} /> Enviar {pending.length ? `(${pending.length})` : ''}</button>
            <button type="button" class="ghost" onclick={openBill} disabled={!cur.items.length || pending.length > 0} title={pending.length ? 'Envía primero lo pendiente' : ''}><Receipt size={17} /> Cuenta</button>
          </div>
        </div>
      </aside>
    </main>

  {:else if view === 'cocina'}
    <main class="kds">
      <div class="k-head">
        <div class="seg" role="radiogroup" aria-label="Estación">
          <button type="button" role="radio" aria-checked={station === 'cocina'} class:on={station === 'cocina'} onclick={() => (station = 'cocina')}><ChefHat size={16} /> Cocina</button>
          <button type="button" role="radio" aria-checked={station === 'barra'} class:on={station === 'barra'} onclick={() => (station = 'barra')}><Wine size={16} /> Barra</button>
        </div>
        <p class="mono">{tickets.length} comandas en fila · ámbar a los 10 min, rojo a los 15</p>
      </div>
      <div class="k-grid">
        {#each tickets as tk (tk.key)}
          <article class="kt {age(tk.at)}">
            <header><strong>{tk.table.id}</strong><span>{tk.table.waiter}</span><span class="mono"><Clock size={14} /> {mins(tk.at)}′</span></header>
            <ul>
              {#each tk.items as i (i.uid)}
                <li class:done={i.status === 'listo'}>
                  <button type="button" onclick={() => (i.status = i.status === 'listo' ? 'cocina' : 'listo')} aria-pressed={i.status === 'listo'}>
                    <span class="mono">{i.qty}</span>
                    <span><strong>{dish(i.dishId).name}</strong>{#if describe(i)}<small>{describe(i)}</small>{/if}<em>C{i.seat}</em></span>
                    {#if i.status === 'listo'}<Check size={18} />{/if}
                  </button>
                </li>
              {/each}
            </ul>
            <button type="button" class="bump" onclick={() => bumpAll(tk.items)}><CheckCheck size={18} /> Todo listo</button>
          </article>
        {:else}
          <p class="calm">Sin comandas pendientes en {station}. 🔥</p>
        {/each}
      </div>
    </main>

  {:else}
    <main class="sum">
      <div class="kpis">
        <div><span>Vendido hoy</span><strong class="mono">{m(daySales)}</strong><small>{closedBills.length} cuentas cerradas</small></div>
        <div><span>En mesas abiertas</span><strong class="mono">{m(openSales)}</strong><small>{occupied} mesas</small></div>
        <div><span>Propinas</span><strong class="mono">{m(dayTips)}</strong><small>{daySales ? ((dayTips / daySales) * 100).toFixed(1) : 0}% promedio</small></div>
        <div><span>Ticket promedio</span><strong class="mono">{m(closedBills.length ? Math.round(daySales / closedBills.length) : 0)}</strong><small>por mesa</small></div>
      </div>
      <div class="sum-cols">
        <section class="panel">
          <h2>Por mesero</h2>
          <table>
            <thead><tr><th>Mesero</th><th class="r">Mesas</th><th class="r">Venta</th><th class="r">Propina</th></tr></thead>
            <tbody>{#each byWaiter as w (w.w)}<tr><td>{w.w}</td><td class="r mono">{w.tables}</td><td class="r mono">{m(w.cents)}</td><td class="r mono">{m(w.tip)}</td></tr>{/each}</tbody>
          </table>
        </section>
        <section class="panel">
          <h2>Lo más pedido</h2>
          <ol class="top">
            {#each topDishes as [id, n], k (id)}
              <li><span class="mono">{k + 1}</span><span>{dish(id).name}</span><span class="bar-wrap"><i style="width:{(n / topDishes[0][1]) * 100}%"></i></span><strong class="mono">{n}</strong></li>
            {/each}
          </ol>
        </section>
        <section class="panel">
          <h2>Cuentas cerradas</h2>
          <ul class="closed">
            {#each closedBills.slice().reverse() as b, k (k)}
              <li><strong>{b.table}</strong><span>{b.waiter} · {new Date(b.at).toLocaleTimeString('es-MX', { hour: '2-digit', minute: '2-digit' })}</span><span class="mono">{m(b.cents)}</span></li>
            {/each}
          </ul>
        </section>
      </div>
    </main>
  {/if}

  {#if toast}<div class="toast" role="status">{toast}</div>{/if}

  {#if opening}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) opening = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="op-t">
        <div class="dlg-h"><h2 id="op-t">Abrir mesa {opening.id}</h2><button type="button" class="icon" onclick={() => (opening = null)} aria-label="Cerrar"><X size={18} /></button></div>
        <p class="lbl">Comensales</p>
        <div class="stepper">
          <button type="button" onclick={() => (openGuests = Math.max(1, openGuests - 1))} aria-label="Menos"><Minus size={18} /></button>
          <strong class="mono">{openGuests}</strong>
          <button type="button" onclick={() => (openGuests = Math.min(12, openGuests + 1))} aria-label="Más"><Plus size={18} /></button>
        </div>
        {#if openGuests > opening.seats}<p class="warn">La mesa es de {opening.seats}; junta otra mesa o acomoda sillas extra.</p>{/if}
        <p class="lbl">Mesero</p>
        <div class="seg full" role="radiogroup" aria-label="Mesero">
          {#each waiters as w (w)}<button type="button" role="radio" aria-checked={openWaiter === w} class:on={openWaiter === w} onclick={() => (openWaiter = w)}>{w}</button>{/each}
        </div>
        <button type="button" class="solid wide" onclick={openTable}>Abrir y tomar orden</button>
      </div>
    </div>
  {/if}

  {#if picking}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) picking = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="pk-t">
        <div class="dlg-h"><h2 id="pk-t">{picking.name}</h2><button type="button" class="icon" onclick={() => (picking = null)} aria-label="Cerrar"><X size={18} /></button></div>
        <p class="sub">Para comensal {seat} · {m(picking.price)}</p>
        {#if picking.options}
          <p class="lbl">{picking.options.title}</p>
          <div class="opts">{#each picking.options.pick as o (o)}<button type="button" class:on={pOption === o} aria-pressed={pOption === o} onclick={() => (pOption = o)}>{o}</button>{/each}</div>
        {/if}
        {#if picking.extras}
          <p class="lbl">Extras</p>
          <div class="opts">{#each picking.extras as e (e.name)}<button type="button" class:on={pExtras.includes(e.name)} aria-pressed={pExtras.includes(e.name)} onclick={() => (pExtras = toggle(pExtras, e.name))}>{e.name} <span class="mono">+{m(e.price)}</span></button>{/each}</div>
        {/if}
        {#if picking.without}
          <p class="lbl">Sin</p>
          <div class="opts">{#each picking.without as w (w)}<button type="button" class="no" class:on={pWithout.includes(w)} aria-pressed={pWithout.includes(w)} onclick={() => (pWithout = toggle(pWithout, w))}>{w}</button>{/each}</div>
        {/if}
        <label class="lbl note">Nota para cocina<input bind:value={pNote} maxlength="60" placeholder="Alergia, al centro, sin picante…" /></label>
        <div class="pk-foot">
          <div class="stepper sm">
            <button type="button" onclick={() => (pQty = Math.max(1, pQty - 1))} aria-label="Menos"><Minus size={16} /></button>
            <strong class="mono">{pQty}</strong>
            <button type="button" onclick={() => pQty++} aria-label="Más"><Plus size={16} /></button>
          </div>
          <button type="button" class="solid" onclick={confirmPick}>Agregar · <span class="mono">{m((picking.price + optionPrice(pOption) + (picking.extras ?? []).filter((e) => pExtras.includes(e.name)).reduce((s, e) => s + e.price, 0)) * pQty)}</span></button>
        </div>
      </div>
    </div>
  {/if}

  {#if billOpen && cur}
    <div class="scrim" role="presentation">
      <div class="dlg bill" role="dialog" aria-modal="true" aria-labelledby="bl-t">
        <div class="dlg-h"><h2 id="bl-t">Cuenta de la mesa {cur.id}</h2><button type="button" class="icon" onclick={() => (billOpen = false)} aria-label="Cerrar"><X size={18} /></button></div>
        <div class="b-grid">
          <div class="pre mono">
            {#each cur.items as i (i.uid)}<div><span>{i.qty} {dish(i.dishId).name}</span><span>{m(itemCents(i))}</span></div>{/each}
            <hr />
            <div><span>Subtotal</span><span>{m(billTotals.base)}</span></div>
            <div><span>IVA 16%</span><span>{m(billTotals.iva)}</span></div>
            <div class="b-t"><span>Total</span><span>{m(billTotals.total)}</span></div>
            <button type="button" class="ghost sm" onclick={() => window.print()}><Printer size={15} /> Imprimir pre-cuenta</button>
          </div>
          <div>
            <p class="lbl">Dividir</p>
            <div class="seg full" role="radiogroup" aria-label="Cómo dividir">
              <button type="button" role="radio" aria-checked={splitMode === 'una'} class:on={splitMode === 'una'} onclick={() => setSplit('una')}>Una cuenta</button>
              <button type="button" role="radio" aria-checked={splitMode === 'comensal'} class:on={splitMode === 'comensal'} onclick={() => setSplit('comensal')}>Por comensal</button>
              <button type="button" role="radio" aria-checked={splitMode === 'iguales'} class:on={splitMode === 'iguales'} onclick={() => setSplit('iguales')}>Iguales</button>
            </div>
            {#if splitMode === 'iguales'}
              <div class="stepper sm inline">
                <button type="button" onclick={() => (parts = Math.max(2, parts - 1))} disabled={Object.keys(paidParts).length > 0} aria-label="Menos partes"><Minus size={16} /></button>
                <strong class="mono">{parts} partes</strong>
                <button type="button" onclick={() => (parts = Math.min(12, parts + 1))} disabled={Object.keys(paidParts).length > 0} aria-label="Más partes"><Plus size={16} /></button>
              </div>
            {/if}
            <p class="lbl">Propina</p>
            <div class="opts">{#each [0, 10, 15, 20] as p (p)}<button type="button" class:on={tipPct === p} aria-pressed={tipPct === p} onclick={() => (tipPct = p)}>{p ? `${p}%` : 'Sin propina'}</button>{/each}</div>
            <ul class="parts">
              {#each billParts as p (p.key)}
                {@const paid = paidParts[p.key]}
                <li class:paid={!!paid}>
                  <span><strong>{p.label}</strong><small class="mono">{m(p.cents)} + propina {m(tip(p.cents, tipPct))}</small></span>
                  {#if paid}
                    <span class="chip go"><Check size={14} /> {paid.method} {m(paid.cents)}</span>
                  {:else if payingPart === p.key}
                    <span class="pay-now">
                      <input bind:value={cashIn} inputmode="decimal" placeholder="Efectivo recibido" aria-label="Efectivo recibido" />
                      <span class="qc">{#each quickCash(p.cents + tip(p.cents, tipPct)).slice(0, 3) as c (c)}<button type="button" class="mono" onclick={() => (cashIn = (c / 100).toFixed(2))}>{m(c)}</button>{/each}</span>
                      <button type="button" class="ghost sm" onclick={() => payPart('Efectivo')}><Banknote size={15} /> Efectivo</button>
                      <button type="button" class="ghost sm" onclick={() => payPart('Tarjeta')}><CreditCard size={15} /> Tarjeta</button>
                    </span>
                  {:else}
                    <button type="button" class="solid sm" onclick={() => { payingPart = p.key; cashIn = ''; }}>Cobrar <span class="mono">{m(p.cents + tip(p.cents, tipPct))}</span></button>
                  {/if}
                </li>
              {/each}
            </ul>
            <button type="button" class="solid wide" disabled={!allPaid} onclick={closeTable}><Check size={18} /> Cerrar y liberar mesa</button>
          </div>
        </div>
      </div>
    </div>
  {/if}
</div>

<style>
  .rst {
    --bg: #16130f; --s1: #211c16; --s2: #2c251d; --line: #3a3127; --ink: #f4ede2; --ink-2: #b4a794; --accent: #e3693a; --accent-2: #f2a65a;
    --free: #3a3127; --busy: #e3693a; --ready: #7fb069; --bill: #e8c547; --r: 12px;
    --sans: 'Bricolage Grotesque', system-ui, sans-serif; --mono: 'DM Mono', ui-monospace, monospace;
    position: fixed; inset: 0; display: flex; flex-direction: column; background: var(--bg); color: var(--ink); font: 400 15px/1.4 var(--sans); overflow: hidden;
  }
  .rst :global(*) { box-sizing: border-box; }
  .mono { font-family: var(--mono); font-variant-numeric: tabular-nums; }
  button { font: inherit; color: inherit; cursor: pointer; }
  button:disabled { opacity: 0.4; cursor: not-allowed; }
  button:focus-visible, input:focus-visible { outline: 2px solid var(--accent-2); outline-offset: 2px; }
  input { font: inherit; color: inherit; }
  .r { text-align: right; }

  .bar { flex: none; display: flex; align-items: center; gap: 16px; height: 64px; padding: 0 18px; border-bottom: 1px solid var(--line); background: var(--s1); }
  .logo { display: flex; align-items: center; gap: 8px; color: var(--accent); font-weight: 800; font-size: 20px; letter-spacing: -0.02em; }
  .logo span { color: var(--ink); }
  .logo em { font-style: normal; font-weight: 400; font-size: 13px; color: var(--ink-2); margin-left: 4px; }
  .bar nav { display: flex; gap: 4px; margin-left: 18px; }
  .bar nav button { position: relative; display: flex; align-items: center; gap: 8px; height: 42px; padding: 0 16px; border: 0; border-radius: 99px; background: transparent; color: var(--ink-2); font-weight: 600; }
  .bar nav button:hover { color: var(--ink); background: var(--s2); }
  .bar nav button.on { background: var(--ink); color: var(--bg); }
  .bar nav i { min-width: 20px; height: 20px; padding: 0 5px; border-radius: 10px; background: var(--accent); color: #fff; font: 500 12px/20px var(--mono); font-style: normal; }
  .stats { margin-left: auto; display: flex; gap: 14px; font-size: 13px; color: var(--ink-2); }
  .icon { width: 40px; height: 40px; flex: none; display: grid; place-items: center; border: 0; border-radius: 50%; background: transparent; color: var(--ink-2); }
  .icon:hover { background: var(--s2); color: var(--ink); }
  .icon.sm { width: 32px; height: 32px; }
  .ghost { display: inline-flex; align-items: center; justify-content: center; gap: 6px; min-height: 44px; padding: 0 14px; border: 1px solid var(--line); border-radius: var(--r); background: transparent; font-weight: 600; }
  .ghost:hover:not(:disabled) { border-color: var(--ink-2); }
  .ghost.sm, .solid.sm { min-height: 36px; padding: 0 12px; font-size: 13.5px; }
  .solid { display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 50px; padding: 0 18px; border: 0; border-radius: var(--r); background: var(--accent); color: #fff; font-weight: 700; }
  .solid:hover:not(:disabled) { background: #cc5629; }
  .solid.wide { width: 100%; margin-top: 16px; }
  .seg { display: inline-flex; padding: 4px; border-radius: 99px; background: var(--s2); }
  .seg button { display: inline-flex; align-items: center; gap: 6px; min-height: 38px; padding: 0 16px; border: 0; border-radius: 99px; background: transparent; color: var(--ink-2); font-weight: 600; }
  .seg button.on { background: var(--ink); color: var(--bg); }
  .seg.full { display: flex; }
  .seg.full button { flex: 1; justify-content: center; }

  .floor { flex: 1; overflow-y: auto; padding: 20px 24px 40px; }
  .legend { display: flex; flex-wrap: wrap; gap: 16px; margin-bottom: 8px; font-size: 13px; color: var(--ink-2); }
  .legend span { display: flex; align-items: center; gap: 6px; }
  .sw { width: 12px; height: 12px; border-radius: 4px; }
  .sw.libre { background: var(--free); } .sw.ocupada { background: var(--busy); } .sw.listo { background: var(--ready); } .sw.cuenta { background: var(--bill); }
  .area h2 { margin: 22px 0 10px; font-size: 13px; text-transform: uppercase; letter-spacing: 0.12em; color: var(--ink-2); font-weight: 600; }
  .tables { display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 14px; }
  .tables.barra { grid-template-columns: repeat(auto-fill, minmax(110px, 140px)); }
  .tb { position: relative; display: flex; flex-direction: column; align-items: flex-start; gap: 4px; min-height: 118px; padding: 14px; border: 2px solid var(--line); border-radius: 18px; background: var(--s1); text-align: left; transition: transform 120ms, border-color 150ms; }
  .tb:hover { transform: translateY(-2px); }
  .tb.big { grid-column: span 2; }
  .tb.round { border-radius: 60px; align-items: center; justify-content: center; text-align: center; }
  .tb.libre { border-style: dashed; color: var(--ink-2); }
  .tb.ocupada { border-color: var(--busy); background: #2e1d14; }
  .tb.listo { border-color: var(--ready); background: #1d2817; }
  .tb.cuenta { border-color: var(--bill); background: #2c2611; }
  .tb.listo::after, .tb.cuenta::after { content: ''; position: absolute; top: 12px; right: 12px; width: 10px; height: 10px; border-radius: 50%; background: currentColor; animation: pulse 1.6s infinite; }
  .tb.listo::after { color: var(--ready); } .tb.cuenta::after { color: var(--bill); }
  @keyframes pulse { 50% { opacity: 0.3; } }
  .tb-id { font-weight: 800; font-size: 24px; letter-spacing: -0.02em; color: var(--ink); }
  .tb-meta { display: flex; align-items: center; gap: 4px; font-size: 12.5px; color: var(--ink-2); }
  .tb-total { font-size: 16px; font-weight: 500; color: var(--ink); }
  .tb-w { font-size: 12.5px; color: var(--ink-2); }

  .order { flex: 1; min-height: 0; display: grid; grid-template-columns: minmax(0, 1fr) 420px; }
  .menu { display: flex; flex-direction: column; min-height: 0; padding: 16px 20px 0; }
  .m-head { display: flex; align-items: center; gap: 14px; flex-wrap: wrap; }
  .seats { display: flex; gap: 6px; flex-wrap: wrap; }
  .seats button { width: 46px; height: 46px; border: 2px solid var(--line); border-radius: 50%; background: var(--s1); font: 500 14px var(--mono); }
  .seats button.on { border-color: var(--accent); background: var(--accent); color: #fff; }
  .add-seat { display: grid; place-items: center; border-style: dashed !important; }
  .cats { display: flex; gap: 6px; padding: 16px 0 12px; overflow-x: auto; scrollbar-width: none; }
  .cats button { flex: none; height: 40px; padding: 0 18px; border: 0; border-radius: 99px; background: var(--s2); color: var(--ink-2); font-weight: 600; }
  .cats button.on { background: var(--accent-2); color: var(--bg); }
  .dishes { flex: 1; overflow-y: auto; display: grid; grid-template-columns: repeat(auto-fill, minmax(190px, 1fr)); gap: 12px; align-content: start; padding-bottom: 24px; }
  .dish { display: flex; flex-direction: column; gap: 8px; min-height: 130px; padding: 14px; border: 1px solid var(--line); border-radius: var(--r); background: var(--s1); text-align: left; transition: border-color 120ms, transform 120ms; }
  .dish:hover { border-color: var(--accent); }
  .dish:active { transform: scale(0.98); }
  .d-st { display: flex; align-items: center; gap: 5px; font-size: 12px; color: var(--ink-2); }
  .d-name { flex: 1; font-weight: 700; font-size: 16px; line-height: 1.2; }
  .d-price { font-size: 15px; color: var(--accent-2); }

  .check { display: flex; flex-direction: column; min-height: 0; border-left: 1px solid var(--line); background: var(--s1); }
  .c-head { padding: 16px 18px; border-bottom: 1px solid var(--line); }
  .c-head h2 { margin: 0; font-size: 22px; font-weight: 800; }
  .c-head p { margin: 2px 0 0; color: var(--ink-2); font-size: 13.5px; }
  .c-items { flex: 1; overflow-y: auto; padding: 8px 12px; }
  .seat-block { padding: 8px 8px 10px; border-radius: var(--r); }
  .seat-block.cur { background: var(--s2); }
  .seat-block h3 { margin: 0 0 6px; font-size: 12px; text-transform: uppercase; letter-spacing: 0.1em; color: var(--ink-2); }
  .it { display: grid; grid-template-columns: 32px 1fr auto; gap: 8px; align-items: start; padding: 8px 0; border-top: 1px solid var(--line); }
  .it:first-of-type { border-top: 0; }
  .it.nuevo .it-main strong { color: var(--accent-2); }
  .it.entregado { opacity: 0.6; }
  .qty { color: var(--ink-2); padding-top: 1px; }
  .it-main { display: flex; flex-direction: column; }
  .it-main small { font-size: 12.5px; color: var(--ink-2); }
  .it-r { display: flex; flex-direction: column; align-items: flex-end; gap: 4px; font-size: 14px; }
  .chip { display: inline-flex; align-items: center; gap: 4px; padding: 3px 9px; border: 0; border-radius: 99px; background: var(--s2); color: var(--ink-2); font-size: 12px; font-weight: 600; }
  .seat-block.cur .chip { background: var(--bg); }
  .chip.go { background: var(--ready) !important; color: #11200b !important; }
  .none { margin: 4px 0; color: var(--ink-2); font-size: 13.5px; }
  .c-foot { padding: 14px 18px 18px; border-top: 1px solid var(--line); }
  .c-total { display: flex; justify-content: space-between; align-items: baseline; margin-bottom: 12px; }
  .c-total strong { font-size: 30px; }
  .c-acts { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }

  .kds { flex: 1; overflow-y: auto; padding: 18px 20px 40px; }
  .k-head { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 12px; margin-bottom: 16px; }
  .k-head p { margin: 0; color: var(--ink-2); font-size: 13px; }
  .k-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 14px; align-items: start; }
  .kt { display: flex; flex-direction: column; border-radius: var(--r); background: var(--s1); border-top: 6px solid var(--ready); overflow: hidden; }
  .kt.warn { border-top-color: var(--bill); }
  .kt.late { border-top-color: #e5484d; animation: late 1.2s infinite alternate; }
  @keyframes late { to { box-shadow: 0 0 0 3px #e5484d55; } }
  .kt header { display: flex; align-items: center; gap: 10px; padding: 12px 14px; background: var(--s2); }
  .kt header strong { font-size: 22px; font-weight: 800; }
  .kt header span { color: var(--ink-2); font-size: 13.5px; }
  .kt header .mono { margin-left: auto; display: flex; align-items: center; gap: 4px; color: var(--ink); font-size: 16px; }
  .kt ul { margin: 0; padding: 6px; list-style: none; }
  .kt li button { width: 100%; display: grid; grid-template-columns: 28px 1fr auto; gap: 8px; align-items: start; padding: 10px 8px; border: 0; border-radius: 8px; background: transparent; text-align: left; }
  .kt li button:hover { background: var(--s2); }
  .kt li span:nth-child(2) { display: flex; flex-direction: column; }
  .kt li small { color: var(--accent-2); font-size: 13px; }
  .kt li em { font-style: normal; font-size: 12px; color: var(--ink-2); }
  .kt li strong { font-size: 16px; }
  .kt li .mono { font-size: 18px; color: var(--accent-2); }
  .kt li.done { opacity: 0.45; }
  .kt li.done strong { text-decoration: line-through; }
  .bump { margin: 0 10px 10px; min-height: 48px; border: 0; border-radius: 10px; background: var(--ready); color: #11200b; font-weight: 700; display: flex; align-items: center; justify-content: center; gap: 6px; }
  .calm { color: var(--ink-2); font-size: 18px; }

  .sum { flex: 1; overflow-y: auto; padding: 20px 24px 40px; }
  .kpis { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; }
  .kpis div { padding: 16px 18px; border-radius: var(--r); background: var(--s1); display: flex; flex-direction: column; gap: 2px; }
  .kpis span, .kpis small { color: var(--ink-2); font-size: 13px; }
  .kpis strong { font-size: 28px; font-weight: 500; }
  .sum-cols { display: grid; grid-template-columns: 1.1fr 1fr 0.9fr; gap: 14px; margin-top: 14px; align-items: start; }
  .panel { padding: 16px 18px; border-radius: var(--r); background: var(--s1); }
  .panel h2 { margin: 0 0 10px; font-size: 16px; font-weight: 700; }
  .panel table { width: 100%; border-collapse: collapse; }
  .panel th { padding: 8px 4px; text-align: left; font-size: 12px; color: var(--ink-2); font-weight: 600; border-bottom: 1px solid var(--line); }
  .panel th.r { text-align: right; }
  .panel td { padding: 10px 4px; border-bottom: 1px solid var(--line); }
  .top { margin: 0; padding: 0; list-style: none; }
  .top li { display: grid; grid-template-columns: 20px 1fr 80px 30px; align-items: center; gap: 10px; padding: 8px 0; }
  .top li > span:first-child { color: var(--ink-2); }
  .bar-wrap { height: 8px; border-radius: 4px; background: var(--s2); overflow: hidden; }
  .bar-wrap i { display: block; height: 100%; background: var(--accent); border-radius: 4px; }
  .top strong { text-align: right; }
  .closed { margin: 0; padding: 0; list-style: none; }
  .closed li { display: grid; grid-template-columns: 40px 1fr auto; gap: 8px; padding: 9px 0; border-bottom: 1px solid var(--line); font-size: 14px; }
  .closed li span:nth-child(2) { color: var(--ink-2); }

  .toast { position: fixed; left: 50%; bottom: 24px; transform: translateX(-50%); z-index: 50; padding: 12px 18px; border-radius: var(--r); background: var(--ink); color: var(--bg); font-weight: 600; box-shadow: 0 10px 30px #0006; }
  .scrim { position: fixed; inset: 0; z-index: 40; display: grid; place-items: center; padding: 16px; background: #0009; }
  .dlg { width: min(100%, 460px); max-height: calc(100vh - 32px); overflow-y: auto; padding: 22px; border-radius: 18px; background: var(--s1); border: 1px solid var(--line); box-shadow: 0 30px 80px #000a; }
  .dlg.bill { width: min(100%, 860px); }
  .dlg-h { display: flex; justify-content: space-between; align-items: center; }
  .dlg-h h2 { margin: 0; font-size: 22px; font-weight: 800; }
  .sub { margin: 2px 0 0; color: var(--ink-2); }
  .lbl { display: block; margin: 16px 0 8px; font-size: 12px; text-transform: uppercase; letter-spacing: 0.1em; color: var(--ink-2); font-weight: 600; }
  .lbl.note input { display: block; width: 100%; margin-top: 8px; height: 46px; padding: 0 12px; border: 1px solid var(--line); border-radius: 10px; background: var(--bg); text-transform: none; letter-spacing: 0; font-size: 15px; font-weight: 400; }
  .opts { display: flex; flex-wrap: wrap; gap: 6px; }
  .opts button { min-height: 42px; padding: 0 14px; border: 1px solid var(--line); border-radius: 99px; background: transparent; font-weight: 600; font-size: 14px; }
  .opts button.on { border-color: var(--accent-2); background: var(--accent-2); color: var(--bg); }
  .opts button.no.on { border-color: #e5484d; background: #e5484d; color: #fff; }
  .opts .mono { font-size: 12.5px; opacity: 0.8; }
  .stepper { display: inline-flex; align-items: center; gap: 18px; }
  .stepper button { width: 48px; height: 48px; display: grid; place-items: center; border: 1px solid var(--line); border-radius: 50%; background: var(--s2); }
  .stepper strong { min-width: 36px; text-align: center; font-size: 26px; }
  .stepper.sm { gap: 10px; }
  .stepper.sm button { width: 40px; height: 40px; }
  .stepper.sm strong { font-size: 17px; min-width: 0; }
  .stepper.inline { margin-top: 10px; }
  .warn { margin: 8px 0 0; color: var(--bill); font-size: 13.5px; }
  .pk-foot { display: flex; justify-content: space-between; align-items: center; gap: 12px; margin-top: 20px; }
  .pk-foot .solid { flex: 1; }

  .b-grid { display: grid; grid-template-columns: 1fr 1.3fr; gap: 22px; margin-top: 14px; }
  .pre { padding: 16px; border-radius: 10px; background: #f4ede2; color: #2b241c; font-size: 13px; line-height: 1.6; align-self: start; }
  .pre div { display: flex; justify-content: space-between; gap: 10px; }
  .pre hr { border: 0; border-top: 1px dashed #a3937c; margin: 8px 0; }
  .pre .b-t { font-size: 16px; font-weight: 500; margin-top: 4px; }
  .pre .ghost { margin-top: 12px; width: 100%; border-color: #cbbda7; color: #2b241c; font-family: var(--sans); }
  .b-grid .lbl:first-child { margin-top: 0; }
  .parts { margin: 16px 0 0; padding: 0; list-style: none; }
  .parts li { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 10px; padding: 12px 0; border-top: 1px solid var(--line); }
  .parts li > span:first-child { display: flex; flex-direction: column; }
  .parts small { color: var(--ink-2); font-size: 12.5px; }
  .parts li.paid strong { color: var(--ready); }
  .pay-now { display: flex; flex-wrap: wrap; gap: 6px; width: 100%; }
  .pay-now input { flex: 1 1 150px; height: 40px; padding: 0 10px; border: 1px solid var(--line); border-radius: 8px; background: var(--bg); font-family: var(--mono); }
  .qc { display: flex; gap: 4px; }
  .qc button { height: 40px; padding: 0 8px; border: 1px solid var(--line); border-radius: 8px; background: var(--s2); font-size: 12.5px; }

  @media (max-width: 1000px) {
    .order { grid-template-columns: 1fr 360px; }
    .kpis { grid-template-columns: repeat(2, 1fr); }
    .sum-cols { grid-template-columns: 1fr; }
  }
  @media (max-width: 760px) {
    .bar { gap: 8px; padding: 0 10px; }
    .logo em, .stats, .bar nav span { display: none; }
    .bar nav { margin-left: auto; }
    .bar nav button { padding: 0 12px; }
    .floor, .kds, .sum { padding: 14px 12px 32px; }
    .tables { grid-template-columns: repeat(2, 1fr); }
    .tables.barra { grid-template-columns: repeat(3, 1fr); }
    .tb.big { grid-column: span 2; }
    .order { grid-template-columns: minmax(0, 1fr); grid-template-rows: minmax(0, 1fr) auto; }
    .menu { padding: 12px 12px 0; }
    .dishes { grid-template-columns: repeat(2, 1fr); }
    .dish { min-height: 110px; }
    .check { border-left: 0; border-top: 1px solid var(--line); max-height: 46vh; }
    .c-head { padding: 10px 14px; }
    .b-grid { grid-template-columns: 1fr; }
    .kpis strong { font-size: 22px; }
  }
  @media (prefers-reduced-motion: reduce) { .rst :global(*) { animation: none !important; transition: none !important; } }
</style>
