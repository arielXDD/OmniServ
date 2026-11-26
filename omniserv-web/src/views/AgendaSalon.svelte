<script lang="ts">
  import { ArrowLeft, X, Plus, Minus, Check, Search, Phone, MessageCircle, UserPlus, Banknote, CreditCard, AlertTriangle } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, appLook, isDarkPaper, type Look } from '../lib/studioLook';
  import { money } from '../lib/format';
  import { totals, tip, commission } from '../lib/posCalc';

  // Plantilla "Agenda y cobro de salón" como se usa en recepción: la línea del día por estilista, donde el
  // tiempo de pose del tinte queda libre para otra clienta; la fila de quienes llegan sin cita con el hueco
  // más cercano; la confirmación por WhatsApp; el cobro y las comisiones. Datos de ejemplo.
  let { onBack }: { onBack: () => void } = $props();
  const m = (c: number) => money(c / 100);

  const featureCatalog = [
    { id: 'pose', label: 'Tiempo de pose libre en la agenda' },
    { id: 'fila', label: 'Fila de quienes llegan sin cita' },
    { id: 'whatsapp', label: 'Confirmación por WhatsApp' },
    { id: 'comisiones', label: 'Comisiones del equipo' },
  ];
  const storageKey = 'omniserv.plantilla.agenda-salon';
  const defaultLook: Look = {
    font: 'newsreader', palette: 'custom', ink: '#231c27', paper: '#f4f2f6', accent: '#7b3b6d',
    radius: 14, mode: 'tablero', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: 'Estudio Ámbar', tagline: 'Color, corte y uñas', logo: '', cover: '',
    features: { pose: true, fila: true, whatsapp: true, comisiones: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }
  const L = $derived(appLook(look, look.theme === 'oscuro' || isDarkPaper(look.paper)));

  const staff = [
    { id: 'val', name: 'Valeria', role: 'Color', pct: 40 },
    { id: 'ren', name: 'Renata', role: 'Corte y peinado', pct: 40 },
    { id: 'isa', name: 'Isaac', role: 'Barbería', pct: 45 },
    { id: 'mar', name: 'Mariel', role: 'Uñas y pestañas', pct: 35 },
  ];
  const who = (id: string) => staff.find((s) => s.id === id)!;
  const PRODUCT_PCT = 10;

  type Phase = { kind: 'work' | 'pose'; min: number };
  type Service = { id: string; name: string; price: number; phases: Phase[]; staff: string[] };
  const W = (min: number): Phase => ({ kind: 'work', min });
  const P = (min: number): Phase => ({ kind: 'pose', min });
  const services: Service[] = [
    { id: 'corte-d', name: 'Corte de dama', price: 45000, phases: [W(60)], staff: ['ren', 'val'] },
    { id: 'corte-c', name: 'Corte de caballero', price: 25000, phases: [W(30)], staff: ['isa', 'ren'] },
    { id: 'barba', name: 'Arreglo de barba', price: 18000, phases: [W(30)], staff: ['isa'] },
    { id: 'tinte', name: 'Tinte de raíz', price: 85000, phases: [W(30), P(40), W(20)], staff: ['val'] },
    { id: 'mechas', name: 'Mechas balayage', price: 260000, phases: [W(75), P(45), W(40)], staff: ['val'] },
    { id: 'peinado', name: 'Peinado de evento', price: 65000, phases: [W(60)], staff: ['ren', 'val'] },
    { id: 'keratina', name: 'Keratina', price: 180000, phases: [W(40), P(30), W(50)], staff: ['ren', 'val'] },
    { id: 'gel', name: 'Uñas en gel', price: 42000, phases: [W(90)], staff: ['mar'] },
    { id: 'pedi', name: 'Pedicure spa', price: 38000, phases: [W(60)], staff: ['mar'] },
    { id: 'pest', name: 'Lifting de pestañas', price: 55000, phases: [W(20), P(25), W(15)], staff: ['mar'] },
  ];
  const svc = (id: string) => services.find((s) => s.id === id)!;
  const retail = [
    { id: 'sh', name: 'Shampoo sin sulfatos', price: 34000 },
    { id: 'mk', name: 'Mascarilla reparadora', price: 42000 },
    { id: 'ac', name: 'Aceite de argán', price: 29000 },
    { id: 'cr', name: 'Cera mate', price: 21000 },
  ];

  type Client = { id: string; name: string; phone: string; notes: string; formula: string; visits: { date: string; what: string; cents: number }[] };
  let clients = $state<Client[]>([
    { id: 'k1', name: 'Fernanda Olvera', phone: '55 1834 2290', notes: 'Café sin azúcar.', formula: 'Raíz 6.1 con 20 vol, 35 min', visits: [{ date: '28 oct', what: 'Tinte de raíz', cents: 85000 }, { date: '16 sep', what: 'Tinte de raíz, corte', cents: 130000 }] },
    { id: 'k2', name: 'Diego Castañeda', phone: '55 2201 7781', notes: '', formula: '', visits: [{ date: '04 nov', what: 'Corte y barba', cents: 43000 }] },
    { id: 'k3', name: 'Lucía Paredes', phone: '55 4419 0032', notes: 'Alergia a la acetona: removedor sin acetona.', formula: '', visits: [{ date: '30 oct', what: 'Uñas en gel', cents: 42000 }] },
    { id: 'k4', name: 'Sofía Bermúdez', phone: '55 7730 1458', notes: 'Se casa el sábado 30; hoy es la prueba de peinado.', formula: '', visits: [] },
    { id: 'k5', name: 'Carmen Ríos', phone: '55 9012 3366', notes: '', formula: 'Balayage 9.1, matiz 10.21', visits: [{ date: '12 ago', what: 'Mechas balayage', cents: 260000 }] },
    { id: 'k6', name: 'Andrés Quiroga', phone: '55 6655 8812', notes: '', formula: '', visits: [{ date: '11 nov', what: 'Corte de caballero', cents: 25000 }] },
    { id: 'k7', name: 'Paola Huerta', phone: '55 3188 4407', notes: 'Viene con su hija.', formula: '', visits: [] },
    { id: 'k8', name: 'Mónica Treviño', phone: '55 8120 4471', notes: '', formula: 'Raíz 5.0 con 20 vol', visits: [{ date: '02 nov', what: 'Tinte de raíz', cents: 85000 }] },
  ]);
  const client = (id: string) => clients.find((c) => c.id === id)!;

  type Status = 'agendada' | 'llego' | 'en-silla' | 'cobrada' | 'no-llego';
  type Wa = 'confirmo' | 'sin-respuesta' | 'recordado';
  type Appt = { id: number; day: number; staff: string; start: number; services: string[]; client: string; status: Status; wa: Wa; note: string };
  const hm = (h: number, mm = 0) => h * 60 + mm;
  let seq = 1;
  const A = (day: number, s: string, start: number, sv: string[], c: string, status: Status = 'agendada', wa: Wa = 'confirmo', note = ''): Appt => ({ id: seq++, day, staff: s, start, services: sv, client: c, status, wa, note });
  let appts = $state<Appt[]>([
    A(0, 'val', hm(9, 30), ['tinte'], 'k1', 'cobrada'),
    A(0, 'val', hm(11), ['mechas'], 'k5', 'en-silla', 'confirmo', 'Quiere el tono más frío que la vez pasada'),
    A(0, 'val', hm(12, 30), ['tinte'], 'k8', 'en-silla', 'confirmo', 'Entra en la pose de Carmen'),
    A(0, 'val', hm(16), ['peinado'], 'k4', 'agendada', 'sin-respuesta', 'Prueba de peinado para boda'),
    A(0, 'ren', hm(10), ['corte-d'], 'k7', 'no-llego'),
    A(0, 'ren', hm(11, 30), ['keratina'], 'k4', 'en-silla'),
    A(0, 'ren', hm(17), ['corte-d'], 'k3', 'agendada', 'sin-respuesta'),
    A(0, 'isa', hm(9), ['corte-c', 'barba'], 'k2', 'cobrada'),
    A(0, 'isa', hm(12, 30), ['corte-c'], 'k6', 'llego'),
    A(0, 'isa', hm(15, 30), ['barba'], 'k2'),
    A(0, 'mar', hm(10), ['gel'], 'k3', 'cobrada'),
    A(0, 'mar', hm(12), ['pest'], 'k1', 'en-silla'),
    A(0, 'mar', hm(18), ['pedi'], 'k5', 'agendada', 'sin-respuesta'),
    A(1, 'val', hm(10), ['tinte'], 'k5'),
    A(1, 'isa', hm(11), ['corte-c'], 'k6', 'agendada', 'sin-respuesta'),
  ]);
  const OPEN = hm(9), CLOSE = hm(20), SPAN = CLOSE - OPEN;
  const NOW = hm(12, 40); // hora fija de la demostración, para que la agenda siempre tenga sentido
  const fmt = (t: number) => `${Math.floor(t / 60)}:${String(t % 60).padStart(2, '0')}`;
  const pct = (t: number) => ((t - OPEN) / SPAN) * 100;

  const phasesOf = (sv: string[]) => sv.flatMap((id) => svc(id).phases.map((p) => (on('pose') ? p : W(p.min))));
  const duration = (sv: string[]) => phasesOf(sv).reduce((s, p) => s + p.min, 0);
  const segments = (a: { start: number; services: string[] }) => { let t = a.start; return phasesOf(a.services).map((p) => { const s = { ...p, from: t, to: t + p.min }; t += p.min; return s; }); };
  const price = (sv: string[]) => sv.reduce((s, id) => s + svc(id).price, 0);
  const overlaps = (a: Appt, b: Appt) => a.start < b.start + duration(b.services) && b.start < a.start + duration(a.services);

  let day = $state(0);
  const dayLabel = (d: number) => { const x = new Date(); x.setDate(x.getDate() + d); return x.toLocaleDateString('es-MX', { weekday: 'long', day: 'numeric', month: 'long' }); };
  const dayAppts = $derived(appts.filter((a) => a.day === day));
  // Choque: solo el tiempo de trabajo ocupa a la estilista; la pose la deja libre.
  function clash(staffId: string, start: number, sv: string[], ignore?: number, d = day) {
    const mine = segments({ start, services: sv }).filter((s) => s.kind === 'work');
    return appts.find((a) => a.day === d && a.id !== ignore && a.staff === staffId && a.status !== 'no-llego' &&
      segments(a).some((s) => s.kind === 'work' && mine.some((x) => x.from < s.to && s.from < x.to)));
  }
  function firstGap(sv: string[], from: number) {
    let best: { staff: string; start: number } | null = null;
    for (const s of staff) {
      if (!sv.every((id) => svc(id).staff.includes(s.id))) continue;
      for (let t = Math.ceil(from / 15) * 15; t + duration(sv) <= CLOSE; t += 15) {
        if (!clash(s.id, t, sv, undefined, 0)) { if (!best || t < best.start) best = { staff: s.id, start: t }; break; }
      }
    }
    return best;
  }

  let toast = $state('');
  function flash(t: string) { toast = t; setTimeout(() => { if (toast === t) toast = ''; }, 3000); }

  // ——— Fila de espera ———
  type Walk = { id: number; name: string; services: string[]; since: number };
  let queue = $state<Walk[]>([
    { id: 1, name: 'Rodrigo', services: ['corte-c'], since: hm(12, 25) },
    { id: 2, name: 'Alejandra', services: ['corte-d'], since: hm(12, 32) },
  ]);
  let walkName = $state('');
  let walkSvc = $state('corte-c');
  function addWalk() { if (!walkName.trim()) return; queue.push({ id: seq++, name: walkName.trim(), services: [walkSvc], since: NOW }); walkName = ''; }
  function seatWalk(w: Walk) {
    const g = firstGap(w.services, NOW);
    if (!g) { flash(`Hoy ya no hay lugar para ${svc(w.services[0]).name.toLowerCase()}.`); return; }
    const cid = `k${clients.length + 1}`;
    clients.push({ id: cid, name: w.name, phone: '', notes: 'Llegó sin cita', formula: '', visits: [] });
    appts.push({ id: seq++, day: 0, staff: g.staff, start: g.start, services: [...w.services], client: cid, status: g.start <= NOW + 5 ? 'llego' : 'agendada', wa: 'confirmo', note: 'Sin cita' });
    queue = queue.filter((x) => x.id !== w.id);
    flash(`${w.name} pasa con ${who(g.staff).name} a las ${fmt(g.start)}.`);
  }

  // ——— Nueva cita ———
  let draft = $state<null | { staff: string; start: number; services: string[]; client: string; newName: string; newPhone: string }>(null);
  let clientQ = $state('');
  function newAt(staffId: string, e: MouseEvent) {
    const r = (e.currentTarget as HTMLElement).getBoundingClientRect();
    const t = Math.round((OPEN + ((e.clientX - r.left) / r.width) * SPAN) / 15) * 15;
    draft = { staff: staffId, start: Math.min(Math.max(t, OPEN), CLOSE - 30), services: [], client: '', newName: '', newPhone: '' };
    clientQ = '';
  }
  const dClash = $derived(draft && draft.services.length ? clash(draft.staff, draft.start, draft.services) : undefined);
  const dLate = $derived(draft ? draft.start + duration(draft.services) > CLOSE : false);
  const matches = $derived(clientQ.trim() ? clients.filter((c) => `${c.name} ${c.phone}`.toLowerCase().includes(clientQ.trim().toLowerCase())).slice(0, 4) : []);
  const startOptions = Array.from({ length: SPAN / 15 }, (_, i) => OPEN + i * 15);
  function saveDraft() {
    const d = draft!;
    if (!d.services.length || dClash || dLate) return;
    let cid = d.client;
    if (!cid) { if (!d.newName.trim()) return; cid = `k${clients.length + 1}`; clients.push({ id: cid, name: d.newName.trim(), phone: d.newPhone.trim(), notes: '', formula: '', visits: [] }); }
    appts.push({ id: seq++, day, staff: d.staff, start: d.start, services: [...d.services], client: cid, status: 'agendada', wa: 'sin-respuesta', note: '' });
    flash(on('whatsapp') ? `Agendada. ${client(cid).name} recibe la confirmación por WhatsApp.` : 'Cita agendada.');
    draft = null;
  }

  // ——— Detalle y cobro ———
  let openId = $state<number | null>(null);
  const open = $derived(appts.find((a) => a.id === openId) ?? null);
  let paying = $state(false);
  let prods = $state<Record<string, number>>({});
  let tipPct = $state(10);
  let method = $state<'Tarjeta' | 'Efectivo'>('Tarjeta');
  type Sale = { appt: number; staff: string; svc: number; prod: number; tip: number; total: number; method: string };
  let sales = $state<Sale[]>([]);
  const prodCents = $derived(Object.entries(prods).reduce((s, [id, n]) => s + retail.find((r) => r.id === id)!.price * n, 0));
  const payT = $derived(open ? totals([{ priceCents: price(open.services), qty: 1 }, { priceCents: prodCents, qty: 1 }]) : totals([]));
  const tipC = $derived(tip(payT.total, tipPct));
  function pay() {
    const a = open!;
    sales.push({ appt: a.id, staff: a.staff, svc: price(a.services), prod: prodCents, tip: tipC, total: payT.total, method });
    a.status = 'cobrada';
    client(a.client).visits.unshift({ date: 'hoy', what: a.services.map((id) => svc(id).name).join(', '), cents: payT.total });
    flash(`Cobrado ${m(payT.total + tipC)}. ${client(a.client).name} ya puede reservar su próxima cita.`);
    paying = false; openId = null;
  }
  function remind(a: Appt) { a.wa = 'recordado'; flash(`Recordatorio enviado a ${client(a.client).name}.`); }

  const seeded = $derived(appts.filter((a) => a.day === 0 && a.status === 'cobrada' && !sales.some((s) => s.appt === a.id))
    .map((a) => ({ appt: a.id, staff: a.staff, svc: price(a.services), prod: 0, tip: tip(price(a.services), 10), total: price(a.services), method: 'Tarjeta' })));
  const allSales = $derived([...seeded, ...sales]);
  const team = $derived(staff.map((s) => {
    const ss = allSales.filter((x) => x.staff === s.id);
    const sv = ss.reduce((a, x) => a + x.svc, 0), pr = ss.reduce((a, x) => a + x.prod, 0), tp = ss.reduce((a, x) => a + x.tip, 0);
    return { ...s, n: ss.length, sv, pr, tp, pay: commission(sv, s.pct) + commission(pr, PRODUCT_PCT) + tp };
  }));
  const unconfirmed = $derived(appts.filter((a) => a.day === day && a.status === 'agendada' && a.wa !== 'confirmo'));

  // ——— Clientes ———
  let cq = $state('');
  let openClient = $state<string | null>(null);
  const cOpen = $derived(openClient ? client(openClient) : null);

  type View = 'agenda' | 'clientes' | 'equipo';
  let view = $state<View>('agenda');
  const statusText: Record<Status, string> = { agendada: 'Agendada', llego: 'Ya llegó', 'en-silla': 'En silla', cobrada: 'Cobrada', 'no-llego': 'No llegó' };
  const waText: Record<Wa, string> = { confirmo: 'Confirmó', 'sin-respuesta': 'Sin respuesta', recordado: 'Recordatorio enviado' };
  const hours = Array.from({ length: SPAN / 60 + 1 }, (_, i) => OPEN + i * 60);
  const allergy = (c: Client) => /alergia/i.test(c.notes);
</script>

<svelte:window onkeydown={(e) => { if (e.key === 'Escape') { if (paying) paying = false; else if (draft) draft = null; else openId = null; } }} />

<div class="sal" class:modal={!!(open || draft)} style={lookStyle(L)} {...lookData(L)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar salón" />

  <header class="bar">
    <button type="button" class="ico" onclick={onBack} aria-label="Volver a plantillas"><ArrowLeft size={18} /></button>
    <span class="brand">{#if look.logo}<img src={look.logo} alt="" />{/if}<strong>{look.businessName}</strong></span>
    <nav aria-label="Secciones">
      <button type="button" class:on={view === 'agenda'} onclick={() => (view = 'agenda')}>Agenda</button>
      <button type="button" class:on={view === 'clientes'} onclick={() => (view = 'clientes')}>Clientes</button>
      {#if on('comisiones')}<button type="button" class:on={view === 'equipo'} onclick={() => (view = 'equipo')}>Equipo</button>{/if}
    </nav>
  </header>

  {#if view === 'agenda'}
    <main class="ag">
      <section class="day">
        <div class="day-h">
          <h1>{dayLabel(day)}</h1>
          <div class="days" role="radiogroup" aria-label="Día">
            {#each ['Hoy', 'Mañana', 'Pasado'] as d, i (d)}<button type="button" role="radio" aria-checked={day === i} class:on={day === i} onclick={() => (day = i)}>{d}</button>{/each}
          </div>
        </div>
        <div class="tl-scroll">
          <div class="tl">
            <div class="hours" aria-hidden="true">
              {#each hours.slice(0, -1) as h (h)}<span style="left:{pct(h)}%">{Math.floor(h / 60)}</span>{/each}
              {#if day === 0}<b class="now-l" style="left:{pct(NOW)}%">{fmt(NOW)}</b>{/if}
            </div>
            {#each staff as s (s.id)}
              <div class="row">
                <div class="who"><strong>{s.name}</strong><small>{s.role}</small></div>
                <div class="lane">
                  <button type="button" class="lane-bg" onclick={(e) => newAt(s.id, e)} aria-label="Nueva cita con {s.name}"></button>
                  {#each hours as h (h)}<i class="tick" style="left:{pct(h)}%"></i>{/each}
                  {#each dayAppts.filter((a) => a.staff === s.id) as a (a.id)}
                    {@const segs = segments(a)}
                    {@const mates = dayAppts.filter((b) => b.staff === a.staff && b.id !== a.id && b.status !== 'no-llego' && a.status !== 'no-llego' && overlaps(a, b))}
                    <button type="button" class="ap {a.status}" class:upper={mates.some((b) => b.start > a.start)} class:lower={mates.some((b) => b.start < a.start)} title="{client(a.client).name}, {a.services.map((id) => svc(id).name).join(', ')}" style="left:{pct(a.start)}%; width:{(duration(a.services) / SPAN) * 100}%"
                      onclick={() => { openId = a.id; paying = false; }} aria-label="{client(a.client).name}, {fmt(a.start)}, {statusText[a.status]}">
                      {#each segs as g, i (i)}<span class="seg {g.kind}" style="flex:{g.min}">{#if g.kind === 'pose' && g.min >= 25}<em>libre</em>{/if}</span>{/each}
                      <span class="ap-t">
                        <strong>{client(a.client).name.split(' ')[0]}{#if allergy(client(a.client))}<AlertTriangle size={12} />{/if}</strong>
                        <small>{fmt(a.start)} {a.services.map((id) => svc(id).name).join(', ')}</small>
                      </span>
                      {#if on('whatsapp') && a.status === 'agendada' && a.wa !== 'confirmo'}<i class="wa-dot" title={waText[a.wa]}></i>{/if}
                    </button>
                  {/each}
                  {#if day === 0}<i class="now" style="left:{pct(NOW)}%"></i>{/if}
                </div>
              </div>
            {/each}
          </div>
        </div>
        <p class="hint soft">Toca un espacio vacío para agendar ahí. {#if on('pose')}Lo rayado es tiempo de pose: la estilista puede atender a otra persona.{/if}</p>
      </section>

      <aside class="side">
        {#if on('fila') && day === 0}
          <section>
            <h2>Sin cita</h2>
            {#each queue as w (w.id)}
              {@const g = firstGap(w.services, NOW)}
              <div class="walk">
                <span><strong>{w.name}</strong><small class="soft">{svc(w.services[0]).name}, espera {NOW - w.since} min</small>
                  {#if g}<small>{who(g.staff).name} a las {fmt(g.start)}{g.start - NOW > 0 ? `, en ${g.start - NOW} min` : ', ya'}</small>{:else}<small class="bad">Sin lugar hoy</small>{/if}
                </span>
                <button type="button" class="ghost sm" onclick={() => seatWalk(w)} disabled={!g}>Asignar</button>
              </div>
            {:else}<p class="soft">Nadie esperando.</p>{/each}
            <div class="walk-add">
              <input bind:value={walkName} placeholder="Nombre" aria-label="Nombre de quien llegó" onkeydown={(e) => { if (e.key === 'Enter') addWalk(); }} />
              <select bind:value={walkSvc} aria-label="Servicio">{#each services as x (x.id)}<option value={x.id}>{x.name}</option>{/each}</select>
              <button type="button" class="ico" onclick={addWalk} disabled={!walkName.trim()} aria-label="Agregar a la fila"><UserPlus size={17} /></button>
            </div>
          </section>
        {/if}
        {#if on('whatsapp')}
          <section>
            <h2>Por confirmar</h2>
            {#each unconfirmed as a (a.id)}
              <div class="walk">
                <span><strong>{client(a.client).name}</strong><small class="soft">{fmt(a.start)} con {who(a.staff).name}, {waText[a.wa].toLowerCase()}</small></span>
                <button type="button" class="ghost sm" onclick={() => remind(a)} disabled={a.wa === 'recordado'}><MessageCircle size={14} /> Recordar</button>
              </div>
            {:else}<p class="soft">Todas confirmaron.</p>{/each}
          </section>
        {/if}
      </aside>
    </main>

  {:else if view === 'clientes'}
    <main class="cl">
      <section>
        <label class="search"><Search size={16} /><span class="sr-only">Buscar cliente</span><input bind:value={cq} placeholder="Nombre o teléfono" /></label>
        <ul class="c-list">
          {#each clients.filter((c) => !cq.trim() || `${c.name} ${c.phone}`.toLowerCase().includes(cq.trim().toLowerCase())) as c (c.id)}
            <li><button type="button" class:on={openClient === c.id} onclick={() => (openClient = c.id)}>
              <span>{c.name}{#if allergy(c)}<AlertTriangle size={13} class="warn-i" />{/if}</span>
              <small class="soft">{c.visits.length ? `${c.visits.length} ${c.visits.length === 1 ? 'visita' : 'visitas'}, la última el ${c.visits[0].date}` : 'Nueva'}</small>
            </button></li>
          {/each}
        </ul>
      </section>
      <section class="ficha">
        {#if cOpen}
          <h2>{cOpen.name}</h2>
          {#if cOpen.phone}<a class="tel" href="tel:{cOpen.phone.replace(/\s/g, '')}"><Phone size={14} /> {cOpen.phone}</a>{/if}
          <p class="spent">{m(cOpen.visits.reduce((s, v) => s + v.cents, 0))} <small class="soft">en {cOpen.visits.length} {cOpen.visits.length === 1 ? 'visita' : 'visitas'}</small></p>
          <label class="fld">Notas<textarea bind:value={cOpen.notes} rows="2" placeholder="Preferencias, alergias…"></textarea></label>
          <label class="fld">Fórmula de color<input bind:value={cOpen.formula} placeholder="Tono, volumen y tiempo" /></label>
          <h3>Historial</h3>
          <ul class="hist">{#each cOpen.visits as v, i (i)}<li><span class="soft">{v.date}</span><span>{v.what}</span><span class="num">{m(v.cents)}</span></li>{:else}<li class="soft">Todavía no tiene visitas.</li>{/each}</ul>
        {:else}<p class="soft">Elige a alguien para ver su ficha.</p>{/if}
      </section>
    </main>

  {:else}
    <main class="team">
      <h1>Lo que se le paga hoy a cada quien</h1>
      <p class="soft">Comisión sobre servicios según la persona, {PRODUCT_PCT}% sobre productos y la propina completa.</p>
      <table>
        <thead><tr><th>Persona</th><th class="r">Servicios</th><th class="r">Venta</th><th class="r">Productos</th><th class="r">Propinas</th><th class="r">A pagar</th></tr></thead>
        <tbody>
          {#each team as s (s.id)}
            <tr><td><strong>{s.name}</strong><small class="soft"> {s.pct}%</small></td><td class="r num">{s.n}</td><td class="r num">{m(s.sv)}</td><td class="r num">{m(s.pr)}</td><td class="r num">{m(s.tp)}</td><td class="r num pay">{m(s.pay)}</td></tr>
          {/each}
        </tbody>
      </table>
    </main>
  {/if}

  {#if open && !paying}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) openId = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="ap-t">
        <div class="dlg-h"><h2 id="ap-t">{client(open.client).name}</h2><button type="button" class="ico" onclick={() => (openId = null)} aria-label="Cerrar"><X size={18} /></button></div>
        <p class="soft">{fmt(open.start)} a {fmt(open.start + duration(open.services))} con {who(open.staff).name}{on('whatsapp') && open.status === 'agendada' ? `. ${waText[open.wa]} por WhatsApp.` : '.'}</p>
        <ol class="steps" aria-label="Estado de la cita">
          {#each ['agendada', 'llego', 'en-silla', 'cobrada'] as st, i (st)}
            {@const idx = ['agendada', 'llego', 'en-silla', 'cobrada'].indexOf(open.status)}
            <li class:done={idx >= i} class:cur={idx === i}>{statusText[st as Status]}</li>
          {/each}
        </ol>
        <ul class="svc">{#each open.services as id (id)}<li><span>{svc(id).name}<small class="soft">{svc(id).phases.map((p) => `${p.kind === 'pose' ? 'pose ' : ''}${p.min} min`).join(', ')}</small></span><span class="num">{m(svc(id).price)}</span></li>{/each}</ul>
        {#if client(open.client).notes}<p class="note" class:alert={allergy(client(open.client))}>{client(open.client).notes}</p>{/if}
        {#if client(open.client).formula}<p class="note">Fórmula: {client(open.client).formula}</p>{/if}
        {#if open.note}<p class="note">{open.note}</p>{/if}
        <div class="acts">
          {#if open.status === 'agendada'}
            <button type="button" class="ghost" onclick={() => (open.status = 'no-llego')}>No llegó</button>
            <button type="button" class="ghost" onclick={() => { appts = appts.filter((a) => a.id !== open.id); openId = null; flash('Cita cancelada; el espacio quedó libre.'); }}>Cancelar cita</button>
            <button type="button" class="cta" onclick={() => (open.status = 'llego')}>Ya llegó</button>
          {:else if open.status === 'llego'}
            <button type="button" class="cta" onclick={() => (open.status = 'en-silla')}>Pasar a la silla</button>
          {:else if open.status === 'en-silla'}
            <button type="button" class="cta" onclick={() => { prods = {}; tipPct = 10; method = 'Tarjeta'; paying = true; }}>Cobrar {m(price(open.services))}</button>
          {:else if open.status === 'no-llego'}
            <button type="button" class="ghost" onclick={() => (open.status = 'agendada')}>Deshacer</button>
          {/if}
        </div>
      </div>
    </div>
  {/if}

  {#if open && paying}
    <div class="scrim" role="presentation">
      <div class="dlg wide" role="dialog" aria-modal="true" aria-labelledby="co-t">
        <div class="dlg-h"><h2 id="co-t">Cobrar a {client(open.client).name}</h2><button type="button" class="ico" onclick={() => (paying = false)} aria-label="Cerrar"><X size={18} /></button></div>
        <div class="co">
          <div>
            <ul class="svc">{#each open.services as id (id)}<li><span>{svc(id).name}<small class="soft">{who(open.staff).name}</small></span><span class="num">{m(svc(id).price)}</span></li>{/each}</ul>
            <h3>Para llevar a casa</h3>
            <ul class="svc">
              {#each retail as r (r.id)}
                <li><span>{r.name}<small class="soft num">{m(r.price)}</small></span>
                  <span class="step">
                    <button type="button" class="ico" onclick={() => (prods[r.id] = Math.max(0, (prods[r.id] ?? 0) - 1))} disabled={!prods[r.id]} aria-label="Quitar {r.name}"><Minus size={14} /></button>
                    <b class="num">{prods[r.id] ?? 0}</b>
                    <button type="button" class="ico" onclick={() => (prods[r.id] = (prods[r.id] ?? 0) + 1)} aria-label="Agregar {r.name}"><Plus size={14} /></button>
                  </span>
                </li>
              {/each}
            </ul>
          </div>
          <div>
            <h3>Propina para {who(open.staff).name}</h3>
            <div class="chips">{#each [0, 10, 15, 20] as p (p)}<button type="button" class:on={tipPct === p} aria-pressed={tipPct === p} onclick={() => (tipPct = p)}>{p ? `${p}%` : 'Sin propina'}</button>{/each}</div>
            <h3>Forma de pago</h3>
            <div class="chips">
              <button type="button" class:on={method === 'Tarjeta'} aria-pressed={method === 'Tarjeta'} onclick={() => (method = 'Tarjeta')}><CreditCard size={15} /> Tarjeta</button>
              <button type="button" class:on={method === 'Efectivo'} aria-pressed={method === 'Efectivo'} onclick={() => (method = 'Efectivo')}><Banknote size={15} /> Efectivo</button>
            </div>
            <dl class="tot">
              <div><dt>Servicios y productos</dt><dd class="num">{m(payT.total)}</dd></div>
              <div><dt>IVA incluido</dt><dd class="num">{m(payT.iva)}</dd></div>
              <div><dt>Propina</dt><dd class="num">{m(tipC)}</dd></div>
              <div class="big"><dt>Total</dt><dd class="num">{m(payT.total + tipC)}</dd></div>
            </dl>
            <button type="button" class="cta wide" onclick={pay}><Check size={17} /> Cobrar {m(payT.total + tipC)}</button>
          </div>
        </div>
      </div>
    </div>
  {/if}

  {#if draft}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) draft = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="nw-t">
        <div class="dlg-h"><h2 id="nw-t">Nueva cita</h2><button type="button" class="ico" onclick={() => (draft = null)} aria-label="Cerrar"><X size={18} /></button></div>
        <div class="two">
          <label class="fld">Con<select bind:value={draft.staff}>{#each staff as s (s.id)}<option value={s.id}>{s.name}</option>{/each}</select></label>
          <label class="fld">A las<select bind:value={draft.start}>{#each startOptions as t (t)}<option value={t}>{fmt(t)}</option>{/each}</select></label>
        </div>
        <h3>Servicios</h3>
        <div class="chips">
          {#each services.filter((x) => x.staff.includes(draft!.staff)) as x (x.id)}
            <button type="button" class:on={draft.services.includes(x.id)} aria-pressed={draft.services.includes(x.id)}
              onclick={() => (draft!.services = draft!.services.includes(x.id) ? draft!.services.filter((v) => v !== x.id) : [...draft!.services, x.id])}>{x.name}</button>
          {/each}
        </div>
        {#if draft.services.length}<p class="soft">Termina a las {fmt(draft.start + duration(draft.services))}, {m(price(draft.services))}</p>{/if}
        {#if dClash}<p class="err" role="alert">{who(draft.staff).name} está trabajando con {client(dClash.client).name} a esa hora. Prueba más tarde o en su tiempo de pose.</p>{/if}
        {#if dLate}<p class="err" role="alert">Terminaría después de las {fmt(CLOSE)}, hora de cierre.</p>{/if}
        <h3>Cliente</h3>
        {#if draft.client}
          <div class="picked"><span>{client(draft.client).name}</span><button type="button" class="link" onclick={() => (draft!.client = '')}>Cambiar</button></div>
        {:else}
          <label class="search"><Search size={16} /><span class="sr-only">Buscar cliente</span><input bind:value={clientQ} placeholder="Buscar por nombre o teléfono" /></label>
          {#if matches.length}
            <ul class="c-list compact">{#each matches as c (c.id)}<li><button type="button" onclick={() => (draft!.client = c.id)}><span>{c.name}</span><small class="soft">{c.phone}</small></button></li>{/each}</ul>
          {:else}
            <div class="two">
              <label class="fld">Nombre<input bind:value={draft.newName} placeholder="Cliente nueva" /></label>
              <label class="fld">WhatsApp<input bind:value={draft.newPhone} inputmode="tel" placeholder="55 0000 0000" /></label>
            </div>
          {/if}
        {/if}
        <button type="button" class="cta wide" onclick={saveDraft} disabled={!draft.services.length || !!dClash || dLate || (!draft.client && !draft.newName.trim())}>Agendar</button>
      </div>
    </div>
  {/if}

  {#if toast}<div class="toast" role="status">{toast}</div>{/if}
</div>

<style>
  .sal {
    --bad: #b03a3a; --wait: #c27d1f;
    position: fixed; inset: 0; display: grid; grid-template-rows: auto minmax(0, 1fr); background: var(--paper); color: var(--ink); font-family: var(--font); line-height: 1.45; overflow: hidden;
  }
  .sal :global(*) { box-sizing: border-box; }
  .num { font-variant-numeric: tabular-nums lining-nums; }
  .soft { color: var(--muted); }
  .bad { color: var(--bad); }
  .r { text-align: right !important; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }
  button, input, select, textarea { font: inherit; color: inherit; }
  input, select, textarea { padding: 0; box-shadow: none !important; }
  button { cursor: pointer; }
  button:disabled { opacity: 0.4; cursor: not-allowed; }
  :is(button, input, select, textarea, a):focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

  .bar { display: flex; align-items: center; gap: 0.8rem; padding: 0.6rem 1.4rem; border-bottom: 1px solid var(--line); }
  .brand { display: flex; align-items: center; gap: 0.6rem; }
  .brand img { width: 30px; height: 30px; object-fit: contain; }
  .brand strong { font-size: 1.55rem; font-weight: 500; letter-spacing: -0.02em; font-style: italic; }
  .bar nav { margin-left: auto; display: flex; gap: 0.2rem; }
  .bar nav button { min-height: 40px; padding: 0 1rem; border: 0; border-radius: 99px; background: none; color: var(--muted); font-size: 1.02rem; }
  .bar nav button.on { background: var(--accent); color: var(--accent-ink); }
  .ico { width: 36px; height: 36px; flex: none; display: grid; place-items: center; border: 0; border-radius: 50%; background: none; color: var(--muted); }
  .ico:hover:not(:disabled) { background: var(--line); color: var(--ink); }
  .ghost { display: inline-flex; align-items: center; justify-content: center; gap: 0.35rem; min-height: 44px; padding: 0 1.1rem; border: 1px solid var(--line); border-radius: 99px; background: var(--surface); }
  .ghost:hover:not(:disabled) { border-color: var(--accent); }
  .ghost.sm { min-height: 34px; padding: 0 0.8rem; font-size: 0.9rem; }
  .cta { display: inline-flex; align-items: center; justify-content: center; gap: 0.4rem; min-height: 48px; padding: 0 1.4rem; border: 1.5px solid var(--accent); border-radius: 99px; background: var(--btn-bg); color: var(--btn-fg); font-weight: 600; }
  .cta.wide { width: 100%; margin-top: 1.2rem; }
  .link { border: 0; padding: 0; background: none; color: var(--accent); text-decoration: underline; text-underline-offset: 3px; }
  h1 { margin: 0; font-size: clamp(1.7rem, 3vw, 2.4rem); font-weight: 400; letter-spacing: -0.02em; line-height: 1.1; }
  h2 { margin: 0 0 0.6rem; font-size: 1.3rem; font-weight: 500; }
  h3 { margin: 1.2rem 0 0.5rem; font-size: 1rem; font-weight: 600; }

  /* ——— Agenda ——— */
  .ag { display: grid; grid-template-columns: minmax(0, 1fr) 300px; min-height: 0; }
  .day { display: flex; flex-direction: column; min-height: 0; padding: 1.4rem 1.4rem 0; }
  .day-h { display: flex; flex-wrap: wrap; align-items: baseline; justify-content: space-between; gap: 1rem; margin-bottom: 1.2rem; }
  .day-h h1::first-letter { text-transform: uppercase; }
  .days { display: flex; gap: 0.2rem; }
  .days button { min-height: 36px; padding: 0 0.9rem; border: 1px solid transparent; border-radius: 99px; background: none; color: var(--muted); }
  .days button.on { border-color: var(--ink); color: var(--ink); }
  .tl-scroll { flex: 1; min-height: 0; overflow: auto; }
  .tl { min-width: 860px; padding-bottom: 1rem; }
  .hours { position: relative; height: 1.6rem; margin-left: 150px; }
  .hours span { position: absolute; transform: translateX(-50%); color: var(--muted); font-size: 0.85rem; font-variant-numeric: tabular-nums; }
  .row { display: grid; grid-template-columns: 150px minmax(0, 1fr); align-items: stretch; border-top: 1px solid var(--line); }
  .row:last-child { border-bottom: 1px solid var(--line); }
  .who { display: flex; flex-direction: column; justify-content: center; padding: 0 1rem 0 0; }
  .who strong { font-size: 1.15rem; font-weight: 500; }
  .who small { color: var(--muted); font-size: 0.85rem; }
  .lane { position: relative; height: clamp(92px, 14vh, 128px); }
  .lane-bg { position: absolute; inset: 0; width: 100%; border: 0; background: none; cursor: copy; }
  .lane-bg:hover { background: color-mix(in srgb, var(--accent) 5%, transparent); }
  .tick { position: absolute; top: 0; bottom: 0; border-left: 1px dashed var(--line); pointer-events: none; }
  .ap { position: absolute; top: 10px; bottom: 10px; z-index: 1; display: flex; padding: 0; overflow: hidden; border: 1.5px solid var(--accent); border-radius: calc(var(--radius) * 0.7); background: var(--surface); text-align: left; transition: transform 120ms; }
  .ap:hover { transform: translateY(-2px); z-index: 2; }
  .seg { height: 100%; }
  .seg.work { background: color-mix(in srgb, var(--accent) 14%, var(--surface)); }
  .seg.pose { position: relative; background: repeating-linear-gradient(-45deg, transparent 0 5px, color-mix(in srgb, var(--accent) 22%, transparent) 5px 6px); border-inline: 1px dashed var(--accent); }
  .seg.pose em { position: absolute; bottom: 4px; left: 6px; font-size: 0.75rem; color: var(--accent); }
  .ap-t { position: absolute; inset: 6px 8px auto; display: flex; flex-direction: column; pointer-events: none; }
  .ap-t strong { display: flex; align-items: center; gap: 0.25rem; font-size: 0.95rem; font-weight: 600; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .ap-t strong :global(svg) { color: var(--bad); flex: none; }
  .ap-t small { color: var(--muted); font-size: 0.78rem; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .ap.en-silla { border-width: 2px; }
  .ap.en-silla .seg.work { background: var(--accent); }
  .ap.en-silla .ap-t, .ap.en-silla .ap-t small { color: var(--accent-ink); }
  .ap.llego { box-shadow: 0 0 0 3px color-mix(in srgb, var(--wait) 45%, transparent); }
  .ap.cobrada { border-color: var(--line); }
  .ap.cobrada .seg { background: var(--paper); border-color: var(--line); }
  .ap.cobrada .ap-t { opacity: 0.6; }
  .ap.no-llego { border-style: dashed; border-color: var(--bad); opacity: 0.55; }
  .ap.no-llego .ap-t strong { text-decoration: line-through; }
  .wa-dot { position: absolute; top: 6px; right: 6px; width: 9px; height: 9px; border-radius: 50%; background: var(--wait); }
  .now { position: absolute; top: -6px; bottom: -6px; z-index: 3; width: 2px; margin-left: -1px; background: var(--bad); pointer-events: none; }
  .now-l { position: absolute; transform: translateX(-50%); padding: 0 0.3rem; border-radius: 4px; background: var(--bad); color: #fff; font-size: 0.78rem; font-weight: 600; }
  .ap.upper { bottom: 50%; }
  .ap.lower { top: 50%; }
  .ap.upper .ap-t small, .ap.lower .ap-t small, .ap.upper .seg.pose em, .ap.lower .seg.pose em { display: none; }
  .hint { margin: 0.6rem 0 1rem 150px; font-size: 0.9rem; }

  .side { overflow-y: auto; padding: 1.4rem 1.3rem 5rem; border-left: 1px solid var(--line); }
  .side section + section { margin-top: 2rem; }
  .walk { display: flex; align-items: center; justify-content: space-between; gap: 0.8rem; padding: 0.75rem 0; border-bottom: 1px solid var(--line); }
  .walk > span { display: flex; flex-direction: column; min-width: 0; }
  .walk small { font-size: 0.85rem; }
  .walk-add { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr) auto; gap: 0.4rem; margin-top: 0.8rem; }
  .walk-add input, .walk-add select { height: 38px; padding: 0 0.6rem; border: 1px solid var(--line); border-radius: calc(var(--radius) * 0.6); background: var(--surface); min-width: 0; }

  /* ——— Clientes ——— */
  .cl { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1.2fr); gap: 2.4rem; overflow-y: auto; padding: 1.6rem 1.4rem 5rem; align-items: start; }
  .search { display: flex; align-items: center; gap: 0.5rem; height: 44px; padding: 0 1rem; border: 1px solid var(--line); border-radius: 99px; background: var(--surface); color: var(--muted); }
  .search input { flex: 1; min-width: 0; border: 0; outline: none; background: none; color: var(--ink); }
  .c-list { margin: 0.8rem 0 0; padding: 0; list-style: none; }
  .c-list button { width: 100%; display: flex; flex-direction: column; padding: 0.8rem 0.4rem; border: 0; border-bottom: 1px solid var(--line); background: none; text-align: left; }
  .c-list button span { display: flex; align-items: center; gap: 0.35rem; font-size: 1.08rem; }
  .c-list button.on { box-shadow: inset 3px 0 0 var(--accent); padding-left: 0.9rem; }
  .c-list :global(.warn-i) { color: var(--bad); }
  .c-list.compact button { flex-direction: row; justify-content: space-between; }
  .ficha { padding: 1.6rem; border-radius: var(--radius); background: var(--surface); }
  .ficha h2 { font-size: 2rem; font-weight: 400; margin: 0; }
  .tel { display: inline-flex; align-items: center; gap: 0.35rem; color: var(--accent); text-decoration: none; }
  .spent { margin: 1rem 0 0.4rem; font-size: 1.7rem; }
  .fld { display: flex; flex-direction: column; gap: 0.3rem; margin-top: 0.9rem; color: var(--muted); font-size: 0.92rem; }
  .fld input, .fld select, .fld textarea { min-height: 44px; padding: 0.55rem 0.8rem; border: 1px solid var(--line); border-radius: calc(var(--radius) * 0.6); background: var(--paper); color: var(--ink); resize: vertical; }
  .hist { margin: 0; padding: 0; list-style: none; }
  .hist li { display: grid; grid-template-columns: 4rem minmax(0, 1fr) auto; gap: 0.8rem; padding: 0.55rem 0; border-bottom: 1px solid var(--line); }

  /* ——— Equipo ——— */
  .team { overflow-y: auto; padding: 1.8rem 1.4rem 5rem; }
  .team > p { margin: 0.5rem 0 1.4rem; }
  .team table { width: 100%; max-width: 900px; border-collapse: collapse; }
  .team th { padding: 0.6rem 0; text-align: left; font-weight: 400; color: var(--muted); border-bottom: 1.5px solid var(--ink); }
  .team td { padding: 0.9rem 0; border-bottom: 1px solid var(--line); font-size: 1.05rem; }
  .team th.r, .team td.r { text-align: right; padding-left: 1rem; }
  .team .pay { font-size: 1.3rem; color: var(--accent); }

  /* ——— Diálogos ——— */
  .scrim { position: fixed; inset: 0; z-index: 40; display: grid; place-items: center; padding: 1rem; background: color-mix(in srgb, var(--ink) 40%, transparent); }
  .dlg { width: min(100%, 480px); max-height: calc(100vh - 2rem); overflow-y: auto; padding: 1.5rem 1.6rem; border-radius: calc(var(--radius) * 1.4); background: var(--paper); box-shadow: 0 30px 80px #0004; }
  .dlg.wide { width: min(100%, 820px); }
  .dlg-h { display: flex; justify-content: space-between; align-items: center; gap: 1rem; }
  .dlg-h h2 { margin: 0; font-size: 1.9rem; font-weight: 400; }
  .dlg > .soft { margin: 0.3rem 0 0; }
  .steps { display: flex; margin: 1.2rem 0 0.6rem; padding: 0; list-style: none; counter-reset: s; }
  .steps li { flex: 1; padding-top: 0.6rem; border-top: 3px solid var(--line); color: var(--muted); font-size: 0.88rem; }
  .steps li + li { margin-left: 4px; }
  .steps li.done { border-color: var(--accent); color: var(--ink); }
  .steps li.cur { font-weight: 600; }
  .svc { margin: 0.4rem 0 0; padding: 0; list-style: none; }
  .svc li { display: flex; align-items: center; justify-content: space-between; gap: 1rem; padding: 0.6rem 0; border-bottom: 1px solid var(--line); }
  .svc li > span:first-child { display: flex; flex-direction: column; }
  .svc small { font-size: 0.84rem; }
  .note { margin: 0.7rem 0 0; padding: 0.6rem 0.9rem; border-radius: calc(var(--radius) * 0.6); background: var(--surface); }
  .note.alert { background: color-mix(in srgb, var(--bad) 14%, var(--surface)); color: var(--bad); font-weight: 600; }
  .acts { display: flex; flex-wrap: wrap; justify-content: flex-end; gap: 0.5rem; margin-top: 1.3rem; }
  .co { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); gap: 2rem; margin-top: 0.6rem; }
  .step { display: inline-flex; align-items: center; gap: 0.2rem; }
  .step b { min-width: 1.4rem; text-align: center; }
  .chips { display: flex; flex-wrap: wrap; gap: 0.4rem; }
  .chips button { display: inline-flex; align-items: center; gap: 0.35rem; min-height: 40px; padding: 0 1rem; border: 1px solid var(--line); border-radius: 99px; background: var(--surface); }
  .chips button.on { border-color: var(--accent); background: var(--accent); color: var(--accent-ink); }
  .tot { margin: 1.3rem 0 0; }
  .tot div { display: flex; justify-content: space-between; padding: 0.3rem 0; }
  .tot dt { color: var(--muted); }
  .tot dd { margin: 0; }
  .tot .big { margin-top: 0.4rem; padding-top: 0.7rem; border-top: 1px solid var(--line); font-size: 1.6rem; }
  .tot .big dt { color: var(--ink); }
  .two { display: grid; grid-template-columns: 1fr 1fr; gap: 0.7rem; }
  .err { margin: 0.7rem 0 0; padding: 0.6rem 0.9rem; border-radius: calc(var(--radius) * 0.6); background: color-mix(in srgb, var(--bad) 12%, var(--surface)); color: var(--bad); }
  .picked { display: flex; justify-content: space-between; align-items: center; padding: 0.7rem 1rem; border-radius: calc(var(--radius) * 0.6); background: var(--surface); }
  .toast { position: fixed; left: 50%; bottom: 1.4rem; transform: translateX(-50%); z-index: 60; max-width: min(92vw, 540px); padding: 0.8rem 1.3rem; border-radius: 99px; background: var(--ink); color: var(--paper); box-shadow: 0 10px 30px #0003; }

  @media (max-width: 1000px) {
    .ag { grid-template-columns: minmax(0, 1fr); grid-template-rows: minmax(0, 1fr) auto; }
    .side { border-left: 0; border-top: 1px solid var(--line); max-height: 36vh; padding-bottom: 4.5rem; }
    .cl { grid-template-columns: minmax(0, 1fr); }
    .co { grid-template-columns: minmax(0, 1fr); gap: 0.4rem; }
  }
  @media (max-width: 600px) {
    .bar { padding: 0.5rem 0.7rem; }
    .brand strong { font-size: 1.25rem; }
    .bar nav button { padding: 0 0.7rem; }
    .day { padding: 1rem 0.8rem 0; }
    .hint { margin-left: 0; }
    .team { overflow-x: auto; }
  }
  /* Con un diálogo abierto, el botón flotante de Personalizar no tapa sus acciones. */
  .sal.modal :global(.studio-launcher) { display: none; }
  @media (prefers-reduced-motion: reduce) { .sal :global(*) { animation: none !important; transition: none !important; } }
</style>
