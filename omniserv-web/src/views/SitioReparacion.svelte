<script lang="ts">
  import { ArrowLeft, ArrowRight, Search, Check, Clock, ShieldCheck } from 'lucide-svelte';

  // Plantilla "Sitio de reparación de celulares": rastreo de la reparación por folio, precios por modelo y cita.
  // Modelos, precios y folios de ejemplo.
  let { onBack }: { onBack: () => void } = $props();

  const brands = {
    Apple: ['iPhone 15', 'iPhone 14', 'iPhone 13', 'iPhone 12'],
    Samsung: ['Galaxy S24', 'Galaxy S23', 'Galaxy A54', 'Galaxy A34'],
    Motorola: ['Edge 40', 'Moto G84', 'Moto G54'],
    Xiaomi: ['Redmi Note 13', 'Redmi Note 12', 'Poco X6'],
  } as const;
  type Brand = keyof typeof brands;
  // Precio base por reparación; cada modelo lo ajusta por su gama.
  const repairs = [
    { id: 'pantalla', name: 'Pantalla', base: 1900, time: '1 h' },
    { id: 'bateria', name: 'Batería', base: 750, time: '40 min' },
    { id: 'carga', name: 'Puerto de carga', base: 600, time: '45 min' },
    { id: 'camara', name: 'Cámara trasera', base: 1300, time: '1 h' },
    { id: 'tapa', name: 'Tapa trasera', base: 900, time: '1 h 30 min' },
  ];
  const tier = (brand: Brand, model: string) => {
    const i = (brands[brand] as readonly string[]).indexOf(model);
    const top = brand === 'Apple' ? 1.9 : brand === 'Samsung' ? 1.6 : 1;
    return top * (1 - i * 0.12);
  };
  const steps = ['Recibido', 'Diagnóstico', 'En reparación', 'Prueba de calidad', 'Listo para recoger'];
  const orders: Record<string, { device: string; repair: string; step: number; times: string[]; tech: string }> = {
    'CIR-2041': { device: 'iPhone 13', repair: 'Pantalla', step: 2, times: ['10:12', '10:40', '11:05'], tech: 'Daniel' },
    'CIR-2038': { device: 'Galaxy A54', repair: 'Batería', step: 4, times: ['9:02', '9:20', '9:31', '10:05', '10:18'], tech: 'Mariana' },
  };

  let folio = $state('CIR-2041');
  let found = $state<string | null>('CIR-2041');
  let notFound = $state(false);
  let brand = $state<Brand>('Apple');
  let model = $state<string>('iPhone 13');
  let repair = $state('pantalla');
  let booked = $state<string | null>(null);

  const order = $derived(found ? orders[found] : null);
  const price = (base: number) => Math.round((base * tier(brand, model)) / 10) * 10;
  const money = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: 0 });
  const chosen = $derived(repairs.find((r) => r.id === repair)!);

  function track(e: SubmitEvent) {
    e.preventDefault();
    const key = folio.trim().toUpperCase();
    found = orders[key] ? key : null;
    notFound = !found;
  }
  function setBrand(b: Brand) {
    brand = b;
    model = brands[b][0];
    booked = null;
  }
  function book() {
    booked = `CIR-${2050 + repairs.indexOf(chosen) * 3 + Object.keys(brands).indexOf(brand)}`;
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;500;600&family=Inter+Tight:wght@400;500;600;700&display=swap" />
</svelte:head>

<div class="circ">
  <div class="demo">
    <button type="button" onclick={onBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
    <a class="edit-link" href="?editor=reparacion">Editar este sitio</a>
    <span>Plantilla de ejemplo · Sitio de reparación de celulares</span>
  </div>

  <header class="nav">
    <div class="wrap nav-row">
      <a class="logo" href="#inicio"><span class="chip" aria-hidden="true"></span><span>circuito<b>.lab</b></span></a>
      <nav aria-label="Secciones">
        <a href="#rastrear">Rastrear</a>
        <a href="#precios">Precios</a>
        <a href="#garantia">Garantía</a>
      </nav>
      <a class="btn" href="#precios">Cotiza tu equipo</a>
    </div>
  </header>

  <main>
    <section class="hero" id="inicio">
      <div class="wrap hero-grid">
        <div class="hero-copy">
          <p class="mono tag"><span class="ok-dot" aria-hidden="true"></span>LAB ABIERTO · 7 técnicos en turno</p>
          <h1>Tu celular, reparado hoy. <span>Con 90 días de garantía.</span></h1>
          <p class="lede">Pantallas, baterías y puertos en menos de una hora, con piezas probadas y diagnóstico gratis. Sigue cada paso desde aquí con tu folio.</p>
          <form class="track" id="rastrear" onsubmit={track} aria-label="Rastrear reparación">
            <label class="mono" for="folio">Folio de tu reparación</label>
            <div class="track-row">
              <Search size={18} aria-hidden="true" />
              <input id="folio" bind:value={folio} maxlength="12" autocomplete="off" spellcheck="false" placeholder="CIR-0000" />
              <button class="btn" type="submit">Rastrear</button>
            </div>
            <small class="mono hint">Prueba con CIR-2041 o CIR-2038</small>
          </form>
        </div>

        <div class="panel" aria-live="polite">
          {#if order && found}
            <div class="panel-head mono">
              <span>{found}</span>
              <span class="pill" class:done={order.step === steps.length - 1}>{steps[order.step]}</span>
            </div>
            <p class="device"><strong>{order.device}</strong> · {order.repair} · técnico {order.tech}</p>
            <ol class="timeline">
              {#each steps as s, i (s)}
                <li class:done={i < order.step} class:now={i === order.step}>
                  <span class="node" aria-hidden="true">{#if i < order.step}<Check size={12} />{/if}</span>
                  <span class="s-label">{s}</span>
                  <span class="mono s-time">{order.times[i] ?? '—'}</span>
                </li>
              {/each}
            </ol>
            <p class="mono eta"><Clock size={14} aria-hidden="true" />{order.step === steps.length - 1 ? 'Pasa por él hoy antes de las 20:00' : 'Estimado: listo a las 12:10'}</p>
          {:else if notFound}
            <p class="empty">No encontramos ese folio. Revisa tu ticket o escríbenos por WhatsApp.</p>
          {/if}
        </div>
      </div>
    </section>

    <section class="precios" id="precios" aria-labelledby="precios-t">
      <div class="wrap">
        <div class="head">
          <h2 id="precios-t">Precios por modelo</h2>
          <p>Precio final con pieza, mano de obra y garantía. Si el diagnóstico encuentra otra cosa, te avisamos antes de tocar nada.</p>
        </div>
        <div class="matrix">
          <div class="pick">
            <div class="brands" role="group" aria-label="Marca">
              {#each Object.keys(brands) as b (b)}
                <button type="button" aria-pressed={brand === b} class:on={brand === b} onclick={() => setBrand(b as Brand)}>{b}</button>
              {/each}
            </div>
            <label class="field">
              <span class="mono">Modelo</span>
              <select bind:value={model} onchange={() => (booked = null)}>
                {#each brands[brand] as m (m)}<option>{m}</option>{/each}
              </select>
            </label>
            <figure class="photo"><img src="/plantillas/fotos/rep-piezas.webp" alt="Celular desarmado con todas sus piezas ordenadas sobre fondo blanco" loading="lazy" /></figure>
          </div>
          <div class="rows" role="radiogroup" aria-label="Reparación">
            {#each repairs as r (r.id)}
              <label class="row" class:on={repair === r.id}>
                <input type="radio" name="rep" value={r.id} bind:group={repair} onchange={() => (booked = null)} />
                <span class="r-name">{r.name}</span>
                <span class="mono r-time">{r.time}</span>
                <span class="r-price">{money(price(r.base))}</span>
              </label>
            {/each}
            <div class="book">
              <div>
                <span class="mono">{model} · {chosen.name}</span>
                <strong>{money(price(chosen.base))}</strong>
              </div>
              <button type="button" class="btn lg" onclick={book}>Apartar reparación <ArrowRight size={18} aria-hidden="true" /></button>
            </div>
            {#if booked}
              <p class="ok" role="status"><Check size={16} aria-hidden="true" /> Apartado con folio <strong class="mono">{booked}</strong>. Llévalo hoy y lo rastreas desde arriba.</p>
            {/if}
          </div>
        </div>
      </div>
    </section>

    <section class="garantia" id="garantia" aria-labelledby="gar-t">
      <div class="wrap gar-grid">
        <div>
          <h2 id="gar-t">Lo que hacemos distinto</h2>
          <ul class="specs">
            <li><span class="mono">01</span><div><h3>Diagnóstico gratis en 15 min</h3><p>Probamos 32 puntos: pantalla táctil, cámaras, micrófono, carga y señal.</p></div></li>
            <li><span class="mono">02</span><div><h3>Tus datos no se tocan</h3><p>No pedimos tu contraseña para reparar pantalla, batería o puerto.</p></div></li>
            <li><span class="mono">03</span><div><h3><ShieldCheck size={20} aria-hidden="true" /> 90 días de garantía</h3><p>En pieza y mano de obra. Si falla, la cambiamos sin costo.</p></div></li>
          </ul>
        </div>
        <div class="gar-photos">
          <figure class="photo"><img src="/plantillas/fotos/rep-tecnico.webp" alt="Técnico reparando un celular con desarmador sobre una mesa" loading="lazy" /></figure>
          <figure class="photo"><img src="/plantillas/fotos/rep-despiece.webp" alt="Piezas de un smartphone desarmado sobre una hoja cuadriculada" loading="lazy" /></figure>
        </div>
      </div>
    </section>
  </main>

  <footer class="foot">
    <div class="wrap foot-grid">
      <span class="logo"><span class="chip" aria-hidden="true"></span><span>circuito<b>.lab</b></span></span>
      <p>Eje Central 55, local 12, Centro. A una cuadra del metro San Juan de Letrán.</p>
      <p class="mono">Lun–Sáb 10:00–20:00 · Dom 11:00–17:00</p>
      <p class="credits">Fotos: Medvedev (CC BY-SA 3.0), Dmitry G (CC BY-SA 3.0) y Redaktion NdW (CC BY 2.0), vía Wikimedia Commons.</p>
    </div>
  </footer>
</div>

<style>
  .circ {
    --bg: #f2f3f0;
    --bg-2: #e6e8e3;
    --card: #ffffff;
    --ink: #111315;
    --ink-2: #5b6063;
    --line: #d5d8d2;
    --accent: #ff5a1f;
    --ok: #1a9d5b;
    --sans: 'Inter Tight', system-ui, sans-serif;
    --mono: 'JetBrains Mono', ui-monospace, monospace;
    min-height: 100vh;
    background:
      radial-gradient(circle, #c9ccc5 1px, transparent 1.2px) 0 0 / 24px 24px,
      var(--bg);
    color: var(--ink);
    font-family: var(--sans);
    font-size: 16px;
  }
  .wrap { width: min(1240px, 100% - 64px); margin-inline: auto; }
  a { color: inherit; }
  .mono { font-family: var(--mono); font-size: 0.8rem; letter-spacing: 0.02em; }
  h1, h2, h3 { margin: 0; font-weight: 600; letter-spacing: -0.03em; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover, .edit-link:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }

  .nav { position: sticky; top: 0; z-index: 20; background: rgba(242, 243, 240, 0.85); backdrop-filter: blur(10px); border-bottom: 1px solid var(--line); }
  .nav-row { display: flex; align-items: center; gap: 40px; min-height: 64px; }
  .logo { display: inline-flex; align-items: center; gap: 10px; font-family: var(--mono); font-weight: 600; font-size: 1.05rem; text-decoration: none; }
  .logo b { color: var(--accent); font-weight: 600; }
  .chip { width: 18px; height: 18px; border: 2px solid var(--ink); border-radius: 4px; background: linear-gradient(var(--accent), var(--accent)) center / 6px 6px no-repeat; }
  .nav nav { display: flex; gap: 28px; margin-left: auto; color: var(--ink-2); font-weight: 500; }
  .nav nav a { text-decoration: none; transition: color 150ms; }
  .nav nav a:hover { color: var(--ink); }

  .btn {
    display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 44px; padding: 0 18px;
    border: 0; border-radius: 10px; background: var(--ink); color: #fff; font: 600 0.92rem/1 var(--sans); text-decoration: none; cursor: pointer;
    transition: background-color 150ms, transform 120ms;
  }
  .btn:hover { background: var(--accent); }
  .btn:active { transform: translateY(1px); }
  .btn.lg { min-height: 52px; padding: 0 22px; }
  .btn :global(svg) { transition: transform 200ms; }
  .btn:hover :global(svg) { transform: translateX(3px); }
  :is(a, button, input, select):focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

  .hero { padding: 80px 0 96px; }
  .hero-grid { display: grid; grid-template-columns: 7fr 5fr; gap: 56px; align-items: center; }
  .hero-grid > * { min-width: 0; }
  .tag { display: inline-flex; align-items: center; gap: 8px; margin: 0 0 22px; padding: 6px 10px; border: 1px solid var(--line); border-radius: 999px; background: var(--card); color: var(--ink-2); }
  .ok-dot { width: 8px; height: 8px; border-radius: 50%; background: var(--ok); }
  h1 { font-size: clamp(2.8rem, 5.6vw, 5rem); line-height: 0.98; text-wrap: balance; animation: rise 700ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  h1 span { color: var(--ink-2); }
  .lede { margin: 24px 0 0; max-width: 34rem; font-size: 1.1rem; line-height: 1.6; color: var(--ink-2); }
  .track { margin-top: 36px; max-width: 520px; }
  .track label { display: block; margin-bottom: 8px; color: var(--ink-2); }
  .track-row { display: flex; align-items: center; gap: 10px; padding: 6px 6px 6px 16px; border: 1px solid var(--ink); border-radius: 14px; background: var(--card); box-shadow: 0 6px 0 -2px var(--ink); }
  .track-row :global(svg) { color: var(--ink-2); flex: none; }
  .track-row input { flex: 1; min-width: 0; min-height: 44px; border: 0; background: none; font: 500 1.05rem var(--mono); text-transform: uppercase; color: var(--ink); }
  .track-row input:focus { outline: none; }
  .hint { display: block; margin-top: 10px; color: var(--ink-2); }

  .panel { padding: 24px; border: 1px solid var(--line); border-radius: 18px; background: var(--card); box-shadow: 0 30px 60px -36px rgba(17, 19, 21, 0.4); animation: appear 900ms ease 150ms both; }
  .panel-head { display: flex; justify-content: space-between; align-items: center; padding-bottom: 14px; border-bottom: 1px dashed var(--line); }
  .pill { padding: 4px 10px; border-radius: 999px; background: #fff1ea; color: #c23d0a; }
  .pill.done { background: #e3f5ea; color: #136c3f; }
  .device { margin: 16px 0 8px; color: var(--ink-2); }
  .device strong { color: var(--ink); }
  .timeline { list-style: none; margin: 0; padding: 0; }
  .timeline li { position: relative; display: grid; grid-template-columns: 28px 1fr auto; align-items: center; gap: 12px; padding: 11px 0; color: var(--ink-2); }
  .timeline li:not(:last-child)::before { content: ''; position: absolute; left: 10px; top: 32px; bottom: -10px; width: 2px; background: var(--line); }
  .timeline li.done:not(:last-child)::before { background: var(--ok); }
  .node { display: grid; place-items: center; width: 22px; height: 22px; border-radius: 50%; border: 2px solid var(--line); background: var(--card); color: #fff; }
  .done .node { border-color: var(--ok); background: var(--ok); }
  .now .node { border-color: var(--accent); box-shadow: 0 0 0 5px #ff5a1f22; animation: pulse 1.6s infinite; }
  .done .s-label, .now .s-label { color: var(--ink); font-weight: 500; }
  .eta { display: flex; align-items: center; gap: 8px; margin: 14px 0 0; padding-top: 14px; border-top: 1px dashed var(--line); color: var(--ink-2); }
  .empty { margin: 0; color: var(--ink-2); line-height: 1.5; }
  @keyframes rise { from { opacity: 0; transform: translateY(14px); } to { opacity: 1; transform: none; } }
  @keyframes appear { from { opacity: 0; transform: translateY(10px) scale(0.99); } to { opacity: 1; transform: none; } }
  @keyframes pulse { 50% { box-shadow: 0 0 0 9px #ff5a1f10; } }

  section h2 { font-size: clamp(2.2rem, 4vw, 3.4rem); line-height: 1; }
  .precios, .garantia { padding: 96px 0; border-top: 1px solid var(--line); }
  .precios { background: var(--card); }
  .head { display: grid; grid-template-columns: 6fr 5fr; gap: 56px; align-items: end; margin-bottom: 40px; }
  .head p { margin: 0; color: var(--ink-2); line-height: 1.6; }

  .matrix { display: grid; grid-template-columns: 4fr 7fr; gap: 40px; }
  .pick { display: grid; gap: 18px; align-content: start; }
  .brands { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
  .brands button {
    min-height: 48px; border: 1px solid var(--line); border-radius: 10px; background: var(--bg); color: var(--ink);
    font: 600 0.95rem var(--sans); cursor: pointer; transition: border-color 150ms, background-color 150ms, color 150ms;
  }
  .brands button:hover { border-color: var(--ink); }
  .brands button.on { background: var(--ink); border-color: var(--ink); color: #fff; }
  .field { display: grid; gap: 8px; }
  .field span { color: var(--ink-2); }
  .field select { min-height: 50px; padding: 0 14px; border: 1px solid var(--line); border-radius: 10px; background: var(--bg); font: 500 1rem var(--sans); color: var(--ink); }
  .photo { margin: 0; overflow: hidden; border-radius: 14px; background: var(--bg-2); }
  .photo img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 700ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .photo:hover img { transform: scale(1.03); }
  .pick .photo { aspect-ratio: 3 / 2; }

  .rows { display: grid; gap: 8px; align-content: start; }
  .row {
    position: relative; display: grid; grid-template-columns: 1fr auto 120px; gap: 20px; align-items: center; min-height: 62px; padding: 0 20px;
    border: 1px solid var(--line); border-radius: 12px; cursor: pointer; transition: border-color 150ms, background-color 150ms;
  }
  .row:hover { border-color: var(--ink); }
  .row.on { border-color: var(--accent); background: #fff6f2; }
  .row input { position: absolute; opacity: 0; pointer-events: none; }
  .row:has(input:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }
  .r-name { font-weight: 600; font-size: 1.05rem; }
  .r-time { color: var(--ink-2); }
  .r-price { text-align: right; font-weight: 600; font-variant-numeric: tabular-nums; }
  .book { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 16px; margin-top: 12px; padding: 20px; border-radius: 14px; background: var(--ink); color: #fff; }
  .book span { display: block; color: #a7acaf; margin-bottom: 4px; }
  .book strong { font-size: 2rem; letter-spacing: -0.03em; }
  .book .btn { background: var(--accent); }
  .book .btn:hover { background: #ff7a48; }
  .ok { display: flex; gap: 8px; align-items: center; flex-wrap: wrap; margin: 4px 0 0; padding: 14px 16px; border-radius: 12px; background: #e3f5ea; color: #135c37; }

  .gar-grid { display: grid; grid-template-columns: 6fr 6fr; gap: 56px; align-items: center; }
  .specs { list-style: none; margin: 32px 0 0; padding: 0; }
  .specs li { display: grid; grid-template-columns: 48px 1fr; gap: 12px; padding: 22px 0; border-top: 1px solid var(--line); }
  .specs .mono { color: var(--accent); padding-top: 4px; }
  .specs h3 { display: flex; align-items: center; gap: 8px; font-size: 1.3rem; }
  .specs p { margin: 6px 0 0; color: var(--ink-2); line-height: 1.55; }
  .gar-photos { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
  .gar-photos .photo { aspect-ratio: 3 / 4; }
  .gar-photos .photo + .photo { margin-top: 48px; }

  .foot { padding: 48px 0; border-top: 1px solid var(--line); background: var(--card); font-size: 0.9rem; color: var(--ink-2); }
  .foot-grid { display: grid; grid-template-columns: 3fr 4fr 4fr; gap: 16px 40px; align-items: baseline; }
  .foot p { margin: 0; line-height: 1.5; }
  .foot .logo { color: var(--ink); }
  .credits { grid-column: 1 / -1; padding-top: 20px; border-top: 1px solid var(--line); font-size: 0.8rem; }

  @media (max-width: 960px) {
    .wrap { width: calc(100% - 40px); }
    .nav nav { display: none; }
    .nav .btn { margin-left: auto; }
    .hero { padding: 48px 0 72px; }
    .hero-grid, .head, .matrix, .gar-grid, .foot-grid { grid-template-columns: 1fr; gap: 32px; }
    .precios, .garantia { padding: 72px 0; }
  }
  @media (max-width: 480px) {
    .wrap { width: calc(100% - 32px); }
    .demo span { display: none; }
    .nav .btn { padding: 0 12px; font-size: 0.85rem; }
    .row { grid-template-columns: 1fr auto; padding: 12px 16px; }
    .r-time { grid-row: 2; }
    .book .btn { width: 100%; }
  }
  @media (prefers-reduced-motion: reduce) {
    h1, .panel, .now .node { animation: none; }
    .photo img, .btn, .row { transition: none; }
  }
</style>
