<script lang="ts">
  import {
    ArrowLeft, CalendarDays, Users, Scissors, BarChart3, X, Plus, Minus, Check, Search, Phone, MessageCircle,
    UserPlus, Banknote, CreditCard, AlertTriangle, Clock, Sparkles, ArrowRightLeft, CircleCheck, Hourglass,
  } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, appLook, isDarkPaper, type Look } from '../lib/studioLook';
  import { money } from '../lib/format';
  import { totals, tip, commission } from '../lib/posCalc';

  // Plantilla "Agenda y cobro de salón" para recepción: calendario del día por estilista donde la pose del
  // tinte queda libre para otra clienta, fila de quienes llegan sin cita, confirmaciones por WhatsApp,
  // ficha de la clienta, caja de cobro y comisiones. Datos de ejemplo; nada sale del navegador.
  let { onBack }: { onBack: () => void } = $props();
  const m = (c: number) => money(c / 100);
  const m0 = (c: number) => money(c / 100).replace(/\.00$/, '');

  const featureCatalog = [
    { id: 'pose', label: 'Tiempo de pose libre en la agenda' },
    { id: 'fila', label: 'Fila de quienes llegan sin cita' },
    { id: 'whatsapp', label: 'Confirmación por WhatsApp' },
    { id: 'comisiones', label: 'Comisiones del equipo' },
  ];
  const storageKey = 'omniserv.plantilla.agenda-salon.v2';
  const defaultLook: Look = {
    font: 'dmserif', palette: 'custom', ink: '#17151a', paper: '#f5f5f4', accent: '#8c6a3f',
    radius: 12, mode: 'tablero', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'suave',
    businessName: 'Ámbar', tagline: 'Salón y estudio de color', logo: '', cover: '',
    features: { pose: true, fila: true, whatsapp: true, comisiones: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }
  const L = $derived(appLook(look, look.theme === 'oscuro' || isDarkPaper(look.paper)));

  // ——— Catálogo ———
  type Cat = 'color' | 'corte' | 'barba' | 'unas';
  const catTone: Record<Cat, string> = { color: '#9a6b3c', corte: '#46618f', barba: '#2f6c5b', unas: '#a3506f' };
  const catName: Record<Cat, string> = { color: 'Color', corte: 'Corte y peinado', barba: 'Barbería', unas: 'Uñas y pestañas' };
  const staff = [
    { id: 'val', name: 'Valeria Ortega', short: 'Valeria', role: 'Colorista', pct: 40, tone: '#9a6b3c' },
    { id: 'ren', name: 'Renata Salas', short: 'Renata', role: 'Estilista', pct: 40, tone: '#46618f' },
    { id: 'isa', name: 'Isaac Prado', short: 'Isaac', role: 'Barbero', pct: 45, tone: '#2f6c5b' },
    { id: 'mar', name: 'Mariel Cruz', short: 'Mariel', role: 'Uñas y pestañas', pct: 35, tone: '#a3506f' },
  ];
  const who = (id: string) => staff.find((s) => s.id === id)!;
  const PRODUCT_PCT = 10;

  type Phase = { kind: 'work' | 'pose'; min: number };
  type Service = { id: string; name: string; cat: Cat; price: number; phases: Phase[]; staff: string[] };
  const W = (min: number): Phase => ({ kind: 'work', min });
  const P = (min: number): Phase => ({ kind: 'pose', min });
  const services: Service[] = [
    { id: 'tinte', name: 'Tinte de raíz', cat: 'color', price: 85000, phases: [W(30), P(40), W(20)], staff: ['val'] },
    { id: 'mechas', name: 'Balayage', cat: 'color', price: 260000, phases: [W(75), P(45), W(40)], staff: ['val'] },
    { id: 'matiz', name: 'Matiz y brillo', cat: 'color', price: 65000, phases: [W(15), P(20), W(25)], staff: ['val'] },
    { id: 'corte-d', name: 'Corte de dama', cat: 'corte', price: 45000, phases: [W(60)], staff: ['ren', 'val'] },
    { id: 'peinado', name: 'Peinado de evento', cat: 'corte', price: 65000, phases: [W(60)], staff: ['ren', 'val'] },
    { id: 'keratina', name: 'Keratina', cat: 'corte', price: 180000, phases: [W(40), P(30), W(50)], staff: ['ren'] },
    { id: 'corte-c', name: 'Corte de caballero', cat: 'barba', price: 25000, phases: [W(30)], staff: ['isa', 'ren'] },
    { id: 'barba', name: 'Barba con toalla caliente', cat: 'barba', price: 18000, phases: [W(30)], staff: ['isa'] },
    { id: 'gel', name: 'Uñas en gel', cat: 'unas', price: 42000, phases: [W(90)], staff: ['mar'] },
    { id: 'pedi', name: 'Pedicure spa', cat: 'unas', price: 38000, phases: [W(60)], staff: ['mar'] },
    { id: 'pest', name: 'Lifting de pestañas', cat: 'unas', price: 55000, phases: [W(20), P(25), W(15)], staff: ['mar'] },
  ];
  const svc = (id: string) => services.find((s) => s.id === id)!;
  const retail = [
    { id: 'sh', name: 'Shampoo sin sulfatos', size: '300 ml', price: 34000 },
    { id: 'mk', name: 'Mascarilla reparadora', size: '250 ml', price: 42000 },
    { id: 'ac', name: 'Aceite de argán', size: '50 ml', price: 29000 },
    { id: 'pr', name: 'Protector térmico', size: '150 ml', price: 31000 },
  ];

  type Client = { id: string; name: string; phone: string; since: string; notes: string; formula: string; tags: string[]; visits: { date: string; what: string; cents: number }[] };
  let clients = $state<Client[]>([
    { id: 'k1', name: 'Fernanda Olvera', phone: '55 1834 2290', since: '2023', notes: 'Café americano sin azúcar.', formula: 'Raíz 6.1 con 20 vol, 35 min', tags: ['Frecuente'], visits: [{ date: '28 oct', what: 'Tinte de raíz', cents: 85000 }, { date: '16 sep', what: 'Tinte de raíz y corte', cents: 130000 }, { date: '12 ago', what: 'Tinte de raíz', cents: 85000 }] },
    { id: 'k2', name: 'Diego Castañeda', phone: '55 2201 7781', since: '2024', notes: '', formula: '', tags: [], visits: [{ date: '04 nov', what: 'Corte y barba', cents: 43000 }] },
    { id: 'k3', name: 'Lucía Paredes', phone: '55 4419 0032', since: '2022', notes: 'Alergia a la acetona: usar removedor sin acetona.', formula: '', tags: ['Alergia'], visits: [{ date: '30 oct', what: 'Uñas en gel', cents: 42000 }, { date: '02 oct', what: 'Uñas en gel', cents: 42000 }] },
    { id: 'k4', name: 'Sofía Bermúdez', phone: '55 7730 1458', since: '2026', notes: 'Se casa el sábado 30; hoy es su prueba.', formula: '', tags: ['Novia'], visits: [] },
    { id: 'k5', name: 'Carmen Ríos', phone: '55 9012 3366', since: '2021', notes: 'Prefiere el lavabo del fondo.', formula: 'Balayage 9.1, matiz 10.21', tags: ['Frecuente'], visits: [{ date: '12 ago', what: 'Balayage', cents: 260000 }, { date: '20 may', what: 'Balayage', cents: 245000 }] },
    { id: 'k6', name: 'Andrés Quiroga', phone: '55 6655 8812', since: '2025', notes: '', formula: '', tags: [], visits: [{ date: '11 nov', what: 'Corte de caballero', cents: 25000 }] },
    { id: 'k7', name: 'Paola Huerta', phone: '55 3188 4407', since: '2026', notes: 'Viene con su hija.', formula: '', tags: [], visits: [] },
    { id: 'k8', name: 'Mónica Treviño', phone: '55 8120 4471', since: '2024', notes: '', formula: 'Raíz 5.0 con 20 vol', tags: [], visits: [{ date: '02 nov', what: 'Tinte de raíz', cents: 85000 }] },
    { id: 'k9', name: 'Ximena Galván', phone: '55 2290 1104', since: '2025', notes: '', formula: '', tags: [], visits: [{ date: '15 nov', what: 'Pedicure spa', cents: 38000 }] },
  ]);
  const client = (id: string) => clients.find((c) => c.id === id)!;
  const initials = (n: string) => n.split(' ').map((w) => w[0]).slice(0, 2).join('');
  const spent = (c: Client) => c.visits.reduce((s, v) => s + v.cents, 0);

  // ——— Citas ———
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
    A(0, 'val', hm(16), ['peinado'], 'k4', 'agendada', 'sin-respuesta', 'Prueba de peinado para la boda'),
    A(0, 'ren', hm(10), ['corte-d'], 'k7', 'no-llego'),
    A(0, 'ren', hm(11, 30), ['keratina'], 'k4', 'en-silla'),
    A(0, 'ren', hm(17), ['corte-d'], 'k3', 'agendada', 'sin-respuesta'),
    A(0, 'isa', hm(9), ['corte-c', 'barba'], 'k2', 'cobrada'),
    A(0, 'isa', hm(12, 30), ['corte-c'], 'k6', 'llego'),
    A(0, 'isa', hm(15, 30), ['barba'], 'k2'),
    A(0, 'mar', hm(10), ['gel'], 'k3', 'cobrada'),
    A(0, 'mar', hm(12), ['pest'], 'k1', 'en-silla'),
    A(0, 'mar', hm(14), ['pedi'], 'k9'),
    A(0, 'mar', hm(18), ['pedi'], 'k5', 'agendada', 'sin-respuesta'),
    A(1, 'val', hm(10), ['tinte'], 'k5'), A(1, 'isa', hm(11), ['corte-c'], 'k6', 'agendada', 'sin-respuesta'), A(1, 'ren', hm(13), ['corte-d'], 'k9'),
    A(2, 'mar', hm(10), ['gel'], 'k3'), A(2, 'val', hm(12), ['matiz'], 'k1'),
    A(3, 'val', hm(9, 30), ['mechas'], 'k8'), A(3, 'ren', hm(16), ['peinado'], 'k4'), A(3, 'isa', hm(10), ['corte-c'], 'k2'), A(3, 'mar', hm(12), ['pest'], 'k7'),
    A(4, 'ren', hm(10), ['peinado'], 'k4', 'agendada', 'confirmo', 'Día de la boda'), A(4, 'val', hm(10), ['peinado'], 'k7'), A(4, 'mar', hm(9), ['gel'], 'k4'),
    A(4, 'isa', hm(12), ['corte-c', 'barba'], 'k6'), A(4, 'val', hm(13), ['tinte'], 'k1'),
  ]);
  const OPEN = hm(9), CLOSE = hm(20), SPAN = CLOSE - OPEN, STEP = 15, ROW = 15; // 15 px por cada 15 min
  const NOW = hm(12, 40); // hora fija de la demostración, para que la agenda siempre tenga sentido
  const fmt = (t: number) => `${Math.floor(t / 60)}:${String(t % 60).padStart(2, '0')}`;
  const y = (t: number) => ((t - OPEN) / STEP) * ROW;

  const phasesOf = (sv: string[]) => sv.flatMap((id) => svc(id).phases.map((p) => (on('pose') ? p : W(p.min))));
  const duration = (sv: string[]) => phasesOf(sv).reduce((s, p) => s + p.min, 0);
  const segments = (a: { start: number; services: string[] }) => { let t = a.start; return phasesOf(a.services).map((p) => { const s = { ...p, from: t, to: t + p.min }; t += p.min; return s; }); };
  const price = (sv: string[]) => sv.reduce((s, id) => s + svc(id).price, 0);
  const tone = (a: Appt) => catTone[svc(a.services[0]).cat];
  const live = (a: Appt) => a.status !== 'no-llego';
  const overlaps = (a: Appt, b: Appt) => a.start < b.start + duration(b.services) && b.start < a.start + duration(a.services);

  // Choque: solo el tiempo de trabajo ocupa a la estilista; la pose la deja libre.
  function clash(staffId: string, start: number, sv: string[], d: number, ignore?: number) {
    const mine = segments({ start, services: sv }).filter((s) => s.kind === 'work');
    return appts.find((a) => a.day === d && a.id !== ignore && a.staff === staffId && live(a) &&
      segments(a).some((s) => s.kind === 'work' && mine.some((x) => x.from < s.to && s.from < x.to)));
  }
  function firstGap(sv: string[], from: number) {
    let best: { staff: string; start: number } | null = null;
    for (const s of staff) {
      if (!sv.every((id) => svc(id).staff.includes(s.id))) continue;
      for (let t = Math.ceil(from / 15) * 15; t + duration(sv) <= CLOSE; t += 15)
        if (!clash(s.id, t, sv, 0)) { if (!best || t < best.start) best = { staff: s.id, start: t }; break; }
    }
    return best;
  }

  // ——— Días ———
  let day = $state(0);
  const dateOf = (d: number) => { const x = new Date(); x.setDate(x.getDate() + d); return x; };
  const week = Array.from({ length: 7 }, (_, i) => i);
  const dayAppts = $derived(appts.filter((a) => a.day === day));
  const countDay = (d: number) => appts.filter((a) => a.day === d && live(a)).length;

  let toast = $state<{ text: string; tone?: 'ok' } | null>(null);
  function flash(text: string, t?: 'ok') { toast = { text, tone: t }; setTimeout(() => { if (toast?.text === text) toast = null; }, 3000); }

  // ——— Fila sin cita ———
  type Walk = { id: number; name: string; services: string[]; since: number };
  let queue = $state<Walk[]>([
    { id: 901, name: 'Rodrigo Medina', services: ['corte-c'], since: hm(12, 25) },
    { id: 902, name: 'Alejandra Ruiz', services: ['corte-d'], since: hm(12, 32) },
  ]);
  let walkName = $state('');
  let walkSvc = $state('corte-c');
  function addWalk() { if (!walkName.trim()) return; queue.push({ id: seq++, name: walkName.trim(), services: [walkSvc], since: NOW }); walkName = ''; }
  function seatWalk(w: Walk) {
    const g = firstGap(w.services, NOW);
    if (!g) { flash(`Hoy ya no hay lugar para ${svc(w.services[0]).name.toLowerCase()}.`); return; }
    const cid = `k${clients.length + 1}`;
    clients.push({ id: cid, name: w.name, phone: '', since: '2026', notes: 'Llegó sin cita', formula: '', tags: ['Nueva'], visits: [] });
    appts.push({ id: seq++, day: 0, staff: g.staff, start: g.start, services: [...w.services], client: cid, status: g.start <= NOW + 5 ? 'llego' : 'agendada', wa: 'confirmo', note: 'Sin cita' });
    queue = queue.filter((x) => x.id !== w.id);
    flash(`${w.name.split(' ')[0]} pasa con ${who(g.staff).short} a las ${fmt(g.start)}.`, 'ok');
  }

  // ——— Nueva cita ———
  let draft = $state<null | { staff: string; start: number; services: string[]; client: string; newName: string; newPhone: string }>(null);
  let clientQ = $state('');
  function newAt(staffId: string, e: MouseEvent) {
    const r = (e.currentTarget as HTMLElement).getBoundingClientRect();
    const t = Math.floor((OPEN + ((e.clientY - r.top) / ROW) * STEP) / 15) * 15;
    draft = { staff: staffId, start: Math.min(Math.max(t, OPEN), CLOSE - 30), services: [], client: '', newName: '', newPhone: '' };
    clientQ = '';
  }
  const dClash = $derived(draft && draft.services.length ? clash(draft.staff, draft.start, draft.services, day) : undefined);
  const dLate = $derived(draft ? draft.start + duration(draft.services) > CLOSE : false);
  const matches = $derived(clientQ.trim() ? clients.filter((c) => `${c.name} ${c.phone}`.toLowerCase().includes(clientQ.trim().toLowerCase())).slice(0, 4) : []);
  const startOptions = Array.from({ length: SPAN / 15 }, (_, i) => OPEN + i * 15);
  function saveDraft() {
    const d = draft!;
    if (!d.services.length || dClash || dLate) return;
    let cid = d.client;
    if (!cid) { if (!d.newName.trim()) return; cid = `k${clients.length + 1}`; clients.push({ id: cid, name: d.newName.trim(), phone: d.newPhone.trim(), since: '2026', notes: '', formula: '', tags: ['Nueva'], visits: [] }); }
    const id = seq++;
    appts.push({ id, day, staff: d.staff, start: d.start, services: [...d.services], client: cid, status: 'agendada', wa: 'sin-respuesta', note: '' });
    flash(on('whatsapp') ? `Cita agendada. ${client(cid).name.split(' ')[0]} recibe la confirmación por WhatsApp.` : 'Cita agendada.', 'ok');
    draft = null; selId = id;
  }

  // ——— Selección y cobro ———
  let selId = $state<number | null>(null);
  const sel = $derived(appts.find((a) => a.id === selId) ?? null);
  let paying = $state(false);
  let prods = $state<Record<string, number>>({});
  let tipPct = $state(15);
  let disc = $state(0);
  let method = $state<'Tarjeta' | 'Efectivo' | 'Transferencia'>('Tarjeta');
  type Sale = { appt: number; staff: string; svc: number; prod: number; tip: number; total: number; method: string };
  let sales = $state<Sale[]>([]);
  const prodCents = $derived(Object.entries(prods).reduce((s, [id, n]) => s + retail.find((r) => r.id === id)!.price * n, 0));
  const payT = $derived(sel ? totals([{ priceCents: price(sel.services), qty: 1 }, { priceCents: prodCents, qty: 1 }], disc) : totals([]));
  const tipC = $derived(tip(payT.total, tipPct));
  function openPay() { prods = {}; tipPct = 15; disc = 0; method = 'Tarjeta'; paying = true; }
  function pay() {
    const a = sel!;
    const gross = price(a.services) + prodCents;
    const svcNet = gross ? Math.round((payT.total * price(a.services)) / gross) : 0;
    sales.push({ appt: a.id, staff: a.staff, svc: svcNet, prod: payT.total - svcNet, tip: tipC, total: payT.total, method });
    a.status = 'cobrada';
    client(a.client).visits.unshift({ date: 'hoy', what: a.services.map((id) => svc(id).name).join(' y '), cents: payT.total });
    flash(`Cobrado ${m(payT.total + tipC)} a ${client(a.client).name.split(' ')[0]}.`, 'ok');
    paying = false;
  }
  function remind(a: Appt) { a.wa = 'recordado'; flash(`Recordatorio enviado a ${client(a.client).name.split(' ')[0]}.`, 'ok'); }

  // ——— Números del día ———
  const seeded = $derived(appts.filter((a) => a.day === 0 && a.status === 'cobrada' && !sales.some((s) => s.appt === a.id))
    .map((a) => ({ appt: a.id, staff: a.staff, svc: price(a.services), prod: 0, tip: tip(price(a.services), 12), total: price(a.services), method: 'Tarjeta' })));
  const allSales = $derived([...seeded, ...sales]);
  const charged = $derived(allSales.reduce((s, x) => s + x.total, 0));
  const expected = $derived(appts.filter((a) => a.day === 0 && live(a)).reduce((s, a) => s + price(a.services), 0));
  const workMin = (sid: string, d: number) => appts.filter((a) => a.day === d && a.staff === sid && live(a)).reduce((s, a) => s + segments(a).filter((g) => g.kind === 'work').reduce((x, g) => x + g.min, 0), 0);
  const occ = (sid: string, d: number) => Math.min(100, Math.round((workMin(sid, d) / SPAN) * 100));
  const team = $derived(staff.map((s) => {
    const ss = allSales.filter((x) => x.staff === s.id);
    const sv = ss.reduce((a, x) => a + x.svc, 0), pr = ss.reduce((a, x) => a + x.prod, 0), tp = ss.reduce((a, x) => a + x.tip, 0);
    return { ...s, n: ss.length, sv, pr, tp, pay: commission(sv, s.pct) + commission(pr, PRODUCT_PCT) + tp, occ: occ(s.id, 0) };
  }));
  const unconfirmed = $derived(appts.filter((a) => a.day === day && a.status === 'agendada' && a.wa !== 'confirmo'));

  // ——— Clientes ———
  let cq = $state('');
  let openClient = $state<string | null>('k1');
  const cOpen = $derived(openClient ? client(openClient) : null);
  const nextOf = (cid: string) => appts.filter((a) => a.client === cid && a.status === 'agendada').sort((a, b) => a.day - b.day || a.start - b.start)[0];

  type View = 'agenda' | 'clientes' | 'equipo';
  let view = $state<View>('agenda');
  const statusText: Record<Status, string> = { agendada: 'Agendada', llego: 'En recepción', 'en-silla': 'En silla', cobrada: 'Cobrada', 'no-llego': 'No llegó' };
  const waText: Record<Wa, string> = { confirmo: 'Confirmó por WhatsApp', 'sin-respuesta': 'Sin respuesta en WhatsApp', recordado: 'Recordatorio enviado' };
  const hours = Array.from({ length: SPAN / 60 }, (_, i) => OPEN + i * 60);
  const allergy = (c: Client) => /alergia/i.test(c.notes);
  const isNew = (c: Client) => c.visits.length === 0;
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Hanken+Grotesk:wght@400;500;600;700&display=swap" />
</svelte:head>
<svelte:window onkeydown={(e) => { if (e.key === 'Escape') { if (paying) paying = false; else if (draft) draft = null; else selId = null; } }} />

<div class="sal" class:modal={!!(paying || draft)} style={lookStyle(L)} {...lookData(L)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar salón" />

  <aside class="nav">
    <button type="button" class="nav-back" onclick={onBack} aria-label="Volver a plantillas"><ArrowLeft size={17} /></button>
    <div class="mark">
      {#if look.logo}<img src={look.logo} alt="" />{:else}<span class="mono-mark">{look.businessName.slice(0, 1)}</span>{/if}
      <span class="mark-t"><strong>{look.businessName}</strong><small>{look.tagline}</small></span>
    </div>
    <nav aria-label="Secciones">
      <button type="button" class:on={view === 'agenda'} onclick={() => (view = 'agenda')}><CalendarDays size={18} /><span>Agenda</span></button>
      <button type="button" class:on={view === 'clientes'} onclick={() => (view = 'clientes')}><Users size={18} /><span>Clientes</span></button>
      {#if on('comisiones')}<button type="button" class:on={view === 'equipo'} onclick={() => (view = 'equipo')}><BarChart3 size={18} /><span>Equipo</span></button>{/if}
    </nav>
    <div class="nav-foot">
      <div class="photo" style="background-image:url(/plantillas/fotos/salon-tijeras.webp)"></div>
      <span class="nav-user"><span class="av sm" style="--t:#46618f">LM</span><span><strong>Laura Méndez</strong><small>Recepción</small></span></span>
    </div>
  </aside>

  {#if view === 'agenda'}
    <section class="cal-wrap">
      <header class="cal-top">
        <div class="title">
          <h1>{dateOf(day).toLocaleDateString('es-MX', { weekday: 'long', day: 'numeric', month: 'long' })}</h1>
          <p class="soft">{dayAppts.filter(live).length} citas, {m0(dayAppts.filter(live).reduce((s, a) => s + price(a.services), 0))} en servicios</p>
        </div>
        <ol class="week" aria-label="Semana">
          {#each week as d (d)}
            {@const dt = dateOf(d)}
            {@const n = countDay(d)}
            <li><button type="button" class:on={day === d} onclick={() => { day = d; selId = null; }} aria-pressed={day === d}>
              <small>{d === 0 ? 'Hoy' : dt.toLocaleDateString('es-MX', { weekday: 'short' }).replace('.', '')}</small>
              <strong>{dt.getDate()}</strong>
              <span class="load" aria-label="{n} citas">{#each Array.from({ length: Math.min(5, Math.ceil(n / 3)) }) as _, i (i)}<i></i>{/each}</span>
            </button></li>
          {/each}
        </ol>
        <button type="button" class="btn primary" onclick={() => { draft = { staff: 'val', start: day === 0 ? 14 * 60 : 10 * 60, services: [], client: '', newName: '', newPhone: '' }; clientQ = ''; }}><Plus size={16} /> Nueva cita</button>
      </header>

      <div class="grid-scroll">
        <div class="grid" style="--cols:{staff.length}; --h:{y(CLOSE)}px">
          <div class="corner"></div>
          {#each staff as s (s.id)}
            <div class="col-h">
              <span class="av" style="--t:{s.tone}">{initials(s.name)}</span>
              <span class="col-n"><strong>{s.short}</strong><small>{s.role}</small></span>
              <span class="occ" title="Ocupación del día"><i style="width:{occ(s.id, day)}%; background:{s.tone}"></i></span>
            </div>
          {/each}
          <div class="gutter">
            {#each hours as h (h)}<span style="top:{y(h)}px" class:near={day === 0 && Math.abs(h - NOW) < 25}>{Math.floor(h / 60)}:00</span>{/each}
            {#if day === 0}<b class="now-t" style="top:{y(NOW)}px">{fmt(NOW)}</b>{/if}
          </div>
          {#each staff as s (s.id)}
            <div class="col">
              <button type="button" class="col-bg" onclick={(e) => newAt(s.id, e)} aria-label="Nueva cita con {s.short}"></button>
              {#each hours as h (h)}<i class="hr" style="top:{y(h)}px"></i><i class="half" style="top:{y(h + 30)}px"></i>{/each}
              {#each dayAppts.filter((a) => a.staff === s.id) as a (a.id)}
                {@const c = client(a.client)}
                {@const inner = dayAppts.some((b) => b.staff === a.staff && b.id !== a.id && live(b) && live(a) && b.start < a.start && overlaps(a, b))}
                <button type="button" class="ap {a.status}" class:inner class:short={duration(a.services) < 45} class:sel={selId === a.id}
                  style="top:{y(a.start)}px; height:{y(a.start + duration(a.services)) - y(a.start) - 2}px; --tone:{tone(a)}"
                  onclick={() => (selId = a.id)} aria-label="{c.name}, {fmt(a.start)}, {statusText[a.status]}">
                  <span class="segs" aria-hidden="true">
                    {#each segments(a) as g, i (i)}<span class="seg {g.kind}" style="flex:{g.min}"></span>{/each}
                  </span>
                  <span class="ap-in">
                    <span class="ap-time">{fmt(a.start)}{#if a.status === 'en-silla'}<b class="pulse"></b>{/if}{#if a.status === 'cobrada'}<Check size={12} />{/if}</span>
                    <strong>{c.name}{#if allergy(c)}<AlertTriangle size={12} />{/if}</strong>
                    <small>{a.services.map((id) => svc(id).name).join(', ')}</small>
                  </span>
                  {#if on('whatsapp') && a.status === 'agendada' && a.wa !== 'confirmo'}<i class="wa" title={waText[a.wa]}></i>{/if}
                </button>
              {/each}
              {#if day === 0}<i class="now" style="top:{y(NOW)}px"></i>{/if}
            </div>
          {/each}
        </div>
      </div>
      <footer class="cal-foot soft">
        <span class="key"><i class="lg-w"></i>Trabajo</span>
        {#if on('pose')}<span class="key"><i class="lg-p"></i>Pose: la estilista puede tomar a otra persona</span>{/if}
        <span class="key"><b class="pulse static"></b>En silla</span>
        <span>Toca un espacio libre para agendar.</span>
      </footer>
    </section>

    <aside class="panel">
      {#if sel}
        {@const c = client(sel.client)}
        <div class="p-head">
          <button type="button" class="ico" onclick={() => (selId = null)} aria-label="Volver al resumen"><X size={17} /></button>
          <span class="chip st-{sel.status}">{statusText[sel.status]}</span>
        </div>
        <div class="profile">
          <span class="av lg" style="--t:{tone(sel)}">{initials(c.name)}</span>
          <h2>{c.name}</h2>
          <p class="soft">{c.phone ? c.phone : 'Sin teléfono'}{isNew(c) ? ', primera visita' : `, clienta desde ${c.since}`}</p>
          <div class="tags">
            {#each c.tags as t (t)}<span class="tag" class:warn={t === 'Alergia'}>{t}</span>{/each}
          </div>
        </div>
        <dl class="stats3">
          <div><dt>Visitas</dt><dd>{c.visits.length}</dd></div>
          <div><dt>Gasto total</dt><dd>{m0(spent(c))}</dd></div>
          <div><dt>Promedio</dt><dd>{m0(c.visits.length ? Math.round(spent(c) / c.visits.length) : 0)}</dd></div>
        </dl>
        <section class="block">
          <h3>Esta cita</h3>
          <p class="when"><Clock size={14} /> {fmt(sel.start)} a {fmt(sel.start + duration(sel.services))} con {who(sel.staff).short}</p>
          <ul class="svc">
            {#each sel.services as id (id)}
              <li>
                <span class="dot" style="background:{catTone[svc(id).cat]}"></span>
                <span><strong>{svc(id).name}</strong><small class="soft">{svc(id).phases.map((p) => (p.kind === 'pose' ? `pose ${p.min}` : `${p.min}`)).join(' + ')} min</small></span>
                <span class="num">{m0(svc(id).price)}</span>
              </li>
            {/each}
          </ul>
          {#if on('whatsapp') && sel.status === 'agendada'}
            <p class="wa-line" class:ok={sel.wa === 'confirmo'}><MessageCircle size={14} /> {waText[sel.wa]}
              {#if sel.wa === 'sin-respuesta'}<button type="button" class="link" onclick={() => remind(sel)}>Recordar</button>{/if}</p>
          {/if}
        </section>
        {#if c.notes || c.formula || sel.note}
          <section class="block">
            <h3>Notas</h3>
            {#if c.notes}<p class="note" class:alert={allergy(c)}>{c.notes}</p>{/if}
            {#if c.formula}<p class="note formula"><Sparkles size={13} /> {c.formula}</p>{/if}
            {#if sel.note}<p class="note">{sel.note}</p>{/if}
          </section>
        {/if}
        <div class="p-acts">
          {#if sel.status === 'agendada'}
            <button type="button" class="btn ghost" onclick={() => (sel.status = 'no-llego')}>No llegó</button>
            <button type="button" class="btn primary" onclick={() => (sel.status = 'llego')}>Registrar llegada</button>
          {:else if sel.status === 'llego'}
            <button type="button" class="btn primary wide" onclick={() => (sel.status = 'en-silla')}>Pasar a la silla</button>
          {:else if sel.status === 'en-silla'}
            <button type="button" class="btn primary wide" onclick={openPay}>Cobrar {m0(price(sel.services))}</button>
          {:else if sel.status === 'no-llego'}
            <button type="button" class="btn ghost wide" onclick={() => (sel.status = 'agendada')}>Deshacer</button>
          {:else}
            <p class="done-line"><CircleCheck size={16} /> Cobrada. Agenda su próxima visita en unas {svc(sel.services[0]).cat === 'color' ? 'seis' : 'cuatro'} semanas.</p>
          {/if}
        </div>
        {#if sel.status === 'agendada'}<button type="button" class="link danger" onclick={() => { appts = appts.filter((a) => a.id !== sel.id); selId = null; flash('Cita cancelada; el espacio quedó libre.'); }}>Cancelar la cita</button>{/if}
      {:else}
        <div class="sum">
          <p class="eyebrow">{day === 0 ? 'Hoy' : 'Ese día'}</p>
          {#if day === 0}
            <p class="money-big">{m0(charged)}<small> de {m0(expected)}</small></p>
            <span class="bar"><i style="width:{expected ? Math.min(100, (charged / expected) * 100) : 0}%"></i></span>
            <p class="soft">cobrado de lo agendado</p>
          {:else}
            <p class="money-big">{m0(dayAppts.filter(live).reduce((s, a) => s + price(a.services), 0))}</p>
            <p class="soft">agendado en servicios</p>
          {/if}
        </div>
        <section class="block">
          <h3>Ocupación</h3>
          <ul class="occ-list">
            {#each staff as s (s.id)}
              <li><span class="av xs" style="--t:{s.tone}">{initials(s.name)}</span><span>{s.short}</span><span class="track"><i style="width:{occ(s.id, day)}%; background:{s.tone}"></i></span><b class="num">{occ(s.id, day)}%</b></li>
            {/each}
          </ul>
        </section>
        {#if on('fila') && day === 0}
          <section class="block">
            <h3>Sin cita <span class="count">{queue.length}</span></h3>
            {#each queue as w (w.id)}
              {@const g = firstGap(w.services, NOW)}
              <div class="walk">
                <span class="av sm" style="--t:{catTone[svc(w.services[0]).cat]}">{initials(w.name)}</span>
                <span class="walk-t">
                  <strong>{w.name}</strong>
                  <small class="soft">{svc(w.services[0]).name}, esperando {NOW - w.since} min</small>
                  {#if g}<small class="hint"><Hourglass size={11} /> {who(g.staff).short} a las {fmt(g.start)}</small>{:else}<small class="bad">Sin lugar hoy</small>{/if}
                </span>
                <button type="button" class="btn ghost sm" onclick={() => seatWalk(w)} disabled={!g}>Asignar</button>
              </div>
            {:else}<p class="soft small">Nadie esperando.</p>{/each}
            <div class="walk-add">
              <input bind:value={walkName} placeholder="Nombre de quien llegó" aria-label="Nombre de quien llegó" onkeydown={(e) => { if (e.key === 'Enter') addWalk(); }} />
              <select bind:value={walkSvc} aria-label="Servicio">{#each services as x (x.id)}<option value={x.id}>{x.name}</option>{/each}</select>
              <button type="button" class="ico solid" onclick={addWalk} disabled={!walkName.trim()} aria-label="Agregar a la fila"><UserPlus size={16} /></button>
            </div>
          </section>
        {/if}
        {#if on('whatsapp')}
          <section class="block">
            <h3>Por confirmar <span class="count">{unconfirmed.length}</span></h3>
            {#each unconfirmed as a (a.id)}
              <div class="walk">
                <span class="av sm" style="--t:{tone(a)}">{initials(client(a.client).name)}</span>
                <span class="walk-t"><strong>{client(a.client).name}</strong><small class="soft">{fmt(a.start)} con {who(a.staff).short}</small></span>
                <button type="button" class="btn ghost sm" onclick={() => remind(a)} disabled={a.wa === 'recordado'}>{a.wa === 'recordado' ? 'Enviado' : 'Recordar'}</button>
              </div>
            {:else}<p class="soft small">Todas confirmaron.</p>{/each}
          </section>
        {/if}
      {/if}
    </aside>

  {:else if view === 'clientes'}
    <section class="page">
      <header class="page-top">
        <div><h1>Clientes</h1><p class="soft">{clients.length} en la cartera, {clients.filter((c) => c.visits.length >= 2).length} frecuentes</p></div>
        <label class="search"><Search size={16} /><span class="sr-only">Buscar</span><input bind:value={cq} placeholder="Buscar por nombre o teléfono" /></label>
      </header>
      <div class="clients">
        <div class="table-card">
          <table>
            <thead><tr><th>Cliente</th><th>Última visita</th><th class="r">Visitas</th><th class="r">Gasto</th><th>Próxima cita</th></tr></thead>
            <tbody>
              {#each clients.filter((c) => !cq.trim() || `${c.name} ${c.phone}`.toLowerCase().includes(cq.trim().toLowerCase())) as c (c.id)}
                {@const nx = nextOf(c.id)}
                <tr class:sel={openClient === c.id} onclick={() => (openClient = c.id)}>
                  <td><button type="button" class="who-cell" onclick={(e) => { e.stopPropagation(); openClient = c.id; }}>
                    <span class="av sm" style="--t:{c.visits.length ? '#46618f' : '#9a6b3c'}">{initials(c.name)}</span>
                    <span><strong>{c.name}</strong><small class="soft">{c.phone || 'Sin teléfono'}</small></span>
                    {#if allergy(c)}<AlertTriangle size={14} class="warn-i" />{/if}
                  </button></td>
                  <td class="soft">{c.visits[0]?.date ?? 'Nueva'}</td>
                  <td class="r num">{c.visits.length}</td>
                  <td class="r num">{m0(spent(c))}</td>
                  <td>{#if nx}<span class="chip soft-chip">{nx.day === 0 ? 'Hoy' : dateOf(nx.day).toLocaleDateString('es-MX', { weekday: 'short', day: 'numeric' })}, {fmt(nx.start)}</span>{:else}<span class="soft">Sin agendar</span>{/if}</td>
                </tr>
              {/each}
            </tbody>
          </table>
        </div>
        {#if cOpen}
          <aside class="card profile-card">
            <span class="av lg" style="--t:#9a6b3c">{initials(cOpen.name)}</span>
            <h2>{cOpen.name}</h2>
            {#if cOpen.phone}<a class="tel" href="tel:{cOpen.phone.replace(/\s/g, '')}"><Phone size={14} /> {cOpen.phone}</a>{/if}
            <dl class="stats3">
              <div><dt>Visitas</dt><dd>{cOpen.visits.length}</dd></div>
              <div><dt>Gasto total</dt><dd>{m0(spent(cOpen))}</dd></div>
              <div><dt>Desde</dt><dd>{cOpen.since}</dd></div>
            </dl>
            <label class="fld">Notas<textarea bind:value={cOpen.notes} rows="2" placeholder="Preferencias, alergias, ocasiones"></textarea></label>
            <label class="fld">Fórmula de color<input bind:value={cOpen.formula} placeholder="Tono, volumen y tiempo" /></label>
            <h3>Historial</h3>
            <ol class="timeline">
              {#each cOpen.visits as v, i (i)}<li><span class="soft">{v.date}</span><span>{v.what}</span><span class="num">{m0(v.cents)}</span></li>{:else}<li class="soft">Todavía no tiene visitas.</li>{/each}
            </ol>
          </aside>
        {/if}
      </div>
    </section>

  {:else}
    <section class="page">
      <header class="page-top"><div><h1>Equipo hoy</h1><p class="soft">Comisión por persona sobre servicios, {PRODUCT_PCT}% sobre productos y propina íntegra.</p></div></header>
      <div class="team">
        {#each team as s (s.id)}
          <article class="card t-card">
            <header>
              <span class="av lg" style="--t:{s.tone}">{initials(s.name)}</span>
              <span><strong>{s.name}</strong><small class="soft">{s.role}, {s.pct}% de comisión</small></span>
            </header>
            <div class="ring" style="--p:{s.occ}; --t:{s.tone}"><span><b>{s.occ}%</b><small>ocupación</small></span></div>
            <dl class="t-dl">
              <div><dt>Servicios cobrados</dt><dd class="num">{s.n}</dd></div>
              <div><dt>Venta de servicios</dt><dd class="num">{m(s.sv)}</dd></div>
              <div><dt>Productos</dt><dd class="num">{m(s.pr)}</dd></div>
              <div><dt>Propinas</dt><dd class="num">{m(s.tp)}</dd></div>
            </dl>
            <footer><span>A pagar hoy</span><strong class="num">{m(s.pay)}</strong></footer>
          </article>
        {/each}
      </div>
    </section>
  {/if}

  {#if paying && sel}
    {@const c = client(sel.client)}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) paying = false; }}>
      <div class="checkout" role="dialog" aria-modal="true" aria-labelledby="co-t">
        <section class="co-l">
          <div class="co-h"><h2 id="co-t">Caja</h2><button type="button" class="ico" onclick={() => (paying = false)} aria-label="Cerrar"><X size={18} /></button></div>
          <p class="soft">{c.name}, atendida por {who(sel.staff).name}</p>
          <h3>Servicios</h3>
          <ul class="svc">
            {#each sel.services as id (id)}<li><span class="dot" style="background:{catTone[svc(id).cat]}"></span><span><strong>{svc(id).name}</strong><small class="soft">{catName[svc(id).cat]}</small></span><span class="num">{m(svc(id).price)}</span></li>{/each}
          </ul>
          <h3>Para llevar a casa</h3>
          <div class="retail">
            {#each retail as r (r.id)}
              <div class="r-item" class:on={(prods[r.id] ?? 0) > 0}>
                <span><strong>{r.name}</strong><small class="soft">{r.size}, {m0(r.price)}</small></span>
                <span class="step">
                  <button type="button" class="ico" onclick={() => (prods[r.id] = Math.max(0, (prods[r.id] ?? 0) - 1))} disabled={!prods[r.id]} aria-label="Quitar {r.name}"><Minus size={14} /></button>
                  <b class="num">{prods[r.id] ?? 0}</b>
                  <button type="button" class="ico" onclick={() => (prods[r.id] = (prods[r.id] ?? 0) + 1)} aria-label="Agregar {r.name}"><Plus size={14} /></button>
                </span>
              </div>
            {/each}
          </div>
          <h3>Descuento</h3>
          <div class="seg">{#each [0, 10, 15] as d (d)}<button type="button" class:on={disc === d} aria-pressed={disc === d} onclick={() => (disc = d)}>{d ? `${d}%` : 'Ninguno'}</button>{/each}</div>
        </section>
        <section class="co-r">
          <p class="eyebrow light">Total a cobrar</p>
          <p class="co-total num">{m(payT.total + tipC)}</p>
          <dl class="co-dl">
            <div><dt>Servicios y productos</dt><dd class="num">{m(payT.gross)}</dd></div>
            {#if payT.discount}<div><dt>Descuento</dt><dd class="num">−{m(payT.discount)}</dd></div>{/if}
            <div><dt>IVA incluido</dt><dd class="num">{m(payT.iva)}</dd></div>
            <div><dt>Propina para {who(sel.staff).short}</dt><dd class="num">{m(tipC)}</dd></div>
          </dl>
          <p class="lbl">Propina</p>
          <div class="seg dark">{#each [0, 10, 15, 20] as p (p)}<button type="button" class:on={tipPct === p} aria-pressed={tipPct === p} onclick={() => (tipPct = p)}>{p ? `${p}%` : 'No'}</button>{/each}</div>
          <p class="lbl">Forma de pago</p>
          <div class="pay-m">
            {#each [['Tarjeta', CreditCard], ['Efectivo', Banknote], ['Transferencia', ArrowRightLeft]] as [k, Icon] (k)}
              {@const I = Icon as typeof CreditCard}
              <button type="button" class:on={method === k} aria-pressed={method === k} onclick={() => (method = k as typeof method)}><I size={17} />{k}</button>
            {/each}
          </div>
          <button type="button" class="btn primary wide big" onclick={pay}><Check size={18} /> Cobrar {m(payT.total + tipC)}</button>
        </section>
      </div>
    </div>
  {/if}

  {#if draft}
    <div class="scrim" role="presentation" onclick={(e) => { if (e.target === e.currentTarget) draft = null; }}>
      <div class="dlg" role="dialog" aria-modal="true" aria-labelledby="nw-t">
        <div class="co-h"><h2 id="nw-t">Nueva cita</h2><button type="button" class="ico" onclick={() => (draft = null)} aria-label="Cerrar"><X size={18} /></button></div>
        <p class="soft">{dateOf(day).toLocaleDateString('es-MX', { weekday: 'long', day: 'numeric', month: 'long' })}</p>
        <div class="who-pick" role="radiogroup" aria-label="Con quién">
          {#each staff as s (s.id)}
            <button type="button" role="radio" aria-checked={draft.staff === s.id} class:on={draft.staff === s.id} onclick={() => { draft!.staff = s.id; draft!.services = draft!.services.filter((id) => svc(id).staff.includes(s.id)); }}>
              <span class="av sm" style="--t:{s.tone}">{initials(s.name)}</span>{s.short}
            </button>
          {/each}
        </div>
        <label class="fld">A las<select bind:value={draft.start}>{#each startOptions as t (t)}<option value={t}>{fmt(t)}</option>{/each}</select></label>
        <h3>Servicios</h3>
        <div class="svc-pick">
          {#each services.filter((x) => x.staff.includes(draft!.staff)) as x (x.id)}
            <button type="button" class:on={draft.services.includes(x.id)} aria-pressed={draft.services.includes(x.id)}
              onclick={() => (draft!.services = draft!.services.includes(x.id) ? draft!.services.filter((v) => v !== x.id) : [...draft!.services, x.id])}>
              <span class="dot" style="background:{catTone[x.cat]}"></span><span>{x.name}<small class="soft">{x.phases.reduce((s, p) => s + p.min, 0)} min, {m0(x.price)}</small></span>
              {#if draft.services.includes(x.id)}<Check size={15} />{/if}
            </button>
          {/each}
        </div>
        {#if draft.services.length}<p class="when"><Clock size={14} /> Termina a las {fmt(draft.start + duration(draft.services))}, {m0(price(draft.services))}</p>{/if}
        {#if dClash}<p class="err" role="alert">{who(draft.staff).short} está trabajando con {client(dClash.client).name.split(' ')[0]} a esa hora. Prueba más tarde o durante su pose.</p>{/if}
        {#if dLate}<p class="err" role="alert">Terminaría después de las {fmt(CLOSE)}, hora de cierre.</p>{/if}
        <h3>Cliente</h3>
        {#if draft.client}
          <div class="picked"><span class="av sm" style="--t:#46618f">{initials(client(draft.client).name)}</span><strong>{client(draft.client).name}</strong><button type="button" class="link" onclick={() => (draft!.client = '')}>Cambiar</button></div>
        {:else}
          <label class="search"><Search size={16} /><span class="sr-only">Buscar cliente</span><input bind:value={clientQ} placeholder="Buscar por nombre o teléfono" /></label>
          {#if matches.length}
            <ul class="matches">{#each matches as c (c.id)}<li><button type="button" onclick={() => (draft!.client = c.id)}><span class="av xs" style="--t:#46618f">{initials(c.name)}</span>{c.name}<small class="soft">{c.phone}</small></button></li>{/each}</ul>
          {:else}
            <div class="two">
              <label class="fld">Nombre<input bind:value={draft.newName} placeholder="Cliente nueva" /></label>
              <label class="fld">WhatsApp<input bind:value={draft.newPhone} inputmode="tel" placeholder="55 0000 0000" /></label>
            </div>
          {/if}
        {/if}
        <button type="button" class="btn primary wide" onclick={saveDraft} disabled={!draft.services.length || !!dClash || dLate || (!draft.client && !draft.newName.trim())}>Agendar</button>
      </div>
    </div>
  {/if}

  {#if toast}<div class="toast" class:ok={toast.tone === 'ok'} role="status">{#if toast.tone === 'ok'}<CircleCheck size={16} />{/if}{toast.text}</div>{/if}
</div>

<style>
  .sal {
    --ui: 'Hanken Grotesk', system-ui, sans-serif; --bad: #b4413c; --wait: #c98a2b; --good: #2f7a55;
    --card: var(--surface); --sunk: color-mix(in srgb, var(--ink) 4%, var(--paper));
    --shadow: 0 1px 2px color-mix(in srgb, var(--ink) 8%, transparent), 0 8px 24px -12px color-mix(in srgb, var(--ink) 22%, transparent);
    position: fixed; inset: 0; display: grid; grid-template-columns: 232px minmax(0, 1fr) 340px; background: var(--paper); color: var(--ink);
    font: 400 0.94rem/1.45 var(--ui); overflow: hidden; -webkit-font-smoothing: antialiased;
  }
  .sal :global(*) { box-sizing: border-box; }
  .num { font-variant-numeric: tabular-nums; }
  .soft { color: var(--muted); }
  .small { font-size: 0.86rem; }
  .bad { color: var(--bad); }
  .r { text-align: right !important; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }
  button, input, select, textarea { font: inherit; color: inherit; }
  input, select, textarea { padding: 0; box-shadow: none !important; }
  button { cursor: pointer; }
  button:disabled { opacity: 0.4; cursor: not-allowed; }
  :is(button, input, select, textarea, a):focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
  h1, h2, .money-big, .co-total, .ring b, .t-card footer strong { font-family: var(--font); font-weight: 400; letter-spacing: -0.01em; }
  h1 { margin: 0; font-size: clamp(1.7rem, 2.4vw, 2.2rem); line-height: 1.1; }
  h1::first-letter { text-transform: uppercase; }
  h2 { margin: 0; font-size: 1.6rem; line-height: 1.15; }
  h3 { display: flex; align-items: center; gap: 0.5rem; margin: 0 0 0.7rem; font-size: 0.82rem; font-weight: 600; letter-spacing: 0.01em; color: var(--muted); }
  .count { padding: 0 0.45rem; border-radius: 99px; background: var(--sunk); color: var(--ink); font-size: 0.75rem; line-height: 1.3rem; }
  .eyebrow { margin: 0; font-size: 0.82rem; font-weight: 600; color: var(--muted); }

  .av { --t: var(--accent); width: 36px; height: 36px; flex: none; display: inline-grid; place-items: center; border-radius: 50%; background: color-mix(in srgb, var(--t) 16%, var(--card)); color: var(--t); font-size: 0.78rem; font-weight: 700; letter-spacing: 0.02em; box-shadow: inset 0 0 0 1px color-mix(in srgb, var(--t) 28%, transparent); }
  .av.sm { width: 30px; height: 30px; font-size: 0.7rem; }
  .av.xs { width: 22px; height: 22px; font-size: 0.6rem; }
  .av.lg { width: 64px; height: 64px; font-size: 1.15rem; }
  .ico { width: 34px; height: 34px; flex: none; display: grid; place-items: center; border: 0; border-radius: 9px; background: none; color: var(--muted); }
  .ico:hover:not(:disabled) { background: var(--sunk); color: var(--ink); }
  .ico.solid { background: var(--ink); color: var(--paper); }
  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 0.45rem; min-height: 40px; padding: 0 1rem; border: 1px solid var(--line); border-radius: 10px; background: var(--card); font-weight: 600; font-size: 0.9rem; white-space: nowrap; transition: background 140ms, border-color 140ms, transform 140ms; }
  .btn.primary { border-color: var(--accent); background: var(--btn-bg); color: var(--btn-fg); box-shadow: 0 6px 16px -8px color-mix(in srgb, var(--accent) 80%, transparent); }
  .btn.primary:hover:not(:disabled) { transform: translateY(-1px); }
  .btn.ghost:hover:not(:disabled) { border-color: color-mix(in srgb, var(--ink) 30%, transparent); }
  .btn.sm { min-height: 32px; padding: 0 0.75rem; font-size: 0.82rem; }
  .btn.wide { width: 100%; }
  .btn.big { min-height: 52px; font-size: 1rem; border-radius: 12px; }
  .link { border: 0; padding: 0; background: none; color: var(--accent); font-weight: 600; text-decoration: underline; text-underline-offset: 3px; }
  .link.danger { display: block; margin: 0.9rem auto 0; color: var(--bad); font-weight: 500; font-size: 0.86rem; }
  .chip { display: inline-flex; align-items: center; gap: 0.3rem; padding: 0.2rem 0.65rem; border-radius: 99px; background: var(--sunk); font-size: 0.78rem; font-weight: 600; }
  .st-en-silla { background: color-mix(in srgb, var(--accent) 16%, var(--card)); color: var(--accent); }
  .st-llego { background: color-mix(in srgb, var(--wait) 16%, var(--card)); color: var(--wait); }
  .st-cobrada { background: color-mix(in srgb, var(--good) 14%, var(--card)); color: var(--good); }
  .st-no-llego { background: color-mix(in srgb, var(--bad) 12%, var(--card)); color: var(--bad); }

  /* ——— Navegación lateral ——— */
  .nav { display: flex; flex-direction: column; gap: 1.4rem; padding: 1rem 0.9rem; border-right: 1px solid var(--line); background: var(--sunk); }
  .nav-back { align-self: flex-start; width: 32px; height: 32px; display: grid; place-items: center; border: 0; border-radius: 8px; background: none; color: var(--muted); }
  .nav-back:hover { background: var(--line); color: var(--ink); }
  .mark { display: flex; align-items: center; gap: 0.7rem; padding: 0 0.3rem; }
  .mark img { width: 38px; height: 38px; object-fit: contain; border-radius: 10px; }
  .mono-mark { width: 38px; height: 38px; display: grid; place-items: center; border-radius: 11px; background: var(--ink); color: var(--paper); font: 400 1.4rem/1 var(--font); }
  .mark-t { display: flex; flex-direction: column; min-width: 0; }
  .mark-t strong { font: 400 1.35rem/1.1 var(--font); }
  .mark-t small { color: var(--muted); font-size: 0.78rem; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .nav nav { display: grid; gap: 2px; }
  .nav nav button { display: flex; align-items: center; gap: 0.7rem; height: 40px; padding: 0 0.75rem; border: 0; border-radius: 10px; background: none; color: var(--muted); font-weight: 500; text-align: left; }
  .nav nav button:hover { color: var(--ink); background: var(--line); }
  .nav nav button.on { background: var(--card); color: var(--ink); box-shadow: var(--shadow); }
  .nav-foot { margin-top: auto; display: grid; gap: 0.9rem; }
  .photo { height: 112px; border-radius: 14px; background: center / cover no-repeat; box-shadow: inset 0 -50px 40px -20px #0006; }
  .nav-user { display: flex; align-items: center; gap: 0.6rem; padding: 0 0.3rem 3.6rem; }
  .nav-user > span:last-child { display: flex; flex-direction: column; font-size: 0.84rem; }
  .nav-user small { color: var(--muted); }

  /* ——— Calendario ——— */
  .cal-wrap { display: flex; flex-direction: column; min-width: 0; min-height: 0; }
  .cal-top { display: grid; grid-template-columns: minmax(0, 1fr) auto; align-items: start; gap: 1rem 1.6rem; padding: 1.3rem 1.6rem 1rem; }
  .cal-top .week { grid-column: 1 / -1; grid-row: 2; justify-content: space-between; padding: 0.3rem; border: 1px solid var(--line); border-radius: 16px; background: var(--card); }
  .cal-top .week li { flex: 1; }
  .cal-top .week button { width: 100%; }
  .title p { margin: 0.25rem 0 0; }
  .week { display: flex; gap: 0.25rem; margin: 0; padding: 0; list-style: none; }
  .week button { width: 52px; display: flex; flex-direction: column; align-items: center; gap: 0.1rem; padding: 0.45rem 0 0.5rem; border: 1px solid transparent; border-radius: 12px; background: none; }
  .week button:hover { background: var(--sunk); }
  .week button.on { border-color: var(--line); background: var(--card); box-shadow: var(--shadow); }
  .week small { color: var(--muted); font-size: 0.72rem; text-transform: capitalize; }
  .week strong { font: 400 1.25rem/1.1 var(--font); }
  .load { display: flex; gap: 2px; height: 4px; }
  .load i { width: 4px; height: 4px; border-radius: 50%; background: var(--accent); }
  .grid-scroll { flex: 1; min-height: 0; overflow: auto; margin: 0 1.2rem; border: 1px solid var(--line); border-radius: 16px 16px 0 0; background: var(--card); box-shadow: var(--shadow); }
  .grid { position: relative; display: grid; grid-template-columns: 58px repeat(var(--cols), minmax(168px, 1fr)); grid-template-rows: auto var(--h); min-width: 760px; }
  .corner, .col-h { position: sticky; top: 0; z-index: 5; background: color-mix(in srgb, var(--card) 92%, transparent); backdrop-filter: blur(8px); border-bottom: 1px solid var(--line); }
  .col-h { display: grid; grid-template-columns: auto minmax(0, 1fr); align-items: center; gap: 0.2rem 0.6rem; padding: 0.8rem 0.9rem 0.7rem; border-left: 1px solid var(--line); }
  .col-n { display: flex; flex-direction: column; min-width: 0; }
  .col-n strong { font-weight: 600; }
  .col-n small { color: var(--muted); font-size: 0.76rem; }
  .occ { grid-column: 1 / -1; height: 3px; margin-top: 0.35rem; border-radius: 2px; background: var(--sunk); overflow: hidden; }
  .occ i { display: block; height: 100%; border-radius: 2px; }
  .gutter { position: relative; grid-row: 2; }
  .gutter span { position: absolute; right: 10px; transform: translateY(-50%); color: var(--muted); font-size: 0.72rem; font-variant-numeric: tabular-nums; }
  .gutter span:first-child { transform: translateY(2px); }
  .col { position: relative; grid-row: 2; border-left: 1px solid var(--line); }
  .col-bg { position: absolute; inset: 0; width: 100%; border: 0; background: none; cursor: copy; }
  .col-bg:hover { background: repeating-linear-gradient(180deg, transparent 0 14px, color-mix(in srgb, var(--accent) 5%, transparent) 14px 15px); }
  .hr, .half { position: absolute; left: 0; right: 0; height: 0; border-top: 1px solid var(--line); pointer-events: none; }
  .half { border-top-style: dashed; opacity: 0.6; }
  .ap { --tone: var(--accent); position: absolute; left: 5px; right: 5px; z-index: 1; display: flex; padding: 0; border: 0; border-radius: 9px; background: color-mix(in srgb, var(--tone) 19%, var(--card)); box-shadow: inset 3px 0 0 var(--tone), 0 1px 2px color-mix(in srgb, var(--ink) 10%, transparent); overflow: hidden; text-align: left; transition: transform 140ms, box-shadow 140ms; }
  .ap:hover { transform: translateY(-1px); box-shadow: inset 3px 0 0 var(--tone), 0 10px 24px -10px color-mix(in srgb, var(--tone) 70%, transparent); z-index: 3; }
  .ap.sel { box-shadow: inset 3px 0 0 var(--tone), 0 0 0 2px var(--tone); z-index: 4; }
  .ap.inner { left: 34%; z-index: 2; box-shadow: inset 3px 0 0 var(--tone), -6px 0 14px -8px color-mix(in srgb, var(--ink) 40%, transparent); }
  .segs { position: absolute; inset: 0; display: flex; flex-direction: column; pointer-events: none; }
  .seg.pose { background: repeating-linear-gradient(135deg, transparent 0 6px, color-mix(in srgb, var(--tone) 18%, transparent) 6px 7px); border-block: 1px dashed color-mix(in srgb, var(--tone) 45%, transparent); }
  .ap.en-silla { background: color-mix(in srgb, var(--tone) 32%, var(--card)); }
  .ap.short .ap-in { flex-direction: row; align-items: center; gap: 0.4rem; padding-top: 0.25rem; }
  .ap.short .ap-in small { display: none; }
  .ap.cobrada { background: var(--sunk); box-shadow: inset 3px 0 0 color-mix(in srgb, var(--ink) 20%, transparent); }
  .ap.cobrada .ap-in { opacity: 0.6; }
  .ap.llego { box-shadow: inset 3px 0 0 var(--tone), 0 0 0 2px color-mix(in srgb, var(--wait) 55%, transparent); }
  .ap.no-llego { background: transparent; box-shadow: inset 0 0 0 1px color-mix(in srgb, var(--bad) 40%, transparent); }
  .ap.no-llego .ap-in { opacity: 0.55; }
  .ap.no-llego strong { text-decoration: line-through; }
  .ap-in { position: relative; display: flex; flex-direction: column; min-width: 0; padding: 0.35rem 0.55rem 0.3rem 0.75rem; }
  .ap-time { display: flex; align-items: center; gap: 0.3rem; font-size: 0.72rem; font-weight: 600; color: var(--tone); font-variant-numeric: tabular-nums; }
  .ap-in strong { display: flex; align-items: center; gap: 0.25rem; font-size: 0.84rem; font-weight: 600; color: color-mix(in srgb, var(--tone) 55%, var(--ink)); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .ap-in strong :global(svg) { color: var(--bad); flex: none; }
  .ap-in small { color: var(--muted); font-size: 0.74rem; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .pulse { width: 7px; height: 7px; border-radius: 50%; background: var(--tone, var(--accent)); box-shadow: 0 0 0 0 var(--tone); animation: pulse 1.8s infinite; }
  .pulse.static { animation: none; background: var(--accent); }
  @keyframes pulse { 70% { box-shadow: 0 0 0 6px transparent; } }
  .wa { position: absolute; top: 7px; right: 7px; width: 8px; height: 8px; border-radius: 50%; background: var(--wait); box-shadow: 0 0 0 2px var(--card); }
  .now { position: absolute; left: -1px; right: 0; z-index: 6; height: 0; border-top: 2px solid var(--bad); pointer-events: none; }
  .now-t { position: absolute; right: 6px; z-index: 7; transform: translateY(-50%); padding: 0.05rem 0.35rem; border-radius: 6px; background: var(--bad); color: #fff; font-size: 0.7rem; font-weight: 700; font-variant-numeric: tabular-nums; }
  .gutter .near { opacity: 0; }
  .cal-foot { display: flex; flex-wrap: wrap; gap: 0.5rem 1.3rem; margin: 0 1.2rem; padding: 0.65rem 1rem; border: 1px solid var(--line); border-top: 0; border-radius: 0 0 16px 16px; background: var(--card); font-size: 0.8rem; margin-bottom: 1rem; }
  .key { display: inline-flex; align-items: center; gap: 0.4rem; }
  .lg-w, .lg-p { width: 18px; height: 10px; border-radius: 3px; background: color-mix(in srgb, var(--accent) 18%, var(--card)); box-shadow: inset 2px 0 0 var(--accent); }
  .lg-p { background: repeating-linear-gradient(135deg, transparent 0 3px, color-mix(in srgb, var(--accent) 30%, transparent) 3px 4px); box-shadow: inset 0 0 0 1px color-mix(in srgb, var(--accent) 40%, transparent); }

  /* ——— Panel ——— */
  .panel { overflow-y: auto; padding: 1.3rem 1.3rem 5rem; border-left: 1px solid var(--line); background: var(--card); }
  .block { padding: 1.2rem 0; border-top: 1px solid var(--line); }
  .sum { padding: 0.4rem 0 1.3rem; }
  .money-big { margin: 0.35rem 0 0.7rem; font-size: 2.6rem; line-height: 1; }
  .money-big small { font-family: var(--ui); font-size: 0.95rem; color: var(--muted); letter-spacing: 0; }
  .bar { display: block; height: 6px; border-radius: 3px; background: var(--sunk); overflow: hidden; }
  .bar i { display: block; height: 100%; border-radius: 3px; background: var(--accent); }
  .sum .soft { margin: 0.45rem 0 0; font-size: 0.84rem; }
  .occ-list { display: grid; gap: 0.6rem; margin: 0; padding: 0; list-style: none; }
  .occ-list li { display: grid; grid-template-columns: auto 62px minmax(0, 1fr) 2.6rem; align-items: center; gap: 0.6rem; font-size: 0.88rem; }
  .track { height: 6px; border-radius: 3px; background: var(--sunk); overflow: hidden; }
  .track i { display: block; height: 100%; border-radius: 3px; }
  .occ-list b { text-align: right; font-weight: 600; }
  .walk { display: grid; grid-template-columns: auto minmax(0, 1fr) auto; align-items: center; gap: 0.7rem; padding: 0.55rem 0; }
  .walk-t { display: flex; flex-direction: column; min-width: 0; }
  .walk-t strong { font-weight: 600; font-size: 0.9rem; }
  .walk-t small { font-size: 0.78rem; }
  .walk-t .hint { display: inline-flex; align-items: center; gap: 0.25rem; color: var(--accent); font-weight: 600; }
  .walk-add { display: grid; grid-template-columns: minmax(0, 1.2fr) minmax(0, 1fr) auto; gap: 0.35rem; margin-top: 0.6rem; }
  .walk-add input, .walk-add select { height: 34px; padding: 0 0.6rem; border: 1px solid var(--line); border-radius: 9px; background: var(--paper); min-width: 0; font-size: 0.84rem; }
  .p-head { display: flex; justify-content: space-between; align-items: center; }
  .profile { display: flex; flex-direction: column; align-items: center; text-align: center; padding: 0.6rem 0 1rem; }
  .profile h2 { margin-top: 0.7rem; }
  .profile p { margin: 0.25rem 0 0; font-size: 0.86rem; }
  .tags { display: flex; flex-wrap: wrap; justify-content: center; gap: 0.3rem; margin-top: 0.6rem; }
  .tag { padding: 0.15rem 0.6rem; border-radius: 99px; border: 1px solid var(--line); font-size: 0.75rem; font-weight: 600; }
  .tag.warn { border-color: color-mix(in srgb, var(--bad) 40%, transparent); color: var(--bad); background: color-mix(in srgb, var(--bad) 8%, transparent); }
  .stats3 { display: grid; grid-template-columns: repeat(3, 1fr); margin: 0 0 0.4rem; border: 1px solid var(--line); border-radius: 12px; }
  .stats3 div { padding: 0.65rem 0.5rem; text-align: center; }
  .stats3 div + div { border-left: 1px solid var(--line); }
  .stats3 dt { color: var(--muted); font-size: 0.74rem; }
  .stats3 dd { margin: 0.1rem 0 0; font: 400 1.15rem/1.2 var(--font); }
  .when { display: flex; align-items: center; gap: 0.4rem; margin: 0 0 0.6rem; font-weight: 500; }
  .svc { margin: 0; padding: 0; list-style: none; }
  .svc li { display: grid; grid-template-columns: auto minmax(0, 1fr) auto; align-items: center; gap: 0.7rem; padding: 0.55rem 0; border-bottom: 1px solid var(--line); }
  .svc li:last-child { border-bottom: 0; }
  .svc li > span:nth-child(2) { display: flex; flex-direction: column; }
  .svc small { font-size: 0.78rem; }
  .dot { width: 8px; height: 8px; border-radius: 50%; }
  .wa-line { display: flex; align-items: center; gap: 0.4rem; margin: 0.6rem 0 0; color: var(--wait); font-size: 0.86rem; font-weight: 500; }
  .wa-line.ok { color: var(--good); }
  .wa-line .link { margin-left: auto; }
  .note { margin: 0 0 0.5rem; padding: 0.6rem 0.8rem; border-radius: 10px; background: var(--sunk); font-size: 0.88rem; }
  .note.alert { background: color-mix(in srgb, var(--bad) 10%, var(--card)); color: var(--bad); font-weight: 600; }
  .note.formula { display: flex; align-items: center; gap: 0.4rem; background: color-mix(in srgb, var(--accent) 10%, var(--card)); }
  .p-acts { display: flex; gap: 0.5rem; padding-top: 1rem; border-top: 1px solid var(--line); }
  .p-acts .btn { flex: 1; }
  .done-line { display: flex; gap: 0.5rem; margin: 0; color: var(--good); font-size: 0.88rem; }

  /* ——— Clientes y equipo ——— */
  .page { grid-column: 2 / -1; overflow-y: auto; padding: 1.6rem 1.8rem 5rem; }
  .page-top { display: flex; flex-wrap: wrap; align-items: flex-end; justify-content: space-between; gap: 1rem; margin-bottom: 1.4rem; }
  .page-top p { margin: 0.3rem 0 0; }
  .search { display: flex; align-items: center; gap: 0.5rem; height: 40px; padding: 0 0.9rem; border: 1px solid var(--line); border-radius: 10px; background: var(--card); color: var(--muted); }
  .search input { flex: 1; min-width: 0; width: 240px; border: 0; outline: none; background: none; color: var(--ink); }
  .clients { display: grid; grid-template-columns: minmax(0, 1fr) 360px; gap: 1.2rem; align-items: start; }
  .table-card, .card { border: 1px solid var(--line); border-radius: 16px; background: var(--card); box-shadow: var(--shadow); }
  .table-card { overflow-x: auto; }
  .table-card table { width: 100%; border-collapse: collapse; }
  .table-card th { padding: 0.8rem 1rem; text-align: left; font-size: 0.78rem; font-weight: 600; color: var(--muted); border-bottom: 1px solid var(--line); white-space: nowrap; }
  .table-card td { padding: 0.7rem 1rem; border-bottom: 1px solid var(--line); white-space: nowrap; }
  .table-card tr:last-child td { border-bottom: 0; }
  .table-card tbody tr { cursor: pointer; transition: background 120ms; }
  .table-card tbody tr:hover, .table-card tr.sel { background: var(--sunk); }
  .who-cell { display: flex; align-items: center; gap: 0.7rem; padding: 0; border: 0; background: none; text-align: left; }
  .who-cell > span:nth-child(2) { display: flex; flex-direction: column; }
  .who-cell small { font-size: 0.78rem; }
  .who-cell :global(.warn-i) { color: var(--bad); }
  .soft-chip { background: color-mix(in srgb, var(--accent) 10%, var(--card)); color: var(--accent); }
  .profile-card { display: flex; flex-direction: column; align-items: center; padding: 1.6rem 1.4rem; text-align: center; }
  .profile-card h2 { margin: 0.7rem 0 0.2rem; }
  .profile-card .stats3 { width: 100%; margin: 1rem 0 0.2rem; }
  .profile-card .fld, .profile-card h3, .profile-card .timeline { width: 100%; text-align: left; }
  .profile-card h3 { margin-top: 1.2rem; }
  .tel { display: inline-flex; align-items: center; gap: 0.35rem; color: var(--accent); text-decoration: none; font-weight: 500; font-size: 0.9rem; }
  .fld { display: flex; flex-direction: column; gap: 0.3rem; margin-top: 0.8rem; color: var(--muted); font-size: 0.8rem; font-weight: 600; }
  .fld input, .fld select, .fld textarea { min-height: 40px; padding: 0.5rem 0.75rem; border: 1px solid var(--line); border-radius: 10px; background: var(--paper); color: var(--ink); font-weight: 400; font-size: 0.92rem; resize: vertical; }
  .timeline { margin: 0; padding: 0; list-style: none; }
  .timeline li { position: relative; display: grid; grid-template-columns: 3.6rem minmax(0, 1fr) auto; gap: 0.6rem; padding: 0.5rem 0 0.5rem 1rem; font-size: 0.88rem; }
  .timeline li::before { content: ''; position: absolute; left: 0; top: 0.95rem; width: 7px; height: 7px; border-radius: 50%; background: var(--accent); }
  .timeline li::after { content: ''; position: absolute; left: 3px; top: 1.5rem; bottom: -0.45rem; border-left: 1px solid var(--line); }
  .timeline li:last-child::after { display: none; }
  .team { display: grid; grid-template-columns: repeat(auto-fill, minmax(250px, 1fr)); gap: 1.1rem; }
  .t-card { display: flex; flex-direction: column; padding: 1.3rem; }
  .t-card header { display: flex; align-items: center; gap: 0.8rem; }
  .t-card header .av.lg { width: 48px; height: 48px; font-size: 0.95rem; }
  .t-card header span:last-child { display: flex; flex-direction: column; }
  .t-card header small { font-size: 0.8rem; }
  .ring { --p: 0; --t: var(--accent); position: relative; align-self: center; width: 132px; height: 132px; margin: 1.3rem 0 1rem; border-radius: 50%; background: conic-gradient(var(--t) calc(var(--p) * 1%), var(--sunk) 0); }
  .ring::before { content: ''; position: absolute; inset: 11px; border-radius: 50%; background: var(--card); }
  .ring span { position: absolute; inset: 0; display: grid; place-content: center; text-align: center; }
  .ring b { font-size: 1.9rem; line-height: 1; }
  .ring small { color: var(--muted); font-size: 0.74rem; }
  .t-dl { margin: 0; }
  .t-dl div { display: flex; justify-content: space-between; padding: 0.35rem 0; font-size: 0.88rem; }
  .t-dl dt { color: var(--muted); }
  .t-dl dd { margin: 0; }
  .t-card footer { display: flex; justify-content: space-between; align-items: baseline; margin-top: 0.8rem; padding-top: 0.9rem; border-top: 1px solid var(--line); font-weight: 600; font-size: 0.86rem; }
  .t-card footer strong { font-size: 1.6rem; color: var(--accent); }

  /* ——— Diálogos ——— */
  .scrim { position: fixed; inset: 0; z-index: 40; display: grid; place-items: center; padding: 1rem; background: color-mix(in srgb, var(--ink) 45%, transparent); backdrop-filter: blur(3px); animation: fade 160ms; }
  @keyframes fade { from { opacity: 0; } }
  .checkout { width: min(100%, 900px); max-height: calc(100vh - 2rem); display: grid; grid-template-columns: minmax(0, 1.25fr) minmax(0, 1fr); overflow: hidden; border-radius: 22px; background: var(--card); box-shadow: 0 40px 90px -20px #0007; animation: rise 200ms ease-out; }
  @keyframes rise { from { transform: translateY(12px); opacity: 0; } }
  .co-l { overflow-y: auto; padding: 1.6rem 1.8rem; }
  .co-l h3 { margin-top: 1.4rem; }
  .co-h { display: flex; justify-content: space-between; align-items: center; }
  .co-l > .soft { margin: 0.2rem 0 0; }
  .retail { display: grid; grid-template-columns: 1fr 1fr; gap: 0.5rem; }
  .r-item { display: flex; flex-direction: column; gap: 0.5rem; padding: 0.75rem 0.8rem; border: 1px solid var(--line); border-radius: 12px; transition: border-color 140ms, background 140ms; }
  .r-item.on { border-color: var(--accent); background: color-mix(in srgb, var(--accent) 6%, var(--card)); }
  .r-item > span:first-child { display: flex; flex-direction: column; font-size: 0.88rem; }
  .r-item small { font-size: 0.76rem; }
  .step { display: inline-flex; align-items: center; gap: 0.2rem; }
  .step b { min-width: 1.4rem; text-align: center; }
  .seg { display: inline-flex; gap: 2px; padding: 3px; border-radius: 11px; background: var(--sunk); }
  .seg button { min-height: 34px; padding: 0 0.9rem; border: 0; border-radius: 8px; background: none; color: var(--muted); font-weight: 600; font-size: 0.85rem; }
  .seg button.on { background: var(--card); color: var(--ink); box-shadow: 0 1px 3px color-mix(in srgb, var(--ink) 18%, transparent); }
  .co-r { display: flex; flex-direction: column; padding: 1.8rem; background: #17151a; color: #f3efe9; }
  .eyebrow.light { color: #a59d93; }
  .co-total { margin: 0.4rem 0 1.2rem; font-size: 3rem; line-height: 1; }
  .co-dl { margin: 0 0 1rem; padding-bottom: 0.9rem; border-bottom: 1px solid #ffffff1f; }
  .co-dl div { display: flex; justify-content: space-between; padding: 0.28rem 0; font-size: 0.88rem; }
  .co-dl dt { color: #a59d93; }
  .co-dl dd { margin: 0; }
  .lbl { margin: 0.9rem 0 0.5rem; color: #a59d93; font-size: 0.8rem; font-weight: 600; }
  .seg.dark { background: #ffffff14; }
  .seg.dark button { color: #cfc8bf; }
  .seg.dark button.on { background: #f3efe9; color: #17151a; }
  .pay-m { display: grid; grid-template-columns: repeat(3, 1fr); gap: 0.4rem; margin-bottom: auto; }
  .pay-m button { display: flex; flex-direction: column; align-items: center; gap: 0.35rem; padding: 0.75rem 0.3rem; border: 1px solid #ffffff24; border-radius: 12px; background: none; color: #cfc8bf; font-size: 0.8rem; font-weight: 600; }
  .pay-m button.on { border-color: #f3efe9; color: #f3efe9; background: #ffffff10; }
  .co-r .btn.primary { margin-top: 1.4rem; }
  .dlg { width: min(100%, 520px); max-height: calc(100vh - 2rem); overflow-y: auto; padding: 1.6rem 1.7rem; border-radius: 20px; background: var(--card); box-shadow: 0 40px 90px -20px #0007; animation: rise 200ms ease-out; }
  .dlg > .soft { margin: 0.2rem 0 1rem; text-transform: capitalize; }
  .dlg h3 { margin-top: 1.2rem; }
  .who-pick { display: grid; grid-template-columns: repeat(4, 1fr); gap: 0.4rem; }
  .who-pick button { display: flex; flex-direction: column; align-items: center; gap: 0.35rem; padding: 0.7rem 0.3rem; border: 1px solid var(--line); border-radius: 12px; background: none; font-size: 0.84rem; font-weight: 600; }
  .who-pick button.on { border-color: var(--accent); background: color-mix(in srgb, var(--accent) 7%, var(--card)); }
  .svc-pick { display: grid; grid-template-columns: 1fr 1fr; gap: 0.4rem; }
  .svc-pick button { display: grid; grid-template-columns: auto minmax(0, 1fr) auto; align-items: center; gap: 0.55rem; padding: 0.65rem 0.75rem; border: 1px solid var(--line); border-radius: 12px; background: none; text-align: left; font-size: 0.88rem; font-weight: 600; }
  .svc-pick button span:nth-child(2) { display: flex; flex-direction: column; }
  .svc-pick small { font-weight: 400; font-size: 0.75rem; }
  .svc-pick button.on { border-color: var(--accent); background: color-mix(in srgb, var(--accent) 7%, var(--card)); color: var(--ink); }
  .svc-pick button.on :global(svg) { color: var(--accent); }
  .dlg .when { margin-top: 0.8rem; color: var(--accent); }
  .err { margin: 0.7rem 0 0; padding: 0.65rem 0.85rem; border-radius: 10px; background: color-mix(in srgb, var(--bad) 10%, var(--card)); color: var(--bad); font-size: 0.88rem; }
  .picked { display: flex; align-items: center; gap: 0.6rem; padding: 0.6rem 0.8rem; border-radius: 12px; background: var(--sunk); }
  .picked .link { margin-left: auto; }
  .matches { margin: 0.4rem 0 0; padding: 0.25rem; list-style: none; border: 1px solid var(--line); border-radius: 12px; }
  .matches button { width: 100%; display: flex; align-items: center; gap: 0.6rem; padding: 0.5rem 0.6rem; border: 0; border-radius: 8px; background: none; text-align: left; }
  .matches button:hover { background: var(--sunk); }
  .matches small { margin-left: auto; }
  .two { display: grid; grid-template-columns: 1fr 1fr; gap: 0.6rem; }
  .dlg > .btn.wide { margin-top: 1.4rem; min-height: 48px; }
  .toast { position: fixed; left: 50%; bottom: 1.4rem; transform: translateX(-50%); z-index: 60; display: inline-flex; align-items: center; gap: 0.5rem; max-width: min(92vw, 560px); padding: 0.75rem 1.15rem; border-radius: 12px; background: var(--ink); color: var(--paper); font-weight: 500; box-shadow: 0 16px 40px -12px #0006; animation: rise 180ms ease-out; }
  .toast.ok :global(svg) { color: #8fd3a8; }

  @media (max-width: 1280px) {
    .sal { grid-template-columns: 72px minmax(0, 1fr) 320px; }
    .mark-t, .nav nav span, .photo, .nav-user > span:last-child { display: none; }
    .nav { align-items: center; padding: 1rem 0.5rem; }
    .nav nav button { width: 48px; justify-content: center; padding: 0; }
    .nav-user { padding: 0 0 3.6rem; }
  }
  @media (max-width: 1000px) {
    /* En pantallas angostas la página entera se desplaza y el calendario conserva una altura útil. */
    .sal { grid-template-columns: minmax(0, 1fr); grid-template-rows: auto auto auto; overflow-y: auto; }
    .cal-wrap { min-height: auto; }
    .grid-scroll { flex: none; height: 70vh; }
    .nav { flex-direction: row; align-items: center; gap: 0.6rem; padding: 0.5rem 0.8rem; border-right: 0; border-bottom: 1px solid var(--line); }
    .nav nav { display: flex; margin-left: auto; }
    .nav-foot { display: none; }
    .panel { border-left: 0; border-top: 1px solid var(--line); overflow: visible; }
    .page { grid-column: 1; }
    .clients { grid-template-columns: minmax(0, 1fr); }
    .checkout { grid-template-columns: minmax(0, 1fr); overflow-y: auto; }
    .co-l { overflow: visible; }
    .cal-top { padding: 1rem 0.9rem 0.8rem; }
    .grid-scroll, .cal-foot { margin-left: 0.6rem; margin-right: 0.6rem; }
  }
  @media (max-width: 600px) {
    .week button { width: 40px; }
    .week { width: 100%; justify-content: space-between; }

    .page { padding: 1.2rem 0.9rem 5rem; }
    .search input { width: 150px; }
    .retail, .svc-pick, .two { grid-template-columns: 1fr; }
    .who-pick { grid-template-columns: repeat(2, 1fr); }
    .panel { padding-bottom: 4.5rem; }
  }
  /* Con un diálogo abierto, el botón flotante de Personalizar no tapa sus acciones. */
  .sal.modal :global(.studio-launcher) { display: none; }
  @media (prefers-reduced-motion: reduce) { .sal :global(*) { animation: none !important; transition: none !important; } }
</style>
