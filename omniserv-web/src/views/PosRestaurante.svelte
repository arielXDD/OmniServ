<script lang="ts">
  import { ArrowLeft, X, Plus, Minus, Check, Banknote, CreditCard, Printer, Wine, ChefHat, Clock } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, appLook, isDarkPaper, type Look } from '../lib/studioLook';
  import { money } from '../lib/format';
  import { totals, splitEven, tip, quickCash, toCents } from '../lib/posCalc';

  // Plantilla "Punto de venta de restaurante" como se trabaja en piso: el mesero ve el plano con las sillas
  // ocupadas, toma la orden por comensal y por tiempos, manda las entradas y "marcha" los fuertes cuando
  // la mesa va lista; cocina ve lo que marcha y lo que espera, y marca lo que se acabó. Datos de ejemplo.
  let { onBack }: { onBack: () => void } = $props();
  const m = (c: number) => money(c / 100);

  const featureCatalog = [
    { id: 'tiempos', label: 'Orden por tiempos (marchar)' },
    { id: 'cocina', label: 'Pantalla de cocina' },
    { id: 'dividir', label: 'Dividir la cuenta' },
    { id: 'propina', label: 'Propina sugerida' },
  ];
  const storageKey = 'omniserv.plantilla.pos-restaurante';
  const defaultLook: Look = {
    font: 'fraunces', palette: 'emerald', ink: '#14261d', paper: '#f2f4ef', accent: '#2f6b4f',
    radius: 14, mode: 'tablero', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: 'Brasa', tagline: 'Cocina de humo', logo: '', cover: '',
    features: { tiempos: true, cocina: true, dividir: true, propina: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }
  const L = $derived(appLook(look, look.theme === 'oscuro' || isDarkPaper(look.paper)));

  // ——— Menú ———
  type Extra = { name: string; price: number };
  type Dish = { id: string; name: string; course: 0 | 1 | 2 | 3; price: number; station: 'cocina' | 'barra'; pick?: { title: string; options: string[] }; extras?: Extra[]; without?: string[] };
  const menu: Dish[] = [
    { id: 'agua', name: 'Agua de jamaica', course: 0, price: 4500, station: 'barra' },
    { id: 'limonada', name: 'Limonada mineral', course: 0, price: 5500, station: 'barra', without: ['Azúcar'] },
    { id: 'cerveza', name: 'Cerveza de la casa', course: 0, price: 8500, station: 'barra', pick: { title: 'Estilo', options: ['Clara', 'IPA', 'Oscura'] } },
    { id: 'mezcal', name: 'Mezcal espadín', course: 0, price: 11000, station: 'barra' },
    { id: 'guac', name: 'Guacamole de molcajete', course: 1, price: 14500, station: 'cocina', extras: [{ name: 'Chicharrón', price: 3500 }], without: ['Cebolla', 'Serrano'] },
    { id: 'tostada', name: 'Tostada de atún', course: 1, price: 16500, station: 'cocina', without: ['Chipotle'] },
    { id: 'sopa', name: 'Sopa de tortilla', course: 1, price: 11000, station: 'cocina', without: ['Crema'] },
    { id: 'tuetanos', name: 'Tuétanos al carbón', course: 1, price: 18500, station: 'cocina' },
    { id: 'arrachera', name: 'Arrachera 300 g', course: 2, price: 32000, station: 'cocina', pick: { title: 'Término', options: ['Rojo', 'Medio', 'Tres cuartos', 'Bien cocido'] }, extras: [{ name: 'Cebollitas', price: 2500 }] },
    { id: 'pescado', name: 'Pescado zarandeado', course: 2, price: 34500, station: 'cocina', pick: { title: 'Guarnición', options: ['Arroz', 'Ensalada'] } },
    { id: 'pollo', name: 'Pollo al pastor', course: 2, price: 24500, station: 'cocina', without: ['Piña'] },
    { id: 'costilla', name: 'Costilla ahumada', course: 2, price: 38000, station: 'cocina' },
    { id: 'flan', name: 'Flan de cajeta', course: 3, price: 8500, station: 'cocina' },
    { id: 'churros', name: 'Churros con chocolate', course: 3, price: 9500, station: 'cocina' },
    { id: 'cafe', name: 'Café de olla', course: 3, price: 4000, station: 'barra' },
  ];
  const dish = (id: string) => menu.find((d) => d.id === id)!;
  const courseName = ['Bebidas', 'Entradas', 'Fuertes', 'Postres'];
  let soldOut = $state<string[]>(['tuetanos']);

  // ——— Mesas y órdenes ———
  type Status = 'nuevo' | 'espera' | 'cocina' | 'listo' | 'entregado';
  type Item = { uid: number; dishId: string; seat: number; qty: number; option?: string; extras: Extra[]; without: string[]; note: string; status: Status; sentAt?: number };
  type Table = { n: number; area: 'Salón' | 'Terraza'; shape: 'round' | 'rect'; seats: number; x: number; y: number; guests: number; waiter: string; openedAt?: number; fired: number; items: Item[]; bill?: boolean };
  const waiters = ['Andrea', 'Luis', 'Pamela'];
  let uid = 1;
  const ago = (min: number) => Date.now() - min * 60000;
  const it = (dishId: string, seat: number, status: Status, minsAgo: number, x: Partial<Item> = {}): Item =>
    ({ uid: uid++, dishId, seat, qty: 1, extras: [], without: [], note: '', status, sentAt: status === 'nuevo' ? undefined : ago(minsAgo), ...x });
  const T = (n: number, area: Table['area'], shape: Table['shape'], seats: number, x: number, y: number, rest: Partial<Table> = {}): Table =>
    ({ n, area, shape, seats, x, y, guests: 0, waiter: '', fired: 1, items: [], ...rest });

  let tables = $state<Table[]>([
    T(1, 'Salón', 'round', 2, 9, 22),
    T(2, 'Salón', 'round', 2, 9, 54, { guests: 2, waiter: 'Andrea', openedAt: ago(9), items: [it('limonada', 1, 'listo', 4), it('sopa', 2, 'cocina', 4, { without: ['Crema'] }), it('pollo', 1, 'espera', 4), it('arrachera', 2, 'espera', 4, { option: 'Medio' })] }),
    T(3, 'Salón', 'rect', 4, 27, 22, { guests: 3, waiter: 'Andrea', openedAt: ago(38), fired: 2, items: [
      it('guac', 1, 'entregado', 30), it('cerveza', 1, 'entregado', 34, { option: 'IPA' }), it('agua', 2, 'entregado', 34),
      it('arrachera', 2, 'cocina', 13, { option: 'Medio', extras: [{ name: 'Cebollitas', price: 2500 }] }), it('pescado', 3, 'cocina', 13, { option: 'Arroz' }), it('pollo', 1, 'listo', 13)] }),
    T(4, 'Salón', 'rect', 4, 27, 54),
    T(5, 'Salón', 'rect', 6, 49, 22, { guests: 5, waiter: 'Luis', openedAt: ago(74), fired: 3, bill: true, items: [
      it('tostada', 1, 'entregado', 66), it('tostada', 2, 'entregado', 66), it('costilla', 3, 'entregado', 48), it('arrachera', 4, 'entregado', 48, { option: 'Tres cuartos' }),
      it('pescado', 5, 'entregado', 48, { option: 'Ensalada' }), it('mezcal', 1, 'entregado', 70, { qty: 3 }), it('flan', 2, 'entregado', 12), it('cafe', 5, 'entregado', 12, { qty: 2 })] }),
    T(6, 'Salón', 'rect', 4, 49, 54, { guests: 4, waiter: 'Luis', openedAt: ago(31), items: [
      it('cerveza', 1, 'entregado', 28, { option: 'Clara', qty: 2 }), it('guac', 1, 'entregado', 22), it('sopa', 3, 'entregado', 22),
      it('costilla', 1, 'espera', 22), it('arrachera', 2, 'espera', 22, { option: 'Rojo' }), it('pollo', 3, 'espera', 22), it('pollo', 4, 'espera', 22)] }),
    T(7, 'Salón', 'round', 4, 18, 84),
    T(8, 'Salón', 'round', 4, 40, 84, { guests: 2, waiter: 'Pamela', openedAt: ago(3) }),
    T(9, 'Terraza', 'round', 2, 74, 22),
    T(10, 'Terraza', 'round', 2, 90, 22, { guests: 2, waiter: 'Pamela', openedAt: ago(19), items: [it('mezcal', 1, 'entregado', 17, { qty: 2 }), it('tostada', 1, 'cocina', 17), it('guac', 2, 'cocina', 17, { note: 'Al centro' })] }),
    T(11, 'Terraza', 'rect', 4, 82, 52),
    T(12, 'Terraza', 'rect', 6, 82, 82),
  ]);

  let clock = $state(Date.now());
  $effect(() => { const h = setInterval(() => (clock = Date.now()), 15000); return () => clearInterval(h); });
  const mins = (t?: number) => (t ? Math.max(0, Math.floor((clock - t) / 60000)) : 0);

  const optionPrice = (o?: string) => (o?.includes('+$') ? Number(o.split('+$')[1]) * 100 : 0);
  const itemCents = (i: Item) => (dish(i.dishId).price + optionPrice(i.option) + i.extras.reduce((s, e) => s + e.price, 0)) * i.qty;
  const tableCents = (tb: Table) => tb.items.reduce((s, i) => s + itemCents(i), 0);
  const held = (tb: Table) => tb.items.filter((i) => i.status === 'espera');
  // Toca marchar cuando lo ya mandado está servido y hay un tiempo esperando.
  const needsFire = (tb: Table) => held(tb).length > 0 && !tb.items.some((i) => i.status === 'cocina' || i.status === 'listo');
  type Mood = 'libre' | 'ocupada' | 'listo' | 'marchar' | 'cuenta';
  const mood = (tb: Table): Mood => !tb.guests ? 'libre' : tb.bill ? 'cuenta' : tb.items.some((i) => i.status === 'listo') ? 'listo' : on('tiempos') && needsFire(tb) ? 'marchar' : 'ocupada';
  const moodText: Record<Mood, string> = { libre: 'Libre', ocupada: 'Comiendo', listo: 'Platillo listo para llevar', marchar: 'Lista para el siguiente tiempo', cuenta: 'Pidió la cuenta' };

  // Sillas alrededor de la mesa, en % de la caja de la mesa.
  function chairs(tb: Table): { x: number; y: number }[] {
    if (tb.shape === 'round') return Array.from({ length: tb.seats }, (_, i) => { const a = (i / tb.seats) * Math.PI * 2 - Math.PI / 2; return { x: 50 + Math.cos(a) * 68, y: 50 + Math.sin(a) * 68 }; });
    const side = tb.seats / 2;
    return Array.from({ length: tb.seats }, (_, i) => ({ x: ((i % side) + 0.5) * (100 / side), y: i < side ? -22 : 122 }));
  }

  const attention = $derived(tables.filter((tb) => ['listo', 'marchar', 'cuenta'].includes(mood(tb)))
    .sort((a, b) => ['cuenta', 'listo', 'marchar'].indexOf(mood(a)) - ['cuenta', 'listo', 'marchar'].indexOf(mood(b))));

  type View = 'piso' | 'cocina' | 'cierre';
  let view = $state<View>('piso');
  let currentN = $state<number | null>(null);
  const cur = $derived(tables.find((t) => t.n === currentN) ?? null);
  let toast = $state('');
  function flash(t: string) { toast = t; setTimeout(() => { if (toast === t) toast = ''; }, 2600); }

  // ——— Abrir mesa ———
  let opening = $state<Table | null>(null);
  let openGuests = $state(2);
  let openWaiter = $state(waiters[0]);
  function tap(tb: Table) {
    if (!tb.guests) { opening = tb; openGuests = Math.min(2, tb.seats); openWaiter = waiters[0]; return; }
    currentN = tb.n; seat = 1; course = 1;
  }
  function openTable() {
    const tb = tables.find((t) => t.n === opening!.n)!;
    Object.assign(tb, { guests: openGuests, waiter: openWaiter, openedAt: Date.now(), items: [], fired: 1, bill: false });
    opening = null; tap(tb);
  }

  // ——— Comanda ———
  let seat = $state(1);
  let course = $state<0 | 1 | 2 | 3>(1);
  let picking = $state<Dish | null>(null);
  let pOption = $state('');
  let pExtras = $state<string[]>([]);
  let pWithout = $state<string[]>([]);
  let pNote = $state('');
  let pQty = $state(1);
  function choose(d: Dish) {
    if (soldOut.includes(d.id)) return;
    if (!d.pick && !d.extras && !d.without) { push(d, {}); return; }
    picking = d; pOption = d.pick?.options[0] ?? ''; pExtras = []; pWithout = []; pNote = ''; pQty = 1;
  }
  function push(d: Dish, x: Partial<Item>) { cur!.items.push({ uid: uid++, dishId: d.id, seat, qty: 1, extras: [], without: [], note: '', status: 'nuevo', ...x }); cur!.bill = false; }
  function confirmPick() {
    const d = picking!;
    push(d, { qty: pQty, option: pOption || undefined, extras: (d.extras ?? []).filter((e) => pExtras.includes(e.name)), without: [...pWithout], note: pNote.trim() });
    picking = null;
  }
  const toggle = (list: string[], v: string) => (list.includes(v) ? list.filter((x) => x !== v) : [...list, v]);
  const newOnes = $derived(cur ? cur.items.filter((i) => i.status === 'nuevo') : []);
  function send() {
    if (!cur || !newOnes.length) return;
    const at = Date.now(); let now = 0, later = 0;
    for (const i of cur.items) {
      if (i.status !== 'nuevo') continue;
      const goes = !on('tiempos') || dish(i.dishId).course <= Math.max(cur.fired, 1);
      i.status = goes ? 'cocina' : 'espera'; i.sentAt = at;
      if (goes) now++; else later++;
    }
    flash(later ? `Mesa ${cur.n}: ${now} marchan ya y ${later} esperan su tiempo.` : `Mesa ${cur.n}: ${now} ${now === 1 ? 'platillo enviado' : 'platillos enviados'}.`);
  }
  function fire(tb: Table) {
    const next = Math.min(...held(tb).map((i) => dish(i.dishId).course));
    tb.fired = next;
    const at = Date.now();
    for (const i of tb.items) if (i.status === 'espera' && dish(i.dishId).course <= next) { i.status = 'cocina'; i.sentAt = at; }
    flash(`Mesa ${tb.n}: marchan los ${courseName[next].toLowerCase()}.`);
  }
  const describe = (i: Item) => [i.option?.replace(/ \+\$\d+/, ''), ...i.extras.map((e) => `con ${e.name.toLowerCase()}`), ...i.without.map((w) => `sin ${w.toLowerCase()}`), i.note && `“${i.note}”`].filter(Boolean).join(', ');
  const stateText: Record<Status, string> = { nuevo: 'Por enviar', espera: 'Espera su tiempo', cocina: 'En cocina', listo: 'Listo', entregado: 'Servido' };

  // ——— Cocina ———
  let station = $state<'cocina' | 'barra'>('cocina');
  const tickets = $derived.by(() => {
    const out: { key: string; tb: Table; at: number; items: Item[] }[] = [];
    for (const tb of tables) {
      const g = new Map<number, Item[]>();
      for (const i of tb.items) if ((i.status === 'cocina' || i.status === 'listo') && dish(i.dishId).station === station && i.sentAt) g.set(i.sentAt, [...(g.get(i.sentAt) ?? []), i]);
      for (const [at, items] of g) if (items.some((i) => i.status === 'cocina')) out.push({ key: `${tb.n}-${at}`, tb, at, items });
    }
    return out.sort((a, b) => a.at - b.at);
  });
  const waiting = $derived(tables.filter((tb) => held(tb).some((i) => dish(i.dishId).station === station)));
  const age = (at: number) => (mins(at) >= 15 ? 'late' : mins(at) >= 10 ? 'warn' : '');
  const inKitchen = $derived(tables.reduce((s, tb) => s + tb.items.filter((i) => i.status === 'cocina').length, 0));

  // ——— Cuenta ———
  type Split = 'una' | 'comensal' | 'iguales';
  let billOpen = $state(false);
  let split = $state<Split>('una');
  let parts = $state(2);
  let tipPct = $state(10);
  let paid = $state<Record<string, { method: string; cents: number }>>({});
  let payingKey = $state<string | null>(null);
  let cash = $state('');
  const billT = $derived(cur ? totals(cur.items.map((i) => ({ priceCents: itemCents(i), qty: 1 }))) : totals([]));
  const shares = $derived.by(() => {
    if (!cur) return [] as { key: string; label: string; cents: number }[];
    if (split === 'una') return [{ key: 'todo', label: 'Toda la mesa', cents: billT.total }];
    if (split === 'iguales') return splitEven(billT.total, parts).map((c, i) => ({ key: `p${i}`, label: `Parte ${i + 1}`, cents: c }));
    return Array.from({ length: cur.guests }, (_, k) => k + 1).map((s) => ({ key: `c${s}`, label: `Comensal ${s}`, cents: cur!.items.filter((i) => i.seat === s).reduce((a, i) => a + itemCents(i), 0) })).filter((p) => p.cents);
  });
  const effTip = $derived(on('propina') ? tipPct : 0);
  const allPaid = $derived(shares.length > 0 && shares.every((p) => paid[p.key]));
  const locked = $derived(Object.keys(paid).length > 0);
  function openBill() { if (!cur?.items.length) return; cur.bill = true; billOpen = true; split = 'una'; paid = {}; tipPct = 10; parts = Math.max(2, cur.guests); payingKey = null; }
  function pay(method: 'Efectivo' | 'Tarjeta') {
    const p = shares.find((x) => x.key === payingKey)!;
    const due = p.cents + tip(p.cents, effTip);
    if (method === 'Efectivo' && toCents(cash) < due) { flash(`Faltan ${m(due - toCents(cash))}.`); return; }
    if (method === 'Efectivo' && toCents(cash) > due) flash(`Cambio: ${m(toCents(cash) - due)}`);
    paid[p.key] = { method, cents: due }; payingKey = null; cash = '';
  }
  type Closed = { n: number; waiter: string; cents: number; tipCents: number; dishes: [string, number][] };
  let closed = $state<Closed[]>([
    { n: 4, waiter: 'Andrea', cents: 84700, tipCents: 8470, dishes: [['arrachera', 2], ['cerveza', 4], ['guac', 1]] },
    { n: 9, waiter: 'Pamela', cents: 61000, tipCents: 9150, dishes: [['pescado', 1], ['pollo', 1], ['agua', 2], ['flan', 1]] },
    { n: 1, waiter: 'Luis', cents: 33000, tipCents: 3300, dishes: [['mezcal', 3]] },
    { n: 7, waiter: 'Andrea', cents: 104500, tipCents: 15675, dishes: [['costilla', 1], ['tostada', 2], ['churros', 2], ['cerveza', 3]] },
  ]);
  function release() {
    if (!cur || !allPaid) return;
    const sum = Object.values(paid).reduce((s, p) => s + p.cents, 0);
    closed.push({ n: cur.n, waiter: cur.waiter, cents: billT.total, tipCents: sum - billT.total, dishes: cur.items.map((i) => [i.dishId, i.qty] as [string, number]) });
    Object.assign(cur, { guests: 0, waiter: '', items: [], openedAt: undefined, bill: false, fired: 1 });
    billOpen = false; currentN = null; flash('Mesa cobrada y lista para los siguientes.');
  }
  const daySales = $derived(closed.reduce((s, b) => s + b.cents, 0));
  const dayTips = $derived(closed.reduce((s, b) => s + b.tipCents, 0));
  const byWaiter = $derived(waiters.map((w) => { const bs = closed.filter((b) => b.waiter === w); return { w, n: bs.length, cents: bs.reduce((s, b) => s + b.cents, 0), tip: bs.reduce((s, b) => s + b.tipCents, 0) }; }));
  const top = $derived.by(() => { const c = new Map<string, number>(); for (const b of closed) for (const [d, q] of b.dishes) c.set(d, (c.get(d) ?? 0) + q); return [...c].sort((a, b) => b[1] - a[1]).slice(0, 5); });
  const seated = $derived(tables.reduce((s, t) => s + t.guests, 0));
</script>

<div class="rst" class:modal={!!(cur || opening || picking || billOpen)} style={lookStyle(L)} {...lookData(L)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar restaurante" />

  <header class="bar">
    <button type="button" class="ico" onclick={onBack} aria-label="Volver a plantillas"><ArrowLeft size={18} /></button>
    <span class="brand">{#if look.logo}<img src={look.logo} alt="" />{/if}<strong>{look.businessName}</strong><em>{look.tagline}</em></span>
    <nav aria-label="Secciones">
      <button type="button" class:on={view === 'piso'} onclick={() => (view = 'piso')}>Piso</button>
      {#if on('cocina')}<button type="button" class:on={view === 'cocina'} onclick={() => (view = 'cocina')}>Cocina {#if inKitchen}<b>{inKitchen}</b>{/if}</button>{/if}
      <button type="button" class:on={view === 'cierre'} onclick={() => (view = 'cierre')}>Cierre</button>
    </nav>
  </header>

  {#if view === 'piso'}
    <main class="floor-wrap">
      <section class="floor-col">
        <div class="head-line">
          <span>{seated} comensales en {tables.filter((t) => t.guests).length} de {tables.length} mesas</span>
          <ul class="legend">
            <li><i class="lg ocupada"></i>Comiendo</li>
            <li><i class="lg listo"></i>Platillo listo</li>
          {#if on('tiempos')}<li><i class="lg marchar"></i>Toca marchar</li>{/if}
            <li><i class="lg cuenta"></i>Pidió la cuenta</li>
          </ul>
        </div>
        <div class="floor-scroll">
          <div class="floor" aria-label="Plano del restaurante">
            <span class="zone salon">Salón</span>
            <span class="zone terraza">Terraza</span>
            <i class="wall"></i>
            {#each tables as tb (tb.n)}
              {@const md = mood(tb)}
              <button type="button" class="tb {tb.shape} {md}" class:six={tb.seats >= 6} style="left:{tb.x}%; top:{tb.y}%"
                onclick={() => tap(tb)} aria-label="Mesa {tb.n}, {moodText[md]}{tb.guests ? `, ${tb.guests} personas` : ''}">
                {#each chairs(tb) as c, i (i)}<span class="chair" class:sat={i < tb.guests} style="left:{c.x}%; top:{c.y}%"></span>{/each}
                <span class="tn">{tb.n}</span>
                {#if tb.guests}<span class="tt num">{mins(tb.openedAt)}′</span>{/if}
              </button>
            {/each}
          </div>
        </div>
      </section>
      <aside class="todo">
        <h2>Atender ahora</h2>
        {#each attention as tb (tb.n)}
          {@const md = mood(tb)}
          <div class="todo-i {md}">
            <span class="todo-n">{tb.n}</span>
            <span><strong>{moodText[md]}</strong><small>{tb.waiter}, hace {mins(tb.openedAt)} min</small></span>
            {#if md === 'marchar'}<button type="button" class="ghost sm" onclick={() => fire(tb)}>Marchar</button>
            {:else}<button type="button" class="ghost sm" onclick={() => { tap(tb); if (md === 'cuenta') openBill(); }}>{md === 'cuenta' ? 'Cobrar' : 'Abrir'}</button>{/if}
          </div>
        {:else}
          <p class="soft">Todo en orden. Las mesas que necesiten algo aparecen aquí.</p>
        {/each}
      </aside>
    </main>

  {:else if view === 'cocina'}
    <main class="kds">
      <div class="kds-top">
        <div class="seg" role="radiogroup" aria-label="Estación">
          <button type="button" role="radio" aria-checked={station === 'cocina'} class:on={station === 'cocina'} onclick={() => (station = 'cocina')}><ChefHat size={16} /> Cocina</button>
          <button type="button" role="radio" aria-checked={station === 'barra'} class:on={station === 'barra'} onclick={() => (station = 'barra')}><Wine size={16} /> Barra</button>
        </div>
        <details class="eighty6">
          <summary>Se acabó ({soldOut.length})</summary>
          <div class="chips">
            {#each menu.filter((d) => d.station === station) as d (d.id)}
              <button type="button" class:on={soldOut.includes(d.id)} aria-pressed={soldOut.includes(d.id)} onclick={() => (soldOut = toggle(soldOut, d.id))}>{d.name}</button>
            {/each}
          </div>
        </details>
      </div>
      <div class="kds-grid">
        <section class="lane">
          <h2>Marchando <span class="soft">{tickets.length}</span></h2>
          <div class="tickets">
            {#each tickets as tk (tk.key)}
              <article class="kt {age(tk.at)}">
                <header><strong>Mesa {tk.tb.n}</strong><span class="soft">{tk.tb.waiter}</span><span class="num kt-t"><Clock size={14} />{mins(tk.at)}′</span></header>
                <ul>
                  {#each tk.items as i (i.uid)}
                    <li><button type="button" class:done={i.status === 'listo'} aria-pressed={i.status === 'listo'} onclick={() => (i.status = i.status === 'listo' ? 'cocina' : 'listo')}>
                      <b class="num">{i.qty}</b>
                      <span>{dish(i.dishId).name}{#if describe(i)}<small>{describe(i)}</small>{/if}</span>
                      <em>C{i.seat}</em>
                    </button></li>
                  {/each}
                </ul>
                <button type="button" class="bump" onclick={() => { for (const i of tk.items) if (i.status === 'cocina') i.status = 'listo'; }}><Check size={17} /> Listo para llevar</button>
              </article>
            {:else}
              <p class="soft">Nada en el fuego.</p>
            {/each}
          </div>
        </section>
        {#if on('tiempos')}
          <section class="lane wait">
            <h2>En espera <span class="soft">{waiting.length}</span></h2>
            <p class="soft small">Ya están pedidos; adelanta el mise en place. Se marchan desde el piso.</p>
            {#each waiting as tb (tb.n)}
              <div class="stub">
                <strong>Mesa {tb.n}</strong>
                <span>{held(tb).filter((i) => dish(i.dishId).station === station).map((i) => `${i.qty} ${dish(i.dishId).name}${i.option ? ` (${i.option})` : ''}`).join(', ')}</span>
              </div>
            {/each}
          </section>
        {/if}
      </div>
    </main>

  {:else}
    <main class="close">
      <div class="figs">
        <div><span>Vendido</span><strong class="num">{m(daySales)}</strong></div>
        <div><span>Propinas</span><strong class="num">{m(dayTips)}</strong></div>
        <div><span>Cuentas</span><strong class="num">{closed.length}</strong></div>
        <div><span>En mesas abiertas</span><strong class="num">{m(tables.reduce((s, t) => s + tableCents(t), 0))}</strong></div>
      </div>
      <div class="close-cols">
        <section>
          <h2>Meseros</h2>
          <table>
            <thead><tr><th>Mesero</th><th class="r">Mesas</th><th class="r">Venta</th><th class="r">Propina</th></tr></thead>
            <tbody>{#each byWaiter as w (w.w)}<tr><td>{w.w}</td><td class="r num">{w.n}</td><td class="r num">{m(w.cents)}</td><td class="r num">{m(w.tip)}</td></tr>{/each}</tbody>
          </table>
        </section>
        <section>
          <h2>Lo que más salió</h2>
          <ol class="top">{#each top as [id, n] (id)}<li><span>{dish(id).name}</span><span class="dots" aria-hidden="true">{'●'.repeat(n)}</span><b class="num">{n}</b></li>{/each}</ol>
        </section>
      </div>
    </main>
  {/if}

  {#if cur && !billOpen}
    <div class="sheet-scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) currentN = null; }}>
      <div class="sheet" role="dialog" aria-modal="true" aria-labelledby="mesa-t">
        <section class="carta">
          <div class="carta-h">
            <h2 id="mesa-t">Mesa {cur.n}</h2>
            <span class="soft">{cur.waiter}, {mins(cur.openedAt)} min</span>
            <button type="button" class="ico" onclick={() => (currentN = null)} aria-label="Cerrar mesa"><X size={18} /></button>
          </div>
          <div class="seats" role="radiogroup" aria-label="Comensal">
            {#each Array.from({ length: cur.guests }, (_, k) => k + 1) as s (s)}
              <button type="button" role="radio" aria-checked={seat === s} class:on={seat === s} onclick={() => (seat = s)}>{s}</button>
            {/each}
            <button type="button" class="add" onclick={() => { cur.guests++; seat = cur.guests; }} aria-label="Agregar comensal"><Plus size={15} /></button>
          </div>
          <div class="courses" role="tablist" aria-label="Tiempos del menú">
            {#each courseName as c, k (c)}
              <button type="button" role="tab" aria-selected={course === k} class:on={course === k} onclick={() => (course = k as 0 | 1 | 2 | 3)}>{c}</button>
            {/each}
          </div>
          <ul class="dishes">
            {#each menu.filter((d) => d.course === course) as d (d.id)}
              <li><button type="button" onclick={() => choose(d)} disabled={soldOut.includes(d.id)} class:out={soldOut.includes(d.id)}>
                <span>{d.name}</span>
                <span class="leader" aria-hidden="true"></span>
                <span class="num">{soldOut.includes(d.id) ? 'Se acabó' : m(d.price)}</span>
              </button></li>
            {/each}
          </ul>
        </section>
        <section class="orden">
          <div class="c-items">
            {#each [0, 1, 2, 3] as k (k)}
              {@const its = cur.items.filter((i) => dish(i.dishId).course === k)}
              {#if its.length}
                <h3>{courseName[k]}
                  {#if on('tiempos') && its.some((i) => i.status === 'espera')}<button type="button" class="ghost sm" onclick={() => fire(cur)}>Marchar</button>{/if}
                </h3>
                {#each its as i (i.uid)}
                  <div class="ci {i.status}">
                    <span class="seat num">{i.seat}</span>
                    <span class="ci-m">{i.qty > 1 ? `${i.qty} ` : ''}{dish(i.dishId).name}{#if describe(i)}<small>{describe(i)}</small>{/if}<small class="st">{stateText[i.status]}</small></span>
                    <span class="ci-r">
                      <span class="num">{m(itemCents(i))}</span>
                      {#if i.status === 'nuevo'}<button type="button" class="link" onclick={() => (cur.items = cur.items.filter((x) => x.uid !== i.uid))}>Quitar</button>
                      {:else if i.status === 'listo'}<button type="button" class="link strong" onclick={() => (i.status = 'entregado')}>Servido</button>{/if}
                    </span>
                  </div>
                {/each}
              {/if}
            {/each}
            {#if !cur.items.length}<p class="soft">Elige el comensal y toca un platillo de la carta.</p>{/if}
          </div>
          <div class="c-foot">
            <div class="c-sum"><span>Cuenta</span><strong class="num">{m(tableCents(cur))}</strong></div>
            <div class="c-acts">
              <button type="button" class="cta" onclick={send} disabled={!newOnes.length}>Enviar {newOnes.length ? newOnes.length : ''}</button>
              <button type="button" class="ghost" onclick={openBill} disabled={!cur.items.length || newOnes.length > 0}>Cuenta</button>
            </div>
          </div>
        </section>
      </div>
    </div>
  {/if}

  {#if opening}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) opening = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="op-t">
        <div class="dlg-h"><h2 id="op-t">Sentar en la mesa {opening.n}</h2><button type="button" class="ico" onclick={() => (opening = null)} aria-label="Cerrar"><X size={18} /></button></div>
        <div class="stepper">
          <button type="button" onclick={() => (openGuests = Math.max(1, openGuests - 1))} aria-label="Una persona menos"><Minus size={18} /></button>
          <strong class="num">{openGuests}</strong>
          <button type="button" onclick={() => (openGuests = Math.min(12, openGuests + 1))} aria-label="Una persona más"><Plus size={18} /></button>
          <span class="soft">{openGuests === 1 ? 'persona' : 'personas'}</span>
        </div>
        {#if openGuests > opening.seats}<p class="over-seat">Es mesa de {opening.seats}; junta otra o agrega sillas.</p>{/if}
        <div class="chips">
          {#each waiters as w (w)}<button type="button" class:on={openWaiter === w} aria-pressed={openWaiter === w} onclick={() => (openWaiter = w)}>{w}</button>{/each}
        </div>
        <button type="button" class="cta wide" onclick={openTable}>Sentar y tomar la orden</button>
      </div>
    </div>
  {/if}

  {#if picking}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) picking = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="pk-t">
        <div class="dlg-h"><h2 id="pk-t">{picking.name}</h2><button type="button" class="ico" onclick={() => (picking = null)} aria-label="Cerrar"><X size={18} /></button></div>
        <p class="soft">Para el comensal {seat}</p>
        {#if picking.pick}<h3>{picking.pick.title}</h3><div class="chips">{#each picking.pick.options as o (o)}<button type="button" class:on={pOption === o} aria-pressed={pOption === o} onclick={() => (pOption = o)}>{o}</button>{/each}</div>{/if}
        {#if picking.extras}<h3>Agregar</h3><div class="chips">{#each picking.extras as e (e.name)}<button type="button" class:on={pExtras.includes(e.name)} aria-pressed={pExtras.includes(e.name)} onclick={() => (pExtras = toggle(pExtras, e.name))}>{e.name} <small class="num">+{m(e.price)}</small></button>{/each}</div>{/if}
        {#if picking.without}<h3>Sin</h3><div class="chips">{#each picking.without as w (w)}<button type="button" class="no" class:on={pWithout.includes(w)} aria-pressed={pWithout.includes(w)} onclick={() => (pWithout = toggle(pWithout, w))}>{w}</button>{/each}</div>{/if}
        <label class="note">Nota para cocina<input bind:value={pNote} maxlength="60" placeholder="Alergia, al centro…" /></label>
        <div class="pk-foot">
          <div class="stepper sm">
            <button type="button" onclick={() => (pQty = Math.max(1, pQty - 1))} aria-label="Menos"><Minus size={16} /></button>
            <strong class="num">{pQty}</strong>
            <button type="button" onclick={() => pQty++} aria-label="Más"><Plus size={16} /></button>
          </div>
          <button type="button" class="cta" onclick={confirmPick}>Agregar <span class="num">{m((picking.price + optionPrice(pOption) + (picking.extras ?? []).filter((e) => pExtras.includes(e.name)).reduce((s, e) => s + e.price, 0)) * pQty)}</span></button>
        </div>
      </div>
    </div>
  {/if}

  {#if billOpen && cur}
    <div class="scrim" role="presentation">
      <div class="dlg bill" role="dialog" aria-modal="true" aria-labelledby="bl-t">
        <div class="dlg-h"><h2 id="bl-t">Cuenta de la mesa {cur.n}</h2><button type="button" class="ico" onclick={() => (billOpen = false)} aria-label="Cerrar"><X size={18} /></button></div>
        <div class="bill-grid">
          <div class="pre">
            {#each cur.items as i (i.uid)}<div><span>{i.qty} {dish(i.dishId).name}</span><span class="num">{m(itemCents(i))}</span></div>{/each}
            <hr />
            <div><span>Subtotal</span><span class="num">{m(billT.base)}</span></div>
            <div><span>IVA</span><span class="num">{m(billT.iva)}</span></div>
            <div class="pre-t"><span>Total</span><span class="num">{m(billT.total)}</span></div>
            <button type="button" class="ghost sm" onclick={() => window.print()}><Printer size={15} /> Imprimir</button>
          </div>
          <div>
            {#if on('dividir')}
              <div class="seg full" role="radiogroup" aria-label="Cómo pagan">
                {#each [['una', 'Una cuenta'], ['comensal', 'Por comensal'], ['iguales', 'Partes iguales']] as [k, l] (k)}
                  <button type="button" role="radio" aria-checked={split === k} class:on={split === k} disabled={locked} onclick={() => (split = k as Split)}>{l}</button>
                {/each}
              </div>
              {#if split === 'iguales'}
                <div class="stepper sm inline">
                  <button type="button" onclick={() => (parts = Math.max(2, parts - 1))} disabled={locked} aria-label="Menos partes"><Minus size={16} /></button>
                  <strong class="num">{parts}</strong>
                  <button type="button" onclick={() => (parts = Math.min(12, parts + 1))} disabled={locked} aria-label="Más partes"><Plus size={16} /></button>
                  <span class="soft">partes</span>
                </div>
              {/if}
            {/if}
            {#if on('propina')}
              <h3>Propina</h3>
              <div class="chips">{#each [0, 10, 15, 20] as p (p)}<button type="button" class:on={tipPct === p} aria-pressed={tipPct === p} onclick={() => (tipPct = p)}>{p ? `${p}%` : 'Sin propina'}</button>{/each}</div>
            {/if}
            <ul class="shares">
              {#each shares as p (p.key)}
                {@const done = paid[p.key]}
                {@const due = p.cents + tip(p.cents, effTip)}
                <li class:done={!!done}>
                  <span><strong>{p.label}</strong><small class="num">{m(p.cents)}{effTip ? ` y ${m(tip(p.cents, effTip))} de propina` : ''}</small></span>
                  {#if done}<span class="paid"><Check size={14} /> {done.method} {m(done.cents)}</span>
                  {:else if payingKey === p.key}
                    <span class="pay-now">
                      <input bind:value={cash} inputmode="decimal" placeholder="Efectivo recibido" aria-label="Efectivo recibido" />
                      {#each quickCash(due).slice(0, 3) as c (c)}<button type="button" class="ghost sm num" onclick={() => (cash = (c / 100).toFixed(2))}>{m(c)}</button>{/each}
                      <button type="button" class="ghost sm" onclick={() => pay('Efectivo')}><Banknote size={15} /> Efectivo</button>
                      <button type="button" class="ghost sm" onclick={() => pay('Tarjeta')}><CreditCard size={15} /> Tarjeta</button>
                    </span>
                  {:else}<button type="button" class="cta sm" onclick={() => { payingKey = p.key; cash = ''; }}>Cobrar <span class="num">{m(due)}</span></button>{/if}
                </li>
              {/each}
            </ul>
            <button type="button" class="cta wide" disabled={!allPaid} onclick={release}>Liberar la mesa</button>
          </div>
        </div>
      </div>
    </div>
  {/if}

  {#if toast}<div class="toast" role="status">{toast}</div>{/if}
</div>

<style>
  .rst {
    --busy: var(--ink); --ready: #d0892b; --fire: #3d7fc4; --bill: #b8463c;
    position: fixed; inset: 0; display: grid; grid-template-rows: auto minmax(0, 1fr); background: var(--paper); color: var(--ink); font-family: var(--font); line-height: 1.4; overflow: hidden;
  }
  .rst :global(*) { box-sizing: border-box; }
  .num { font-variant-numeric: tabular-nums lining-nums; }
  .soft { color: var(--muted); }
  .small { font-size: 0.85rem; }
  .r { text-align: right; }
  button, input { font: inherit; color: inherit; }
  input { padding: 0; box-shadow: none !important; border-radius: 0; }
  button { cursor: pointer; }
  button:disabled { opacity: 0.4; cursor: not-allowed; }
  :is(button, input, summary):focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

  .bar { display: flex; align-items: center; gap: 0.75rem; padding: 0.55rem 1.2rem; border-bottom: 1px solid var(--line); }
  .brand { display: flex; align-items: baseline; gap: 0.6rem; }
  .brand img { width: 30px; height: 30px; object-fit: contain; align-self: center; }
  .brand strong { font-size: 1.5rem; font-weight: 600; letter-spacing: -0.02em; }
  .brand em { color: var(--muted); }
  .bar nav { margin-left: auto; display: flex; gap: 0.2rem; }
  .bar nav button { display: inline-flex; align-items: center; gap: 0.4rem; min-height: 40px; padding: 0 1rem; border: 0; border-radius: 99px; background: none; color: var(--muted); }
  .bar nav button.on { background: var(--ink); color: var(--paper); }
  .bar nav b { min-width: 1.4rem; padding: 0 0.35rem; border-radius: 99px; background: var(--accent); color: var(--accent-ink); font-size: 0.78rem; line-height: 1.4rem; }
  .ico { width: 40px; height: 40px; flex: none; display: grid; place-items: center; border: 0; border-radius: 50%; background: none; color: var(--muted); }
  .ico:hover { background: var(--line); color: var(--ink); }
  .ghost { display: inline-flex; align-items: center; justify-content: center; gap: 0.4rem; min-height: 44px; padding: 0 1rem; border: 1px solid var(--line); border-radius: 99px; background: var(--surface); }
  .ghost:hover:not(:disabled) { border-color: var(--ink); }
  .ghost.sm, .cta.sm { min-height: 34px; padding: 0 0.8rem; font-size: 0.88rem; }
  .cta { display: inline-flex; align-items: center; justify-content: center; gap: 0.45rem; min-height: 50px; padding: 0 1.3rem; border: 1.5px solid var(--accent); border-radius: 99px; background: var(--btn-bg); color: var(--btn-fg); font-weight: 600; }
  .cta.wide { width: 100%; margin-top: 1.1rem; }
  .link { border: 0; padding: 0; background: none; color: var(--muted); text-decoration: underline; text-underline-offset: 3px; font-size: 0.85rem; }
  .link.strong { color: var(--accent); font-weight: 600; }
  h2 { margin: 0; font-size: 1.3rem; font-weight: 600; letter-spacing: -0.01em; }
  h3 { margin: 1.1rem 0 0.5rem; font-size: 0.95rem; font-weight: 600; }

  /* ——— Piso ——— */
  .floor-wrap { display: grid; grid-template-columns: minmax(0, 1fr) 300px; min-height: 0; }
  .floor-col { display: flex; flex-direction: column; min-height: 0; padding: 1rem 1.2rem 1.2rem; }
  .head-line { display: flex; flex-wrap: wrap; justify-content: space-between; gap: 0.6rem 1.5rem; margin: 0 0 0.8rem; color: var(--muted); }
  .floor-scroll { flex: 1; min-height: 0; overflow: auto; display: grid; place-items: center; }
  .floor { container-type: inline-size; position: relative; width: min(100%, calc((100vh - 200px) * 1.6)); min-width: 620px; aspect-ratio: 1.6; border: 1.5px solid var(--ink); border-radius: calc(var(--radius) * 1.5); background: var(--surface); }
  .zone { position: absolute; top: 2.5cqw; font-style: italic; color: var(--muted); font-size: 1.6cqw; }
  .zone.salon { left: 2.5cqw; } .zone.terraza { left: 64cqw; }
  .wall { position: absolute; left: 62%; top: 0; bottom: 0; border-left: 1.5px dashed var(--line); }
  .terraza ~ .wall { border-color: color-mix(in srgb, var(--ink) 25%, transparent); }
  .tb { position: absolute; transform: translate(-50%, -50%); display: grid; place-content: center; justify-items: center; width: 9cqw; height: 9cqw; border: 1.5px solid var(--ink); background: var(--paper); transition: transform 140ms; padding: 0; }
  .tb.rect { width: 13cqw; height: 8cqw; border-radius: calc(var(--radius) * 0.6); }
  .tb.rect.six { width: 18cqw; }
  .tb.round { border-radius: 50%; }
  .tb:hover { transform: translate(-50%, -50%) scale(1.04); }
  .tb.libre { border-style: dashed; border-color: color-mix(in srgb, var(--ink) 35%, transparent); }
  .tb.ocupada { background: var(--ink); color: var(--paper); }
  .tb.listo { background: var(--ready); border-color: var(--ready); color: #fff; }
  .tb.marchar { background: var(--fire); border-color: var(--fire); color: #fff; }
  .tb.cuenta { background: var(--bill); border-color: var(--bill); color: #fff; }
  .tn { font-size: 2.6cqw; font-weight: 600; line-height: 1; }
  .tt { font-size: 1.25cqw; opacity: 0.8; }
  .chair { position: absolute; width: 1.9cqw; height: 1.9cqw; border-radius: 50%; transform: translate(-50%, -50%); border: 1.5px solid color-mix(in srgb, var(--ink) 35%, transparent); background: var(--surface); }
  .chair.sat { background: var(--ink); border-color: var(--ink); }
  .tb.listo .chair.sat { background: var(--ready); border-color: var(--ready); }
  .tb.marchar .chair.sat { background: var(--fire); border-color: var(--fire); }
  .tb.cuenta .chair.sat { background: var(--bill); border-color: var(--bill); }
  .legend { display: flex; flex-wrap: wrap; gap: 1.2rem; margin: 0; padding: 0; list-style: none; color: var(--muted); font-size: 0.88rem; }
  .legend li { display: flex; align-items: center; gap: 0.4rem; }
  .lg { width: 12px; height: 12px; border-radius: 50%; }
  .lg.ocupada { background: var(--ink); } .lg.listo { background: var(--ready); } .lg.marchar { background: var(--fire); } .lg.cuenta { background: var(--bill); }
  .todo { overflow-y: auto; padding: 1.2rem 1.2rem 5rem; border-left: 1px solid var(--line); }
  .todo h2 { margin-bottom: 0.8rem; }
  .todo-i { display: grid; grid-template-columns: 2.4rem minmax(0, 1fr) auto; align-items: center; gap: 0.7rem; padding: 0.75rem 0; border-bottom: 1px solid var(--line); }
  .todo-i span:nth-child(2) { display: flex; flex-direction: column; }
  .todo-i small { color: var(--muted); font-size: 0.82rem; }
  .todo-n { width: 2.4rem; height: 2.4rem; display: grid; place-items: center; border-radius: 50%; color: #fff; font-weight: 600; }
  .todo-i.listo .todo-n { background: var(--ready); } .todo-i.marchar .todo-n { background: var(--fire); } .todo-i.cuenta .todo-n { background: var(--bill); }

  /* ——— Hoja de la mesa ——— */
  .sheet-scrim { position: fixed; inset: 0; z-index: 30; display: flex; justify-content: flex-end; background: color-mix(in srgb, var(--ink) 30%, transparent); }
  .sheet { width: min(100%, 980px); height: 100%; display: grid; grid-template-columns: minmax(0, 1.1fr) minmax(0, 1fr); background: var(--paper); box-shadow: -30px 0 60px #0003; animation: slide 200ms ease-out; }
  @keyframes slide { from { transform: translateX(40px); opacity: 0; } }
  .carta { display: flex; flex-direction: column; min-height: 0; padding: 1.2rem 1.4rem; overflow-y: auto; }
  .carta-h { display: flex; align-items: baseline; gap: 0.8rem; }
  .carta-h h2 { font-size: 2rem; }
  .carta-h .ico { margin-left: auto; align-self: center; }
  .seats { display: flex; flex-wrap: wrap; gap: 0.4rem; margin-top: 0.9rem; }
  .seats button { width: 44px; height: 44px; border: 1.5px solid var(--line); border-radius: 50%; background: var(--surface); font-weight: 600; }
  .seats button.on { border-color: var(--ink); background: var(--ink); color: var(--paper); }
  .seats .add { display: grid; place-items: center; border-style: dashed; }
  .courses { display: flex; gap: 1.2rem; margin: 1.2rem 0 0.4rem; border-bottom: 1px solid var(--line); overflow-x: auto; }
  .courses button { flex: none; padding: 0.5rem 0; border: 0; background: none; color: var(--muted); font-size: 1.05rem; }
  .courses button.on { color: var(--ink); box-shadow: inset 0 -2px 0 var(--accent); }
  .dishes { margin: 0; padding: 0; list-style: none; }
  .dishes button { width: 100%; display: flex; align-items: baseline; gap: 0.5rem; padding: 0.95rem 0; border: 0; border-bottom: 1px solid var(--line); background: none; text-align: left; font-size: 1.12rem; }
  .dishes button:hover:not(:disabled) { color: var(--accent); }
  .leader { flex: 1; border-bottom: 1.5px dotted var(--line); transform: translateY(-4px); }
  .dishes .out span:first-child { text-decoration: line-through; }
  .orden { display: flex; flex-direction: column; min-height: 0; border-left: 1px solid var(--line); background: var(--surface); }
  .c-items { flex: 1; overflow-y: auto; padding: 0.4rem 1.3rem 1rem; }
  .c-items h3 { display: flex; align-items: center; justify-content: space-between; }
  .ci { display: grid; grid-template-columns: 1.7rem minmax(0, 1fr) auto; gap: 0.6rem; align-items: start; padding: 0.55rem 0; border-top: 1px solid var(--line); }
  .seat { width: 1.7rem; height: 1.7rem; display: grid; place-items: center; border-radius: 50%; background: var(--line); font-size: 0.8rem; font-weight: 600; }
  .ci-m { display: flex; flex-direction: column; }
  .ci-m small { color: var(--muted); font-size: 0.85rem; }
  .ci-m .st { font-style: italic; }
  .ci.nuevo .ci-m { color: var(--accent); }
  .ci.espera .st { color: var(--fire); }
  .ci.listo .st { color: var(--ready); font-weight: 600; }
  .ci.entregado { opacity: 0.55; }
  .ci-r { display: flex; flex-direction: column; align-items: flex-end; gap: 0.2rem; }
  .c-foot { padding: 1rem 1.3rem 1.3rem; border-top: 1px solid var(--line); }
  .c-sum { display: flex; justify-content: space-between; align-items: baseline; margin-bottom: 0.8rem; }
  .c-sum strong { font-size: 1.9rem; font-weight: 600; }
  .c-acts { display: grid; grid-template-columns: 1.4fr 1fr; gap: 0.5rem; }

  /* ——— Cocina ——— */
  .kds { overflow-y: auto; padding: 1.2rem 1.2rem 5rem; }
  .kds-top { display: flex; flex-wrap: wrap; align-items: flex-start; gap: 1rem; margin-bottom: 1rem; }
  .eighty6 { margin-left: auto; max-width: 560px; }
  .eighty6 summary { cursor: pointer; min-height: 40px; display: flex; align-items: center; justify-content: flex-end; color: var(--bill); font-weight: 600; }
  .eighty6 .chips { justify-content: flex-end; margin-top: 0.5rem; }
  .kds-grid { display: grid; grid-template-columns: minmax(0, 1fr) 280px; gap: 1.4rem; align-items: start; }
  .lane h2 { margin-bottom: 0.8rem; }
  .tickets { display: grid; grid-template-columns: repeat(auto-fill, minmax(250px, 1fr)); gap: 0.9rem; }
  .kt { display: flex; flex-direction: column; border: 1.5px solid var(--ink); border-radius: var(--radius); background: var(--surface); overflow: hidden; }
  .kt.warn { border-color: var(--ready); box-shadow: inset 0 5px 0 var(--ready); }
  .kt.late { border-color: var(--bill); box-shadow: inset 0 5px 0 var(--bill); }
  .kt header { display: flex; align-items: baseline; gap: 0.6rem; padding: 0.8rem 0.9rem 0.4rem; }
  .kt header strong { font-size: 1.25rem; }
  .kt-t { margin-left: auto; display: inline-flex; align-items: center; gap: 0.25rem; font-size: 1.1rem; font-weight: 600; }
  .kt.late .kt-t { color: var(--bill); }
  .kt ul { margin: 0; padding: 0 0.4rem; list-style: none; }
  .kt li button { width: 100%; display: grid; grid-template-columns: 1.5rem minmax(0, 1fr) auto; gap: 0.5rem; padding: 0.55rem 0.5rem; border: 0; border-radius: calc(var(--radius) * 0.6); background: none; text-align: left; font-size: 1.05rem; }
  .kt li button:hover { background: var(--line); }
  .kt li span { display: flex; flex-direction: column; }
  .kt li small { color: var(--accent); font-size: 0.88rem; }
  .kt li em { color: var(--muted); font-size: 0.85rem; }
  .kt li .done { opacity: 0.4; text-decoration: line-through; }
  .bump { margin: 0.6rem; min-height: 46px; border: 0; border-radius: calc(var(--radius) * 0.8); background: var(--ink); color: var(--paper); display: flex; align-items: center; justify-content: center; gap: 0.4rem; font-weight: 600; }
  .wait { padding-left: 1.2rem; border-left: 1px dashed var(--line); }
  .stub { padding: 0.7rem 0; border-bottom: 1px dashed var(--line); display: flex; flex-direction: column; gap: 0.2rem; }
  .stub span { color: var(--muted); font-size: 0.92rem; }

  /* ——— Cierre ——— */
  .close { overflow-y: auto; padding: 1.6rem 1.4rem 5rem; }
  .figs { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); border-top: 1.5px solid var(--ink); border-bottom: 1px solid var(--line); }
  .figs div { display: flex; flex-direction: column; padding: 1rem 1rem 1.1rem 0; }
  .figs div + div { padding-left: 1rem; border-left: 1px solid var(--line); }
  .figs span { color: var(--muted); }
  .figs strong { font-size: clamp(1.6rem, 3vw, 2.4rem); font-weight: 600; letter-spacing: -0.02em; }
  .close-cols { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 2.4rem; margin-top: 1.8rem; }
  .close table { width: 100%; border-collapse: collapse; margin-top: 0.6rem; }
  .close th { padding: 0.5rem 0; text-align: left; color: var(--muted); font-weight: 400; border-bottom: 1px solid var(--line); }
  .close td { padding: 0.65rem 0; border-bottom: 1px solid var(--line); }
  .close th.r, .close td.r { text-align: right; }
  .top { margin: 0.6rem 0 0; padding: 0; list-style: none; }
  .top li { display: grid; grid-template-columns: minmax(0, 1fr) auto 2rem; gap: 0.8rem; padding: 0.55rem 0; border-bottom: 1px solid var(--line); }
  .dots { color: var(--accent); letter-spacing: 0.15em; font-size: 0.7rem; align-self: center; }
  .top b { text-align: right; }

  /* ——— Diálogos ——— */
  .scrim { position: fixed; inset: 0; z-index: 40; display: grid; place-items: center; padding: 1rem; background: color-mix(in srgb, var(--ink) 40%, transparent); }
  .dlg { width: min(100%, 460px); max-height: calc(100vh - 2rem); overflow-y: auto; padding: 1.5rem; border-radius: calc(var(--radius) * 1.3); background: var(--paper); box-shadow: 0 30px 80px #0004; }
  .dlg.bill { width: min(100%, 860px); }
  .dlg-h { display: flex; justify-content: space-between; align-items: center; gap: 1rem; }
  .stepper { display: flex; align-items: center; gap: 1rem; margin: 1.2rem 0; }
  .stepper button { width: 48px; height: 48px; display: grid; place-items: center; border: 1.5px solid var(--line); border-radius: 50%; background: var(--surface); }
  .stepper strong { min-width: 2rem; text-align: center; font-size: 2.2rem; font-weight: 600; }
  .stepper.sm { margin: 0; gap: 0.6rem; }
  .stepper.sm button { width: 40px; height: 40px; }
  .stepper.sm strong { font-size: 1.2rem; min-width: 1.4rem; }
  .stepper.inline { margin-top: 0.8rem; }
  .over-seat { margin: -0.4rem 0 0.8rem; color: var(--bill); }
  .chips { display: flex; flex-wrap: wrap; gap: 0.4rem; }
  .chips button { min-height: 42px; padding: 0 1rem; border: 1.5px solid var(--line); border-radius: 99px; background: var(--surface); }
  .chips button.on { border-color: var(--ink); background: var(--ink); color: var(--paper); }
  .chips button.no.on { border-color: var(--bill); background: var(--bill); color: #fff; }
  .chips small { opacity: 0.75; }
  .note { display: flex; flex-direction: column; gap: 0.35rem; margin-top: 1rem; color: var(--muted); }
  .note input { height: 46px; padding: 0 0.9rem; border: 1.5px solid var(--line); border-radius: calc(var(--radius) * 0.8); background: var(--surface); color: var(--ink); }
  .pk-foot { display: flex; align-items: center; gap: 1rem; margin-top: 1.3rem; }
  .pk-foot .cta { flex: 1; }
  .seg { display: inline-flex; padding: 0.25rem; border-radius: 99px; background: var(--line); }
  .seg button { display: inline-flex; align-items: center; gap: 0.35rem; min-height: 38px; padding: 0 1rem; border: 0; border-radius: 99px; background: none; }
  .seg button.on { background: var(--surface); box-shadow: 0 1px 3px #0002; }
  .seg.full { display: flex; }
  .seg.full button { flex: 1; justify-content: center; }
  .bill-grid { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1.3fr); gap: 1.6rem; margin-top: 1rem; }
  .pre { align-self: start; padding: 1rem 1.1rem; border: 1px solid var(--line); border-radius: calc(var(--radius) * 0.8); background: var(--surface); font-size: 0.95rem; }
  .pre div { display: flex; justify-content: space-between; gap: 0.8rem; padding: 0.15rem 0; }
  .pre hr { border: 0; border-top: 1px dashed var(--line); margin: 0.5rem 0; }
  .pre-t { font-size: 1.2rem; font-weight: 600; }
  .pre .ghost { margin-top: 0.8rem; width: 100%; }
  .shares { margin: 1.1rem 0 0; padding: 0; list-style: none; }
  .shares li { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 0.6rem; padding: 0.8rem 0; border-top: 1px solid var(--line); }
  .shares li > span:first-child { display: flex; flex-direction: column; }
  .shares small { color: var(--muted); }
  .paid { display: inline-flex; align-items: center; gap: 0.3rem; color: var(--accent); font-weight: 600; }
  .pay-now { display: flex; flex-wrap: wrap; gap: 0.35rem; width: 100%; }
  .pay-now input { flex: 1 1 140px; height: 38px; padding: 0 0.8rem; border: 1.5px solid var(--line); border-radius: 99px; background: var(--surface); }
  .toast { position: fixed; left: 50%; bottom: 1.4rem; transform: translateX(-50%); z-index: 60; max-width: min(92vw, 520px); padding: 0.8rem 1.2rem; border-radius: 99px; background: var(--ink); color: var(--paper); box-shadow: 0 10px 30px #0003; }

  @media (max-width: 1000px) {
    .floor-wrap { grid-template-columns: minmax(0, 1fr); grid-template-rows: minmax(0, 1fr) auto; }
    .todo { border-left: 0; border-top: 1px solid var(--line); max-height: 34vh; padding-bottom: 4.5rem; }
    .sheet { grid-template-columns: minmax(0, 1fr); grid-template-rows: minmax(0, 1fr) minmax(0, 0.9fr); }
    .orden { border-left: 0; border-top: 1px solid var(--line); }
    .kds-grid { grid-template-columns: minmax(0, 1fr); }
    .wait { padding-left: 0; border-left: 0; }
    .bill-grid { grid-template-columns: minmax(0, 1fr); }
  }
  @media (max-width: 640px) {
    .brand em { display: none; }
    .bar { padding: 0.5rem 0.7rem; }
    .bar nav button { padding: 0 0.7rem; }
    .floor-col { padding: 0.7rem; }
    .figs { grid-template-columns: repeat(2, minmax(0, 1fr)); }
    .figs div:nth-child(3) { padding-left: 0; border-left: 0; }
    .close-cols { grid-template-columns: minmax(0, 1fr); }
    .carta, .c-items { padding-left: 0.9rem; padding-right: 0.9rem; }
  }
  /* Con un diálogo abierto, el botón flotante de Personalizar no tapa sus acciones. */
  .rst.modal :global(.studio-launcher) { display: none; }
  @media (prefers-reduced-motion: reduce) { .rst :global(*) { animation: none !important; transition: none !important; } }
</style>
