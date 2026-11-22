<script lang="ts">
  import { ArrowLeft, ArrowRight, Check } from 'lucide-svelte';

  // Plantilla "Sitio de despacho contable": servicios, calculadora de iguala mensual, calendario fiscal y diagnóstico.
  // Tarifas de ejemplo; no es asesoría fiscal.
  let { onBack }: { onBack: () => void } = $props();

  const regimes = [
    { id: 'resico', name: 'RESICO persona física', base: 900 },
    { id: 'actividad', name: 'Actividad empresarial', base: 1500 },
    { id: 'arrendamiento', name: 'Arrendamiento', base: 1100 },
    { id: 'moral', name: 'Persona moral', base: 3800 },
  ];
  const services = [
    { n: '01', t: 'Contabilidad mensual', d: 'Registro, conciliación bancaria y declaraciones de ISR e IVA a tiempo.' },
    { n: '02', t: 'Nómina e IMSS', d: 'Recibos timbrados, altas y bajas, cuotas obrero-patronales e INFONAVIT.' },
    { n: '03', t: 'Declaración anual', d: 'Deducciones personales revisadas una por una para que pagues lo justo.' },
    { n: '04', t: 'Defensa ante el SAT', d: 'Respuesta a requerimientos, cartas invitación y aclaraciones.' },
  ];
  const deadlines = [
    { day: '17', t: 'Pagos provisionales', d: 'ISR, IVA y retenciones del mes anterior.' },
    { day: '17', t: 'Cuotas IMSS', d: 'Pago mensual de cuotas obrero-patronales.' },
    { day: '30 abr', t: 'Anual personas físicas', d: 'Con deducciones personales del año.' },
    { day: '31 mar', t: 'Anual personas morales', d: 'Y la constancia de sueldos de tus empleados.' },
  ];

  let regime = $state('actividad');
  let invoices = $state(40);
  let employees = $state(3);
  let annual = $state(true);
  let name = $state('');
  let email = $state('');
  let errors = $state<Record<string, string>>({});
  let sent = $state(false);

  // Iguala = base del régimen + tramos por volumen de facturas + nómina por empleado (+ anual prorrateada).
  const fee = $derived.by(() => {
    const r = regimes.find((x) => x.id === regime)!;
    const inv = Math.max(0, invoices - 20) * 12;
    const pay = employees * 180;
    const yr = annual ? Math.round((regime === 'moral' ? 6000 : 2400) / 12) : 0;
    return { base: r.base, inv, pay, yr, total: r.base + inv + pay + yr };
  });
  const money = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: 0 });

  function submit(e: SubmitEvent) {
    e.preventDefault();
    const next: Record<string, string> = {};
    if (name.trim().length < 2) next.name = 'Escribe tu nombre o el de tu empresa.';
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email.trim())) next.email = 'Escribe un correo válido.';
    errors = next;
    sent = !Object.keys(next).length;
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces:ital,opsz,wght@0,9..144,300..600;1,9..144,300..500&family=IBM+Plex+Sans:wght@400;500;600&family=IBM+Plex+Mono:wght@500&display=swap" />
</svelte:head>

<div class="cifra">
  <div class="demo">
    <button type="button" onclick={onBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
    <a class="edit-link" href="?editor=contable">Editar este sitio</a>
    <span>Plantilla de ejemplo · Sitio de despacho contable</span>
  </div>

  <header class="nav">
    <div class="wrap nav-row">
      <a class="logo" href="#inicio">Cifra<span>&amp;</span>Asociados</a>
      <nav aria-label="Secciones">
        <a href="#servicios">Servicios</a>
        <a href="#iguala">Iguala</a>
        <a href="#calendario">Calendario fiscal</a>
      </nav>
      <a class="btn" href="#diagnostico">Diagnóstico sin costo</a>
    </div>
  </header>

  <main>
    <section class="hero" id="inicio">
      <div class="wrap">
        <div class="masthead">
          <span>Contadores públicos · Querétaro</span>
          <span>Desde 2004</span>
          <span>Más de 260 clientes</span>
        </div>
        <div class="hero-grid">
          <h1>Impuestos en orden, <em>sin sustos de fin de mes.</em></h1>
          <div class="hero-side">
            <p class="lede">Llevamos la contabilidad de negocios, profesionistas y empresas con una iguala fija. Sabes cuánto pagas, qué presentamos y cuándo.</p>
            <a class="btn lg" href="#iguala">Calcula tu iguala <ArrowRight size={18} aria-hidden="true" /></a>
          </div>
        </div>
        <figure class="photo hero-photo"><img src="/plantillas/fotos/conta-laptop.webp" alt="Contadora trabajando en su computadora portátil" width="1600" height="1067" /></figure>
      </div>
    </section>

    <section class="servicios" id="servicios" aria-labelledby="serv-t">
      <div class="wrap serv-grid">
        <h2 id="serv-t">Lo que hacemos <em>cada mes</em></h2>
        <ol class="serv">
          {#each services as s (s.n)}
            <li><span class="num">{s.n}</span><div><h3>{s.t}</h3><p>{s.d}</p></div></li>
          {/each}
        </ol>
      </div>
    </section>

    <section class="iguala" id="iguala" aria-labelledby="ig-t">
      <div class="wrap ig-grid">
        <div class="ig-form">
          <h2 id="ig-t">Calcula tu iguala</h2>
          <p class="sub">Una estimación en un minuto. La confirmamos en el diagnóstico.</p>
          <fieldset class="regimes">
            <legend>Régimen</legend>
            {#each regimes as r (r.id)}
              <label class:on={regime === r.id}><input type="radio" bind:group={regime} value={r.id} />{r.name}</label>
            {/each}
          </fieldset>
          <label class="range">
            <span><b>Facturas al mes</b><output>{invoices}</output></span>
            <input type="range" min="0" max="300" step="5" bind:value={invoices} />
          </label>
          <label class="range">
            <span><b>Empleados en nómina</b><output>{employees}</output></span>
            <input type="range" min="0" max="50" bind:value={employees} />
          </label>
          <label class="check">
            <input type="checkbox" bind:checked={annual} />
            <span class="box" aria-hidden="true"><Check size={14} /></span>
            Incluir declaración anual (prorrateada)
          </label>
        </div>
        <aside class="receipt" aria-live="polite" aria-label="Estimación">
          <p class="r-head">Estimación mensual</p>
          <dl>
            <div><dt>Base del régimen</dt><dd>{money(fee.base)}</dd></div>
            <div><dt>Facturas arriba de 20</dt><dd>{money(fee.inv)}</dd></div>
            <div><dt>Nómina</dt><dd>{money(fee.pay)}</dd></div>
            <div><dt>Anual prorrateada</dt><dd>{money(fee.yr)}</dd></div>
          </dl>
          <p class="total"><span>Iguala</span><strong>{money(fee.total)}</strong><small>+ IVA</small></p>
          <a class="btn block light" href="#diagnostico">Quiero esta iguala</a>
        </aside>
      </div>
    </section>

    <section class="calendario" id="calendario" aria-labelledby="cal-t">
      <div class="wrap">
        <div class="head">
          <h2 id="cal-t">Fechas que ya no se te pasan</h2>
          <p>Te avisamos una semana antes y presentamos por ti. Este es el calendario de un año normal.</p>
        </div>
        <div class="cal">
          {#each deadlines as d (d.t)}
            <article><span class="day">{d.day}</span><h3>{d.t}</h3><p>{d.d}</p></article>
          {/each}
        </div>
      </div>
    </section>

    <section class="diag" id="diagnostico" aria-labelledby="diag-t">
      <div class="wrap diag-grid">
        <figure class="photo"><img src="/plantillas/fotos/conta-escritorio.webp" alt="Escritorio con computadora portátil, calculadora y documentos" loading="lazy" /></figure>
        <div>
          <h2 id="diag-t">Diagnóstico fiscal sin costo</h2>
          <p class="sub">45 minutos por videollamada. Revisamos tu situación ante el SAT y te decimos qué conviene, aunque no nos contrates.</p>
          <form onsubmit={submit} novalidate>
            <label class="field">
              <span>Nombre o empresa</span>
              <input bind:value={name} autocomplete="organization" maxlength="80" aria-invalid={!!errors.name} aria-describedby="e-n" />
              {#if errors.name}<small id="e-n" class="err">{errors.name}</small>{/if}
            </label>
            <label class="field">
              <span>Correo</span>
              <input bind:value={email} type="email" autocomplete="email" maxlength="80" aria-invalid={!!errors.email} aria-describedby="e-e" />
              {#if errors.email}<small id="e-e" class="err">{errors.email}</small>{/if}
            </label>
            <button class="btn lg block" type="submit">Agendar diagnóstico</button>
            {#if sent}
              <p class="ok" role="status">Gracias. Te escribimos a <strong>{email}</strong> con tres horarios para la llamada. Iguala estimada: {money(fee.total)} + IVA.</p>
            {/if}
          </form>
        </div>
      </div>
    </section>
  </main>

  <footer class="foot">
    <div class="wrap foot-grid">
      <span class="logo">Cifra<span>&amp;</span>Asociados</span>
      <p>Av. Constituyentes 120, piso 4, Centro, Querétaro.</p>
      <p>Lunes a viernes 9:00 a 18:00</p>
      <p class="credits">Fotos: Shixart1985 (CC BY 2.0) y autor anónimo vía Unsplash (CC0), en Wikimedia Commons. Tarifas de ejemplo; no constituyen asesoría fiscal.</p>
    </div>
  </footer>
</div>

<style>
  .cifra {
    --bg: #f5f1e8;
    --bg-2: #ece6d8;
    --ink: #14213d;
    --ink-2: #56607a;
    --line: #d6ceba;
    --accent: #a8823f;
    --serif: 'Fraunces', Georgia, serif;
    --sans: 'IBM Plex Sans', system-ui, sans-serif;
    --mono: 'IBM Plex Mono', ui-monospace, monospace;
    min-height: 100vh;
    background: var(--bg);
    color: var(--ink);
    font-family: var(--sans);
    font-size: 16px;
  }
  .wrap { width: min(1200px, 100% - 64px); margin-inline: auto; }
  a { color: inherit; }
  h1, h2, h3 { margin: 0; font-family: var(--serif); font-weight: 400; letter-spacing: -0.02em; }
  em { font-style: italic; color: var(--accent); }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover, .edit-link:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }

  .nav { position: sticky; top: 0; z-index: 20; background: var(--bg); border-bottom: 1px solid var(--ink); }
  .nav-row { display: flex; align-items: center; gap: 40px; min-height: 68px; }
  .logo { font-family: var(--serif); font-size: 1.5rem; text-decoration: none; }
  .logo span { margin: 0 3px; color: var(--accent); font-style: italic; }
  .nav nav { display: flex; gap: 32px; margin-left: auto; font-size: 0.95rem; }
  .nav nav a { text-decoration: none; background: linear-gradient(currentColor, currentColor) 0 100% / 0 1px no-repeat; transition: background-size 220ms; }
  .nav nav a:hover { background-size: 100% 1px; }

  .btn {
    white-space: nowrap;
    display: inline-flex; align-items: center; justify-content: center; gap: 10px; min-height: 44px; padding: 0 20px;
    border: 1px solid var(--ink); border-radius: 2px; background: var(--ink); color: var(--bg);
    font: 500 0.95rem/1 var(--sans); text-decoration: none; cursor: pointer; transition: background-color 160ms, color 160ms, transform 120ms;
  }
  .btn:hover { background: var(--accent); border-color: var(--accent); }
  .btn:active { transform: translateY(1px); }
  .btn.lg { min-height: 54px; padding: 0 26px; }
  .btn.block { width: 100%; }
  .btn.light { background: var(--bg); color: var(--ink); border-color: var(--bg); }
  .btn.light:hover { background: var(--accent); color: #fff; border-color: var(--accent); }
  .btn :global(svg) { transition: transform 200ms; }
  .btn:hover :global(svg) { transform: translateX(3px); }
  :is(a, button, input):focus-visible { outline: 2px solid var(--accent); outline-offset: 3px; }

  .photo { margin: 0; overflow: hidden; background: var(--bg-2); }
  .photo img { display: block; width: 100%; height: 100%; object-fit: cover; filter: sepia(0.18) saturate(0.85); transition: transform 900ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .photo:hover img { transform: scale(1.02); }

  .hero { padding: 0 0 96px; }
  .masthead { display: flex; justify-content: space-between; gap: 16px; padding: 14px 0; border-bottom: 1px solid var(--line); font-family: var(--mono); font-size: 0.78rem; letter-spacing: 0.06em; text-transform: uppercase; color: var(--ink-2); }
  .hero-grid { display: grid; grid-template-columns: 8fr 4fr; gap: 56px; align-items: end; padding: 64px 0 48px; }
  h1 { font-size: clamp(3rem, 7vw, 6.4rem); line-height: 0.95; font-weight: 300; animation: rise 800ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  h1 em { display: block; }
  .lede { margin: 0 0 28px; font-size: 1.08rem; line-height: 1.65; color: var(--ink-2); }
  .hero-photo { aspect-ratio: 21 / 8; animation: appear 1200ms ease 150ms both; }
  .hero-photo img { object-position: 50% 35%; }
  @keyframes rise { from { opacity: 0; transform: translateY(16px); } to { opacity: 1; transform: none; } }
  @keyframes appear { from { opacity: 0; clip-path: inset(0 0 100% 0); } to { opacity: 1; clip-path: inset(0); } }

  section h2 { font-size: clamp(2.2rem, 4.2vw, 3.6rem); line-height: 1; }
  .servicios, .calendario, .diag { padding: 104px 0; border-top: 1px solid var(--ink); }
  .serv-grid { display: grid; grid-template-columns: 4fr 7fr; gap: 64px; }
  .serv { list-style: none; margin: 0; padding: 0; }
  .serv li { display: grid; grid-template-columns: 64px 1fr; gap: 16px; padding: 28px 0; border-top: 1px solid var(--line); }
  .serv li:last-child { border-bottom: 1px solid var(--line); }
  .num { font-family: var(--mono); color: var(--accent); padding-top: 6px; }
  .serv h3 { font-size: 1.75rem; }
  .serv p { margin: 8px 0 0; color: var(--ink-2); line-height: 1.6; max-width: 34rem; }

  .iguala { padding: 104px 0; background: var(--ink); color: var(--bg); }
  .ig-grid { display: grid; grid-template-columns: 7fr 5fr; gap: 64px; align-items: start; }
  .sub { margin: 14px 0 36px; color: #b3bccf; line-height: 1.6; }
  .regimes { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin: 0 0 32px; padding: 0; border: 0; }
  .regimes legend, .range b { margin-bottom: 12px; font-size: 0.88rem; font-weight: 500; color: #b3bccf; }
  .regimes label {
    position: relative; display: flex; align-items: center; min-height: 52px; padding: 0 16px; border: 1px solid #34426a; border-radius: 2px;
    cursor: pointer; transition: border-color 150ms, background-color 150ms;
  }
  .regimes label:hover { border-color: #d6b673; }
  .regimes label.on { border-color: #d6b673; background: #1d2c50; }
  .regimes input { position: absolute; opacity: 0; pointer-events: none; }
  .regimes label:has(input:focus-visible) { outline: 2px solid #d6b673; outline-offset: 2px; }
  .range { display: grid; gap: 10px; margin-bottom: 26px; }
  .range span { display: flex; justify-content: space-between; align-items: baseline; }
  .range b { margin: 0; }
  .range output { font-family: var(--serif); font-size: 1.9rem; }
  .range input { width: 100%; accent-color: #d6b673; height: 28px; }
  .check { display: inline-flex; align-items: center; gap: 12px; cursor: pointer; }
  .check input { position: absolute; opacity: 0; }
  .box { display: grid; place-items: center; width: 22px; height: 22px; border: 1px solid #6c7aa3; color: transparent; transition: all 150ms; }
  .check input:checked + .box { background: #d6b673; border-color: #d6b673; color: var(--ink); }
  .check input:focus-visible + .box { outline: 2px solid #d6b673; outline-offset: 2px; }
  .receipt { position: sticky; top: 96px; padding: 32px; background: var(--bg); color: var(--ink); background-image: repeating-linear-gradient(transparent 0 31px, #e5dcc6 31px 32px); }
  .r-head { margin: 0 0 16px; font-family: var(--mono); font-size: 0.78rem; letter-spacing: 0.08em; text-transform: uppercase; color: var(--ink-2); }
  .receipt dl { margin: 0; }
  .receipt dl div { display: flex; justify-content: space-between; gap: 16px; padding: 6px 0; }
  .receipt dt { color: var(--ink-2); }
  .receipt dd { margin: 0; font-family: var(--mono); font-variant-numeric: tabular-nums; }
  .total { display: flex; align-items: baseline; gap: 10px; margin: 20px 0 24px; padding-top: 18px; border-top: 2px solid var(--ink); }
  .total span { flex: 1; font-weight: 500; }
  .total strong { font-family: var(--serif); font-size: 2.8rem; font-weight: 400; line-height: 1; }
  .total small { color: var(--ink-2); }
  .receipt .btn.light { background: var(--ink); color: var(--bg); border-color: var(--ink); }
  .receipt .btn.light:hover { background: var(--accent); border-color: var(--accent); }

  .head { display: grid; grid-template-columns: 6fr 5fr; gap: 56px; align-items: end; margin-bottom: 48px; }
  .head p { margin: 0; color: var(--ink-2); line-height: 1.6; }
  .cal { display: grid; grid-template-columns: repeat(4, 1fr); border-top: 1px solid var(--ink); }
  .cal article { padding: 28px 24px 8px 0; }
  .cal article + article { padding-left: 24px; border-left: 1px solid var(--line); }
  .day { display: block; font-family: var(--serif); font-size: 3.4rem; line-height: 1; color: var(--accent); font-weight: 300; }
  .cal h3 { margin-top: 18px; font-size: 1.3rem; }
  .cal p { margin: 8px 0 0; color: var(--ink-2); line-height: 1.55; }

  .diag-grid { display: grid; grid-template-columns: 5fr 6fr; gap: 64px; align-items: center; }
  .diag .photo { aspect-ratio: 4 / 5; }
  .diag .sub { color: var(--ink-2); margin-bottom: 28px; }
  form { display: grid; gap: 18px; }
  .field { display: grid; gap: 8px; }
  .field span { font-size: 0.88rem; font-weight: 500; }
  .field input { min-height: 52px; padding: 0 14px; border: 0; border-bottom: 1px solid var(--ink); border-radius: 0; background: transparent; font: inherit; font-size: 1.05rem; color: var(--ink); }
  .field input:focus { outline: none; border-bottom-width: 2px; border-color: var(--accent); }
  .err { color: #9b2c1c; font-size: 0.86rem; }
  .ok { margin: 0; padding: 16px; background: #e6ead8; color: #2f3d1c; line-height: 1.55; }

  .foot { padding: 48px 0; border-top: 1px solid var(--ink); font-size: 0.9rem; color: var(--ink-2); }
  .foot-grid { display: grid; grid-template-columns: 3fr 4fr 4fr; gap: 16px 40px; align-items: baseline; }
  .foot p { margin: 0; line-height: 1.5; }
  .foot .logo { color: var(--ink); }
  .credits { grid-column: 1 / -1; padding-top: 20px; border-top: 1px solid var(--line); font-size: 0.8rem; }

  @media (max-width: 960px) {
    .wrap { width: calc(100% - 40px); }
    .nav nav { display: none; }
    .nav .btn { margin-left: auto; }
    .masthead span:nth-child(3) { display: none; }
    .hero-grid, .serv-grid, .ig-grid, .head, .diag-grid, .foot-grid { grid-template-columns: 1fr; gap: 32px; }
    .hero-grid { padding: 40px 0 32px; }
    .hero-photo { aspect-ratio: 16 / 9; }
    .servicios, .calendario, .diag, .iguala { padding: 72px 0; }
    .receipt { position: static; }
    .cal { grid-template-columns: 1fr 1fr; }
    .cal article:nth-child(3) { padding-left: 0; border-left: 0; }
  }
  @media (max-width: 480px) {
    .wrap { width: calc(100% - 32px); }
    .demo span { display: none; }
    .nav .btn { padding: 0 12px; font-size: 0.82rem; }
    .regimes { grid-template-columns: 1fr; }
    .cal { grid-template-columns: 1fr; }
    .cal article + article { padding-left: 0; border-left: 0; border-top: 1px solid var(--line); }
    .receipt { padding: 24px; }
  }
  @media (prefers-reduced-motion: reduce) {
    h1, .hero-photo { animation: none; }
    .photo img, .btn { transition: none; }
  }
</style>
