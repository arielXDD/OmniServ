<script lang="ts">
  import { ShoppingCart, ScanLine, BookUser, BarChart3, Search, X, Plus, Minus, Check, Trash2, Banknote, CreditCard, ArrowRightLeft, CupSoda, Milk, Wheat, Cookie, SprayCan, ReceiptText } from 'lucide-svelte';
  import AppShell from './AppShell.svelte';
  import CobroTransferencia from './CobroTransferencia.svelte';
  import { pesos, iniciales, tap } from './app';

  // Caja de mostrador para abarrotes en el teléfono: productos grandes para tocar, ticket, cobro con
  // cambio, fiado y corte del día. Productos, clientes y ventas son de ejemplo.
  const theme = {
    '--ink': '#161616', '--paper': '#f1f2ee', '--surface': '#ffffff', '--line': '#e2e4dd',
    '--muted': '#62655e', '--accent': '#1f7a4d', '--on-accent': '#ffffff',
  };

  type Cat = 'Todo' | 'Abarrotes' | 'Bebidas' | 'Lácteos' | 'Botanas' | 'Limpieza';
  const cats: Cat[] = ['Todo', 'Abarrotes', 'Bebidas', 'Lácteos', 'Botanas', 'Limpieza'];
  const tonos: Record<Exclude<Cat, 'Todo'>, string> = { Abarrotes: '#b7791f', Bebidas: '#2b6cb0', 'Lácteos': '#4a7f9e', Botanas: '#c05621', Limpieza: '#6b46c1' };
  /** Ícono de cada categoría en lugar de las iniciales del producto (D.26). */
  const iconos: Record<Exclude<Cat, 'Todo'>, typeof Milk> = { Abarrotes: Wheat, Bebidas: CupSoda, 'Lácteos': Milk, Botanas: Cookie, Limpieza: SprayCan };
  type Prod = { code: string; name: string; cat: Exclude<Cat, 'Todo'>; price: number; stock: number };
  const prods: Prod[] = [
    { code: '7501055300075', name: 'Coca-Cola 600 ml', cat: 'Bebidas', price: 1800, stock: 48 },
    { code: '7501000111206', name: 'Agua Ciel 1 L', cat: 'Bebidas', price: 1300, stock: 30 },
    { code: '7501020515343', name: 'Jugo Del Valle 1 L', cat: 'Bebidas', price: 2800, stock: 12 },
    { code: '7501020500189', name: 'Leche Lala 1 L', cat: 'Lácteos', price: 2900, stock: 20 },
    { code: '7501020565003', name: 'Yogurt natural 1 kg', cat: 'Lácteos', price: 4200, stock: 6 },
    { code: '7501040090012', name: 'Queso panela 400 g', cat: 'Lácteos', price: 6900, stock: 5 },
    { code: '7501000613456', name: 'Arroz 1 kg', cat: 'Abarrotes', price: 3200, stock: 25 },
    { code: '7501000613457', name: 'Frijol negro 1 kg', cat: 'Abarrotes', price: 3800, stock: 18 },
    { code: '7501030420017', name: 'Aceite 1 L', cat: 'Abarrotes', price: 4600, stock: 14 },
    { code: '7501000653001', name: 'Azúcar 1 kg', cat: 'Abarrotes', price: 3100, stock: 22 },
    { code: '7501000112007', name: 'Huevo 12 piezas', cat: 'Abarrotes', price: 4500, stock: 16 },
    { code: '7501000000017', name: 'Pan de caja grande', cat: 'Abarrotes', price: 5200, stock: 9 },
    { code: '7501011100013', name: 'Papas sal 45 g', cat: 'Botanas', price: 1900, stock: 40 },
    { code: '7501011100020', name: 'Galletas Marías', cat: 'Botanas', price: 2100, stock: 26 },
    { code: '7501011100037', name: 'Cacahuates 100 g', cat: 'Botanas', price: 1600, stock: 19 },
    { code: '7501025400019', name: 'Detergente 1 kg', cat: 'Limpieza', price: 4300, stock: 11 },
    { code: '7501025400026', name: 'Cloro 1 L', cat: 'Limpieza', price: 2200, stock: 15 },
    { code: '7501025400033', name: 'Papel higiénico 4', cat: 'Limpieza', price: 3600, stock: 13 },
  ];

  let tab = $state('vender');
  let cat = $state<Cat>('Todo');
  let q = $state('');
  const visibles = $derived(prods.filter((p) => (cat === 'Todo' || p.cat === cat) && (!q.trim() || p.name.toLowerCase().includes(q.trim().toLowerCase()) || p.code.includes(q.trim()))));

  type Linea = { p: Prod; qty: number };
  let ticket = $state<Linea[]>([]);
  const piezas = $derived(ticket.reduce((s, l) => s + l.qty, 0));
  const total = $derived(ticket.reduce((s, l) => s + l.p.price * l.qty, 0));
  const enTicket = (p: Prod) => ticket.find((l) => l.p.code === p.code)?.qty ?? 0;
  function agregar(p: Prod) {
    tap();
    const l = ticket.find((x) => x.p.code === p.code);
    if (l) l.qty++; else ticket.push({ p, qty: 1 });
  }
  function cambiar(l: Linea, d: number) { l.qty += d; if (l.qty <= 0) ticket = ticket.filter((x) => x !== l); }
  function buscarEnter() {
    const exacto = prods.find((p) => p.code === q.trim());
    if (exacto) { agregar(exacto); q = ''; }
    else if (visibles.length === 1) { agregar(visibles[0]); q = ''; }
  }

  // ——— Cobro ———
  let verTicket = $state(false);
  let metodo = $state<'Efectivo' | 'Tarjeta' | 'Transferencia' | 'Fiado'>('Efectivo');
  /** Editando las cuentas de transferencia: se oculta el botón de cobrar (D.22). */
  let editandoCuentas = $state(false);
  let recibido = $state(0);
  let fiadoA = $state('c1');
  const billetes = $derived([...new Set([total, Math.ceil(total / 5000) * 5000, Math.ceil(total / 10000) * 10000, Math.ceil(total / 20000) * 20000, 50000])].filter((b) => b >= total).slice(0, 4));
  type Venta = { folio: number; hora: string; total: number; metodo: string; piezas: number };
  let ventas = $state<Venta[]>([
    { folio: 1041, hora: '8:12', total: 8700, metodo: 'Efectivo', piezas: 3 },
    { folio: 1042, hora: '8:40', total: 15300, metodo: 'Tarjeta', piezas: 6 },
    { folio: 1043, hora: '9:05', total: 4600, metodo: 'Efectivo', piezas: 2 },
    { folio: 1044, hora: '9:31', total: 23900, metodo: 'Transferencia', piezas: 9 },
    { folio: 1045, hora: '10:02', total: 6200, metodo: 'Fiado', piezas: 2 },
    { folio: 1046, hora: '10:20', total: 11800, metodo: 'Efectivo', piezas: 5 },
    { folio: 1047, hora: '10:48', total: 3600, metodo: 'Efectivo', piezas: 1 },
  ]);
  let folio = 1048;
  type Cliente = { id: string; name: string; debe: number; limite: number };
  let clientes = $state<Cliente[]>([
    { id: 'c1', name: 'Doña Lupita Hernández', debe: 34500, limite: 80000 },
    { id: 'c2', name: 'Don Ramiro Juárez', debe: 12800, limite: 50000 },
    { id: 'c3', name: 'Martha Salinas', debe: 61200, limite: 60000 },
    { id: 'c4', name: 'Taller El Güero', debe: 0, limite: 100000 },
  ]);
  const cliente = (id: string) => clientes.find((c) => c.id === id)!;
  const puedeFiar = $derived(cliente(fiadoA).debe + total <= cliente(fiadoA).limite);
  const listo = $derived(total > 0 && (metodo !== 'Efectivo' || recibido >= total) && (metodo !== 'Fiado' || puedeFiar));

  let toast = $state('');
  function aviso(t: string) { toast = t; setTimeout(() => { if (toast === t) toast = ''; }, 2800); }
  function abrirTicket() { metodo = 'Efectivo'; recibido = 0; verTicket = true; }
  function cobrar() {
    const ahora = new Date();
    ventas.push({ folio: folio++, hora: `${ahora.getHours()}:${String(ahora.getMinutes()).padStart(2, '0')}`, total, metodo, piezas });
    if (metodo === 'Fiado') cliente(fiadoA).debe += total;
    aviso(metodo === 'Efectivo' ? `Cobrado. Cambio: ${pesos(recibido - total)}` : metodo === 'Fiado' ? `Anotado a ${cliente(fiadoA).name.split(' ').slice(0, 2).join(' ')}.` : `Cobrado ${pesos(total)} con ${metodo.toLowerCase()}.`);
    ticket = []; verTicket = false;
  }

  // ——— Fiado ———
  let abonando = $state<Cliente | null>(null);
  let abono = $state(10000);
  function abonar() {
    const c = abonando!;
    const a = Math.min(abono, c.debe);
    c.debe -= a;
    aviso(`Abono de ${pesos(a)} de ${c.name.split(' ').slice(0, 2).join(' ')}.`);
    abonando = null;
  }

  const vendido = $derived(ventas.reduce((s, v) => s + v.total, 0));
  const porMetodo = (m: string) => ventas.filter((v) => v.metodo === m).reduce((s, v) => s + v.total, 0);

  const tabs = $derived([
    { id: 'vender', label: 'Vender', icon: ShoppingCart, badge: piezas || undefined },
    { id: 'fiado', label: 'Fiado', icon: BookUser },
    { id: 'corte', label: 'Corte del día', icon: BarChart3 },
  ]);
</script>

{#snippet lineas()}
  <ul class="lines">
    {#each ticket as l (l.p.code)}
      <li>
        <span class="ln"><strong>{l.p.name}</strong><small class="muted">{pesos(l.p.price)} c/u · {pesos(l.p.price * l.qty)}</small></span>
        <span class="stepper">
          <button type="button" class="icon-btn sm" onclick={() => cambiar(l, -1)} aria-label="Quitar uno de {l.p.name}">{#if l.qty === 1}<Trash2 size={16} />{:else}<Minus size={16} />{/if}</button>
          <b class="num">{l.qty}</b>
          <button type="button" class="icon-btn sm" onclick={() => cambiar(l, 1)} aria-label="Agregar uno de {l.p.name}"><Plus size={16} /></button>
        </span>
      </li>
    {/each}
  </ul>
{/snippet}

<AppShell name="Abarrotes La Esquina" subtitle="Caja 1 · Turno matutino" mark="E" {theme} {tabs} bind:tab aside={tab === 'vender' ? panelTicket : undefined}>
  {#snippet sub()}
    {#if tab === 'vender'}
      <div class="carousel" aria-label="Categorías">
        {#each cats as c (c)}<button type="button" class="chip" class:on={cat === c} onclick={() => { tap(); cat = c; }}>{c}</button>{/each}
      </div>
    {/if}
  {/snippet}

  {#if tab === 'vender'}
    <label class="search"><ScanLine size={20} /><span class="sr-only">Código o nombre</span>
      <input bind:value={q} placeholder="Escanea o busca un producto" inputmode="search" onkeydown={(e) => { if (e.key === 'Enter') buscarEnter(); }} />
      {#if q}<button type="button" class="clear" onclick={() => (q = '')} aria-label="Borrar búsqueda"><X size={18} /></button>{:else}<Search size={18} />{/if}
    </label>
    <div class="grid">
      {#each visibles as p (p.code)}
        {@const n = enTicket(p)}
        {@const Ic = iconos[p.cat]}
        <button type="button" class="card prod" class:in={n > 0} onclick={() => agregar(p)}>
          <span class="ph" style="--t:{tonos[p.cat]}"><Ic size={30} strokeWidth={1.75} /></span>
          <span class="pn">{p.name}</span>
          <span class="pf"><strong class="num">{pesos(p.price)}</strong><small class="muted" class:low={p.stock <= 6}>{p.stock} en existencia</small></span>
          {#if n}<b class="qty num">{n}</b>{/if}
        </button>
      {:else}
        <p class="empty">No hay productos con esa búsqueda.</p>
      {/each}
    </div>
    {#if piezas}
      <div class="pay-bar">
        <button type="button" class="btn primary wide" onclick={abrirTicket}>
          <ShoppingCart size={20} /> Cobrar {pesos(total)} <small>· {piezas} {piezas === 1 ? 'artículo' : 'artículos'}</small>
        </button>
      </div>
    {/if}

  {:else if tab === 'fiado'}
    <div class="stats">
      <div class="card stat"><small>Por cobrar</small><strong class="num">{pesos(clientes.reduce((s, c) => s + c.debe, 0))}</strong></div>
      <div class="card stat"><small>Clientes con saldo</small><strong class="num">{clientes.filter((c) => c.debe > 0).length}</strong></div>
    </div>
    <div class="fiado">
      {#each clientes as c (c.id)}
        {@const pct = Math.min(100, Math.round((c.debe / c.limite) * 100))}
        <article class="card cli">
          <header><span class="av" style="--t:#1f7a4d">{iniciales(c.name)}</span><span class="cn"><strong>{c.name}</strong><small class="muted">Límite {pesos(c.limite)}</small></span><strong class="debe num" class:over={c.debe >= c.limite}>{pesos(c.debe)}</strong></header>
          <span class="bar"><i style="width:{pct}%" class:over={pct >= 100}></i></span>
          <button type="button" class="btn wide" onclick={() => { abonando = c; abono = Math.min(10000, c.debe); }} disabled={!c.debe}>Registrar abono</button>
        </article>
      {/each}
    </div>

  {:else}
    <div class="stats">
      <div class="card stat"><small>Vendido hoy</small><strong class="num">{pesos(vendido)}</strong></div>
      <div class="card stat"><small>Tickets</small><strong class="num">{ventas.length}</strong></div>
      <div class="card stat"><small>Efectivo en caja</small><strong class="num">{pesos(porMetodo('Efectivo') + 50000)}</strong></div>
      <div class="card stat"><small>Ticket promedio</small><strong class="num">{pesos(Math.round(vendido / Math.max(1, ventas.length)))}</strong></div>
    </div>
    <div class="card methods">
      {#each ['Efectivo', 'Tarjeta', 'Transferencia', 'Fiado'] as mt (mt)}
        {@const v = porMetodo(mt)}
        <div class="mrow"><span>{mt}</span><span class="track"><i style="width:{vendido ? (v / vendido) * 100 : 0}%"></i></span><b class="num">{pesos(v)}</b></div>
      {/each}
    </div>
    <div class="section-h"><h2>Últimas ventas</h2></div>
    <div class="card list">
      {#each [...ventas].reverse() as v (v.folio)}
        <div class="vrow"><span><strong>Folio {v.folio}</strong><small class="muted">{v.hora} · {v.piezas} art. · {v.metodo}</small></span><b class="num">{pesos(v.total)}</b></div>
      {/each}
    </div>
    <p class="muted small">Fondo de caja: {pesos(50000)}.</p>
  {/if}
</AppShell>

{#snippet panelTicket()}
  <div class="tk">
    <div class="tk-h"><ReceiptText size={20} /><h2>Ticket</h2>{#if piezas}<span class="muted">{piezas} {piezas === 1 ? 'artículo' : 'artículos'}</span>{/if}</div>
    {#if ticket.length}
      <div class="tk-body">{@render lineas()}</div>
      <div class="tk-pie">
        <button type="button" class="vaciar" onclick={() => (ticket = [])}>Vaciar ticket</button>
        <p class="tk-total"><span>Total</span><strong class="num">{pesos(total)}</strong></p>
        <button type="button" class="btn primary wide cobrar" onclick={abrirTicket}><Check size={20} /> Cobrar {pesos(total)}</button>
      </div>
    {:else}
      <div class="tk-vacio">
        <ScanLine size={34} strokeWidth={1.5} />
        <p><strong>El ticket está vacío</strong></p>
        <p class="muted">Escanea un código o haz clic en un producto para agregarlo.</p>
      </div>
    {/if}
  </div>
{/snippet}

<div class="app" style={Object.entries(theme).map(([k, v]) => `${k}:${v}`).join(';')}>
  {#if verTicket}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) verTicket = false; }}>
      <div class="sheet" role="dialog" aria-modal="true" aria-label="Ticket">
        <div class="sheet-h"><h2>Ticket</h2><button type="button" class="icon-btn" onclick={() => (verTicket = false)} aria-label="Cerrar"><X size={20} /></button></div>
        {@render lineas()}
        <p class="total num">{pesos(total)}</p>
        <p class="lbl">Forma de pago</p>
        <div class="carousel methods-pick">
          {#each [['Efectivo', Banknote], ['Tarjeta', CreditCard], ['Transferencia', ArrowRightLeft], ['Fiado', BookUser]] as [k, I] (k)}
            {@const Icon = I as typeof Banknote}
            <button type="button" class="chip" class:on={metodo === k} onclick={() => (metodo = k as typeof metodo)}><Icon size={18} />{k}</button>
          {/each}
        </div>
        {#if metodo === 'Efectivo'}
          <p class="lbl">Recibido</p>
          <div class="bills">
            {#each billetes as b (b)}<button type="button" class="card" class:on={recibido === b} onclick={() => (recibido = b)}>{b === total ? 'Exacto' : pesos(b)}</button>{/each}
          </div>
          {#if recibido >= total && total}<p class="change">Cambio <strong class="num">{pesos(recibido - total)}</strong></p>{/if}
        {:else if metodo === 'Fiado'}
          <label class="field">Anotar a<select bind:value={fiadoA}>{#each clientes as c (c.id)}<option value={c.id}>{c.name} · debe {pesos(c.debe)}</option>{/each}</select></label>
          {#if !puedeFiar}<p class="warn">Rebasa su límite de {pesos(cliente(fiadoA).limite)}.</p>{/if}
        {:else if metodo === 'Transferencia'}
          <CobroTransferencia bind:editando={editandoCuentas} />
        {/if}
        {#if !(metodo === 'Transferencia' && editandoCuentas)}
          <button type="button" class="btn primary wide go" onclick={cobrar} disabled={!listo}><Check size={20} /> {metodo === 'Fiado' ? 'Anotar' : metodo === 'Transferencia' ? 'Ya la recibí' : 'Cobrar'} {pesos(total)}</button>
        {/if}
      </div>
    </div>
  {/if}

  {#if abonando}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) abonando = null; }}>
      <div class="sheet" role="dialog" aria-modal="true" aria-label="Abono">
        <div class="sheet-h"><h2>Abono</h2><button type="button" class="icon-btn" onclick={() => (abonando = null)} aria-label="Cerrar"><X size={20} /></button></div>
        <p class="muted">{abonando.name} debe {pesos(abonando.debe)}</p>
        <div class="bills">
          {#each [5000, 10000, 20000, abonando.debe].filter((v, i, a) => v > 0 && v <= abonando!.debe && a.indexOf(v) === i) as b (b)}
            <button type="button" class="card" class:on={abono === b} onclick={() => (abono = b)}>{b === abonando.debe ? 'Todo' : pesos(b)}</button>
          {/each}
        </div>
        <button type="button" class="btn primary wide go" onclick={abonar}><Check size={20} /> Registrar {pesos(Math.min(abono, abonando.debe))}</button>
      </div>
    </div>
  {/if}

  {#if toast}<div class="toast" role="status">{toast}</div>{/if}
</div>

<style>
  .clear { display: grid; place-items: center; width: 36px; height: 36px; border: 0; background: none; color: var(--muted); cursor: pointer; }
  .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(min(100%, 150px), 1fr)); gap: 10px; padding-bottom: 84px; }
  @media (max-width: 340px) { .grid { grid-template-columns: 1fr 1fr; } }
  .prod { position: relative; display: grid; gap: 8px; padding: 12px; text-align: left; cursor: pointer; align-content: start; }
  .prod:active { transform: scale(0.97); }
  .prod.in { border-color: var(--accent); box-shadow: 0 0 0 1px var(--accent); }
  .ph { display: grid; place-items: center; height: 64px; border-radius: 12px; background: color-mix(in srgb, var(--t) 14%, var(--surface)); color: var(--t); font-weight: 800; font-size: 1.2rem; }
  .pn { font-weight: 700; font-size: 0.95rem; line-height: 1.25; min-height: 2.5em; }
  .pf { display: grid; gap: 2px; }
  .pf strong { font-size: 1.15rem; }
  .pf small { font-size: 0.75rem; }
  .pf small.low { color: #c2410c; font-weight: 700; }
  .qty { position: absolute; top: 8px; right: 8px; min-width: 28px; height: 28px; padding: 0 8px; border-radius: 999px; background: var(--accent); color: var(--on-accent); display: grid; place-items: center; font-size: 0.85rem; }
  .pay-bar { position: fixed; left: 0; right: 0; bottom: 0; z-index: 20; padding: 12px 16px calc(12px + env(safe-area-inset-bottom)); background: linear-gradient(to top, var(--paper) 70%, transparent); }
  .pay-bar .btn { max-width: 640px; margin: 0 auto; display: flex; min-height: 56px; font-size: 1.05rem; box-shadow: 0 10px 24px -10px rgba(0, 0, 0, 0.45); }
  .pay-bar small { font-weight: 600; opacity: 0.85; }

  /* Computadora (D.26): el ticket vive en el panel derecho, sin la barra de cobrar de abajo. */
  .tk { display: flex; flex-direction: column; height: 100%; }
  .tk-h { display: flex; align-items: center; gap: 10px; padding: 20px 22px 14px; border-bottom: 1px solid var(--line); }
  .tk-h h2 { margin: 0; font-size: 1.2rem; font-weight: 800; flex: 1; }
  .tk-h span { font-size: 0.85rem; font-weight: 600; }
  .tk-body { flex: 1; overflow-y: auto; padding: 0 22px; }
  .tk-body .lines { border-top: 0; }
  .tk-pie { padding: 14px 22px 22px; border-top: 1px solid var(--line); display: grid; gap: 10px; }
  .vaciar { justify-self: start; border: 0; background: none; padding: 4px 0; color: var(--muted); font-weight: 600; font-size: 0.85rem; cursor: pointer; }
  .vaciar:hover { color: #c53030; }
  .tk-total { display: flex; align-items: baseline; justify-content: space-between; margin: 0; }
  .tk-total span { font-weight: 700; color: var(--muted); }
  .tk-total strong { font-size: 2.1rem; font-weight: 800; letter-spacing: -0.02em; }
  .cobrar { min-height: 56px; font-size: 1.05rem; }
  .tk-vacio { flex: 1; display: grid; place-content: center; justify-items: center; gap: 4px; padding: 24px 34px; text-align: center; color: var(--muted); }
  .tk-vacio p { margin: 0; }
  .tk-vacio strong { color: var(--ink); }
  @media (min-width: 1024px) {
    .pay-bar { display: none; }
    .grid { padding-bottom: 0; grid-template-columns: repeat(auto-fill, minmax(170px, 1fr)); gap: 12px; }
    .ph { height: 76px; }
  }

  .fiado { display: grid; gap: 10px; grid-template-columns: repeat(auto-fill, minmax(min(100%, 300px), 1fr)); }
  .cli { display: grid; gap: 12px; padding: 14px; }
  .cli header { display: flex; align-items: center; gap: 12px; }
  .cn { flex: 1; min-width: 0; display: grid; }
  .cn strong { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .cn small { font-size: 0.82rem; }
  .debe { font-size: 1.15rem; }
  .debe.over { color: #c53030; }
  .bar { display: block; height: 8px; border-radius: 9px; background: var(--line); overflow: hidden; }
  .bar i { display: block; height: 100%; background: var(--accent); border-radius: 9px; }
  .bar i.over { background: #c53030; }

  .methods { padding: 14px; display: grid; gap: 12px; }
  .mrow { display: grid; grid-template-columns: 7.5em 1fr auto; align-items: center; gap: 10px; font-size: 0.92rem; font-weight: 600; }
  .track { height: 8px; border-radius: 9px; background: var(--line); overflow: hidden; }
  .track i { display: block; height: 100%; background: var(--accent); }
  .list { overflow: hidden; }
  .vrow { display: flex; align-items: center; justify-content: space-between; gap: 10px; padding: 12px 14px; border-bottom: 1px solid var(--line); }
  .vrow:last-child { border-bottom: 0; }
  .vrow span { display: grid; gap: 2px; }
  .vrow small { font-size: 0.82rem; }
  .small { font-size: 0.85rem; text-align: center; margin-top: 14px; }

  .lines { list-style: none; margin: 0; padding: 0; border-top: 1px solid var(--line); }
  .lines li { display: flex; align-items: center; gap: 10px; padding: 10px 0; border-bottom: 1px solid var(--line); }
  .ln { flex: 1; min-width: 0; display: grid; gap: 2px; }
  .ln strong { font-size: 0.95rem; }
  .ln small { font-size: 0.8rem; }
  .stepper { display: inline-flex; align-items: center; gap: 8px; }
  .stepper b { min-width: 24px; text-align: center; font-size: 1.05rem; }
  .icon-btn.sm { width: 38px; height: 38px; }
  .total { margin: 14px 0 4px; font-size: clamp(2rem, 10vw, 2.6rem); font-weight: 800; letter-spacing: -0.02em; }
  .lbl { margin: 14px 0 8px; font-weight: 700; font-size: 0.9rem; color: var(--muted); }
  .methods-pick { margin: 0 -18px; padding: 2px 18px; }
  .bills { display: grid; grid-template-columns: repeat(auto-fill, minmax(min(100%, 120px), 1fr)); gap: 8px; }
  .bills button { min-height: 52px; cursor: pointer; font-weight: 800; font-size: 1rem; }
  .bills button.on { border-color: var(--accent); color: var(--accent); background: color-mix(in srgb, var(--accent) 9%, var(--surface)); }
  .change { display: flex; justify-content: space-between; margin: 14px 0 0; font-weight: 700; font-size: 1.05rem; }
  .change strong { color: var(--accent); font-size: 1.3rem; }
  .warn { color: #c53030; font-weight: 700; margin: 0; }
  .go { margin-top: 18px; }
</style>
