<script lang="ts">
  import { Search, ShoppingBag, Plus, Minus, Trash2, ArrowRight, Check, X, Heart, ArrowLeft } from 'lucide-svelte';
  import type { CatalogItem } from '../lib/types';
  import { money } from '../lib/format';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  let {
    catalog = [],
    tenantName = 'Barbería Nogal',
    onBack,
    onClosePortal,
  }: {
    catalog?: CatalogItem[];
    tenantName?: string;
    onBack?: () => void;
    onClosePortal?: () => void;
  } = $props();

  const handleBack = () => {
    if (onBack) onBack();
    else if (onClosePortal) onClosePortal();
  };

  // --- Personalización de plantilla (solo en modo galería; la tienda real no la muestra) ---
  const studio = !!onBack;
  const featureCatalog = [
    { id: 'hero', label: 'Banner hero con categorías' },
    { id: 'favoritos', label: 'Botón de favoritos' },
    { id: 'detalle', label: 'Ficha detallada del artículo' },
  ];
  const storageKey = 'omniserv.plantilla.tienda-cliente';
  const defaultLook: Look = {
    font: 'dmserif', palette: 'omniserv', ink: '#1c1a17', paper: '#f3f0ea', accent: '#1c1a17',
    radius: 10, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: tenantName,
    tagline: 'Barbería y productos · Del Valle',
    logo: '', cover: '',
    features: { hero: true, favoritos: true, detalle: true },
  };
  let look = $state<Look>(studio ? loadLook(storageKey, defaultLook) : { ...defaultLook });
  $effect(() => { if (studio) saveLook(storageKey, look); });
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  interface CartItem {
    item: CatalogItem;
    quantity: number;
  }

  let selectedCategory = $state<'all' | 'product' | 'service'>('all');
  let searchQuery = $state('');
  let cart = $state<CartItem[]>([]);
  let isCartOpen = $state(false);
  let checkoutStep = $state<'browse' | 'checkout' | 'success'>('browse');

  let clientName = $state('');
  let clientPhone = $state('');
  let clientEmail = $state('');
  let deliveryMethod = $state<'pickup' | 'shipping'>('pickup');
  let deliveryAddress = $state('');
  let paymentMethod = $state<'card' | 'transfer' | 'cash_on_delivery'>('card');
  let orderNotes = $state('');
  let lastOrderNumber = $state('');
  let favorites = $state<string[]>([]);
  let selectedDetailItem = $state<CatalogItem | null>(null);

  const defaultItems: CatalogItem[] = [
    { id: 'demo-1', name: 'Corte clásico', type: 'service', base_price: 280.00, tax_rate_pct: 16, is_active: true, sku: 'SRV-01' },
    { id: 'demo-2', name: 'Corte y barba', type: 'service', base_price: 420.00, tax_rate_pct: 16, is_active: true, sku: 'SRV-02' },
    { id: 'demo-6', name: 'Afeitado con navaja y toalla caliente', type: 'service', base_price: 320.00, tax_rate_pct: 16, is_active: true, sku: 'SRV-03' },
    { id: 'demo-3', name: 'Shampoo de romero 250 ml', type: 'product', base_price: 240.00, tax_rate_pct: 16, is_active: true, sku: 'PRD-01' },
    { id: 'demo-4', name: 'Aceite para barba 30 ml', type: 'product', base_price: 310.00, tax_rate_pct: 16, is_active: true, sku: 'PRD-02' },
    { id: 'demo-5', name: 'Pomada mate 100 g', type: 'product', base_price: 260.00, tax_rate_pct: 16, is_active: true, sku: 'PRD-03' },
  ];
  // Detalle de ejemplo por artículo; un catálogo real sin nota muestra solo nombre y precio.
  const notes: Record<string, string> = {
    'demo-1': '40 min · Tijera y máquina, lavado y peinado.',
    'demo-2': '60 min · Corte, perfilado de barba y aceite.',
    'demo-6': '35 min · Navaja de una hoja, toalla caliente y bálsamo.',
    'demo-3': 'Limpia sin resecar. Para uso diario.',
    'demo-4': 'Suaviza la barba y calma la piel. Aroma a cedro.',
    'demo-5': 'Fijación media, acabado sin brillo. Se lava con agua.',
  };
  const note = (i: CatalogItem) => notes[i.id] ?? '';
  let formError = $state('');
  function goTo(cat: 'all' | 'product' | 'service') {
    selectedCategory = cat;
    document.getElementById('catalogo')?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }

  const activeCatalog = $derived(catalog.length > 0 ? catalog.filter(i => i.is_active) : defaultItems);

  const filteredItems = $derived(
    activeCatalog.filter((item) => {
      const matchCat = selectedCategory === 'all' || item.type === selectedCategory;
      const matchSearch = !searchQuery || item.name.toLowerCase().includes(searchQuery.toLowerCase()) || (item.sku && item.sku.toLowerCase().includes(searchQuery.toLowerCase()));
      return matchCat && matchSearch;
    })
  );

  const cartSubtotal = $derived(
    cart.reduce((acc, c) => acc + c.item.base_price * c.quantity, 0)
  );

  const estimatedTax = $derived(
    cart.reduce((acc, c) => acc + (c.item.base_price * (c.item.tax_rate_pct || 16) / 100) * c.quantity, 0)
  );

  const shippingCost = $derived(deliveryMethod === 'shipping' ? 99.00 : 0);
  const cartTotal = $derived(cartSubtotal + estimatedTax + shippingCost);
  const cartItemCount = $derived(cart.reduce((acc, c) => acc + c.quantity, 0));

  function addToCart(item: CatalogItem) {
    const existing = cart.find(c => c.item.id === item.id);
    if (existing) {
      existing.quantity += 1;
      cart = [...cart];
    } else {
      cart = [...cart, { item, quantity: 1 }];
    }
    isCartOpen = true;
  }

  function updateQty(id: string, delta: number) {
    cart = cart
      .map(c => c.item.id === id ? { ...c, quantity: c.quantity + delta } : c)
      .filter(c => c.quantity > 0);
  }

  function removeFromCart(id: string) {
    cart = cart.filter(c => c.item.id !== id);
  }

  function toggleFav(id: string) {
    if (favorites.includes(id)) {
      favorites = favorites.filter(f => f !== id);
    } else {
      favorites = [...favorites, id];
    }
  }

  function handleCompleteOrder() {
    formError = !clientName.trim() || !clientPhone.trim() ? 'Escribe tu nombre y un teléfono para confirmar.' : '';
    if (formError) return;
    lastOrderNumber = `ORD-${Math.floor(100000 + Math.random() * 900000)}`;
    checkoutStep = 'success';
    cart = [];
    isCartOpen = false;
  }

  const services = $derived(filteredItems.filter((i) => i.type !== 'product'));
  const products = $derived(filteredItems.filter((i) => i.type === 'product'));
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=DM+Serif+Display&family=Inter+Tight:wght@400;500;600&display=swap" />
</svelte:head>

<div class="shop" style={lookStyle(look)} {...lookData(look)}>
  {#if studio}
    <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar tienda online" />
  {/if}

  {#if studio}
    <div class="demo">
      <button type="button" onclick={handleBack}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
      <a class="edit-link" href="?editor=tienda">Editar este sitio</a>
      <span>Plantilla de ejemplo · Tienda en línea</span>
    </div>
  {:else if onClosePortal}
    <div class="demo">
      <button type="button" onclick={handleBack}><ArrowLeft size={15} aria-hidden="true" /> Cerrar vista de la tienda</button>
      <span>Así ven tu tienda tus clientes</span>
    </div>
  {/if}

  <header class="nav">
    <div class="wrap nav-row">
      <a class="brand" href="#inicio">
        {#if studio && look.logo}<img src={look.logo} alt="" class="brand-logo" />{/if}
        <span class="brand-name">{studio ? (look.businessName || tenantName) : tenantName}</span>
      </a>
      <nav class="links" aria-label="Secciones">
        <button type="button" onclick={() => goTo('service')}>Servicios</button>
        <button type="button" onclick={() => goTo('product')}>Productos</button>
      </nav>
      <button type="button" class="cart-btn" onclick={() => (isCartOpen = true)} aria-label="Abrir carrito, {cartItemCount} artículos">
        <ShoppingBag size={19} aria-hidden="true" />
        <span>Carrito</span>
        {#if cartItemCount > 0}<span class="count">{cartItemCount}</span>{/if}
      </button>
    </div>
  </header>

  <main>
    {#if on('hero')}
      <section class="hero" id="inicio">
        <div class="wrap hero-grid" class:solo={!studio && !look.cover}>
          <div class="hero-copy">
            <p class="eyebrow">{studio ? look.tagline : 'Tienda en línea'}</p>
            <h1>{studio ? 'Cortes, barba y productos para llevar.' : `Compra en ${tenantName}.`}</h1>
            <p class="lede">{studio ? 'Reserva tu servicio con hora o pide tus productos y pásalos a recoger.' : 'Reserva servicios o pide productos y pásalos a recoger.'} Precios con IVA incluido.</p>
            <div class="actions">
              <button type="button" class="btn lg" onclick={() => goTo('service')}>Reservar un servicio</button>
              <button type="button" class="link" onclick={() => goTo('product')}>Ver productos <ArrowRight size={16} aria-hidden="true" /></button>
            </div>
          </div>
          {#if studio || look.cover}
            <figure class="hero-photo">
              <img src={look.cover || '/plantillas/fotos/salon-barberia.webp'} alt={look.cover ? '' : 'Sillones de barbería frente a los espejos, con el local vacío'} />
            </figure>
          {/if}
        </div>
      </section>
    {/if}

    <section class="catalog" id="catalogo" aria-labelledby="cat-t">
      <div class="wrap">
        <div class="cat-head">
          <h2 id="cat-t">Catálogo</h2>
          <div class="tools">
            <div class="tabs" role="group" aria-label="Tipo">
              <button type="button" aria-pressed={selectedCategory === 'all'} onclick={() => (selectedCategory = 'all')}>Todo <small>{activeCatalog.length}</small></button>
              <button type="button" aria-pressed={selectedCategory === 'service'} onclick={() => (selectedCategory = 'service')}>Servicios <small>{activeCatalog.filter((i) => i.type !== 'product').length}</small></button>
              <button type="button" aria-pressed={selectedCategory === 'product'} onclick={() => (selectedCategory = 'product')}>Productos <small>{activeCatalog.filter((i) => i.type === 'product').length}</small></button>
            </div>
            <label class="search">
              <Search size={17} aria-hidden="true" />
              <span class="sr-only">Buscar en el catálogo</span>
              <input type="search" bind:value={searchQuery} placeholder="Buscar" />
            </label>
          </div>
        </div>

        {#if filteredItems.length === 0}
          <div class="empty">
            <p>Nada coincide con «{searchQuery}».</p>
            <button type="button" class="link" onclick={() => { searchQuery = ''; selectedCategory = 'all'; }}>Ver todo el catálogo</button>
          </div>
        {/if}

        {#if services.length}
          <div class="block">
            <h3>Servicios</h3>
            <ul class="rows">
              {#each services as item (item.id)}
                <li class="row">
                  <div class="row-main">
                    <span class="row-name">{item.name}</span>
                    {#if note(item)}<span class="row-note">{note(item)}</span>{/if}
                  </div>
                  <span class="price">{money(item.base_price)}</span>
                  <div class="row-actions">
                    {#if on('detalle')}<button type="button" class="ghost" onclick={() => (selectedDetailItem = item)}>Detalles</button>{/if}
                    <button type="button" class="btn" onclick={() => addToCart(item)}>Reservar</button>
                  </div>
                </li>
              {/each}
            </ul>
          </div>
        {/if}

        {#if products.length}
          <div class="block">
            <h3>Productos</h3>
            <ul class="grid">
              {#each products as item, i (item.id)}
                <li class="card">
                  <button type="button" class="label tone-{i % 3}" onclick={() => (on('detalle') ? (selectedDetailItem = item) : addToCart(item))} aria-label="Ver {item.name}">
                    <span class="label-brand">{studio ? (look.businessName || tenantName) : tenantName}</span>
                    <span class="label-name">{item.name}</span>
                  </button>
                  {#if on('favoritos')}
                    <button type="button" class="fav" aria-pressed={favorites.includes(item.id)} onclick={() => toggleFav(item.id)} aria-label="Guardar {item.name} en favoritos">
                      <Heart size={17} fill={favorites.includes(item.id) ? 'currentColor' : 'none'} aria-hidden="true" />
                    </button>
                  {/if}
                  <div class="card-info">
                    <span class="card-name">{item.name}</span>
                    {#if note(item)}<span class="row-note">{note(item)}</span>{/if}
                    <div class="card-foot">
                      <span class="price">{money(item.base_price)}</span>
                      <button type="button" class="add" onclick={() => addToCart(item)} aria-label="Agregar {item.name}"><Plus size={18} aria-hidden="true" /></button>
                    </div>
                  </div>
                </li>
              {/each}
            </ul>
          </div>
        {/if}
      </div>
    </section>

    {#if studio}
    <section class="visit" aria-labelledby="visit-t">
      <div class="wrap visit-grid">
        <figure class="photo"><img src="/plantillas/fotos/salon-tijeras.webp" alt="Tijeras de corte de acero sobre fondo gris" loading="lazy" /></figure>
        <div>
          <h2 id="visit-t">Amores, Del Valle</h2>
          <dl class="hours">
            <div><dt>Martes a sábado</dt><dd>10:00 a 20:00</dd></div>
            <div><dt>Domingo</dt><dd>10:00 a 15:00</dd></div>
            <div><dt>Recoger pedidos</dt><dd>El mismo día, después de las 13:00</dd></div>
          </dl>
        </div>
      </div>
    </section>
    {/if}
  </main>

  <footer class="foot">
    <div class="wrap foot-row">
      <span>{studio ? (look.businessName || tenantName) : tenantName}</span>
      {#if studio}<span class="credits">Fotos: Wilfredor (CC0), Pittigrilli (CC BY-SA 4.0), vía Wikimedia Commons.</span>{/if}
    </div>
  </footer>

  {#if on('detalle') && selectedDetailItem}
    <div class="overlay" role="presentation" onclick={() => (selectedDetailItem = null)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="dialog" role="dialog" aria-modal="true" aria-labelledby="det-t" tabindex="-1" onclick={(e) => e.stopPropagation()}>
        <button type="button" class="close" onclick={() => (selectedDetailItem = null)} aria-label="Cerrar"><X size={20} /></button>
        <p class="eyebrow">{selectedDetailItem.type === 'product' ? 'Producto' : 'Servicio'}</p>
        <h2 id="det-t">{selectedDetailItem.name}</h2>
        <p class="det-price">{money(selectedDetailItem.base_price)} <small>IVA incluido</small></p>
        {#if note(selectedDetailItem)}<p class="det-note">{note(selectedDetailItem)}</p>{/if}
        <p class="det-note">{selectedDetailItem.type === 'product' ? 'Lo apartamos en sucursal o te lo enviamos dentro de la ciudad.' : 'Eliges día y hora al confirmar. Puedes cambiarla hasta 2 horas antes.'}</p>
        <button type="button" class="btn lg block" onclick={() => { if (selectedDetailItem) { addToCart(selectedDetailItem); selectedDetailItem = null; } }}>
          {selectedDetailItem.type === 'product' ? 'Agregar al carrito' : 'Reservar'} · {money(selectedDetailItem.base_price)}
        </button>
      </div>
    </div>
  {/if}

  {#if isCartOpen}
    <button class="scrim" type="button" onclick={() => (isCartOpen = false)} aria-label="Cerrar carrito"></button>
    <aside class="drawer" aria-label="Carrito">
      <div class="drawer-head">
        <h2>Tu pedido</h2>
        <button type="button" class="close" onclick={() => (isCartOpen = false)} aria-label="Cerrar carrito"><X size={20} /></button>
      </div>
      {#if cart.length === 0}
        <div class="drawer-empty">
          <p>Todavía no agregas nada.</p>
          <button type="button" class="link" onclick={() => (isCartOpen = false)}>Seguir viendo <ArrowRight size={16} aria-hidden="true" /></button>
        </div>
      {:else}
        <ul class="lines">
          {#each cart as line (line.item.id)}
            <li>
              <div class="line-main">
                <span class="line-name">{line.item.name}</span>
                <span class="row-note">{money(line.item.base_price)} c/u</span>
              </div>
              <div class="stepper">
                <button type="button" onclick={() => updateQty(line.item.id, -1)} aria-label="Quitar uno"><Minus size={14} /></button>
                <output>{line.quantity}</output>
                <button type="button" onclick={() => updateQty(line.item.id, 1)} aria-label="Sumar uno"><Plus size={14} /></button>
              </div>
              <span class="line-total">{money(line.item.base_price * line.quantity)}</span>
              <button type="button" class="trash" onclick={() => removeFromCart(line.item.id)} aria-label="Eliminar {line.item.name}"><Trash2 size={16} /></button>
            </li>
          {/each}
        </ul>
        <div class="drawer-foot">
          <p class="sum"><span>Subtotal</span><span>{money(cartSubtotal)}</span></p>
          <p class="sum"><span>IVA</span><span>{money(estimatedTax)}</span></p>
          <p class="sum total"><span>Total</span><span>{money(cartSubtotal + estimatedTax)}</span></p>
          <button type="button" class="btn lg block" onclick={() => { isCartOpen = false; checkoutStep = 'checkout'; }}>Continuar <ArrowRight size={18} aria-hidden="true" /></button>
        </div>
      {/if}
    </aside>
  {/if}

  {#if checkoutStep === 'checkout'}
    <div class="overlay">
      <div class="dialog wide" role="dialog" aria-modal="true" aria-labelledby="co-t">
        <button type="button" class="close" onclick={() => (checkoutStep = 'browse')} aria-label="Cerrar"><X size={20} /></button>
        <h2 id="co-t">Confirma tu pedido</h2>
        <div class="form">
          <label class="field"><span>Nombre</span><input bind:value={clientName} autocomplete="name" /></label>
          <label class="field"><span>Teléfono o WhatsApp</span><input type="tel" bind:value={clientPhone} autocomplete="tel" /></label>
          <label class="field full"><span>Correo (opcional)</span><input type="email" bind:value={clientEmail} autocomplete="email" /></label>
          <fieldset class="field full choice">
            <legend>Entrega</legend>
            <label class:on={deliveryMethod === 'pickup'}><input type="radio" value="pickup" bind:group={deliveryMethod} /><strong>Recoger en sucursal</strong><small>Sin costo</small></label>
            <label class:on={deliveryMethod === 'shipping'}><input type="radio" value="shipping" bind:group={deliveryMethod} /><strong>Envío a domicilio</strong><small>{money(99)}</small></label>
          </fieldset>
          {#if deliveryMethod === 'shipping'}
            <label class="field full"><span>Dirección</span><textarea bind:value={deliveryAddress} rows={2}></textarea></label>
          {/if}
          <fieldset class="field full choice three">
            <legend>Pago</legend>
            <label class:on={paymentMethod === 'card'}><input type="radio" value="card" bind:group={paymentMethod} /><strong>Tarjeta</strong><small>En línea</small></label>
            <label class:on={paymentMethod === 'transfer'}><input type="radio" value="transfer" bind:group={paymentMethod} /><strong>Transferencia</strong><small>SPEI</small></label>
            <label class:on={paymentMethod === 'cash_on_delivery'}><input type="radio" value="cash_on_delivery" bind:group={paymentMethod} /><strong>Al recoger</strong><small>Efectivo o terminal</small></label>
          </fieldset>
        </div>
        <div class="totals">
          <p class="sum"><span>Artículos ({cartItemCount})</span><span>{money(cartSubtotal)}</span></p>
          {#if deliveryMethod === 'shipping'}<p class="sum"><span>Envío</span><span>{money(shippingCost)}</span></p>{/if}
          <p class="sum"><span>IVA</span><span>{money(estimatedTax)}</span></p>
          <p class="sum total"><span>Total</span><span>{money(cartTotal)}</span></p>
        </div>
        {#if formError}<p class="err" role="alert">{formError}</p>{/if}
        <button type="button" class="btn lg block" onclick={handleCompleteOrder}>Confirmar pedido · {money(cartTotal)}</button>
      </div>
    </div>
  {/if}

  {#if checkoutStep === 'success'}
    <div class="overlay">
      <div class="dialog" role="dialog" aria-modal="true" aria-labelledby="ok-t">
        <span class="ok-mark" aria-hidden="true"><Check size={26} /></span>
        <h2 id="ok-t">Pedido recibido</h2>
        <p class="det-note">Folio <strong>{lastOrderNumber}</strong>. Te escribimos al {clientPhone} para confirmar.</p>
        <button type="button" class="btn lg block" onclick={() => (checkoutStep = 'browse')}>Volver a la tienda</button>
      </div>
    </div>
  {/if}
</div>

<style>
  .shop {
    --sans: 'Inter Tight', 'Plus Jakarta Sans', system-ui, sans-serif;
    --surface-2: color-mix(in srgb, var(--ink) 5%, var(--paper));
    min-height: 100vh;
    background: var(--paper);
    color: var(--ink);
    font-family: var(--sans);
    font-size: 16px;
  }
  .wrap { width: min(1200px, 100% - 64px); margin-inline: auto; }
  h1, h2, h3 { margin: 0; font-family: var(--font); font-weight: 400; letter-spacing: -0.02em; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; }
  :is(a, button, input, textarea):focus-visible { outline: 2px solid var(--ink); outline-offset: 3px; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover { background: #333; }
  .edit-link { order: 3; margin-left: auto; display: inline-flex; align-items: center; min-height: 32px; padding: 0 12px; border-radius: 6px; background: #262626; color: #fff; text-decoration: none; }
  .edit-link:hover { background: #333; }

  .nav { position: sticky; top: 0; z-index: 20; background: var(--paper); border-bottom: 1px solid var(--line); }
  .nav-row { display: flex; align-items: center; gap: 32px; min-height: 72px; }
  .brand { display: inline-flex; align-items: center; gap: 12px; color: inherit; text-decoration: none; }
  .brand-logo { width: 36px; height: 36px; border-radius: 999px; object-fit: cover; }
  .brand-name { font-family: var(--font); font-size: 1.6rem; letter-spacing: -0.02em; }
  .links { display: flex; gap: 28px; margin-left: auto; }
  .links button, .link {
    display: inline-flex; align-items: center; gap: 8px; min-height: 44px; padding: 0; border: 0; background: none; color: var(--ink);
    font: 500 0.98rem var(--sans); cursor: pointer;
    background-image: linear-gradient(currentColor, currentColor); background-size: 0 1px; background-repeat: no-repeat; background-position: 0 80%;
    transition: background-size 240ms ease;
  }
  .links button:hover, .link:hover { background-size: 100% 1px; }
  .cart-btn {
    position: relative; display: inline-flex; align-items: center; gap: 8px; min-height: 44px; padding: 0 16px;
    border: 1px solid var(--line); border-radius: 999px; background: transparent; color: var(--ink); font: 500 0.95rem var(--sans); cursor: pointer;
    transition: border-color 160ms;
  }
  .cart-btn:hover { border-color: var(--ink); }
  .count { display: inline-grid; place-items: center; min-width: 22px; height: 22px; padding: 0 6px; border-radius: 999px; background: var(--ink); color: var(--paper); font-size: 0.78rem; font-weight: 600; }

  .btn {
    display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 44px; padding: 0 20px;
    border: 1px solid var(--btn-bg); border-radius: var(--radius); background: var(--btn-bg); color: var(--btn-fg);
    font: 600 0.95rem/1 var(--sans); cursor: pointer; transition: opacity 160ms, transform 120ms;
  }
  .btn:hover { opacity: 0.86; }
  .btn:active { transform: translateY(1px) scale(0.985); }
  .btn.lg { min-height: 52px; padding: 0 26px; font-size: 1rem; }
  .btn.block { width: 100%; }
  .ghost { min-height: 44px; padding: 0 14px; border: 0; border-radius: var(--radius); background: transparent; color: var(--muted); font: 500 0.92rem var(--sans); cursor: pointer; }
  .ghost:hover { color: var(--ink); background: var(--surface-2); }

  .photo, .hero-photo { margin: 0; overflow: hidden; background: var(--surface-2); }
  .photo img, .hero-photo img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 700ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .photo:hover img { transform: scale(1.025); }

  .hero { padding: 56px 0 72px; border-bottom: 1px solid var(--line); }
  .hero-grid { display: grid; grid-template-columns: 5fr 7fr; gap: 64px; align-items: center; min-height: min(640px, calc(100svh - 180px)); }
  .hero-grid.solo { grid-template-columns: 1fr; min-height: 0; }
  .hero-copy { animation: rise 700ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  .eyebrow { margin: 0 0 18px; font-size: 0.9rem; font-weight: 500; color: var(--muted); }
  h1 { font-size: clamp(2.6rem, 5vw, 4.6rem); line-height: 1; text-wrap: balance; }
  .lede { margin: 22px 0 0; max-width: 30rem; font-size: 1.1rem; line-height: 1.6; color: var(--muted); }
  .actions { display: flex; flex-wrap: wrap; align-items: center; gap: 24px; margin-top: 34px; }
  .hero-photo { align-self: stretch; min-height: 380px; animation: appear 1000ms ease 120ms both; }
  @keyframes rise { from { opacity: 0; transform: translateY(14px); } to { opacity: 1; transform: none; } }
  @keyframes appear { from { opacity: 0; } to { opacity: 1; } }

  .catalog { padding: 96px 0; scroll-margin-top: 72px; }
  .cat-head { display: flex; flex-wrap: wrap; align-items: end; justify-content: space-between; gap: 24px; margin-bottom: 40px; }
  .cat-head h2 { font-size: clamp(2.2rem, 4vw, 3.2rem); line-height: 1; }
  .tools { display: flex; flex-wrap: wrap; align-items: center; gap: 16px; }
  .tabs { display: inline-flex; gap: 4px; padding: 4px; border: 1px solid var(--line); border-radius: 999px; }
  .tabs button {
    display: inline-flex; align-items: center; gap: 6px; min-height: 40px; padding: 0 16px; border: 0; border-radius: 999px;
    background: transparent; color: var(--muted); font: 500 0.92rem var(--sans); cursor: pointer; transition: background-color 160ms, color 160ms;
  }
  .tabs button small { font-size: 0.8rem; opacity: 0.7; font-variant-numeric: tabular-nums; }
  .tabs button:hover { color: var(--ink); }
  .tabs button[aria-pressed='true'] { background: var(--ink); color: var(--paper); }
  .search { display: flex; align-items: center; gap: 8px; min-height: 48px; padding: 0 4px; border-bottom: 1px solid var(--line); color: var(--muted); }
  .search:focus-within { border-color: var(--ink); color: var(--ink); }
  .search input { width: 180px; min-height: 44px; padding: 0; border: 0; outline: 0; box-shadow: none; background: transparent; font: inherit; font-size: 16px; color: var(--ink); }
  .empty { padding: 32px 0; color: var(--muted); }
  .empty p { margin: 0 0 8px; }

  .block + .block { margin-top: 72px; }
  .block h3 { padding-bottom: 14px; border-bottom: 1px solid var(--ink); font-size: 1.5rem; }
  .rows { list-style: none; margin: 0; padding: 0; }
  .row { display: grid; grid-template-columns: 1fr auto auto; align-items: center; gap: 24px; padding: 22px 0; border-bottom: 1px solid var(--line); }
  .row-main { display: flex; flex-direction: column; gap: 4px; min-width: 0; }
  .row-name { font-size: 1.15rem; font-weight: 500; }
  .row-note { font-size: 0.9rem; color: var(--muted); line-height: 1.45; }
  .price { font-family: var(--font); font-size: 1.35rem; font-variant-numeric: tabular-nums; white-space: nowrap; }
  .row-actions { display: flex; gap: 4px; }

  .grid { list-style: none; margin: 32px 0 0; padding: 0; display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 24px; }
  .card { position: relative; display: flex; flex-direction: column; }
  /* Sin foto del producto: una etiqueta tipográfica como la del envase, con la marca del negocio. */
  .label {
    display: flex; flex-direction: column; justify-content: space-between; aspect-ratio: 4 / 5; padding: 28px; border: 0; border-radius: var(--radius);
    text-align: left; cursor: pointer; transition: transform 300ms cubic-bezier(0.2, 0.7, 0.2, 1);
  }
  .label:hover { transform: translateY(-2px); }
  .tone-0 { background: #d9d2c5; color: #2a2620; }
  .tone-1 { background: #2a2a28; color: #efe9df; }
  .tone-2 { background: #c9cfc4; color: #232821; }
  .label-brand { font-size: 0.78rem; font-weight: 600; letter-spacing: 0.14em; text-transform: uppercase; opacity: 0.75; }
  .label-name { font-family: var(--font); font-size: clamp(1.6rem, 2.4vw, 2.1rem); line-height: 1.05; letter-spacing: -0.02em; }
  .fav {
    position: absolute; top: 12px; right: 12px; display: grid; place-items: center; width: 44px; height: 44px; border: 0; border-radius: 999px;
    background: color-mix(in srgb, #fff 70%, transparent); color: #2a2620; cursor: pointer; transition: transform 150ms;
  }
  .fav:hover { transform: scale(1.06); }
  .fav[aria-pressed='true'] { color: #b42318; }
  .card-info { display: flex; flex-direction: column; gap: 6px; padding-top: 16px; }
  .card-name { font-weight: 500; font-size: 1.05rem; }
  .card-foot { display: flex; align-items: center; justify-content: space-between; margin-top: 6px; }
  .add { display: grid; place-items: center; width: 44px; height: 44px; border: 1px solid var(--line); border-radius: 999px; background: transparent; color: var(--ink); cursor: pointer; transition: background-color 160ms, color 160ms, border-color 160ms; }
  .add:hover { background: var(--ink); border-color: var(--ink); color: var(--paper); }
  .add:active { transform: scale(0.95); }

  .visit { padding: 96px 0; border-top: 1px solid var(--line); background: var(--surface-2); }
  .visit-grid { display: grid; grid-template-columns: 7fr 5fr; gap: 64px; align-items: center; }
  .visit .photo { aspect-ratio: 16 / 9; }
  .visit h2 { font-size: clamp(2.6rem, 5vw, 4.4rem); line-height: 0.98; letter-spacing: -0.03em; }
  .hours { margin: 28px 0 0; }
  .hours div { display: flex; justify-content: space-between; gap: 16px; padding: 12px 0; border-bottom: 1px solid var(--line); }
  .hours dt { color: var(--muted); }
  .hours dd { margin: 0; font-weight: 500; text-align: right; }

  .foot { padding: 32px 0; border-top: 1px solid var(--line); font-size: 0.88rem; color: var(--muted); }
  .foot-row { display: flex; flex-wrap: wrap; justify-content: space-between; gap: 8px 24px; }
  .credits { font-size: 0.8rem; }

  /* Diálogos y carrito */
  .overlay { position: fixed; inset: 0; z-index: 60; display: grid; place-items: center; padding: 20px; background: rgba(20, 18, 15, 0.45); }
  .dialog { position: relative; width: min(460px, 100%); max-height: calc(100vh - 40px); overflow: auto; padding: 36px; background: var(--paper); border-radius: calc(var(--radius) + 4px); box-shadow: 0 30px 80px -30px rgba(0, 0, 0, 0.45); }
  .dialog.wide { width: min(640px, 100%); }
  .dialog h2 { font-size: 2rem; line-height: 1.05; padding-right: 40px; }
  .close { position: absolute; top: 16px; right: 16px; display: grid; place-items: center; width: 44px; height: 44px; border: 0; border-radius: 999px; background: transparent; color: var(--ink); cursor: pointer; }
  .close:hover { background: var(--surface-2); }
  .det-price { margin: 14px 0 0; font-family: var(--font); font-size: 1.6rem; }
  .det-price small { font-family: var(--sans); font-size: 0.85rem; color: var(--muted); }
  .det-note { margin: 12px 0 0; line-height: 1.6; color: var(--muted); }
  .dialog > .btn { margin-top: 28px; }
  .ok-mark { display: grid; place-items: center; width: 52px; height: 52px; margin-bottom: 16px; border-radius: 999px; background: var(--ink); color: var(--paper); }

  .scrim { position: fixed; inset: 0; z-index: 50; border: 0; background: rgba(20, 18, 15, 0.35); cursor: pointer; }
  .drawer { position: fixed; top: 0; right: 0; bottom: 0; z-index: 51; display: flex; flex-direction: column; width: min(420px, 100%); background: var(--paper); box-shadow: -30px 0 60px -30px rgba(0, 0, 0, 0.35); animation: slide 260ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  @keyframes slide { from { transform: translateX(24px); opacity: 0; } to { transform: none; opacity: 1; } }
  .drawer-head { display: flex; align-items: center; justify-content: space-between; padding: 20px 24px; border-bottom: 1px solid var(--line); }
  .drawer-head h2 { font-size: 1.6rem; }
  .drawer-head .close { position: static; }
  .drawer-empty { padding: 32px 24px; color: var(--muted); }
  .drawer-empty p { margin: 0 0 8px; }
  .lines { flex: 1; overflow: auto; list-style: none; margin: 0; padding: 8px 24px; }
  .lines li { display: grid; grid-template-columns: 1fr auto; grid-template-areas: 'main main' 'step total' ; gap: 10px 12px; padding: 16px 0; border-bottom: 1px solid var(--line); position: relative; }
  .line-main { grid-area: main; display: flex; flex-direction: column; gap: 2px; padding-right: 40px; }
  .line-name { font-weight: 500; }
  .stepper { grid-area: step; display: inline-flex; align-items: center; gap: 2px; }
  .stepper button { display: grid; place-items: center; width: 44px; height: 44px; border: 1px solid var(--line); border-radius: 999px; background: transparent; color: var(--ink); cursor: pointer; }
  .stepper button:hover { border-color: var(--ink); }
  .stepper output { min-width: 28px; text-align: center; font-weight: 600; font-variant-numeric: tabular-nums; }
  .line-total { grid-area: total; align-self: center; font-variant-numeric: tabular-nums; font-weight: 500; }
  .trash { position: absolute; top: 8px; right: -8px; display: grid; place-items: center; width: 44px; height: 44px; border: 0; background: transparent; color: var(--muted); cursor: pointer; }
  .trash:hover { color: #b42318; }
  .drawer-foot { padding: 20px 24px 24px; border-top: 1px solid var(--line); }
  .sum { display: flex; justify-content: space-between; margin: 0; padding: 6px 0; color: var(--muted); font-variant-numeric: tabular-nums; }
  .sum.total { margin: 6px 0 18px; padding-top: 12px; border-top: 1px solid var(--line); color: var(--ink); font-weight: 600; font-size: 1.1rem; }

  .form { display: grid; grid-template-columns: 1fr 1fr; gap: 16px; margin-top: 24px; }
  .field { display: flex; flex-direction: column; gap: 6px; margin: 0; padding: 0; border: 0; min-width: 0; }
  .field.full { grid-column: 1 / -1; }
  .field > span, .field legend { font-size: 0.88rem; font-weight: 600; margin-bottom: 2px; }
  .field input, .field textarea {
    width: 100%; min-height: 48px; padding: 10px 14px; border: 1px solid var(--line); border-radius: var(--radius); box-shadow: none;
    background: var(--surface); font: inherit; font-size: 16px; color: var(--ink);
  }
  .field :is(input, textarea):focus { border-color: var(--ink); box-shadow: none; }
  .choice { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
  .choice.three { grid-template-columns: repeat(3, 1fr); }
  .choice legend { grid-column: 1 / -1; }
  .choice label { display: flex; flex-direction: column; gap: 2px; padding: 12px 14px; border: 1px solid var(--line); border-radius: var(--radius); cursor: pointer; transition: border-color 150ms; }
  .choice label:hover { border-color: var(--muted); }
  .choice label.on { border-color: var(--ink); box-shadow: inset 0 0 0 1px var(--ink); }
  .choice label strong { font-size: 0.95rem; font-weight: 600; }
  .choice label small { font-size: 0.82rem; color: var(--muted); }
  .choice input { position: absolute; opacity: 0; pointer-events: none; }
  .choice label:has(input:focus-visible) { outline: 2px solid var(--ink); outline-offset: 2px; }
  .totals { margin-top: 24px; }
  .err { margin: 0 0 12px; color: #b42318; font-size: 0.92rem; }

  @media (max-width: 900px) {
    .wrap { width: calc(100% - 40px); }
    .links { display: none; }
    .cart-btn { margin-left: auto; }
    .hero { padding: 32px 0 56px; }
    .hero-grid, .visit-grid { grid-template-columns: 1fr; gap: 32px; min-height: 0; }
    .hero-photo { min-height: 0; aspect-ratio: 4 / 3; }
    .catalog, .visit { padding: 72px 0; }
    .grid { grid-template-columns: 1fr 1fr; gap: 16px; }
    .row { grid-template-columns: 1fr auto; }
    .row-actions { grid-column: 1 / -1; }
    .row-actions .btn { flex: 1; }
  }
  @media (max-width: 520px) {
    .wrap { width: calc(100% - 32px); }
    .demo span { display: none; }
    .cart-btn span:not(.count) { display: none; }
    .actions .btn { width: 100%; }
    .tools, .tabs { width: 100%; }
    .tabs button { flex: 1; justify-content: center; padding: 0 8px; }
    .search, .search input { width: 100%; }
    .grid { grid-template-columns: 1fr; }
    .label { aspect-ratio: 3 / 2; }
    .dialog { padding: 28px 20px; }
    .form, .choice, .choice.three { grid-template-columns: 1fr; }
  }
  @media (prefers-reduced-motion: reduce) {
    .hero-copy, .hero-photo, .drawer { animation: none; }
    .photo img, .label, .btn, .links button, .link { transition: none; }
    .photo:hover img, .label:hover { transform: none; }
  }
</style>
