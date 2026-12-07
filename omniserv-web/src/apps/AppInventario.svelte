<script lang="ts">
  import { Boxes, ArrowLeftRight, ClipboardCheck, Search, X, Plus, Minus, Check, AlertTriangle, ArrowDownToLine, ArrowUpFromLine, Ban, ScanLine } from 'lucide-svelte';
  import AppShell from './AppShell.svelte';
  import { pesos, tap } from './app';

  // Inventario en el teléfono: existencias contra el mínimo, entradas, salidas y mermas, movimientos
  // y conteo por pasillo. Datos de ejemplo.
  const theme = {
    '--ink': '#13201c', '--paper': '#eff3f1', '--surface': '#ffffff', '--line': '#dde5e1',
    '--muted': '#5d6b66', '--accent': '#0f766e', '--on-accent': '#ffffff',
  };

  type Unit = 'pz' | 'kg' | 'caja';
  type Item = { id: string; code: string; name: string; cat: string; pasillo: string; stock: number; min: number; unit: Unit; cost: number };
  let items = $state<Item[]>([
    { id: 'i1', code: '7501020500189', name: 'Leche entera 1 L', cat: 'Lácteos', pasillo: 'Refrigerador', stock: 18, min: 24, unit: 'pz', cost: 2350 },
    { id: 'i2', code: '7501040090012', name: 'Queso Oaxaca de hebra', cat: 'Lácteos', pasillo: 'Refrigerador', stock: 4.2, min: 3, unit: 'kg', cost: 11800 },
    { id: 'i3', code: '2000000000011', name: 'Arrachera marinada', cat: 'Carnes', pasillo: 'Cámara fría', stock: 6.5, min: 10, unit: 'kg', cost: 21500 },
    { id: 'i4', code: '2000000000028', name: 'Pechuga de pollo', cat: 'Carnes', pasillo: 'Cámara fría', stock: 14, min: 8, unit: 'kg', cost: 9800 },
    { id: 'i5', code: '7501000613456', name: 'Arroz 1 kg', cat: 'Abarrotes', pasillo: 'Pasillo 1', stock: 42, min: 20, unit: 'pz', cost: 2400 },
    { id: 'i6', code: '7501000613457', name: 'Frijol negro 1 kg', cat: 'Abarrotes', pasillo: 'Pasillo 1', stock: 9, min: 15, unit: 'pz', cost: 2900 },
    { id: 'i7', code: '7501030420017', name: 'Aceite vegetal 1 L', cat: 'Abarrotes', pasillo: 'Pasillo 2', stock: 26, min: 12, unit: 'pz', cost: 3600 },
    { id: 'i8', code: '7501055300075', name: 'Refresco 600 ml', cat: 'Bebidas', pasillo: 'Pasillo 3', stock: 8, min: 4, unit: 'caja', cost: 34000 },
    { id: 'i9', code: '7501000111206', name: 'Agua 1 L', cat: 'Bebidas', pasillo: 'Pasillo 3', stock: 2, min: 5, unit: 'caja', cost: 9600 },
    { id: 'i10', code: '7501025400019', name: 'Detergente 1 kg', cat: 'Limpieza', pasillo: 'Pasillo 4', stock: 17, min: 10, unit: 'pz', cost: 3300 },
  ]);
  const cats = ['Todo', 'Lácteos', 'Carnes', 'Abarrotes', 'Bebidas', 'Limpieza'];
  type Kind = 'entrada' | 'salida' | 'merma';
  type Move = { id: number; item: string; kind: Kind; qty: number; unit: Unit; who: string; when: string; note: string };
  let moves = $state<Move[]>([
    { id: 6, item: 'Pechuga de pollo', kind: 'entrada', qty: 10, unit: 'kg', who: 'Almacén', when: 'Hoy 9:12', note: 'Proveedor Avícola del Bajío' },
    { id: 5, item: 'Leche entera 1 L', kind: 'salida', qty: 12, unit: 'pz', who: 'Cocina', when: 'Hoy 8:40', note: '' },
    { id: 4, item: 'Refresco 600 ml', kind: 'entrada', qty: 4, unit: 'caja', who: 'Almacén', when: 'Hoy 8:05', note: 'Factura A-3381' },
    { id: 3, item: 'Queso Oaxaca de hebra', kind: 'merma', qty: 0.6, unit: 'kg', who: 'Almacén', when: 'Ayer 19:02', note: 'Caducidad' },
    { id: 2, item: 'Arroz 1 kg', kind: 'entrada', qty: 24, unit: 'pz', who: 'Almacén', when: 'Ayer 12:30', note: 'Abarrotera Central' },
    { id: 1, item: 'Arrachera marinada', kind: 'salida', qty: 3.5, unit: 'kg', who: 'Cocina', when: 'Ayer 11:15', note: '' },
  ]);

  let tab = $state('stock');
  let cat = $state('Todo');
  let q = $state('');
  let soloBajos = $state(false);
  const bajo = (i: Item) => i.stock < i.min;
  const fmt = (n: number, u: Unit) => `${u === 'kg' ? n.toFixed(1) : Math.round(n)} ${u}`;
  const visibles = $derived(items.filter((i) => (cat === 'Todo' || i.cat === cat) && (!soloBajos || bajo(i)) && (!q.trim() || i.name.toLowerCase().includes(q.trim().toLowerCase()) || i.code.includes(q.trim()))));
  const valor = $derived(items.reduce((s, i) => s + i.stock * i.cost, 0));
  const bajos = $derived(items.filter(bajo).length);

  let toast = $state('');
  function aviso(t: string) { toast = t; setTimeout(() => { if (toast === t) toast = ''; }, 2600); }

  // ——— Movimiento ———
  let hoja = $state<Item | null>(null);
  let kind = $state<Kind>('entrada');
  let qty = $state(1);
  let nota = $state('');
  function abrir(i: Item) { tap(); hoja = i; kind = 'entrada'; qty = 1; nota = ''; }
  const paso = (u: Unit) => (u === 'kg' ? 0.5 : 1);
  function aplicar() {
    const i = hoja!;
    i.stock = Math.max(0, kind === 'entrada' ? i.stock + qty : i.stock - qty);
    moves.unshift({ id: moves.length + 1, item: i.name, kind, qty, unit: i.unit, who: 'Tú', when: 'Ahora', note: nota.trim() || (kind === 'merma' ? 'Sin motivo' : '') });
    aviso(`${kind === 'entrada' ? 'Entrada' : kind === 'salida' ? 'Salida' : 'Merma'} de ${fmt(qty, i.unit)}: ${i.name}`);
    hoja = null;
  }

  // ——— Conteo ———
  const pasillos = [...new Set(items.map((i) => i.pasillo))];
  let pasillo = $state(pasillos[0]);
  let contado = $state<Record<string, number>>({});
  const delPasillo = $derived(items.filter((i) => i.pasillo === pasillo));
  const hechos = $derived(items.filter((i) => contado[i.id] !== undefined).length);
  function cerrarConteo() {
    let dif = 0;
    for (const i of items) if (contado[i.id] !== undefined) { if (contado[i.id] !== i.stock) dif++; i.stock = contado[i.id]; }
    aviso(`Conteo guardado: ${hechos} productos, ${dif} con diferencia.`);
    contado = {};
  }

  const kindTxt: Record<Kind, string> = { entrada: 'Entrada', salida: 'Salida', merma: 'Merma' };
  const tabs = $derived([
    { id: 'stock', label: 'Existencias', icon: Boxes, badge: bajos || undefined },
    { id: 'moves', label: 'Movimientos', icon: ArrowLeftRight },
    { id: 'count', label: 'Conteo', icon: ClipboardCheck },
  ]);
</script>

<AppShell name="Abarrotes La Esmeralda" subtitle="Almacén central · sincronizado" mark="E" {theme} {tabs} bind:tab>
  {#snippet sub()}
    {#if tab === 'stock'}
      <div class="carousel" aria-label="Categorías">
        <button type="button" class="chip warn" class:on={soloBajos} onclick={() => (soloBajos = !soloBajos)}><AlertTriangle size={16} /> Bajo mínimo <b>{bajos}</b></button>
        {#each cats as c (c)}<button type="button" class="chip" class:on={cat === c} onclick={() => { tap(); cat = c; }}>{c}</button>{/each}
      </div>
    {:else if tab === 'count'}
      <div class="carousel" aria-label="Pasillos">
        {#each pasillos as p (p)}<button type="button" class="chip" class:on={pasillo === p} onclick={() => (pasillo = p)}>{p}</button>{/each}
      </div>
    {/if}
  {/snippet}

  {#if tab === 'stock'}
    <div class="stats">
      <div class="card stat"><small>Valor del inventario</small><strong class="num">{pesos(Math.round(valor))}</strong></div>
      <div class="card stat"><small>Bajo el mínimo</small><strong class="num" class:bad={bajos > 0}>{bajos}</strong></div>
      <div class="card stat"><small>Productos</small><strong class="num">{items.length}</strong></div>
      <div class="card stat"><small>Movimientos hoy</small><strong class="num">{moves.filter((m) => m.when === 'Ahora' || m.when.startsWith('Hoy')).length}</strong></div>
    </div>
    <label class="search"><ScanLine size={20} /><span class="sr-only">Buscar</span><input bind:value={q} placeholder="Escanea o busca un producto" inputmode="search" />{#if q}<button type="button" class="clear" onclick={() => (q = '')} aria-label="Borrar"><X size={18} /></button>{:else}<Search size={18} />{/if}</label>
    <div class="items">
      {#each visibles as i (i.id)}
        {@const pct = Math.min(100, Math.round((i.stock / (i.min * 2)) * 100))}
        <button type="button" class="card it" class:low={bajo(i)} onclick={() => abrir(i)}>
          <span class="it-top"><strong>{i.name}</strong>{#if bajo(i)}<span class="badge">Pedir</span>{/if}</span>
          <span class="muted it-sub">{i.cat} · {i.pasillo}</span>
          <span class="it-stock"><b class="num">{fmt(i.stock, i.unit)}</b><small class="muted">mínimo {fmt(i.min, i.unit)}</small></span>
          <span class="bar"><i style="width:{pct}%"></i></span>
        </button>
      {:else}<p class="empty">Nada coincide.</p>{/each}
    </div>

  {:else if tab === 'moves'}
    <div class="stats">
      <div class="card stat"><small>Entradas hoy</small><strong class="num">{moves.filter((m) => m.kind === 'entrada' && /Hoy|Ahora/.test(m.when)).length}</strong></div>
      <div class="card stat"><small>Mermas</small><strong class="num">{moves.filter((m) => m.kind === 'merma').length}</strong></div>
    </div>
    <div class="card list">
      {#each moves as m (m.id)}
        <div class="mv">
          <span class="mv-i {m.kind}">{#if m.kind === 'entrada'}<ArrowDownToLine size={18} />{:else if m.kind === 'salida'}<ArrowUpFromLine size={18} />{:else}<Ban size={18} />{/if}</span>
          <span class="mv-t"><strong>{m.item}</strong><small class="muted">{kindTxt[m.kind]} · {m.who} · {m.when}{m.note ? ` · ${m.note}` : ''}</small></span>
          <b class="num mv-q {m.kind}">{m.kind === 'entrada' ? '+' : '−'}{fmt(m.qty, m.unit)}</b>
        </div>
      {/each}
    </div>

  {:else}
    <div class="card progress"><span>Contados <b class="num">{hechos}</b> de {items.length}</span><span class="bar"><i style="width:{(hechos / items.length) * 100}%"></i></span></div>
    <div class="items">
      {#each delPasillo as i (i.id)}
        {@const v = contado[i.id]}
        <article class="card it count" class:done={v !== undefined}>
          <span class="it-top"><strong>{i.name}</strong>{#if v !== undefined}<Check size={18} color="#0f766e" />{/if}</span>
          <span class="muted it-sub">Conteo a ciegas · {i.unit}</span>
          <span class="stepper">
            <button type="button" class="icon-btn" onclick={() => (contado[i.id] = Math.max(0, (v ?? 0) - paso(i.unit)))} aria-label="Menos"><Minus size={18} /></button>
            <b class="num">{v === undefined ? '—' : fmt(v, i.unit)}</b>
            <button type="button" class="icon-btn" onclick={() => (contado[i.id] = (v ?? 0) + paso(i.unit))} aria-label="Más"><Plus size={18} /></button>
          </span>
        </article>
      {/each}
    </div>
    <button type="button" class="btn primary wide go" onclick={cerrarConteo} disabled={!hechos}><Check size={20} /> Guardar conteo</button>
  {/if}
</AppShell>

<div class="app" style={Object.entries(theme).map(([k, v]) => `${k}:${v}`).join(';')}>
  {#if hoja}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) hoja = null; }}>
      <div class="sheet" role="dialog" aria-modal="true" aria-label={hoja.name}>
        <div class="sheet-h"><span><h2>{hoja.name}</h2><small class="muted">Hay {fmt(hoja.stock, hoja.unit)} · costo {pesos(hoja.cost)}/{hoja.unit}</small></span><button type="button" class="icon-btn" onclick={() => (hoja = null)} aria-label="Cerrar"><X size={20} /></button></div>
        <div class="seg">
          {#each ['entrada', 'salida', 'merma'] as k (k)}<button type="button" class:on={kind === k} onclick={() => (kind = k as Kind)}>{kindTxt[k as Kind]}</button>{/each}
        </div>
        <p class="lbl">Cantidad</p>
        <div class="stepper big">
          <button type="button" class="icon-btn" onclick={() => (qty = Math.max(paso(hoja!.unit), qty - paso(hoja!.unit)))} aria-label="Menos"><Minus size={22} /></button>
          <b class="num">{fmt(qty, hoja.unit)}</b>
          <button type="button" class="icon-btn" onclick={() => (qty += paso(hoja!.unit))} aria-label="Más"><Plus size={22} /></button>
        </div>
        <label class="field">{kind === 'merma' ? 'Motivo' : 'Nota (opcional)'}<input bind:value={nota} placeholder={kind === 'entrada' ? 'Proveedor o factura' : kind === 'merma' ? 'Caducidad, daño…' : 'Para quién'} /></label>
        <p class="muted after">Quedarán {fmt(Math.max(0, kind === 'entrada' ? hoja.stock + qty : hoja.stock - qty), hoja.unit)}</p>
        <button type="button" class="btn primary wide go" onclick={aplicar}><Check size={20} /> Registrar {kindTxt[kind].toLowerCase()}</button>
      </div>
    </div>
  {/if}
  {#if toast}<div class="toast" role="status">{toast}</div>{/if}
</div>

<style>
  .chip.warn { color: #b45309; }
  .chip.warn.on { background: #b45309; border-color: #b45309; color: #fff; }
  .bad { color: #b45309; }
  .clear { display: grid; place-items: center; width: 36px; height: 36px; border: 0; background: none; color: var(--muted); cursor: pointer; }
  .items { display: grid; gap: 10px; grid-template-columns: repeat(auto-fill, minmax(min(100%, 300px), 1fr)); }
  .it { display: grid; gap: 6px; padding: 14px; text-align: left; cursor: pointer; }
  .it:active { transform: scale(0.985); }
  .it.low { border-color: #f3c58a; }
  .it-top { display: flex; align-items: center; justify-content: space-between; gap: 8px; }
  .it-top strong { font-size: 1.02rem; }
  .badge { padding: 3px 9px; border-radius: 999px; background: #fdecd3; color: #b45309; font-size: 0.75rem; font-weight: 800; }
  .it-sub { font-size: 0.85rem; }
  .it-stock { display: flex; align-items: baseline; gap: 8px; }
  .it-stock b { font-size: 1.3rem; }
  .it-stock small { font-size: 0.82rem; }
  .bar { display: block; height: 8px; border-radius: 9px; background: var(--line); overflow: hidden; }
  .bar i { display: block; height: 100%; border-radius: 9px; background: var(--accent); }
  .it.low .bar i { background: #d97706; }
  .list { overflow: hidden; }
  .mv { display: flex; align-items: center; gap: 12px; padding: 12px 14px; border-bottom: 1px solid var(--line); }
  .mv:last-child { border-bottom: 0; }
  .mv-i { flex: none; display: grid; place-items: center; width: 40px; height: 40px; border-radius: 12px; }
  .mv-i.entrada { background: #dcf3ec; color: #0f766e; }
  .mv-i.salida { background: #e3ecfb; color: #2b5fb8; }
  .mv-i.merma { background: #fde4e4; color: #c53030; }
  .mv-t { flex: 1; min-width: 0; display: grid; gap: 2px; }
  .mv-t small { font-size: 0.82rem; }
  .mv-q.entrada { color: #0f766e; }
  .mv-q.merma { color: #c53030; }
  .progress { display: grid; gap: 8px; padding: 14px; margin-bottom: 12px; font-weight: 600; }
  .count.done { border-color: var(--accent); }
  .stepper { display: flex; align-items: center; justify-content: space-between; gap: 10px; margin-top: 4px; }
  .stepper b { font-size: 1.3rem; }
  .stepper.big { justify-content: center; gap: 24px; margin: 6px 0 12px; }
  .stepper.big b { font-size: 2rem; min-width: 110px; text-align: center; }
  .stepper.big .icon-btn { width: 56px; height: 56px; border-radius: 16px; }
  .sheet-h small { display: block; margin-top: 2px; }
  .lbl { margin: 16px 0 8px; font-weight: 700; font-size: 0.9rem; color: var(--muted); }
  .after { margin: 0; font-size: 0.9rem; }
  .go { margin-top: 16px; }
</style>
