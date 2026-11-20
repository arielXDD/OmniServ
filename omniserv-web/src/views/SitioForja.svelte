<script lang="ts">
  import { ArrowLeft, ArrowUpRight } from 'lucide-svelte';

  // Plantilla "Sitio de taller a medida": oficios por encargo (herrería, carpintería, tapicería).
  // Muestra trabajos con precio desde, el proceso y una solicitud de cotización. Cifras de ejemplo.
  let { onBack }: { onBack: () => void } = $props();

  const jobs = [
    { id: 'barandal', name: 'Barandales', detail: 'Escalera, balcón o terraza. Solera o redondo macizo.', from: 'desde $2,400 / m', days: '10 días' },
    { id: 'porton', name: 'Portones', detail: 'Abatible o corredizo, con chapa y bisagra de carga.', from: 'desde $18,500', days: '3 semanas' },
    { id: 'muebles', name: 'Mueble de acero', detail: 'Bases de mesa, repisas y estructuras para madera.', from: 'desde $3,200', days: '2 semanas' },
    { id: 'proteccion', name: 'Protecciones', detail: 'Ventanas y domos, con diseño a juego con la fachada.', from: 'desde $1,900 / m²', days: '1 semana' },
  ];
  const steps = [
    { t: 'Visita y medidas', d: 'Vamos sin costo dentro de la zona de servicio y tomamos medidas exactas.' },
    { t: 'Dibujo y precio', d: 'En 48 horas recibes el dibujo a escala con precio cerrado.' },
    { t: 'Forja en taller', d: 'Cortamos, forjamos y soldamos. Te mandamos fotos del avance.' },
    { t: 'Instalación', d: 'Instalamos con anclaje químico y entregamos con primario y pintura.' },
  ];
  const finishes = ['Negro mate', 'Óxido sellado', 'Galvanizado'];

  let job = $state('barandal');
  let width = $state('3.2');
  let finish = $state('Negro mate');
  let zone = $state('');
  let name = $state('');
  let errors = $state<Record<string, string>>({});
  let folio = $state<string | null>(null);

  function submit(e: SubmitEvent) {
    e.preventDefault();
    const w = Number(width.replace(',', '.'));
    const next: Record<string, string> = {};
    if (!(w > 0 && w <= 60)) next.width = 'Escribe una medida entre 0.1 y 60 metros.';
    if (zone.trim().length < 3) next.zone = 'Escribe la colonia donde se instala.';
    if (name.trim().length < 2) next.name = 'Escribe tu nombre.';
    errors = next;
    folio = Object.keys(next).length ? null : `COT-${118 + Math.round(w * 3)}`;
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Archivo:wdth,wght@62..125,400..700&display=swap" />
</svelte:head>

<div class="ceniza">
  <div class="demo">
    <button type="button" onclick={onBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
    <a class="edit-link" href="?editor=taller">Editar este sitio</a>
    <span>Plantilla de ejemplo · Sitio de taller a medida</span>
  </div>

  <header class="nav">
    <div class="wrap nav-row">
      <a class="logo" href="#inicio">CENIZA<small>Herrería</small></a>
      <nav aria-label="Secciones">
        <a href="#trabajos">Trabajos</a>
        <a href="#proceso">Proceso</a>
        <a href="#cotizar">Cotizar</a>
      </nav>
      <a class="btn" href="#cotizar">Pide una cotización</a>
    </div>
  </header>

  <main>
    <section class="hero" id="inicio">
      <div class="wrap hero-grid">
        <div class="hero-copy">
          <p class="tag">Taller en San Pedro de los Pinos · Desde 1998</p>
          <h1>Herrería a medida para casas y comercios del poniente.</h1>
          <p class="lede">Barandales, portones y muebles de acero, forjados en nuestro taller e instalados por el mismo equipo.</p>
          <div class="actions">
            <a class="btn lg" href="#cotizar">Pide una cotización <ArrowUpRight size={18} aria-hidden="true" /></a>
            <a class="link" href="#trabajos">Ver trabajos y precios</a>
          </div>
          <dl class="stats">
            <div><dt>Precio cerrado</dt><dd>48 h</dd></div>
            <div><dt>Garantía en soldadura</dt><dd>5 años</dd></div>
          </dl>
        </div>
        <figure class="hero-photo">
          <img src="/plantillas/fotos/forja-martillo.webp" alt="Herrero golpeando con el martillo una barra al rojo sobre el yunque" width="1600" height="2400" />
        </figure>
      </div>
    </section>

    <section class="trabajos" id="trabajos" aria-labelledby="trabajos-t">
      <div class="wrap">
        <div class="head">
          <h2 id="trabajos-t">Trabajos y precios de referencia</h2>
          <p>El precio final depende de medidas y acabado; la visita y el dibujo no tienen costo.</p>
        </div>
        <div class="table" role="table" aria-label="Trabajos">
          <div class="tr th" role="row"><span role="columnheader">Trabajo</span><span role="columnheader">Qué incluye</span><span role="columnheader">Precio</span><span role="columnheader">Entrega</span></div>
          {#each jobs as j (j.id)}
            <a class="tr" role="row" href="#cotizar" onclick={() => { job = j.id; folio = null; }}>
              <span role="cell" class="j-name">{j.name}</span>
              <span role="cell" class="j-detail">{j.detail}</span>
              <span role="cell" class="j-from">{j.from}</span>
              <span role="cell" class="j-days">{j.days}<ArrowUpRight size={16} aria-hidden="true" /></span>
            </a>
          {/each}
        </div>
      </div>
    </section>

    <section class="proceso" id="proceso" aria-labelledby="proceso-t">
      <div class="wrap proceso-grid">
        <div class="proceso-photos">
          <figure class="photo p1"><img src="/plantillas/fotos/forja-tenazas.webp" alt="Mano con tenazas sobre un disco y un remache recién forjados" loading="lazy" /></figure>
          <figure class="photo p2"><img src="/plantillas/fotos/forja-yunque.webp" alt="Yunque encadenado sobre un bloque de encino en el taller" loading="lazy" /></figure>
        </div>
        <div>
          <h2 id="proceso-t">De la medida a la instalación, en cuatro pasos</h2>
          <ol class="steps">
            {#each steps as s, i (s.t)}
              <li><span class="num">{String(i + 1).padStart(2, '0')}</span><div><h3>{s.t}</h3><p>{s.d}</p></div></li>
            {/each}
          </ol>
        </div>
      </div>
    </section>

    <section class="cotizar" id="cotizar" aria-labelledby="cotizar-t">
      <div class="wrap cotizar-grid">
        <div class="cot-intro">
          <h2 id="cotizar-t">Pide tu cotización</h2>
          <p>Con estos datos preparamos la visita. Respondemos en horario de taller, lunes a sábado.</p>
          <figure class="photo"><img src="/plantillas/fotos/forja-barra.webp" alt="Herrero sosteniendo martillo y tenazas sobre una barra incandescente" loading="lazy" /></figure>
        </div>
        <form onsubmit={submit} novalidate>
          <fieldset class="chips">
            <legend>Tipo de trabajo</legend>
            {#each jobs as j (j.id)}
              <label class:on={job === j.id}><input type="radio" bind:group={job} value={j.id} />{j.name}</label>
            {/each}
          </fieldset>
          <div class="two">
            <label class="field">
              <span>Largo aproximado (m)</span>
              <input bind:value={width} inputmode="decimal" aria-invalid={!!errors.width} aria-describedby="e-width" />
              {#if errors.width}<small id="e-width" class="err">{errors.width}</small>{/if}
            </label>
            <label class="field">
              <span>Acabado</span>
              <select bind:value={finish}>{#each finishes as f (f)}<option>{f}</option>{/each}</select>
            </label>
          </div>
          <label class="field">
            <span>Colonia de la instalación</span>
            <input bind:value={zone} autocomplete="address-level3" maxlength="60" placeholder="Del Valle, Mixcoac, Tacubaya…" aria-invalid={!!errors.zone} aria-describedby="e-zone" />
            {#if errors.zone}<small id="e-zone" class="err">{errors.zone}</small>{/if}
          </label>
          <label class="field">
            <span>Nombre</span>
            <input bind:value={name} autocomplete="name" maxlength="60" aria-invalid={!!errors.name} aria-describedby="e-name" />
            {#if errors.name}<small id="e-name" class="err">{errors.name}</small>{/if}
          </label>
          <button class="btn lg block" type="submit">Enviar solicitud</button>
          {#if folio}
            <p class="ok" role="status">Recibimos tu solicitud <strong>{folio}</strong>: {jobs.find((j) => j.id === job)?.name.toLowerCase()}, {width} m, {finish.toLowerCase()}. Te escribimos para agendar la visita.</p>
          {/if}
        </form>
      </div>
    </section>
  </main>

  <footer class="foot">
    <div class="wrap foot-grid">
      <span class="logo">CENIZA<small>Herrería</small></span>
      <p>San Pedro de los Pinos, CDMX. Servicio en Benito Juárez, Miguel Hidalgo y Álvaro Obregón.</p>
      <p>Lunes a viernes 8:00 a 18:00 · Sábado 8:00 a 14:00</p>
      <p class="credits">Fotos: Jorge Royan (CC BY-SA 3.0), Kritzolina (CC BY-SA 4.0), Kleseus (CC0), vía Wikimedia Commons.</p>
    </div>
  </footer>
</div>

<style>
  .ceniza {
    --bg: #ebe9e4;
    --bg-2: #e0ddd6;
    --ink: #141311;
    --ink-2: #57534c;
    --line: #c9c5bc;
    --accent: #c2410c;
    --sans: 'Archivo', system-ui, sans-serif;
    min-height: 100vh;
    background: var(--bg);
    color: var(--ink);
    font-family: var(--sans);
    font-variation-settings: 'wdth' 100;
    font-size: 16px;
  }
  .wrap { width: min(1280px, 100% - 64px); margin-inline: auto; }
  a { color: inherit; }
  h1, h2, h3 { margin: 0; font-weight: 600; font-variation-settings: 'wdth' 75; letter-spacing: -0.01em; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover, .edit-link:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }

  .nav { position: sticky; top: 0; z-index: 20; background: var(--bg); border-bottom: 1px solid var(--ink); }
  .nav-row { display: flex; align-items: center; gap: 40px; min-height: 64px; }
  .logo { display: inline-flex; align-items: baseline; gap: 10px; font-weight: 700; font-variation-settings: 'wdth' 125; letter-spacing: 0.06em; text-decoration: none; }
  .logo small { font-size: 0.8rem; font-weight: 500; letter-spacing: 0; font-variation-settings: 'wdth' 100; color: var(--ink-2); }
  .nav nav { display: flex; gap: 32px; margin-left: auto; font-weight: 500; }
  .nav nav a, .link { text-decoration: none; background: linear-gradient(currentColor, currentColor) 0 100% / 0 1.5px no-repeat; transition: background-size 220ms ease; }
  .nav nav a:hover, .link:hover { background-size: 100% 1.5px; }

  .btn {
    display: inline-flex; align-items: center; justify-content: center; gap: 10px; min-height: 44px; padding: 0 18px;
    border: 0; border-radius: 0; background: var(--ink); color: var(--bg);
    font: 600 0.95rem/1 var(--sans); text-decoration: none; cursor: pointer; transition: background-color 160ms, transform 120ms;
  }
  .btn:hover { background: var(--accent); }
  .btn:active { transform: translateY(1px); }
  .btn.lg { min-height: 56px; padding: 0 26px; font-size: 1.02rem; }
  .btn.block { width: 100%; }
  .btn :global(svg) { transition: transform 200ms; }
  .btn:hover :global(svg) { transform: translate(2px, -2px); }
  :is(a, button, input, select):focus-visible { outline: 2px solid var(--accent); outline-offset: 3px; }

  .photo { margin: 0; overflow: hidden; background: var(--bg-2); }
  .photo img, .hero-photo img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 700ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .photo:hover img { transform: scale(1.025); }

  /* Inicio: titular condensado a la izquierda, foto vertical del yunque a la derecha. */
  .hero { min-height: calc(100svh - 108px); display: flex; border-bottom: 1px solid var(--ink); }
  .hero-grid { flex: none; display: grid; grid-template-columns: 7fr 5fr; gap: 0; }
  .hero-copy { display: flex; flex-direction: column; justify-content: center; padding: 56px 64px 56px 0; border-right: 1px solid var(--ink); animation: rise 700ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  .tag { margin: 0 0 24px; font-size: 0.9rem; font-weight: 500; color: var(--ink-2); }
  h1 { font-size: clamp(3rem, 6.4vw, 6rem); line-height: 0.92; letter-spacing: -0.02em; text-wrap: balance; }
  .lede { margin: 28px 0 0; max-width: 32rem; font-size: 1.12rem; line-height: 1.55; color: var(--ink-2); }
  .actions { display: flex; flex-wrap: wrap; align-items: center; gap: 28px; margin-top: 36px; }
  .link { font-weight: 600; }
  .stats { display: grid; grid-template-columns: repeat(2, minmax(0, 220px)); gap: 0; margin: 48px 0 0; border-top: 1px solid var(--ink); }
  .stats div { padding: 16px 16px 0 0; }
  .stats div + div { padding-left: 16px; border-left: 1px solid var(--line); }
  .stats dt { font-size: 0.85rem; color: var(--ink-2); }
  .stats dd { margin: 4px 0 0; font-size: 2.2rem; font-weight: 600; font-variation-settings: 'wdth' 75; }
  .hero-photo { margin: 0; overflow: hidden; animation: appear 1000ms ease 150ms both; }
  .hero-photo img { object-position: 50% 30%; }
  @keyframes rise { from { opacity: 0; transform: translateY(16px); } to { opacity: 1; transform: none; } }
  @keyframes appear { from { opacity: 0; } to { opacity: 1; } }

  section h2 { font-size: clamp(2.2rem, 4vw, 3.6rem); line-height: 0.98; }
  .trabajos, .proceso, .cotizar { padding: 104px 0; border-bottom: 1px solid var(--ink); }
  .head { display: grid; grid-template-columns: 7fr 5fr; gap: 64px; align-items: end; margin-bottom: 48px; }
  .head p { margin: 0; line-height: 1.6; color: var(--ink-2); }

  /* Tabla de trabajos: cada fila lleva a la cotización con el trabajo ya elegido. */
  .table { border-top: 1px solid var(--ink); }
  .tr { display: grid; grid-template-columns: 3fr 5fr 3fr 2fr; gap: 24px; align-items: baseline; padding: 26px 0; border-bottom: 1px solid var(--line); text-decoration: none; transition: background-color 180ms, padding 240ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .tr.th { padding: 12px 0; font-size: 0.82rem; font-weight: 600; letter-spacing: 0.06em; text-transform: uppercase; color: var(--ink-2); }
  a.tr:hover { background: var(--bg-2); padding-inline: 16px; }
  .j-name { font-size: clamp(1.6rem, 2.6vw, 2.2rem); font-weight: 600; font-variation-settings: 'wdth' 75; line-height: 1; }
  .j-detail { color: var(--ink-2); line-height: 1.5; }
  .j-from { font-weight: 600; font-variant-numeric: tabular-nums; }
  .j-days { display: flex; justify-content: space-between; align-items: center; gap: 8px; color: var(--ink-2); }
  .j-days :global(svg) { color: var(--accent); opacity: 0; transition: opacity 180ms; }
  a.tr:hover .j-days :global(svg) { opacity: 1; }

  .proceso-grid { display: grid; grid-template-columns: 5fr 7fr; gap: 72px; align-items: start; }
  .proceso-photos { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
  .p1 { aspect-ratio: 2 / 3; }
  .p2 { aspect-ratio: 2 / 3; }
  .steps { list-style: none; margin: 40px 0 0; padding: 0; border-top: 1px solid var(--ink); }
  .steps li { display: grid; grid-template-columns: 72px 1fr; gap: 16px; padding: 24px 0; border-bottom: 1px solid var(--line); }
  .num { font-size: 2rem; font-weight: 600; font-variation-settings: 'wdth' 75; color: var(--accent); line-height: 1; font-variant-numeric: tabular-nums; }
  .steps h3 { font-size: 1.4rem; }
  .steps p { margin: 6px 0 0; color: var(--ink-2); line-height: 1.55; }

  .cotizar { background: var(--bg-2); }
  .cotizar-grid { display: grid; grid-template-columns: 5fr 7fr; gap: 72px; align-items: start; }
  .cot-intro > p { margin: 16px 0 32px; color: var(--ink-2); line-height: 1.6; }
  .cot-intro .photo { aspect-ratio: 3 / 2; }
  form { display: grid; gap: 22px; padding: 36px; background: var(--bg); border: 1px solid var(--ink); }
  .chips { display: flex; flex-wrap: wrap; gap: 8px; margin: 0; padding: 0; border: 0; }
  .chips legend, .field span { margin-bottom: 8px; font-size: 0.88rem; font-weight: 600; }
  .chips label {
    display: inline-flex; align-items: center; min-height: 44px; padding: 0 16px; border: 1px solid var(--line);
    font-weight: 500; cursor: pointer; transition: border-color 150ms, background-color 150ms, color 150ms;
  }
  .chips label:hover { border-color: var(--ink); }
  .chips label.on { background: var(--ink); border-color: var(--ink); color: var(--bg); }
  .chips input { position: absolute; opacity: 0; pointer-events: none; }
  .chips label:has(input:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }
  .two { display: grid; grid-template-columns: 1fr 1fr; gap: 16px; }
  .field { display: flex; flex-direction: column; }
  .field input, .field select {
    min-height: 50px; padding: 0 14px; border: 1px solid var(--line); border-radius: 0; box-shadow: none;
    background: #fff; font: inherit; font-size: 16px; color: var(--ink);
  }
  .field :is(input, select):focus { border-color: var(--ink); box-shadow: none; }
  .err { margin-top: 6px; color: #9b2c1c; font-size: 0.88rem; }
  .ok { margin: 0; padding: 16px; background: #e4e9df; color: #273d22; line-height: 1.5; }

  .foot { padding: 48px 0; font-size: 0.9rem; color: var(--ink-2); }
  .foot-grid { display: grid; grid-template-columns: 3fr 4fr 4fr; gap: 16px 40px; align-items: baseline; }
  .foot p { margin: 0; line-height: 1.5; }
  .foot .logo { color: var(--ink); }
  .credits { grid-column: 1 / -1; padding-top: 20px; border-top: 1px solid var(--line); font-size: 0.8rem; }

  @media (max-width: 960px) {
    .wrap { width: calc(100% - 40px); }
    .nav nav { display: none; }
    .nav .btn { margin-left: auto; }
    .hero { min-height: 0; }
    .hero-grid, .head, .proceso-grid, .cotizar-grid, .foot-grid { grid-template-columns: 1fr; gap: 32px; }
    .hero-copy { padding: 40px 0; border-right: 0; }
    .hero-photo { aspect-ratio: 4 / 3; margin-bottom: 20px; }
    .trabajos, .proceso, .cotizar { padding: 72px 0; }
    .tr { grid-template-columns: 1fr auto; row-gap: 6px; }
    .tr.th { display: none; }
    .j-detail { grid-column: 1 / -1; }
    .j-days :global(svg) { display: none; }
    form { padding: 24px; }
  }
  @media (max-width: 480px) {
    .wrap { width: calc(100% - 32px); }
    .demo span { display: none; }
    .nav .btn { padding: 0 12px; font-size: 0.85rem; }
    .actions .btn { width: 100%; }
    .two { grid-template-columns: 1fr; }
    .stats { grid-template-columns: 1fr 1fr; }
  }
  @media (prefers-reduced-motion: reduce) {
    .hero-copy, .hero-photo { animation: none; }
    .photo img, .tr, .btn, .nav nav a, .link { transition: none; }
    .photo:hover img { transform: none; }
  }
</style>
