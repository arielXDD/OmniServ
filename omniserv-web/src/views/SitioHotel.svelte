<script lang="ts">
  import { ArrowLeft, ArrowRight, Minus, Plus, Check } from 'lucide-svelte';

  // Plantilla "Sitio de hotel boutique": habitaciones con tarifa por noche, reserva con fechas e impuestos, y experiencias.
  // Tarifas de ejemplo; impuestos: IVA 16 % + hospedaje 3 %.
  let { onBack }: { onBack: () => void } = $props();

  const rooms = [
    { id: 'suite', name: 'Suite Dosel', size: 48, guests: 2, price: 5800, img: 'hotel-dosel', alt: 'Cama con dosel y cortinas de gasa en una suite de techos altos', note: 'Cama con dosel, tina y balcón al patio.' },
    { id: 'estudio', name: 'Estudio Jardín', size: 36, guests: 2, price: 4200, img: 'hotel-salon', alt: 'Salón con sofá cama, escritorio de madera y puertas al jardín', note: 'Sala con sofá cama y salida directa al jardín.' },
    { id: 'familiar', name: 'Casa del Patio', size: 70, guests: 4, price: 7900, img: 'hotel-comedor', alt: 'Comedor con mesa redonda y sillones de mimbre bajo techo alto', note: 'Dos recámaras y comedor privado para cuatro.' },
  ];
  const TAX = 0.19;
  const iso = (d: Date) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
  const today = new Date();
  const minDate = iso(today);

  let arrival = $state(iso(new Date(today.getFullYear(), today.getMonth(), today.getDate() + 14)));
  let nights = $state(2);
  let guests = $state(2);
  let room = $state('suite');
  let name = $state('');
  let email = $state('');
  let errors = $state<Record<string, string>>({});
  let code = $state<string | null>(null);

  const chosen = $derived(rooms.find((r) => r.id === room)!);
  const departure = $derived.by(() => {
    const [y, m, d] = arrival.split('-').map(Number);
    return new Date(y, m - 1, d + nights);
  });
  const subtotal = $derived(chosen.price * nights);
  const taxes = $derived(Math.round(subtotal * TAX));
  const fmt = (d: Date) => d.toLocaleDateString('es-MX', { weekday: 'short', day: 'numeric', month: 'short' });
  const arrivalDate = $derived.by(() => { const [y, m, d] = arrival.split('-').map(Number); return new Date(y, m - 1, d); });
  const money = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: 0 });

  function choose(id: string) {
    room = id;
    const r = rooms.find((x) => x.id === id)!;
    if (guests > r.guests) guests = r.guests;
    code = null;
    document.getElementById('reservar')?.scrollIntoView({ behavior: 'smooth' });
  }
  function submit(e: SubmitEvent) {
    e.preventDefault();
    const next: Record<string, string> = {};
    if (!arrival || arrival < minDate) next.arrival = 'Elige una fecha desde hoy.';
    if (guests > chosen.guests) next.guests = `${chosen.name} es para ${chosen.guests} huéspedes.`;
    if (name.trim().length < 2) next.name = 'Escribe el nombre del titular.';
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email.trim())) next.email = 'Escribe un correo válido.';
    errors = next;
    code = Object.keys(next).length ? null : `CE-${arrival.slice(5).replace('-', '')}${rooms.indexOf(chosen) + 1}${nights}`;
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Cormorant+Garamond:ital,wght@0,400;0,500;1,400&family=Manrope:wght@400;500;600&display=swap" />
</svelte:head>

<div class="casona">
  <div class="demo">
    <button type="button" onclick={onBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
    <a class="edit-link" href="?editor=hotel">Editar este sitio</a>
    <span>Plantilla de ejemplo · Sitio de hotel boutique</span>
  </div>

  <header class="nav">
    <div class="wrap nav-row">
      <nav aria-label="Secciones">
        <a href="#habitaciones">Habitaciones</a>
        <a href="#experiencias">Experiencias</a>
      </nav>
      <a class="logo" href="#inicio">Casona Encino<small>San Miguel de Allende</small></a>
      <a class="btn" href="#reservar">Reservar</a>
    </div>
  </header>

  <main>
    <section class="hero" id="inicio">
      <img class="hero-bg" src="/plantillas/fotos/hotel-fachada.webp" alt="" />
      <div class="hero-copy">
        <p class="tag">Doce habitaciones · Centro histórico</p>
        <h1>Una casa antigua, <em>para pocos huéspedes.</em></h1>
        <a class="btn lg light" href="#reservar">Ver disponibilidad <ArrowRight size={18} aria-hidden="true" /></a>
      </div>
    </section>

    <section class="intro">
      <div class="wrap intro-grid">
        <p class="big">Restauramos una casona de 1782 con patio de naranjos, techos de viga y una cocina que abre solo para quien se hospeda.</p>
        <dl>
          <div><dt>Desayuno</dt><dd>Incluido</dd></div>
          <div><dt>Entrada</dt><dd>15:00</dd></div>
          <div><dt>Salida</dt><dd>12:00</dd></div>
        </dl>
      </div>
    </section>

    <section class="rooms" id="habitaciones" aria-labelledby="rooms-t">
      <div class="wrap">
        <h2 id="rooms-t">Habitaciones</h2>
        <div class="room-list">
          {#each rooms as r, i (r.id)}
            <article class="room" class:flip={i % 2 === 1}>
              <figure class="photo"><img src="/plantillas/fotos/{r.img}.webp" alt={r.alt} loading="lazy" /></figure>
              <div class="room-copy">
                <span class="idx">0{i + 1}</span>
                <h3>{r.name}</h3>
                <p>{r.note}</p>
                <ul><li>{r.size} m²</li><li>Hasta {r.guests} huéspedes</li><li>Desayuno incluido</li></ul>
                <p class="rate">desde <strong>{money(r.price)}</strong> por noche</p>
                <button type="button" class="link" onclick={() => choose(r.id)}>Elegir esta habitación <ArrowRight size={16} aria-hidden="true" /></button>
              </div>
            </article>
          {/each}
        </div>
      </div>
    </section>

    <section class="reservar" id="reservar" aria-labelledby="res-t">
      <div class="wrap res-grid">
        <form onsubmit={submit} novalidate>
          <h2 id="res-t">Reserva tu estancia</h2>
          <div class="fields">
            <label class="field">
              <span>Llegada</span>
              <input type="date" bind:value={arrival} min={minDate} onchange={() => (code = null)} aria-invalid={!!errors.arrival} />
              {#if errors.arrival}<small class="err">{errors.arrival}</small>{/if}
            </label>
            <div class="field">
              <span id="n-l">Noches</span>
              <div class="stepper" role="group" aria-labelledby="n-l">
                <button type="button" aria-label="Una noche menos" disabled={nights <= 1} onclick={() => { nights -= 1; code = null; }}><Minus size={16} /></button>
                <output>{nights}</output>
                <button type="button" aria-label="Una noche más" disabled={nights >= 14} onclick={() => { nights += 1; code = null; }}><Plus size={16} /></button>
              </div>
            </div>
            <div class="field">
              <span id="g-l">Huéspedes</span>
              <div class="stepper" role="group" aria-labelledby="g-l">
                <button type="button" aria-label="Un huésped menos" disabled={guests <= 1} onclick={() => { guests -= 1; code = null; }}><Minus size={16} /></button>
                <output>{guests}</output>
                <button type="button" aria-label="Un huésped más" disabled={guests >= 4} onclick={() => { guests += 1; code = null; }}><Plus size={16} /></button>
              </div>
              {#if errors.guests}<small class="err">{errors.guests}</small>{/if}
            </div>
            <label class="field wide">
              <span>Habitación</span>
              <select bind:value={room} onchange={() => (code = null)}>
                {#each rooms as r (r.id)}<option value={r.id}>{r.name} · {money(r.price)} / noche · {r.guests} huéspedes</option>{/each}
              </select>
            </label>
            <label class="field half">
              <span>Nombre del titular</span>
              <input bind:value={name} autocomplete="name" maxlength="60" aria-invalid={!!errors.name} />
              {#if errors.name}<small class="err">{errors.name}</small>{/if}
            </label>
            <label class="field half">
              <span>Correo</span>
              <input bind:value={email} type="email" autocomplete="email" maxlength="80" aria-invalid={!!errors.email} />
              {#if errors.email}<small class="err">{errors.email}</small>{/if}
            </label>
          </div>
          <button class="btn lg block" type="submit">Confirmar reserva</button>
          <p class="fine">Sin cargo hoy. Cancelación gratuita hasta 7 días antes de la llegada.</p>
        </form>

        <aside class="folio" aria-live="polite" aria-label="Resumen de la reserva">
          <figure class="photo"><img src="/plantillas/fotos/{chosen.img}.webp" alt="" /></figure>
          <div class="folio-body">
            <p class="eyebrow">Tu estancia</p>
            <h3>{chosen.name}</h3>
            <p class="dates">{fmt(arrivalDate)} — {fmt(departure)} · {guests} {guests === 1 ? 'huésped' : 'huéspedes'}</p>
            <dl>
              <div><dt>{money(chosen.price)} × {nights} {nights === 1 ? 'noche' : 'noches'}</dt><dd>{money(subtotal)}</dd></div>
              <div><dt>IVA e impuesto de hospedaje</dt><dd>{money(taxes)}</dd></div>
              <div class="sum"><dt>Total</dt><dd>{money(subtotal + taxes)}</dd></div>
            </dl>
            {#if code}
              <p class="ok" role="status"><Check size={16} aria-hidden="true" /> Reserva <strong>{code}</strong> confirmada. Enviamos los detalles a {email}.</p>
            {/if}
          </div>
        </aside>
      </div>
    </section>

    <section class="exp" id="experiencias" aria-labelledby="exp-t">
      <div class="wrap">
        <h2 id="exp-t">Durante tu estancia</h2>
        <div class="exp-grid">
          <article><span>I</span><h3>Desayuno en el patio</h3><p>Pan de la casa, fruta de temporada y chilaquiles hechos al momento, de 8:00 a 11:30.</p></article>
          <article><span>II</span><h3>Recorrido a pie</h3><p>Los sábados a las 10:00, con una historiadora local, por las calles que no salen en las guías.</p></article>
          <article><span>III</span><h3>Cena de seis tiempos</h3><p>Jueves y viernes, solo para huéspedes, con vinos de Guanajuato y Querétaro.</p></article>
        </div>
      </div>
    </section>
  </main>

  <footer class="foot">
    <div class="wrap foot-grid">
      <span class="logo">Casona Encino<small>San Miguel de Allende</small></span>
      <p>Calle de Hospicio 22, Centro. A tres cuadras de la Parroquia.</p>
      <p>Recepción las 24 horas · reservas@ejemplo.mx</p>
      <p class="credits">Fotos: Basile Morin (CC BY-SA 4.0), vía Wikimedia Commons. Tarifas de ejemplo.</p>
    </div>
  </footer>
</div>

<style>
  .casona {
    --bg: #f1ebe0;
    --bg-2: #e6ddcc;
    --ink: #1f1a14;
    --ink-2: #6b5f50;
    --line: #d3c7b3;
    --accent: #8a6a3a;
    --dark: #1b1712;
    --serif: 'Cormorant Garamond', Georgia, serif;
    --sans: 'Manrope', system-ui, sans-serif;
    min-height: 100vh;
    background: var(--bg);
    color: var(--ink);
    font-family: var(--sans);
    font-size: 16px;
  }
  .wrap { width: min(1240px, 100% - 64px); margin-inline: auto; }
  a { color: inherit; }
  h1, h2, h3 { margin: 0; font-family: var(--serif); font-weight: 400; letter-spacing: -0.01em; }
  em { font-style: italic; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover, .edit-link:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }

  .nav { position: sticky; top: 0; z-index: 20; background: var(--bg); border-bottom: 1px solid var(--line); }
  .nav-row { display: grid; grid-template-columns: 1fr auto 1fr; align-items: center; min-height: 76px; }
  .nav nav { display: flex; gap: 28px; font-size: 0.82rem; font-weight: 500; letter-spacing: 0.12em; text-transform: uppercase; }
  .nav nav a { text-decoration: none; color: var(--ink-2); transition: color 160ms; }
  .nav nav a:hover { color: var(--ink); }
  .logo { display: grid; justify-items: center; font-family: var(--serif); font-size: 1.7rem; line-height: 1; text-decoration: none; letter-spacing: 0.02em; }
  .logo small { margin-top: 4px; font-family: var(--sans); font-size: 0.64rem; letter-spacing: 0.24em; text-transform: uppercase; color: var(--ink-2); }
  .nav .btn { justify-self: end; }

  .btn {
    display: inline-flex; align-items: center; justify-content: center; gap: 10px; min-height: 46px; padding: 0 24px;
    border: 1px solid var(--ink); border-radius: 0; background: var(--ink); color: var(--bg);
    font: 500 0.8rem/1 var(--sans); letter-spacing: 0.14em; text-transform: uppercase; text-decoration: none; cursor: pointer;
    transition: background-color 200ms, color 200ms, border-color 200ms;
  }
  .btn:hover { background: var(--accent); border-color: var(--accent); }
  .btn.lg { min-height: 56px; padding: 0 30px; }
  .btn.block { width: 100%; }
  .btn.light { background: transparent; color: #fff; border-color: rgba(255, 255, 255, 0.7); }
  .btn.light:hover { background: #fff; color: var(--ink); }
  .btn :global(svg) { transition: transform 200ms; }
  .btn:hover :global(svg) { transform: translateX(3px); }
  :is(a, button, input, select):focus-visible { outline: 2px solid var(--accent); outline-offset: 3px; }

  .photo { margin: 0; overflow: hidden; background: var(--bg-2); }
  .photo img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 1200ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .photo:hover img { transform: scale(1.03); }

  .hero { position: relative; display: grid; place-items: end center; min-height: calc(100svh - 120px); overflow: hidden; color: #fff; text-align: center; }
  .hero-bg { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; animation: drift 2400ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  .hero::before { content: ''; position: absolute; inset: 0; z-index: 1; background: radial-gradient(ellipse 60% 55% at 50% 62%, rgba(20, 16, 11, 0.55), transparent 75%), linear-gradient(180deg, rgba(20, 16, 11, 0.25), rgba(20, 16, 11, 0.8)); }
  .hero-copy { position: relative; z-index: 2; display: grid; justify-items: center; gap: 28px; padding: 0 24px 88px; animation: rise 1000ms cubic-bezier(0.2, 0.7, 0.2, 1) 200ms both; }
  .tag { margin: 0; font-size: 0.75rem; letter-spacing: 0.28em; text-transform: uppercase; }
  h1 { max-width: 15ch; font-size: clamp(3rem, 7.4vw, 7rem); line-height: 0.95; text-wrap: balance; }
  @keyframes drift { from { transform: scale(1.1); } to { transform: none; } }
  @keyframes rise { from { opacity: 0; transform: translateY(20px); } to { opacity: 1; transform: none; } }

  .intro { padding: 112px 0; }
  .intro-grid { display: grid; grid-template-columns: 8fr 3fr; gap: 80px; align-items: end; }
  .big { margin: 0; font-family: var(--serif); font-size: clamp(1.8rem, 3.2vw, 2.8rem); line-height: 1.2; }
  .intro dl { margin: 0; border-top: 1px solid var(--ink); }
  .intro dl div { display: flex; justify-content: space-between; padding: 14px 0; border-bottom: 1px solid var(--line); }
  .intro dt { font-size: 0.78rem; letter-spacing: 0.14em; text-transform: uppercase; color: var(--ink-2); }
  .intro dd { margin: 0; font-family: var(--serif); font-size: 1.25rem; }

  section h2 { font-size: clamp(2.6rem, 5vw, 4.4rem); line-height: 1; }
  .rooms { padding: 0 0 112px; }
  .rooms h2 { margin-bottom: 56px; text-align: center; }
  .room-list { display: grid; gap: 96px; }
  .room { display: grid; grid-template-columns: 7fr 5fr; gap: 64px; align-items: center; }
  .room.flip .photo { order: 2; }
  .room .photo { aspect-ratio: 4 / 3; }
  .idx { font-family: var(--serif); font-style: italic; font-size: 1.2rem; color: var(--accent); }
  .room h3 { margin-top: 8px; font-size: clamp(2.2rem, 3.6vw, 3.2rem); }
  .room-copy > p { margin: 14px 0 0; color: var(--ink-2); line-height: 1.65; }
  .room ul { display: flex; flex-wrap: wrap; gap: 8px 20px; list-style: none; margin: 22px 0 0; padding: 18px 0 0; border-top: 1px solid var(--line); font-size: 0.85rem; color: var(--ink-2); }
  .room .rate { margin-top: 22px; }
  .rate strong { font-family: var(--serif); font-size: 1.9rem; font-weight: 500; color: var(--ink); }
  .link {
    display: inline-flex; align-items: center; gap: 8px; margin-top: 20px; padding: 0 0 4px; border: 0; border-bottom: 1px solid var(--ink); background: none;
    font: 500 0.8rem/1.4 var(--sans); letter-spacing: 0.14em; text-transform: uppercase; color: var(--ink); cursor: pointer; transition: color 160ms, border-color 160ms;
  }
  .link:hover { color: var(--accent); border-color: var(--accent); }

  .reservar { padding: 112px 0; background: var(--dark); color: #efe7d8; }
  .res-grid { display: grid; grid-template-columns: 7fr 5fr; gap: 64px; align-items: start; }
  .reservar h2 { margin-bottom: 40px; }
  .fields { display: grid; grid-template-columns: repeat(6, 1fr); gap: 20px; margin-bottom: 28px; }
  .fields > * { grid-column: span 2; }
  .fields > .half { grid-column: span 3; }
  .field { display: grid; gap: 10px; align-content: start; min-width: 0; }
  .field select { width: 100%; }
  .fields > .wide { grid-column: 1 / -1; }
  .field span { font-size: 0.72rem; letter-spacing: 0.16em; text-transform: uppercase; color: #a99c86; }
  .field input, .field select {
    min-height: 52px; padding: 0 14px; border: 1px solid #3e362b; border-radius: 0; background: transparent; color: #efe7d8; font: inherit; font-size: 16px; color-scheme: dark;
  }
  .field select option { background: var(--dark); }
  .field :is(input, select):focus { outline: none; border-color: #c7a46b; }
  .stepper { display: grid; grid-template-columns: 52px 1fr 52px; border: 1px solid #3e362b; min-height: 52px; }
  .stepper button { display: grid; place-items: center; border: 0; background: none; color: #efe7d8; cursor: pointer; }
  .stepper button:hover:not(:disabled) { background: #2a241c; }
  .stepper button:disabled { color: #5b5245; cursor: not-allowed; }
  .stepper output { display: grid; place-items: center; font-family: var(--serif); font-size: 1.5rem; border-inline: 1px solid #3e362b; }
  .reservar .btn { background: #c7a46b; border-color: #c7a46b; color: var(--dark); }
  .reservar .btn:hover { background: #efe7d8; border-color: #efe7d8; }
  .err { color: #f0a08e; font-size: 0.85rem; }
  .fine { margin: 14px 0 0; font-size: 0.85rem; color: #a99c86; }

  .folio { position: sticky; top: 100px; background: #241f18; border: 1px solid #3e362b; }
  .folio .photo { aspect-ratio: 16 / 9; }
  .folio-body { padding: 28px; }
  .eyebrow { margin: 0 0 6px; font-size: 0.72rem; letter-spacing: 0.16em; text-transform: uppercase; color: #a99c86; }
  .folio h3 { font-size: 2.2rem; }
  .dates { margin: 6px 0 20px; color: #cbbfa9; }
  .folio dl { margin: 0; }
  .folio dl div { display: flex; justify-content: space-between; gap: 16px; padding: 10px 0; border-top: 1px solid #3e362b; color: #cbbfa9; }
  .folio dd { margin: 0; font-variant-numeric: tabular-nums; }
  .folio .sum { color: #efe7d8; }
  .folio .sum dd { font-family: var(--serif); font-size: 1.8rem; }
  .ok { display: flex; gap: 8px; align-items: flex-start; margin: 16px 0 0; padding: 14px; background: #2f3a26; color: #dbe8c9; line-height: 1.5; }
  .ok :global(svg) { flex: none; margin-top: 3px; }

  .exp { padding: 112px 0; }
  .exp h2 { text-align: center; margin-bottom: 56px; }
  .exp-grid { display: grid; grid-template-columns: repeat(3, 1fr); border-top: 1px solid var(--ink); }
  .exp article { padding: 32px 32px 0 0; }
  .exp article + article { padding-left: 32px; border-left: 1px solid var(--line); }
  .exp span { font-family: var(--serif); font-style: italic; font-size: 1.4rem; color: var(--accent); }
  .exp h3 { margin-top: 12px; font-size: 1.9rem; }
  .exp p { margin: 12px 0 0; color: var(--ink-2); line-height: 1.65; }

  .foot { padding: 56px 0 40px; border-top: 1px solid var(--line); font-size: 0.9rem; color: var(--ink-2); }
  .foot-grid { display: grid; grid-template-columns: 3fr 4fr 4fr; gap: 16px 40px; align-items: center; }
  .foot p { margin: 0; line-height: 1.5; }
  .foot .logo { justify-items: start; color: var(--ink); }
  .credits { grid-column: 1 / -1; padding-top: 20px; border-top: 1px solid var(--line); font-size: 0.8rem; }

  @media (max-width: 960px) {
    .wrap { width: calc(100% - 40px); }
    .nav-row { grid-template-columns: 1fr auto; }
    .nav nav { display: none; }
    .logo { justify-items: start; }
    .hero { min-height: 72svh; }
    .intro, .reservar, .exp { padding: 72px 0; }
    .intro-grid, .room, .res-grid, .foot-grid { grid-template-columns: 1fr; gap: 32px; }
    .room.flip .photo { order: 0; }
    .room-list { gap: 64px; }
    .folio { position: static; }
    .exp-grid { grid-template-columns: 1fr; }
    .exp article + article { padding-left: 0; border-left: 0; border-top: 1px solid var(--line); margin-top: 24px; }
  }
  @media (max-width: 480px) {
    .wrap { width: calc(100% - 32px); }
    .demo span { display: none; }
    .nav .btn { padding: 0 14px; }
    .logo { font-size: 1.35rem; }
    .fields > *, .fields > .half { grid-column: 1 / -1; }
  }
  @media (prefers-reduced-motion: reduce) {
    .hero-bg, .hero-copy { animation: none; }
    .photo img, .btn, .link { transition: none; }
  }
</style>
