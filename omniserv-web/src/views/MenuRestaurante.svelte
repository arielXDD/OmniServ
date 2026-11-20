<script lang="ts">
  import { ArrowLeft, Plus, Minus, X, Bell, Check, Flame } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, appLook, isDarkPaper, type Look } from '../lib/studioLook';
  import AppStudio, { loadApp, type AppLook } from '../lib/AppStudio.svelte';

  // Plantilla "Menú digital con QR": el comensal escanea el QR de su mesa, arma su pedido y lo manda a cocina.
  // Platillos y precios de ejemplo.
  interface Props { onBack?: () => void }
  let { onBack }: Props = $props();

  const featureCatalog = [
    { id: 'categorias', label: 'Barra de categorías' },
    { id: 'mesero', label: 'Botón "Llamar al mesero"' },
    { id: 'detalle', label: 'Ficha del platillo con notas' },
  ];
  const storageKey = 'omniserv.plantilla.menu-restaurante';
  const defaultLook: Look = {
    font: 'sans', palette: 'omniserv', ink: '#2a1d14', paper: '#f6efe4', accent: '#2a1d14',
    radius: 14, mode: 'tablero', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: 'Taquería El Comal',
    tagline: 'Tacos al carbón desde 1987',
    logo: '', cover: '',
    features: { categorias: true, mesero: true, detalle: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }
  // Identidad de la app (ícono, arranque, tema, letra grande, vibración): panel "App".
  let app = $state<AppLook>(loadApp('menu-qr', defaultLook.businessName, isDarkPaper(defaultLook.paper)));
  const skin = $derived(appLook(look, app.dark));

  type Cat = 'tacos' | 'para-compartir' | 'bebidas' | 'postres';
  const cats: { id: Cat; label: string }[] = [
    { id: 'tacos', label: 'Tacos' }, { id: 'para-compartir', label: 'Para compartir' }, { id: 'bebidas', label: 'Bebidas' }, { id: 'postres', label: 'Postres' },
  ];
  type Dish = { id: string; cat: Cat; name: string; desc: string; price: number; img?: string; alt?: string; spicy?: boolean; unit?: string };
  const menu: Dish[] = [
    { id: 'pastor', cat: 'tacos', name: 'Tacos al pastor', desc: 'Cerdo adobado al trompo, piña, cebolla y cilantro. Orden de 5.', price: 95, img: '/plantillas/fotos/comida-tacos.webp', alt: 'Tres tacos con cebolla, cilantro y limón', unit: 'orden' },
    { id: 'asada', cat: 'tacos', name: 'Tacos de asada', desc: 'Arrachera al carbón en tortilla de maíz hecha aquí. Orden de 4.', price: 120, img: '/plantillas/fotos/comida-asada.webp', alt: 'Tacos de carne asada con guacamole en plato', unit: 'orden' },
    { id: 'campechano', cat: 'tacos', name: 'Campechanos', desc: 'Bistec y longaniza con salsa verde cruda. Orden de 4.', price: 110, spicy: true, unit: 'orden' },
    { id: 'molcajete', cat: 'para-compartir', name: 'Molcajete mixto', desc: 'Arrachera, pollo, chorizo, nopal y queso asado en salsa roja. Para dos.', price: 340, img: '/plantillas/fotos/comida-molcajete.webp', alt: 'Molcajete con caldo rojo, queso y totopos', spicy: true },
    { id: 'salsas', cat: 'para-compartir', name: 'Salsa de molcajete y totopos', desc: 'Tomate y chile de árbol martajados al momento.', price: 65, img: '/plantillas/fotos/comida-salsa.webp', alt: 'Molcajete de piedra con salsa', spicy: true },
    { id: 'quesadilla', cat: 'para-compartir', name: 'Quesadilla de comal', desc: 'Masa azul, queso Oaxaca y flor de calabaza.', price: 58 },
    { id: 'horchata', cat: 'bebidas', name: 'Agua de horchata', desc: 'Arroz, canela y vainilla. Medio litro.', price: 38 },
    { id: 'jamaica', cat: 'bebidas', name: 'Agua de jamaica', desc: 'Sin azúcar añadida. Medio litro.', price: 38 },
    { id: 'flan', cat: 'postres', name: 'Flan de la casa', desc: 'Con cajeta de Celaya.', price: 55 },
  ];
  const peso = (n: number) => `$${n.toLocaleString('es-MX')}`;
  const table = 'Mesa 4';

  let cat = $state<Cat | 'todos'>('todos');
  let cart = $state<{ id: string; qty: number; notes: string }[]>([]);
  let detail = $state<Dish | null>(null);
  let qty = $state(1);
  let notes = $state('');
  let sheet = $state(false);
  let sent = $state('');
  let waiter = $state(false);

  const shown = $derived(cats.filter((c) => cat === 'todos' || c.id === cat));
  const lines = $derived(cart.map((l) => ({ ...l, dish: menu.find((d) => d.id === l.id)! })));
  const count = $derived(cart.reduce((s, l) => s + l.qty, 0));
  const total = $derived(lines.reduce((s, l) => s + l.qty * l.dish.price, 0));

  function add(d: Dish, n = 1, note = '') {
    const l = cart.find((x) => x.id === d.id);
    if (l) { l.qty += n; if (note) l.notes = l.notes ? `${l.notes}; ${note}` : note; }
    else cart.push({ id: d.id, qty: n, notes: note });
  }
  function open(d: Dish) {
    if (!on('detalle')) return add(d);
    detail = d; qty = 1; notes = '';
  }
  function step(id: string, n: number) {
    cart = cart.map((l) => (l.id === id ? { ...l, qty: l.qty + n } : l)).filter((l) => l.qty > 0);
  }
  function send() {
    sent = `C-${String(40 + count * 3)}`;
    sheet = false;
  }
  function callWaiter() {
    waiter = true;
    setTimeout(() => (waiter = false), 5000);
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Young+Serif&family=Inter+Tight:wght@400;500;600&display=swap" />
</svelte:head>

<div class="comal" style={lookStyle(skin)} {...lookData(skin)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar menú digital" />
  <AppStudio id="menu-qr" bind:app name={look.businessName} tagline={look.tagline} logo={look.logo} ink={skin.ink} paper={skin.paper} accent={skin.accent} />
  {#if onBack}
    <div class="demo">
      <button type="button" onclick={onBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
      <a class="edit-link" href="?editor=menu">Editar este sitio</a>
      <span>Plantilla de ejemplo · Menú digital con QR</span>
    </div>
  {/if}

  <div class="app" data-app-root style:zoom={app.bigText ? 1.12 : 1}>
    <header class="top">
      <figure class="cover"><img src={look.cover || '/plantillas/fotos/comida-comal.webp'} alt="Tortillas haciéndose sobre el comal" /></figure>
      <div class="id">
        <div>
          <h1>{look.businessName}</h1>
          <p>{look.tagline}</p>
        </div>
        <span class="table">{table}</span>
      </div>
      {#if on('mesero')}
        <button type="button" class="waiter" class:on={waiter} onclick={callWaiter} disabled={waiter}>
          {#if waiter}<Check size={17} aria-hidden="true" /> Ya va un mesero a tu mesa{:else}<Bell size={17} aria-hidden="true" /> Llamar al mesero{/if}
        </button>
      {/if}
    </header>

    {#if sent}
      <section class="sent" role="status">
        <span class="ok" aria-hidden="true"><Check size={24} /></span>
        <h2>Tu pedido está en cocina</h2>
        <p>Folio {sent} · {table}. Los tacos salen en unos 12 minutos; pagas al final con tu mesero.</p>
        <button type="button" class="btn ghost" onclick={() => { sent = ''; cart = []; }}>Pedir algo más</button>
      </section>
    {/if}

    {#if on('categorias')}
      <nav class="tabs" aria-label="Categorías">
        <button type="button" aria-pressed={cat === 'todos'} onclick={() => (cat = 'todos')}>Todo</button>
        {#each cats as c (c.id)}<button type="button" aria-pressed={cat === c.id} onclick={() => (cat = c.id)}>{c.label}</button>{/each}
      </nav>
    {/if}

    <main class="menu">
      {#each shown as c (c.id)}
        <section aria-labelledby="c-{c.id}">
          <h2 id="c-{c.id}">{c.label}</h2>
          <ul>
            {#each menu.filter((d) => d.cat === c.id) as d (d.id)}
              <li class="dish" class:with-img={!!d.img}>
                <button type="button" class="dish-main" onclick={() => open(d)}>
                  <span class="d-name">{d.name}{#if d.spicy}<Flame size={14} aria-label="Pica" />{/if}</span>
                  <span class="d-desc">{d.desc}</span>
                  <span class="d-price">{peso(d.price)}</span>
                </button>
                {#if d.img}<figure class="d-img"><img src={d.img} alt={d.alt} loading="lazy" /></figure>{/if}
                <button type="button" class="d-add" onclick={() => add(d)} aria-label="Agregar {d.name}"><Plus size={18} /></button>
              </li>
            {/each}
          </ul>
        </section>
      {/each}
      <p class="credits">Fotos: Larry Miller (CC BY-SA 2.0), Alejandra Mendoza Santillán, Gzzz, Eduardo Ruiz Mondragón, Zayra.martz (CC BY-SA 4.0), vía Wikimedia Commons.</p>
    </main>

    {#if count > 0 && !sheet}
      <button type="button" class="cartbar" onclick={() => (sheet = true)}>
        <span class="cb-count">{count}</span> Ver pedido <span class="cb-total">{peso(total)}</span>
      </button>
    {/if}
  </div>

  {#if detail}
    <div class="overlay" role="presentation" onclick={() => (detail = null)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="sheet" role="dialog" aria-modal="true" aria-labelledby="dt" tabindex="-1" onclick={(e) => e.stopPropagation()}>
        <button type="button" class="close" onclick={() => (detail = null)} aria-label="Cerrar"><X size={20} /></button>
        {#if detail.img}<figure class="s-img"><img src={detail.img} alt={detail.alt} /></figure>{/if}
        <h2 id="dt">{detail.name}</h2>
        <p class="s-desc">{detail.desc}</p>
        <label class="notes"><span>Notas para cocina</span><input bind:value={notes} placeholder="Sin cebolla, salsa aparte…" maxlength="80" /></label>
        <div class="s-row">
          <div class="stepper">
            <button type="button" onclick={() => (qty = Math.max(1, qty - 1))} aria-label="Quitar uno"><Minus size={16} /></button>
            <output>{qty}</output>
            <button type="button" onclick={() => (qty += 1)} aria-label="Sumar uno"><Plus size={16} /></button>
          </div>
          <button type="button" class="btn grow" onclick={() => { if (detail) add(detail, qty, notes.trim()); detail = null; }}>Agregar · {peso(detail.price * qty)}</button>
        </div>
      </div>
    </div>
  {/if}

  {#if sheet}
    <div class="overlay" role="presentation" onclick={() => (sheet = false)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="sheet" role="dialog" aria-modal="true" aria-labelledby="ot" tabindex="-1" onclick={(e) => e.stopPropagation()}>
        <button type="button" class="close" onclick={() => (sheet = false)} aria-label="Cerrar"><X size={20} /></button>
        <h2 id="ot">Tu pedido · {table}</h2>
        <ul class="lines">
          {#each lines as l (l.id)}
            <li>
              <span class="l-main"><strong>{l.dish.name}</strong>{#if l.notes}<small>{l.notes}</small>{/if}</span>
              <div class="stepper sm">
                <button type="button" onclick={() => step(l.id, -1)} aria-label="Quitar uno"><Minus size={14} /></button>
                <output>{l.qty}</output>
                <button type="button" onclick={() => step(l.id, 1)} aria-label="Sumar uno"><Plus size={14} /></button>
              </div>
              <span class="l-total">{peso(l.qty * l.dish.price)}</span>
            </li>
          {/each}
        </ul>
        <p class="sum"><span>Total</span><strong>{peso(total)}</strong></p>
        <button type="button" class="btn block" onclick={send} disabled={count === 0}>Mandar a cocina</button>
        <p class="hint">Pagas al final con tu mesero.</p>
      </div>
    </div>
  {/if}
</div>

<style>
  .comal { --sans: 'Inter Tight', system-ui, sans-serif; --serif: 'Young Serif', Georgia, serif; --soft: color-mix(in srgb, var(--ink) 6%, var(--paper)); --chili: #b3381c; min-height: 100vh; background: color-mix(in srgb, var(--ink) 10%, var(--paper)); color: var(--ink); font-family: var(--sans); font-size: 16px; }
  :is(button, input):focus-visible { outline: 2px solid var(--ink); outline-offset: 2px; }
  h1, h2 { margin: 0; font-family: var(--serif); font-weight: 400; letter-spacing: -0.01em; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }
  .edit-link:hover { background: #333; }

  /* Pensada para el teléfono del comensal; en pantallas grandes queda como una columna centrada. */
  .app { position: relative; max-width: 520px; min-height: calc(100vh - 44px); margin: 0 auto; background: var(--paper); padding-bottom: 110px; }
  .cover { margin: 0; height: 220px; overflow: hidden; }
  .cover img { display: block; width: 100%; height: 100%; object-fit: cover; object-position: 50% 60%; }
  .id { display: flex; justify-content: space-between; align-items: flex-end; gap: 12px; padding: 20px 20px 0; }
  .id h1 { font-size: 2rem; line-height: 1.05; }
  .id p { margin: 4px 0 0; color: var(--muted); font-size: 0.92rem; }
  .table { flex: none; padding: 6px 12px; border: 1px solid var(--ink); border-radius: 999px; font-size: 0.85rem; font-weight: 600; }
  .waiter { display: flex; align-items: center; justify-content: center; gap: 8px; width: calc(100% - 40px); min-height: 48px; margin: 16px 20px 0; border: 1px solid var(--line); border-radius: var(--radius); background: var(--surface); color: var(--ink); font: 600 0.95rem var(--sans); cursor: pointer; transition: background-color 160ms, border-color 160ms; }
  .waiter:hover:not(:disabled) { border-color: var(--ink); }
  .waiter.on { background: #e5efe1; border-color: #9fc39a; color: #1f4d1c; cursor: default; }

  .sent { margin: 16px 20px 0; padding: 20px; border-radius: var(--radius); background: var(--ink); color: var(--paper); }
  .sent h2 { font-size: 1.5rem; margin-top: 10px; }
  .sent p { margin: 6px 0 14px; line-height: 1.5; opacity: 0.85; }
  .ok { display: grid; place-items: center; width: 42px; height: 42px; border-radius: 999px; background: var(--paper); color: var(--ink); }
  .sent .btn.ghost { color: var(--paper); border-color: color-mix(in srgb, var(--paper) 40%, transparent); }

  .tabs { position: sticky; top: 0; z-index: 5; display: flex; gap: 6px; overflow-x: auto; padding: 14px 20px; margin-top: 12px; background: var(--paper); border-bottom: 1px solid var(--line); scrollbar-width: none; }
  .tabs button { flex: none; min-height: 40px; padding: 0 16px; border: 1px solid var(--line); border-radius: 999px; background: transparent; color: var(--ink); font: 500 0.92rem var(--sans); cursor: pointer; transition: background-color 150ms, color 150ms; }
  .tabs button[aria-pressed='true'] { background: var(--ink); border-color: var(--ink); color: var(--paper); }

  .menu { padding: 8px 20px 0; }
  .menu section { padding-top: 24px; }
  .menu h2 { font-size: 1.5rem; padding-bottom: 8px; border-bottom: 1px solid var(--ink); }
  .menu ul { list-style: none; margin: 0; padding: 0; }
  .dish { position: relative; display: grid; grid-template-columns: 1fr; gap: 14px; padding: 16px 0; border-bottom: 1px solid var(--line); }
  .dish.with-img { grid-template-columns: 1fr 108px; }
  .dish-main { display: flex; flex-direction: column; gap: 4px; padding: 0 44px 0 0; border: 0; background: none; color: var(--ink); font: inherit; text-align: left; cursor: pointer; }
  .dish.with-img .dish-main { padding-right: 0; }
  .d-name { display: inline-flex; align-items: center; gap: 6px; font-weight: 600; font-size: 1.05rem; }
  .d-name :global(svg) { color: var(--chili); }
  .d-desc { font-size: 0.9rem; line-height: 1.45; color: var(--muted); }
  .d-price { margin-top: 4px; font-family: var(--serif); font-size: 1.15rem; }
  .d-img { margin: 0; width: 108px; height: 108px; overflow: hidden; border-radius: calc(var(--radius) - 4px); }
  .d-img img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 500ms ease; }
  .dish:hover .d-img img { transform: scale(1.03); }
  .d-add { position: absolute; right: 0; bottom: 16px; display: grid; place-items: center; width: 40px; height: 40px; border: 0; border-radius: 999px; background: var(--ink); color: var(--paper); cursor: pointer; box-shadow: 0 4px 12px -4px rgba(0, 0, 0, 0.4); transition: transform 120ms; }
  .dish.with-img .d-add { right: -6px; bottom: 10px; }
  .d-add:active { transform: scale(0.92); }
  .credits { margin: 28px 0 0; font-size: 0.75rem; color: var(--muted); line-height: 1.5; }

  .cartbar { position: fixed; left: 50%; bottom: 16px; z-index: 20; transform: translateX(-50%); display: flex; align-items: center; gap: 12px; width: min(488px, calc(100% - 32px)); min-height: 58px; padding: 0 20px; border: 0; border-radius: 999px; background: var(--ink); color: var(--paper); font: 600 1rem var(--sans); cursor: pointer; box-shadow: 0 16px 32px -16px rgba(0, 0, 0, 0.6); animation: up 260ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .cb-count { display: grid; place-items: center; min-width: 28px; height: 28px; border-radius: 999px; background: var(--paper); color: var(--ink); font-size: 0.85rem; }
  .cb-total { margin-left: auto; font-variant-numeric: tabular-nums; }
  @keyframes up { from { transform: translate(-50%, 20px); opacity: 0; } to { transform: translateX(-50%); opacity: 1; } }

  .overlay { position: fixed; inset: 0; z-index: 60; display: flex; align-items: flex-end; justify-content: center; background: rgba(30, 20, 12, 0.5); }
  .sheet { position: relative; width: min(520px, 100%); max-height: 88vh; overflow: auto; padding: 24px 20px 28px; background: var(--paper); border-radius: 22px 22px 0 0; animation: rise 260ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  @keyframes rise { from { transform: translateY(30px); opacity: 0; } to { transform: none; opacity: 1; } }
  .sheet h2 { font-size: 1.6rem; padding-right: 48px; }
  .close { position: absolute; top: 14px; right: 14px; z-index: 1; display: grid; place-items: center; width: 44px; height: 44px; border: 0; border-radius: 999px; background: var(--paper); color: var(--ink); cursor: pointer; }
  .s-img { margin: -24px -20px 18px; height: 220px; overflow: hidden; border-radius: 22px 22px 0 0; }
  .s-img img { display: block; width: 100%; height: 100%; object-fit: cover; }
  .s-desc { margin: 6px 0 18px; color: var(--muted); line-height: 1.5; }
  .notes { display: flex; flex-direction: column; gap: 6px; font-size: 0.88rem; font-weight: 600; }
  .notes input { min-height: 48px; padding: 0 14px; border: 1px solid var(--line); border-radius: calc(var(--radius) - 4px); box-shadow: none; background: var(--surface); font: inherit; font-size: 16px; font-weight: 400; color: var(--ink); }
  .notes input:focus { border-color: var(--ink); box-shadow: none; }
  .s-row { display: flex; gap: 12px; margin-top: 20px; }
  .stepper { display: inline-flex; align-items: center; border: 1px solid var(--line); border-radius: 999px; }
  .stepper button { display: grid; place-items: center; width: 48px; height: 48px; border: 0; background: transparent; color: var(--ink); cursor: pointer; }
  .stepper output { min-width: 24px; text-align: center; font-weight: 600; font-variant-numeric: tabular-nums; }
  .stepper.sm button { width: 40px; height: 40px; }
  .lines { list-style: none; margin: 16px 0 0; padding: 0; border-top: 1px solid var(--ink); }
  .lines li { display: grid; grid-template-columns: 1fr auto 64px; align-items: center; gap: 10px; padding: 12px 0; border-bottom: 1px solid var(--line); }
  .l-main { display: flex; flex-direction: column; min-width: 0; }
  .l-main small { color: var(--muted); font-size: 0.82rem; }
  .l-total { text-align: right; font-variant-numeric: tabular-nums; font-weight: 600; }
  .sum { display: flex; justify-content: space-between; align-items: baseline; margin: 16px 0; }
  .sum strong { font-family: var(--serif); font-size: 1.8rem; font-weight: 400; }
  .hint { margin: 10px 0 0; text-align: center; font-size: 0.85rem; color: var(--muted); }

  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 50px; padding: 0 20px; border: 1px solid var(--btn-bg); border-radius: 999px; background: var(--btn-bg); color: var(--btn-fg); font: 600 1rem var(--sans); cursor: pointer; transition: opacity 150ms, transform 120ms; }
  .btn:hover { opacity: 0.88; }
  .btn:active { transform: scale(0.98); }
  .btn:disabled { opacity: 0.4; cursor: not-allowed; }
  .btn.block, .btn.grow { flex: 1; width: 100%; }
  .btn.ghost { background: transparent; color: var(--ink); border-color: var(--line); }

  @media (max-width: 520px) { .demo span { display: none; } .app { min-height: calc(100vh - 44px); } }
  @media (prefers-reduced-motion: reduce) { .cartbar, .sheet { animation: none; } .d-img img, .btn, .waiter, .tabs button { transition: none; } }
</style>
