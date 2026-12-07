<script lang="ts">
  import { Users, Clock, X, Plus, Minus, Check, ChefHat, Receipt, CreditCard, Banknote, ArrowRightLeft, Trash2 } from 'lucide-svelte';
  import AppShell from './AppShell.svelte';
  import CobroTransferencia from './CobroTransferencia.svelte';
  import { pesos, tap } from './app';

  // Punto de venta del restaurante: el cuadro de mesas y, al tocar una, su cuenta.
  // Menú, mesas y ventas son de ejemplo; nada sale del teléfono.
  const theme = {
    '--ink': '#1d1b19', '--paper': '#f5f3ef', '--surface': '#ffffff', '--line': '#e6e1d9',
    '--muted': '#6f6a63', '--accent': '#d9480f', '--on-accent': '#ffffff',
  };

  type Cat = 'Entradas' | 'Tacos' | 'Fuertes' | 'Bebidas' | 'Postres';
  const cats: Cat[] = ['Entradas', 'Tacos', 'Fuertes', 'Bebidas', 'Postres'];
  const menu: { id: string; name: string; cat: Cat; price: number }[] = [
    { id: 'guac', name: 'Guacamole con totopos', cat: 'Entradas', price: 14500 },
    { id: 'queso', name: 'Queso fundido', cat: 'Entradas', price: 13500 },
    { id: 'sopa', name: 'Sopa de tortilla', cat: 'Entradas', price: 9500 },
    { id: 'pastor', name: 'Tacos al pastor (3)', cat: 'Tacos', price: 9000 },
    { id: 'arrachera-t', name: 'Tacos de arrachera (3)', cat: 'Tacos', price: 13500 },
    { id: 'camaron', name: 'Tacos de camarón (3)', cat: 'Tacos', price: 14500 },
    { id: 'arrachera', name: 'Arrachera 300 g', cat: 'Fuertes', price: 32000 },
    { id: 'rib', name: 'Rib eye 400 g', cat: 'Fuertes', price: 48000 },
    { id: 'pollo', name: 'Pollo a las brasas', cat: 'Fuertes', price: 21000 },
    { id: 'pulpo', name: 'Pulpo zarandeado', cat: 'Fuertes', price: 36000 },
    { id: 'agua', name: 'Agua fresca', cat: 'Bebidas', price: 4500 },
    { id: 'refresco', name: 'Refresco', cat: 'Bebidas', price: 4000 },
    { id: 'cerveza', name: 'Cerveza', cat: 'Bebidas', price: 6500 },
    { id: 'mezcal', name: 'Mezcal joven', cat: 'Bebidas', price: 11000 },
    { id: 'flan', name: 'Flan de cajeta', cat: 'Postres', price: 7500 },
    { id: 'churros', name: 'Churros con chocolate', cat: 'Postres', price: 8500 },
  ];
  const item = (id: string) => menu.find((x) => x.id === id)!;

  type Estado = 'libre' | 'ocupada' | 'cuenta';
  type Linea = { id: string; qty: number; enviada: boolean };
  type Mesa = { n: string; zona: 'Salón' | 'Terraza' | 'Barra'; sillas: number; estado: Estado; personas: number; desde: number; lineas: Linea[]; mesero: string };
  const L = (id: string, qty = 1): Linea => ({ id, qty, enviada: true });
  const M = (n: string, zona: Mesa['zona'], sillas: number, estado: Estado = 'libre', personas = 0, desde = 0, lineas: Linea[] = [], mesero = 'Andrea'): Mesa => ({ n, zona, sillas, estado, personas, desde, lineas, mesero });
  let mesas = $state<Mesa[]>([
    M('1', 'Salón', 2, 'ocupada', 2, 38, [L('guac'), L('arrachera'), L('cerveza', 2)]),
    M('2', 'Salón', 4, 'ocupada', 3, 9, [L('queso'), L('agua', 3)], 'Luis'),
    M('3', 'Salón', 4),
    M('4', 'Salón', 4, 'cuenta', 4, 74, [L('sopa', 2), L('rib'), L('pollo'), L('pastor', 2), L('mezcal', 3), L('flan', 2)]),
    M('5', 'Salón', 6, 'ocupada', 5, 31, [L('guac', 2), L('arrachera-t', 3), L('refresco', 5)], 'Luis'),
    M('6', 'Salón', 2),
    M('7', 'Terraza', 4, 'ocupada', 2, 3, [L('cerveza', 2)], 'Pamela'),
    M('8', 'Terraza', 4),
    M('9', 'Terraza', 6, 'ocupada', 6, 52, [L('pulpo'), L('camaron', 2), L('arrachera'), L('agua', 4), L('mezcal', 2)], 'Pamela'),
    M('10', 'Terraza', 2),
    M('B1', 'Barra', 1, 'ocupada', 1, 15, [L('mezcal', 2)], 'Luis'),
    M('B2', 'Barra', 1),
  ]);
  const totalMesa = (m: Mesa) => m.lineas.reduce((s, l) => s + item(l.id).price * l.qty, 0);
  let ventas = $state(1842000);
  let cobradas = $state(23);

  let filtro = $state<'todas' | Estado>('todas');
  const filtros: { id: 'todas' | Estado; label: string }[] = [
    { id: 'todas', label: 'Todas' }, { id: 'libre', label: 'Libres' }, { id: 'ocupada', label: 'Ocupadas' }, { id: 'cuenta', label: 'Piden la cuenta' },
  ];
  const zonas = ['Salón', 'Terraza', 'Barra'] as const;
  const visibles = (z: Mesa['zona']) => mesas.filter((m) => m.zona === z && (filtro === 'todas' || m.estado === filtro));
  const ocupadas = $derived(mesas.filter((m) => m.estado !== 'libre'));
  const enMesas = $derived(ocupadas.reduce((s, m) => s + totalMesa(m), 0));

  let toast = $state('');
  function aviso(t: string) { toast = t; setTimeout(() => { if (toast === t) toast = ''; }, 2600); }

  // ——— Mesa abierta ———
  let abiertaN = $state<string | null>(null);
  const abierta = $derived(mesas.find((m) => m.n === abiertaN) ?? null);
  let abriendo = $state<Mesa | null>(null);
  let personas = $state(2);
  let cat = $state<Cat>('Tacos');
  let cobrando = $state(false);
  let metodo = $state<'Tarjeta' | 'Efectivo' | 'Transferencia'>('Tarjeta');
  /** Editando las cuentas de transferencia: se oculta el botón de cobrar (D.22). */
  let editandoCuentas = $state(false);
  let propina = $state(10);

  function tocarMesa(m: Mesa) {
    tap();
    if (m.estado === 'libre') { abriendo = m; personas = Math.min(2, m.sillas); }
    else { abiertaN = m.n; cobrando = false; }
  }
  function abrirMesa() {
    const m = abriendo!;
    m.estado = 'ocupada'; m.personas = personas; m.desde = 0; m.lineas = [];
    abriendo = null; abiertaN = m.n; cat = 'Entradas';
  }
  function agregar(id: string) {
    tap();
    const m = abierta!;
    const l = m.lineas.find((x) => x.id === id && !x.enviada);
    if (l) l.qty++; else m.lineas.push({ id, qty: 1, enviada: false });
    if (m.estado === 'cuenta') m.estado = 'ocupada';
  }
  function cambiar(l: Linea, d: number) {
    const m = abierta!;
    l.qty += d;
    if (l.qty <= 0) m.lineas = m.lineas.filter((x) => x !== l);
  }
  const pendientes = $derived(abierta ? abierta.lineas.filter((l) => !l.enviada).reduce((s, l) => s + l.qty, 0) : 0);
  function enviar() {
    abierta!.lineas.forEach((l) => (l.enviada = true));
    aviso(`Mesa ${abierta!.n}: comanda enviada a cocina.`);
  }
  const totalCobro = $derived(abierta ? Math.round(totalMesa(abierta) * (1 + propina / 100)) : 0);
  function cobrar() {
    const m = abierta!;
    ventas += totalMesa(m); cobradas++;
    aviso(`Mesa ${m.n} cobrada: ${pesos(totalCobro)} con ${metodo.toLowerCase()}.`);
    m.estado = 'libre'; m.personas = 0; m.lineas = []; m.desde = 0;
    cobrando = false; abiertaN = null;
  }
  function cancelarMesa() {
    const m = abierta!;
    m.estado = 'libre'; m.personas = 0; m.lineas = [];
    abiertaN = null;
  }

  const estadoTxt: Record<Estado, string> = { libre: 'Libre', ocupada: 'Ocupada', cuenta: 'Pide la cuenta' };
</script>

<AppShell name="Brasa" subtitle="Cocina de fuego · Turno de la tarde" mark="B" {theme}>
  {#snippet sub()}
    <div class="carousel" aria-label="Filtrar mesas">
      {#each filtros as f (f.id)}
        <button type="button" class="chip" class:on={filtro === f.id} onclick={() => { tap(); filtro = f.id; }}>
          {f.label}<b>{f.id === 'todas' ? mesas.length : mesas.filter((m) => m.estado === f.id).length}</b>
        </button>
      {/each}
    </div>
  {/snippet}

  <div class="stats">
    <div class="card stat"><small>Mesas ocupadas</small><strong class="num">{ocupadas.length}<span class="muted">/{mesas.length}</span></strong></div>
    <div class="card stat"><small>Comensales</small><strong class="num">{ocupadas.reduce((s, m) => s + m.personas, 0)}</strong></div>
    <div class="card stat"><small>En mesas</small><strong class="num">{pesos(enMesas)}</strong></div>
    <div class="card stat"><small>Vendido hoy</small><strong class="num">{pesos(ventas)}</strong></div>
  </div>

  {#each zonas as z (z)}
    {@const lista = visibles(z)}
    {#if lista.length}
      <div class="section-h"><h2>{z}</h2><span class="muted">{lista.filter((m) => m.estado === 'libre').length} libres</span></div>
      <div class="tables">
        {#each lista as m (m.n)}
          <button type="button" class="table {m.estado}" onclick={() => tocarMesa(m)} aria-label="Mesa {m.n}, {estadoTxt[m.estado]}">
            <span class="t-top">
              <span class="t-n">{m.n}</span>
              <span class="t-st">{estadoTxt[m.estado]}</span>
            </span>
            {#if m.estado === 'libre'}
              <span class="t-free"><Users size={16} /> {m.sillas} {m.sillas === 1 ? 'lugar' : 'lugares'}</span>
              <span class="t-cta"><Plus size={16} /> Abrir</span>
            {:else}
              <span class="t-meta"><span><Users size={15} /> {m.personas}</span><span><Clock size={15} /> {m.desde}′</span></span>
              <strong class="t-total num">{pesos(totalMesa(m))}</strong>
              <span class="t-mesero muted">{m.mesero}</span>
            {/if}
          </button>
        {/each}
      </div>
    {/if}
  {/each}
  <p class="muted foot">{cobradas} cuentas cobradas hoy.</p>
</AppShell>

<div class="app" style={Object.entries(theme).map(([k, v]) => `${k}:${v}`).join(';')}>
  {#if abriendo}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) abriendo = null; }}>
      <div class="sheet" role="dialog" aria-modal="true" aria-label="Abrir mesa {abriendo.n}">
        <div class="sheet-h"><h2>Abrir mesa {abriendo.n}</h2><button type="button" class="icon-btn" onclick={() => (abriendo = null)} aria-label="Cerrar"><X size={20} /></button></div>
        <p class="muted">{abriendo.zona} · {abriendo.sillas} lugares</p>
        <p class="lbl">¿Cuántas personas?</p>
        <div class="stepper big">
          <button type="button" class="icon-btn" onclick={() => (personas = Math.max(1, personas - 1))} aria-label="Menos"><Minus size={22} /></button>
          <b class="num">{personas}</b>
          <button type="button" class="icon-btn" onclick={() => (personas = Math.min(12, personas + 1))} aria-label="Más"><Plus size={22} /></button>
        </div>
        <button type="button" class="btn primary wide go" onclick={abrirMesa}><Check size={20} /> Abrir y tomar la orden</button>
      </div>
    </div>
  {/if}

  {#if abierta && !cobrando}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) abiertaN = null; }}>
      <div class="sheet" role="dialog" aria-modal="true" aria-label="Mesa {abierta.n}">
        <div class="sheet-h">
          <span><h2>Mesa {abierta.n}</h2><small class="muted">{abierta.personas} personas · {abierta.desde}′ · {abierta.mesero}</small></span>
          <button type="button" class="icon-btn" onclick={() => (abiertaN = null)} aria-label="Cerrar"><X size={20} /></button>
        </div>

        <div class="carousel cats">
          {#each cats as c (c)}<button type="button" class="chip" class:on={cat === c} onclick={() => (cat = c)}>{c}</button>{/each}
        </div>
        <div class="menu">
          {#each menu.filter((x) => x.cat === cat) as p (p.id)}
            <button type="button" class="card dish" onclick={() => agregar(p.id)}>
              <span>{p.name}</span><strong class="num">{pesos(p.price)}</strong>
            </button>
          {/each}
        </div>

        <p class="lbl">Cuenta</p>
        {#if abierta.lineas.length}
          <ul class="lines">
            {#each abierta.lineas as l, i (i)}
              <li class:nueva={!l.enviada}>
                <span class="ln"><strong>{item(l.id).name}</strong><small class="muted">{l.enviada ? 'En cocina' : 'Por enviar'} · {pesos(item(l.id).price)}</small></span>
                <span class="stepper">
                  <button type="button" class="icon-btn sm" onclick={() => cambiar(l, -1)} aria-label="Quitar uno">{#if l.qty === 1}<Trash2 size={16} />{:else}<Minus size={16} />{/if}</button>
                  <b class="num">{l.qty}</b>
                  <button type="button" class="icon-btn sm" onclick={() => cambiar(l, 1)} aria-label="Agregar uno"><Plus size={16} /></button>
                </span>
              </li>
            {/each}
          </ul>
        {:else}
          <p class="empty">Toca los platillos de arriba para agregarlos.</p>
        {/if}
        <div class="sum"><span>Total</span><strong class="num">{pesos(totalMesa(abierta))}</strong></div>

        <div class="sheet-acts">
          {#if pendientes}
            <button type="button" class="btn dark wide" onclick={enviar}><ChefHat size={20} /> Enviar a cocina ({pendientes})</button>
          {/if}
          {#if abierta.lineas.length}
            <button type="button" class="btn" onclick={() => { abierta.estado = 'cuenta'; aviso(`Cuenta de la mesa ${abierta.n} impresa.`); }}><Receipt size={18} /> Cuenta</button>
            <button type="button" class="btn primary" onclick={() => { propina = 10; metodo = 'Tarjeta'; cobrando = true; }} disabled={pendientes > 0}>Cobrar</button>
          {:else}
            <button type="button" class="btn wide" onclick={cancelarMesa}>Liberar la mesa</button>
          {/if}
        </div>
      </div>
    </div>
  {/if}

  {#if abierta && cobrando}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) cobrando = false; }}>
      <div class="sheet" role="dialog" aria-modal="true" aria-label="Cobrar mesa {abierta.n}">
        <div class="sheet-h"><h2>Cobrar mesa {abierta.n}</h2><button type="button" class="icon-btn" onclick={() => (cobrando = false)} aria-label="Volver"><X size={20} /></button></div>
        <p class="muted">Consumo {pesos(totalMesa(abierta))} · {abierta.personas} personas ({pesos(Math.round(totalCobro / Math.max(1, abierta.personas)))} c/u)</p>
        <p class="total num">{pesos(totalCobro)}</p>
        <p class="lbl">Propina</p>
        <div class="seg">{#each [0, 10, 15, 20] as p (p)}<button type="button" class:on={propina === p} onclick={() => (propina = p)}>{p ? `${p}%` : 'No'}</button>{/each}</div>
        <p class="lbl">Forma de pago</p>
        <div class="pay">
          {#each [['Tarjeta', CreditCard], ['Efectivo', Banknote], ['Transferencia', ArrowRightLeft]] as [k, I] (k)}
            {@const Icon = I as typeof CreditCard}
            <button type="button" class="card" class:on={metodo === k} onclick={() => (metodo = k as typeof metodo)}><Icon size={22} />{k}</button>
          {/each}
        </div>
        {#if metodo === 'Transferencia'}<CobroTransferencia bind:editando={editandoCuentas} />{/if}
        {#if !(metodo === 'Transferencia' && editandoCuentas)}
          <button type="button" class="btn primary wide go" onclick={cobrar}><Check size={20} /> {metodo === 'Transferencia' ? 'Ya la recibí' : 'Cobrar'} {pesos(totalCobro)}</button>
        {/if}
      </div>
    </div>
  {/if}

  {#if toast}<div class="toast" role="status">{toast}</div>{/if}
</div>

<style>
  .stat strong span { font-size: 0.7em; }
  /* Cuadro de mesas: dos por fila en teléfono, más en pantallas anchas. */
  .tables { display: grid; grid-template-columns: repeat(auto-fill, minmax(min(100%, 150px), 1fr)); gap: 12px; }
  @media (max-width: 340px) { .tables { grid-template-columns: 1fr 1fr; } }
  .table {
    --c: #2f9e44;
    position: relative; display: flex; flex-direction: column; align-items: flex-start; gap: 6px; aspect-ratio: 1 / 0.95; min-height: 140px;
    padding: 14px; border-radius: 18px; border: 2px solid color-mix(in srgb, var(--c) 45%, var(--line)); text-align: left; cursor: pointer;
    background: color-mix(in srgb, var(--c) 8%, var(--surface));
  }
  .table:active { transform: scale(0.97); }
  .table.ocupada { --c: #d9480f; }
  .table.cuenta { --c: #e8a10a; border-style: solid; }
  .table.libre { --c: #2f9e44; border-style: dashed; background: var(--surface); }
  .t-top { display: flex; align-items: flex-start; justify-content: space-between; width: 100%; gap: 6px; }
  .t-n { font-size: clamp(1.8rem, 9vw, 2.3rem); font-weight: 800; line-height: 1; letter-spacing: -0.03em; }
  .t-st { padding: 3px 8px; border-radius: 999px; background: var(--c); color: #fff; font-size: 0.7rem; font-weight: 800; text-align: center; }
  .t-meta { display: flex; gap: 12px; color: var(--muted); font-size: 0.9rem; font-weight: 600; margin-top: auto; }
  .t-meta span, .t-free { display: inline-flex; align-items: center; gap: 4px; }
  .t-free { color: var(--muted); font-weight: 600; font-size: 0.9rem; margin-top: auto; }
  .t-total { font-size: clamp(1.1rem, 5vw, 1.35rem); font-weight: 800; }
  .t-mesero { font-size: 0.8rem; }
  .t-cta { display: inline-flex; align-items: center; gap: 4px; color: var(--c); font-weight: 800; }
  .foot { text-align: center; margin-top: 22px; font-size: 0.88rem; }

  .sheet-h small { display: block; margin-top: 2px; }
  .lbl { margin: 16px 0 8px; font-weight: 700; font-size: 0.9rem; color: var(--muted); }
  .cats { margin-bottom: 10px; }
  .menu { display: grid; grid-template-columns: repeat(auto-fill, minmax(min(100%, 150px), 1fr)); gap: 8px; }
  .dish { display: grid; gap: 6px; min-height: 78px; padding: 12px; text-align: left; cursor: pointer; align-content: space-between; }
  .dish span { font-weight: 600; font-size: 0.92rem; }
  .dish strong { color: var(--accent); }
  .dish:active { transform: scale(0.97); background: color-mix(in srgb, var(--accent) 8%, var(--surface)); }
  .lines { list-style: none; margin: 0; padding: 0; border-top: 1px solid var(--line); }
  .lines li { display: flex; align-items: center; gap: 10px; padding: 10px 0; border-bottom: 1px solid var(--line); }
  .lines li.nueva .ln strong::after { content: ' •'; color: var(--accent); }
  .ln { flex: 1; min-width: 0; display: grid; gap: 2px; }
  .ln strong { font-size: 0.95rem; }
  .ln small { font-size: 0.8rem; }
  .stepper { display: inline-flex; align-items: center; gap: 8px; }
  .stepper b { min-width: 24px; text-align: center; font-size: 1.05rem; }
  .stepper.big { justify-content: center; gap: 28px; margin: 8px 0; }
  .stepper.big b { font-size: 2.4rem; min-width: 60px; }
  .stepper.big .icon-btn { width: 56px; height: 56px; border-radius: 16px; }
  .icon-btn.sm { width: 38px; height: 38px; }
  .sum { display: flex; justify-content: space-between; align-items: baseline; margin-top: 14px; font-weight: 700; }
  .sum strong { font-size: 1.5rem; }
  .total { margin: 6px 0 14px; font-size: clamp(2rem, 10vw, 2.6rem); font-weight: 800; letter-spacing: -0.02em; }
  .pay { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; }
  .pay button { display: grid; justify-items: center; gap: 6px; padding: 14px 6px; cursor: pointer; font-weight: 700; font-size: 0.85rem; }
  .pay button.on { border-color: var(--accent); background: color-mix(in srgb, var(--accent) 10%, var(--surface)); color: var(--accent); }
  .go { margin-top: 18px; }
</style>
