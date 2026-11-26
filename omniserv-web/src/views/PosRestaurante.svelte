<script lang="ts">
  import {
    ArrowLeft, X, Plus, Minus, Check, Banknote, CreditCard, Printer, Wine, ChefHat, Clock, LayoutGrid,
    BarChart3, Search, Send, Flame, Users, CalendarClock, CircleCheck, Receipt,
  } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, appLook, type Look } from '../lib/studioLook';
  import { money } from '../lib/format';
  import { totals, splitEven, tip, quickCash, toCents } from '../lib/posCalc';

  // Plantilla "Punto de venta de restaurante" como se trabaja en piso: el mesero ve el plano con las sillas
  // ocupadas y las reservaciones, toma la orden por comensal y por tiempos, manda las entradas y "marcha" los
  // fuertes; cocina ve lo que marcha y lo que espera y marca lo que se acabó; la cuenta se divide como pida la
  // mesa. Datos de ejemplo; nada sale del navegador.
  let { onBack }: { onBack: () => void } = $props();
  const m = (c: number) => money(c / 100);
  const m0 = (c: number) => money(Math.round(c / 100)).replace(/\.00$/, '');

  const featureCatalog = [
    { id: 'tiempos', label: 'Orden por tiempos (marchar)' },
    { id: 'cocina', label: 'Pantalla de cocina' },
    { id: 'reservas', label: 'Reservaciones en el plano' },
    { id: 'dividir', label: 'Dividir la cuenta' },
    { id: 'propina', label: 'Propina sugerida' },
  ];
  const storageKey = 'omniserv.plantilla.pos-restaurante.v2';
  const defaultLook: Look = {
    font: 'newsreader', palette: 'custom', ink: '#ecebe6', paper: '#121413', accent: '#d6b47c',
    radius: 14, mode: 'tablero', theme: 'oscuro', density: 'comodo', buttons: 'relleno', shadow: 'suave',
    businessName: 'Brasa', tagline: 'Cocina de fuego', logo: '', cover: '',
    features: { tiempos: true, cocina: true, reservas: true, dividir: true, propina: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }
  // El tema elegido manda: la paleta por defecto es oscura y "Claro" la invierte.
  const L = $derived(appLook(look, look.theme === 'oscuro'));

  // ——— Carta ———
  type Extra = { name: string; price: number };
  type Dish = { id: string; name: string; desc: string; course: 0 | 1 | 2 | 3; price: number; station: 'cocina' | 'barra'; pick?: { title: string; options: string[] }; extras?: Extra[]; without?: string[] };
  const menu: Dish[] = [
    { id: 'agua', name: 'Agua de jamaica', desc: 'Flor de jamaica y piloncillo', course: 0, price: 4500, station: 'barra' },
    { id: 'limonada', name: 'Limonada mineral', desc: 'Limón real y hierbabuena', course: 0, price: 5500, station: 'barra', without: ['Azúcar'] },
    { id: 'cerveza', name: 'Cerveza de la casa', desc: 'Artesanal de barril', course: 0, price: 8500, station: 'barra', pick: { title: 'Estilo', options: ['Clara', 'IPA', 'Oscura'] } },
    { id: 'mezcal', name: 'Mezcal espadín', desc: 'Joven, Santiago Matatlán', course: 0, price: 11000, station: 'barra' },
    { id: 'guac', name: 'Guacamole de molcajete', desc: 'Serrano, cebolla y totopos', course: 1, price: 14500, station: 'cocina', extras: [{ name: 'Chicharrón', price: 3500 }], without: ['Cebolla', 'Serrano'] },
    { id: 'tostada', name: 'Tostada de atún', desc: 'Aguacate y mayonesa de chipotle', course: 1, price: 16500, station: 'cocina', without: ['Chipotle'] },
    { id: 'sopa', name: 'Sopa de tortilla', desc: 'Chile pasilla, crema y queso', course: 1, price: 11000, station: 'cocina', without: ['Crema'] },
    { id: 'tuetanos', name: 'Tuétanos al carbón', desc: 'Salsa verde tatemada', course: 1, price: 18500, station: 'cocina' },
    { id: 'arrachera', name: 'Arrachera 300 g', desc: 'Cebollitas y frijoles charros', course: 2, price: 32000, station: 'cocina', pick: { title: 'Término', options: ['Rojo', 'Medio', 'Tres cuartos', 'Bien cocido'] }, extras: [{ name: 'Cebollitas', price: 2500 }] },
    { id: 'pescado', name: 'Pescado zarandeado', desc: 'Pesca del día al carbón', course: 2, price: 34500, station: 'cocina', pick: { title: 'Guarnición', options: ['Arroz', 'Ensalada'] } },
    { id: 'pollo', name: 'Pollo al pastor', desc: 'Medio pollo, piña asada', course: 2, price: 24500, station: 'cocina', without: ['Piña'] },
    { id: 'costilla', name: 'Costilla ahumada', desc: 'Doce horas en leña de encino', course: 2, price: 38000, station: 'cocina' },
    { id: 'flan', name: 'Flan de cajeta', desc: 'Cajeta de Celaya', course: 3, price: 8500, station: 'cocina' },
    { id: 'churros', name: 'Churros', desc: 'Chocolate de metate', course: 3, price: 9500, station: 'cocina' },
    { id: 'cafe', name: 'Café de olla', desc: 'Canela y piloncillo', course: 3, price: 4000, station: 'barra' },
  ];
  const dish = (id: string) => menu.find((d) => d.id === id)!;
  const courseName = ['Bebidas', 'Entradas', 'Fuertes', 'Postres'];
  let soldOut = $state<string[]>(['tuetanos']);

  // ——— Mesas ———
  type Status = 'nuevo' | 'espera' | 'cocina' | 'listo' | 'entregado';
  type Item = { uid: number; dishId: string; seat: number; qty: number; option?: string; extras: Extra[]; without: string[]; note: string; status: Status; sentAt?: number };
  type Area = 'Salón' | 'Terraza' | 'Barra';
  type Table = { n: string; area: Area; shape: 'round' | 'rect' | 'stool'; seats: number; x: number; y: number; guests: number; waiter: string; openedAt?: number; fired: number; items: Item[]; bill?: boolean };
  const waiters = [{ id: 'Andrea', tone: '#d6b47c' }, { id: 'Luis', tone: '#8fb5e8' }, { id: 'Pamela', tone: '#d99ab0' }];
  const wTone = (w: string) => waiters.find((x) => x.id === w)?.tone ?? '#888';
  let uid = 1;
  const ago = (min: number) => Date.now() - min * 60000;
  const it = (dishId: string, seat: number, status: Status, minsAgo: number, x: Partial<Item> = {}): Item =>
    ({ uid: uid++, dishId, seat, qty: 1, extras: [], without: [], note: '', status, sentAt: status === 'nuevo' ? undefined : ago(minsAgo), ...x });
  const T = (n: string, area: Area, shape: Table['shape'], seats: number, x: number, y: number, rest: Partial<Table> = {}): Table =>
    ({ n, area, shape, seats, x, y, guests: 0, waiter: '', fired: 1, items: [], ...rest });

  let tables = $state<Table[]>([
    T('1', 'Salón', 'round', 2, 10, 20),
    T('2', 'Salón', 'round', 2, 10, 50, { guests: 2, waiter: 'Andrea', openedAt: ago(9), items: [it('limonada', 1, 'listo', 4), it('sopa', 2, 'cocina', 4, { without: ['Crema'] }), it('pollo', 1, 'espera', 4), it('arrachera', 2, 'espera', 4, { option: 'Medio' })] }),
    T('3', 'Salón', 'rect', 4, 27, 20, { guests: 3, waiter: 'Andrea', openedAt: ago(38), fired: 2, items: [
      it('guac', 1, 'entregado', 30), it('cerveza', 1, 'entregado', 34, { option: 'IPA' }), it('agua', 2, 'entregado', 34),
      it('arrachera', 2, 'cocina', 13, { option: 'Medio', extras: [{ name: 'Cebollitas', price: 2500 }] }), it('pescado', 3, 'cocina', 13, { option: 'Arroz' }), it('pollo', 1, 'listo', 13)] }),
    T('4', 'Salón', 'rect', 4, 27, 50),
    T('5', 'Salón', 'rect', 6, 47, 20, { guests: 5, waiter: 'Luis', openedAt: ago(74), fired: 3, bill: true, items: [
      it('tostada', 1, 'entregado', 66), it('tostada', 2, 'entregado', 66), it('costilla', 3, 'entregado', 48), it('arrachera', 4, 'entregado', 48, { option: 'Tres cuartos' }),
      it('pescado', 5, 'entregado', 48, { option: 'Ensalada' }), it('mezcal', 1, 'entregado', 70, { qty: 3 }), it('flan', 2, 'entregado', 12), it('cafe', 5, 'entregado', 12, { qty: 2 })] }),
    T('6', 'Salón', 'rect', 4, 47, 50, { guests: 4, waiter: 'Luis', openedAt: ago(31), items: [
      it('cerveza', 1, 'entregado', 28, { option: 'Clara', qty: 2 }), it('guac', 1, 'entregado', 22), it('sopa', 3, 'entregado', 22),
      it('costilla', 1, 'espera', 22), it('arrachera', 2, 'espera', 22, { option: 'Rojo' }), it('pollo', 3, 'espera', 22), it('pollo', 4, 'espera', 22)] }),
    T('7', 'Salón', 'round', 4, 17, 80),
    T('8', 'Salón', 'round', 4, 37, 80, { guests: 2, waiter: 'Pamela', openedAt: ago(3) }),
    T('9', 'Terraza', 'round', 4, 72, 20),
    T('10', 'Terraza', 'round', 2, 89, 20, { guests: 2, waiter: 'Pamela', openedAt: ago(19), items: [it('mezcal', 1, 'entregado', 17, { qty: 2 }), it('tostada', 1, 'cocina', 17), it('guac', 2, 'cocina', 17, { note: 'Al centro' })] }),
    T('11', 'Terraza', 'rect', 4, 80, 50),
    T('12', 'Terraza', 'rect', 6, 80, 80),
    T('B1', 'Barra', 'stool', 1, 57, 80, { guests: 1, waiter: 'Luis', openedAt: ago(15), items: [it('mezcal', 1, 'entregado', 14)] }),
    T('B2', 'Barra', 'stool', 1, 61, 80),
    T('B3', 'Barra', 'stool', 1, 65, 80),
  ]);
  type Res = { time: string; name: string; guests: number; table: string; note?: string; seated?: boolean };
  let reservations = $state<Res[]>([
    { time: '14:00', name: 'Familia Ortiz', guests: 4, table: '9', note: 'Cumpleaños, pastel propio' },
    { time: '14:30', name: 'Mtro. Salinas', guests: 2, table: '1' },
    { time: '15:00', name: 'Comida de Arcos MX', guests: 6, table: '12', note: 'Piden factura' },
  ]);
  const resOf = (n: string) => (on('reservas') ? reservations.find((r) => r.table === n && !r.seated) : undefined);

  let clock = $state(Date.now());
  $effect(() => { const h = setInterval(() => (clock = Date.now()), 15000); return () => clearInterval(h); });
  const mins = (t?: number) => (t ? Math.max(0, Math.floor((clock - t) / 60000)) : 0);

  const optionPrice = (o?: string) => (o?.includes('+$') ? Number(o.split('+$')[1]) * 100 : 0);
  const itemCents = (i: Item) => (dish(i.dishId).price + optionPrice(i.option) + i.extras.reduce((s, e) => s + e.price, 0)) * i.qty;
  const tableCents = (tb: Table) => tb.items.reduce((s, i) => s + itemCents(i), 0);
  const held = (tb: Table) => tb.items.filter((i) => i.status === 'espera');
  const needsFire = (tb: Table) => held(tb).length > 0 && !tb.items.some((i) => i.status === 'cocina' || i.status === 'listo');
  type Mood = 'libre' | 'ocupada' | 'listo' | 'marchar' | 'cuenta';
  const mood = (tb: Table): Mood => !tb.guests ? 'libre' : tb.bill ? 'cuenta' : tb.items.some((i) => i.status === 'listo') ? 'listo' : on('tiempos') && needsFire(tb) ? 'marchar' : 'ocupada';
  const moodText: Record<Mood, string> = { libre: 'Libre', ocupada: 'Comiendo', listo: 'Platillo listo para llevar', marchar: 'Lista para el siguiente tiempo', cuenta: 'Pidió la cuenta' };

  // Sillas alrededor de cada mesa, en % de su caja.
  function chairs(tb: Table): { x: number; y: number }[] {
    if (tb.shape === 'stool') return [];
    if (tb.shape === 'round') return Array.from({ length: tb.seats }, (_, i) => { const a = (i / tb.seats) * Math.PI * 2 - Math.PI / 2; return { x: 50 + Math.cos(a) * 70, y: 50 + Math.sin(a) * 70 }; });
    const side = tb.seats / 2;
    return Array.from({ length: tb.seats }, (_, i) => ({ x: ((i % side) + 0.5) * (100 / side), y: i < side ? -24 : 124 }));
  }

  // ——— Mesero y vista ———
  let me = $state('Andrea');
  let mine = $state(false);
  type View = 'piso' | 'cocina' | 'cierre';
  let view = $state<View>('piso');
  const attention = $derived(tables.filter((tb) => ['listo', 'marchar', 'cuenta'].includes(mood(tb)) && (!mine || tb.waiter === me))
    .sort((a, b) => ['cuenta', 'listo', 'marchar'].indexOf(mood(a)) - ['cuenta', 'listo', 'marchar'].indexOf(mood(b))));
  let currentN = $state<string | null>(null);
  const cur = $derived(tables.find((t) => t.n === currentN) ?? null);
  let toast = $state<{ text: string; ok?: boolean } | null>(null);
  function flash(text: string, ok = true) { toast = { text, ok }; setTimeout(() => { if (toast?.text === text) toast = null; }, 2800); }

  // ——— Sentar ———
  let opening = $state<Table | null>(null);
  let openGuests = $state(2);
  let openWaiter = $state('Andrea');
  let openRes = $state<Res | null>(null);
  function tap(tb: Table) {
    if (!tb.guests) { const r = resOf(tb.n); opening = tb; openRes = r ?? null; openGuests = r?.guests ?? Math.min(2, tb.seats); openWaiter = me; return; }
    currentN = tb.n; seat = 1; course = 1; q = '';
  }
  function seatRes(r: Res) { const tb = tables.find((t) => t.n === r.table)!; if (tb.guests) { flash(`La mesa ${tb.n} sigue ocupada.`, false); return; } tap(tb); }
  function openTable() {
    const tb = tables.find((t) => t.n === opening!.n)!;
    Object.assign(tb, { guests: openGuests, waiter: openWaiter, openedAt: Date.now(), items: [], fired: 1, bill: false });
    if (openRes) openRes.seated = true;
    opening = null; openRes = null; tap(tb);
  }

  // ——— Comanda ———
  let seat = $state(1);
  let course = $state<0 | 1 | 2 | 3>(1);
  let q = $state('');
  let picking = $state<Dish | null>(null);
  let pOption = $state('');
  let pExtras = $state<string[]>([]);
  let pWithout = $state<string[]>([]);
  let pNote = $state('');
  let pQty = $state(1);
  const menuShown = $derived(q.trim() ? menu.filter((d) => `${d.name} ${d.desc}`.toLowerCase().includes(q.trim().toLowerCase())) : menu.filter((d) => d.course === course));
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
  const stateText: Record<Status, string> = { nuevo: 'Por enviar', espera: 'Espera su tiempo', cocina: 'En cocina', listo: 'Listo, llevar', entregado: 'Servido' };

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
  const paidSum = $derived(Object.values(paid).reduce((s, p) => s + p.cents, 0));
  function openBill() { if (!cur?.items.length) return; cur.bill = true; billOpen = true; split = 'una'; paid = {}; tipPct = 10; parts = Math.max(2, cur.guests); payingKey = null; }
  function pay(method: 'Efectivo' | 'Tarjeta') {
    const p = shares.find((x) => x.key === payingKey)!;
    const due = p.cents + tip(p.cents, effTip);
    if (method === 'Efectivo' && toCents(cash) < due) { flash(`Faltan ${m(due - toCents(cash))}.`, false); return; }
    if (method === 'Efectivo' && toCents(cash) > due) flash(`Cambio: ${m(toCents(cash) - due)}`);
    paid[p.key] = { method, cents: due }; payingKey = null; cash = '';
  }
  type Closed = { n: string; waiter: string; cents: number; tipCents: number; guests: number; hour: number; dishes: [string, number][] };
  let closed = $state<Closed[]>([
    { n: '4', waiter: 'Andrea', cents: 84700, tipCents: 8470, guests: 3, hour: 13, dishes: [['arrachera', 2], ['cerveza', 4], ['guac', 1]] },
    { n: '9', waiter: 'Pamela', cents: 61000, tipCents: 9150, guests: 2, hour: 13, dishes: [['pescado', 1], ['pollo', 1], ['agua', 2], ['flan', 1]] },
    { n: 'B2', waiter: 'Luis', cents: 33000, tipCents: 3300, guests: 1, hour: 14, dishes: [['mezcal', 3]] },
    { n: '7', waiter: 'Andrea', cents: 104500, tipCents: 15675, guests: 4, hour: 14, dishes: [['costilla', 1], ['tostada', 2], ['churros', 2], ['cerveza', 3]] },
    { n: '1', waiter: 'Pamela', cents: 49500, tipCents: 7425, guests: 2, hour: 15, dishes: [['tostada', 1], ['pescado', 1]] },
  ]);
  function release() {
    if (!cur || !allPaid) return;
    closed.push({ n: cur.n, waiter: cur.waiter, cents: billT.total, tipCents: paidSum - billT.total, guests: cur.guests, hour: new Date().getHours(), dishes: cur.items.map((i) => [i.dishId, i.qty] as [string, number]) });
    Object.assign(cur, { guests: 0, waiter: '', items: [], openedAt: undefined, bill: false, fired: 1 });
    billOpen = false; currentN = null; flash('Mesa cobrada y lista para los siguientes.');
  }
  const daySales = $derived(closed.reduce((s, b) => s + b.cents, 0));
  const dayTips = $derived(closed.reduce((s, b) => s + b.tipCents, 0));
  const covers = $derived(closed.reduce((s, b) => s + b.guests, 0));
  const byHour = $derived([13, 14, 15, 16, 17, 18].map((h) => ({ h, cents: closed.filter((b) => b.hour === h).reduce((s, b) => s + b.cents, 0) })));
  const byWaiter = $derived(waiters.map((w) => { const bs = closed.filter((b) => b.waiter === w.id); return { ...w, n: bs.length, cents: bs.reduce((s, b) => s + b.cents, 0), tip: bs.reduce((s, b) => s + b.tipCents, 0) }; }));
  const top = $derived.by(() => { const c = new Map<string, number>(); for (const b of closed) for (const [d, n] of b.dishes) c.set(d, (c.get(d) ?? 0) + n); return [...c].sort((a, b) => b[1] - a[1]).slice(0, 5); });
  const seated = $derived(tables.reduce((s, t) => s + t.guests, 0));
  const openCents = $derived(tables.reduce((s, t) => s + tableCents(t), 0));
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Manrope:wght@400;500;600;700&display=swap" />
</svelte:head>
<svelte:window onkeydown={(e) => { if (e.key === 'Escape') { if (picking) picking = null; else if (billOpen) billOpen = false; else if (opening) opening = null; else currentN = null; } }} />

<div class="rst" class:modal={!!(cur || opening || picking)} style={lookStyle(L)} {...lookData(L)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar restaurante" />

  <aside class="rail">
    <button type="button" class="r-back" onclick={onBack} aria-label="Volver a plantillas"><ArrowLeft size={17} /></button>
    {#if look.logo}<img class="r-mark" src={look.logo} alt="" />{:else}<span class="r-mark">{look.businessName.slice(0, 1)}</span>{/if}
    <nav aria-label="Secciones">
      <button type="button" class:on={view === 'piso'} onclick={() => (view = 'piso')} aria-label="Piso"><LayoutGrid size={19} /><span>Piso</span></button>
      {#if on('cocina')}<button type="button" class:on={view === 'cocina'} onclick={() => (view = 'cocina')} aria-label="Cocina"><ChefHat size={19} /><span>Cocina</span>{#if inKitchen}<i>{inKitchen}</i>{/if}</button>{/if}
      <button type="button" class:on={view === 'cierre'} onclick={() => (view = 'cierre')} aria-label="Cierre"><BarChart3 size={19} /><span>Cierre</span></button>
    </nav>
    <div class="who" role="radiogroup" aria-label="Mesero en turno">
      {#each waiters as w (w.id)}
        <button type="button" role="radio" aria-checked={me === w.id} class:on={me === w.id} style="--t:{w.tone}" onclick={() => (me = w.id)} title={w.id}>{w.id.slice(0, 2)}</button>
      {/each}
    </div>
  </aside>

  {#if view === 'piso'}
    <main class="floor-main">
      <header class="bar">
        <div class="title">
          <h1>{look.businessName}</h1>
          <p class="soft">{look.tagline}</p>
        </div>
        <dl class="stats">
          <div><dt>Cubiertos</dt><dd>{seated}</dd></div>
          <div><dt>Mesas</dt><dd>{tables.filter((t) => t.guests).length}<small>/{tables.length}</small></dd></div>
          <div><dt>En mesas</dt><dd>{m0(openCents)}</dd></div>
          <div><dt>En cocina</dt><dd>{inKitchen}</dd></div>
        </dl>
        <label class="mine"><input type="checkbox" bind:checked={mine} /><span class="sw" aria-hidden="true"></span>Solo mis mesas</label>
      </header>

      <div class="plan-wrap">
        <div class="plan" aria-label="Plano del restaurante">
          <span class="zone z-salon">Salón</span>
          <span class="zone z-terraza">Terraza</span>
          <span class="zone z-barra">Barra</span>
          <i class="wall"></i>
          <i class="bar-top"></i>
          {#each tables as tb (tb.n)}
            {@const md = mood(tb)}
            {@const r = resOf(tb.n)}
            <button type="button" class="tb {tb.shape} {md}" class:six={tb.seats >= 6} class:dim={mine && tb.guests && tb.waiter !== me} class:res={!tb.guests && !!r}
              style="left:{tb.x}%; top:{tb.y}%; --w:{wTone(tb.waiter)}" onclick={() => tap(tb)}
              aria-label="Mesa {tb.n}, {moodText[md]}{tb.guests ? `, ${tb.guests} personas, ${tb.waiter}` : r ? `, reservada a las ${r.time}` : ''}">
              {#each chairs(tb) as c, i (i)}<span class="chair" class:sat={i < tb.guests} style="left:{c.x}%; top:{c.y}%"></span>{/each}
              <span class="tn">{tb.n}</span>
              {#if tb.guests && tb.shape !== 'stool'}<span class="tt">{mins(tb.openedAt)}′</span>{/if}
              {#if !tb.guests && r && tb.shape !== 'stool'}<span class="tt">{r.time}</span>{/if}
              {#if tb.guests}<span class="wdot" aria-hidden="true"></span>{/if}
            </button>
          {/each}
        </div>
      </div>
      <footer class="legend">
        <span><i class="lg ocupada"></i>Comiendo</span>
        <span><i class="lg listo"></i>Platillo listo</span>
        {#if on('tiempos')}<span><i class="lg marchar"></i>Toca marchar</span>{/if}
        <span><i class="lg cuenta"></i>Pidió la cuenta</span>
        {#if on('reservas')}<span><i class="lg res"></i>Reservada</span>{/if}
        <span class="lg-w">{#each waiters as w (w.id)}<i style="background:{w.tone}"></i>{w.id}{/each}</span>
      </footer>
    </main>

    <aside class="side">
      <section>
        <h2>Atender ahora</h2>
        {#each attention as tb (tb.n)}
          {@const md = mood(tb)}
          <div class="todo {md}">
            <span class="t-n">{tb.n}</span>
            <span class="t-t"><strong>{moodText[md]}</strong><small class="soft">{tb.waiter}, {mins(tb.openedAt)} min en mesa</small></span>
            {#if md === 'marchar'}<button type="button" class="btn sm" onclick={() => fire(tb)}><Flame size={14} /> Marchar</button>
            {:else}<button type="button" class="btn sm" onclick={() => { tap(tb); if (md === 'cuenta') openBill(); }}>{md === 'cuenta' ? 'Cobrar' : 'Abrir'}</button>{/if}
          </div>
        {:else}
          <p class="calm soft">Todo en orden. Las mesas que necesiten algo aparecen aquí.</p>
        {/each}
      </section>
      {#if on('reservas')}
        <section>
          <h2>Reservaciones</h2>
          {#each reservations.filter((r) => !r.seated) as r (r.time + r.name)}
            <div class="resv">
              <span class="r-time">{r.time}</span>
              <span class="t-t"><strong>{r.name}</strong><small class="soft">{r.guests} personas, mesa {r.table}{r.note ? `. ${r.note}` : ''}</small></span>
              <button type="button" class="btn ghost sm" onclick={() => seatRes(r)}>Sentar</button>
            </div>
          {:else}<p class="calm soft">Sin reservaciones pendientes.</p>{/each}
        </section>
      {/if}
    </aside>

  {:else if view === 'cocina'}
    <main class="kds">
      <header class="bar">
        <div class="title"><h1>Cocina</h1><p class="soft">{tickets.length} comandas al fuego, ámbar a los 10 minutos y rojo a los 15</p></div>
        <div class="seg" role="radiogroup" aria-label="Estación">
          <button type="button" role="radio" aria-checked={station === 'cocina'} class:on={station === 'cocina'} onclick={() => (station = 'cocina')}><ChefHat size={15} /> Cocina</button>
          <button type="button" role="radio" aria-checked={station === 'barra'} class:on={station === 'barra'} onclick={() => (station = 'barra')}><Wine size={15} /> Barra</button>
        </div>
      </header>
      <div class="kds-body">
        <section class="lane">
          <div class="tickets">
            {#each tickets as tk (tk.key)}
              {@const mn = mins(tk.at)}
              <article class="kt {age(tk.at)}">
                <header>
                  <span class="kt-n">{tk.tb.n}</span>
                  <span class="kt-w soft">{tk.tb.waiter}</span>
                  <span class="kt-t"><Clock size={13} /> {mn}′</span>
                </header>
                <span class="kt-bar"><i style="width:{Math.min(100, (mn / 15) * 100)}%"></i></span>
                <ul>
                  {#each tk.items as i (i.uid)}
                    <li><button type="button" class:done={i.status === 'listo'} aria-pressed={i.status === 'listo'} onclick={() => (i.status = i.status === 'listo' ? 'cocina' : 'listo')}>
                      <b>{i.qty}</b>
                      <span>{dish(i.dishId).name}{#if describe(i)}<small>{describe(i)}</small>{/if}</span>
                      <em>C{i.seat}</em>
                    </button></li>
                  {/each}
                </ul>
                <button type="button" class="bump" onclick={() => { for (const i of tk.items) if (i.status === 'cocina') i.status = 'listo'; }}><Check size={16} /> Listo para llevar</button>
              </article>
            {:else}
              <p class="calm soft">Nada en el fuego.</p>
            {/each}
          </div>
        </section>
        <aside class="kds-side">
          {#if on('tiempos')}
            <h2>En espera</h2>
            <p class="soft small">Ya pedidos; adelanta el mise en place. Se marchan desde el piso.</p>
            {#each waiting as tb (tb.n)}
              <div class="stub"><strong>Mesa {tb.n}</strong><span class="soft">{held(tb).filter((i) => dish(i.dishId).station === station).map((i) => `${i.qty} ${dish(i.dishId).name}${i.option ? ` (${i.option.toLowerCase()})` : ''}`).join(', ')}</span></div>
            {:else}<p class="calm soft">Nada en espera.</p>{/each}
          {/if}
          <h2 class="mt">Se acabó</h2>
          <div class="chips">
            {#each menu.filter((d) => d.station === station) as d (d.id)}
              <button type="button" class="no" class:on={soldOut.includes(d.id)} aria-pressed={soldOut.includes(d.id)} onclick={() => (soldOut = toggle(soldOut, d.id))}>{d.name}</button>
            {/each}
          </div>
        </aside>
      </div>
    </main>

  {:else}
    <main class="close">
      <header class="bar"><div class="title"><h1>Cierre del turno</h1><p class="soft">Cuentas cobradas hoy</p></div></header>
      <div class="close-body">
        <dl class="figs">
          <div><dt>Venta</dt><dd>{m0(daySales)}</dd></div>
          <div><dt>Cubiertos</dt><dd>{covers}</dd></div>
          <div><dt>Ticket por persona</dt><dd>{m0(covers ? daySales / covers : 0)}</dd></div>
          <div><dt>Propinas</dt><dd>{m0(dayTips)}<small> {daySales ? ((dayTips / daySales) * 100).toFixed(1) : 0}%</small></dd></div>
        </dl>
        <div class="close-grid">
          <section class="card">
            <h2>Venta por hora</h2>
            <div class="hours">
              {#each byHour as h (h.h)}
                {@const max = Math.max(...byHour.map((x) => x.cents), 1)}
                <div class="hcol"><span class="hv">{h.cents ? m0(h.cents) : ''}</span><i style="height:{(h.cents / max) * 100}%"></i><span class="hl">{h.h}:00</span></div>
              {/each}
            </div>
          </section>
          <section class="card">
            <h2>Meseros</h2>
            <ul class="waiters">
              {#each byWaiter as w (w.id)}
                <li><span class="w-av" style="--t:{w.tone}">{w.id.slice(0, 2)}</span><span class="t-t"><strong>{w.id}</strong><small class="soft">{w.n} {w.n === 1 ? 'mesa' : 'mesas'}, {m0(w.cents)}</small></span><span class="w-tip"><small class="soft">Propina</small>{m0(w.tip)}</span></li>
              {/each}
            </ul>
          </section>
          <section class="card">
            <h2>Lo que más salió</h2>
            <ol class="top">
              {#each top as [id, n] (id)}<li><span>{dish(id).name}</span><span class="tbar"><i style="width:{(n / top[0][1]) * 100}%"></i></span><b>{n}</b></li>{/each}
            </ol>
          </section>
        </div>
      </div>
    </main>
  {/if}

  {#if cur && !billOpen}
    <div class="sheet-scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) currentN = null; }}>
      <div class="sheet" role="dialog" aria-modal="true" aria-labelledby="mesa-t">
        <section class="carta">
          <header class="carta-h">
            <span class="big-n" id="mesa-t">Mesa {cur.n}</span>
            <span class="soft">{cur.waiter}, {cur.guests} {cur.guests === 1 ? 'persona' : 'personas'}, {mins(cur.openedAt)} min</span>
            <button type="button" class="ico" onclick={() => (currentN = null)} aria-label="Cerrar mesa"><X size={18} /></button>
          </header>
          <div class="seats" role="radiogroup" aria-label="Comensal">
            <span class="soft small">Comensal</span>
            {#each Array.from({ length: cur.guests }, (_, k) => k + 1) as s (s)}
              <button type="button" role="radio" aria-checked={seat === s} class:on={seat === s} onclick={() => (seat = s)}>{s}</button>
            {/each}
            <button type="button" class="add" onclick={() => { cur.guests++; seat = cur.guests; }} aria-label="Agregar comensal"><Plus size={14} /></button>
          </div>
          <div class="menu-tools">
            <div class="courses" role="tablist" aria-label="Tiempos">
              {#each courseName as c, k (c)}<button type="button" role="tab" aria-selected={course === k && !q} class:on={course === k && !q} onclick={() => { course = k as 0 | 1 | 2 | 3; q = ''; }}>{c}</button>{/each}
            </div>
            <label class="msearch"><Search size={15} /><span class="sr-only">Buscar en la carta</span><input bind:value={q} placeholder="Buscar" /></label>
          </div>
          <ul class="dishes">
            {#each menuShown as d (d.id)}
              {@const out = soldOut.includes(d.id)}
              <li><button type="button" onclick={() => choose(d)} disabled={out} class:out>
                <span class="d-t"><strong>{d.name}</strong><small>{d.desc}</small></span>
                <span class="leader" aria-hidden="true"></span>
                <span class="d-p">{out ? 'Se acabó' : m0(d.price)}</span>
              </button></li>
            {/each}
          </ul>
        </section>
        <section class="order">
          <div class="o-items">
            {#each [0, 1, 2, 3] as k (k)}
              {@const its = cur.items.filter((i) => dish(i.dishId).course === k)}
              {#if its.length}
                <h3>{courseName[k]}
                  {#if on('tiempos') && its.some((i) => i.status === 'espera')}<button type="button" class="btn sm fire" onclick={() => fire(cur)}><Flame size={13} /> Marchar</button>{/if}
                </h3>
                {#each its as i (i.uid)}
                  <div class="oi {i.status}">
                    <span class="seat-b">{i.seat}</span>
                    <span class="oi-m">
                      <strong>{i.qty > 1 ? `${i.qty} × ` : ''}{dish(i.dishId).name}</strong>
                      {#if describe(i)}<small>{describe(i)}</small>{/if}
                      <small class="st"><i></i>{stateText[i.status]}</small>
                    </span>
                    <span class="oi-r">
                      <span>{m0(itemCents(i))}</span>
                      {#if i.status === 'nuevo'}<button type="button" class="link" onclick={() => (cur.items = cur.items.filter((x) => x.uid !== i.uid))}>Quitar</button>
                      {:else if i.status === 'listo'}<button type="button" class="link strong" onclick={() => (i.status = 'entregado')}>Servido</button>{/if}
                    </span>
                  </div>
                {/each}
              {/if}
            {/each}
            {#if !cur.items.length}<div class="o-empty"><Receipt size={22} /><p>Elige el comensal y toca un platillo de la carta.</p></div>{/if}
          </div>
          <footer class="o-foot">
            <div class="o-sum"><span class="soft">Cuenta</span><strong>{m(tableCents(cur))}</strong></div>
            <div class="o-acts">
              <button type="button" class="btn primary" onclick={send} disabled={!newOnes.length}><Send size={15} /> Enviar{newOnes.length ? ` ${newOnes.length}` : ''}</button>
              <button type="button" class="btn" onclick={openBill} disabled={!cur.items.length || newOnes.length > 0}>Cuenta</button>
            </div>
          </footer>
        </section>
      </div>
    </div>
  {/if}

  {#if opening}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) opening = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="op-t">
        <div class="dlg-h"><h2 id="op-t">Mesa {opening.n}</h2><button type="button" class="ico" onclick={() => (opening = null)} aria-label="Cerrar"><X size={18} /></button></div>
        {#if openRes}<p class="res-note"><CalendarClock size={15} /> Reservación de {openRes.name} a las {openRes.time}{openRes.note ? `. ${openRes.note}` : ''}</p>{/if}
        <div class="stepper">
          <button type="button" onclick={() => (openGuests = Math.max(1, openGuests - 1))} aria-label="Una persona menos"><Minus size={18} /></button>
          <span><strong>{openGuests}</strong><small class="soft">{openGuests === 1 ? 'persona' : 'personas'}</small></span>
          <button type="button" onclick={() => (openGuests = Math.min(12, openGuests + 1))} aria-label="Una persona más"><Plus size={18} /></button>
        </div>
        {#if openGuests > opening.seats}<p class="over-seat">Es mesa de {opening.seats}; junta otra o agrega sillas.</p>{/if}
        <p class="lbl">Atiende</p>
        <div class="chips">
          {#each waiters as w (w.id)}<button type="button" class:on={openWaiter === w.id} aria-pressed={openWaiter === w.id} onclick={() => (openWaiter = w.id)}><i class="dotw" style="background:{w.tone}"></i>{w.id}</button>{/each}
        </div>
        <button type="button" class="btn primary wide" onclick={openTable}><Users size={16} /> Sentar y tomar la orden</button>
      </div>
    </div>
  {/if}

  {#if picking}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) picking = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="pk-t">
        <div class="dlg-h"><h2 id="pk-t">{picking.name}</h2><button type="button" class="ico" onclick={() => (picking = null)} aria-label="Cerrar"><X size={18} /></button></div>
        <p class="soft">{picking.desc}. Para el comensal {seat}.</p>
        {#if picking.pick}<p class="lbl">{picking.pick.title}</p><div class="chips">{#each picking.pick.options as o (o)}<button type="button" class:on={pOption === o} aria-pressed={pOption === o} onclick={() => (pOption = o)}>{o}</button>{/each}</div>{/if}
        {#if picking.extras}<p class="lbl">Agregar</p><div class="chips">{#each picking.extras as e (e.name)}<button type="button" class:on={pExtras.includes(e.name)} aria-pressed={pExtras.includes(e.name)} onclick={() => (pExtras = toggle(pExtras, e.name))}>{e.name} <small>+{m0(e.price)}</small></button>{/each}</div>{/if}
        {#if picking.without}<p class="lbl">Sin</p><div class="chips">{#each picking.without as w (w)}<button type="button" class="no" class:on={pWithout.includes(w)} aria-pressed={pWithout.includes(w)} onclick={() => (pWithout = toggle(pWithout, w))}>{w}</button>{/each}</div>{/if}
        <label class="note"><span class="lbl">Nota para cocina</span><input bind:value={pNote} maxlength="60" placeholder="Alergia, al centro, sin picante" /></label>
        <div class="pk-foot">
          <div class="stepper sm">
            <button type="button" onclick={() => (pQty = Math.max(1, pQty - 1))} aria-label="Menos"><Minus size={16} /></button>
            <span><strong>{pQty}</strong></span>
            <button type="button" onclick={() => pQty++} aria-label="Más"><Plus size={16} /></button>
          </div>
          <button type="button" class="btn primary" onclick={confirmPick}>Agregar {m0((picking.price + optionPrice(pOption) + (picking.extras ?? []).filter((e) => pExtras.includes(e.name)).reduce((s, e) => s + e.price, 0)) * pQty)}</button>
        </div>
      </div>
    </div>
  {/if}

  {#if billOpen && cur}
    <div class="scrim" role="presentation">
      <div class="bill" role="dialog" aria-modal="true" aria-labelledby="bl-t">
        <section class="b-l">
          <div class="dlg-h"><h2 id="bl-t">Cuenta de la mesa {cur.n}</h2><button type="button" class="ico" onclick={() => (billOpen = false)} aria-label="Cerrar"><X size={18} /></button></div>
          {#if on('dividir')}
            <div class="seg wide" role="radiogroup" aria-label="Cómo pagan">
              {#each [['una', 'Una cuenta'], ['comensal', 'Por comensal'], ['iguales', 'Partes iguales']] as [k, l] (k)}
                <button type="button" role="radio" aria-checked={split === k} class:on={split === k} disabled={locked} onclick={() => (split = k as Split)}>{l}</button>
              {/each}
            </div>
            {#if split === 'iguales'}
              <div class="stepper sm inline">
                <button type="button" onclick={() => (parts = Math.max(2, parts - 1))} disabled={locked} aria-label="Menos partes"><Minus size={16} /></button>
                <span><strong>{parts}</strong><small class="soft">partes</small></span>
                <button type="button" onclick={() => (parts = Math.min(12, parts + 1))} disabled={locked} aria-label="Más partes"><Plus size={16} /></button>
              </div>
            {/if}
          {/if}
          {#if on('propina')}
            <p class="lbl">Propina</p>
            <div class="chips">{#each [0, 10, 15, 20] as p (p)}<button type="button" class:on={tipPct === p} aria-pressed={tipPct === p} onclick={() => (tipPct = p)}>{p ? `${p}%` : 'Sin propina'}</button>{/each}</div>
          {/if}
          <ul class="shares">
            {#each shares as p (p.key)}
              {@const done = paid[p.key]}
              {@const due = p.cents + tip(p.cents, effTip)}
              <li class:done={!!done}>
                <span class="t-t"><strong>{p.label}</strong><small class="soft">{m(p.cents)}{effTip ? ` y ${m(tip(p.cents, effTip))} de propina` : ''}</small></span>
                {#if done}<span class="paid"><CircleCheck size={15} /> {done.method} {m(done.cents)}</span>
                {:else if payingKey === p.key}
                  <span class="pay-now">
                    <input bind:value={cash} inputmode="decimal" placeholder="Efectivo recibido" aria-label="Efectivo recibido" />
                    {#each quickCash(due).slice(0, 3) as c (c)}<button type="button" class="btn ghost sm" onclick={() => (cash = (c / 100).toFixed(2))}>{m0(c)}</button>{/each}
                    <button type="button" class="btn sm" onclick={() => pay('Efectivo')}><Banknote size={14} /> Efectivo</button>
                    <button type="button" class="btn sm" onclick={() => pay('Tarjeta')}><CreditCard size={14} /> Tarjeta</button>
                  </span>
                {:else}<button type="button" class="btn primary sm" onclick={() => { payingKey = p.key; cash = ''; }}>Cobrar {m(due)}</button>{/if}
              </li>
            {/each}
          </ul>
        </section>
        <section class="b-r">
          <div class="receipt">
            <p class="rc-h">{look.businessName}</p>
            <p class="rc-s">Mesa {cur.n}, {cur.guests} {cur.guests === 1 ? 'persona' : 'personas'}, atendió {cur.waiter}</p>
            <div class="rc-lines">{#each cur.items as i (i.uid)}<div><span>{i.qty} {dish(i.dishId).name}</span><span>{m(itemCents(i))}</span></div>{/each}</div>
            <div class="rc-tot">
              <div><span>Subtotal</span><span>{m(billT.base)}</span></div>
              <div><span>IVA</span><span>{m(billT.iva)}</span></div>
              <div class="big"><span>Total</span><span>{m(billT.total)}</span></div>
              {#if paidSum}<div><span>Cobrado con propina</span><span>{m(paidSum)}</span></div>{/if}
            </div>
            <button type="button" class="btn ghost sm" onclick={() => window.print()}><Printer size={14} /> Imprimir</button>
          </div>
          <button type="button" class="btn primary wide" disabled={!allPaid} onclick={release}>Liberar la mesa</button>
        </section>
      </div>
    </div>
  {/if}

  {#if toast}<div class="toast" class:bad={!toast.ok} role="status">{#if toast.ok}<CircleCheck size={16} />{/if}{toast.text}</div>{/if}
</div>

<style>
  .rst {
    --ui: 'Manrope', system-ui, sans-serif;
    --ready: #8cc79b; --fire: #8fb5e8; --bill: #e7b15f; --bad: #ef8a7a;
    --card: var(--surface); --sunk: color-mix(in srgb, var(--ink) 5%, var(--paper)); --hair: color-mix(in srgb, var(--ink) 9%, transparent);
    position: fixed; inset: 0; display: grid; grid-template-columns: 84px minmax(0, 1fr) 340px; background: var(--paper); color: var(--ink);
    font: 400 0.92rem/1.45 var(--ui); overflow: hidden; -webkit-font-smoothing: antialiased;
  }
  .rst :global(*) { box-sizing: border-box; }
  .soft { color: var(--muted); }
  .small { font-size: 0.82rem; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }
  button, input { font: inherit; color: inherit; }
  input { padding: 0; box-shadow: none !important; }
  button { cursor: pointer; }
  button:disabled { opacity: 0.35; cursor: not-allowed; }
  :is(button, input):focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
  h1, h2, .big-n, .tn, .stats dd, .figs dd, .o-sum strong, .r-time, .t-n, .kt-n, .d-p, .rc-h, .stepper strong { font-family: var(--font); font-weight: 400; letter-spacing: -0.01em; }
  h1 { margin: 0; font-size: 1.9rem; line-height: 1.05; }
  h2 { margin: 0 0 0.9rem; font-size: 1.25rem; }
  h3 { display: flex; align-items: center; justify-content: space-between; margin: 1.2rem 0 0.4rem; font-size: 0.78rem; font-weight: 600; letter-spacing: 0.02em; color: var(--muted); }
  .ico { width: 36px; height: 36px; flex: none; display: grid; place-items: center; border: 0; border-radius: 50%; background: none; color: var(--muted); }
  .ico:hover { background: var(--sunk); color: var(--ink); }
  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 0.4rem; min-height: 42px; padding: 0 1.05rem; border: 1px solid var(--line); border-radius: 99px; background: var(--card); font-weight: 600; white-space: nowrap; transition: transform 140ms, border-color 140ms, background 140ms; }
  .btn:hover:not(:disabled) { border-color: color-mix(in srgb, var(--ink) 35%, transparent); }
  .btn.primary { border-color: var(--accent); background: var(--btn-bg); color: var(--btn-fg); }
  .btn.primary:hover:not(:disabled) { transform: translateY(-1px); }
  .btn.ghost { background: transparent; }
  .btn.sm { min-height: 32px; padding: 0 0.8rem; font-size: 0.8rem; }
  .btn.fire { border-color: color-mix(in srgb, var(--fire) 45%, transparent); color: var(--fire); }
  .btn.wide { width: 100%; min-height: 50px; margin-top: 1.3rem; font-size: 0.98rem; }
  .link { border: 0; padding: 0; background: none; color: var(--muted); font-size: 0.78rem; text-decoration: underline; text-underline-offset: 3px; }
  .link.strong { color: var(--ready); font-weight: 700; }

  /* ——— Riel ——— */
  .rail { display: flex; flex-direction: column; align-items: center; gap: 1rem; padding: 0.9rem 0; border-right: 1px solid var(--hair); background: var(--sunk); }
  .r-back { width: 34px; height: 34px; display: grid; place-items: center; border: 0; border-radius: 50%; background: none; color: var(--muted); }
  .r-back:hover { background: var(--line); color: var(--ink); }
  .r-mark { width: 44px; height: 44px; display: grid; place-items: center; border-radius: 14px; background: var(--accent); color: var(--accent-ink); font: 400 1.6rem/1 var(--font); object-fit: contain; }
  .rail nav { display: grid; gap: 0.4rem; margin-top: 0.6rem; }
  .rail nav button { position: relative; width: 64px; display: flex; flex-direction: column; align-items: center; gap: 0.25rem; padding: 0.6rem 0 0.5rem; border: 0; border-radius: 14px; background: none; color: var(--muted); font-size: 0.7rem; font-weight: 600; }
  .rail nav button:hover { color: var(--ink); background: var(--line); }
  .rail nav button.on { background: var(--card); color: var(--ink); box-shadow: 0 1px 0 var(--hair) inset, 0 8px 20px -12px #000; }
  .rail nav i { position: absolute; top: 4px; right: 8px; min-width: 18px; padding: 0 4px; border-radius: 99px; background: var(--accent); color: var(--accent-ink); font: 700 0.66rem/18px var(--ui); font-style: normal; }
  .who { margin-top: auto; display: grid; gap: 0.45rem; padding-bottom: 4rem; }
  .who button { width: 40px; height: 40px; border: 2px solid transparent; border-radius: 50%; background: color-mix(in srgb, var(--t) 22%, var(--card)); color: var(--t); font-size: 0.72rem; font-weight: 700; }
  .who button.on { border-color: var(--t); box-shadow: 0 0 0 3px color-mix(in srgb, var(--t) 25%, transparent); }

  /* ——— Piso ——— */
  .floor-main, .kds, .close { display: flex; flex-direction: column; min-width: 0; min-height: 0; }
  .kds, .close { grid-column: 2 / -1; }
  .bar { display: flex; flex-wrap: wrap; align-items: flex-end; gap: 1rem 2rem; padding: 1.4rem 1.8rem 1rem; }
  .title p { margin: 0.25rem 0 0; font-size: 0.86rem; }
  .stats { display: flex; gap: 1.8rem; margin: 0 0 0 auto; }
  .stats dt { color: var(--muted); font-size: 0.72rem; font-weight: 600; }
  .stats dd { margin: 0.1rem 0 0; font-size: 1.55rem; line-height: 1; }
  .stats small { color: var(--muted); font-size: 0.95rem; }
  .mine { display: inline-flex; align-items: center; gap: 0.55rem; font-size: 0.84rem; font-weight: 600; cursor: pointer; }
  .mine input { position: absolute; opacity: 0; }
  .sw { position: relative; width: 36px; height: 20px; border-radius: 99px; background: var(--line); transition: background 160ms; }
  .sw::after { content: ''; position: absolute; top: 2px; left: 2px; width: 16px; height: 16px; border-radius: 50%; background: var(--ink); transition: transform 160ms; }
  .mine input:checked + .sw { background: var(--accent); }
  .mine input:checked + .sw::after { transform: translateX(16px); background: var(--accent-ink); }
  .mine input:focus-visible + .sw { outline: 2px solid var(--accent); outline-offset: 2px; }
  .plan-wrap { flex: 1; min-height: 0; overflow: auto; display: grid; place-items: center; padding: 0.4rem 1.8rem; }
  .plan { container-type: inline-size; position: relative; width: min(100%, calc((100vh - 230px) * 1.7)); min-width: 640px; aspect-ratio: 1.7; border-radius: 22px;
    background: radial-gradient(circle, var(--hair) 1px, transparent 1.2px) 0 0 / 22px 22px, var(--card); box-shadow: inset 0 0 0 1px var(--hair), 0 30px 60px -40px #000; }
  .zone { position: absolute; top: 2.6cqw; color: var(--muted); font: italic 400 1.6cqw/1 var(--font); }
  .z-salon { left: 3cqw; } .z-terraza { left: 66cqw; } .z-barra { left: 52.5cqw; top: auto; bottom: 3.2cqw; }
  .wall { position: absolute; left: 63%; top: 6%; bottom: 6%; border-left: 1px dashed var(--line); }
  .bar-top { position: absolute; left: 53%; width: 15%; top: 72%; height: 1.2cqw; border-radius: 0.6cqw; background: var(--sunk); box-shadow: inset 0 0 0 1px var(--hair); }
  .tb { --w: transparent; position: absolute; transform: translate(-50%, -50%); display: grid; place-content: center; justify-items: center; width: 9.5cqw; height: 9.5cqw; padding: 0; border: 1px solid var(--line); background: var(--sunk); color: var(--ink); transition: transform 160ms, box-shadow 160ms, opacity 160ms; }
  .tb.round { border-radius: 50%; }
  .tb.rect { width: 13.5cqw; height: 8.2cqw; border-radius: 1.4cqw; }
  .tb.rect.six { width: 18.5cqw; }
  .tb.stool { width: 3.4cqw; height: 3.4cqw; border-radius: 50%; }
  .tb:hover { transform: translate(-50%, -50%) scale(1.04); }
  .tb.libre { border: 1px dashed color-mix(in srgb, var(--ink) 34%, transparent); background: color-mix(in srgb, var(--ink) 3%, transparent); color: color-mix(in srgb, var(--ink) 70%, transparent); }
  .tb.res { border: 1px dashed var(--accent); color: var(--accent); background: color-mix(in srgb, var(--accent) 6%, transparent); }
  .tb.ocupada { background: color-mix(in srgb, var(--ink) 12%, var(--card)); border-color: color-mix(in srgb, var(--ink) 35%, transparent); }
  .tb.listo { background: color-mix(in srgb, var(--ready) 22%, var(--card)); border-color: var(--ready); box-shadow: 0 0 0 0.5cqw color-mix(in srgb, var(--ready) 18%, transparent); }
  .tb.marchar { background: color-mix(in srgb, var(--fire) 22%, var(--card)); border-color: var(--fire); }
  .tb.cuenta { background: color-mix(in srgb, var(--bill) 24%, var(--card)); border-color: var(--bill); box-shadow: 0 0 0 0.5cqw color-mix(in srgb, var(--bill) 18%, transparent); }
  .tb.listo, .tb.cuenta { animation: glow 2.4s ease-in-out infinite; }
  @keyframes glow { 50% { box-shadow: 0 0 0 1cqw transparent; } }
  .tb.dim { opacity: 0.28; }
  .tn { font-size: 2.6cqw; line-height: 1; }
  .tb.stool .tn { font-family: var(--ui); font-size: 0.95cqw; font-weight: 700; }
  .tb.stool.libre { border-style: solid; }
  .tt { margin-top: 0.25cqw; font-size: 1.05cqw; font-weight: 600; color: var(--muted); font-variant-numeric: tabular-nums; }
  .tb.res .tt { color: var(--accent); }
  .chair { position: absolute; width: 1.7cqw; height: 1.7cqw; border-radius: 50%; transform: translate(-50%, -50%); border: 1px solid color-mix(in srgb, var(--ink) 30%, transparent); background: var(--card); }
  .chair.sat { border-color: transparent; background: var(--ink); }
  .tb.listo .chair.sat { background: var(--ready); } .tb.marchar .chair.sat { background: var(--fire); } .tb.cuenta .chair.sat { background: var(--bill); }
  .wdot { position: absolute; right: 8%; top: 8%; width: 1cqw; height: 1cqw; border-radius: 50%; background: var(--w); box-shadow: 0 0 0 2px var(--card); }
  .tb.stool .wdot { right: -10%; top: -10%; }
  .legend { display: flex; flex-wrap: wrap; align-items: center; gap: 0.5rem 1.4rem; padding: 0.9rem 1.8rem 1.1rem 12rem; color: var(--muted); font-size: 0.8rem; }
  .legend span { display: inline-flex; align-items: center; gap: 0.4rem; }
  .lg { width: 10px; height: 10px; border-radius: 50%; }
  .lg.ocupada { background: color-mix(in srgb, var(--ink) 45%, transparent); } .lg.listo { background: var(--ready); } .lg.marchar { background: var(--fire); } .lg.cuenta { background: var(--bill); }
  .lg.res { border: 1px dashed var(--accent); }
  .lg-w { margin-left: auto; gap: 0.35rem !important; }
  .lg-w i { width: 8px; height: 8px; border-radius: 50%; margin-left: 0.5rem; }

  .side { overflow-y: auto; padding: 1.4rem 1.3rem 5rem; border-left: 1px solid var(--hair); background: var(--sunk); }
  .side section + section { margin-top: 2rem; }
  .todo, .resv { display: grid; grid-template-columns: auto minmax(0, 1fr) auto; align-items: center; gap: 0.8rem; padding: 0.75rem 0; border-top: 1px solid var(--hair); }
  .t-n { width: 40px; height: 40px; display: grid; place-items: center; border-radius: 50%; font-size: 1.2rem; color: #151515; }
  .todo.listo .t-n { background: var(--ready); } .todo.marchar .t-n { background: var(--fire); } .todo.cuenta .t-n { background: var(--bill); }
  .t-t { display: flex; flex-direction: column; min-width: 0; }
  .t-t strong { font-weight: 600; font-size: 0.88rem; }
  .t-t small { font-size: 0.76rem; }
  .r-time { width: 52px; font-size: 1.15rem; color: var(--accent); font-variant-numeric: tabular-nums; }
  .calm { margin: 0; padding: 0.8rem 0; border-top: 1px solid var(--hair); font-size: 0.84rem; }

  /* ——— Hoja de la mesa ——— */
  .sheet-scrim { position: fixed; inset: 0; z-index: 30; display: flex; justify-content: flex-end; background: color-mix(in srgb, #000 45%, transparent); backdrop-filter: blur(3px); animation: fade 160ms; }
  @keyframes fade { from { opacity: 0; } }
  .sheet { width: min(100%, 1040px); height: 100%; display: grid; grid-template-columns: minmax(0, 1.15fr) minmax(0, 1fr); background: var(--paper); box-shadow: -40px 0 80px -30px #000; animation: slide 240ms cubic-bezier(.2, .8, .2, 1); }
  @keyframes slide { from { transform: translateX(48px); opacity: 0; } }
  .carta { display: flex; flex-direction: column; min-height: 0; padding: 1.5rem 1.8rem 0; }
  .carta-h { display: flex; align-items: baseline; gap: 0.9rem; }
  .big-n { font-size: 2.4rem; line-height: 1; white-space: nowrap; }
  .carta-h .ico { margin-left: auto; align-self: center; }
  .seats { display: flex; flex-wrap: wrap; align-items: center; gap: 0.4rem; margin-top: 1.1rem; }
  .seats .small { margin-right: 0.3rem; }
  .seats button { width: 38px; height: 38px; border: 1px solid var(--line); border-radius: 50%; background: var(--card); font-weight: 700; font-size: 0.85rem; }
  .seats button.on { border-color: var(--accent); background: var(--accent); color: var(--accent-ink); }
  .seats .add { display: grid; place-items: center; border-style: dashed; background: transparent; }
  .menu-tools { display: flex; align-items: center; gap: 1rem; margin-top: 1.2rem; border-bottom: 1px solid var(--line); }
  .courses { display: flex; gap: 1.3rem; overflow-x: auto; scrollbar-width: none; }
  .courses button { flex: none; padding: 0.6rem 0; border: 0; background: none; color: var(--muted); font-weight: 600; }
  .courses button.on { color: var(--ink); box-shadow: inset 0 -2px 0 var(--accent); }
  .msearch { margin-left: auto; display: flex; align-items: center; gap: 0.4rem; height: 32px; padding: 0 0.7rem; border-radius: 99px; background: var(--sunk); color: var(--muted); }
  .msearch input { width: 110px; border: 0; outline: none; background: none; color: var(--ink); }
  .dishes { flex: 1; overflow-y: auto; margin: 0; padding: 0.3rem 0 2rem; list-style: none; }
  .dishes button { width: 100%; display: flex; align-items: flex-end; gap: 0.6rem; padding: 0.95rem 0.2rem; border: 0; border-bottom: 1px solid var(--hair); background: none; text-align: left; transition: background 120ms; }
  .dishes button:hover:not(:disabled) { background: color-mix(in srgb, var(--accent) 6%, transparent); }
  .d-t { display: flex; flex-direction: column; }
  .d-t strong { font: 400 1.18rem/1.2 var(--font); }
  .d-t small { color: var(--muted); font-size: 0.8rem; }
  .leader { flex: 1; margin-bottom: 0.4rem; border-bottom: 1px dotted var(--line); }
  .d-p { font-size: 1.1rem; color: var(--accent); }
  .dishes .out .d-t strong { text-decoration: line-through; color: var(--muted); }
  .dishes .out .d-p { color: var(--bad); font-family: var(--ui); font-size: 0.8rem; font-weight: 700; }
  .order { display: flex; flex-direction: column; min-height: 0; border-left: 1px solid var(--hair); background: var(--sunk); }
  .o-items { flex: 1; overflow-y: auto; padding: 0.6rem 1.5rem 1rem; }
  .oi { display: grid; grid-template-columns: 26px minmax(0, 1fr) auto; gap: 0.7rem; align-items: start; padding: 0.65rem 0; border-top: 1px solid var(--hair); }
  .seat-b { width: 26px; height: 26px; display: grid; place-items: center; border-radius: 50%; background: var(--line); font-size: 0.72rem; font-weight: 700; }
  .oi-m { display: flex; flex-direction: column; gap: 0.1rem; }
  .oi-m strong { font-weight: 600; }
  .oi-m small { color: var(--muted); font-size: 0.78rem; }
  .oi-m .st { display: inline-flex; align-items: center; gap: 0.35rem; }
  .oi-m .st i { width: 6px; height: 6px; border-radius: 50%; background: var(--muted); }
  .oi.nuevo .st { color: var(--accent); } .oi.nuevo .st i { background: var(--accent); }
  .oi.espera .st { color: var(--fire); } .oi.espera .st i { background: var(--fire); }
  .oi.cocina .st i { background: var(--bill); }
  .oi.listo .st { color: var(--ready); font-weight: 700; } .oi.listo .st i { background: var(--ready); }
  .oi.entregado { opacity: 0.5; }
  .oi-r { display: flex; flex-direction: column; align-items: flex-end; gap: 0.2rem; font-variant-numeric: tabular-nums; }
  .o-empty { display: grid; justify-items: center; gap: 0.5rem; padding: 4rem 1rem; color: var(--muted); text-align: center; }
  .o-empty p { margin: 0; max-width: 220px; }
  .o-foot { padding: 1.1rem 1.5rem 1.4rem; border-top: 1px solid var(--hair); }
  .o-sum { display: flex; justify-content: space-between; align-items: baseline; margin-bottom: 0.9rem; }
  .o-sum strong { font-size: 2.1rem; line-height: 1; }
  .o-acts { display: grid; grid-template-columns: 1.4fr 1fr; gap: 0.5rem; }
  .o-acts .btn { min-height: 50px; }

  /* ——— Cocina ——— */
  .seg { display: inline-flex; gap: 2px; padding: 3px; border-radius: 99px; background: var(--sunk); box-shadow: inset 0 0 0 1px var(--hair); }
  .seg button { display: inline-flex; align-items: center; justify-content: center; gap: 0.35rem; min-height: 36px; padding: 0 1rem; border: 0; border-radius: 99px; background: none; color: var(--muted); font-weight: 600; }
  .seg button.on { background: var(--card); color: var(--ink); box-shadow: 0 4px 12px -6px #000; }
  .seg.wide { display: flex; margin-top: 1.1rem; }
  .seg.wide button { flex: 1; }
  .kds .bar .seg { margin-left: auto; }
  .kds-body { flex: 1; min-height: 0; display: grid; grid-template-columns: minmax(0, 1fr) 300px; }
  .lane { overflow-y: auto; padding: 0.4rem 1.8rem 5rem; }
  .tickets { display: grid; grid-template-columns: repeat(auto-fill, minmax(250px, 1fr)); gap: 1rem; align-items: start; }
  .kt { display: flex; flex-direction: column; border-radius: 18px; background: var(--card); box-shadow: inset 0 0 0 1px var(--hair), 0 20px 40px -30px #000; overflow: hidden; }
  .kt header { display: flex; align-items: baseline; gap: 0.6rem; padding: 1rem 1.1rem 0.6rem; }
  .kt-n { font-size: 1.8rem; line-height: 1; }
  .kt-t { margin-left: auto; display: inline-flex; align-items: center; gap: 0.25rem; font-weight: 700; font-variant-numeric: tabular-nums; }
  .kt.warn .kt-t { color: var(--bill); } .kt.late .kt-t { color: var(--bad); }
  .kt-bar { height: 3px; margin: 0 1.1rem; border-radius: 2px; background: var(--sunk); overflow: hidden; }
  .kt-bar i { display: block; height: 100%; background: var(--ready); transition: width 400ms; }
  .kt.warn .kt-bar i { background: var(--bill); } .kt.late .kt-bar i { background: var(--bad); }
  .kt.late { box-shadow: inset 0 0 0 1px color-mix(in srgb, var(--bad) 55%, transparent), 0 20px 40px -30px #000; }
  .kt ul { margin: 0.5rem 0 0; padding: 0 0.5rem; list-style: none; }
  .kt li button { width: 100%; display: grid; grid-template-columns: 1.4rem minmax(0, 1fr) auto; gap: 0.5rem; padding: 0.6rem 0.6rem; border: 0; border-radius: 10px; background: none; text-align: left; }
  .kt li button:hover { background: var(--sunk); }
  .kt li b { color: var(--accent); }
  .kt li span { display: flex; flex-direction: column; font-weight: 600; }
  .kt li small { color: var(--bill); font-size: 0.8rem; font-weight: 500; }
  .kt li em { color: var(--muted); font-size: 0.75rem; font-style: normal; }
  .kt li .done { opacity: 0.35; }
  .kt li .done span { text-decoration: line-through; }
  .bump { margin: 0.6rem; min-height: 44px; display: flex; align-items: center; justify-content: center; gap: 0.4rem; border: 0; border-radius: 12px; background: var(--ink); color: var(--paper); font-weight: 700; }
  .kds-side { overflow-y: auto; padding: 0.4rem 1.3rem 5rem; border-left: 1px solid var(--hair); }
  .kds-side h2.mt { margin-top: 2rem; }
  .stub { display: flex; flex-direction: column; gap: 0.2rem; padding: 0.7rem 0; border-top: 1px dashed var(--line); font-size: 0.86rem; }
  .chips { display: flex; flex-wrap: wrap; gap: 0.4rem; }
  .chips button { display: inline-flex; align-items: center; gap: 0.35rem; min-height: 38px; padding: 0 0.95rem; border: 1px solid var(--line); border-radius: 99px; background: var(--card); font-weight: 600; font-size: 0.84rem; }
  .chips button.on { border-color: var(--accent); background: var(--accent); color: var(--accent-ink); }
  .chips button.no.on { border-color: var(--bad); background: color-mix(in srgb, var(--bad) 20%, var(--card)); color: var(--bad); }
  .chips small { opacity: 0.75; }
  .dotw { width: 8px; height: 8px; border-radius: 50%; }

  /* ——— Cierre ——— */
  .close-body { flex: 1; overflow-y: auto; padding: 0.4rem 1.8rem 5rem; }
  .figs { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); margin: 0 0 1.4rem; border-radius: 18px; background: var(--card); box-shadow: inset 0 0 0 1px var(--hair); }
  .figs div { padding: 1.2rem 1.3rem; }
  .figs div + div { border-left: 1px solid var(--hair); }
  .figs dt { color: var(--muted); font-size: 0.76rem; font-weight: 600; }
  .figs dd { margin: 0.3rem 0 0; font-size: 2.2rem; line-height: 1; }
  .figs small { font-family: var(--ui); font-size: 0.85rem; color: var(--ready); }
  .close-grid { display: grid; grid-template-columns: minmax(0, 1.3fr) minmax(0, 1fr) minmax(0, 1fr); gap: 1.2rem; align-items: start; }
  .card { padding: 1.3rem; border-radius: 18px; background: var(--card); box-shadow: inset 0 0 0 1px var(--hair); }
  .hours { display: grid; grid-template-columns: repeat(6, 1fr); gap: 0.6rem; height: 200px; }
  .hcol { display: flex; flex-direction: column; justify-content: flex-end; align-items: center; gap: 0.35rem; }
  .hcol i { width: 100%; max-width: 36px; min-height: 2px; border-radius: 8px 8px 2px 2px; background: linear-gradient(180deg, var(--accent), color-mix(in srgb, var(--accent) 40%, var(--card))); }
  .hv { font-size: 0.7rem; font-weight: 700; color: var(--muted); }
  .hl { font-size: 0.72rem; color: var(--muted); }
  .waiters { margin: 0; padding: 0; list-style: none; }
  .waiters li { display: grid; grid-template-columns: auto minmax(0, 1fr) auto; align-items: center; gap: 0.75rem; padding: 0.7rem 0; border-top: 1px solid var(--hair); }
  .w-av { width: 36px; height: 36px; display: grid; place-items: center; border-radius: 50%; background: color-mix(in srgb, var(--t) 22%, var(--card)); color: var(--t); font-size: 0.72rem; font-weight: 700; }
  .w-tip { display: flex; flex-direction: column; align-items: flex-end; font-weight: 700; }
  .w-tip small { font-weight: 500; font-size: 0.7rem; }
  .top { margin: 0; padding: 0; list-style: none; }
  .top li { display: grid; grid-template-columns: minmax(0, 1fr) 70px 1.5rem; align-items: center; gap: 0.7rem; padding: 0.6rem 0; border-top: 1px solid var(--hair); font-size: 0.86rem; }
  .tbar { height: 5px; border-radius: 3px; background: var(--sunk); overflow: hidden; }
  .tbar i { display: block; height: 100%; border-radius: 3px; background: var(--accent); }
  .top b { text-align: right; }

  /* ——— Diálogos ——— */
  .scrim { position: fixed; inset: 0; z-index: 40; display: grid; place-items: center; padding: 1rem; background: color-mix(in srgb, #000 55%, transparent); backdrop-filter: blur(4px); animation: fade 160ms; }
  .dlg { width: min(100%, 460px); max-height: calc(100vh - 2rem); overflow-y: auto; padding: 1.6rem; border-radius: 24px; background: var(--card); box-shadow: inset 0 0 0 1px var(--hair), 0 40px 90px -30px #000; animation: rise 200ms ease-out; }
  @keyframes rise { from { transform: translateY(12px); opacity: 0; } }
  .dlg-h { display: flex; justify-content: space-between; align-items: center; gap: 1rem; }
  .dlg-h h2 { margin: 0; font-size: 1.7rem; }
  .dlg > .soft { margin: 0.2rem 0 0; font-size: 0.86rem; }
  .res-note { display: flex; align-items: center; gap: 0.45rem; margin: 0.6rem 0 0; padding: 0.6rem 0.8rem; border-radius: 12px; background: color-mix(in srgb, var(--accent) 12%, var(--card)); color: var(--accent); font-size: 0.84rem; font-weight: 600; }
  .lbl { margin: 1.2rem 0 0.5rem; color: var(--muted); font-size: 0.76rem; font-weight: 600; }
  .stepper { display: flex; align-items: center; justify-content: center; gap: 1.6rem; margin: 1.4rem 0 0.6rem; }
  .stepper button { width: 48px; height: 48px; display: grid; place-items: center; border: 1px solid var(--line); border-radius: 50%; background: var(--sunk); }
  .stepper span { display: flex; flex-direction: column; align-items: center; min-width: 4rem; }
  .stepper strong { font-size: 3rem; line-height: 1; }
  .stepper small { font-size: 0.78rem; }
  .stepper.sm { margin: 0; gap: 0.7rem; }
  .stepper.sm button { width: 38px; height: 38px; }
  .stepper.sm strong { font-size: 1.5rem; }
  .stepper.sm span { min-width: 2rem; }
  .stepper.inline { justify-content: flex-start; margin-top: 0.9rem; }
  .over-seat { margin: 0; text-align: center; color: var(--bill); font-size: 0.84rem; }
  .note { display: block; }
  .note input { width: 100%; height: 44px; padding: 0 0.9rem; border: 1px solid var(--line); border-radius: 12px; background: var(--sunk); }
  .pk-foot { display: flex; align-items: center; gap: 1rem; margin-top: 1.4rem; }
  .pk-foot .btn { flex: 1; min-height: 48px; }
  .bill { width: min(100%, 920px); max-height: calc(100vh - 2rem); display: grid; grid-template-columns: minmax(0, 1.25fr) minmax(0, 1fr); overflow: hidden; border-radius: 26px; background: var(--card); box-shadow: inset 0 0 0 1px var(--hair), 0 40px 90px -30px #000; animation: rise 200ms ease-out; }
  .b-l { overflow-y: auto; padding: 1.6rem 1.8rem; }
  .b-r { display: flex; flex-direction: column; padding: 1.6rem; background: var(--sunk); }
  .shares { margin: 1.2rem 0 0; padding: 0; list-style: none; }
  .shares li { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 0.6rem; padding: 0.85rem 0; border-top: 1px solid var(--hair); }
  .shares li.done strong { color: var(--ready); }
  .paid { display: inline-flex; align-items: center; gap: 0.3rem; color: var(--ready); font-weight: 700; font-size: 0.86rem; }
  .pay-now { display: flex; flex-wrap: wrap; gap: 0.35rem; width: 100%; }
  .pay-now input { flex: 1 1 140px; height: 34px; padding: 0 0.8rem; border: 1px solid var(--line); border-radius: 99px; background: var(--sunk); }
  .receipt { flex: 1; padding: 1.3rem 1.2rem; border-radius: 16px; background: #f6f3ec; color: #2a2620; font-size: 0.84rem; box-shadow: 0 20px 40px -24px #000; }
  .rc-h { margin: 0; text-align: center; font-size: 1.5rem; }
  .rc-s { margin: 0.2rem 0 0.9rem; text-align: center; color: #7b7365; font-size: 0.76rem; }
  .rc-lines, .rc-tot { display: grid; gap: 0.2rem; padding: 0.7rem 0; border-top: 1px dashed #c9c0b0; }
  .rc-lines div, .rc-tot div { display: flex; justify-content: space-between; gap: 0.8rem; font-variant-numeric: tabular-nums; }
  .rc-tot .big { font-weight: 700; font-size: 1rem; }
  .receipt .btn { margin-top: 0.6rem; width: 100%; border-color: #d9d0c0; color: #2a2620; }
  .toast { position: fixed; left: 50%; bottom: 1.4rem; transform: translateX(-50%); z-index: 60; display: inline-flex; align-items: center; gap: 0.5rem; max-width: min(92vw, 540px); padding: 0.75rem 1.2rem; border-radius: 99px; background: var(--ink); color: var(--paper); font-weight: 600; box-shadow: 0 16px 40px -12px #000; animation: rise 180ms ease-out; }
  .toast :global(svg) { color: #3f9a5c; flex: none; }
  .toast.bad { background: var(--bad); color: #1b1312; }

  @media (max-width: 1180px) {
    .rst { grid-template-columns: 76px minmax(0, 1fr); }
    .side { display: none; }
    .close-grid { grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); }
    .close-grid .card:first-child { grid-column: 1 / -1; }
  }
  @media (max-width: 900px) {
    .rst { grid-template-columns: minmax(0, 1fr); grid-template-rows: minmax(0, 1fr) auto; }
    .kds, .close { grid-column: 1; }
    .rail { grid-row: 2; flex-direction: row; justify-content: space-around; padding: 0.4rem 0.6rem; border-right: 0; border-top: 1px solid var(--hair); }
    .r-mark, .who { display: none; }
    .rail nav { display: flex; margin: 0; }
    .rail nav button { width: 72px; }
    .rst :global(.studio-launcher) { bottom: 84px; }
    .big-n { font-size: 1.9rem; }
    .bar { padding: 1rem 0.9rem 0.6rem; }
    .stats { order: 3; width: 100%; margin: 0; justify-content: space-between; }
    .plan-wrap { padding: 0.4rem 0.9rem; place-items: start; }
    .legend { padding: 0.6rem 0.9rem 0.8rem; }
    .lg-w { margin-left: 0; }
    .sheet { grid-template-columns: minmax(0, 1fr); grid-template-rows: minmax(0, 1fr) minmax(0, 0.95fr); }
    .order { border-left: 0; border-top: 1px solid var(--hair); }
    .carta { padding: 1rem 1rem 0; }
    .o-items { padding: 0.4rem 1rem 0.6rem; }
    .o-foot { padding: 0.8rem 1rem 1rem; }
    .kds-body { grid-template-columns: minmax(0, 1fr); overflow-y: auto; }
    .lane, .kds-side { overflow: visible; padding: 0.4rem 0.9rem 1.5rem; border-left: 0; }
    .close-body { padding: 0.4rem 0.9rem 5rem; }
    .figs { grid-template-columns: repeat(2, minmax(0, 1fr)); }
    .figs div:nth-child(3) { border-left: 0; }
    .figs div:nth-child(n + 3) { border-top: 1px solid var(--hair); }
    .close-grid { grid-template-columns: minmax(0, 1fr); }
    .bill { grid-template-columns: minmax(0, 1fr); overflow-y: auto; }
    .b-l { overflow: visible; }
  }
  @media (max-width: 560px) {
    h1 { font-size: 1.5rem; }
    .stats dd { font-size: 1.2rem; }
    .msearch input { width: 70px; }
    .legend { padding-left: 0.9rem; padding-bottom: 4.5rem; }
  }
  /* Con un diálogo abierto, el botón flotante de Personalizar no tapa sus acciones. */
  .rst.modal :global(.studio-launcher) { display: none; }
  @media (prefers-reduced-motion: reduce) { .rst :global(*) { animation: none !important; transition: none !important; } }
</style>
