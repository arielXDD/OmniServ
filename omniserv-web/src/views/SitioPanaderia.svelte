<script lang="ts">
  import { ArrowLeft, Minus, Plus, MapPin, Clock } from 'lucide-svelte';

  // Plantilla "Sitio de panadería y café": página pública del negocio con carta, visita y encargo para recoger.
  // Horarios y precios son de ejemplo (el negocio los cambia desde el panel).
  let { onBack }: { onBack: () => void } = $props();

  type Item = { id: string; name: string; note: string; cents: number };
  const pan: Item[] = [
    { id: 'hogaza', name: 'Hogaza de masa madre', note: '48 horas de fermentación, corteza oscura', cents: 9500 },
    { id: 'centeno', name: 'Centeno con alcaravea', note: 'Miga densa, ideal para tostar', cents: 8800 },
    { id: 'baguette', name: 'Baguette de la mañana', note: 'Sale del horno a las 7:30', cents: 4200 },
    { id: 'croissant', name: 'Croissant de mantequilla', note: 'Laminado a mano, 27 capas', cents: 4800 },
    { id: 'concha', name: 'Concha de vainilla', note: 'Receta de la casa con masa madre', cents: 3200 },
  ];
  const cafe: Item[] = [
    { id: 'espresso', name: 'Espresso', note: 'Veracruz, tueste medio', cents: 4000 },
    { id: 'cortado', name: 'Cortado', note: 'Leche texturizada, 4 oz', cents: 4800 },
    { id: 'filtrado', name: 'Filtrado del día', note: 'Origen que rota cada semana', cents: 5200 },
    { id: 'chocolate', name: 'Chocolate de metate', note: 'Oaxaca, con agua o leche', cents: 5500 },
  ];
  const all = [...pan, ...cafe];
  const pickupTimes = ['8:00', '10:00', '13:30', '17:00'];

  const peso = (c: number) => (c / 100).toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: 0 });

  let qty = $state<Record<string, number>>({ hogaza: 1, croissant: 2 });
  let time = $state('10:00');
  let name = $state('');
  let sent = $state<string | null>(null);
  let nameError = $state('');
  const lines = $derived(all.filter((i) => (qty[i.id] ?? 0) > 0));
  const total = $derived(lines.reduce((s, i) => s + i.cents * qty[i.id], 0));
  const pieces = $derived(lines.reduce((s, i) => s + qty[i.id], 0));

  function step(id: string, d: number) {
    qty[id] = Math.max(0, Math.min(12, (qty[id] ?? 0) + d));
    sent = null;
  }
  function submit(e: SubmitEvent) {
    e.preventDefault();
    nameError = name.trim().length < 2 ? 'Escribe el nombre con el que pasas a recoger.' : '';
    if (nameError || pieces === 0) return;
    sent = `M-${String(400 + pieces * 7 + name.trim().length).padStart(4, '0')}`;
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,400;9..144,560&family=Inter+Tight:wght@400;500;600&display=swap" />
</svelte:head>

<div class="miga">
  <div class="demo">
    <button type="button" onclick={onBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
    <a class="edit-link" href="?editor=panaderia">Editar este sitio</a>
    <span>Plantilla de ejemplo · Sitio de panadería y café</span>
  </div>

  <header class="nav">
    <div class="wrap nav-row">
      <a class="logo" href="#inicio">Miga</a>
      <nav aria-label="Secciones">
        <a href="#carta">Carta</a>
        <a href="#horno">El horno</a>
        <a href="#visita">Visítanos</a>
      </nav>
      <a class="btn" href="#encargo">Encarga tu pan</a>
    </div>
  </header>

  <main>
    <section class="hero" id="inicio">
      <div class="wrap hero-grid">
        <div class="hero-copy">
          <p class="eyebrow">Panadería y café · Roma Norte</p>
          <h1>Pan de masa madre, horneado dos veces al día.</h1>
          <p class="lede">Hogazas, laminados y café de Veracruz. Encarga antes de las 11:00 y lo recoges caliente en la tarde.</p>
          <div class="actions">
            <a class="btn lg" href="#encargo">Encarga tu pan</a>
            <a class="link" href="#carta">Ver la carta</a>
          </div>
        </div>
        <figure class="hero-photo">
          <img src="/plantillas/fotos/pan-puertas.webp" alt="Horno de piedra con las puertas de hierro abiertas y una charola de pan" width="2400" height="1590" />
        </figure>
      </div>
      <dl class="wrap facts">
        <div><dt>Primera horneada</dt><dd>7:30</dd></div>
        <div><dt>Segunda horneada</dt><dd>13:00</dd></div>
        <div><dt>Fermentación</dt><dd>48 h</dd></div>
      </dl>
    </section>

    <section class="carta" id="carta" aria-labelledby="carta-t">
      <div class="wrap carta-grid">
        <div class="carta-head">
          <h2 id="carta-t">La carta de hoy</h2>
          <p>Lo que sale del horno cambia con la temporada. Estos son los fijos.</p>
          <figure class="photo tall"><img src="/plantillas/fotos/pan-canastos.webp" alt="Masa de centeno levando en canastos de mimbre" loading="lazy" /></figure>
        </div>
        <div class="menu">
          <h3>Pan</h3>
          <ul>
            {#each pan as i (i.id)}
              <li><span class="m-name">{i.name}</span><span class="m-dots" aria-hidden="true"></span><span class="m-price">{peso(i.cents)}</span><span class="m-note">{i.note}</span></li>
            {/each}
          </ul>
          <h3>Café</h3>
          <ul>
            {#each cafe as i (i.id)}
              <li><span class="m-name">{i.name}</span><span class="m-dots" aria-hidden="true"></span><span class="m-price">{peso(i.cents)}</span><span class="m-note">{i.note}</span></li>
            {/each}
          </ul>
        </div>
      </div>
    </section>

    <section class="horno" id="horno" aria-labelledby="horno-t">
      <div class="wrap">
        <div class="horno-head">
          <h2 id="horno-t">Un horno de piedra y una barra pequeña</h2>
          <p>Encendemos el horno a las cinco. A media mañana se muele el café para la barra; a la una sale la segunda tanda.</p>
        </div>
        <div class="mosaic">
          <figure class="photo a"><img src="/plantillas/fotos/pan-horno.webp" alt="Hogazas de centeno con alcaravea sobre el piso de piedra del horno" loading="lazy" /></figure>
          <figure class="photo b"><img src="/plantillas/fotos/cafe-tamper.webp" alt="Manos compactando café molido en el portafiltro" loading="lazy" /></figure>
          <figure class="photo c"><img src="/plantillas/fotos/pan-pala.webp" alt="Puerta de horno de hierro con una pala de madera" loading="lazy" /></figure>
          <figure class="photo d"><img src="/plantillas/fotos/cafe-espresso.webp" alt="Espresso cayendo de un portafiltro sin fondo a una taza blanca" loading="lazy" /></figure>
        </div>
      </div>
    </section>

    <section class="encargo" id="encargo" aria-labelledby="encargo-t">
      <div class="wrap encargo-grid">
        <div>
          <h2 id="encargo-t">Encarga y pasa a recoger</h2>
          <p class="sub">Apartamos tu pan de la horneada que elijas. Pagas en mostrador.</p>
          <ul class="picker">
            {#each all as i (i.id)}
              <li>
                <span class="p-name">{i.name}<small>{peso(i.cents)}</small></span>
                <span class="stepper">
                  <button type="button" onclick={() => step(i.id, -1)} disabled={!qty[i.id]} aria-label="Quitar {i.name}"><Minus size={15} /></button>
                  <output aria-live="polite">{qty[i.id] ?? 0}</output>
                  <button type="button" onclick={() => step(i.id, 1)} aria-label="Agregar {i.name}"><Plus size={15} /></button>
                </span>
              </li>
            {/each}
          </ul>
        </div>

        <form class="ticket" onsubmit={submit} novalidate>
          <h3>Tu encargo</h3>
          {#if lines.length}
            <ul class="t-lines">
              {#each lines as i (i.id)}<li><span>{qty[i.id]} × {i.name}</span><span>{peso(i.cents * qty[i.id])}</span></li>{/each}
            </ul>
          {:else}
            <p class="t-empty">Agrega al menos una pieza.</p>
          {/if}
          <p class="t-total"><span>Total en mostrador</span><strong>{peso(total)}</strong></p>

          <fieldset>
            <legend>Hora de recogida</legend>
            <div class="times">
              {#each pickupTimes as t (t)}
                <label class:on={time === t}><input type="radio" name="hora" value={t} bind:group={time} />{t}</label>
              {/each}
            </div>
          </fieldset>
          <label class="field">
            <span>Nombre para el encargo</span>
            <input bind:value={name} autocomplete="given-name" maxlength="40" aria-invalid={!!nameError} aria-describedby="name-err" />
            {#if nameError}<small id="name-err" class="err">{nameError}</small>{/if}
          </label>
          <button class="btn lg block" type="submit" disabled={pieces === 0}>Apartar {pieces} {pieces === 1 ? 'pieza' : 'piezas'}</button>
          {#if sent}
            <p class="ok" role="status">Listo, {name.trim()}. Tu encargo <strong>{sent}</strong> te espera a las {time}.</p>
          {/if}
        </form>
      </div>
    </section>

    <section class="visita" id="visita" aria-labelledby="visita-t">
      <div class="wrap visita-grid">
        <div>
          <h2 id="visita-t" class="big">Colima, Roma Norte</h2>
          <div class="visit-rows">
            <p><MapPin size={18} aria-hidden="true" /><span>A dos calles del Jardín Pushkin, junto a la ciclovía.</span></p>
            <p><Clock size={18} aria-hidden="true" /><span>Martes a domingo, 7:30 a 19:00. Lunes cerrado.</span></p>
          </div>
          <a class="btn" href="https://www.google.com/maps/search/?api=1&query=Colima%2C%20Roma%20Norte%2C%20CDMX" target="_blank" rel="noopener">Ver la zona en el mapa</a>
        </div>
        <figure class="photo"><img src="/plantillas/fotos/cafe-tostador.webp" alt="Muestreador de acero sacando café del tostador" loading="lazy" /></figure>
      </div>
    </section>
  </main>

  <footer class="foot">
    <div class="wrap foot-row">
      <span class="logo">Miga</span>
      <span>Pan y café · Roma Norte, CDMX</span>
      <span class="credits">Fotos: Johann Jaritz (CC BY-SA 3.0 AT), Chmee2 (CC BY 3.0), Wald1siedel (CC BY-SA 4.0), Takeaway (CC BY-SA 3.0), Shixart1985 (CC BY 2.0), Jameswasswa (CC BY-SA 4.0), vía Wikimedia Commons.</span>
    </div>
  </footer>
</div>

<style>
  .miga {
    --paper: #f3eee5;
    --paper-2: #ebe4d7;
    --ink: #1e1a15;
    --ink-2: #5a5148;
    --line: #d8cfbf;
    --accent: #8c3a1c;
    --accent-ink: #fbf7f0;
    --serif: 'Fraunces', Georgia, serif;
    --sans: 'Inter Tight', system-ui, sans-serif;
    min-height: 100vh;
    background: var(--paper);
    color: var(--ink);
    font-family: var(--sans);
    font-size: 16px;
  }
  .wrap { width: min(1200px, 100% - 64px); margin-inline: auto; }
  a { color: inherit; }
  h1, h2, h3 { font-family: var(--serif); font-weight: 400; letter-spacing: -0.02em; margin: 0; }

  .demo {
    display: flex; align-items: center; gap: 16px; padding: 6px 16px;
    background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif;
  }
  .demo button {
    display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border-radius: 6px;
    background: #262626; color: #fff; font: inherit; cursor: pointer;
  }
  .demo button:hover, .edit-link:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }

  .nav { position: sticky; top: 0; z-index: 20; background: var(--paper); border-bottom: 1px solid var(--line); }
  .nav-row { display: flex; align-items: center; gap: 32px; min-height: 72px; }
  .logo { font-family: var(--serif); font-size: 1.7rem; letter-spacing: -0.03em; text-decoration: none; }
  .nav nav { display: flex; gap: 28px; margin-left: auto; }
  .nav nav a, .link {
    text-decoration: none; font-weight: 500;
    background: linear-gradient(currentColor, currentColor) 0 100% / 0 1px no-repeat;
    transition: background-size 240ms ease;
  }
  .nav nav a:hover, .link:hover { background-size: 100% 1px; }

  .btn {
    display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 44px; padding: 0 20px;
    border: 0; border-radius: 999px; background: var(--ink); color: var(--paper);
    font: 600 0.95rem/1 var(--sans); text-decoration: none; cursor: pointer;
    transition: background-color 180ms, transform 120ms;
  }
  .btn:hover { background: var(--accent); }
  .btn:active { transform: translateY(1px) scale(0.98); }
  .btn:disabled { opacity: 0.4; cursor: not-allowed; background: var(--ink); }
  .btn.lg { min-height: 52px; padding: 0 28px; font-size: 1rem; }
  .btn.block { width: 100%; }
  :is(a, button, input):focus-visible { outline: 2px solid var(--accent); outline-offset: 3px; }

  .photo { margin: 0; overflow: hidden; background: var(--paper-2); }
  .photo img, .hero-photo img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 600ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .photo:hover img { transform: scale(1.025); }

  /* Inicio: texto a la izquierda, la foto del horno ocupa el resto de la pantalla. */
  .hero { min-height: calc(100svh - 116px); display: flex; flex-direction: column; padding: 48px 0 32px; }
  .hero-grid { flex: 1; display: grid; grid-template-columns: 5fr 7fr; gap: 56px; align-items: stretch; }
  .hero-copy { display: flex; flex-direction: column; justify-content: center; animation: rise 700ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  .eyebrow { margin: 0 0 20px; font-size: 0.9rem; font-weight: 500; color: var(--accent); }
  h1 { font-size: clamp(2.6rem, 5vw, 4.4rem); line-height: 1.02; text-wrap: balance; }
  .lede { margin: 24px 0 0; max-width: 30rem; font-size: 1.1rem; line-height: 1.6; color: var(--ink-2); }
  .actions { display: flex; flex-wrap: wrap; align-items: center; gap: 24px; margin-top: 36px; }
  .hero-photo { margin: 0; min-height: 420px; overflow: hidden; animation: appear 1000ms ease 150ms both; }
  .facts { display: grid; grid-template-columns: repeat(3, 1fr); margin: 32px auto 0; padding-top: 20px; border-top: 1px solid var(--line); }
  .facts div { display: flex; align-items: baseline; justify-content: space-between; gap: 12px; padding-right: 32px; }
  .facts div + div { padding-left: 32px; border-left: 1px solid var(--line); }
  .facts dt { font-size: 0.9rem; color: var(--ink-2); }
  .facts dd { margin: 0; font-family: var(--serif); font-size: 1.6rem; }
  @keyframes rise { from { opacity: 0; transform: translateY(16px); } to { opacity: 1; transform: none; } }
  @keyframes appear { from { opacity: 0; } to { opacity: 1; } }

  section h2 { font-size: clamp(2rem, 3.4vw, 2.9rem); line-height: 1.08; }
  .carta, .horno, .encargo, .visita { padding: 112px 0; border-top: 1px solid var(--line); }

  /* Carta como en papel: nombre, puntos guía y precio; la nota debajo. */
  .carta-grid { display: grid; grid-template-columns: 5fr 7fr; gap: 72px; }
  .carta-head p { margin: 16px 0 32px; max-width: 26rem; line-height: 1.6; color: var(--ink-2); }
  .photo.tall { aspect-ratio: 4 / 5; }
  .menu h3 { font-size: 1.5rem; padding-bottom: 14px; border-bottom: 1px solid var(--ink); }
  .menu h3:not(:first-child) { margin-top: 56px; }
  .menu ul { list-style: none; margin: 0; padding: 0; }
  .menu li { display: grid; grid-template-columns: auto 1fr auto; align-items: baseline; gap: 4px 12px; padding: 18px 0; border-bottom: 1px solid var(--line); }
  .m-name { font-size: 1.12rem; font-weight: 500; }
  .m-dots { border-bottom: 1px dotted var(--ink-2); transform: translateY(-4px); opacity: 0.5; }
  .m-price { font-family: var(--serif); font-size: 1.2rem; font-variant-numeric: tabular-nums; }
  .m-note { grid-column: 1 / -1; font-size: 0.92rem; color: var(--ink-2); }

  .horno-head { display: grid; grid-template-columns: 5fr 7fr; gap: 72px; align-items: end; margin-bottom: 48px; }
  .horno-head p { margin: 0; max-width: 34rem; line-height: 1.65; color: var(--ink-2); font-size: 1.05rem; }
  .mosaic { display: grid; grid-template-columns: 7fr 5fr; grid-template-rows: 280px 280px; gap: 16px; }
  .mosaic .a { grid-row: 1 / 3; }
  .mosaic .b { grid-column: 2; }
  .mosaic .c, .mosaic .d { display: none; }

  /* Encargo: lista para elegir y un ticket que se arma a la derecha. */
  .encargo { background: var(--paper-2); }
  .encargo-grid { display: grid; grid-template-columns: 7fr 5fr; gap: 72px; align-items: start; }
  .sub { margin: 14px 0 32px; color: var(--ink-2); line-height: 1.6; }
  .picker { list-style: none; margin: 0; padding: 0; border-top: 1px solid var(--line); }
  .picker li { display: flex; align-items: center; justify-content: space-between; gap: 16px; padding: 14px 0; border-bottom: 1px solid var(--line); }
  .p-name { display: flex; flex-direction: column; gap: 2px; font-weight: 500; }
  .p-name small { font-size: 0.88rem; font-weight: 400; color: var(--ink-2); }
  .stepper { display: inline-flex; align-items: center; gap: 4px; }
  .stepper button {
    display: inline-grid; place-items: center; width: 44px; height: 44px; border: 1px solid var(--line); border-radius: 999px;
    background: var(--paper); color: var(--ink); cursor: pointer; transition: border-color 150ms, background-color 150ms;
  }
  .stepper button:hover:not(:disabled) { border-color: var(--ink); }
  .stepper button:active:not(:disabled) { transform: scale(0.95); }
  .stepper button:disabled { opacity: 0.35; cursor: not-allowed; }
  .stepper output { min-width: 28px; text-align: center; font-variant-numeric: tabular-nums; font-weight: 600; }

  .ticket { position: sticky; top: 96px; padding: 32px; background: var(--paper); border: 1px solid var(--line); border-radius: 4px; }
  .ticket h3 { font-size: 1.5rem; margin-bottom: 16px; }
  .t-lines { list-style: none; margin: 0; padding: 0; }
  .t-lines li { display: flex; justify-content: space-between; gap: 12px; padding: 8px 0; font-size: 0.95rem; }
  .t-empty { margin: 0; color: var(--ink-2); }
  .t-total { display: flex; justify-content: space-between; align-items: baseline; margin: 12px 0 24px; padding-top: 14px; border-top: 1px dashed var(--ink-2); }
  .t-total strong { font-family: var(--serif); font-size: 1.7rem; font-weight: 400; }
  fieldset { margin: 0 0 20px; padding: 0; border: 0; }
  legend, .field span { margin-bottom: 8px; font-size: 0.9rem; font-weight: 600; }
  .times { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; }
  .times label {
    display: grid; place-items: center; min-height: 44px; border: 1px solid var(--line); border-radius: 999px;
    font-variant-numeric: tabular-nums; cursor: pointer; transition: border-color 150ms, background-color 150ms, color 150ms;
  }
  .times label:hover { border-color: var(--ink); }
  .times label.on { background: var(--ink); border-color: var(--ink); color: var(--paper); }
  .times input { position: absolute; opacity: 0; pointer-events: none; }
  .times label:has(input:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }
  .field { display: flex; flex-direction: column; margin-bottom: 20px; }
  .field input {
    min-height: 48px; padding: 0 14px; border: 1px solid var(--line); border-radius: 4px; box-shadow: none;
    background: #fff; font: inherit; font-size: 16px; color: var(--ink);
  }
  .field input:focus { border-color: var(--ink); box-shadow: none; }
  .err { margin-top: 6px; color: #9b2c1c; font-size: 0.88rem; }
  .ok { margin: 16px 0 0; padding: 14px 16px; background: #e9efe3; color: #2d4a22; border-radius: 4px; line-height: 1.5; }

  .visita-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 72px; align-items: center; }
  .big { font-size: clamp(2.8rem, 6vw, 5.2rem) !important; line-height: 0.98 !important; letter-spacing: -0.035em !important; }
  .visit-rows { margin: 32px 0; display: grid; gap: 14px; }
  .visit-rows p { display: flex; gap: 12px; margin: 0; line-height: 1.55; color: var(--ink-2); }
  .visit-rows :global(svg) { flex: none; margin-top: 3px; color: var(--accent); }
  .visita .photo { aspect-ratio: 3 / 2; }

  .foot { padding: 40px 0; border-top: 1px solid var(--line); font-size: 0.88rem; color: var(--ink-2); }
  .foot-row { display: flex; flex-wrap: wrap; align-items: baseline; gap: 12px 32px; }
  .foot .logo { font-size: 1.3rem; color: var(--ink); }
  .credits { flex-basis: 100%; font-size: 0.8rem; opacity: 0.8; }

  @media (min-width: 1100px) {
    .mosaic { grid-template-columns: 6fr 3fr 3fr; }
    .mosaic .b { grid-column: 2 / 4; }
    .mosaic .c, .mosaic .d { display: block; }
    .mosaic .b { grid-row: 1; }
    .mosaic .c { grid-column: 2; grid-row: 2; }
    .mosaic .d { grid-column: 3; grid-row: 2; }
  }
  @media (max-width: 900px) {
    .wrap { width: calc(100% - 40px); }
    .nav nav { display: none; }
    .nav .btn { margin-left: auto; }
    .hero { min-height: 0; padding-top: 32px; }
    .hero-grid, .carta-grid, .horno-head, .encargo-grid, .visita-grid { grid-template-columns: 1fr; gap: 32px; }
    .hero-photo { min-height: 0; aspect-ratio: 4 / 3; }
    .facts { grid-template-columns: 1fr; gap: 10px; }
    .facts div, .facts div + div { padding: 0; border: 0; }
    .carta, .horno, .encargo, .visita { padding: 72px 0; }
    .photo.tall { aspect-ratio: 3 / 2; }
    .mosaic { grid-template-columns: 1fr; grid-template-rows: none; }
    .mosaic .a, .mosaic .b { grid-row: auto; grid-column: auto; aspect-ratio: 3 / 2; }
    .ticket { position: static; padding: 24px; }
  }
  @media (max-width: 480px) {
    .wrap { width: calc(100% - 32px); }
    .demo span { display: none; }
    .actions .btn { flex: 1 1 100%; }
    .times { grid-template-columns: repeat(2, 1fr); }
  }
  @media (prefers-reduced-motion: reduce) {
    .hero-copy, .hero-photo { animation: none; }
    .photo img, .btn, .nav nav a, .link { transition: none; }
    .photo:hover img { transform: none; }
  }
</style>
