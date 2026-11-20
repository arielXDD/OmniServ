<script lang="ts">
  import { ArrowLeft, Check, Clock } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  // Plantilla "Reservas y citas": servicio, persona, día y hora, datos y confirmación.
  // Servicios, personal y horarios son de ejemplo; en producción vienen de la agenda del negocio.
  interface Props {
    catalog?: any[];
    staff?: any[];
    tenantName?: string;
    onBack?: () => void;
    onClosePortal?: () => void;
  }
  let { onBack, onClosePortal }: Props = $props();
  const handleBack = () => (onBack ? onBack() : onClosePortal?.());

  const featureCatalog = [
    { id: 'especialista', label: 'Paso: elegir especialista' },
    { id: 'instrucciones', label: 'Campo de notas para la cita' },
    { id: 'garantia', label: 'Aviso de cancelación sin costo' },
  ];
  const storageKey = 'omniserv.plantilla.agendar-cliente';
  const defaultLook: Look = {
    font: 'outfit', palette: 'omniserv', ink: '#1b1e24', paper: '#f2f2ee', accent: '#1b1e24',
    radius: 12, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: 'Salón Ámbar',
    tagline: 'Corte, color y peinado · Narvarte',
    logo: '', cover: '',
    features: { especialista: true, instrucciones: true, garantia: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  type Service = { id: string; name: string; minutes: number; price: number; description: string };
  const services: Service[] = [
    { id: 'corte', name: 'Corte y peinado', minutes: 45, price: 380, description: 'Lavado, corte con tijera y peinado con secadora.' },
    { id: 'color', name: 'Color de raíz', minutes: 90, price: 950, description: 'Tinte sin amoniaco en raíz, matiz y peinado.' },
    { id: 'balayage', name: 'Balayage', minutes: 180, price: 2400, description: 'Aclarado a mano alzada, matiz, tratamiento y peinado.' },
    { id: 'tratamiento', name: 'Tratamiento de hidratación', minutes: 50, price: 520, description: 'Mascarilla con calor y sellado de puntas.' },
  ];
  const people = [
    { id: 'any', name: 'Quien esté libre', role: 'La primera hora disponible', initials: '·' },
    { id: 'ana', name: 'Ana Villaseñor', role: 'Corte y color', initials: 'AV' },
    { id: 'diego', name: 'Diego Paredes', role: 'Corte y peinado', initials: 'DP' },
  ];
  const times = ['10:00', '10:45', '11:30', '12:15', '13:30', '15:00', '16:15', '17:30', '18:15'];
  // Horas ocupadas de ejemplo, distintas por día, para que la tira no se vea vacía.
  const busy = (d: number, t: string) => (d * 7 + times.indexOf(t) * 3) % 5 === 0;

  const today = new Date();
  const days = Array.from({ length: 14 }, (_, i) => {
    const d = new Date(today);
    d.setDate(today.getDate() + i);
    return d;
  });
  const dayName = (d: Date, i: number) => (i === 0 ? 'Hoy' : i === 1 ? 'Mañana' : d.toLocaleDateString('es-MX', { weekday: 'short' }).replace('.', ''));
  const closed = (d: Date) => d.getDay() === 1; // lunes cerrado
  const peso = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: 0 });
  const hours = (m: number) => (m >= 60 ? `${Math.floor(m / 60)} h${m % 60 ? ` ${m % 60} min` : ''}` : `${m} min`);

  let service = $state(services[0]);
  let person = $state('any');
  let dayIndex = $state(days.findIndex((d) => !closed(d)));
  let time = $state<string | null>(null);
  let clientName = $state('');
  let clientPhone = $state('');
  let clientEmail = $state('');
  let clientNotes = $state('');
  let errors = $state<Record<string, string>>({});
  let bookingId = $state('');

  const day = $derived(days[dayIndex]);
  const dayLabel = $derived(day.toLocaleDateString('es-MX', { weekday: 'long', day: 'numeric', month: 'long' }));
  const who = $derived(people.find((p) => p.id === person)!);

  function pickDay(i: number) {
    dayIndex = i;
    if (time && busy(i, time)) time = null;
  }
  function confirm(e: SubmitEvent) {
    e.preventDefault();
    const next: Record<string, string> = {};
    if (!time) next.time = 'Elige una hora.';
    if (clientName.trim().length < 2) next.name = 'Escribe tu nombre.';
    if (clientPhone.replace(/\D/g, '').length < 10) next.phone = 'Escribe un teléfono de 10 dígitos.';
    errors = next;
    if (Object.keys(next).length) return;
    bookingId = `AM-${String(dayIndex * 97 + times.indexOf(time!) * 13 + 1040)}`;
  }
  function again() {
    bookingId = '';
    time = null;
    clientNotes = '';
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Outfit:wght@400;500;600&family=Inter+Tight:wght@400;500;600&display=swap" />
</svelte:head>

<div class="ambar" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar agenda de citas" />

  {#if onBack || onClosePortal}
    <div class="demo">
      <button type="button" onclick={handleBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
      <a class="edit-link" href="?editor=citas">Editar este sitio</a>
      <span>Plantilla de ejemplo · Reservas y citas</span>
    </div>
  {/if}

  <header class="nav">
    <div class="wrap nav-row">
      <span class="brand">
        {#if look.logo}<img src={look.logo} alt="" class="brand-logo" />{/if}
        {look.businessName || 'Salón Ámbar'}
      </span>
      <span class="open"><span class="dot" aria-hidden="true"></span>Martes a domingo, 10:00 a 19:00</span>
    </div>
  </header>

  <main class="wrap">
    {#if bookingId}
      <section class="done" aria-labelledby="done-t">
        <span class="mark" aria-hidden="true"><Check size={28} /></span>
        <h1 id="done-t">Tu cita está apartada.</h1>
        <p class="lede">Te mandamos la confirmación por WhatsApp al {clientPhone}. Si necesitas moverla, responde a ese mensaje.</p>
        <dl class="ticket">
          <div><dt>Folio</dt><dd>{bookingId}</dd></div>
          <div><dt>Servicio</dt><dd>{service.name}</dd></div>
          <div><dt>Cuándo</dt><dd>{dayLabel}, {time}</dd></div>
          <div><dt>Con</dt><dd>{who.name}</dd></div>
          <div><dt>Pagas en el salón</dt><dd>{peso(service.price)}</dd></div>
        </dl>
        <button type="button" class="btn lg" onclick={again}>Apartar otra cita</button>
      </section>
    {:else}
      <div class="head">
        <p class="eyebrow">{look.tagline}</p>
        <h1>Aparta tu cita en cuatro pasos.</h1>
      </div>

      <form class="layout" onsubmit={confirm} novalidate>
        <div class="steps">
          <section class="step" aria-labelledby="s1">
            <h2 id="s1"><span>01</span> Servicio</h2>
            <div class="services">
              {#each services as s (s.id)}
                <label class="svc" class:on={service.id === s.id}>
                  <input type="radio" name="servicio" value={s.id} checked={service.id === s.id} onchange={() => (service = s)} />
                  <span class="svc-main">
                    <span class="svc-name">{s.name}</span>
                    <span class="svc-desc">{s.description}</span>
                  </span>
                  <span class="svc-side">
                    <span class="svc-price">{peso(s.price)}</span>
                    <span class="svc-time"><Clock size={13} aria-hidden="true" /> {hours(s.minutes)}</span>
                  </span>
                </label>
              {/each}
            </div>
          </section>

          {#if on('especialista')}
            <section class="step" aria-labelledby="s2">
              <h2 id="s2"><span>02</span> Quién te atiende</h2>
              <div class="people">
                {#each people as p, i (p.id)}
                  <label class="person" class:on={person === p.id}>
                    <input type="radio" name="persona" value={p.id} bind:group={person} />
                    <span class="avatar tone-{i}" aria-hidden="true">{p.initials}</span>
                    <span class="p-text"><span class="p-name">{p.name}</span><span class="p-role">{p.role}</span></span>
                  </label>
                {/each}
              </div>
            </section>
          {/if}

          <section class="step" aria-labelledby="s3">
            <h2 id="s3"><span>{on('especialista') ? '03' : '02'}</span> Día y hora</h2>
            <div class="days" role="radiogroup" aria-label="Día">
              {#each days as d, i (i)}
                <button type="button" role="radio" aria-checked={dayIndex === i} disabled={closed(d)} onclick={() => pickDay(i)}>
                  <span class="d-name">{dayName(d, i)}</span>
                  <span class="d-num">{d.getDate()}</span>
                </button>
              {/each}
            </div>
            <div class="times" role="radiogroup" aria-label="Hora" aria-describedby={errors.time ? 'e-time' : undefined}>
              {#each times as t (t)}
                <button type="button" role="radio" aria-checked={time === t} disabled={busy(dayIndex, t)} onclick={() => { time = t; errors.time = ''; }}>{t}</button>
              {/each}
            </div>
            {#if errors.time}<p id="e-time" class="err">{errors.time}</p>{/if}
          </section>

          <section class="step" aria-labelledby="s4">
            <h2 id="s4"><span>{on('especialista') ? '04' : '03'}</span> Tus datos</h2>
            <div class="fields">
              <label class="field">
                <span>Nombre</span>
                <input bind:value={clientName} autocomplete="name" maxlength="60" aria-invalid={!!errors.name} aria-describedby="e-name" />
                {#if errors.name}<small id="e-name" class="err">{errors.name}</small>{/if}
              </label>
              <label class="field">
                <span>WhatsApp</span>
                <input type="tel" bind:value={clientPhone} autocomplete="tel" inputmode="tel" aria-invalid={!!errors.phone} aria-describedby="e-phone" />
                {#if errors.phone}<small id="e-phone" class="err">{errors.phone}</small>{/if}
              </label>
              <label class="field full">
                <span>Correo <small>opcional</small></span>
                <input type="email" bind:value={clientEmail} autocomplete="email" />
              </label>
              {#if on('instrucciones')}
                <label class="field full">
                  <span>Notas <small>opcional</small></span>
                  <textarea rows="2" bind:value={clientNotes} maxlength="200" placeholder="Alergias, referencia de color, largo que quieres conservar…"></textarea>
                </label>
              {/if}
            </div>
          </section>
        </div>

        <aside class="summary" aria-label="Resumen de la cita">
          <h2>Tu cita</h2>
          <dl>
            <div><dt>Servicio</dt><dd>{service.name}</dd></div>
            <div><dt>Duración</dt><dd>{hours(service.minutes)}</dd></div>
            <div><dt>Día</dt><dd>{dayLabel}</dd></div>
            <div><dt>Hora</dt><dd>{time ?? 'Sin elegir'}</dd></div>
            {#if on('especialista')}<div><dt>Con</dt><dd>{who.name}</dd></div>{/if}
          </dl>
          <p class="total"><span>Pagas en el salón</span><strong>{peso(service.price)}</strong></p>
          <button type="submit" class="btn lg block">Apartar cita</button>
          {#if on('garantia')}<p class="note">Sin anticipo. Puedes cancelar sin costo hasta 2 horas antes.</p>{/if}
        </aside>
      </form>
    {/if}
  </main>

  <footer class="foot">
    <div class="wrap">{look.businessName || 'Salón Ámbar'} · Narvarte, CDMX</div>
  </footer>
</div>

<style>
  .ambar {
    --sans: 'Inter Tight', 'Plus Jakarta Sans', system-ui, sans-serif;
    --soft: color-mix(in srgb, var(--ink) 5%, var(--paper));
    min-height: 100vh;
    background: var(--paper);
    color: var(--ink);
    font-family: var(--sans);
    font-size: 16px;
  }
  .wrap { width: min(1200px, 100% - 64px); margin-inline: auto; }
  h1, h2 { margin: 0; font-family: var(--font); font-weight: 500; letter-spacing: -0.025em; }
  :is(button, input, textarea, label):focus-visible { outline: 2px solid var(--ink); outline-offset: 3px; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }
  .edit-link:hover { background: #333; }

  .nav { border-bottom: 1px solid var(--line); }
  .nav-row { display: flex; align-items: center; justify-content: space-between; gap: 16px; min-height: 68px; }
  .brand { display: inline-flex; align-items: center; gap: 10px; font-family: var(--font); font-size: 1.4rem; font-weight: 600; letter-spacing: -0.02em; }
  .brand-logo { width: 34px; height: 34px; border-radius: 999px; object-fit: cover; }
  .open { display: inline-flex; align-items: center; gap: 8px; font-size: 0.9rem; color: var(--muted); }
  .dot { width: 8px; height: 8px; border-radius: 999px; background: #2f9e62; }

  .head { padding: 56px 0 40px; animation: rise 640ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  .eyebrow { margin: 0 0 14px; font-size: 0.92rem; color: var(--muted); }
  h1 { font-size: clamp(2.4rem, 5vw, 4.2rem); line-height: 1; text-wrap: balance; }
  @keyframes rise { from { opacity: 0; transform: translateY(14px); } to { opacity: 1; transform: none; } }

  .layout { display: grid; grid-template-columns: minmax(0, 8fr) minmax(300px, 4fr); gap: 56px; align-items: start; padding-bottom: 96px; }
  .steps, .step { min-width: 0; }
  .step { padding: 32px 0; border-top: 1px solid var(--ink); }
  .step h2 { display: flex; align-items: baseline; gap: 14px; margin-bottom: 22px; font-size: 1.6rem; }
  .step h2 span { font-family: var(--sans); font-size: 0.85rem; font-weight: 600; color: var(--muted); font-variant-numeric: tabular-nums; }
  input[type='radio'] { position: absolute; opacity: 0; pointer-events: none; }

  .services { display: grid; gap: 8px; }
  .svc {
    display: flex; justify-content: space-between; gap: 24px; padding: 18px 20px; border: 1px solid var(--line); border-radius: var(--radius);
    cursor: pointer; transition: border-color 160ms, background-color 160ms;
  }
  .svc:hover { border-color: color-mix(in srgb, var(--ink) 45%, var(--paper)); }
  .svc.on { border-color: var(--ink); background: var(--surface); box-shadow: inset 0 0 0 1px var(--ink); }
  .svc:has(input:focus-visible), .person:has(input:focus-visible) { outline: 2px solid var(--ink); outline-offset: 2px; }
  .svc-main { display: flex; flex-direction: column; gap: 4px; min-width: 0; }
  .svc-name { font-weight: 600; font-size: 1.05rem; }
  .svc-desc { font-size: 0.92rem; line-height: 1.45; color: var(--muted); }
  .svc-side { display: flex; flex-direction: column; align-items: flex-end; gap: 4px; white-space: nowrap; }
  .svc-price { font-family: var(--font); font-size: 1.25rem; font-weight: 500; font-variant-numeric: tabular-nums; }
  .svc-time { display: inline-flex; align-items: center; gap: 4px; font-size: 0.85rem; color: var(--muted); }

  .people { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 8px; }
  .person {
    display: flex; align-items: center; gap: 12px; padding: 14px 16px; border: 1px solid var(--line); border-radius: var(--radius);
    cursor: pointer; transition: border-color 160ms, background-color 160ms;
  }
  .person:hover { border-color: color-mix(in srgb, var(--ink) 45%, var(--paper)); }
  .person.on { border-color: var(--ink); background: var(--surface); box-shadow: inset 0 0 0 1px var(--ink); }
  .avatar { display: grid; place-items: center; flex: none; width: 44px; height: 44px; border-radius: 999px; font-weight: 600; font-size: 0.9rem; }
  .tone-0 { background: var(--soft); color: var(--muted); font-size: 1.4rem; }
  .tone-1 { background: #e7d6c3; color: #5a3b1d; }
  .tone-2 { background: #d3dccf; color: #2e4128; }
  .p-text { display: flex; flex-direction: column; min-width: 0; }
  .p-name { font-weight: 600; }
  .p-role { font-size: 0.85rem; color: var(--muted); }

  .days { display: grid; grid-auto-flow: column; grid-auto-columns: minmax(64px, 1fr); gap: 6px; overflow-x: auto; padding-bottom: 6px; scrollbar-width: thin; }
  .days button, .times button {
    border: 1px solid var(--line); border-radius: var(--radius); background: transparent; color: var(--ink); font: inherit; cursor: pointer;
    transition: border-color 150ms, background-color 150ms, color 150ms;
  }
  .days button { display: flex; flex-direction: column; align-items: center; gap: 2px; min-height: 68px; padding: 8px 4px; }
  .d-name { font-size: 0.8rem; color: var(--muted); text-transform: capitalize; }
  .d-num { font-family: var(--font); font-size: 1.35rem; font-weight: 500; font-variant-numeric: tabular-nums; }
  .times { display: grid; grid-template-columns: repeat(auto-fill, minmax(92px, 1fr)); gap: 6px; margin-top: 16px; }
  .times button { min-height: 48px; font-variant-numeric: tabular-nums; font-weight: 500; }
  .days button:hover:not(:disabled), .times button:hover:not(:disabled) { border-color: var(--ink); }
  .days button[aria-checked='true'], .times button[aria-checked='true'] { background: var(--ink); border-color: var(--ink); color: var(--paper); }
  .days button[aria-checked='true'] .d-name { color: inherit; opacity: 0.75; }
  .days button:disabled, .times button:disabled { opacity: 0.35; cursor: not-allowed; text-decoration: line-through; }

  .fields { display: grid; grid-template-columns: 1fr 1fr; gap: 16px; }
  .field { display: flex; flex-direction: column; gap: 6px; }
  .field.full { grid-column: 1 / -1; }
  .field > span { font-size: 0.9rem; font-weight: 600; }
  .field small { font-weight: 400; color: var(--muted); }
  .field input, .field textarea {
    width: 100%; min-height: 50px; padding: 12px 14px; border: 1px solid var(--line); border-radius: var(--radius); box-shadow: none;
    background: var(--surface); font: inherit; font-size: 16px; color: var(--ink); resize: vertical;
  }
  .field :is(input, textarea):focus { border-color: var(--ink); box-shadow: none; }
  .err { margin: 6px 0 0; color: #b42318; font-size: 0.88rem; }

  .summary { position: sticky; top: 24px; margin-top: 32px; padding: 28px; background: var(--surface); border: 1px solid var(--line); border-radius: calc(var(--radius) + 4px); }
  .summary h2 { font-size: 1.5rem; margin-bottom: 12px; }
  .summary dl { margin: 0; }
  .summary dl div { display: flex; justify-content: space-between; gap: 16px; padding: 10px 0; border-bottom: 1px solid var(--line); }
  .summary dt { color: var(--muted); }
  .summary dd { margin: 0; font-weight: 500; text-align: right; }
  .total { display: flex; justify-content: space-between; align-items: baseline; margin: 18px 0 20px; }
  .total strong { font-family: var(--font); font-size: 1.9rem; font-weight: 500; font-variant-numeric: tabular-nums; }
  .note { margin: 14px 0 0; font-size: 0.88rem; line-height: 1.5; color: var(--muted); }

  .btn {
    display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 48px; padding: 0 24px;
    border: 1px solid var(--btn-bg); border-radius: 999px; background: var(--btn-bg); color: var(--btn-fg);
    font: 600 1rem/1 var(--sans); cursor: pointer; transition: opacity 160ms, transform 120ms;
  }
  .btn:hover { opacity: 0.86; }
  .btn:active { transform: translateY(1px) scale(0.985); }
  .btn.lg { min-height: 54px; }
  .btn.block { width: 100%; }

  .done { max-width: 640px; padding: 72px 0 96px; animation: rise 500ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  .mark { display: grid; place-items: center; width: 56px; height: 56px; margin-bottom: 24px; border-radius: 999px; background: var(--ink); color: var(--paper); }
  .lede { margin: 18px 0 0; font-size: 1.08rem; line-height: 1.6; color: var(--muted); }
  .ticket { margin: 32px 0; border-top: 1px solid var(--ink); }
  .ticket div { display: flex; justify-content: space-between; gap: 16px; padding: 14px 0; border-bottom: 1px solid var(--line); }
  .ticket dt { color: var(--muted); }
  .ticket dd { margin: 0; font-weight: 500; text-align: right; }

  .foot { padding: 28px 0; border-top: 1px solid var(--line); font-size: 0.88rem; color: var(--muted); }

  @media (max-width: 960px) {
    .wrap { width: calc(100% - 40px); }
    .layout { grid-template-columns: minmax(0, 1fr); gap: 0; }
    .summary { position: static; }
    .people { grid-template-columns: 1fr; }
  }
  @media (max-width: 520px) {
    .wrap { width: calc(100% - 32px); }
    .demo span, .open { display: none; }
    .head { padding: 36px 0 24px; }
    .svc { flex-direction: column; gap: 10px; }
    .svc-side { flex-direction: row; align-items: baseline; gap: 12px; }
    .fields { grid-template-columns: 1fr; }
    .summary { padding: 22px; }
  }
  @media (prefers-reduced-motion: reduce) {
    .head, .done { animation: none; }
    .svc, .person, .days button, .times button, .btn { transition: none; }
  }
</style>
