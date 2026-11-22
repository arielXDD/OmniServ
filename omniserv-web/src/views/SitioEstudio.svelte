<script lang="ts">
  import { ArrowLeft, ArrowUpRight, Check } from 'lucide-svelte';

  // Plantilla "Sitio de estudio de entrenamiento": horario semanal con cupo por clase, reserva de lugar y membresías.
  // Clases, coaches y precios de ejemplo.
  let { onBack }: { onBack: () => void } = $props();

  type Kind = 'Fuerza' | 'Acondicionamiento' | 'Movilidad';
  type Slot = { id: string; time: string; name: string; kind: Kind; coach: string; cap: number; booked: number };
  const dayNames = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb'];
  const base: Omit<Slot, 'id' | 'booked'>[] = [
    { time: '06:30', name: 'Fuerza básica', kind: 'Fuerza', coach: 'Renata', cap: 12 },
    { time: '07:45', name: 'Kettlebell', kind: 'Acondicionamiento', coach: 'Íker', cap: 14 },
    { time: '09:00', name: 'Movilidad y core', kind: 'Movilidad', coach: 'Sofía', cap: 16 },
    { time: '18:00', name: 'Levantamiento', kind: 'Fuerza', coach: 'Renata', cap: 10 },
    { time: '19:15', name: 'Circuito metabólico', kind: 'Acondicionamiento', coach: 'Íker', cap: 18 },
    { time: '20:30', name: 'Estiramiento guiado', kind: 'Movilidad', coach: 'Sofía', cap: 16 },
  ];
  // Cupo ocupado fijo por día para que la demo sea estable; el sábado solo hay clases de mañana.
  let schedule = $state<Slot[][]>(
    dayNames.map((_, d) =>
      base
        .filter((_, i) => d < 5 || i < 3)
        .map((c, i) => ({ ...c, id: `${d}-${i}`, booked: Math.min(c.cap, (d * 5 + i * 7) % (c.cap + 3)) })),
    ),
  );
  const kinds: ('Todas' | Kind)[] = ['Todas', 'Fuerza', 'Acondicionamiento', 'Movilidad'];
  const plans = [
    { id: 'suelta', name: 'Clase suelta', price: 180, note: 'Una clase, cuando quieras.', perks: ['Reserva hasta 7 días antes', 'Toalla y casillero'] },
    { id: 'ocho', name: '8 clases al mes', price: 1190, note: 'Dos por semana, el ritmo para empezar.', perks: ['Valoración inicial', 'App con tu progreso', 'Cambia la clase sin costo'] },
    { id: 'libre', name: 'Ilimitado', price: 1690, note: 'Todas las clases del horario.', perks: ['Valoración cada 8 semanas', 'Plan de fuerza personal', 'Invitado gratis una vez al mes'], best: true },
  ];

  let day = $state(Math.min(5, Math.max(0, new Date().getDay() - 1)));
  let kind = $state<(typeof kinds)[number]>('Todas');
  let mine = $state<Set<string>>(new Set());
  let quarterly = $state(false);
  let toast = $state<string | null>(null);

  const visible = $derived(schedule[day].filter((c) => kind === 'Todas' || c.kind === kind));
  const money = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: 0 });
  const priceOf = (p: (typeof plans)[number]) => (quarterly && p.id !== 'suelta' ? Math.round(p.price * 0.9) : p.price);

  function toggle(c: Slot) {
    const next = new Set(mine);
    if (next.has(c.id)) { next.delete(c.id); c.booked -= 1; toast = `Liberaste tu lugar en ${c.name}.`; }
    else if (c.booked < c.cap) { next.add(c.id); c.booked += 1; toast = `Lugar apartado: ${c.name}, ${dayNames[day]} ${c.time} con ${c.coach}.`; }
    mine = next;
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Archivo:wdth,wght@62..125,400..800&family=Inter+Tight:wght@400;500;600&display=swap" />
</svelte:head>

<div class="pulso">
  <div class="demo">
    <button type="button" onclick={onBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
    <a class="edit-link" href="?editor=estudio">Editar este sitio</a>
    <span>Plantilla de ejemplo · Sitio de estudio de entrenamiento</span>
  </div>

  <header class="nav">
    <div class="wrap nav-row">
      <a class="logo" href="#inicio">PULSO<span>/</span>ESTUDIO</a>
      <nav aria-label="Secciones">
        <a href="#horario">Horario</a>
        <a href="#membresias">Membresías</a>
        <a href="#estudio">El estudio</a>
      </nav>
      <a class="btn" href="#horario">Reserva tu clase</a>
    </div>
  </header>

  <main>
    <section class="hero" id="inicio">
      <img class="hero-bg" src="/plantillas/fotos/gym-discos.webp" alt="" />
      <div class="wrap hero-inner">
        <p class="tag"><span class="live" aria-hidden="true"></span>Clases de 50 minutos · Grupos de máximo 18</p>
        <h1>Entrena con gente <span>que sí llega.</span></h1>
        <div class="hero-row">
          <p class="lede">Fuerza, acondicionamiento y movilidad con coach en cada clase. Apartas tu lugar desde el celular y llegas a entrenar.</p>
          <a class="btn lg" href="#horario">Ver el horario <ArrowUpRight size={20} aria-hidden="true" /></a>
        </div>
      </div>
      <div class="ticker" aria-hidden="true">
        <div>{#each Array(2) as _}<span>FUERZA</span><i>✦</i><span>KETTLEBELL</span><i>✦</i><span>MOVILIDAD</span><i>✦</i><span>CIRCUITO</span><i>✦</i><span>LEVANTAMIENTO</span><i>✦</i>{/each}</div>
      </div>
    </section>

    <section class="horario" id="horario" aria-labelledby="horario-t">
      <div class="wrap">
        <div class="head">
          <h2 id="horario-t">Horario de la semana</h2>
          <p>Toca <strong>Reservar</strong> para apartar tu lugar. Puedes liberarlo hasta 2 horas antes de la clase.</p>
        </div>
        <div class="controls">
          <div class="days" role="tablist" aria-label="Día">
            {#each dayNames as d, i (d)}
              <button type="button" role="tab" aria-selected={day === i} class:on={day === i} onclick={() => (day = i)}>{d}</button>
            {/each}
          </div>
          <div class="kinds" role="group" aria-label="Tipo de clase">
            {#each kinds as k (k)}
              <button type="button" aria-pressed={kind === k} class:on={kind === k} onclick={() => (kind = k)}>{k}</button>
            {/each}
          </div>
        </div>
        <ul class="slots">
          {#each visible as c (c.id)}
            {@const left = c.cap - c.booked}
            {@const isMine = mine.has(c.id)}
            <li class:mine={isMine}>
              <span class="s-time">{c.time}</span>
              <div class="s-name"><strong>{c.name}</strong><small>{c.kind} · con {c.coach}</small></div>
              <div class="s-cap">
                <span class="bar" aria-hidden="true"><i style="width: {(c.booked / c.cap) * 100}%"></i></span>
                <small>{left === 0 ? 'Llena' : left <= 3 ? `Quedan ${left}` : `${left} lugares libres`}</small>
              </div>
              <button type="button" class="s-btn" class:on={isMine} disabled={!isMine && left === 0} onclick={() => toggle(c)}>
                {#if isMine}<Check size={16} aria-hidden="true" /> Tu lugar{:else if left === 0}Lista de espera{:else}Reservar{/if}
              </button>
            </li>
          {:else}
            <li class="empty">No hay clases de este tipo el {dayNames[day].toLowerCase()}.</li>
          {/each}
        </ul>
        <p class="toast" role="status" aria-live="polite">{toast ?? ''}</p>
      </div>
    </section>

    <section class="membresias" id="membresias" aria-labelledby="mem-t">
      <div class="wrap">
        <div class="head">
          <h2 id="mem-t">Membresías</h2>
          <label class="switch">
            <input type="checkbox" bind:checked={quarterly} />
            <span class="track" aria-hidden="true"><i></i></span>
            Pago trimestral <em>−10 %</em>
          </label>
        </div>
        <div class="plans">
          {#each plans as p (p.id)}
            <article class="plan" class:best={p.best}>
              {#if p.best}<span class="flag">El más elegido</span>{/if}
              <h3>{p.name}</h3>
              <p class="note">{p.note}</p>
              <p class="price"><strong>{money(priceOf(p))}</strong><small>{p.id === 'suelta' ? '/ clase' : '/ mes'}</small></p>
              <ul>{#each p.perks as perk (perk)}<li><Check size={16} aria-hidden="true" />{perk}</li>{/each}</ul>
              <a class="btn block" class:ghost={!p.best} href="#horario">Empezar</a>
            </article>
          {/each}
        </div>
      </div>
    </section>

    <section class="estudio" id="estudio" aria-labelledby="est-t">
      <div class="wrap estudio-grid">
        <figure class="photo wide"><img src="/plantillas/fotos/gym-estudio.webp" alt="Sala de entrenamiento funcional con barras, cajas, balones y pizarrón" loading="lazy" /></figure>
        <div class="est-copy">
          <h2 id="est-t">Un solo salón, bien equipado.</h2>
          <p>320 m² con piso de hule, 14 racks, kettlebells de 8 a 32 kg y regaderas. Nada de filas para las máquinas.</p>
          <dl>
            <div><dt>Coaches certificados</dt><dd>6</dd></div>
            <div><dt>Clases por semana</dt><dd>33</dd></div>
          </dl>
        </div>
        <figure class="photo sq"><img src="/plantillas/fotos/gym-kettlebell.webp" alt="Persona haciendo un levantamiento con kettlebell sobre una rodilla" loading="lazy" /></figure>
      </div>
    </section>
  </main>

  <footer class="foot">
    <div class="wrap foot-grid">
      <span class="logo">PULSO<span>/</span>ESTUDIO</span>
      <p>Av. Coyoacán 1435, Del Valle. Estacionamiento para bicicletas.</p>
      <p>Lunes a viernes 6:00 a 22:00 · Sábado 7:00 a 13:00</p>
      <p class="credits">Fotos: Aditya Oberai (CC BY-SA 4.0), Shixart1985 (CC BY 2.0) y Cpl. Reece Lodder (dominio público), vía Wikimedia Commons.</p>
    </div>
  </footer>
</div>

<style>
  .pulso {
    --bg: #0b0b0a;
    --bg-2: #161614;
    --ink: #f1f0ea;
    --ink-2: #9c9a92;
    --line: #2a2a27;
    --accent: #d7ff3a;
    --cond: 'Archivo', system-ui, sans-serif;
    --sans: 'Inter Tight', system-ui, sans-serif;
    min-height: 100vh;
    background: var(--bg);
    color: var(--ink);
    font-family: var(--sans);
    font-size: 16px;
  }
  .wrap { width: min(1280px, 100% - 64px); margin-inline: auto; }
  a { color: inherit; }
  h1, h2, h3 { margin: 0; font-family: var(--cond); font-weight: 800; font-variation-settings: 'wdth' 70; text-transform: uppercase; letter-spacing: -0.01em; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #000; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover, .edit-link:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }

  .nav { position: sticky; top: 0; z-index: 20; background: rgba(11, 11, 10, 0.86); backdrop-filter: blur(10px); border-bottom: 1px solid var(--line); }
  .nav-row { display: flex; align-items: center; gap: 40px; min-height: 64px; }
  .logo { font-family: var(--cond); font-weight: 800; font-variation-settings: 'wdth' 110; letter-spacing: 0.04em; text-decoration: none; }
  .logo span { color: var(--accent); margin: 0 4px; }
  .nav nav { display: flex; gap: 32px; margin-left: auto; color: var(--ink-2); font-weight: 500; }
  .nav nav a { text-decoration: none; transition: color 160ms; }
  .nav nav a:hover { color: var(--accent); }

  .btn {
    white-space: nowrap;
    display: inline-flex; align-items: center; justify-content: center; gap: 10px; min-height: 44px; padding: 0 20px;
    border: 1px solid var(--accent); border-radius: 0; background: var(--accent); color: #0b0b0a;
    font: 700 0.92rem/1 var(--sans); text-transform: uppercase; letter-spacing: 0.04em; text-decoration: none; cursor: pointer;
    transition: background-color 160ms, color 160ms, transform 120ms;
  }
  .btn:hover { background: #ecffa0; }
  .btn:active { transform: translateY(1px); }
  .btn.ghost { background: transparent; color: var(--ink); border-color: #4a4a45; }
  .btn.ghost:hover { border-color: var(--accent); color: var(--accent); }
  .btn.lg { min-height: 58px; padding: 0 28px; font-size: 1rem; }
  .btn.block { width: 100%; }
  .btn :global(svg) { transition: transform 200ms; }
  .btn:hover :global(svg) { transform: translate(2px, -2px); }
  :is(a, button, input):focus-visible { outline: 2px solid var(--accent); outline-offset: 3px; }

  .hero { position: relative; min-height: calc(100svh - 108px); display: flex; flex-direction: column; justify-content: flex-end; overflow: hidden; border-bottom: 1px solid var(--line); }
  .hero-bg { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; filter: grayscale(1) contrast(1.15) brightness(0.55); animation: zoom 1600ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  .hero::before { content: ''; position: absolute; inset: 0; z-index: 1; background: linear-gradient(180deg, rgba(11, 11, 10, 0.1) 0%, rgba(11, 11, 10, 0.92) 78%); }
  .hero-inner { position: relative; z-index: 2; padding: 120px 0 48px; }
  .tag { display: inline-flex; align-items: center; gap: 10px; margin: 0 0 20px; color: var(--ink-2); font-weight: 500; }
  .live { width: 8px; height: 8px; border-radius: 50%; background: var(--accent); box-shadow: 0 0 0 0 var(--accent); animation: ping 1800ms infinite; }
  h1 { font-size: clamp(3.6rem, 11vw, 10.5rem); line-height: 0.84; animation: rise 800ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  h1 span { display: block; color: var(--accent); }
  .hero-row { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: flex-end; gap: 24px; margin-top: 32px; }
  .lede { margin: 0; max-width: 34rem; font-size: 1.12rem; line-height: 1.55; color: #cfcdc4; }
  .ticker { position: relative; z-index: 2; overflow: hidden; border-top: 1px solid var(--line); background: var(--bg); }
  .ticker div { display: flex; gap: 28px; width: max-content; padding: 16px 0; animation: slide 28s linear infinite; font-family: var(--cond); font-weight: 700; font-variation-settings: 'wdth' 80; font-size: 1.3rem; color: var(--ink-2); }
  .ticker i { color: var(--accent); font-style: normal; }
  @keyframes zoom { from { transform: scale(1.08); } to { transform: none; } }
  @keyframes rise { from { opacity: 0; transform: translateY(24px); } to { opacity: 1; transform: none; } }
  @keyframes slide { to { transform: translateX(-50%); } }
  @keyframes ping { 70% { box-shadow: 0 0 0 10px transparent; } 100% { box-shadow: 0 0 0 0 transparent; } }

  section h2 { font-size: clamp(2.6rem, 6vw, 5.4rem); line-height: 0.9; }
  .horario, .membresias, .estudio { padding: 104px 0; border-bottom: 1px solid var(--line); }
  .head { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: flex-end; gap: 24px; margin-bottom: 40px; }
  .head p { margin: 0; max-width: 28rem; color: var(--ink-2); line-height: 1.55; }
  .head p strong { color: var(--ink); }

  .controls { display: flex; flex-wrap: wrap; justify-content: space-between; gap: 16px; margin-bottom: 8px; }
  .days, .kinds { display: flex; flex-wrap: wrap; gap: 6px; }
  .days button, .kinds button {
    min-height: 44px; padding: 0 18px; border: 1px solid var(--line); background: transparent; color: var(--ink-2);
    font: 600 0.92rem/1 var(--sans); cursor: pointer; transition: border-color 150ms, color 150ms, background-color 150ms;
  }
  .days button { min-width: 64px; font-family: var(--cond); font-size: 1.1rem; font-variation-settings: 'wdth' 80; text-transform: uppercase; }
  .kinds button { border-radius: 999px; }
  :is(.days, .kinds) button:hover { border-color: var(--ink-2); color: var(--ink); }
  :is(.days, .kinds) button.on { background: var(--ink); border-color: var(--ink); color: var(--bg); }

  .slots { list-style: none; margin: 16px 0 0; padding: 0; border-top: 1px solid var(--line); }
  .slots li { display: grid; grid-template-columns: 120px 1fr 260px 180px; gap: 24px; align-items: center; padding: 20px 0; border-bottom: 1px solid var(--line); transition: background-color 200ms, padding 240ms; }
  .slots li:hover { background: var(--bg-2); padding-inline: 16px; }
  .slots li.mine { background: #1a1f0b; padding-inline: 16px; }
  .s-time { font-family: var(--cond); font-weight: 700; font-variation-settings: 'wdth' 75; font-size: 2.4rem; font-variant-numeric: tabular-nums; }
  .s-name strong { display: block; font-size: 1.15rem; }
  .s-name small { color: var(--ink-2); }
  .s-cap { display: grid; gap: 8px; }
  .bar { height: 4px; background: var(--line); }
  .bar i { display: block; height: 100%; background: var(--accent); transition: width 300ms; }
  .s-cap small { color: var(--ink-2); font-size: 0.85rem; }
  .s-btn {
    display: inline-flex; align-items: center; justify-content: center; gap: 6px; min-height: 44px; border: 1px solid #4a4a45; background: transparent; color: var(--ink);
    font: 700 0.85rem/1 var(--sans); text-transform: uppercase; letter-spacing: 0.04em; cursor: pointer; transition: all 150ms;
  }
  .s-btn:hover:not(:disabled) { border-color: var(--accent); color: var(--accent); }
  .s-btn.on { background: var(--accent); border-color: var(--accent); color: var(--bg); }
  .s-btn:disabled { color: #5d5c57; cursor: not-allowed; }
  .empty { display: block !important; color: var(--ink-2); }
  .toast { min-height: 1.5em; margin: 20px 0 0; color: var(--accent); font-weight: 500; }

  .switch { display: inline-flex; align-items: center; gap: 12px; font-weight: 600; cursor: pointer; }
  .switch em { font-style: normal; color: var(--accent); }
  .switch input { position: absolute; opacity: 0; }
  .track { width: 48px; height: 26px; border-radius: 999px; background: var(--line); position: relative; transition: background-color 200ms; }
  .track i { position: absolute; top: 3px; left: 3px; width: 20px; height: 20px; border-radius: 50%; background: var(--ink); transition: transform 200ms; }
  .switch input:checked + .track { background: var(--accent); }
  .switch input:checked + .track i { transform: translateX(22px); background: var(--bg); }
  .switch input:focus-visible + .track { outline: 2px solid var(--accent); outline-offset: 3px; }

  .plans { display: grid; grid-template-columns: repeat(3, 1fr); gap: 1px; background: var(--line); border: 1px solid var(--line); }
  .plan { position: relative; display: flex; flex-direction: column; gap: 16px; padding: 36px; background: var(--bg); }
  .plan.best { background: var(--bg-2); }
  .flag { position: absolute; top: 0; right: 0; padding: 8px 12px; background: var(--accent); color: var(--bg); font-size: 0.78rem; font-weight: 700; text-transform: uppercase; letter-spacing: 0.06em; }
  .plan h3 { font-size: 2rem; }
  .note { margin: 0; color: var(--ink-2); }
  .price { margin: 8px 0; display: flex; align-items: baseline; gap: 8px; }
  .price strong { font-family: var(--cond); font-weight: 800; font-variation-settings: 'wdth' 75; font-size: 3.6rem; line-height: 1; }
  .price small { color: var(--ink-2); }
  .plan ul { list-style: none; margin: 0 0 12px; padding: 0; display: grid; gap: 10px; flex: 1; }
  .plan li { display: flex; gap: 10px; align-items: flex-start; color: #cfcdc4; line-height: 1.4; }
  .plan li :global(svg) { flex: none; color: var(--accent); margin-top: 2px; }

  .estudio-grid { display: grid; grid-template-columns: 7fr 5fr; grid-template-rows: auto auto; gap: 24px 48px; }
  .photo { margin: 0; overflow: hidden; background: var(--bg-2); }
  .photo img { display: block; width: 100%; height: 100%; object-fit: cover; filter: grayscale(0.85) contrast(1.05); transition: filter 600ms, transform 800ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .photo:hover img { filter: none; transform: scale(1.02); }
  .wide { grid-row: span 2; aspect-ratio: 4 / 3.4; }
  .sq { aspect-ratio: 16 / 10; }
  .est-copy p { margin: 20px 0 0; color: var(--ink-2); line-height: 1.6; font-size: 1.05rem; }
  .est-copy dl { display: grid; grid-template-columns: 1fr 1fr; margin: 28px 0 0; border-top: 1px solid var(--line); }
  .est-copy dl div { padding-top: 16px; }
  .est-copy dt { color: var(--ink-2); font-size: 0.85rem; }
  .est-copy dd { margin: 4px 0 0; font-family: var(--cond); font-weight: 800; font-variation-settings: 'wdth' 75; font-size: 3rem; color: var(--accent); }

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
    .hero-inner { padding-top: 96px; }
    .horario, .membresias, .estudio { padding: 72px 0; }
    .slots li { grid-template-columns: 84px 1fr; row-gap: 12px; }
    .s-time { font-size: 1.9rem; }
    .s-cap { grid-column: 1 / -1; }
    .s-btn { grid-column: 1 / -1; }
    .plans, .estudio-grid, .foot-grid { grid-template-columns: 1fr; }
    .wide { grid-row: auto; }
  }
  @media (max-width: 480px) {
    .wrap { width: calc(100% - 32px); }
    .demo span { display: none; }
    .nav .btn { padding: 0 12px; font-size: 0.8rem; }
    .hero-row .btn { width: 100%; }
    .days button { min-width: 0; flex: 1; padding: 0 8px; }
    .plan { padding: 28px 22px; }
  }
  @media (prefers-reduced-motion: reduce) {
    .hero-bg, h1, .ticker div, .live { animation: none; }
    .photo img, .slots li, .btn, .bar i { transition: none; }
  }
</style>
