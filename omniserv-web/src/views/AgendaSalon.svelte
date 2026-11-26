<script lang="ts">
  import {
    ArrowLeft, CalendarDays, Users, Wallet, ChevronLeft, ChevronRight, X, Plus, Minus, Check, Clock,
    Phone, Search, Sparkles, UserCheck, UserX, Receipt, Banknote, CreditCard, AlertTriangle,
  } from 'lucide-svelte';
  import { money } from '../lib/format';
  import { totals, tip, commission } from '../lib/posCalc';

  // Plantilla "Agenda y cobro de salón": agenda del día por estilista, alta de citas con choque de horario,
  // llegada, cobro con servicios y productos, ficha del cliente y comisiones. Datos de ejemplo.
  let { onBack }: { onBack: () => void } = $props();
  const m = (c: number) => money(c / 100);

  const staff = [
    { id: 'val', name: 'Valeria', role: 'Color y mechas', color: '#b0567a', svcPct: 40 },
    { id: 'ren', name: 'Renata', role: 'Corte y peinado', color: '#5a6fb0', svcPct: 40 },
    { id: 'isa', name: 'Isaac', role: 'Barbería', color: '#3f8a73', svcPct: 45 },
    { id: 'mar', name: 'Mariel', role: 'Uñas y pestañas', color: '#c48a2c', svcPct: 35 },
  ];
  const productPct = 10;
  const who = (id: string) => staff.find((s) => s.id === id)!;

  const services = [
    { id: 'corte-d', name: 'Corte de dama', min: 60, price: 45000, staff: ['ren', 'val'] },
    { id: 'corte-c', name: 'Corte de caballero', min: 30, price: 25000, staff: ['isa', 'ren'] },
    { id: 'barba', name: 'Arreglo de barba', min: 30, price: 18000, staff: ['isa'] },
    { id: 'tinte', name: 'Tinte raíz', min: 90, price: 85000, staff: ['val'] },
    { id: 'mechas', name: 'Mechas balayage', min: 180, price: 260000, staff: ['val'] },
    { id: 'peinado', name: 'Peinado de evento', min: 60, price: 65000, staff: ['ren', 'val'] },
    { id: 'trat', name: 'Tratamiento de keratina', min: 120, price: 180000, staff: ['val', 'ren'] },
    { id: 'gel', name: 'Uñas en gel', min: 90, price: 42000, staff: ['mar'] },
    { id: 'pedi', name: 'Pedicure spa', min: 60, price: 38000, staff: ['mar'] },
    { id: 'pest', name: 'Lifting de pestañas', min: 60, price: 55000, staff: ['mar'] },
  ];
  const svc = (id: string) => services.find((s) => s.id === id)!;
  const retail = [
    { id: 'sh', name: 'Shampoo sin sulfatos 300 ml', price: 34000 },
    { id: 'mk', name: 'Mascarilla reparadora 250 ml', price: 42000 },
    { id: 'ac', name: 'Aceite de argán 50 ml', price: 29000 },
    { id: 'cr', name: 'Cera mate para cabello', price: 21000 },
  ];

  type Client = { id: string; name: string; phone: string; notes: string; formula?: string; visits: { date: string; what: string; cents: number }[] };
  let clients = $state<Client[]>([
    { id: 'k1', name: 'Fernanda Olvera', phone: '55 1834 2290', notes: 'Prefiere café sin azúcar.', formula: 'Raíz 6.1 + 20 vol, 35 min', visits: [{ date: '28 oct', what: 'Tinte raíz', cents: 85000 }, { date: '16 sep', what: 'Tinte raíz · Corte de dama', cents: 130000 }] },
    { id: 'k2', name: 'Diego Castañeda', phone: '55 2201 7781', notes: '', visits: [{ date: '04 nov', what: 'Corte de caballero · Barba', cents: 43000 }] },
    { id: 'k3', name: 'Lucía Paredes', phone: '55 4419 0032', notes: 'Alergia a la acetona: usar removedor sin acetona.', visits: [{ date: '30 oct', what: 'Uñas en gel', cents: 42000 }, { date: '02 oct', what: 'Uñas en gel · Pedicure', cents: 80000 }] },
    { id: 'k4', name: 'Sofía Bermúdez', phone: '55 7730 1458', notes: 'Boda el sábado 30: prueba de peinado.', visits: [] },
    { id: 'k5', name: 'Carmen Ríos', phone: '55 9012 3366', notes: '', formula: 'Balayage 9.1, tonalizador 10.21', visits: [{ date: '12 ago', what: 'Mechas balayage', cents: 260000 }] },
    { id: 'k6', name: 'Andrés Quiroga', phone: '55 6655 8812', notes: '', visits: [{ date: '11 nov', what: 'Corte de caballero', cents: 25000 }] },
    { id: 'k7', name: 'Paola Huerta', phone: '55 3188 4407', notes: 'Viene con su hija de 8 años.', visits: [] },
  ]);
  const client = (id: string) => clients.find((c) => c.id === id)!;

  type ApptStatus = 'confirmada' | 'en-silla' | 'cobrada' | 'no-llego';
  type Appt = { id: number; day: string; staff: string; start: number; services: string[]; client: string; status: ApptStatus; note: string };
  const key = (d: Date) => `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`;
  const today = new Date(); today.setHours(0, 0, 0, 0);
  const T = key(today);
  const tomorrow = new Date(today); tomorrow.setDate(today.getDate() + 1);
  const hm = (h: number, mm = 0) => h * 60 + mm;
  let seq = 1;
  const A = (day: string, staffId: string, start: number, svcs: string[], clientId: string, status: ApptStatus = 'confirmada', note = ''): Appt => ({ id: seq++, day, staff: staffId, start, services: svcs, client: clientId, status, note });
  let appts = $state<Appt[]>([
    A(T, 'val', hm(9, 30), ['tinte'], 'k1', 'cobrada'),
    A(T, 'val', hm(12), ['mechas'], 'k5', 'en-silla', 'Quiere tono más frío que la vez pasada'),
    A(T, 'val', hm(16), ['peinado'], 'k4', 'confirmada', 'Prueba de peinado para boda'),
    A(T, 'ren', hm(10), ['corte-d'], 'k7', 'no-llego'),
    A(T, 'ren', hm(11, 30), ['corte-d', 'trat'], 'k4'),
    A(T, 'ren', hm(17), ['corte-d'], 'k3'),
    A(T, 'isa', hm(9), ['corte-c', 'barba'], 'k2', 'cobrada'),
    A(T, 'isa', hm(13), ['corte-c'], 'k6', 'en-silla'),
    A(T, 'isa', hm(15, 30), ['barba'], 'k2'),
    A(T, 'mar', hm(10), ['gel'], 'k3', 'cobrada'),
    A(T, 'mar', hm(12, 30), ['pest'], 'k1'),
    A(T, 'mar', hm(18), ['pedi'], 'k5'),
    A(key(tomorrow), 'val', hm(10), ['tinte'], 'k5'),
    A(key(tomorrow), 'isa', hm(11), ['corte-c'], 'k6'),
  ]);
  const duration = (a: Appt) => a.services.reduce((s, id) => s + svc(id).min, 0);
  const svcCents = (a: Appt) => a.services.reduce((s, id) => s + svc(id).price, 0);
  const OPEN = hm(9), CLOSE = hm(20), SLOT = 30;
  const slots = Array.from({ length: (CLOSE - OPEN) / SLOT }, (_, i) => OPEN + i * SLOT);
  const fmt = (min: number) => `${Math.floor(min / 60)}:${String(min % 60).padStart(2, '0')}`;

  type Tab = 'agenda' | 'clientes' | 'comisiones';
  let tab = $state<Tab>('agenda');
  let day = $state(new Date(today));
  const dayKey = $derived(key(day));
  const dayAppts = $derived(appts.filter((a) => a.day === dayKey));
  const isToday = $derived(dayKey === T);
  function shift(n: number) { const d = new Date(day); d.setDate(d.getDate() + n); day = d; }
  let toast = $state('');
  function flash(t: string) { toast = t; setTimeout(() => { if (toast === t) toast = ''; }, 2800); }

  // Línea de "ahora" en la agenda.
  let nowMin = $state(new Date().getHours() * 60 + new Date().getMinutes());
  $effect(() => { const h = setInterval(() => (nowMin = new Date().getHours() * 60 + new Date().getMinutes()), 60000); return () => clearInterval(h); });

  const clash = (staffId: string, start: number, len: number, ignore?: number) =>
    dayAppts.find((a) => a.id !== ignore && a.staff === staffId && a.status !== 'no-llego' && start < a.start + duration(a) && a.start < start + len);

  // ——— Nueva cita ———
  let draft = $state<null | { staff: string; start: number; services: string[]; client: string; newName: string; newPhone: string; note: string }>(null);
  let clientQ = $state('');
  function newAt(staffId: string, start: number) {
    draft = { staff: staffId, start, services: [], client: '', newName: '', newPhone: '', note: '' };
    clientQ = '';
  }
  const draftLen = $derived(draft ? draft.services.reduce((s, id) => s + svc(id).min, 0) : 0);
  const draftClash = $derived(draft && draftLen ? clash(draft.staff, draft.start, draftLen) : undefined);
  const draftLate = $derived(draft ? draft.start + draftLen > CLOSE : false);
  const clientMatches = $derived(clientQ.trim() ? clients.filter((c) => `${c.name} ${c.phone}`.toLowerCase().includes(clientQ.trim().toLowerCase())).slice(0, 5) : []);
  function saveDraft() {
    const dr = draft!;
    if (!dr.services.length || draftClash || draftLate) return;
    let cid = dr.client;
    if (!cid) {
      if (!dr.newName.trim()) return;
      cid = `k${clients.length + 1}`;
      clients.push({ id: cid, name: dr.newName.trim(), phone: dr.newPhone.trim(), notes: '', visits: [] });
    }
    appts.push({ id: seq++, day: dayKey, staff: dr.staff, start: dr.start, services: [...dr.services], client: cid, status: 'confirmada', note: dr.note.trim() });
    flash(`Cita de ${client(cid).name} a las ${fmt(dr.start)} con ${who(dr.staff).name}. Se le envía confirmación por WhatsApp.`);
    draft = null;
  }

  // ——— Detalle y cobro ———
  let openId = $state<number | null>(null);
  const open = $derived(appts.find((a) => a.id === openId) ?? null);
  let checkout = $state(false);
  let coProducts = $state<Record<string, number>>({});
  let coTip = $state(0);
  let coDisc = $state(0);
  let coMethod = $state<'Efectivo' | 'Tarjeta'>('Tarjeta');
  type Sale = { apptId: number; staff: string; svc: number; prod: number; tip: number; total: number; method: string; at: string };
  let salesLog = $state<Sale[]>([]);
  const coLines = $derived(open ? [
    ...open.services.map((id) => ({ priceCents: svc(id).price, qty: 1 })),
    ...Object.entries(coProducts).filter(([, n]) => n > 0).map(([id, n]) => ({ priceCents: retail.find((r) => r.id === id)!.price, qty: n })),
  ] : []);
  const coTotals = $derived(totals(coLines, coDisc));
  const coTipCents = $derived(tip(coTotals.total, coTip));
  const coProdCents = $derived(Object.entries(coProducts).reduce((s, [id, n]) => s + retail.find((r) => r.id === id)!.price * n, 0));
  function startCheckout() { coProducts = {}; coTip = 10; coDisc = 0; coMethod = 'Tarjeta'; checkout = true; }
  function pay() {
    const a = open!;
    // El descuento general se reparte proporcional entre servicios y productos para las comisiones.
    const gross = svcCents(a) + coProdCents;
    const svcNet = gross ? Math.round(coTotals.total * svcCents(a) / gross) : 0;
    salesLog.push({ apptId: a.id, staff: a.staff, svc: svcNet, prod: coTotals.total - svcNet, tip: coTipCents, total: coTotals.total, method: coMethod, at: fmt(nowMin) });
    a.status = 'cobrada';
    const what = [...a.services.map((id) => svc(id).name), ...Object.entries(coProducts).filter(([, n]) => n).map(([id]) => retail.find((r) => r.id === id)!.name)].join(' · ');
    client(a.client).visits.unshift({ date: day.toLocaleDateString('es-MX', { day: '2-digit', month: 'short' }), what, cents: coTotals.total });
    checkout = false;
    openId = null;
    flash(`Cobrado ${m(coTotals.total + coTipCents)} con ${coMethod.toLowerCase()}.`);
  }
  // Las citas cobradas de ejemplo cuentan en comisiones aunque no pasen por el cobro de la demo.
  const seededSales = $derived(appts.filter((a) => a.day === T && a.status === 'cobrada' && !salesLog.some((s) => s.apptId === a.id))
    .map((a) => ({ apptId: a.id, staff: a.staff, svc: svcCents(a), prod: 0, tip: tip(svcCents(a), 10), total: svcCents(a), method: 'Tarjeta', at: fmt(a.start + duration(a)) })));
  const allSales = $derived([...seededSales, ...salesLog]);
  const perStaff = $derived(staff.map((s) => {
    const ss = allSales.filter((x) => x.staff === s.id);
    const sv = ss.reduce((a, x) => a + x.svc, 0), pr = ss.reduce((a, x) => a + x.prod, 0), tp = ss.reduce((a, x) => a + x.tip, 0);
    const pending = appts.filter((a) => a.day === T && a.staff === s.id && (a.status === 'confirmada' || a.status === 'en-silla')).length;
    return { ...s, count: ss.length, sv, pr, tp, com: commission(sv, s.svcPct) + commission(pr, productPct), pending };
  }));
  const dayTotal = $derived(allSales.reduce((s, x) => s + x.total, 0));
  const occupancy = $derived(Math.round((dayAppts.filter((a) => a.status !== 'no-llego').reduce((s, a) => s + duration(a), 0) / ((CLOSE - OPEN) * staff.length)) * 100));

  // ——— Clientes ———
  let cq = $state('');
  let openClient = $state<string | null>(null);
  const cShown = $derived(clients.filter((c) => !cq.trim() || `${c.name} ${c.phone}`.toLowerCase().includes(cq.trim().toLowerCase())));
  const cOpen = $derived(openClient ? client(openClient) : null);
  const nextOf = (cid: string) => appts.filter((a) => a.client === cid && a.status === 'confirmada').sort((a, b) => a.day.localeCompare(b.day) || a.start - b.start)[0];

  const statusName: Record<ApptStatus, string> = { confirmada: 'Confirmada', 'en-silla': 'En silla', cobrada: 'Cobrada', 'no-llego': 'No llegó' };
  const ROW = 46; // px por media hora: cabe nombre y hora en una cita de 30 min
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Instrument+Serif:ital@0;1&family=Instrument+Sans:wght@400;500;600;700&display=swap" />
</svelte:head>
<svelte:window onkeydown={(e) => { if (e.key === 'Escape') { if (checkout) checkout = false; else if (draft) draft = null; else openId = null; } }} />

<div class="sal">
  <header class="top">
    <button type="button" class="icon" onclick={onBack} aria-label="Volver a plantillas"><ArrowLeft size={19} /></button>
    <span class="logo">Estudio <em>Ámbar</em></span>
    <nav aria-label="Secciones">
      <button type="button" class:on={tab === 'agenda'} onclick={() => (tab = 'agenda')}><CalendarDays size={17} /> Agenda</button>
      <button type="button" class:on={tab === 'clientes'} onclick={() => (tab = 'clientes')}><Users size={17} /> Clientes</button>
      <button type="button" class:on={tab === 'comisiones'} onclick={() => (tab = 'comisiones')}><Wallet size={17} /> Comisiones</button>
    </nav>
  </header>

  {#if tab === 'agenda'}
    <div class="ag-bar">
      <div class="days">
        <button type="button" class="icon" onclick={() => shift(-1)} aria-label="Día anterior"><ChevronLeft size={18} /></button>
        <h1>{day.toLocaleDateString('es-MX', { weekday: 'long', day: 'numeric', month: 'long' })}</h1>
        <button type="button" class="icon" onclick={() => shift(1)} aria-label="Día siguiente"><ChevronRight size={18} /></button>
        {#if !isToday}<button type="button" class="pill" onclick={() => (day = new Date(today))}>Hoy</button>{/if}
      </div>
      <div class="ag-stats">
        <span><b>{dayAppts.filter((a) => a.status !== 'no-llego').length}</b> citas</span>
        <span><b>{occupancy}%</b> ocupación</span>
        {#if isToday}<span><b>{m(dayTotal)}</b> cobrado</span>{/if}
      </div>
    </div>
    <div class="cal-wrap">
      <div class="cal" style="--rows:{slots.length}; --row:{ROW}px; --cols:{staff.length}">
        <div class="corner"></div>
        {#each staff as s (s.id)}
          <div class="col-h" style="--c:{s.color}"><span class="av">{s.name[0]}</span><span><strong>{s.name}</strong><small>{s.role}</small></span></div>
        {/each}
        <div class="times">
          {#each slots as t (t)}<span class:hour={t % 60 === 0}>{t % 60 === 0 ? fmt(t) : ''}</span>{/each}
        </div>
        {#each staff as s, ci (s.id)}
          <div class="col" style="grid-column:{ci + 2}">
            {#each slots as t (t)}
              <button type="button" class="slot" class:hour={t % 60 === 0} onclick={() => newAt(s.id, t)} aria-label="Nueva cita con {s.name} a las {fmt(t)}"></button>
            {/each}
            {#each dayAppts.filter((a) => a.staff === s.id) as a (a.id)}
              <button type="button" class="appt {a.status}" style="--c:{s.color}; top:{((a.start - OPEN) / SLOT) * ROW}px; height:{(duration(a) / SLOT) * ROW - 3}px"
                onclick={() => { openId = a.id; checkout = false; }} aria-label="{client(a.client).name}, {fmt(a.start)}, {statusName[a.status]}">
                <strong>{client(a.client).name}</strong>
                <span>{fmt(a.start)}–{fmt(a.start + duration(a))} · {a.services.map((id) => svc(id).name).join(', ')}</span>
                {#if a.status !== 'confirmada'}<em>{statusName[a.status]}</em>{/if}
              </button>
            {/each}
            {#if isToday && nowMin > OPEN && nowMin < CLOSE}<i class="now" style="top:{((nowMin - OPEN) / SLOT) * ROW}px"></i>{/if}
          </div>
        {/each}
      </div>
    </div>

  {:else if tab === 'clientes'}
    <main class="page cli">
      <section>
        <div class="ph"><h1>Clientes</h1><label class="search"><Search size={16} aria-hidden="true" /><span class="sr-only">Buscar cliente</span><input bind:value={cq} placeholder="Nombre o teléfono" /></label></div>
        <ul class="c-list">
          {#each cShown as c (c.id)}
            {@const nx = nextOf(c.id)}
            <li><button type="button" class:on={openClient === c.id} onclick={() => (openClient = c.id)}>
              <span class="av sm">{c.name.split(' ').map((w) => w[0]).slice(0, 2).join('')}</span>
              <span><strong>{c.name}</strong><small>{c.visits.length} visitas{nx ? ` · próxima ${fmt(nx.start)}${nx.day === T ? ' hoy' : ''}` : ''}</small></span>
              {#if c.notes.toLowerCase().includes('alergia')}<AlertTriangle size={16} class="warn-i" aria-label="Tiene alergias" />{/if}
            </button></li>
          {/each}
        </ul>
      </section>
      <section class="c-card">
        {#if cOpen}
          <h2>{cOpen.name}</h2>
          <a class="tel" href="tel:{cOpen.phone.replace(/\s/g, '')}"><Phone size={14} /> {cOpen.phone || 'Sin teléfono'}</a>
          <div class="c-kpis">
            <div><span>Visitas</span><strong>{cOpen.visits.length}</strong></div>
            <div><span>Gasto total</span><strong>{m(cOpen.visits.reduce((s, v) => s + v.cents, 0))}</strong></div>
            <div><span>Ticket promedio</span><strong>{m(cOpen.visits.length ? Math.round(cOpen.visits.reduce((s, v) => s + v.cents, 0) / cOpen.visits.length) : 0)}</strong></div>
          </div>
          <label class="fld">Notas<textarea bind:value={cOpen.notes} rows="2" placeholder="Preferencias, alergias, ocasiones…"></textarea></label>
          <label class="fld">Fórmula de color<input bind:value={cOpen.formula} placeholder="Tono, volumen y tiempo" /></label>
          <h3>Historial</h3>
          <ul class="hist">
            {#each cOpen.visits as v, i (i)}<li><span>{v.date}</span><span>{v.what}</span><span class="num">{m(v.cents)}</span></li>{:else}<li class="muted">Primera visita pendiente.</li>{/each}
          </ul>
        {:else}
          <p class="muted">Elige un cliente para ver su ficha.</p>
        {/if}
      </section>
    </main>

  {:else}
    <main class="page">
      <div class="ph"><h1>Comisiones de hoy</h1><p class="muted">Servicios al {staff.map((s) => `${s.svcPct}%`).filter((v, i, a) => a.indexOf(v) === i).join(' / ')} según estilista · productos al {productPct}% · propinas íntegras</p></div>
      <div class="com-grid">
        {#each perStaff as s (s.id)}
          <article class="com" style="--c:{s.color}">
            <header><span class="av">{s.name[0]}</span><div><strong>{s.name}</strong><small>{s.role} · {s.svcPct}%</small></div></header>
            <dl>
              <div><dt>Servicios cobrados</dt><dd class="num">{s.count}</dd></div>
              <div><dt>Venta de servicios</dt><dd class="num">{m(s.sv)}</dd></div>
              <div><dt>Venta de productos</dt><dd class="num">{m(s.pr)}</dd></div>
              <div><dt>Propinas</dt><dd class="num">{m(s.tp)}</dd></div>
            </dl>
            <div class="com-t"><span>A pagar</span><strong class="num">{m(s.com + s.tp)}</strong></div>
            {#if s.pending}<p class="muted sm">{s.pending} {s.pending === 1 ? 'cita pendiente' : 'citas pendientes'} hoy</p>{/if}
          </article>
        {/each}
      </div>
      <section class="c-card log">
        <h2>Cobros del día</h2>
        <table>
          <thead><tr><th>Hora</th><th>Cliente</th><th>Estilista</th><th>Pago</th><th class="r">Propina</th><th class="r">Total</th></tr></thead>
          <tbody>
            {#each allSales as s (s.apptId)}
              {@const a = appts.find((x) => x.id === s.apptId)!}
              <tr><td class="num">{s.at}</td><td>{client(a.client).name}</td><td>{who(s.staff).name}</td><td>{s.method}</td><td class="r num">{m(s.tip)}</td><td class="r num">{m(s.total)}</td></tr>
            {/each}
          </tbody>
        </table>
      </section>
    </main>
  {/if}

  {#if open && !checkout}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) openId = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="ap-t">
        <div class="dlg-h">
          <div><span class="tag {open.status}">{statusName[open.status]}</span><h2 id="ap-t">{client(open.client).name}</h2></div>
          <button type="button" class="icon" onclick={() => (openId = null)} aria-label="Cerrar"><X size={18} /></button>
        </div>
        <p class="meta"><Clock size={15} /> {fmt(open.start)}–{fmt(open.start + duration(open))} con {who(open.staff).name}</p>
        <ul class="svc-l">{#each open.services as id (id)}<li><span>{svc(id).name}<small>{svc(id).min} min</small></span><span class="num">{m(svc(id).price)}</span></li>{/each}</ul>
        {#if client(open.client).notes}<p class="note" class:alert={client(open.client).notes.toLowerCase().includes('alergia')}>{client(open.client).notes}</p>{/if}
        {#if client(open.client).formula}<p class="note"><b>Fórmula:</b> {client(open.client).formula}</p>{/if}
        {#if open.note}<p class="note"><b>Para esta cita:</b> {open.note}</p>{/if}
        <div class="acts">
          {#if open.status === 'confirmada'}
            <button type="button" class="btn ghost" onclick={() => (open.status = 'no-llego')}><UserX size={16} /> No llegó</button>
            <button type="button" class="btn ghost" onclick={() => { appts = appts.filter((a) => a.id !== open.id); openId = null; flash('Cita cancelada; el horario quedó libre.'); }}>Cancelar cita</button>
            <button type="button" class="btn" onclick={() => (open.status = 'en-silla')}><UserCheck size={16} /> Llegó</button>
          {:else if open.status === 'en-silla'}
            <button type="button" class="btn" onclick={startCheckout}><Receipt size={16} /> Cobrar {m(svcCents(open))}</button>
          {:else if open.status === 'no-llego'}
            <button type="button" class="btn ghost" onclick={() => (open.status = 'confirmada')}>Deshacer</button>
          {:else}
            <p class="muted">Cita cobrada.</p>
          {/if}
        </div>
      </div>
    </div>
  {/if}

  {#if open && checkout}
    <div class="scrim" role="presentation">
      <div class="dlg wide" role="dialog" aria-modal="true" aria-labelledby="co-t">
        <div class="dlg-h"><h2 id="co-t">Cobrar a {client(open.client).name}</h2><button type="button" class="icon" onclick={() => (checkout = false)} aria-label="Cerrar"><X size={18} /></button></div>
        <div class="co">
          <div>
            <h3>Servicios</h3>
            <ul class="svc-l">{#each open.services as id (id)}<li><span>{svc(id).name}<small>{who(open.staff).name}</small></span><span class="num">{m(svc(id).price)}</span></li>{/each}</ul>
            <h3>Productos para casa</h3>
            <ul class="prod">
              {#each retail as r (r.id)}
                <li>
                  <span>{r.name}<small class="num">{m(r.price)}</small></span>
                  <span class="step">
                    <button type="button" onclick={() => (coProducts[r.id] = Math.max(0, (coProducts[r.id] ?? 0) - 1))} disabled={!coProducts[r.id]} aria-label="Quitar {r.name}"><Minus size={14} /></button>
                    <b class="num">{coProducts[r.id] ?? 0}</b>
                    <button type="button" onclick={() => (coProducts[r.id] = (coProducts[r.id] ?? 0) + 1)} aria-label="Agregar {r.name}"><Plus size={14} /></button>
                  </span>
                </li>
              {/each}
            </ul>
          </div>
          <div class="co-sum">
            <p class="lbl">Descuento</p>
            <div class="chips">{#each [0, 10, 15, 20] as p (p)}<button type="button" class:on={coDisc === p} aria-pressed={coDisc === p} onclick={() => (coDisc = p)}>{p ? `${p}%` : 'Ninguno'}</button>{/each}</div>
            <p class="lbl">Propina para {who(open.staff).name}</p>
            <div class="chips">{#each [0, 10, 15, 20] as p (p)}<button type="button" class:on={coTip === p} aria-pressed={coTip === p} onclick={() => (coTip = p)}>{p ? `${p}%` : 'Sin propina'}</button>{/each}</div>
            <p class="lbl">Forma de pago</p>
            <div class="chips">
              <button type="button" class:on={coMethod === 'Tarjeta'} aria-pressed={coMethod === 'Tarjeta'} onclick={() => (coMethod = 'Tarjeta')}><CreditCard size={15} /> Tarjeta</button>
              <button type="button" class:on={coMethod === 'Efectivo'} aria-pressed={coMethod === 'Efectivo'} onclick={() => (coMethod = 'Efectivo')}><Banknote size={15} /> Efectivo</button>
            </div>
            <dl class="tot">
              <div><dt>Subtotal sin IVA</dt><dd class="num">{m(coTotals.base)}</dd></div>
              <div><dt>IVA 16%</dt><dd class="num">{m(coTotals.iva)}</dd></div>
              {#if coTotals.discount}<div><dt>Descuento</dt><dd class="num">−{m(coTotals.discount)}</dd></div>{/if}
              <div><dt>Propina</dt><dd class="num">{m(coTipCents)}</dd></div>
              <div class="big"><dt>Total</dt><dd class="num">{m(coTotals.total + coTipCents)}</dd></div>
            </dl>
            <button type="button" class="btn full" onclick={pay}><Check size={17} /> Cobrar {m(coTotals.total + coTipCents)}</button>
          </div>
        </div>
      </div>
    </div>
  {/if}

  {#if draft}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) draft = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="nw-t">
        <div class="dlg-h"><h2 id="nw-t">Nueva cita</h2><button type="button" class="icon" onclick={() => (draft = null)} aria-label="Cerrar"><X size={18} /></button></div>
        <div class="row2">
          <label class="fld">Estilista<select bind:value={draft.staff}>{#each staff as s (s.id)}<option value={s.id}>{s.name}</option>{/each}</select></label>
          <label class="fld">Hora<select bind:value={draft.start}>{#each slots as t (t)}<option value={t}>{fmt(t)}</option>{/each}</select></label>
        </div>
        <p class="lbl">Servicios</p>
        <div class="chips">
          {#each services.filter((x) => x.staff.includes(draft!.staff)) as x (x.id)}
            <button type="button" class:on={draft.services.includes(x.id)} aria-pressed={draft.services.includes(x.id)}
              onclick={() => (draft!.services = draft!.services.includes(x.id) ? draft!.services.filter((v) => v !== x.id) : [...draft!.services, x.id])}>{x.name} <small>{x.min}′</small></button>
          {/each}
        </div>
        {#if draftLen}<p class="meta"><Sparkles size={15} /> {fmt(draft.start)}–{fmt(draft.start + draftLen)} · {m(draft.services.reduce((s, id) => s + svc(id).price, 0))}</p>{/if}
        {#if draftClash}<p class="err" role="alert">{who(draft.staff).name} tiene a {client(draftClash.client).name} de {fmt(draftClash.start)} a {fmt(draftClash.start + duration(draftClash))}. Elige otra hora u otra estilista.</p>{/if}
        {#if draftLate}<p class="err" role="alert">Termina después del cierre ({fmt(CLOSE)}).</p>{/if}
        <p class="lbl">Cliente</p>
        {#if draft.client}
          <div class="picked"><span><strong>{client(draft.client).name}</strong><small>{client(draft.client).phone}</small></span><button type="button" class="pill" onclick={() => (draft!.client = '')}>Cambiar</button></div>
        {:else}
          <label class="search full"><Search size={16} aria-hidden="true" /><span class="sr-only">Buscar cliente</span><input bind:value={clientQ} placeholder="Buscar por nombre o teléfono" /></label>
          {#if clientMatches.length}
            <ul class="matches">{#each clientMatches as c (c.id)}<li><button type="button" onclick={() => (draft!.client = c.id)}><strong>{c.name}</strong><small>{c.phone}</small></button></li>{/each}</ul>
          {:else}
            <div class="row2 mt">
              <label class="fld">Cliente nuevo<input bind:value={draft.newName} placeholder="Nombre" /></label>
              <label class="fld">WhatsApp<input bind:value={draft.newPhone} inputmode="tel" placeholder="55 0000 0000" /></label>
            </div>
          {/if}
        {/if}
        <label class="fld mt">Nota<input bind:value={draft.note} maxlength="80" placeholder="Opcional" /></label>
        <button type="button" class="btn full" onclick={saveDraft} disabled={!draft.services.length || !!draftClash || draftLate || (!draft.client && !draft.newName.trim())}>Agendar</button>
      </div>
    </div>
  {/if}

  {#if toast}<div class="toast" role="status">{toast}</div>{/if}
</div>

<style>
  .sal {
    --bg: #f7f1ea; --panel: #fffbf6; --ink: #2a1f24; --ink-2: #7a6a70; --line: #eadfd4; --accent: #6b2d4f; --soft: #f1e4e8; --r: 14px;
    --serif: 'Instrument Serif', Georgia, serif; --sans: 'Instrument Sans', system-ui, sans-serif;
    position: fixed; inset: 0; display: flex; flex-direction: column; background: var(--bg); color: var(--ink); font: 400 15px/1.45 var(--sans); overflow: hidden;
  }
  .sal :global(*) { box-sizing: border-box; }
  .num { font-variant-numeric: tabular-nums; }
  .muted { color: var(--ink-2); }
  .r { text-align: right !important; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }
  button { font: inherit; color: inherit; cursor: pointer; }
  button:disabled { opacity: 0.45; cursor: not-allowed; }
  input, select, textarea { font: inherit; color: inherit; }
  button:focus-visible, input:focus-visible, select:focus-visible, textarea:focus-visible, a:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

  .top { flex: none; display: flex; align-items: center; gap: 14px; height: 64px; padding: 0 20px; border-bottom: 1px solid var(--line); background: var(--panel); }
  .logo { font: 400 28px/1 var(--serif); letter-spacing: -0.01em; }
  .logo em { color: var(--accent); }
  .top nav { display: flex; gap: 4px; margin-left: auto; }
  .top nav button { display: flex; align-items: center; gap: 7px; height: 40px; padding: 0 14px; border: 0; border-radius: 99px; background: transparent; color: var(--ink-2); font-weight: 500; }
  .top nav button:hover { background: var(--soft); color: var(--ink); }
  .top nav button.on { background: var(--accent); color: #fff; }
  .icon { width: 40px; height: 40px; flex: none; display: grid; place-items: center; border: 0; border-radius: 50%; background: transparent; color: var(--ink-2); }
  .icon:hover { background: var(--soft); color: var(--ink); }
  .pill { height: 32px; padding: 0 14px; border: 1px solid var(--line); border-radius: 99px; background: var(--panel); font-size: 13.5px; font-weight: 500; }

  .ag-bar { flex: none; display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 10px; padding: 14px 20px; }
  .days { display: flex; align-items: center; gap: 6px; }
  .days h1 { margin: 0 6px; font: 400 30px/1 var(--serif); text-transform: capitalize; }
  .ag-stats { display: flex; gap: 18px; color: var(--ink-2); font-size: 14px; }
  .ag-stats b { color: var(--ink); font-weight: 600; }
  .cal-wrap { flex: 1; overflow: auto; padding: 0 20px 24px; }
  .cal { display: grid; grid-template-columns: 56px repeat(var(--cols), minmax(170px, 1fr)); grid-template-rows: auto calc(var(--rows) * var(--row)); min-width: 760px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); }
  .corner { border-bottom: 1px solid var(--line); }
  .col-h { position: sticky; top: 0; z-index: 3; display: flex; align-items: center; gap: 10px; padding: 12px; border-bottom: 1px solid var(--line); border-left: 1px solid var(--line); background: var(--panel); border-radius: 0 var(--r) 0 0; }
  .col-h strong { display: block; font-size: 14.5px; }
  .col-h small { color: var(--ink-2); font-size: 12.5px; }
  .av { width: 34px; height: 34px; flex: none; display: grid; place-items: center; border-radius: 50%; background: var(--c, var(--accent)); color: #fff; font-weight: 600; }
  .av.sm { width: 38px; height: 38px; background: var(--soft); color: var(--accent); font-size: 13px; }
  .times { grid-row: 2; display: grid; grid-template-rows: repeat(var(--rows), var(--row)); }
  .times span { padding: 0 8px; font-size: 12px; color: var(--ink-2); transform: translateY(-8px); text-align: right; }
  .col { position: relative; grid-row: 2; display: grid; grid-template-rows: repeat(var(--rows), var(--row)); border-left: 1px solid var(--line); }
  .slot { border: 0; border-top: 1px dashed #f0e7de; background: transparent; }
  .slot.hour { border-top: 1px solid var(--line); }
  .slot:hover { background: var(--soft); }
  .slot:hover::after { content: '+'; color: var(--accent); font-weight: 600; }
  .appt { position: absolute; left: 4px; right: 4px; z-index: 1; display: flex; flex-direction: column; gap: 1px; overflow: hidden; padding: 6px 9px; border: 0; border-left: 4px solid var(--c); border-radius: 8px; background: color-mix(in srgb, var(--c) 14%, #fff); text-align: left; font-size: 12.5px; transition: transform 120ms, box-shadow 120ms; }
  .appt:hover { transform: translateY(-1px); box-shadow: 0 6px 16px #2a1f2422; z-index: 2; }
  .appt strong { font-size: 13.5px; }
  .appt span { color: var(--ink-2); }
  .appt em { font-style: normal; font-weight: 600; font-size: 11.5px; color: var(--c); }
  .appt.en-silla { background: var(--c); color: #fff; }
  .appt.en-silla span, .appt.en-silla em { color: #ffffffd0; }
  .appt.cobrada { background: repeating-linear-gradient(135deg, #f4efe9, #f4efe9 6px, #efe8e0 6px, #efe8e0 12px); border-left-color: #c9bcb0; }
  .appt.cobrada em { color: var(--ink-2); }
  .appt.no-llego { opacity: 0.55; background: #f7ebeb; border-left-color: #c46b6b; }
  .appt.no-llego strong { text-decoration: line-through; }
  .now { position: absolute; left: 0; right: 0; z-index: 2; height: 2px; background: #d6453d; pointer-events: none; }
  .now::before { content: ''; position: absolute; left: -5px; top: -4px; width: 10px; height: 10px; border-radius: 50%; background: #d6453d; }

  .page { flex: 1; overflow-y: auto; padding: 22px 24px 40px; }
  .ph { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 12px; margin-bottom: 16px; }
  .ph h1 { margin: 0; font: 400 34px/1 var(--serif); }
  .ph p { margin: 0; flex-basis: 100%; }
  .search { display: flex; align-items: center; gap: 8px; height: 42px; padding: 0 14px; border: 1px solid var(--line); border-radius: 99px; background: var(--panel); color: var(--ink-2); }
  .search input { border: 0; outline: none; background: transparent; color: var(--ink); width: 200px; }
  .search.full { width: 100%; }
  .search.full input { flex: 1; width: auto; }
  .cli { display: grid; grid-template-columns: 1fr 1.2fr; gap: 18px; align-items: start; }
  .c-list { margin: 0; padding: 0; list-style: none; display: grid; gap: 6px; }
  .c-list button { width: 100%; display: flex; align-items: center; gap: 12px; padding: 10px 12px; border: 1px solid transparent; border-radius: var(--r); background: var(--panel); text-align: left; }
  .c-list button:hover { border-color: var(--line); }
  .c-list button.on { border-color: var(--accent); }
  .c-list button > span:nth-child(2) { flex: 1; display: flex; flex-direction: column; }
  .c-list small { color: var(--ink-2); font-size: 13px; }
  .c-list :global(.warn-i) { color: #c46b6b; }
  .c-card { padding: 20px 22px; border: 1px solid var(--line); border-radius: var(--r); background: var(--panel); }
  .c-card h2 { margin: 0; font: 400 30px/1.1 var(--serif); }
  .c-card h3 { margin: 18px 0 6px; font-size: 13px; text-transform: uppercase; letter-spacing: 0.08em; color: var(--ink-2); }
  .tel { display: inline-flex; align-items: center; gap: 6px; margin-top: 4px; color: var(--accent); text-decoration: none; font-size: 14px; }
  .c-kpis { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; margin: 16px 0; }
  .c-kpis div { padding: 10px 12px; border-radius: 10px; background: var(--bg); display: flex; flex-direction: column; }
  .c-kpis span { font-size: 12.5px; color: var(--ink-2); }
  .c-kpis strong { font-size: 17px; font-variant-numeric: tabular-nums; }
  .fld { display: grid; gap: 4px; margin-top: 10px; font-size: 13px; color: var(--ink-2); }
  .fld input, .fld select, .fld textarea { width: 100%; min-height: 42px; padding: 8px 12px; border: 1px solid var(--line); border-radius: 10px; background: #fff; color: var(--ink); resize: vertical; }
  .hist { margin: 0; padding: 0; list-style: none; }
  .hist li { display: grid; grid-template-columns: 60px 1fr auto; gap: 10px; padding: 8px 0; border-bottom: 1px solid var(--line); font-size: 14px; }
  .hist li span:first-child { color: var(--ink-2); }

  .com-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; }
  .com { padding: 18px; border-radius: var(--r); background: var(--panel); border: 1px solid var(--line); border-top: 4px solid var(--c); }
  .com header { display: flex; align-items: center; gap: 10px; }
  .com header small { display: block; color: var(--ink-2); font-size: 12.5px; }
  .com dl { margin: 14px 0 0; }
  .com dl div { display: flex; justify-content: space-between; padding: 5px 0; font-size: 14px; }
  .com dt { color: var(--ink-2); }
  .com dd { margin: 0; }
  .com-t { display: flex; justify-content: space-between; align-items: baseline; margin-top: 10px; padding-top: 10px; border-top: 1px solid var(--line); }
  .com-t strong { font: 400 28px/1 var(--serif); }
  .sm { font-size: 13px; margin: 8px 0 0; }
  .log { margin-top: 16px; }
  .log h2 { font-size: 26px; margin-bottom: 8px; }
  .log table { width: 100%; border-collapse: collapse; }
  .log th { padding: 8px 6px; text-align: left; font-size: 12.5px; color: var(--ink-2); font-weight: 500; border-bottom: 1px solid var(--line); }
  .log td { padding: 10px 6px; border-bottom: 1px solid var(--line); font-size: 14px; }

  .scrim { position: fixed; inset: 0; z-index: 30; display: grid; place-items: center; padding: 16px; background: #2a1f2466; animation: fade 140ms; }
  @keyframes fade { from { opacity: 0; } }
  .dlg { width: min(100%, 480px); max-height: calc(100vh - 32px); overflow-y: auto; padding: 22px 24px; border-radius: 20px; background: var(--panel); box-shadow: 0 30px 70px #2a1f2440; }
  .dlg.wide { width: min(100%, 820px); }
  .dlg-h { display: flex; justify-content: space-between; align-items: flex-start; gap: 10px; }
  .dlg-h h2 { margin: 2px 0 0; font: 400 30px/1.1 var(--serif); }
  .tag { display: inline-block; padding: 2px 10px; border-radius: 99px; background: var(--soft); color: var(--accent); font-size: 12px; font-weight: 600; }
  .tag.en-silla { background: var(--accent); color: #fff; }
  .tag.cobrada { background: #e5efe6; color: #2f6b3d; }
  .tag.no-llego { background: #f7e2e2; color: #a23b3b; }
  .meta { display: flex; align-items: center; gap: 6px; margin: 10px 0; color: var(--ink-2); font-size: 14px; }
  .svc-l, .prod { margin: 0; padding: 0; list-style: none; }
  .svc-l li, .prod li { display: flex; justify-content: space-between; align-items: center; gap: 10px; padding: 9px 0; border-bottom: 1px solid var(--line); }
  .svc-l li > span:first-child, .prod li > span:first-child { display: flex; flex-direction: column; }
  .svc-l small, .prod small { font-size: 12.5px; color: var(--ink-2); }
  .note { margin: 10px 0 0; padding: 10px 12px; border-radius: 10px; background: var(--bg); font-size: 14px; }
  .note.alert { background: #f7e2e2; color: #8e2f2f; font-weight: 500; }
  .acts { display: flex; flex-wrap: wrap; justify-content: flex-end; gap: 8px; margin-top: 18px; }
  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 7px; min-height: 46px; padding: 0 18px; border: 0; border-radius: 99px; background: var(--accent); color: #fff; font-weight: 600; }
  .btn:hover:not(:disabled) { background: #57223f; }
  .btn.ghost { border: 1px solid var(--line); background: transparent; color: var(--ink); }
  .btn.full { width: 100%; margin-top: 18px; }
  .lbl { margin: 16px 0 8px; font-size: 12.5px; text-transform: uppercase; letter-spacing: 0.08em; color: var(--ink-2); font-weight: 600; }
  .chips { display: flex; flex-wrap: wrap; gap: 6px; }
  .chips button { display: inline-flex; align-items: center; gap: 5px; min-height: 40px; padding: 0 14px; border: 1px solid var(--line); border-radius: 99px; background: #fff; font-size: 14px; font-weight: 500; }
  .chips button.on { border-color: var(--accent); background: var(--accent); color: #fff; }
  .chips small { opacity: 0.7; }
  .err { margin: 10px 0 0; padding: 10px 12px; border-radius: 10px; background: #f7e2e2; color: #8e2f2f; font-size: 14px; }
  .row2 { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
  .mt { margin-top: 8px; }
  .picked { display: flex; justify-content: space-between; align-items: center; padding: 10px 12px; border-radius: 10px; background: var(--bg); }
  .picked span { display: flex; flex-direction: column; }
  .picked small { color: var(--ink-2); font-size: 13px; }
  .matches { margin: 6px 0 0; padding: 0; list-style: none; border: 1px solid var(--line); border-radius: 10px; overflow: hidden; }
  .matches button { width: 100%; display: flex; justify-content: space-between; padding: 10px 12px; border: 0; border-bottom: 1px solid var(--line); background: #fff; text-align: left; }
  .matches li:last-child button { border-bottom: 0; }
  .matches button:hover { background: var(--soft); }
  .matches small { color: var(--ink-2); }
  .co { display: grid; grid-template-columns: 1.1fr 1fr; gap: 24px; margin-top: 10px; }
  .co h3 { margin: 6px 0 4px; font-size: 13px; text-transform: uppercase; letter-spacing: 0.08em; color: var(--ink-2); }
  .co h3 + .svc-l { margin-bottom: 14px; }
  .step { display: inline-flex; align-items: center; gap: 8px; }
  .step button { width: 32px; height: 32px; display: grid; place-items: center; border: 1px solid var(--line); border-radius: 50%; background: #fff; }
  .step b { min-width: 16px; text-align: center; }
  .co-sum .lbl:first-child { margin-top: 6px; }
  .tot { margin: 16px 0 0; }
  .tot div { display: flex; justify-content: space-between; padding: 4px 0; font-size: 14px; }
  .tot dt { color: var(--ink-2); }
  .tot dd { margin: 0; }
  .tot .big { margin-top: 6px; padding-top: 10px; border-top: 1px solid var(--line); }
  .tot .big dt { color: var(--ink); font-weight: 600; }
  .tot .big dd { font: 400 30px/1 var(--serif); }

  .toast { position: fixed; left: 50%; bottom: 24px; transform: translateX(-50%); z-index: 50; max-width: min(92vw, 520px); padding: 12px 18px; border-radius: 14px; background: var(--ink); color: #fff; box-shadow: 0 12px 30px #2a1f2450; }

  @media (max-width: 1000px) { .com-grid { grid-template-columns: repeat(2, 1fr); } }
  @media (max-width: 760px) {
    .top { padding: 0 10px; gap: 6px; }
    .logo { font-size: 22px; }
    .top nav button { padding: 0 10px; font-size: 0; gap: 0; }
    .ag-bar { padding: 10px 12px; }
    .days h1 { font-size: 22px; }
    .cal-wrap { padding: 0 8px 16px; }
    .page { padding: 16px 14px 32px; }
    .cli, .co { grid-template-columns: 1fr; }
    .com-grid { grid-template-columns: 1fr; }
    .search input { width: 140px; }
    .log { overflow-x: auto; }
  }
  @media (prefers-reduced-motion: reduce) { .sal :global(*) { animation: none !important; transition: none !important; } }
</style>
