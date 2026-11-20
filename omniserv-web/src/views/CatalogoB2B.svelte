<script lang="ts">
  import { ArrowLeft, Search, Plus, Minus, Trash2, X, Check, ArrowRight } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  // Plantilla "Catálogo mayorista y cotizador": precios por volumen, ficha técnica y solicitud de cotización.
  // Productos, precios y existencias son de ejemplo.
  interface Props { onBack?: () => void }
  let { onBack }: Props = $props();

  const featureCatalog = [
    { id: 'buscador', label: 'Buscador y filtros por categoría' },
    { id: 'escala', label: 'Escala de precios por volumen' },
    { id: 'ficha', label: 'Ficha técnica de productos' },
  ];
  const storageKey = 'omniserv.plantilla.catalogo-b2b';
  const defaultLook: Look = {
    font: 'spacegrotesk', palette: 'omniserv', ink: '#111820', paper: '#eff1f2', accent: '#111820',
    radius: 4, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: 'Distribuidora Norte',
    tagline: 'Ferretería y material eléctrico al mayoreo',
    logo: '', cover: '',
    features: { buscador: true, escala: true, ficha: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  type Tier = { minQty: number; unitPrice: number };
  type Category = 'herramienta' | 'plomeria' | 'electrico';
  type Product = {
    id: string; sku: string; name: string; category: Category; description: string; image: string; alt: string;
    packaging: string; step: number; stock: number; retail: number; tiers: Tier[];
    spec: [string, string][];
  };
  const categories: { id: 'todos' | Category; label: string }[] = [
    { id: 'todos', label: 'Todo' },
    { id: 'herramienta', label: 'Herramienta' },
    { id: 'plomeria', label: 'Plomería' },
    { id: 'electrico', label: 'Eléctrico' },
  ];
  const catalog: Product[] = [
    {
      id: 'pinza', sku: 'HN-PZ-08', name: 'Pinza de electricista 8"', category: 'herramienta',
      description: 'Acero al cromo-vanadio, mango bimaterial aislado a 1000 V y corte de alambre hasta 2.5 mm.',
      image: '/plantillas/fotos/ferre-pinzas.webp', alt: 'Pinzas de varios tipos colgadas en un exhibidor',
      packaging: 'Caja con 12', step: 12, stock: 1440, retail: 189,
      tiers: [{ minQty: 12, unitPrice: 142 }, { minQty: 72, unitPrice: 126 }, { minQty: 240, unitPrice: 112 }],
      spec: [['Material', 'Acero Cr-V forjado'], ['Aislamiento', '1000 V'], ['Largo', '203 mm'], ['Garantía', '1 año']],
    },
    {
      id: 'manguera', sku: 'PL-MF-40', name: 'Manguera flexible para lavabo 40 cm', category: 'plomeria',
      description: 'Malla de acero inoxidable, conexión 1/2" × 1/2" con empaque incluido. Presión de trabajo 10 bar.',
      image: '/plantillas/fotos/ferre-mangueras.webp', alt: 'Mangueras flexibles enrolladas en un muro de exhibición',
      packaging: 'Bolsa con 25', step: 25, stock: 3200, retail: 68,
      tiers: [{ minQty: 25, unitPrice: 49 }, { minQty: 150, unitPrice: 43 }, { minQty: 500, unitPrice: 38 }],
      spec: [['Malla', 'Acero inoxidable 304'], ['Conexión', '1/2" × 1/2"'], ['Presión', '10 bar'], ['Garantía', '2 años']],
    },
    {
      id: 'juego', sku: 'HN-JG-48', name: 'Juego de herramienta mixto, 48 piezas', category: 'herramienta',
      description: 'Llaves combinadas, desarmadores, pinzas, nivel y brocas en estuche rígido. Para mostrador o kit de obra.',
      image: '/plantillas/fotos/ferre-herramientas.webp', alt: 'Herramientas de mano ordenadas sobre una superficie clara',
      packaging: 'Caja con 4', step: 4, stock: 160, retail: 1290,
      tiers: [{ minQty: 4, unitPrice: 985 }, { minQty: 20, unitPrice: 910 }, { minQty: 60, unitPrice: 845 }],
      spec: [['Piezas', '48'], ['Estuche', 'Polipropileno rígido'], ['Llaves', '8 a 19 mm'], ['Garantía', '1 año']],
    },
    {
      id: 'lampara', sku: 'EL-LD-18', name: 'Lámpara LED de techo 18 W', category: 'electrico',
      description: 'Luz blanca neutra 4000 K, 1600 lm, base de aluminio y difusor opalino. Instalación sobre caja de registro.',
      image: '/plantillas/fotos/ferre-lamparas.webp', alt: 'Pasillo de tienda con lámparas encendidas en los anaqueles',
      packaging: 'Caja con 10', step: 10, stock: 820, retail: 249,
      tiers: [{ minQty: 10, unitPrice: 189 }, { minQty: 60, unitPrice: 168 }, { minQty: 200, unitPrice: 151 }],
      spec: [['Potencia', '18 W'], ['Flujo', '1600 lm'], ['Temperatura', '4000 K'], ['Garantía', '2 años']],
    },
  ];

  const peso = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN' });
  const tierFor = (p: Product, qty: number) => [...p.tiers].reverse().find((t) => qty >= t.minQty) ?? p.tiers[0];
  const off = (p: Product, t: Tier) => Math.round((1 - t.unitPrice / p.retail) * 100);

  let category = $state<'todos' | Category>('todos');
  let query = $state('');
  let lines = $state<{ id: string; qty: number }[]>([]);
  let drawer = $state(false);
  let detail = $state<Product | null>(null);
  let folio = $state('');
  let company = $state('');
  let rfc = $state('');
  let contact = $state('');
  let email = $state('');
  let city = $state('');
  let notes = $state('');
  let errors = $state<Record<string, string>>({});

  const visible = $derived(catalog.filter((p) => {
    const q = query.trim().toLowerCase();
    return (category === 'todos' || p.category === category) && (!q || p.name.toLowerCase().includes(q) || p.sku.toLowerCase().includes(q));
  }));
  const quote = $derived(lines.map((l) => {
    const p = catalog.find((x) => x.id === l.id)!;
    const t = tierFor(p, l.qty);
    const next = p.tiers.find((x) => x.minQty > l.qty);
    return { p, qty: l.qty, t, next };
  }));
  const subtotal = $derived(quote.reduce((s, l) => s + l.t.unitPrice * l.qty, 0));
  const savings = $derived(quote.reduce((s, l) => s + (l.p.retail - l.t.unitPrice) * l.qty, 0));
  const units = $derived(lines.reduce((s, l) => s + l.qty, 0));

  function add(p: Product) {
    const l = lines.find((x) => x.id === p.id);
    if (l) l.qty += p.step;
    else lines.push({ id: p.id, qty: p.step });
    drawer = true;
  }
  function setQty(id: string, qty: number) {
    if (qty <= 0) lines = lines.filter((l) => l.id !== id);
    else lines = lines.map((l) => (l.id === id ? { ...l, qty } : l));
  }
  function send(e: SubmitEvent) {
    e.preventDefault();
    const next: Record<string, string> = {};
    if (company.trim().length < 2) next.company = 'Escribe la razón social o el nombre comercial.';
    if (!/^[A-ZÑ&]{3,4}\d{6}[A-Z\d]{3}$/i.test(rfc.trim())) next.rfc = 'Escribe un RFC válido (12 o 13 caracteres).';
    if (!/^\S+@\S+\.\S+$/.test(email.trim())) next.email = 'Escribe un correo válido.';
    errors = next;
    if (Object.keys(next).length) return;
    folio = `COT-${2400 + units}`;
    drawer = false;
  }
  function restart() {
    folio = '';
    lines = [];
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Space+Grotesk:wght@500;600;700&family=IBM+Plex+Sans:wght@400;500;600&family=IBM+Plex+Mono:wght@500&display=swap" />
</svelte:head>

<div class="norte" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar catálogo mayorista" />

  {#if onBack}
    <div class="demo">
      <button type="button" onclick={onBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
      <a class="edit-link" href="?editor=mayoreo">Editar este sitio</a>
      <span>Plantilla de ejemplo · Catálogo mayorista y cotizador</span>
    </div>
  {/if}

  <header class="nav">
    <div class="wrap nav-row">
      <span class="brand">
        {#if look.logo}<img src={look.logo} alt="" class="brand-logo" />{:else}<span class="mark" aria-hidden="true"></span>{/if}
        {look.businessName}
      </span>
      <nav class="links" aria-label="Secciones">
        <a href="#catalogo">Catálogo</a>
        <a href="#como">Cómo comprar</a>
      </nav>
      <button type="button" class="quote-btn" onclick={() => (drawer = true)}>
        Cotización <span class="count">{lines.length}</span>
      </button>
    </div>
  </header>

  <main>
    {#if folio}
      <section class="wrap sent" aria-labelledby="sent-t">
        <span class="ok" aria-hidden="true"><Check size={26} /></span>
        <h1 id="sent-t">Cotización {folio} enviada.</h1>
        <p class="lede">Un asesor la revisa y te manda el PDF con vigencia de 15 días a {email}. Los precios ya incluyen tu escala por volumen.</p>
        <p class="sent-total"><span>Subtotal sin IVA</span><strong>{peso(subtotal)}</strong></p>
        <button type="button" class="btn lg" onclick={restart}>Armar otra cotización</button>
      </section>
    {:else}
      <section class="hero">
        <div class="wrap hero-grid">
          <div class="hero-copy">
            <p class="eyebrow">{look.tagline}</p>
            <h1>Precio de mayoreo desde la primera caja.</h1>
            <p class="lede">Arma tu cotización en línea, ve el precio por volumen al momento y recíbela en PDF con tu RFC.</p>
            <a class="btn lg" href="#catalogo">Ver catálogo <ArrowRight size={18} aria-hidden="true" /></a>
            <dl class="facts">
              <div><dt>Entrega en el Bajío</dt><dd>48 h</dd></div>
              <div><dt>Crédito para clientes</dt><dd>30 días</dd></div>
              <div><dt>Productos en almacén</dt><dd>2,300</dd></div>
            </dl>
          </div>
          <figure class="hero-photo"><img src="/plantillas/fotos/mayoreo-almacen.webp" alt="Pasillo de almacén con perfiles de acero en racks" /></figure>
        </div>
      </section>

      <section class="catalog" id="catalogo" aria-labelledby="cat-t">
        <div class="wrap">
          <div class="cat-head">
            <h2 id="cat-t">Catálogo</h2>
            {#if on('buscador')}
              <div class="tools">
                <div class="chips" role="group" aria-label="Categoría">
                  {#each categories as c (c.id)}
                    <button type="button" aria-pressed={category === c.id} onclick={() => (category = c.id)}>{c.label}</button>
                  {/each}
                </div>
                <label class="search">
                  <Search size={17} aria-hidden="true" />
                  <span class="sr-only">Buscar por nombre o SKU</span>
                  <input type="search" bind:value={query} placeholder="Nombre o SKU" />
                </label>
              </div>
            {/if}
          </div>

          {#if visible.length === 0}<p class="empty">Ningún producto coincide con la búsqueda.</p>{/if}
          <ul class="products">
            {#each visible as p (p.id)}
              <li class="product">
                <figure class="p-photo"><img src={p.image} alt={p.alt} loading="lazy" /></figure>
                <div class="p-main">
                  <span class="sku">{p.sku}</span>
                  <h3>{p.name}</h3>
                  <p class="p-desc">{p.description}</p>
                  <p class="p-meta"><span>{p.packaging}</span><span>{p.stock.toLocaleString('es-MX')} en almacén</span><span>Público {peso(p.retail)}</span></p>
                  {#if on('ficha')}<button type="button" class="link" onclick={() => (detail = p)}>Ficha técnica</button>{/if}
                </div>
                {#if on('escala')}
                  <table class="tiers">
                    <caption class="sr-only">Precio por volumen de {p.name}</caption>
                    <thead><tr><th scope="col">Desde</th><th scope="col">Unitario</th><th scope="col">Ahorro</th></tr></thead>
                    <tbody>
                      {#each p.tiers as t (t.minQty)}
                        <tr><td>{t.minQty} pzas</td><td>{peso(t.unitPrice)}</td><td>{off(p, t)}%</td></tr>
                      {/each}
                    </tbody>
                  </table>
                {/if}
                <button type="button" class="btn add" onclick={() => add(p)}><Plus size={16} aria-hidden="true" /> {p.packaging.split(' con ')[0]}</button>
              </li>
            {/each}
          </ul>
        </div>
      </section>

      <section class="how" id="como" aria-labelledby="como-t">
        <div class="wrap how-grid">
          <h2 id="como-t">Cómo comprar</h2>
          <ol>
            <li><strong>Arma la cotización</strong><span>Agrega cajas completas; el precio baja solo al llegar a cada escala.</span></li>
            <li><strong>Recíbela en PDF</strong><span>Con tu RFC, vigencia de 15 días y tiempo de entrega por producto.</span></li>
            <li><strong>Confirma y paga</strong><span>Transferencia o crédito a 30 días si ya eres cliente. Surtimos al confirmar el pago.</span></li>
          </ol>
        </div>
      </section>
    {/if}
  </main>

  <footer class="foot">
    <div class="wrap foot-row">
      <span>{look.businessName} · Ciudad Industrial, León</span>
      <span class="credits">Fotos: Paul Andreas Røstad (CC BY-SA 4.0), Pittigrilli (CC BY 4.0), Wilfredor (CC0), vía Wikimedia Commons.</span>
    </div>
  </footer>

  {#if detail}
    <div class="overlay" role="presentation" onclick={() => (detail = null)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="dialog" role="dialog" aria-modal="true" aria-labelledby="det-t" tabindex="-1" onclick={(e) => e.stopPropagation()}>
        <button type="button" class="close" onclick={() => (detail = null)} aria-label="Cerrar"><X size={20} /></button>
        <span class="sku">{detail.sku}</span>
        <h2 id="det-t">{detail.name}</h2>
        <p class="p-desc">{detail.description}</p>
        <dl class="spec">
          {#each detail.spec as [k, v] (k)}<div><dt>{k}</dt><dd>{v}</dd></div>{/each}
          <div><dt>Empaque</dt><dd>{detail.packaging}</dd></div>
        </dl>
        <button type="button" class="btn lg block" onclick={() => { if (detail) { add(detail); detail = null; } }}>Agregar {detail.packaging.toLowerCase()}</button>
      </div>
    </div>
  {/if}

  {#if drawer}
    <button type="button" class="scrim" onclick={() => (drawer = false)} aria-label="Cerrar cotización"></button>
    <aside class="drawer" aria-label="Cotización">
      <div class="drawer-head">
        <h2>Cotización</h2>
        <button type="button" class="close" onclick={() => (drawer = false)} aria-label="Cerrar"><X size={20} /></button>
      </div>
      {#if quote.length === 0}
        <p class="drawer-empty">Agrega productos del catálogo para cotizar.</p>
      {:else}
        <div class="drawer-body">
          <ul class="lines">
            {#each quote as l (l.p.id)}
              <li>
                <div class="l-top">
                  <span class="l-name">{l.p.name}</span>
                  <button type="button" class="trash" onclick={() => setQty(l.p.id, 0)} aria-label="Quitar {l.p.name}"><Trash2 size={16} /></button>
                </div>
                <div class="l-row">
                  <div class="stepper">
                    <button type="button" onclick={() => setQty(l.p.id, l.qty - l.p.step)} aria-label="Quitar una caja"><Minus size={14} /></button>
                    <output>{l.qty}</output>
                    <button type="button" onclick={() => setQty(l.p.id, l.qty + l.p.step)} aria-label="Agregar una caja"><Plus size={14} /></button>
                  </div>
                  <span class="l-unit">{peso(l.t.unitPrice)} c/u</span>
                  <span class="l-total">{peso(l.t.unitPrice * l.qty)}</span>
                </div>
                {#if l.next}<p class="hint">Con {l.next.minQty - l.qty} piezas más baja a {peso(l.next.unitPrice)} c/u.</p>{/if}
              </li>
            {/each}
          </ul>
          <div class="sums">
            <p><span>Subtotal sin IVA</span><span>{peso(subtotal)}</span></p>
            <p class="save"><span>Ahorro contra precio público</span><span>{peso(savings)}</span></p>
            <p class="grand"><span>Total con IVA</span><span>{peso(subtotal * 1.16)}</span></p>
          </div>
          <form class="form" onsubmit={send} novalidate>
            <label class="field full"><span>Razón social</span><input bind:value={company} autocomplete="organization" aria-invalid={!!errors.company} aria-describedby="e-co" />{#if errors.company}<small id="e-co" class="err">{errors.company}</small>{/if}</label>
            <label class="field"><span>RFC</span><input bind:value={rfc} maxlength="13" autocapitalize="characters" aria-invalid={!!errors.rfc} aria-describedby="e-rfc" />{#if errors.rfc}<small id="e-rfc" class="err">{errors.rfc}</small>{/if}</label>
            <label class="field"><span>Ciudad de entrega</span><input bind:value={city} autocomplete="address-level2" /></label>
            <label class="field"><span>Contacto</span><input bind:value={contact} autocomplete="name" /></label>
            <label class="field"><span>Correo</span><input type="email" bind:value={email} autocomplete="email" aria-invalid={!!errors.email} aria-describedby="e-em" />{#if errors.email}<small id="e-em" class="err">{errors.email}</small>{/if}</label>
            <label class="field full"><span>Notas <small>opcional</small></span><textarea rows="2" bind:value={notes}></textarea></label>
            <button type="submit" class="btn lg block full">Enviar cotización</button>
          </form>
        </div>
      {/if}
    </aside>
  {/if}
</div>

<style>
  .norte {
    --sans: 'IBM Plex Sans', system-ui, sans-serif;
    --mono: 'IBM Plex Mono', ui-monospace, monospace;
    --soft: color-mix(in srgb, var(--ink) 5%, var(--paper));
    --blue: #1f4fd1;
    min-height: 100vh; background: var(--paper); color: var(--ink); font-family: var(--sans); font-size: 16px;
  }
  .wrap { width: min(1240px, 100% - 64px); margin-inline: auto; }
  h1, h2, h3 { margin: 0; font-family: var(--font); font-weight: 600; letter-spacing: -0.025em; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; }
  :is(a, button, input, textarea):focus-visible { outline: 2px solid var(--blue); outline-offset: 3px; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }
  .edit-link:hover { background: #333; }

  .nav { position: sticky; top: 0; z-index: 20; background: var(--paper); border-bottom: 1px solid var(--ink); }
  .nav-row { display: flex; align-items: center; gap: 32px; min-height: 64px; }
  .brand { display: inline-flex; align-items: center; gap: 10px; font-family: var(--font); font-weight: 700; font-size: 1.15rem; letter-spacing: -0.01em; }
  .mark { width: 18px; height: 18px; background: var(--ink); clip-path: polygon(0 0, 100% 0, 100% 100%, 50% 100%, 50% 50%, 0 50%); }
  .brand-logo { width: 32px; height: 32px; object-fit: cover; border-radius: 4px; }
  .links { display: flex; gap: 28px; margin-left: auto; }
  .links a, .link {
    display: inline-flex; align-items: center; min-height: 44px; padding: 0; border: 0; background: none; color: var(--ink); font: 500 0.95rem var(--sans); text-decoration: none; cursor: pointer;
    background-image: linear-gradient(currentColor, currentColor); background-size: 0 1px; background-repeat: no-repeat; background-position: 0 78%; transition: background-size 220ms ease;
  }
  .links a:hover, .link:hover { background-size: 100% 1px; }
  .link { color: var(--blue); }
  .quote-btn { display: inline-flex; align-items: center; gap: 10px; min-height: 44px; padding: 0 16px; border: 1px solid var(--ink); border-radius: var(--radius); background: transparent; color: var(--ink); font: 600 0.92rem var(--sans); cursor: pointer; transition: background-color 150ms, color 150ms; }
  .quote-btn:hover { background: var(--ink); color: var(--paper); }
  .count { display: inline-grid; place-items: center; min-width: 22px; height: 22px; padding: 0 6px; border-radius: 2px; background: var(--blue); color: #fff; font: 500 0.78rem var(--mono); }

  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 44px; padding: 0 18px; border: 1px solid var(--btn-bg); border-radius: var(--radius); background: var(--btn-bg); color: var(--btn-fg); font: 600 0.95rem/1 var(--sans); text-decoration: none; cursor: pointer; transition: opacity 150ms, transform 120ms; }
  .btn:hover { opacity: 0.86; }
  .btn:active { transform: translateY(1px); }
  .btn.lg { min-height: 54px; padding: 0 26px; font-size: 1rem; }
  .btn.block { width: 100%; }

  .hero { border-bottom: 1px solid var(--ink); }
  .hero-grid { display: grid; grid-template-columns: 6fr 6fr; min-height: min(660px, calc(100svh - 104px)); }
  .hero-copy { display: flex; flex-direction: column; justify-content: center; align-items: flex-start; padding: 56px 56px 56px 0; border-right: 1px solid var(--ink); animation: rise 640ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  .eyebrow { margin: 0 0 18px; font-family: var(--mono); font-size: 0.85rem; color: var(--muted); }
  h1 { font-size: clamp(2.6rem, 5vw, 4.6rem); line-height: 0.98; text-wrap: balance; }
  .lede { margin: 22px 0 32px; max-width: 32rem; font-size: 1.08rem; line-height: 1.6; color: var(--muted); }
  .facts { display: grid; grid-template-columns: repeat(3, 1fr); width: 100%; margin: 48px 0 0; border-top: 1px solid var(--ink); }
  .facts div { padding: 14px 16px 0 0; }
  .facts div + div { padding-left: 16px; border-left: 1px solid var(--line); }
  .facts dt { font-size: 0.85rem; color: var(--muted); }
  .facts dd { margin: 4px 0 0; font-family: var(--font); font-size: 1.9rem; font-weight: 600; }
  .hero-photo { margin: 0; overflow: hidden; animation: appear 900ms ease 120ms both; }
  .hero-photo img { display: block; width: 100%; height: 100%; object-fit: cover; }
  @keyframes rise { from { opacity: 0; transform: translateY(14px); } to { opacity: 1; transform: none; } }
  @keyframes appear { from { opacity: 0; } to { opacity: 1; } }

  .catalog { padding: 88px 0; scroll-margin-top: 64px; }
  .cat-head { display: flex; flex-wrap: wrap; align-items: end; justify-content: space-between; gap: 20px; margin-bottom: 32px; }
  .cat-head h2 { font-size: clamp(2.2rem, 4vw, 3.2rem); }
  .tools { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; }
  .chips { display: flex; flex-wrap: wrap; gap: 6px; }
  .chips button { min-height: 44px; padding: 0 14px; border: 1px solid var(--line); border-radius: var(--radius); background: transparent; color: var(--ink); font: 500 0.92rem var(--sans); cursor: pointer; transition: border-color 150ms, background-color 150ms, color 150ms; }
  .chips button:hover { border-color: var(--ink); }
  .chips button[aria-pressed='true'] { background: var(--ink); border-color: var(--ink); color: var(--paper); }
  .search { display: flex; align-items: center; gap: 8px; min-height: 44px; padding: 0 12px; border: 1px solid var(--line); border-radius: var(--radius); background: var(--surface); color: var(--muted); }
  .search:focus-within { border-color: var(--ink); }
  .search input { width: 180px; min-height: 40px; padding: 0; border: 0; outline: 0; box-shadow: none; background: transparent; font: inherit; font-size: 16px; color: var(--ink); }
  .empty { color: var(--muted); }

  .products { list-style: none; margin: 0; padding: 0; border-top: 1px solid var(--ink); }
  .product { display: grid; grid-template-columns: 180px minmax(0, 1fr) 300px auto; gap: 32px; align-items: start; padding: 28px 0; border-bottom: 1px solid var(--line); }
  .p-photo { margin: 0; aspect-ratio: 1; overflow: hidden; background: var(--soft); border-radius: var(--radius); }
  .p-photo img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 600ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .product:hover .p-photo img { transform: scale(1.03); }
  .sku { font-family: var(--mono); font-size: 0.8rem; color: var(--muted); }
  .p-main h3 { margin: 6px 0 8px; font-size: 1.5rem; line-height: 1.1; }
  .p-desc { margin: 0; line-height: 1.55; color: var(--muted); }
  .p-meta { display: flex; flex-wrap: wrap; gap: 4px 18px; margin: 12px 0 4px; font-size: 0.88rem; }
  .p-meta span + span::before { content: '·'; margin-right: 18px; color: var(--muted); }
  .tiers { width: 100%; border-collapse: collapse; font-variant-numeric: tabular-nums; font-size: 0.92rem; }
  .tiers th { padding: 0 0 8px; text-align: left; font-weight: 500; font-size: 0.8rem; color: var(--muted); border-bottom: 1px solid var(--ink); }
  .tiers td { padding: 10px 0; border-bottom: 1px solid var(--line); }
  .tiers td:nth-child(2) { font-weight: 600; }
  .tiers td:last-child { color: #1d7a46; }
  .add { align-self: start; min-width: 112px; white-space: nowrap; }

  .how { padding: 88px 0; background: var(--ink); color: var(--paper); }
  .how-grid { display: grid; grid-template-columns: 4fr 8fr; gap: 56px; }
  .how h2 { font-size: clamp(2.2rem, 4vw, 3.2rem); }
  .how ol { list-style: none; margin: 0; padding: 0; counter-reset: step; }
  .how li { counter-increment: step; display: grid; grid-template-columns: 56px 1fr; gap: 4px 16px; padding: 22px 0; border-top: 1px solid color-mix(in srgb, var(--paper) 25%, transparent); }
  .how li::before { content: '0' counter(step); grid-row: span 2; font-family: var(--mono); color: color-mix(in srgb, var(--paper) 60%, transparent); }
  .how strong { font-family: var(--font); font-size: 1.3rem; font-weight: 600; }
  .how li span { color: color-mix(in srgb, var(--paper) 72%, transparent); line-height: 1.55; }

  .sent { max-width: 680px; padding: 80px 0 104px; }
  .ok { display: grid; place-items: center; width: 54px; height: 54px; margin-bottom: 22px; border-radius: 999px; background: var(--ink); color: var(--paper); }
  .sent-total { display: flex; justify-content: space-between; padding: 16px 0; margin: 0 0 28px; border-top: 1px solid var(--ink); border-bottom: 1px solid var(--line); }
  .sent-total strong { font-family: var(--font); font-size: 1.6rem; }

  .foot { padding: 28px 0; border-top: 1px solid var(--line); font-size: 0.85rem; color: var(--muted); }
  .foot-row { display: flex; flex-wrap: wrap; justify-content: space-between; gap: 8px 24px; }
  .credits { font-size: 0.8rem; }

  .overlay { position: fixed; inset: 0; z-index: 60; display: grid; place-items: center; padding: 20px; background: rgba(10, 14, 20, 0.5); }
  .dialog { position: relative; width: min(520px, 100%); max-height: calc(100vh - 40px); overflow: auto; padding: 32px; background: var(--paper); border-radius: var(--radius); box-shadow: 0 30px 80px -30px rgba(0, 0, 0, 0.5); }
  .dialog h2 { margin: 6px 0 10px; font-size: 1.8rem; padding-right: 40px; }
  .close { position: absolute; top: 14px; right: 14px; display: grid; place-items: center; width: 44px; height: 44px; border: 0; border-radius: var(--radius); background: transparent; color: var(--ink); cursor: pointer; }
  .close:hover { background: var(--soft); }
  .spec { margin: 20px 0 24px; border-top: 1px solid var(--ink); }
  .spec div { display: flex; justify-content: space-between; gap: 16px; padding: 10px 0; border-bottom: 1px solid var(--line); }
  .spec dt { color: var(--muted); }
  .spec dd { margin: 0; font-weight: 500; text-align: right; }

  .scrim { position: fixed; inset: 0; z-index: 50; border: 0; background: rgba(10, 14, 20, 0.4); cursor: pointer; }
  .drawer { position: fixed; top: 0; right: 0; bottom: 0; z-index: 51; display: flex; flex-direction: column; width: min(480px, 100%); background: var(--paper); box-shadow: -30px 0 60px -30px rgba(0, 0, 0, 0.4); animation: slide 240ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  @keyframes slide { from { transform: translateX(24px); opacity: 0; } to { transform: none; opacity: 1; } }
  .drawer-head { display: flex; align-items: center; justify-content: space-between; padding: 16px 24px; border-bottom: 1px solid var(--ink); }
  .drawer-head h2 { font-size: 1.5rem; }
  .drawer-head .close { position: static; }
  .drawer-empty { padding: 24px; color: var(--muted); }
  .drawer-body { flex: 1; overflow: auto; padding: 0 24px 24px; }
  .lines { list-style: none; margin: 0; padding: 0; }
  .lines li { padding: 16px 0; border-bottom: 1px solid var(--line); }
  .l-top { display: flex; justify-content: space-between; gap: 12px; align-items: start; }
  .l-name { font-weight: 600; }
  .trash { display: grid; place-items: center; width: 44px; height: 44px; margin: -10px -10px 0 0; border: 0; background: transparent; color: var(--muted); cursor: pointer; }
  .trash:hover { color: #b42318; }
  .l-row { display: flex; align-items: center; gap: 12px; margin-top: 8px; font-variant-numeric: tabular-nums; }
  .stepper { display: inline-flex; align-items: center; border: 1px solid var(--line); border-radius: var(--radius); }
  .stepper button { display: grid; place-items: center; width: 44px; height: 44px; border: 0; background: transparent; color: var(--ink); cursor: pointer; }
  .stepper button:hover { background: var(--soft); }
  .stepper output { min-width: 44px; text-align: center; font-weight: 600; }
  .l-unit { font-size: 0.88rem; color: var(--muted); }
  .l-total { margin-left: auto; font-weight: 600; }
  .hint { margin: 8px 0 0; font-size: 0.85rem; color: var(--blue); }
  .sums { padding: 16px 0; font-variant-numeric: tabular-nums; }
  .sums p { display: flex; justify-content: space-between; margin: 0; padding: 5px 0; color: var(--muted); }
  .sums .save { color: #1d7a46; }
  .sums .grand { margin-top: 6px; padding-top: 12px; border-top: 1px solid var(--ink); color: var(--ink); font-weight: 600; font-size: 1.1rem; }
  .form { display: grid; grid-template-columns: 1fr 1fr; gap: 14px; padding-top: 8px; }
  .field { display: flex; flex-direction: column; gap: 6px; min-width: 0; }
  .field.full, .form .full { grid-column: 1 / -1; }
  .field > span { font-size: 0.86rem; font-weight: 600; }
  .field small { font-weight: 400; color: var(--muted); }
  .field input, .field textarea { width: 100%; min-height: 46px; padding: 10px 12px; border: 1px solid var(--line); border-radius: var(--radius); box-shadow: none; background: var(--surface); font: inherit; font-size: 16px; color: var(--ink); }
  .field :is(input, textarea):focus { border-color: var(--ink); box-shadow: none; }
  .err { color: #b42318; font-size: 0.85rem; }

  @media (max-width: 1080px) {
    .product { grid-template-columns: 140px minmax(0, 1fr); }
    .tiers { grid-column: 2; }
    .add { grid-column: 2; justify-self: start; }
  }
  @media (max-width: 900px) {
    .wrap { width: calc(100% - 40px); }
    .links { display: none; }
    .quote-btn { margin-left: auto; }
    .hero-grid, .how-grid { grid-template-columns: 1fr; min-height: 0; gap: 32px; }
    .hero-copy { padding: 40px 0; border-right: 0; }
    .hero-photo { aspect-ratio: 4 / 3; margin-bottom: 20px; }
    .catalog, .how { padding: 64px 0; }
  }
  @media (max-width: 560px) {
    .wrap { width: calc(100% - 32px); }
    .demo span { display: none; }
    .facts { grid-template-columns: 1fr 1fr 1fr; }
    .facts dd { font-size: 1.4rem; }
    .product { grid-template-columns: 1fr; gap: 16px; }
    .p-photo { aspect-ratio: 16 / 9; }
    .tiers, .add { grid-column: 1; }
    .add { width: 100%; }
    .tools, .search, .search input { width: 100%; }
    .form { grid-template-columns: 1fr; }
  }
  @media (prefers-reduced-motion: reduce) {
    .hero-copy, .hero-photo, .drawer { animation: none; }
    .p-photo img, .btn, .links a, .link { transition: none; }
    .product:hover .p-photo img { transform: none; }
  }
</style>
