<script lang="ts">
  import { List, Columns3, Users, Contact, Plus, X, Check, Clock, MessageCircle, Search, ChevronDown, AlertTriangle, CreditCard, Banknote, ArrowRightLeft, Phone } from 'lucide-svelte';
  import AppShell from './AppShell.svelte';
  import CobroTransferencia from './CobroTransferencia.svelte';
  import { pesos, iniciales, tap } from './app';

  // App del salón con un tablero de trabajo al estilo de los gestores de tareas: las citas del día
  // agrupadas por estado (lista o tablero), con responsable, hora y etiquetas. Datos de ejemplo.
  const theme = {
    '--ink': '#1f1d2b', '--paper': '#f6f6fa', '--surface': '#ffffff', '--line': '#e7e7ef',
    '--muted': '#6c6c80', '--accent': '#7b68ee', '--on-accent': '#ffffff',
  };

  type Status = 'agendada' | 'llego' | 'silla' | 'cobrada' | 'falto';
  const estados: { id: Status; label: string; color: string }[] = [
    { id: 'agendada', label: 'Por llegar', color: '#87909e' },
    { id: 'llego', label: 'En recepción', color: '#f0a020' },
    { id: 'silla', label: 'En silla', color: '#7b68ee' },
    { id: 'cobrada', label: 'Cobrada', color: '#1fa37a' },
    { id: 'falto', label: 'No llegó', color: '#e5484d' },
  ];
  const est = (s: Status) => estados.find((e) => e.id === s)!;
  const siguiente: Partial<Record<Status, Status>> = { agendada: 'llego', llego: 'silla' };

  const staff = [
    { id: 'val', name: 'Valeria Ortega', short: 'Valeria', role: 'Colorista', pct: 40, tone: '#b7791f' },
    { id: 'ren', name: 'Renata Salas', short: 'Renata', role: 'Estilista', pct: 40, tone: '#3b6fd6' },
    { id: 'isa', name: 'Isaac Prado', short: 'Isaac', role: 'Barbero', pct: 45, tone: '#16916f' },
    { id: 'mar', name: 'Mariel Cruz', short: 'Mariel', role: 'Uñas y pestañas', pct: 35, tone: '#c2417a' },
  ];
  const who = (id: string) => staff.find((s) => s.id === id)!;

  const services = [
    { id: 'tinte', name: 'Tinte de raíz', min: 90, price: 85000, tag: 'Color' },
    { id: 'balayage', name: 'Balayage', min: 160, price: 260000, tag: 'Color' },
    { id: 'corte-d', name: 'Corte de dama', min: 60, price: 45000, tag: 'Corte' },
    { id: 'peinado', name: 'Peinado de evento', min: 60, price: 65000, tag: 'Corte' },
    { id: 'keratina', name: 'Keratina', min: 120, price: 180000, tag: 'Tratamiento' },
    { id: 'corte-c', name: 'Corte de caballero', min: 30, price: 25000, tag: 'Barbería' },
    { id: 'barba', name: 'Barba con toalla caliente', min: 30, price: 18000, tag: 'Barbería' },
    { id: 'gel', name: 'Uñas en gel', min: 90, price: 42000, tag: 'Uñas' },
    { id: 'pedi', name: 'Pedicure spa', min: 60, price: 38000, tag: 'Uñas' },
    { id: 'pest', name: 'Lifting de pestañas', min: 60, price: 55000, tag: 'Pestañas' },
  ];
  const svc = (id: string) => services.find((s) => s.id === id)!;
  const tagColor: Record<string, string> = { Color: '#b7791f', Corte: '#3b6fd6', Tratamiento: '#0e9aa7', 'Barbería': '#16916f', 'Uñas': '#c2417a', 'Pestañas': '#8e5bd8' };

  type Client = { id: string; name: string; phone: string; note: string; visits: number; spent: number };
  let clients = $state<Client[]>([
    { id: 'k1', name: 'Fernanda Olvera', phone: '55 1834 2290', note: 'Raíz 6.1 con 20 vol, 35 min', visits: 14, spent: 1190000 },
    { id: 'k2', name: 'Diego Castañeda', phone: '55 2201 7781', note: '', visits: 6, spent: 258000 },
    { id: 'k3', name: 'Lucía Paredes', phone: '55 4419 0032', note: 'Alergia a la acetona', visits: 9, spent: 378000 },
    { id: 'k4', name: 'Sofía Bermúdez', phone: '55 7730 1458', note: 'Se casa el sábado 30', visits: 1, spent: 65000 },
    { id: 'k5', name: 'Carmen Ríos', phone: '55 9012 3366', note: 'Balayage 9.1, matiz 10.21', visits: 11, spent: 2120000 },
    { id: 'k6', name: 'Andrés Quiroga', phone: '55 6655 8812', note: '', visits: 4, spent: 100000 },
    { id: 'k7', name: 'Paola Huerta', phone: '55 3188 4407', note: 'Viene con su hija', visits: 2, spent: 90000 },
    { id: 'k8', name: 'Mónica Treviño', phone: '55 8120 4471', note: 'Raíz 5.0 con 20 vol', visits: 7, spent: 595000 },
    { id: 'k9', name: 'Ximena Galván', phone: '55 2290 1104', note: '', visits: 3, spent: 114000 },
  ]);
  const client = (id: string) => clients.find((c) => c.id === id)!;
  const alergia = (c: Client) => /alergia/i.test(c.note);

  type Appt = { id: number; day: number; staff: string; start: number; svc: string; client: string; status: Status; wa: boolean; note?: string };
  const hm = (h: number, m = 0) => h * 60 + m;
  let seq = 1;
  const A = (day: number, s: string, start: number, sv: string, c: string, status: Status = 'agendada', wa = true, note?: string): Appt => ({ id: seq++, day, staff: s, start, svc: sv, client: c, status, wa, note });
  let appts = $state<Appt[]>([
    A(0, 'val', hm(9, 30), 'tinte', 'k1', 'cobrada'),
    A(0, 'isa', hm(9), 'corte-c', 'k2', 'cobrada'),
    A(0, 'mar', hm(10), 'gel', 'k3', 'cobrada'),
    A(0, 'ren', hm(10), 'corte-d', 'k7', 'falto'),
    A(0, 'val', hm(11), 'balayage', 'k5', 'silla', true, 'Quiere el tono más frío que la vez pasada'),
    A(0, 'ren', hm(11, 30), 'keratina', 'k4', 'silla'),
    A(0, 'mar', hm(12), 'pest', 'k1', 'silla'),
    A(0, 'isa', hm(12, 30), 'corte-c', 'k6', 'llego'),
    A(0, 'val', hm(12, 30), 'tinte', 'k8', 'llego', true, 'Entra en la pose de Carmen'),
    A(0, 'mar', hm(14), 'pedi', 'k9'),
    A(0, 'isa', hm(15, 30), 'barba', 'k2'),
    A(0, 'val', hm(16), 'peinado', 'k4', 'agendada', false, 'Prueba de peinado para la boda'),
    A(0, 'ren', hm(17), 'corte-d', 'k3', 'agendada', false),
    A(0, 'mar', hm(18), 'pedi', 'k5', 'agendada', false),
    A(1, 'val', hm(10), 'tinte', 'k5'), A(1, 'isa', hm(11), 'corte-c', 'k6', 'agendada', false), A(1, 'ren', hm(13), 'corte-d', 'k9'),
    A(2, 'mar', hm(10), 'gel', 'k3'), A(2, 'val', hm(12), 'tinte', 'k1'),
    A(3, 'val', hm(9, 30), 'balayage', 'k8'), A(3, 'ren', hm(16), 'peinado', 'k4'), A(3, 'isa', hm(10), 'corte-c', 'k2'), A(3, 'mar', hm(12), 'pest', 'k7'),
    A(4, 'ren', hm(10), 'peinado', 'k4', 'agendada', true, 'Día de la boda'), A(4, 'mar', hm(9), 'gel', 'k4'), A(4, 'isa', hm(12), 'barba', 'k6'),
    A(5, 'val', hm(11), 'tinte', 'k8'), A(5, 'mar', hm(13), 'pedi', 'k1'),
  ]);
  const fmt = (t: number) => `${Math.floor(t / 60)}:${String(t % 60).padStart(2, '0')}`;

  let tab = $state('lista');
  let day = $state(0);
  let filtro = $state<string | null>(null);
  const dateOf = (d: number) => { const x = new Date(); x.setDate(x.getDate() + d); return x; };
  const dias = Array.from({ length: 7 }, (_, i) => i);
  const delDia = $derived(appts.filter((a) => a.day === day && (!filtro || a.staff === filtro)).sort((a, b) => a.start - b.start));
  const cuenta = (d: number) => appts.filter((a) => a.day === d && a.status !== 'falto').length;

  const hoy = $derived(appts.filter((a) => a.day === 0));
  const cobrado = $derived(hoy.filter((a) => a.status === 'cobrada').reduce((s, a) => s + svc(a.svc).price, 0));
  const porCobrar = $derived(hoy.filter((a) => a.status !== 'cobrada' && a.status !== 'falto').reduce((s, a) => s + svc(a.svc).price, 0));

  let cerrados = $state<Record<string, boolean>>({ falto: true });
  let toast = $state('');
  function aviso(t: string) { toast = t; setTimeout(() => { if (toast === t) toast = ''; }, 2600); }

  // ——— Detalle, avance y cobro ———
  let selId = $state<number | null>(null);
  const sel = $derived(appts.find((a) => a.id === selId) ?? null);
  let cobrando = $state(false);
  let propina = $state(10);
  let metodo = $state<'Tarjeta' | 'Efectivo' | 'Transferencia'>('Tarjeta');
  /** Editando las cuentas de transferencia: se oculta el botón de cobrar (D.22). */
  let editandoCuentas = $state(false);
  function avanzar(a: Appt) {
    tap();
    const n = siguiente[a.status];
    if (n) { a.status = n; aviso(`${client(a.client).name.split(' ')[0]}: ${est(n).label.toLowerCase()}`); }
    else if (a.status === 'silla') { selId = a.id; abrirCobro(); }
  }
  function abrirCobro() { propina = 10; metodo = 'Tarjeta'; cobrando = true; }
  const totalCobro = $derived(sel ? Math.round(svc(sel.svc).price * (1 + propina / 100)) : 0);
  function cobrar() {
    if (!sel) return;
    sel.status = 'cobrada';
    const c = client(sel.client);
    c.visits++; c.spent += svc(sel.svc).price;
    aviso(`Cobrado ${pesos(totalCobro)} con ${metodo.toLowerCase()}.`);
    cobrando = false; selId = null;
  }

  // ——— Nueva cita ———
  let nueva = $state<null | { name: string; svc: string; staff: string; start: number }>(null);
  const horas = Array.from({ length: 44 }, (_, i) => hm(9) + i * 15);
  function guardarNueva() {
    const n = nueva!;
    if (!n.name.trim()) return;
    let c = clients.find((x) => x.name.toLowerCase() === n.name.trim().toLowerCase());
    if (!c) { c = { id: `k${clients.length + 1}`, name: n.name.trim(), phone: '', note: '', visits: 0, spent: 0 }; clients.push(c); }
    appts.push({ id: seq++, day, staff: n.staff, start: n.start, svc: n.svc, client: c.id, status: 'agendada', wa: false });
    aviso(`Cita agendada. ${c.name.split(' ')[0]} recibe la confirmación por WhatsApp.`);
    nueva = null;
  }

  // ——— Equipo y clientes ———
  const equipo = $derived(staff.map((s) => {
    const mias = hoy.filter((a) => a.staff === s.id && a.status !== 'falto');
    const venta = mias.filter((a) => a.status === 'cobrada').reduce((x, a) => x + svc(a.svc).price, 0);
    const min = mias.reduce((x, a) => x + svc(a.svc).min, 0);
    return { ...s, citas: mias.length, venta, comision: Math.round((venta * s.pct) / 100), occ: Math.min(100, Math.round((min / 660) * 100)) };
  }));
  let cq = $state('');
  let clienteSel = $state<Client | null>(null);
  const clientesVis = $derived(clients.filter((c) => !cq.trim() || `${c.name} ${c.phone}`.toLowerCase().includes(cq.trim().toLowerCase())));
  const proxima = (cid: string) => appts.filter((a) => a.client === cid && a.status === 'agendada').sort((a, b) => a.day - b.day || a.start - b.start)[0];

  const tabs = $derived([
    { id: 'lista', label: 'Lista', icon: List },
    { id: 'tablero', label: 'Tablero', icon: Columns3 },
    { id: 'equipo', label: 'Equipo', icon: Users },
    { id: 'clientes', label: 'Clientes', icon: Contact },
  ]);
</script>

{#snippet fila(a: Appt)}
  {@const c = client(a.client)}
  {@const s = svc(a.svc)}
  {@const e = est(a.status)}
  <div class="task" class:done={a.status === 'cobrada' || a.status === 'falto'}>
    <button type="button" class="check" style="--c:{e.color}" onclick={() => avanzar(a)} aria-label="Avanzar estado de {c.name}" disabled={a.status === 'cobrada' || a.status === 'falto'}>
      {#if a.status === 'cobrada'}<Check size={14} strokeWidth={3} />{/if}
    </button>
    <button type="button" class="task-main" onclick={() => (selId = a.id)}>
      <span class="t1"><strong>{c.name}</strong>{#if alergia(c)}<AlertTriangle size={14} color="#e5484d" />{/if}</span>
      <span class="t2">
        <span class="tag" style="--c:{tagColor[s.tag]}">{s.tag}</span>
        <span class="muted">{s.name}</span>
      </span>
      <span class="t3">
        <span class="when"><Clock size={13} /> {fmt(a.start)}</span>
        {#if !a.wa && a.status === 'agendada'}<span class="wa"><MessageCircle size={13} /> Sin confirmar</span>{/if}
        <span class="price num">{pesos(s.price)}</span>
      </span>
    </button>
    <span class="av sm" style="--t:{who(a.staff).tone}" title={who(a.staff).name}>{iniciales(who(a.staff).name)}</span>
  </div>
{/snippet}

<AppShell name="Ámbar" subtitle="Salón y estudio de color" mark="Á" {theme} {tabs} bind:tab>
  {#snippet sub()}
    {#if tab === 'lista' || tab === 'tablero'}
      <div class="carousel days" aria-label="Días">
        {#each dias as d (d)}
          {@const dt = dateOf(d)}
          <button type="button" class="day" class:on={day === d} onclick={() => { tap(); day = d; }} aria-pressed={day === d}>
            <small>{d === 0 ? 'Hoy' : dt.toLocaleDateString('es-MX', { weekday: 'short' }).replace('.', '')}</small>
            <strong>{dt.getDate()}</strong>
            <span>{cuenta(d)} citas</span>
          </button>
        {/each}
      </div>
      <div class="carousel people" aria-label="Filtrar por persona">
        <button type="button" class="chip" class:on={!filtro} onclick={() => (filtro = null)}>Todo el equipo</button>
        {#each staff as s (s.id)}
          <button type="button" class="chip" class:on={filtro === s.id} onclick={() => (filtro = filtro === s.id ? null : s.id)}>
            <span class="av sm" style="--t:{s.tone}">{iniciales(s.name)}</span>{s.short}
          </button>
        {/each}
      </div>
    {/if}
  {/snippet}

  {#if tab === 'lista'}
    {#if day === 0}
      <div class="stats">
        <div class="card stat"><small>Citas hoy</small><strong>{hoy.filter((a) => a.status !== 'falto').length}</strong></div>
        <div class="card stat"><small>En silla</small><strong>{hoy.filter((a) => a.status === 'silla').length}</strong></div>
        <div class="card stat"><small>Cobrado</small><strong class="num">{pesos(cobrado)}</strong></div>
        <div class="card stat"><small>Por cobrar</small><strong class="num">{pesos(porCobrar)}</strong></div>
      </div>
    {/if}
    {#each estados as e (e.id)}
      {@const items = delDia.filter((a) => a.status === e.id)}
      {#if items.length}
        <section class="group">
          <button type="button" class="group-h" onclick={() => (cerrados[e.id] = !cerrados[e.id])} aria-expanded={!cerrados[e.id]}>
            <span class="caret" class:closed={cerrados[e.id]}><ChevronDown size={18} /></span>
            <span class="pill" style="--c:{e.color}">{e.label}</span>
            <span class="muted">{items.length}</span>
          </button>
          {#if !cerrados[e.id]}
            <div class="card list">{#each items as a (a.id)}{@render fila(a)}{/each}</div>
          {/if}
        </section>
      {/if}
    {/each}
    {#if !delDia.length}<p class="empty">No hay citas para este día.</p>{/if}
    <button type="button" class="btn primary wide add" onclick={() => { tap(); nueva = { name: '', svc: 'corte-d', staff: filtro ?? 'ren', start: hm(15) }; }}><Plus size={20} /> Nueva cita</button>

  {:else if tab === 'tablero'}
    <div class="carousel board" aria-label="Tablero por estado">
      {#each estados as e (e.id)}
        {@const items = delDia.filter((a) => a.status === e.id)}
        <section class="column">
          <header class="col-h" style="--c:{e.color}"><span class="pill" style="--c:{e.color}">{e.label}</span><span class="muted">{items.length}</span></header>
          {#each items as a (a.id)}
            {@const c = client(a.client)}
            {@const s = svc(a.svc)}
            <button type="button" class="card bcard" onclick={() => (selId = a.id)}>
              <span class="tag" style="--c:{tagColor[s.tag]}">{s.tag}</span>
              <strong>{c.name}</strong>
              <span class="muted">{s.name}</span>
              <span class="bfoot">
                <span class="when"><Clock size={13} /> {fmt(a.start)}</span>
                <span class="av sm" style="--t:{who(a.staff).tone}">{iniciales(who(a.staff).name)}</span>
              </span>
            </button>
          {:else}<p class="empty small">Sin citas</p>{/each}
        </section>
      {/each}
    </div>
    <p class="muted hint">Desliza para ver todas las columnas.</p>

  {:else if tab === 'equipo'}
    <div class="team">
      {#each equipo as s (s.id)}
        <article class="card member">
          <header><span class="av lg" style="--t:{s.tone}">{iniciales(s.name)}</span><span><strong>{s.name}</strong><small class="muted">{s.role} · {s.pct}% de comisión</small></span></header>
          <div class="occ"><span>Ocupación de hoy</span><b class="num">{s.occ}%</b></div>
          <span class="bar"><i style="width:{s.occ}%; background:{s.tone}"></i></span>
          <dl>
            <div><dt>Citas</dt><dd class="num">{s.citas}</dd></div>
            <div><dt>Cobrado</dt><dd class="num">{pesos(s.venta)}</dd></div>
            <div><dt>Comisión</dt><dd class="num">{pesos(s.comision)}</dd></div>
          </dl>
        </article>
      {/each}
    </div>

  {:else}
    <label class="search"><Search size={18} /><span class="sr-only">Buscar cliente</span><input bind:value={cq} placeholder="Buscar por nombre o teléfono" /></label>
    <div class="card list">
      {#each clientesVis as c (c.id)}
        {@const nx = proxima(c.id)}
        <button type="button" class="crow" onclick={() => (clienteSel = c)}>
          <span class="av" style="--t:#7b68ee">{iniciales(c.name)}</span>
          <span class="cmain"><strong>{c.name}{#if alergia(c)} <AlertTriangle size={14} color="#e5484d" />{/if}</strong><small class="muted">{c.visits} visitas · {pesos(c.spent)}</small></span>
          <span class="next muted">{nx ? (nx.day === 0 ? `Hoy ${fmt(nx.start)}` : dateOf(nx.day).toLocaleDateString('es-MX', { weekday: 'short', day: 'numeric' })) : 'Sin cita'}</span>
        </button>
      {:else}<p class="empty">Nadie coincide con la búsqueda.</p>{/each}
    </div>
  {/if}
</AppShell>

<div class="app" style={Object.entries(theme).map(([k, v]) => `${k}:${v}`).join(';')}>
  {#if sel && !cobrando}
    {@const c = client(sel.client)}
    {@const s = svc(sel.svc)}
    {@const e = est(sel.status)}
    <div class="scrim" role="presentation" onclick={(ev) => { if (ev.target === ev.currentTarget) selId = null; }}>
      <div class="sheet" role="dialog" aria-modal="true" aria-label="Cita de {c.name}">
        <div class="sheet-h"><span class="pill big" style="--c:{e.color}">{e.label}</span><button type="button" class="icon-btn" onclick={() => (selId = null)} aria-label="Cerrar"><X size={20} /></button></div>
        <div class="who-big"><span class="av lg" style="--t:{who(sel.staff).tone}">{iniciales(c.name)}</span><span><h2>{c.name}</h2><small class="muted">{c.phone || 'Sin teléfono'} · {c.visits} visitas</small></span></div>
        <dl class="props">
          <div><dt>Servicio</dt><dd>{s.name}</dd></div>
          <div><dt>Hora</dt><dd>{fmt(sel.start)} a {fmt(sel.start + s.min)}</dd></div>
          <div><dt>Responsable</dt><dd><span class="av sm" style="--t:{who(sel.staff).tone}">{iniciales(who(sel.staff).name)}</span> {who(sel.staff).name}</dd></div>
          <div><dt>Precio</dt><dd class="num">{pesos(s.price)}</dd></div>
          <div><dt>WhatsApp</dt><dd>{sel.wa ? 'Confirmó' : 'Sin confirmar'}</dd></div>
        </dl>
        {#if c.note || sel.note}<p class="note" class:alert={alergia(c)}>{[c.note, sel.note].filter(Boolean).join(' · ')}</p>{/if}
        <div class="sheet-acts">
          {#if sel.status === 'agendada'}
            <button type="button" class="btn" onclick={() => { sel.status = 'falto'; selId = null; }}>No llegó</button>
            <button type="button" class="btn primary" onclick={() => avanzar(sel)}>Registrar llegada</button>
            {#if !sel.wa}<button type="button" class="btn wide" onclick={() => { sel.wa = true; aviso('Recordatorio enviado por WhatsApp.'); }}><MessageCircle size={18} /> Enviar recordatorio</button>{/if}
          {:else if sel.status === 'llego'}
            <button type="button" class="btn primary wide" onclick={() => avanzar(sel)}>Pasar a la silla</button>
          {:else if sel.status === 'silla'}
            <button type="button" class="btn primary wide" onclick={abrirCobro}>Cobrar {pesos(s.price)}</button>
          {:else if sel.status === 'falto'}
            <button type="button" class="btn wide" onclick={() => (sel.status = 'agendada')}>Deshacer</button>
          {:else}
            <p class="ok wide"><Check size={18} /> Cobrada. Sugiere su próxima visita en {s.tag === 'Color' ? 'seis' : 'cuatro'} semanas.</p>
          {/if}
        </div>
      </div>
    </div>
  {/if}

  {#if sel && cobrando}
    <div class="scrim" role="presentation" onclick={(ev) => { if (ev.target === ev.currentTarget) cobrando = false; }}>
      <div class="sheet" role="dialog" aria-modal="true" aria-label="Cobrar">
        <div class="sheet-h"><h2>Cobrar</h2><button type="button" class="icon-btn" onclick={() => (cobrando = false)} aria-label="Cerrar"><X size={20} /></button></div>
        <p class="muted">{client(sel.client).name} · {svc(sel.svc).name} con {who(sel.staff).short}</p>
        <p class="total num">{pesos(totalCobro)}</p>
        <p class="lbl">Propina para {who(sel.staff).short}</p>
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

  {#if nueva}
    <div class="scrim" role="presentation" onclick={(ev) => { if (ev.target === ev.currentTarget) nueva = null; }}>
      <div class="sheet" role="dialog" aria-modal="true" aria-label="Nueva cita">
        <div class="sheet-h"><h2>Nueva cita</h2><button type="button" class="icon-btn" onclick={() => (nueva = null)} aria-label="Cerrar"><X size={20} /></button></div>
        <label class="field">Cliente<input bind:value={nueva.name} placeholder="Nombre de la clienta" list="cl-list" /></label>
        <datalist id="cl-list">{#each clients as c (c.id)}<option value={c.name}></option>{/each}</datalist>
        <label class="field">Servicio<select bind:value={nueva.svc}>{#each services as s (s.id)}<option value={s.id}>{s.name} · {pesos(s.price)}</option>{/each}</select></label>
        <p class="lbl">Con quién</p>
        <div class="carousel pick">
          {#each staff as s (s.id)}
            <button type="button" class="chip" class:on={nueva.staff === s.id} onclick={() => (nueva!.staff = s.id)}><span class="av sm" style="--t:{s.tone}">{iniciales(s.name)}</span>{s.short}</button>
          {/each}
        </div>
        <label class="field">Hora<select bind:value={nueva.start}>{#each horas as h (h)}<option value={h}>{fmt(h)}</option>{/each}</select></label>
        <button type="button" class="btn primary wide go" onclick={guardarNueva} disabled={!nueva.name.trim()}><Check size={20} /> Agendar</button>
      </div>
    </div>
  {/if}

  {#if toast}<div class="toast" role="status">{toast}</div>{/if}
</div>

<style>
  .days { padding-top: 4px; padding-bottom: 8px; }
  .day {
    display: grid; justify-items: center; gap: 1px; min-width: 70px; padding: 8px 10px; border-radius: 14px;
    border: 1px solid var(--line); background: var(--surface); cursor: pointer;
  }
  .day small { font-size: 0.78rem; color: var(--muted); text-transform: capitalize; font-weight: 600; }
  .day strong { font-size: 1.3rem; font-weight: 800; }
  .day span { font-size: 0.7rem; color: var(--muted); }
  .day.on { background: var(--accent); border-color: var(--accent); color: var(--on-accent); }
  .day.on small, .day.on span { color: inherit; opacity: 0.85; }
  .people .chip { padding-left: 6px; }
  .people .chip:first-child { padding-left: 14px; }

  .group { margin-bottom: 14px; }
  .group-h { display: flex; align-items: center; gap: 8px; min-height: 40px; padding: 0 2px; border: 0; background: none; cursor: pointer; font-weight: 700; }
  .caret { display: inline-grid; transition: transform 150ms; color: var(--muted); }
  .caret.closed { transform: rotate(-90deg); }
  .pill {
    display: inline-flex; align-items: center; gap: 6px; padding: 4px 10px; border-radius: 6px;
    background: var(--c); color: #fff; font-size: 0.75rem; font-weight: 800; letter-spacing: 0.04em; text-transform: uppercase;
  }
  .pill.big { font-size: 0.85rem; padding: 6px 12px; }
  .list { overflow: hidden; }
  .task { display: flex; align-items: center; gap: 12px; padding: 12px 14px; border-bottom: 1px solid var(--line); }
  .task:last-child { border-bottom: 0; }
  .check {
    flex: none; display: grid; place-items: center; width: 26px; height: 26px; border-radius: 50%;
    border: 2.5px solid var(--c); background: transparent; color: #fff; cursor: pointer; padding: 0;
  }
  .task.done .check { background: var(--c); }
  .check:disabled { cursor: default; }
  .task-main { flex: 1; min-width: 0; display: grid; gap: 4px; padding: 0; border: 0; background: none; text-align: left; cursor: pointer; }
  .t1 { display: flex; align-items: center; gap: 6px; }
  .t1 strong { font-size: 1.02rem; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .task.done .t1 strong { text-decoration: line-through; color: var(--muted); }
  .t2 { display: flex; align-items: center; gap: 8px; min-width: 0; font-size: 0.88rem; }
  .t2 .muted { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .tag { flex: none; padding: 2px 8px; border-radius: 6px; font-size: 0.72rem; font-weight: 700; color: var(--c); background: color-mix(in srgb, var(--c) 13%, transparent); }
  .t3 { display: flex; align-items: center; gap: 12px; font-size: 0.85rem; color: var(--muted); }
  .when { display: inline-flex; align-items: center; gap: 4px; font-weight: 600; }
  .wa { display: inline-flex; align-items: center; gap: 4px; color: #d97706; font-weight: 600; }
  .price { margin-left: auto; color: var(--ink); font-weight: 700; }
  .add { margin-top: 8px; }

  .board { align-items: flex-start; padding-bottom: 8px; }
  .column { width: min(82vw, 320px); padding: 10px; border-radius: var(--r); background: color-mix(in srgb, var(--ink) 4%, var(--paper)); display: grid; gap: 10px; }
  .col-h { display: flex; align-items: center; gap: 8px; padding: 2px 2px 4px; border-top: 3px solid var(--c); padding-top: 10px; }
  .bcard { display: grid; gap: 6px; padding: 14px; text-align: left; cursor: pointer; justify-items: start; }
  .bcard strong { font-size: 1.02rem; }
  .bcard .muted { font-size: 0.88rem; }
  .bfoot { display: flex; align-items: center; justify-content: space-between; width: 100%; margin-top: 4px; color: var(--muted); font-size: 0.85rem; }
  .small { padding: 12px; font-size: 0.85rem; }
  .hint { text-align: center; font-size: 0.82rem; margin-top: 6px; }

  .team { display: grid; gap: 12px; grid-template-columns: repeat(auto-fill, minmax(min(100%, 300px), 1fr)); }
  .member { padding: 16px; }
  .member header { display: flex; align-items: center; gap: 12px; margin-bottom: 14px; }
  .member header span:last-child { display: grid; }
  .member header strong { font-size: 1.05rem; }
  .member header small { font-size: 0.85rem; }
  .occ { display: flex; justify-content: space-between; font-size: 0.88rem; color: var(--muted); font-weight: 600; margin-bottom: 6px; }
  .occ b { color: var(--ink); }
  .bar { display: block; height: 8px; border-radius: 9px; background: var(--line); overflow: hidden; }
  .bar i { display: block; height: 100%; border-radius: 9px; }
  .member dl { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; margin: 14px 0 0; }
  .member dt { font-size: 0.78rem; color: var(--muted); font-weight: 600; }
  .member dd { margin: 2px 0 0; font-weight: 800; font-size: 1.02rem; }

  .crow { display: flex; align-items: center; gap: 12px; width: 100%; padding: 12px 14px; border: 0; border-bottom: 1px solid var(--line); background: none; text-align: left; cursor: pointer; }
  .crow:last-child { border-bottom: 0; }
  .cmain { flex: 1; min-width: 0; display: grid; gap: 2px; }
  .cmain strong { display: inline-flex; align-items: center; gap: 4px; font-size: 1rem; }
  .cmain small { font-size: 0.85rem; }
  .next { font-size: 0.82rem; font-weight: 600; text-transform: capitalize; }

  .who-big { display: flex; align-items: center; gap: 14px; margin-bottom: 14px; }
  .who-big h2 { margin: 0; font-size: 1.3rem; }
  .props { margin: 0; display: grid; border-top: 1px solid var(--line); }
  .props div { display: flex; align-items: center; justify-content: space-between; gap: 12px; min-height: 48px; border-bottom: 1px solid var(--line); }
  .props dt { color: var(--muted); font-weight: 600; font-size: 0.92rem; }
  .props dd { margin: 0; display: inline-flex; align-items: center; gap: 8px; font-weight: 700; text-align: right; }
  .note { margin: 14px 0 0; padding: 12px 14px; border-radius: 12px; background: color-mix(in srgb, var(--accent) 9%, var(--surface)); font-size: 0.92rem; }
  .note.alert { background: #fdecec; color: #a32020; }
  .ok { display: flex; align-items: center; gap: 8px; margin: 0; color: #1fa37a; font-weight: 700; }
  .total { margin: 6px 0 14px; font-size: clamp(2rem, 10vw, 2.6rem); font-weight: 800; letter-spacing: -0.02em; }
  .lbl { margin: 14px 0 8px; font-weight: 700; font-size: 0.9rem; color: var(--muted); }
  .pay { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; }
  .pay button { display: grid; justify-items: center; gap: 6px; padding: 14px 6px; cursor: pointer; font-weight: 700; font-size: 0.85rem; }
  .pay button.on { border-color: var(--accent); background: color-mix(in srgb, var(--accent) 10%, var(--surface)); color: var(--accent); }
  .go { margin-top: 18px; }
  .pick { margin-bottom: 12px; }
  .pick .chip { padding-left: 6px; }
</style>
