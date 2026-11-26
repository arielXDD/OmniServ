<script lang="ts">
  import { ArrowLeft, ScanLine, Search, Scale, Trash2, Minus, Plus, X, Check, Pause, Printer, Tag, BookUser, Calculator } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, appLook, isDarkPaper, type Look } from '../lib/studioLook';
  import { money } from '../lib/format';
  import { totals, countCents, toCents, lineCents } from '../lib/posCalc';

  // Plantilla "Punto de venta de mostrador" pensada como en una tienda de abarrotes real: el cajero escanea,
  // multiplica con "3*", pesa en báscula lo que no trae código, consulta precios, fía a clientes conocidos
  // y cobra con billetes. Productos, clientes y ventas son de ejemplo; nada sale del navegador.
  let { onBack }: { onBack: () => void } = $props();
  const m = (c: number) => money(c / 100);

  const featureCatalog = [
    { id: 'rapidas', label: 'Teclas rápidas y báscula' },
    { id: 'verificador', label: 'Consulta de precio' },
    { id: 'fiado', label: 'Ventas a fiado' },
    { id: 'tarjeta', label: 'Cobro con tarjeta y transferencia' },
  ];
  const storageKey = 'omniserv.plantilla.pos-mostrador';
  const defaultLook: Look = {
    font: 'spacegrotesk', palette: 'custom', ink: '#151515', paper: '#eceee9', accent: '#f4cf1d',
    radius: 6, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: 'Abarrotes La Esquina', tagline: 'Caja 1', logo: '', cover: '',
    features: { rapidas: true, verificador: true, fiado: true, tarjeta: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }
  const L = $derived(appLook(look, look.theme === 'oscuro' || isDarkPaper(look.paper)));

  // ——— Catálogo ———
  type Product = { code: string; name: string; price: number; stock: number; unit: 'pza' | 'kg'; key?: string };
  let products = $state<Product[]>([
    { code: '7501055300846', name: 'Refresco de cola 600 ml', price: 2200, stock: 48, unit: 'pza' },
    { code: '7501055310883', name: 'Agua natural 1.5 L', price: 1800, stock: 36, unit: 'pza' },
    { code: '7501020565911', name: 'Leche entera 1 L', price: 2900, stock: 30, unit: 'pza' },
    { code: '7501020540666', name: 'Yogur natural 900 g', price: 4600, stock: 9, unit: 'pza' },
    { code: '7501000912345', name: 'Pan de caja grande', price: 4900, stock: 18, unit: 'pza' },
    { code: '7501008042953', name: 'Arroz 1 kg', price: 3200, stock: 25, unit: 'pza' },
    { code: '7501008042960', name: 'Frijol negro 1 kg', price: 4100, stock: 3, unit: 'pza' },
    { code: '7501052400123', name: 'Aceite vegetal 1 L', price: 4500, stock: 16, unit: 'pza' },
    { code: '7501059274533', name: 'Atún en agua 140 g', price: 2350, stock: 40, unit: 'pza' },
    { code: '7501030411130', name: 'Café soluble 120 g', price: 9800, stock: 0, unit: 'pza' },
    { code: '7501058611117', name: 'Detergente en polvo 1 kg', price: 4300, stock: 20, unit: 'pza' },
    { code: '7501058619991', name: 'Papel higiénico 4 rollos', price: 3800, stock: 28, unit: 'pza' },
    { code: '7501011143201', name: 'Papas fritas 45 g', price: 1900, stock: 54, unit: 'pza' },
    { code: '7501011143225', name: 'Chocolate de leche', price: 1700, stock: 33, unit: 'pza' },
    { code: 'B01', name: 'Bolillo', price: 300, stock: 120, unit: 'pza', key: 'Bolillo' },
    { code: 'B02', name: 'Concha', price: 900, stock: 40, unit: 'pza', key: 'Concha' },
    { code: 'G01', name: 'Tortilla de maíz', price: 2400, stock: 22, unit: 'kg', key: 'Tortilla' },
    { code: 'G02', name: 'Huevo blanco', price: 4600, stock: 30, unit: 'kg', key: 'Huevo' },
    { code: 'G03', name: 'Jitomate saladet', price: 3200, stock: 15.5, unit: 'kg', key: 'Jitomate' },
    { code: 'G04', name: 'Queso fresco', price: 15800, stock: 6.5, unit: 'kg', key: 'Queso' },
    { code: 'G05', name: 'Aguacate Hass', price: 7800, stock: 7, unit: 'kg', key: 'Aguacate' },
    { code: 'B03', name: 'Hielo 5 kg', price: 3500, stock: 12, unit: 'pza', key: 'Hielo' },
  ]);
  const byCode = (c: string) => products.find((p) => p.code === c)!;
  const quickKeys = $derived(products.filter((p) => p.key));
  const r3 = (n: number) => Math.round(n * 1000) / 1000;
  const qtyText = (q: number, u: string) => (u === 'kg' ? `${q.toLocaleString('es-MX', { maximumFractionDigits: 3 })} kg` : `${q}`);

  // ——— Ticket ———
  type TLine = { id: number; code: string; qty: number };
  let ticket = $state<TLine[]>([]);
  let lineSeq = 1;
  let lastId = $state<number | null>(null);
  let selectedId = $state<number | null>(null);
  const tTotals = $derived(totals(ticket.map((l) => ({ priceCents: byCode(l.code).price, qty: l.qty }))));
  const pieces = $derived(ticket.reduce((s, l) => s + (byCode(l.code).unit === 'pza' ? l.qty : 1), 0));
  const last = $derived(ticket.find((l) => l.id === lastId) ?? null);
  const inTicket = (code: string) => ticket.filter((l) => l.code === code).reduce((s, l) => s + l.qty, 0);

  let notice = $state<{ text: string; tone: 'ok' | 'bad' } | null>(null);
  function say(text: string, tone: 'ok' | 'bad' = 'bad') { notice = { text, tone }; setTimeout(() => { if (notice?.text === text) notice = null; }, 2600); }

  function add(p: Product, qty: number) {
    if (inTicket(p.code) + qty > p.stock) { say(p.stock <= 0 ? `${p.name} está agotado.` : `Solo quedan ${qtyText(p.stock, p.unit)} de ${p.name}.`); return; }
    // Las piezas se acumulan en su renglón; cada pesada es un renglón propio, como en el ticket impreso.
    const same = p.unit === 'pza' ? ticket.find((l) => l.code === p.code) : undefined;
    if (same) { same.qty = r3(same.qty + qty); lastId = same.id; }
    else { const id = lineSeq++; ticket.push({ id, code: p.code, qty }); lastId = id; }
    selectedId = null;
  }
  function bump(l: TLine, d: 1 | -1) {
    const p = byCode(l.code);
    if (d > 0 && inTicket(p.code) + 1 > p.stock) { say(`Solo quedan ${p.stock} de ${p.name}.`); return; }
    l.qty = r3(l.qty + d);
    if (l.qty <= 0) drop(l.id);
  }
  function drop(id: number) { ticket = ticket.filter((l) => l.id !== id); if (selectedId === id) selectedId = null; if (lastId === id) lastId = ticket.at(-1)?.id ?? null; }

  // ——— Captura: escáner, "3*" y búsqueda por nombre ———
  let entry = $state('');
  let mult = $state(1);
  let checking = $state(false);
  let checked = $state<Product | null>(null);
  let hi = $state(0);
  let inputEl: HTMLInputElement | undefined = $state();
  const parsed = $derived.by(() => {
    const mt = /^(\d+(?:[.,]\d+)?)\s*\*\s*(.*)$/.exec(entry.trim());
    return mt ? { n: Number(mt[1].replace(',', '.')), rest: mt[2] } : { n: 0, rest: entry.trim() };
  });
  const matches = $derived(parsed.rest.length >= 2 && !/^\d{4,}$/.test(parsed.rest)
    ? products.filter((p) => p.name.toLowerCase().includes(parsed.rest.toLowerCase())).slice(0, 6) : []);

  function take(p: Product) {
    entry = ''; hi = 0;
    if (checking) { checked = p; checking = false; return; }
    if (p.unit === 'kg') { openScale(p); return; }
    add(p, mult); mult = 1;
  }
  function onEntryKey(e: KeyboardEvent) {
    if (e.key === 'ArrowDown' && matches.length) { e.preventDefault(); hi = (hi + 1) % matches.length; return; }
    if (e.key === 'ArrowUp' && matches.length) { e.preventDefault(); hi = (hi - 1 + matches.length) % matches.length; return; }
    if (e.key === 'Escape') { entry = ''; mult = 1; checking = false; return; }
    if (e.key !== 'Enter') return;
    const { n, rest } = parsed;
    if (n && !rest) { mult = n; entry = ''; return; }
    if (n) mult = n;
    const exact = products.find((p) => p.code === rest);
    if (exact) take(exact);
    else if (matches.length) take(matches[hi] ?? matches[0]);
    else if (rest) { say(`No hay ningún producto con "${rest}". Prueba con parte del nombre.`); entry = ''; }
  }
  function onKey(e: KeyboardEvent) {
    if (scale || paying || picking || receipt) return;
    if (e.key === 'F4' && on('verificador')) { e.preventDefault(); checking = !checking; checked = null; inputEl?.focus(); }
    if (e.key === 'F12' && ticket.length) { e.preventDefault(); openPay(); }
    if (e.key === 'Delete' && selectedId) drop(selectedId);
  }

  // ——— Báscula ———
  let scale = $state<Product | null>(null);
  let grams = $state('');
  let reading = $state(false);
  function openScale(p: Product) { scale = p; grams = ''; readScale(); }
  // Simula la lectura del puerto serie de la báscula: el peso se asienta en medio segundo.
  function readScale() {
    reading = true;
    const target = Math.round((0.35 + Math.random() * 1.3) * 1000) / 1000;
    let i = 0;
    const h = setInterval(() => {
      i++;
      grams = String(Math.round(target * 1000 * (i < 6 ? 0.7 + i * 0.05 + Math.random() * 0.04 : 1)));
      if (i >= 6) { clearInterval(h); reading = false; }
    }, 90);
  }
  const kg = $derived(Math.max(0, Number(grams) || 0) / 1000);
  function confirmScale() { if (!scale || kg <= 0) return; add(scale, r3(kg)); scale = null; inputEl?.focus(); }

  // ——— Cobro ———
  type Method = 'efectivo' | 'tarjeta' | 'transferencia' | 'fiado';
  const methodName: Record<Method, string> = { efectivo: 'Efectivo', tarjeta: 'Tarjeta', transferencia: 'Transferencia', fiado: 'Fiado' };
  const bills = [
    { c: 2000, label: '$20', tone: '#3f8fa8' }, { c: 5000, label: '$50', tone: '#b4557f' }, { c: 10000, label: '$100', tone: '#c2493d' },
    { c: 20000, label: '$200', tone: '#4b8a4f' }, { c: 50000, label: '$500', tone: '#4f6b98' }, { c: 100000, label: '$1,000', tone: '#77678e' },
  ];
  const coins = [1000, 500, 200, 100, 50];
  let paying = $state(false);
  let method = $state<Method>('efectivo');
  let received = $state(0);
  let typed = $state('');
  let payErr = $state('');
  const got = $derived(typed ? toCents(typed) : received);
  const changeDue = $derived(got - tTotals.total);
  function openPay() { if (!ticket.length) return; paying = true; method = 'efectivo'; received = 0; typed = ''; payErr = ''; }

  type Sale = { folio: number; at: string; lines: { name: string; qty: number; unit: string; price: number; cents: number }[]; total: number; base: number; iva: number; method: Method; got: number; change: number; customer?: string; cancelled?: boolean };
  const hhmm = () => new Date().toLocaleTimeString('es-MX', { hour: '2-digit', minute: '2-digit' });
  let folio = 3418;
  let sales = $state<Sale[]>([
    { folio: 3412, at: '08:06', lines: [], total: 8650, base: 7457, iva: 1193, method: 'efectivo', got: 10000, change: 1350 },
    { folio: 3413, at: '08:31', lines: [], total: 23400, base: 20172, iva: 3228, method: 'tarjeta', got: 23400, change: 0 },
    { folio: 3414, at: '09:02', lines: [], total: 4100, base: 3534, iva: 566, method: 'efectivo', got: 5000, change: 900 },
    { folio: 3415, at: '09:40', lines: [], total: 31200, base: 26897, iva: 4303, method: 'fiado', got: 31200, change: 0, customer: 'Doña Lupita' },
    { folio: 3416, at: '10:15', lines: [], total: 12800, base: 11034, iva: 1766, method: 'transferencia', got: 12800, change: 0 },
    { folio: 3417, at: '10:52', lines: [], total: 6900, base: 5948, iva: 952, method: 'efectivo', got: 20000, change: 13100 },
  ]);
  let receipt = $state<Sale | null>(null);

  function finish(m2: Method, customer?: string) {
    if (m2 === 'efectivo' && got < tTotals.total) { payErr = `Faltan ${m(tTotals.total - got)}.`; return; }
    const sale: Sale = {
      folio: folio++, at: hhmm(), method: m2, customer, total: tTotals.total, base: tTotals.base, iva: tTotals.iva,
      got: m2 === 'efectivo' ? got : tTotals.total, change: m2 === 'efectivo' ? got - tTotals.total : 0,
      lines: ticket.map((l) => { const p = byCode(l.code); return { name: p.name, qty: l.qty, unit: p.unit, price: p.price, cents: lineCents({ priceCents: p.price, qty: l.qty }) }; }),
    };
    for (const l of ticket) byCode(l.code).stock = r3(byCode(l.code).stock - l.qty);
    sales.push(sale);
    receipt = sale; paying = false; picking = false;
    ticket = []; lastId = null; selectedId = null; mult = 1;
  }
  function nextCustomer() { receipt = null; inputEl?.focus(); }

  // ——— Espera ———
  let parked = $state<{ id: number; lines: TLine[]; at: string }[]>([]);
  function park() {
    if (!ticket.length) return;
    parked.push({ id: lineSeq++, lines: ticket.map((l) => ({ ...l })), at: hhmm() });
    ticket = []; lastId = null; say('Ticket en espera. Atiende al siguiente.', 'ok');
  }
  function resume(id: number) {
    const p = parked.find((x) => x.id === id)!;
    if (ticket.length) park();
    ticket = p.lines; lastId = p.lines.at(-1)?.id ?? null;
    parked = parked.filter((x) => x.id !== id);
  }

  // ——— Fiado ———
  type Account = { id: string; name: string; phone: string; limit: number; owed: number; moves: { at: string; text: string; cents: number }[] };
  let accounts = $state<Account[]>([
    { id: 'lu', name: 'Doña Lupita', phone: '55 2210 3381', limit: 150000, owed: 73200, moves: [{ at: 'lun', text: 'Compra folio 3390', cents: 42000 }, { at: 'hoy', text: 'Compra folio 3415', cents: 31200 }] },
    { id: 'cs', name: 'Cocina El Sabor', phone: '55 4471 0098', limit: 500000, owed: 128500, moves: [{ at: 'sáb', text: 'Compra folio 3360', cents: 160000 }, { at: 'lun', text: 'Abono en efectivo', cents: -31500 }] },
    { id: 'ma', name: 'Martín, el del taller', phone: '55 9087 1123', limit: 60000, owed: 58000, moves: [{ at: 'mar', text: 'Compra folio 3377', cents: 58000 }] },
    { id: 'ro', name: 'Rosa Elena', phone: '55 3302 6641', limit: 80000, owed: 0, moves: [] },
  ]);
  let picking = $state(false);
  let acctQ = $state('');
  function fiar(a: Account) {
    if (a.owed + tTotals.total > a.limit) { say(`${a.name} pasaría su límite de ${m(a.limit)}. Que abone primero o cobra de otra forma.`); return; }
    a.owed += tTotals.total;
    a.moves.push({ at: 'hoy', text: `Compra folio ${folio}`, cents: tTotals.total });
    finish('fiado', a.name);
  }
  let openAcct = $state<string | null>(null);
  let abono = $state('');
  function abonar(a: Account) {
    const c = Math.min(toCents(abono), a.owed);
    if (!c) return;
    a.owed -= c; a.moves.push({ at: 'hoy', text: 'Abono en efectivo', cents: -c });
    cashIn += c; abono = '';
    say(`Abono de ${m(c)} registrado. ${a.name} debe ${m(a.owed)}.`, 'ok');
  }

  // ——— Corte ———
  const opening = 100000;
  let cashIn = $state(0);
  let cashOut = $state<{ text: string; cents: number }[]>([{ text: 'Pago al repartidor de pan', cents: 35000 }]);
  const live = $derived(sales.filter((s) => !s.cancelled));
  const sumBy = (k: Method) => live.filter((s) => s.method === k).reduce((a, s) => a + s.total, 0);
  const expected = $derived(opening + sumBy('efectivo') + cashIn - cashOut.reduce((a, x) => a + x.cents, 0));
  const dens = [100000, 50000, 20000, 10000, 5000, 2000, 1000, 500, 200, 100, 50];
  let counted = $state<Record<number, number>>({});
  const countedCents = $derived(countCents(counted));
  let outText = $state('');
  let outAmt = $state('');
  function addOut() { const c = toCents(outAmt); if (!c || !outText.trim()) return; cashOut.push({ text: outText.trim(), cents: c }); outText = ''; outAmt = ''; }

  type View = 'vender' | 'fiado' | 'corte';
  let view = $state<View>('vender');
</script>

<svelte:window onkeydown={onKey} />

<div class="pos" class:modal={!!(scale || paying || picking || receipt)} style={lookStyle(L)} {...lookData(L)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar punto de venta" />

  <header class="bar">
    <button type="button" class="ico" onclick={onBack} aria-label="Volver a plantillas"><ArrowLeft size={18} /></button>
    <span class="brand">
      {#if look.logo}<img src={look.logo} alt="" />{/if}
      <strong>{look.businessName}</strong>
      <span>{look.tagline}</span>
    </span>
    <nav aria-label="Secciones">
      <button type="button" class:on={view === 'vender'} onclick={() => (view = 'vender')}>Vender</button>
      {#if on('fiado')}<button type="button" class:on={view === 'fiado'} onclick={() => (view = 'fiado')}>Fiado</button>{/if}
      <button type="button" class:on={view === 'corte'} onclick={() => (view = 'corte')}>Corte</button>
    </nav>
  </header>

  {#if view === 'vender'}
    <main class="sell">
      <section class="left">
        <div class="capture" class:checking>
          <label class="scan">
            {#if checking}<Tag size={22} />{:else}<ScanLine size={22} />{/if}
            <span class="sr-only">Código o nombre del producto</span>
            {#if mult > 1}<b class="mult">×{mult}</b>{/if}
            <input bind:this={inputEl} bind:value={entry} onkeydown={onEntryKey} autocomplete="off" spellcheck="false"
              placeholder={checking ? 'Escanea para ver el precio' : 'Escanea, o escribe el nombre. 3* multiplica.'} {@attach (el) => el.focus()} />
          </label>
          {#if on('verificador')}
            <button type="button" class="ghost" class:on={checking} onclick={() => { checking = !checking; checked = null; inputEl?.focus(); }}>Precio <kbd>F4</kbd></button>
          {/if}
          {#if matches.length}
            <ul class="suggest" role="listbox" aria-label="Coincidencias">
              {#each matches as p, i (p.code)}
                <li role="option" aria-selected={i === hi}><button type="button" onclick={() => take(p)} class:hi={i === hi}>
                  <span>{p.name}</span><span class="num">{m(p.price)}{p.unit === 'kg' ? '/kg' : ''}</span>
                </button></li>
              {/each}
            </ul>
          {/if}
        </div>

        {#if checked}
          <div class="check-card">
            <div><span>{checked.name}</span><strong class="num">{m(checked.price)}{checked.unit === 'kg' ? ' el kilo' : ''}</strong></div>
            <span class="soft">{checked.stock > 0 ? `Hay ${qtyText(checked.stock, checked.unit)}` : 'Agotado'}</span>
            <button type="button" class="ghost" onclick={() => { const p = checked!; checked = null; take(p); }} disabled={checked.stock <= 0}>Agregar</button>
            <button type="button" class="ico" onclick={() => (checked = null)} aria-label="Cerrar consulta"><X size={16} /></button>
          </div>
        {/if}

        <div class="last" aria-live="polite">
          {#if last}
            {@const p = byCode(last.code)}
            <span class="last-q num">{qtyText(last.qty, p.unit)}</span>
            <span class="last-n">{p.name}</span>
            <span class="last-p num">{m(lineCents({ priceCents: p.price, qty: last.qty }))}</span>
          {:else}
            <span class="last-n idle">Listo para el siguiente cliente</span>
          {/if}
        </div>

        <ol class="lines">
          {#each ticket as l (l.id)}
            {@const p = byCode(l.code)}
            <li class:sel={selectedId === l.id} class:fresh={lastId === l.id}>
              <button type="button" class="row" onclick={() => (selectedId = selectedId === l.id ? null : l.id)} aria-expanded={selectedId === l.id}>
                <span class="num q">{qtyText(l.qty, p.unit)}</span>
                <span class="n">{p.name}<small class="num">{m(p.price)}{p.unit === 'kg' ? '/kg' : ' c/u'}</small></span>
                <span class="num">{m(lineCents({ priceCents: p.price, qty: l.qty }))}</span>
              </button>
              {#if selectedId === l.id}
                <span class="row-acts">
                  {#if p.unit === 'pza'}
                    <button type="button" class="ico" onclick={() => bump(l, -1)} aria-label="Uno menos"><Minus size={16} /></button>
                    <button type="button" class="ico" onclick={() => bump(l, 1)} aria-label="Uno más"><Plus size={16} /></button>
                  {/if}
                  <button type="button" class="ico bad" onclick={() => drop(l.id)} aria-label="Quitar {p.name}"><Trash2 size={16} /></button>
                </span>
              {/if}
            </li>
          {/each}
        </ol>
        {#if parked.length}
          <div class="parked">
            {#each parked as pk (pk.id)}
              <button type="button" class="ghost" onclick={() => resume(pk.id)}><Pause size={14} /> En espera de las {pk.at}, {pk.lines.length} productos</button>
            {/each}
          </div>
        {/if}
      </section>

      <aside class="right">
        <div class="tag-card">
          <span class="tag-l">Total</span>
          <strong class="tag-t num">{m(tTotals.total)}</strong>
          <span class="tag-s num">{pieces.toLocaleString('es-MX', { maximumFractionDigits: 2 })} artículos, IVA incluido {m(tTotals.iva)}</span>
        </div>
        {#if on('rapidas')}
          <div class="keys">
            {#each quickKeys as p (p.code)}
              <button type="button" onclick={() => take(p)} disabled={p.stock <= 0}>
                <span>{p.key}</span>
                <small class="num">{m(p.price)}{#if p.unit === 'kg'}<Scale size={11} />{/if}</small>
              </button>
            {/each}
          </div>
        {/if}
        <div class="go">
          <button type="button" class="ghost" onclick={park} disabled={!ticket.length}>Espera</button>
          <button type="button" class="ghost" onclick={() => { ticket = []; lastId = null; }} disabled={!ticket.length}>Cancelar</button>
          {#if on('fiado')}<button type="button" class="ghost" onclick={() => { picking = true; acctQ = ''; }} disabled={!ticket.length}><BookUser size={16} /> Fiar</button>{/if}
          <button type="button" class="cta" onclick={openPay} disabled={!ticket.length}>Cobrar <kbd>F12</kbd></button>
        </div>
      </aside>
    </main>

  {:else if view === 'fiado'}
    <main class="pane split">
      <section>
        <h1>Fiado</h1>
        <p class="soft">Lo que deben tus clientes de confianza: {m(accounts.reduce((s, a) => s + a.owed, 0))}</p>
        <ul class="accts">
          {#each accounts as a (a.id)}
            <li><button type="button" class:on={openAcct === a.id} onclick={() => { openAcct = a.id; abono = ''; }}>
              <span class="a-n">{a.name}</span>
              <span class="meter" aria-hidden="true"><i style="width:{Math.min(100, (a.owed / a.limit) * 100)}%" class:full={a.owed / a.limit > 0.85}></i></span>
              <span class="num">{m(a.owed)}<small> de {m(a.limit)}</small></span>
            </button></li>
          {/each}
        </ul>
      </section>
      <section class="sheet">
        {#if openAcct}
          {@const a = accounts.find((x) => x.id === openAcct)!}
          <h2>{a.name}</h2>
          <a class="soft" href="tel:{a.phone.replace(/\s/g, '')}">{a.phone}</a>
          <p class="big num">{m(a.owed)}</p>
          <p class="soft">Puede llevar {m(Math.max(0, a.limit - a.owed))} más.</p>
          <div class="inline">
            <input bind:value={abono} inputmode="decimal" placeholder="Abono" aria-label="Importe del abono" />
            <button type="button" class="cta" onclick={() => abonar(a)} disabled={!toCents(abono) || !a.owed}>Registrar abono</button>
          </div>
          <ul class="moves">
            {#each a.moves.slice().reverse() as mv, i (i)}<li><span>{mv.text}</span><span class="soft">{mv.at}</span><span class="num" class:good={mv.cents < 0}>{mv.cents < 0 ? '−' : ''}{m(Math.abs(mv.cents))}</span></li>{/each}
          </ul>
        {:else}
          <p class="soft">Elige un cliente para ver su cuenta o registrar un abono.</p>
        {/if}
      </section>
    </main>

  {:else}
    <main class="pane split">
      <section>
        <h1>Corte de caja</h1>
        <dl class="calc">
          <div><dt>Fondo inicial</dt><dd class="num">{m(opening)}</dd></div>
          <div><dt>Ventas en efectivo</dt><dd class="num">{m(sumBy('efectivo'))}</dd></div>
          <div><dt>Abonos de fiado</dt><dd class="num">{m(cashIn)}</dd></div>
          {#each cashOut as o, i (i)}<div><dt>Retiro: {o.text}</dt><dd class="num">−{m(o.cents)}</dd></div>{/each}
          <div class="eq"><dt>Debe haber en el cajón</dt><dd class="num">{m(expected)}</dd></div>
        </dl>
        <div class="inline">
          <input bind:value={outText} placeholder="Motivo del retiro" aria-label="Motivo del retiro" />
          <input bind:value={outAmt} inputmode="decimal" placeholder="Importe" aria-label="Importe del retiro" class="short" />
          <button type="button" class="ghost" onclick={addOut} disabled={!toCents(outAmt) || !outText.trim()}>Retirar</button>
        </div>
        <dl class="calc other">
          <div><dt>Tarjeta</dt><dd class="num">{m(sumBy('tarjeta'))}</dd></div>
          <div><dt>Transferencia</dt><dd class="num">{m(sumBy('transferencia'))}</dd></div>
          <div><dt>Fiado</dt><dd class="num">{m(sumBy('fiado'))}</dd></div>
        </dl>
        <h2>Tickets del turno</h2>
        <ul class="moves">
          {#each sales.slice().reverse() as s (s.folio)}
            <li class:void={s.cancelled}>
              <span class="num">{s.folio}</span><span class="soft">{s.at} {methodName[s.method]}{s.customer ? `, ${s.customer}` : ''}</span><span class="num">{m(s.total)}</span>
              {#if !s.cancelled && s.lines.length}<button type="button" class="ghost sm" onclick={() => (receipt = s)}>Ver</button>{/if}
            </li>
          {/each}
        </ul>
      </section>
      <section class="sheet">
        <h2>Cuenta el cajón</h2>
        <div class="dens">
          {#each dens as d (d)}
            <label><span class="num">{m(d)}</span>
              <input type="number" min="0" inputmode="numeric" value={counted[d] ?? ''} oninput={(e) => (counted[d] = Math.max(0, Math.floor(Number(e.currentTarget.value) || 0)))} />
            </label>
          {/each}
        </div>
        <div class="verdict" class:ok={countedCents === expected} class:bad={countedCents && countedCents < expected}>
          <span>Contaste <b class="num">{m(countedCents)}</b></span>
          <strong class="num">{countedCents === expected ? 'Cuadra' : countedCents < expected ? `Faltan ${m(expected - countedCents)}` : `Sobran ${m(countedCents - expected)}`}</strong>
        </div>
      </section>
    </main>
  {/if}

  {#if notice}<div class="toast" class:okt={notice.tone === 'ok'} role="status">{notice.text}</div>{/if}

  {#if scale}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) scale = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="sc-t">
        <div class="dlg-h"><h2 id="sc-t">{scale.name}</h2><button type="button" class="ico" onclick={() => (scale = null)} aria-label="Cerrar"><X size={18} /></button></div>
        <div class="scale" class:reading>
          <Scale size={20} />
          <input bind:value={grams} inputmode="numeric" aria-label="Peso en gramos" onkeydown={(e) => { if (e.key === 'Enter') confirmScale(); }} />
          <span>g</span>
        </div>
        <p class="soft">{reading ? 'Leyendo la báscula…' : `${kg.toLocaleString('es-MX', { maximumFractionDigits: 3 })} kg a ${m(scale.price)} el kilo`}</p>
        <div class="presets">
          {#each [250, 500, 1000] as g (g)}<button type="button" class="ghost" onclick={() => (grams = String(g))}>{g < 1000 ? `${g} g` : '1 kg'}</button>{/each}
          <button type="button" class="ghost" onclick={readScale}>Volver a pesar</button>
        </div>
        <button type="button" class="cta wide" onclick={confirmScale} disabled={reading || kg <= 0}>Agregar {m(Math.round(scale.price * kg))}</button>
      </div>
    </div>
  {/if}

  {#if paying}
    <div class="pay-screen" role="dialog" aria-modal="true" aria-labelledby="pay-t">
      <div class="pay-l">
        <button type="button" class="ico" onclick={() => (paying = false)} aria-label="Volver al ticket"><ArrowLeft size={18} /></button>
        <p class="soft" id="pay-t">Cobrar</p>
        <strong class="pay-total num">{m(tTotals.total)}</strong>
        {#if on('tarjeta')}
          <div class="seg" role="radiogroup" aria-label="Forma de pago">
            {#each ['efectivo', 'tarjeta', 'transferencia'] as k (k)}
              <button type="button" role="radio" aria-checked={method === k} class:on={method === k} onclick={() => { method = k as Method; payErr = ''; }}>{methodName[k as Method]}</button>
            {/each}
          </div>
        {/if}
      </div>
      <div class="pay-r">
        {#if method === 'efectivo'}
          <p class="soft">Toca los billetes que te dio el cliente</p>
          <div class="bills">
            {#each bills as b (b.c)}<button type="button" class="bill" style="--tone:{b.tone}" onclick={() => { typed = ''; received += b.c; payErr = ''; }}><span>{b.label}</span></button>{/each}
          </div>
          <div class="coins">
            {#each coins as c (c)}<button type="button" class="coin" onclick={() => { typed = ''; received += c; }}>{m(c).replace('.00', '')}</button>{/each}
            <button type="button" class="ghost sm" onclick={() => { received = tTotals.total; typed = ''; }}>Exacto</button>
            <button type="button" class="ghost sm" onclick={() => { received = 0; typed = ''; }}>Borrar</button>
          </div>
          <label class="recv"><span>Recibido</span><input value={typed || (received ? (received / 100).toFixed(2) : '')} oninput={(e) => (typed = e.currentTarget.value)} inputmode="decimal" placeholder="0.00" /></label>
          <div class="change" class:short={changeDue < 0}>
            <span>{changeDue < 0 ? 'Falta' : 'Cambio'}</span>
            <strong class="num">{m(Math.abs(got ? changeDue : 0))}</strong>
          </div>
          {#if payErr}<p class="err" role="alert">{payErr}</p>{/if}
          <button type="button" class="cta wide" onclick={() => finish('efectivo')} disabled={got < tTotals.total}><Check size={18} /> Cobrar y abrir cajón</button>
        {:else}
          <div class="terminal">
            <Calculator size={28} />
            <p>{method === 'tarjeta' ? `Pasa ${m(tTotals.total)} en la terminal y espera "Aprobada".` : `Confirma en la app del banco que llegaron ${m(tTotals.total)}.`}</p>
          </div>
          <button type="button" class="cta wide" onclick={() => finish(method)}><Check size={18} /> {method === 'tarjeta' ? 'La terminal aprobó' : 'Ya llegó'}</button>
        {/if}
      </div>
    </div>
  {/if}

  {#if picking}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) picking = false; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="pk-t">
        <div class="dlg-h"><h2 id="pk-t">Fiar {m(tTotals.total)} a…</h2><button type="button" class="ico" onclick={() => (picking = false)} aria-label="Cerrar"><X size={18} /></button></div>
        <label class="find"><Search size={16} /><span class="sr-only">Buscar cliente</span><input bind:value={acctQ} placeholder="Nombre" {@attach (el) => el.focus()} /></label>
        <ul class="accts compact">
          {#each accounts.filter((a) => a.name.toLowerCase().includes(acctQ.toLowerCase())) as a (a.id)}
            {@const over = a.owed + tTotals.total > a.limit}
            <li><button type="button" onclick={() => fiar(a)} class:over>
              <span class="a-n">{a.name}</span>
              <span class="num">{over ? 'Pasa su límite' : `Quedaría en ${m(a.owed + tTotals.total)}`}</span>
            </button></li>
          {/each}
        </ul>
      </div>
    </div>
  {/if}

  {#if receipt}
    <div class="scrim" role="presentation">
      <div class="dlg done" role="dialog" aria-modal="true" aria-label="Venta registrada">
        {#if receipt.method === 'efectivo' && receipt.change}
          <p class="soft">Cambio</p>
          <strong class="done-big num">{m(receipt.change)}</strong>
        {:else}
          <p class="soft">{receipt.method === 'fiado' ? `Fiado a ${receipt.customer}` : 'Pagado'}</p>
          <strong class="done-big num">{m(receipt.total)}</strong>
        {/if}
        <article class="paper printable">
          <header><b>{look.businessName}</b><span>{look.tagline}</span></header>
          <div><span>Folio {receipt.folio}</span><span>{receipt.at}</span></div>
          <hr />
          {#each receipt.lines as l, i (i)}<div><span>{qtyText(l.qty, l.unit)} {l.name}</span><span>{m(l.cents)}</span></div>{/each}
          <hr />
          <div><span>Subtotal</span><span>{m(receipt.base)}</span></div>
          <div><span>IVA</span><span>{m(receipt.iva)}</span></div>
          <div class="t"><span>Total</span><span>{m(receipt.total)}</span></div>
          <div><span>{methodName[receipt.method]}</span><span>{m(receipt.got)}</span></div>
          {#if receipt.change}<div><span>Cambio</span><span>{m(receipt.change)}</span></div>{/if}
        </article>
        <div class="done-acts">
          <button type="button" class="ghost" onclick={() => window.print()}><Printer size={16} /> Imprimir</button>
          <button type="button" class="cta" onclick={nextCustomer} {@attach (el) => el.focus()}>Siguiente cliente</button>
        </div>
      </div>
    </div>
  {/if}
</div>

<style>
  .pos {
    --pad: 1.25rem; --bad: #c0392b; --good: #2f7d4a;
    position: fixed; inset: 0; display: grid; grid-template-rows: auto minmax(0, 1fr); grid-template-columns: minmax(0, 1fr);
    background: var(--paper); color: var(--ink); font-family: var(--font); line-height: 1.4; overflow: hidden;
  }
  .pos :global(*) { box-sizing: border-box; }
  .num { font-variant-numeric: tabular-nums; }
  .soft { color: var(--muted); }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); white-space: nowrap; }
  button, input { font: inherit; color: inherit; }
  /* app.css da sombra y relleno a todo input; aquí cada campo define el suyo. */
  input { padding: 0; box-shadow: none !important; border-radius: 0; }
  button { cursor: pointer; }
  button:disabled { opacity: 0.4; cursor: not-allowed; }
  :is(button, input, a):focus-visible { outline: 2px solid var(--ink); outline-offset: 2px; }
  kbd { font: inherit; font-size: 0.72em; padding: 0.1em 0.4em; border: 1px solid currentColor; border-radius: 4px; opacity: 0.6; }

  .bar { display: flex; align-items: center; gap: 0.75rem; padding: 0.6rem var(--pad); border-bottom: 1px solid var(--line); }
  .brand { display: flex; align-items: baseline; gap: 0.6rem; min-width: 0; overflow: hidden; }
  .brand img { width: 28px; height: 28px; object-fit: contain; align-self: center; }
  .brand strong { font-size: 1.05rem; letter-spacing: -0.01em; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .brand span { color: var(--muted); font-size: 0.9rem; white-space: nowrap; }
  .bar nav { margin-left: auto; display: flex; gap: 0.25rem; }
  .bar nav button { min-height: 40px; padding: 0 0.9rem; border: 0; background: none; color: var(--muted); font-weight: 500; }
  .bar nav button.on { color: var(--ink); box-shadow: inset 0 -2px 0 var(--ink); }
  .ico { width: 40px; height: 40px; flex: none; display: grid; place-items: center; border: 0; border-radius: var(--radius); background: none; color: var(--muted); }
  .ico:hover { color: var(--ink); background: var(--line); }
  .ico.bad { color: var(--bad); }
  .ghost { display: inline-flex; align-items: center; justify-content: center; gap: 0.4rem; min-height: 44px; padding: 0 1rem; border: 1px solid var(--line); border-radius: var(--radius); background: var(--surface); font-weight: 500; }
  .ghost:hover:not(:disabled) { border-color: var(--ink); }
  .ghost.on { background: var(--ink); color: var(--paper); border-color: var(--ink); }
  .ghost.sm { min-height: 32px; padding: 0 0.7rem; font-size: 0.85rem; }
  .cta { display: inline-flex; align-items: center; justify-content: center; gap: 0.5rem; min-height: 56px; padding: 0 1.3rem; border: 2px solid var(--ink); border-radius: var(--radius); background: var(--ink); color: var(--paper); font-weight: 600; font-size: 1.1rem; }
  [data-buttons='contorno'] .cta { background: transparent; color: var(--ink); }
  .cta:hover:not(:disabled) { transform: translateY(-1px); }
  .cta.wide { width: 100%; margin-top: 1rem; }

  /* ——— Vender ——— */
  .sell { display: grid; grid-template-columns: minmax(0, 1fr) minmax(300px, 380px); min-height: 0; }
  .left { display: flex; flex-direction: column; min-height: 0; padding: var(--pad) var(--pad) 0; }
  .capture { position: relative; display: flex; gap: 0.6rem; }
  .scan { flex: 1; min-width: 0; display: flex; align-items: center; gap: 0.75rem; height: 64px; padding: 0 1.1rem; border: 2px solid var(--ink); border-radius: var(--radius); background: var(--surface); }
  .checking .scan { border-style: dashed; }
  .scan input { flex: 1; min-width: 0; border: 0; outline: none; background: none; font-size: 1.3rem; }
  .scan input::placeholder { color: var(--muted); }
  .mult { padding: 0.15rem 0.5rem; border-radius: var(--radius); background: var(--accent); color: var(--accent-ink); font-size: 1.05rem; }
  .capture > .ghost { min-height: 64px; }
  .suggest { position: absolute; top: calc(100% + 6px); left: 0; right: 0; z-index: 5; margin: 0; padding: 0.3rem; list-style: none; border: 1px solid var(--line); border-radius: var(--radius); background: var(--surface); box-shadow: 0 12px 30px #0002; }
  .suggest button { width: 100%; display: flex; justify-content: space-between; gap: 1rem; padding: 0.7rem 0.8rem; border: 0; border-radius: var(--radius); background: none; text-align: left; }
  .suggest button.hi, .suggest button:hover { background: var(--line); }
  .check-card { display: flex; align-items: center; gap: 1rem; margin-top: 0.75rem; padding: 0.8rem 0.8rem 0.8rem 1.1rem; border-radius: var(--radius); background: var(--accent); color: var(--accent-ink); }
  .check-card > div { flex: 1; display: flex; flex-direction: column; }
  .check-card strong { font-size: 1.7rem; letter-spacing: -0.02em; }
  .check-card .soft { color: inherit; opacity: 0.75; }
  .check-card .ghost { background: transparent; border-color: currentColor; }
  .check-card .ico { color: inherit; }

  .last { display: grid; grid-template-columns: auto minmax(0, 1fr) auto; align-items: baseline; gap: 1rem; padding: 1.6rem 0 1.1rem; border-bottom: 2px solid var(--ink); }
  .last-q { font-size: 1.4rem; color: var(--muted); }
  .last-n { font-size: clamp(1.4rem, 2.6vw, 2.2rem); font-weight: 600; letter-spacing: -0.02em; line-height: 1.1; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .last-n.idle { grid-column: 1 / -1; color: var(--muted); font-weight: 400; }
  .last-p { font-size: clamp(1.4rem, 2.6vw, 2.2rem); font-weight: 600; }
  .lines { flex: 1; overflow-y: auto; margin: 0; padding: 0 0 1rem; list-style: none; }
  .lines li { display: flex; align-items: center; border-bottom: 1px solid var(--line); }
  .lines li.fresh { animation: flash 700ms ease-out; }
  @keyframes flash { from { background: color-mix(in srgb, var(--accent) 45%, transparent); } }
  .row { flex: 1; min-width: 0; display: grid; grid-template-columns: 4.5rem minmax(0, 1fr) auto; align-items: baseline; gap: 0.75rem; padding: 0.75rem 0.25rem; border: 0; background: none; text-align: left; }
  .row .q { color: var(--muted); }
  .row .n { display: flex; flex-direction: column; overflow: hidden; }
  .row small { color: var(--muted); font-size: 0.8rem; }
  .sel { background: color-mix(in srgb, var(--ink) 5%, transparent); }
  .row-acts { display: flex; gap: 0.15rem; padding-right: 0.25rem; }
  .parked { display: flex; flex-wrap: wrap; gap: 0.5rem; padding: 0.75rem 0; border-top: 1px solid var(--line); }

  .right { display: flex; flex-direction: column; gap: 1rem; min-height: 0; padding: var(--pad); border-left: 1px solid var(--line); background: var(--surface); }
  .tag-card { position: relative; display: flex; flex-direction: column; padding: 1.1rem 1.2rem 1.2rem; border-radius: var(--radius); background: var(--accent); color: var(--accent-ink); box-shadow: var(--shadow-offset) var(--shadow-offset) 0 var(--ink); }
  .tag-card::before { content: ''; position: absolute; top: 14px; right: 14px; width: 10px; height: 10px; border-radius: 50%; background: var(--surface); box-shadow: inset 0 0 0 2px color-mix(in srgb, var(--accent-ink) 30%, transparent); }
  .tag-l { font-weight: 500; }
  .tag-t { font-size: clamp(2.6rem, 4.6vw, 3.6rem); font-weight: 700; letter-spacing: -0.04em; line-height: 1; margin: 0.35rem 0 0.5rem; }
  .tag-s { font-size: 0.85rem; opacity: 0.75; }
  .keys { flex: 1; min-height: 0; overflow-y: auto; display: grid; grid-template-columns: repeat(3, 1fr); gap: 0.4rem; align-content: start; }
  .keys button { display: flex; flex-direction: column; align-items: flex-start; justify-content: space-between; gap: 0.3rem; min-height: 70px; padding: 0.6rem 0.7rem; border: 1px solid var(--line); border-radius: var(--radius); background: var(--paper); text-align: left; font-weight: 600; }
  .keys button:hover:not(:disabled) { border-color: var(--ink); }
  .keys button:active:not(:disabled) { transform: scale(0.97); }
  .keys small { display: inline-flex; align-items: center; gap: 0.25rem; color: var(--muted); font-weight: 400; font-size: 0.8rem; }
  .go { display: grid; grid-template-columns: repeat(3, 1fr); gap: 0.4rem; margin-top: auto; }
  .go .cta { grid-column: 1 / -1; }

  /* ——— Páginas ——— */
  .pane { overflow-y: auto; padding: 1.5rem var(--pad) 5rem; }
  .split { display: grid; grid-template-columns: minmax(0, 1.2fr) minmax(0, 1fr); gap: 2.5rem; align-items: start; }
  h1 { margin: 0; font-size: 2rem; letter-spacing: -0.03em; }
  h2 { margin: 1.8rem 0 0.6rem; font-size: 1.15rem; letter-spacing: -0.01em; }
  .sheet { padding: 1.4rem; border: 1px solid var(--line); border-radius: var(--radius); background: var(--surface); }
  .sheet h2:first-child { margin-top: 0; }
  .big { margin: 0.6rem 0 0.2rem; font-size: 2.6rem; font-weight: 700; letter-spacing: -0.03em; }
  .accts { margin: 1.2rem 0 0; padding: 0; list-style: none; }
  .accts button { width: 100%; display: grid; grid-template-columns: minmax(0, 1fr) 120px auto; align-items: center; gap: 1rem; padding: 0.9rem 0.25rem; border: 0; border-bottom: 1px solid var(--line); background: none; text-align: left; }
  .accts button.on { box-shadow: inset 3px 0 0 var(--ink); padding-left: 0.8rem; }
  .accts small { color: var(--muted); }
  .accts.compact button { grid-template-columns: minmax(0, 1fr) auto; }
  .accts button.over .num { color: var(--bad); }
  .a-n { font-weight: 600; }
  .meter { height: 6px; border-radius: 3px; background: var(--line); overflow: hidden; }
  .meter i { display: block; height: 100%; background: var(--ink); }
  .meter i.full { background: var(--bad); }
  .inline { display: flex; flex-wrap: wrap; gap: 0.5rem; margin-top: 1rem; }
  .inline input, .find input { flex: 1; min-width: 0; height: 48px; padding: 0 0.9rem; border: 1px solid var(--line); border-radius: var(--radius); background: var(--paper); }
  .inline input.short { flex: 0 1 120px; }
  .inline .cta { min-height: 48px; font-size: 1rem; }
  .moves { margin: 0.8rem 0 0; padding: 0; list-style: none; }
  .moves li { display: grid; grid-template-columns: minmax(0, 1fr) auto auto auto; align-items: center; gap: 0.8rem; padding: 0.6rem 0; border-bottom: 1px solid var(--line); }
  .moves li.void { opacity: 0.45; text-decoration: line-through; }
  .good { color: var(--good); }
  .calc { margin: 1.2rem 0 0; }
  .calc div { display: flex; justify-content: space-between; gap: 1rem; padding: 0.45rem 0; }
  .calc dt { color: var(--muted); }
  .calc dd { margin: 0; }
  .calc .eq { margin-top: 0.4rem; padding-top: 0.8rem; border-top: 2px solid var(--ink); font-size: 1.25rem; font-weight: 700; }
  .calc .eq dt { color: var(--ink); }
  .calc.other { margin-top: 1.5rem; padding-top: 0.6rem; border-top: 1px solid var(--line); }
  .dens { display: grid; grid-template-columns: 1fr 1fr; gap: 0.4rem 1rem; }
  .dens label { display: flex; align-items: center; justify-content: space-between; gap: 0.6rem; padding: 0.3rem 0; border-bottom: 1px solid var(--line); }
  .dens input { width: 76px; height: 40px; padding: 0 0.6rem; border: 1px solid var(--line); border-radius: var(--radius); background: var(--paper); text-align: right; }
  .verdict { display: flex; justify-content: space-between; align-items: baseline; flex-wrap: wrap; gap: 0.5rem; margin-top: 1.2rem; padding: 1rem 1.1rem; border-radius: var(--radius); background: var(--line); }
  .verdict strong { font-size: 1.4rem; }
  .verdict.ok { background: var(--accent); color: var(--accent-ink); }
  .verdict.bad strong { color: var(--bad); }

  /* ——— Diálogos ——— */
  .toast { position: fixed; left: 50%; bottom: 1.5rem; transform: translateX(-50%); z-index: 60; max-width: min(92vw, 520px); padding: 0.85rem 1.2rem; border-radius: var(--radius); background: var(--bad); color: #fff; font-weight: 500; box-shadow: 0 10px 30px #0003; }
  .toast.okt { background: var(--ink); color: var(--paper); }
  .scrim { position: fixed; inset: 0; z-index: 50; display: grid; place-items: center; padding: 1rem; background: color-mix(in srgb, var(--ink) 45%, transparent); }
  .dlg { width: min(100%, 460px); max-height: calc(100vh - 2rem); overflow-y: auto; padding: 1.4rem; border-radius: calc(var(--radius) + 4px); background: var(--surface); box-shadow: 0 30px 70px #0004; }
  .dlg-h { display: flex; justify-content: space-between; align-items: center; gap: 1rem; }
  .dlg-h h2 { margin: 0; font-size: 1.35rem; }
  .scale { display: flex; align-items: center; gap: 0.8rem; margin-top: 1.2rem; padding: 0 1.2rem; height: 84px; border: 2px solid var(--ink); border-radius: var(--radius); }
  .scale input { flex: 1; min-width: 0; border: 0; outline: none; background: none; font-size: 2.6rem; font-weight: 700; text-align: right; font-variant-numeric: tabular-nums; }
  .scale span { font-size: 1.4rem; color: var(--muted); }
  .scale.reading input { color: var(--muted); }
  .presets { display: flex; flex-wrap: wrap; gap: 0.4rem; margin-top: 0.8rem; }
  .find { display: flex; align-items: center; gap: 0.5rem; margin-top: 1rem; color: var(--muted); }

  .pay-screen { position: fixed; inset: 0; z-index: 45; display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1.1fr); background: var(--paper); animation: in 160ms ease-out; }
  @keyframes in { from { opacity: 0; } }
  .pay-l { display: flex; flex-direction: column; align-items: flex-start; gap: 0.5rem; padding: 2rem; background: var(--accent); color: var(--accent-ink); }
  .pay-l .soft { color: inherit; opacity: 0.75; margin: auto 0 0; font-size: 1.2rem; }
  .pay-l .ico { color: inherit; }
  .pay-total { font-size: clamp(3.4rem, 9vw, 7.5rem); font-weight: 700; letter-spacing: -0.05em; line-height: 0.95; }
  .seg { display: inline-flex; gap: 0.25rem; margin: 1.5rem 0 auto; padding: 0.25rem; border-radius: calc(var(--radius) + 4px); background: color-mix(in srgb, var(--accent-ink) 12%, transparent); }
  .seg button { min-height: 44px; padding: 0 1rem; border: 0; border-radius: var(--radius); background: none; color: inherit; font-weight: 500; }
  .seg button.on { background: var(--accent-ink); color: var(--accent); }
  .pay-r { display: flex; flex-direction: column; justify-content: center; padding: 2rem clamp(1.2rem, 4vw, 3.5rem); overflow-y: auto; }
  .bills { display: grid; grid-template-columns: repeat(3, 1fr); gap: 0.6rem; margin-top: 0.6rem; }
  .bill { position: relative; aspect-ratio: 2.2; border: 0; border-radius: 6px; background: var(--tone); color: #fff; overflow: hidden; font-weight: 700; font-size: 1.3rem; box-shadow: inset 0 0 0 4px color-mix(in srgb, #fff 22%, transparent); transition: transform 90ms; }
  .bill::after { content: ''; position: absolute; right: 12%; top: 50%; width: 34%; aspect-ratio: 1; border-radius: 50%; transform: translateY(-50%); background: color-mix(in srgb, #fff 16%, transparent); }
  .bill span { position: absolute; left: 12%; top: 50%; transform: translateY(-50%); }
  .bill:active { transform: scale(0.95) rotate(-1deg); }
  .coins { display: flex; flex-wrap: wrap; gap: 0.4rem; margin-top: 0.7rem; align-items: center; }
  .coin { width: 52px; height: 52px; border: 2px solid var(--line); border-radius: 50%; background: var(--surface); font-weight: 600; font-size: 0.85rem; }
  .recv { display: flex; align-items: center; justify-content: space-between; gap: 1rem; margin-top: 1.4rem; padding-bottom: 0.4rem; border-bottom: 1px solid var(--line); color: var(--muted); }
  .recv input { width: 60%; border: 0; outline: none; background: none; text-align: right; font-size: 1.8rem; font-weight: 600; color: var(--ink); font-variant-numeric: tabular-nums; }
  .change { display: flex; justify-content: space-between; align-items: baseline; margin-top: 0.8rem; }
  .change span { font-size: 1.2rem; }
  .change strong { font-size: clamp(2.4rem, 5vw, 3.6rem); font-weight: 700; letter-spacing: -0.04em; }
  .change.short strong { color: var(--bad); }
  .terminal { display: flex; flex-direction: column; gap: 0.8rem; padding: 1.5rem; border: 2px dashed var(--line); border-radius: var(--radius); }
  .terminal p { margin: 0; font-size: 1.25rem; line-height: 1.35; }
  .err { margin: 0.6rem 0 0; color: var(--bad); font-weight: 500; }

  .done { text-align: center; width: min(100%, 400px); }
  .done > .soft { margin: 0.4rem 0 0; font-size: 1.1rem; }
  .done-big { display: block; font-size: 3.8rem; font-weight: 700; letter-spacing: -0.04em; line-height: 1.05; }
  .paper { margin: 1.2rem 0 0; padding: 1rem 1.1rem 1.4rem; background: #fff; color: #222; text-align: left; font: 0.82rem/1.55 ui-monospace, 'Cascadia Mono', Consolas, monospace; border: 1px solid #ddd; }
  .paper header { display: grid; justify-items: center; margin-bottom: 0.6rem; }
  .paper div { display: flex; justify-content: space-between; gap: 0.8rem; }
  .paper .t { font-weight: 700; font-size: 0.95rem; }
  .paper hr { border: 0; border-top: 1px dashed #aaa; margin: 0.4rem 0; }
  .done-acts { display: grid; grid-template-columns: auto 1fr; gap: 0.5rem; margin-top: 1rem; }

  @media (max-width: 900px) {
    .sell { grid-template-columns: minmax(0, 1fr); grid-template-rows: minmax(0, 1fr) auto; }
    .right { border-left: 0; border-top: 1px solid var(--line); padding: 0.8rem 0.8rem 4.4rem; gap: 0.6rem; }
    .tag-card { flex-direction: row; align-items: baseline; justify-content: space-between; flex-wrap: wrap; padding: 0.7rem 1rem; }
    .tag-t { font-size: 2.1rem; margin: 0; }
    .tag-s { flex-basis: 100%; }
    .tag-card::before { display: none; }
    .keys { flex: none; grid-template-columns: repeat(4, 1fr); max-height: 150px; }
    .keys button { min-height: 52px; }
    .go { grid-template-columns: repeat(4, 1fr); }
    .go .cta { grid-column: auto; min-height: 44px; font-size: 1rem; }
    .go .cta kbd { display: none; }
    .split { grid-template-columns: minmax(0, 1fr); gap: 1.5rem; }
    .pay-screen { grid-template-columns: minmax(0, 1fr); grid-template-rows: auto minmax(0, 1fr); }
    .pay-l { padding: 1rem 1.2rem; }
    .pay-l .soft { margin-top: 0; }
    .seg { margin: 0.6rem 0 0; }
  }
  @media (max-width: 560px) {
    .brand span, .capture > .ghost kbd { display: none; }
    .bar { gap: 0.3rem; padding: 0.5rem 0.6rem; }
    .bar nav button { padding: 0 0.55rem; }
    .left { padding: 0.8rem 0.8rem 0; }
    .scan { height: 56px; }
    .scan input { font-size: 1.05rem; }
    .capture > .ghost { min-height: 56px; padding: 0 0.7rem; }
    .last { padding: 1rem 0 0.8rem; }
    .row { grid-template-columns: 3.5rem minmax(0, 1fr) auto; }
    .keys { grid-template-columns: repeat(3, 1fr); }
    .go { grid-template-columns: repeat(3, 1fr); }
    .go .cta { grid-column: 1 / -1; }
    .accts button { grid-template-columns: minmax(0, 1fr) auto; }
    .accts .meter { display: none; }
    .bills { grid-template-columns: repeat(2, 1fr); }
  }
  /* Con un diálogo abierto, el botón flotante de Personalizar no tapa sus acciones. */
  .pos.modal :global(.studio-launcher) { display: none; }
  @media (prefers-reduced-motion: reduce) { .pos :global(*) { animation: none !important; transition: none !important; } }
  @media print {
    :global(body *) { visibility: hidden; }
    .printable, .printable :global(*) { visibility: visible; }
    .printable { position: fixed; inset: 0 auto auto 0; width: 80mm; border: 0; }
  }
</style>
