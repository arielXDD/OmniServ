<script lang="ts">
  import { ArrowLeft, ArrowRight } from 'lucide-svelte';

  // Plantilla "Sitio de florería": ramos con precio por tamaño y pedido con tarjeta, para entrega o recoger.
  // Precios, zonas y horarios son de ejemplo.
  let { onBack }: { onBack: () => void } = $props();

  type Size = 'chico' | 'mediano' | 'grande';
  const sizes: { id: Size; label: string; stems: string }[] = [
    { id: 'chico', label: 'Chico', stems: '12 tallos' },
    { id: 'mediano', label: 'Mediano', stems: '20 tallos' },
    { id: 'grande', label: 'Grande', stems: '32 tallos' },
  ];
  const ramos = [
    { id: 'campo', name: 'Campo', mix: 'Margarita, eucalipto y espiga', cents: { chico: 52000, mediano: 78000, grande: 115000 } },
    { id: 'cobre', name: 'Cobre', mix: 'Leucadendro, rosa café y pasto pampa', cents: { chico: 68000, mediano: 98000, grande: 142000 } },
    { id: 'blanco', name: 'Blanco', mix: 'Rosa blanca, lisianthus y ruscus', cents: { chico: 61000, mediano: 89000, grande: 128000 } },
    { id: 'temporada', name: 'Temporada', mix: 'Lo mejor del mercado de esta semana', cents: { chico: 48000, mediano: 72000, grande: 99000 } },
  ];
  const MSG_MAX = 140;
  const peso = (c: number) => (c / 100).toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: 0 });

  let size = $state<Size>('mediano');
  let ramo = $state('cobre');
  let how = $state<'entrega' | 'recoger'>('entrega');
  let day = $state<'hoy' | 'manana'>('hoy');
  let msg = $state('');
  let from = $state('');
  let sent = $state(false);
  let fromError = $state('');
  const chosen = $derived(ramos.find((r) => r.id === ramo)!);
  const delivery = $derived(how === 'entrega' ? 9000 : 0);
  const total = $derived(chosen.cents[size] + delivery);

  function choose(id: string) {
    ramo = id;
    sent = false;
    document.getElementById('pedido')?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }
  function submit(e: SubmitEvent) {
    e.preventDefault();
    fromError = from.trim().length < 2 ? 'Escribe tu nombre para confirmar el pedido.' : '';
    sent = !fromError;
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Newsreader:ital,opsz,wght@0,6..72,400;1,6..72,400&family=Manrope:wght@400;500;600&display=swap" />
</svelte:head>

<div class="tallo">
  <div class="demo">
    <button type="button" onclick={onBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
    <a class="edit-link" href="?editor=floreria">Editar este sitio</a>
    <span>Plantilla de ejemplo · Sitio de florería</span>
  </div>

  <header class="nav">
    <div class="wrap nav-row">
      <a class="logo" href="#inicio">tallo<span>.</span></a>
      <nav aria-label="Secciones">
        <a href="#ramos">Ramos</a>
        <a href="#semana">De la semana</a>
        <a href="#visita">Taller</a>
      </nav>
      <a class="btn" href="#pedido">Pedir un ramo</a>
    </div>
  </header>

  <main>
    <section class="hero" id="inicio">
      <figure class="hero-photo">
        <img src="/plantillas/fotos/flor-tallos.webp" alt="Manos de florista cortando los tallos de un manojo de follaje" width="2400" height="1600" />
      </figure>
      <div class="wrap hero-copy">
        <h1>Ramos de temporada, armados el mismo día en Coyoacán.</h1>
        <div class="hero-side">
          <p>Pide antes de las 14:00 y llega hoy a cualquier colonia de Coyoacán, Benito Juárez o Tlalpan.</p>
          <a class="btn lg" href="#pedido">Pedir un ramo <ArrowRight size={18} aria-hidden="true" /></a>
        </div>
      </div>
    </section>

    <section class="ramos" id="ramos" aria-labelledby="ramos-t">
      <div class="wrap">
        <div class="ramos-head">
          <h2 id="ramos-t">Cuatro ramos, tres tamaños</h2>
          <div class="sizes" role="radiogroup" aria-label="Tamaño">
            {#each sizes as s (s.id)}
              <button type="button" role="radio" aria-checked={size === s.id} onclick={() => { size = s.id; sent = false; }}>
                {s.label}<small>{s.stems}</small>
              </button>
            {/each}
          </div>
        </div>
        <ol class="list">
          {#each ramos as r, i (r.id)}
            <li>
              <button type="button" class="row" onclick={() => choose(r.id)}>
                <span class="n">0{i + 1}</span>
                <span class="r-name">{r.name}</span>
                <span class="r-mix">{r.mix}</span>
                <span class="r-price">{peso(r.cents[size])}</span>
                <span class="r-go" aria-hidden="true"><ArrowRight size={18} /></span>
              </button>
            </li>
          {/each}
        </ol>
      </div>
    </section>

    <section class="semana" id="semana" aria-labelledby="semana-t">
      <div class="wrap semana-grid">
        <figure class="photo tall"><img src="/plantillas/fotos/flor-botones.webp" alt="Botones de leucadendro abriendo, en tonos cobre y verde" loading="lazy" /></figure>
        <div class="semana-copy">
          <p class="eyebrow">Ramo de la semana</p>
          <h2 id="semana-t"><em>Cobre</em>: leucadendro recién llegado de Michoacán.</h2>
          <p>Dura hasta dos semanas en agua fresca. Lo armamos con rosa café y pasto pampa, sin plástico: papel kraft y cordón de algodón.</p>
          <button type="button" class="link" onclick={() => choose('cobre')}>Elegir Cobre <ArrowRight size={16} aria-hidden="true" /></button>
          <figure class="photo wide"><img src="/plantillas/fotos/flor-ramo.webp" alt="Florista con mandil azul cortando las puntas de un ramo" loading="lazy" /></figure>
        </div>
      </div>
    </section>

    <section class="pedido" id="pedido" aria-labelledby="pedido-t">
      <div class="wrap pedido-grid">
        <div class="pedido-intro">
          <h2 id="pedido-t">Tu pedido</h2>
          <p>Te confirmamos por mensaje cuando el ramo salga del taller.</p>
          <dl class="sum">
            <div><dt>Ramo</dt><dd>{chosen.name} · {sizes.find((s) => s.id === size)?.label}</dd></div>
            <div><dt>{how === 'entrega' ? 'Envío' : 'Recoger en taller'}</dt><dd>{delivery ? peso(delivery) : 'Sin costo'}</dd></div>
            <div class="sum-total"><dt>Total</dt><dd>{peso(total)}</dd></div>
          </dl>
        </div>

        <form onsubmit={submit} novalidate>
          <label class="field">
            <span>Ramo</span>
            <select bind:value={ramo} onchange={() => (sent = false)}>
              {#each ramos as r (r.id)}<option value={r.id}>{r.name} · {peso(r.cents[size])}</option>{/each}
            </select>
          </label>
          <fieldset class="seg">
            <legend>Cómo lo recibes</legend>
            <label class:on={how === 'entrega'}><input type="radio" bind:group={how} value="entrega" />Entrega a domicilio</label>
            <label class:on={how === 'recoger'}><input type="radio" bind:group={how} value="recoger" />Recoger en taller</label>
          </fieldset>
          <fieldset class="seg">
            <legend>Día</legend>
            <label class:on={day === 'hoy'}><input type="radio" bind:group={day} value="hoy" />Hoy</label>
            <label class:on={day === 'manana'}><input type="radio" bind:group={day} value="manana" />Mañana</label>
          </fieldset>
          <label class="field">
            <span>Mensaje para la tarjeta <small>{msg.length}/{MSG_MAX}</small></span>
            <textarea bind:value={msg} maxlength={MSG_MAX} rows="3" placeholder="Feliz cumpleaños, mamá."></textarea>
          </label>
          <label class="field">
            <span>Tu nombre</span>
            <input bind:value={from} autocomplete="name" maxlength="60" aria-invalid={!!fromError} aria-describedby="from-err" />
            {#if fromError}<small id="from-err" class="err">{fromError}</small>{/if}
          </label>
          <button class="btn lg block" type="submit">Confirmar pedido · {peso(total)}</button>
          {#if sent}
            <p class="ok" role="status">Gracias, {from.trim()}. Tu ramo {chosen.name} {how === 'entrega' ? 'sale' : 'estará listo'} {day === 'hoy' ? 'hoy' : 'mañana'} antes de las 18:00.</p>
          {/if}
        </form>
      </div>
    </section>

    <section class="visita" id="visita" aria-labelledby="visita-t">
      <div class="wrap visita-row">
        <h2 id="visita-t">Francisco Sosa, Coyoacán</h2>
        <dl>
          <div><dt>Taller</dt><dd>Lunes a sábado, 9:00 a 19:00</dd></div>
          <div><dt>Domingo</dt><dd>Solo entregas, 10:00 a 15:00</dd></div>
        </dl>
        <a class="link" href="https://www.google.com/maps/search/?api=1&query=Francisco%20Sosa%2C%20Coyoac%C3%A1n%2C%20CDMX" target="_blank" rel="noopener">Ver la zona <ArrowRight size={16} aria-hidden="true" /></a>
      </div>
    </section>
  </main>

  <footer class="foot">
    <div class="wrap foot-row">
      <span class="logo">tallo<span>.</span></span>
      <span class="credits">Fotos: direct2Florist (CC BY 2.0), Leo219 (CC BY-SA 4.0), vía Wikimedia Commons.</span>
    </div>
  </footer>
</div>

<style>
  .tallo {
    --bg: #fbfaf6;
    --bg-2: #f1efe8;
    --ink: #17241b;
    --ink-2: #56605a;
    --line: #dfdcd2;
    --accent: #a6532c;
    --serif: 'Newsreader', Georgia, serif;
    --sans: 'Manrope', system-ui, sans-serif;
    min-height: 100vh;
    background: var(--bg);
    color: var(--ink);
    font-family: var(--sans);
    font-size: 16px;
  }
  .wrap { width: min(1240px, 100% - 64px); margin-inline: auto; }
  a { color: inherit; }
  h1, h2 { font-family: var(--serif); font-weight: 400; letter-spacing: -0.02em; margin: 0; }
  em { font-style: italic; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover, .edit-link:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }

  .nav { position: sticky; top: 0; z-index: 20; background: color-mix(in srgb, var(--bg) 92%, transparent); backdrop-filter: blur(10px); border-bottom: 1px solid var(--line); }
  .nav-row { display: flex; align-items: center; gap: 36px; min-height: 68px; }
  .logo { font-family: var(--serif); font-size: 1.8rem; letter-spacing: -0.04em; text-decoration: none; }
  .logo span { color: var(--accent); }
  .nav nav { display: flex; gap: 28px; margin-left: auto; font-weight: 500; font-size: 0.95rem; }
  .nav nav a, .link {
    text-decoration: none;
    background: linear-gradient(currentColor, currentColor) 0 100% / 0 1px no-repeat;
    transition: background-size 240ms ease;
  }
  .nav nav a:hover, .link:hover { background-size: 100% 1px; }
  .link { display: inline-flex; align-items: center; gap: 8px; min-height: 44px; padding: 0; border: 0; background-color: transparent; font: 600 1rem var(--sans); color: var(--ink); cursor: pointer; }

  .btn {
    display: inline-flex; align-items: center; justify-content: center; gap: 10px; min-height: 44px; padding: 0 20px;
    border: 1px solid var(--ink); border-radius: 2px; background: var(--ink); color: var(--bg);
    font: 600 0.92rem/1 var(--sans); text-decoration: none; cursor: pointer; transition: background-color 180ms, color 180ms, transform 120ms;
  }
  .btn:hover { background: var(--bg); color: var(--ink); }
  .btn:active { transform: translateY(1px); }
  .btn.lg { min-height: 54px; padding: 0 28px; font-size: 1rem; }
  .btn.block { width: 100%; }
  :is(a, button, input, select, textarea):focus-visible { outline: 2px solid var(--accent); outline-offset: 3px; }

  .photo { margin: 0; overflow: hidden; background: var(--bg-2); }
  .photo img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 700ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .photo:hover img { transform: scale(1.025); }

  /* Inicio: la foto a todo lo ancho y el titular grande debajo, en una sola pantalla. */
  .hero { min-height: calc(100svh - 112px); display: flex; flex-direction: column; }
  .hero-photo { flex: 1; min-height: 340px; margin: 0; overflow: hidden; animation: appear 1100ms ease both; }
  .hero-photo img { display: block; width: 100%; height: 100%; object-fit: cover; object-position: 50% 45%; }
  .hero-copy { display: grid; grid-template-columns: 8fr 4fr; gap: 48px; align-items: end; padding: 40px 0 48px; animation: rise 700ms cubic-bezier(0.2, 0.7, 0.2, 1) 120ms both; }
  h1 { font-size: clamp(2.6rem, 5.2vw, 4.8rem); line-height: 1; text-wrap: balance; }
  .hero-side p { margin: 0 0 24px; line-height: 1.6; color: var(--ink-2); }
  @keyframes rise { from { opacity: 0; transform: translateY(16px); } to { opacity: 1; transform: none; } }
  @keyframes appear { from { opacity: 0; } to { opacity: 1; } }

  section h2 { font-size: clamp(2rem, 3.6vw, 3.1rem); line-height: 1.06; }
  .ramos, .semana, .pedido, .visita { padding: 112px 0; border-top: 1px solid var(--line); }

  /* Ramos como índice: número, nombre grande, mezcla y precio en una fila. */
  .ramos-head { display: flex; flex-wrap: wrap; align-items: end; justify-content: space-between; gap: 24px; margin-bottom: 40px; }
  .sizes { display: inline-flex; border: 1px solid var(--line); border-radius: 2px; }
  .sizes button {
    display: flex; flex-direction: column; align-items: flex-start; gap: 2px; min-height: 56px; padding: 8px 18px;
    border: 0; background: transparent; font: 600 0.95rem var(--sans); color: var(--ink-2); cursor: pointer; transition: background-color 160ms, color 160ms;
  }
  .sizes button + button { border-left: 1px solid var(--line); }
  .sizes button small { font-size: 0.8rem; font-weight: 400; }
  .sizes button:hover { color: var(--ink); }
  .sizes button[aria-checked='true'] { background: var(--ink); color: var(--bg); }
  .list { list-style: none; margin: 0; padding: 0; border-top: 1px solid var(--ink); }
  .row {
    display: grid; grid-template-columns: 56px 3fr 5fr 2fr 32px; align-items: baseline; gap: 16px; width: 100%;
    padding: 28px 0; border: 0; border-bottom: 1px solid var(--line); background: transparent; color: var(--ink);
    font: inherit; text-align: left; cursor: pointer; transition: padding 260ms cubic-bezier(0.2, 0.7, 0.2, 1);
  }
  .row:hover { padding-left: 12px; }
  .n { font-size: 0.85rem; color: var(--ink-2); font-variant-numeric: tabular-nums; }
  .r-name { font-family: var(--serif); font-size: clamp(1.8rem, 3vw, 2.5rem); line-height: 1; letter-spacing: -0.02em; }
  .r-mix { color: var(--ink-2); line-height: 1.5; }
  .r-price { font-size: 1.15rem; font-weight: 600; font-variant-numeric: tabular-nums; text-align: right; }
  .r-go { align-self: center; color: var(--accent); opacity: 0; transform: translateX(-6px); transition: opacity 200ms, transform 200ms; }
  .row:hover .r-go { opacity: 1; transform: none; }

  .semana { background: var(--bg-2); }
  .semana-grid { display: grid; grid-template-columns: 5fr 7fr; gap: 72px; align-items: start; }
  .photo.tall { aspect-ratio: 4 / 5; }
  .eyebrow { margin: 0 0 16px; font-size: 0.85rem; font-weight: 600; letter-spacing: 0.08em; text-transform: uppercase; color: var(--accent); }
  .semana-copy > p:not(.eyebrow) { margin: 24px 0 12px; max-width: 32rem; line-height: 1.7; color: var(--ink-2); font-size: 1.05rem; }
  .photo.wide { margin-top: 40px; aspect-ratio: 16 / 9; }

  .pedido-grid { display: grid; grid-template-columns: 5fr 7fr; gap: 72px; align-items: start; }
  .pedido-intro { position: sticky; top: 100px; }
  .pedido-intro > p { margin: 16px 0 32px; color: var(--ink-2); line-height: 1.6; }
  .sum { margin: 0; border-top: 1px solid var(--ink); }
  .sum div { display: flex; justify-content: space-between; gap: 16px; padding: 14px 0; border-bottom: 1px solid var(--line); }
  .sum dt { color: var(--ink-2); }
  .sum dd { margin: 0; font-weight: 600; text-align: right; }
  .sum-total dd { font-family: var(--serif); font-size: 2rem; font-weight: 400; }
  form { display: grid; gap: 24px; }
  .field { display: flex; flex-direction: column; gap: 8px; }
  .field span, legend { display: flex; justify-content: space-between; font-size: 0.9rem; font-weight: 600; }
  .field small { font-weight: 400; color: var(--ink-2); font-variant-numeric: tabular-nums; }
  .field input, .field select, .field textarea {
    width: 100%; min-height: 50px; padding: 12px 14px; border: 1px solid var(--line); border-radius: 2px; box-shadow: none;
    background: #fff; font: inherit; font-size: 16px; color: var(--ink); resize: vertical;
  }
  .field :is(input, select, textarea):focus { border-color: var(--ink); box-shadow: none; }
  .seg { display: grid; grid-template-columns: 1fr 1fr; gap: 0; margin: 0; padding: 0; border: 0; }
  .seg legend { margin-bottom: 8px; }
  .seg label {
    display: grid; place-items: center; min-height: 50px; padding: 0 12px; border: 1px solid var(--line); text-align: center;
    font-weight: 500; cursor: pointer; transition: background-color 160ms, color 160ms, border-color 160ms;
  }
  .seg label + label { border-left: 0; }
  .seg label:hover { border-color: var(--ink); }
  .seg label.on { background: var(--ink); border-color: var(--ink); color: var(--bg); }
  .seg input { position: absolute; opacity: 0; pointer-events: none; }
  .seg label:has(input:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }
  .err { color: #9b2c1c; font-size: 0.88rem; }
  .ok { margin: 0; padding: 16px; background: #e6ede4; color: #24402a; line-height: 1.5; }

  .visita-row { display: grid; grid-template-columns: 6fr 4fr 2fr; gap: 48px; align-items: end; }
  .visita h2 { font-size: clamp(2.6rem, 5.6vw, 5rem); line-height: 0.98; letter-spacing: -0.035em; }
  .visita dl { margin: 0; }
  .visita dl div { padding: 10px 0; border-bottom: 1px solid var(--line); }
  .visita dt { font-size: 0.85rem; color: var(--ink-2); }
  .visita dd { margin: 2px 0 0; font-weight: 600; }

  .foot { padding: 32px 0; border-top: 1px solid var(--line); font-size: 0.85rem; color: var(--ink-2); }
  .foot-row { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: baseline; gap: 12px 32px; }
  .foot .logo { font-size: 1.4rem; color: var(--ink); }
  .credits { font-size: 0.8rem; }

  @media (max-width: 900px) {
    .wrap { width: calc(100% - 40px); }
    .nav nav { display: none; }
    .nav .btn { margin-left: auto; }
    .hero { min-height: 0; }
    .hero-photo { flex: none; aspect-ratio: 4 / 3; min-height: 0; }
    .hero-copy, .semana-grid, .pedido-grid, .visita-row { grid-template-columns: 1fr; gap: 28px; }
    .ramos, .semana, .pedido, .visita { padding: 72px 0; }
    .row { grid-template-columns: 40px 1fr auto; row-gap: 6px; }
    .r-mix { grid-column: 2 / -1; grid-row: 2; }
    .r-go { display: none; }
    .photo.tall { aspect-ratio: 3 / 2; }
    .pedido-intro { position: static; }
  }
  @media (max-width: 480px) {
    .wrap { width: calc(100% - 32px); }
    .demo span { display: none; }
    .sizes { width: 100%; }
    .sizes button { flex: 1; }
    .hero-side .btn { width: 100%; }
  }
  @media (prefers-reduced-motion: reduce) {
    .hero-photo, .hero-copy { animation: none; }
    .photo img, .row, .r-go, .btn, .nav nav a, .link { transition: none; }
    .photo:hover img { transform: none; }
  }
</style>
