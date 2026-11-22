<script lang="ts">
  import { ArrowLeft, ArrowRight, Check } from 'lucide-svelte';

  // Plantilla "Sitio de clínica dental": tratamientos con precio y duración, primera visita y cita en línea.
  // Cifras y horarios de ejemplo.
  let { onBack }: { onBack: () => void } = $props();

  const treatments = [
    { id: 'limpieza', name: 'Limpieza y revisión', note: 'Ultrasonido, pulido y revisión con fotografía intraoral.', minutes: 50, price: 850 },
    { id: 'blanqueamiento', name: 'Blanqueamiento', note: 'En consultorio, con guarda para mantenimiento en casa.', minutes: 90, price: 4200 },
    { id: 'resina', name: 'Resina estética', note: 'Del color de tu diente, en una sola cita.', minutes: 60, price: 1100 },
    { id: 'ortodoncia', name: 'Valoración de ortodoncia', note: 'Radiografía panorámica y plan con alineadores o brackets.', minutes: 45, price: 600 },
    { id: 'implante', name: 'Valoración de implante', note: 'Tomografía y presupuesto por escrito.', minutes: 45, price: 900 },
  ];
  const firstVisit = [
    { t: 'Historia y fotos', d: 'Revisamos tu historia clínica y tomamos fotografías intraorales.' },
    { t: 'Diagnóstico', d: 'Te mostramos en pantalla lo que vemos, sin términos técnicos.' },
    { t: 'Plan por escrito', d: 'Sales con el plan, el número de citas y el precio cerrado.' },
  ];
  const faqs = [
    { q: '¿Atienden a niños?', a: 'Sí, desde los 4 años, con odontopediatra los martes y jueves.' },
    { q: '¿Puedo pagar a meses?', a: 'Sí, de 3 a 12 meses sin intereses con tarjetas participantes en tratamientos desde $3,000.' },
    { q: '¿Dan factura?', a: 'Sí. Al pagar te pedimos tu RFC y la factura llega a tu correo el mismo día.' },
    { q: '¿Qué pasa si llego tarde?', a: 'Te esperamos 15 minutos; después reprogramamos sin costo.' },
  ];
  const allTimes = ['9:00', '10:00', '11:00', '12:00', '13:00', '16:00', '17:00', '18:00'];

  // Próximos 6 días hábiles (sin domingo), a partir de mañana.
  const days: Date[] = [];
  for (let d = new Date(); days.length < 6; ) {
    d = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1);
    if (d.getDay() !== 0) days.push(d);
  }
  const dayName = (d: Date) => d.toLocaleDateString('es-MX', { weekday: 'short' }).replace('.', '');
  const longDate = (d: Date) => d.toLocaleDateString('es-MX', { weekday: 'long', day: 'numeric', month: 'long' });
  // Horas ya ocupadas: fijas por día para que la demo sea estable.
  const taken = (i: number, t: string) => (i * 3 + allTimes.indexOf(t)) % 4 === 0 || (days[i].getDay() === 6 && allTimes.indexOf(t) > 3);

  let treatment = $state('limpieza');
  let dayIdx = $state(0);
  let time = $state<string | null>(null);
  let name = $state('');
  let phone = $state('');
  let errors = $state<Record<string, string>>({});
  let folio = $state<string | null>(null);

  const chosen = $derived(treatments.find((t) => t.id === treatment)!);
  const money = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: 0 });

  function pickTreatment(id: string) {
    treatment = id;
    folio = null;
    document.getElementById('cita')?.scrollIntoView({ behavior: 'smooth' });
  }
  function submit(e: SubmitEvent) {
    e.preventDefault();
    const next: Record<string, string> = {};
    if (!time) next.time = 'Elige una hora.';
    if (name.trim().length < 2) next.name = 'Escribe tu nombre.';
    if (phone.replace(/\D/g, '').length !== 10) next.phone = 'Escribe un celular de 10 dígitos.';
    errors = next;
    folio = Object.keys(next).length ? null : `ALB-${String(4100 + dayIdx * 17 + allTimes.indexOf(time!)).padStart(4, '0')}`;
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Newsreader:ital,opsz,wght@0,6..72,300..500;1,6..72,300..400&family=Manrope:wght@400;500;600;700&display=swap" />
</svelte:head>

<div class="alba">
  <div class="demo">
    <button type="button" onclick={onBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
    <a class="edit-link" href="?editor=dental">Editar este sitio</a>
    <span>Plantilla de ejemplo · Sitio de clínica dental</span>
  </div>

  <header class="nav">
    <div class="wrap nav-row">
      <a class="logo" href="#inicio"><span class="mark" aria-hidden="true"></span>Alba <em>Dental</em></a>
      <nav aria-label="Secciones">
        <a href="#tratamientos">Tratamientos</a>
        <a href="#primera">Primera visita</a>
        <a href="#preguntas">Preguntas</a>
      </nav>
      <a class="btn" href="#cita">Agenda tu cita</a>
    </div>
  </header>

  <main>
    <section class="hero" id="inicio">
      <div class="wrap hero-grid">
        <div class="hero-copy">
          <p class="tag">Odontología general y estética · Polanco</p>
          <h1>Tu sonrisa, con calma <em>y con un plan claro.</em></h1>
          <p class="lede">Consultorios privados, diagnóstico con fotografía y precio cerrado antes de empezar. Sin sorpresas en la cuenta.</p>
          <div class="actions">
            <a class="btn lg" href="#cita">Agenda tu cita <ArrowRight size={18} aria-hidden="true" /></a>
            <a class="link" href="#tratamientos">Ver tratamientos y precios</a>
          </div>
        </div>
        <div class="hero-media">
          <figure class="photo main"><img src="/plantillas/fotos/dental-sillon.webp" alt="Consultorio con sillón dental, monitor y gabinetes de madera" width="1600" height="1200" /></figure>
          <div class="hero-card">
            <span class="dot" aria-hidden="true"></span>
            <div><strong>Mañana hay 5 horarios libres</strong><small>Respuesta por WhatsApp en menos de 1 hora</small></div>
          </div>
        </div>
      </div>
      <div class="wrap trust">
        <div><strong>12 años</strong><span>en la misma esquina</span></div>
        <div><strong>4.9 / 5</strong><span>en 380 reseñas</span></div>
        <div><strong>3 a 12 MSI</strong><span>en tratamientos</span></div>
        <div><strong>Factura</strong><span>el mismo día</span></div>
      </div>
    </section>

    <section class="treat" id="tratamientos" aria-labelledby="treat-t">
      <div class="wrap">
        <div class="head">
          <h2 id="treat-t">Tratamientos y precios</h2>
          <p>Precios de referencia por pieza o sesión. El plan final lo recibes por escrito después del diagnóstico.</p>
        </div>
        <ul class="list">
          {#each treatments as t (t.id)}
            <li>
              <button type="button" class:on={treatment === t.id} onclick={() => pickTreatment(t.id)}>
                <span class="t-name">{t.name}</span>
                <span class="t-note">{t.note}</span>
                <span class="t-min">{t.minutes} min</span>
                <span class="t-price">{money(t.price)}</span>
                <span class="t-go" aria-hidden="true"><ArrowRight size={18} /></span>
              </button>
            </li>
          {/each}
        </ul>
      </div>
    </section>

    <section class="first" id="primera" aria-labelledby="first-t">
      <div class="wrap first-grid">
        <div class="first-photos">
          <figure class="photo tall"><img src="/plantillas/fotos/dental-rayosx.webp" alt="Equipo de radiografía panorámica en una sala blanca" loading="lazy" /></figure>
          <figure class="photo tall offset"><img src="/plantillas/fotos/dental-instrumental.webp" alt="Charola con instrumental dental esterilizado" loading="lazy" /></figure>
        </div>
        <div>
          <p class="kicker">Primera visita · {money(600)}</p>
          <h2 id="first-t">Una hora para entender qué necesitas, y qué no.</h2>
          <ol class="steps">
            {#each firstVisit as s, i (s.t)}
              <li><span class="num">{i + 1}</span><div><h3>{s.t}</h3><p>{s.d}</p></div></li>
            {/each}
          </ol>
        </div>
      </div>
    </section>

    <section class="cita" id="cita" aria-labelledby="cita-t">
      <div class="wrap cita-grid">
        <div class="cita-intro">
          <h2 id="cita-t">Agenda tu cita</h2>
          <p>Elige tratamiento, día y hora. Te confirmamos por WhatsApp; puedes cambiarla sin costo hasta 24 horas antes.</p>
          <div class="summary" aria-live="polite">
            <span>Tu cita</span>
            <strong>{chosen.name}</strong>
            <small>{longDate(days[dayIdx])}{time ? ` · ${time} h` : ''} · {chosen.minutes} min · {money(chosen.price)}</small>
          </div>
        </div>
        <form onsubmit={submit} novalidate>
          <label class="field">
            <span>Tratamiento</span>
            <select bind:value={treatment} onchange={() => (folio = null)}>
              {#each treatments as t (t.id)}<option value={t.id}>{t.name} · {t.minutes} min</option>{/each}
            </select>
          </label>
          <fieldset>
            <legend>Día</legend>
            <div class="days">
              {#each days as d, i (d.getTime())}
                <label class:on={dayIdx === i}>
                  <input type="radio" name="dia" value={i} bind:group={dayIdx} onchange={() => { time = null; folio = null; }} />
                  <small>{dayName(d)}</small><strong>{d.getDate()}</strong>
                </label>
              {/each}
            </div>
          </fieldset>
          <fieldset>
            <legend>Hora</legend>
            <div class="times">
              {#each allTimes as t (t)}
                {@const busy = taken(dayIdx, t)}
                <label class:on={time === t} class:busy>
                  <input type="radio" name="hora" value={t} bind:group={time} disabled={busy} onchange={() => (folio = null)} />
                  {t}
                </label>
              {/each}
            </div>
            {#if errors.time}<small class="err">{errors.time}</small>{/if}
          </fieldset>
          <div class="two">
            <label class="field">
              <span>Nombre</span>
              <input bind:value={name} autocomplete="name" maxlength="60" aria-invalid={!!errors.name} aria-describedby="e-name" />
              {#if errors.name}<small id="e-name" class="err">{errors.name}</small>{/if}
            </label>
            <label class="field">
              <span>Celular (WhatsApp)</span>
              <input bind:value={phone} type="tel" autocomplete="tel" inputmode="numeric" maxlength="14" aria-invalid={!!errors.phone} aria-describedby="e-phone" />
              {#if errors.phone}<small id="e-phone" class="err">{errors.phone}</small>{/if}
            </label>
          </div>
          <button class="btn lg block" type="submit">Confirmar cita</button>
          {#if folio}
            <p class="ok" role="status"><Check size={18} aria-hidden="true" /> <span>Listo, <strong>{name.trim().split(' ')[0]}</strong>. Tu cita <strong>{folio}</strong> quedó para el {longDate(days[dayIdx])} a las {time} h. Te escribimos al {phone}.</span></p>
          {/if}
        </form>
      </div>
    </section>

    <section class="faq" id="preguntas" aria-labelledby="faq-t">
      <div class="wrap faq-grid">
        <h2 id="faq-t">Preguntas frecuentes</h2>
        <div>
          {#each faqs as f (f.q)}
            <details><summary>{f.q}</summary><p>{f.a}</p></details>
          {/each}
        </div>
      </div>
    </section>
  </main>

  <footer class="foot">
    <div class="wrap foot-grid">
      <span class="logo"><span class="mark" aria-hidden="true"></span>Alba <em>Dental</em></span>
      <p>Homero 418, piso 2, Polanco. Estacionamiento con valet.</p>
      <p>Lunes a viernes 9:00 a 19:00 · Sábado 9:00 a 14:00</p>
      <p class="credits">Fotos: Harrison Keely (CC BY 4.0) e Infrogmation (CC BY-SA 4.0), vía Wikimedia Commons. Responsable sanitario: C.D. de ejemplo, céd. prof. 0000000.</p>
    </div>
  </footer>
</div>

<style>
  .alba {
    --bg: #f4f6f4;
    --bg-2: #e7eeeb;
    --ink: #0f2524;
    --ink-2: #4e6461;
    --line: #cfdcd8;
    --accent: #1f7a74;
    --serif: 'Newsreader', Georgia, serif;
    --sans: 'Manrope', system-ui, sans-serif;
    min-height: 100vh;
    background: var(--bg);
    color: var(--ink);
    font-family: var(--sans);
    font-size: 16px;
  }
  .wrap { width: min(1200px, 100% - 64px); margin-inline: auto; }
  a { color: inherit; }
  h1, h2, h3 { margin: 0; font-family: var(--serif); font-weight: 400; letter-spacing: -0.015em; }
  em { font-style: italic; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover, .edit-link:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }

  .nav { position: sticky; top: 0; z-index: 20; background: color-mix(in srgb, var(--bg) 88%, transparent); backdrop-filter: blur(12px); border-bottom: 1px solid var(--line); }
  .nav-row { display: flex; align-items: center; gap: 40px; min-height: 68px; }
  .logo { display: inline-flex; align-items: center; gap: 10px; font-family: var(--serif); font-size: 1.45rem; text-decoration: none; }
  .logo em { color: var(--accent); }
  .mark { width: 22px; height: 22px; border-radius: 50%; background: radial-gradient(circle at 35% 35%, #fff 0 22%, var(--accent) 23%); }
  .nav nav { display: flex; gap: 32px; margin-left: auto; font-weight: 500; font-size: 0.95rem; }
  .nav nav a, .link { text-decoration: none; color: var(--ink-2); transition: color 160ms; }
  .nav nav a:hover, .link:hover { color: var(--ink); }

  .btn {
    display: inline-flex; align-items: center; justify-content: center; gap: 10px; min-height: 44px; padding: 0 20px;
    border: 0; border-radius: 999px; background: var(--ink); color: #fff;
    font: 600 0.95rem/1 var(--sans); text-decoration: none; cursor: pointer; transition: background-color 160ms, transform 120ms;
  }
  .btn:hover { background: var(--accent); }
  .btn:active { transform: translateY(1px); }
  .btn.lg { min-height: 54px; padding: 0 28px; font-size: 1rem; }
  .btn.block { width: 100%; }
  .btn :global(svg) { transition: transform 200ms; }
  .btn:hover :global(svg) { transform: translateX(3px); }
  :is(a, button, input, select, summary):focus-visible { outline: 2px solid var(--accent); outline-offset: 3px; }

  .photo { margin: 0; overflow: hidden; border-radius: 20px; background: var(--bg-2); }
  .photo img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 800ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .photo:hover img { transform: scale(1.03); }

  .hero { padding: 72px 0 0; }
  .hero-grid { display: grid; grid-template-columns: 6fr 6fr; gap: 64px; align-items: center; }
  .hero-copy { animation: rise 800ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  .tag { margin: 0 0 22px; font-size: 0.82rem; font-weight: 600; letter-spacing: 0.08em; text-transform: uppercase; color: var(--accent); }
  h1 { font-size: clamp(2.8rem, 5.6vw, 5.2rem); line-height: 1; font-weight: 300; text-wrap: balance; }
  h1 em { color: var(--ink-2); }
  .lede { margin: 26px 0 0; max-width: 30rem; font-size: 1.1rem; line-height: 1.65; color: var(--ink-2); }
  .actions { display: flex; flex-wrap: wrap; align-items: center; gap: 28px; margin-top: 36px; }
  .link { font-weight: 600; border-bottom: 1px solid var(--line); padding-bottom: 2px; }
  .hero-media { position: relative; animation: appear 1100ms ease 120ms both; }
  .hero-media .main { aspect-ratio: 4 / 4.4; border-radius: 28px; }
  .hero-card {
    position: absolute; left: -32px; bottom: 32px; display: flex; gap: 12px; align-items: center; padding: 16px 20px;
    background: #fff; border-radius: 16px; box-shadow: 0 18px 40px -18px rgba(15, 37, 36, 0.35);
  }
  .hero-card strong { display: block; font-size: 0.95rem; }
  .hero-card small { color: var(--ink-2); font-size: 0.82rem; }
  .dot { width: 10px; height: 10px; border-radius: 50%; background: #2fb27a; box-shadow: 0 0 0 6px #2fb27a22; }
  .trust { display: grid; grid-template-columns: repeat(4, 1fr); margin-top: 72px; border-top: 1px solid var(--line); }
  .trust div { padding: 24px 0; }
  .trust div + div { padding-left: 24px; border-left: 1px solid var(--line); }
  .trust strong { display: block; font-family: var(--serif); font-size: 1.7rem; font-weight: 400; }
  .trust span { color: var(--ink-2); font-size: 0.9rem; }
  @keyframes rise { from { opacity: 0; transform: translateY(14px); } to { opacity: 1; transform: none; } }
  @keyframes appear { from { opacity: 0; transform: scale(0.985); } to { opacity: 1; transform: none; } }

  section h2 { font-size: clamp(2.1rem, 3.6vw, 3.2rem); line-height: 1.05; }
  .treat, .first, .cita, .faq { padding: 104px 0; }
  .treat { background: #fff; }
  .head { display: grid; grid-template-columns: 6fr 5fr; gap: 64px; align-items: end; margin-bottom: 40px; }
  .head p { margin: 0; color: var(--ink-2); line-height: 1.6; }

  .list { list-style: none; margin: 0; padding: 0; border-top: 1px solid var(--line); }
  .list button {
    display: grid; grid-template-columns: 4fr 6fr 1.4fr 1.6fr 32px; gap: 24px; align-items: center; width: 100%; padding: 26px 12px;
    border: 0; border-bottom: 1px solid var(--line); background: none; color: inherit; font: inherit; text-align: left; cursor: pointer;
    transition: background-color 200ms, padding 260ms cubic-bezier(0.2, 0.7, 0.2, 1);
  }
  .list button:hover, .list button.on { background: var(--bg); padding-inline: 24px; }
  .t-name { font-family: var(--serif); font-size: 1.55rem; }
  .t-note { color: var(--ink-2); line-height: 1.5; font-size: 0.95rem; }
  .t-min { color: var(--ink-2); font-size: 0.9rem; }
  .t-price { font-weight: 600; font-variant-numeric: tabular-nums; }
  .t-go { color: var(--accent); opacity: 0; transform: translateX(-6px); transition: opacity 200ms, transform 200ms; }
  .list button:hover .t-go, .list button.on .t-go { opacity: 1; transform: none; }

  .first-grid { display: grid; grid-template-columns: 5fr 6fr; gap: 80px; align-items: center; }
  .first-photos { display: grid; grid-template-columns: 1fr 1fr; gap: 16px; }
  .tall { aspect-ratio: 3 / 4; }
  .offset { margin-top: 64px; }
  .kicker { margin: 0 0 16px; font-weight: 600; color: var(--accent); }
  .steps { list-style: none; margin: 36px 0 0; padding: 0; display: grid; gap: 4px; }
  .steps li { display: grid; grid-template-columns: 56px 1fr; gap: 16px; padding: 20px 0; border-top: 1px solid var(--line); }
  .num { display: grid; place-items: center; width: 40px; height: 40px; border-radius: 50%; border: 1px solid var(--accent); color: var(--accent); font-weight: 600; }
  .steps h3 { font-size: 1.4rem; }
  .steps p { margin: 6px 0 0; color: var(--ink-2); line-height: 1.55; }

  .cita { background: var(--ink); color: #eef4f2; }
  .cita-grid { display: grid; grid-template-columns: 5fr 7fr; gap: 72px; align-items: start; }
  .cita-intro > p { margin: 18px 0 32px; color: #a9bfba; line-height: 1.65; }
  .summary { display: grid; gap: 6px; padding: 24px; border-radius: 18px; border: 1px solid #2c4744; }
  .summary span { font-size: 0.8rem; letter-spacing: 0.08em; text-transform: uppercase; color: #7fd1c5; }
  .summary strong { font-family: var(--serif); font-size: 1.7rem; font-weight: 400; }
  .summary small { color: #a9bfba; line-height: 1.5; font-size: 0.92rem; }
  form { display: grid; gap: 22px; padding: 32px; border-radius: 24px; background: var(--bg); color: var(--ink); }
  fieldset { margin: 0; padding: 0; border: 0; }
  legend, .field span { margin-bottom: 10px; font-size: 0.85rem; font-weight: 600; }
  .days { display: grid; grid-template-columns: repeat(6, 1fr); gap: 8px; }
  .times { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; }
  .days label, .times label {
    position: relative; display: grid; place-items: center; min-height: 48px; padding: 8px 4px; border: 1px solid var(--line); border-radius: 12px;
    background: #fff; font-weight: 600; cursor: pointer; transition: border-color 150ms, background-color 150ms, color 150ms;
  }
  .days small { font-size: 0.75rem; font-weight: 500; color: var(--ink-2); text-transform: capitalize; }
  .days strong { font-size: 1.2rem; }
  :is(.days, .times) label:hover { border-color: var(--accent); }
  :is(.days, .times) label.on { background: var(--accent); border-color: var(--accent); color: #fff; }
  .days label.on small { color: #d8f1ec; }
  .times label.busy { background: transparent; color: #9fb0ad; text-decoration: line-through; cursor: not-allowed; }
  :is(.days, .times) input { position: absolute; opacity: 0; pointer-events: none; }
  :is(.days, .times) label:has(input:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }
  .two { display: grid; grid-template-columns: 1fr 1fr; gap: 16px; }
  .field { display: flex; flex-direction: column; }
  .field input, .field select {
    min-height: 50px; padding: 0 14px; border: 1px solid var(--line); border-radius: 12px; background: #fff; font: inherit; font-size: 16px; color: var(--ink);
  }
  .field :is(input, select):focus { border-color: var(--accent); outline: none; }
  .err { display: block; margin-top: 6px; color: #a3302a; font-size: 0.86rem; }
  .ok { display: flex; gap: 10px; align-items: flex-start; margin: 0; padding: 16px; border-radius: 14px; background: #dff1ea; color: #134e3f; line-height: 1.5; }
  .ok :global(svg) { flex: none; margin-top: 2px; }

  .faq-grid { display: grid; grid-template-columns: 4fr 7fr; gap: 64px; }
  details { border-top: 1px solid var(--line); }
  details:last-child { border-bottom: 1px solid var(--line); }
  summary { display: flex; justify-content: space-between; gap: 16px; padding: 22px 0; font-family: var(--serif); font-size: 1.3rem; cursor: pointer; list-style: none; }
  summary::-webkit-details-marker { display: none; }
  summary::after { content: '+'; color: var(--accent); font-family: var(--sans); transition: transform 200ms; }
  details[open] summary::after { transform: rotate(45deg); }
  details p { margin: 0 0 22px; max-width: 40rem; color: var(--ink-2); line-height: 1.6; }

  .foot { padding: 48px 0; border-top: 1px solid var(--line); font-size: 0.9rem; color: var(--ink-2); }
  .foot-grid { display: grid; grid-template-columns: 3fr 4fr 4fr; gap: 16px 40px; align-items: baseline; }
  .foot p { margin: 0; line-height: 1.5; }
  .foot .logo { color: var(--ink); }
  .credits { grid-column: 1 / -1; padding-top: 20px; border-top: 1px solid var(--line); font-size: 0.8rem; }

  @media (max-width: 960px) {
    .wrap { width: calc(100% - 40px); }
    .nav nav { display: none; }
    .nav .btn { margin-left: auto; }
    .hero { padding-top: 40px; }
    .hero-grid, .head, .first-grid, .cita-grid, .faq-grid, .foot-grid { grid-template-columns: 1fr; gap: 32px; }
    .hero-card { left: 16px; bottom: 16px; }
    .trust { grid-template-columns: 1fr 1fr; margin-top: 40px; }
    .trust div:nth-child(3) { padding-left: 0; border-left: 0; }
    .treat, .first, .cita, .faq { padding: 72px 0; }
    .list button { grid-template-columns: 1fr auto; row-gap: 6px; }
    .t-note { grid-column: 1 / -1; }
    .t-go { display: none; }
    .offset { margin-top: 32px; }
    form { padding: 22px; }
  }
  @media (max-width: 480px) {
    .wrap { width: calc(100% - 32px); }
    .demo span { display: none; }
    .nav .btn { padding: 0 14px; font-size: 0.85rem; }
    .actions .btn { width: 100%; }
    .days { grid-template-columns: repeat(3, 1fr); }
    .times { grid-template-columns: repeat(2, 1fr); }
    .two { grid-template-columns: 1fr; }
  }
  @media (prefers-reduced-motion: reduce) {
    .hero-copy, .hero-media { animation: none; }
    .photo img, .list button, .btn, .t-go { transition: none; }
    .photo:hover img { transform: none; }
  }
</style>
