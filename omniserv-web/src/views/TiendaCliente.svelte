<script lang="ts">
  import {
    Search, ShoppingBag, Plus, Minus, Trash2, ArrowRight,
    Check, Sparkles, ShieldCheck, Truck, X, Heart, ArrowLeft, Eye
  } from 'lucide-svelte';
  import type { CatalogItem } from '../lib/types';
  import { money } from '../lib/format';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  let {
    catalog = [],
    tenantName = 'OmniServ Store',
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
    font: 'sans', palette: 'omniserv', ink: '#17181a', paper: '#f6f5f2', accent: '#17181a',
    radius: 10, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: tenantName,
    tagline: 'Salón y productos para el cabello',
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
    { id: 'demo-1', name: 'Corte y peinado', type: 'service', base_price: 350.00, tax_rate_pct: 16, is_active: true, sku: 'SRV-01' },
    { id: 'demo-2', name: 'Tratamiento capilar reparador', type: 'service', base_price: 650.00, tax_rate_pct: 16, is_active: true, sku: 'SRV-02' },
    { id: 'demo-3', name: 'Shampoo orgánico 500 ml', type: 'product', base_price: 280.00, tax_rate_pct: 16, is_active: true, sku: 'PRD-01' },
    { id: 'demo-4', name: 'Aceite de argán 100 ml', type: 'product', base_price: 420.00, tax_rate_pct: 16, is_active: true, sku: 'PRD-02' },
    { id: 'demo-5', name: 'Cera moldeadora mate', type: 'product', base_price: 195.00, tax_rate_pct: 16, is_active: true, sku: 'PRD-03' },
    { id: 'demo-6', name: 'Masaje terapéutico, 60 min', type: 'service', base_price: 800.00, tax_rate_pct: 16, is_active: true, sku: 'SRV-03' },
  ];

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
    if (!clientName || !clientPhone) {
      alert('Por favor ingresa al menos tu nombre y teléfono de contacto.');
      return;
    }
    lastOrderNumber = `ORD-${Math.floor(100000 + Math.random() * 900000)}`;
    checkoutStep = 'success';
    cart = [];
    isCartOpen = false;
  }
</script>

<div class="storefront" style={lookStyle(look)} {...lookData(look)}>
  {#if studio}
    <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar tienda online" />
  {/if}
  <!-- Top Announcement Bar -->
  <header class="store-topbar">
    <div class="topbar-content">
      <div class="tagline">
        <Sparkles size={14} />
        <span>Envíos en la ciudad y recogida en sucursal</span>
      </div>
      {#if onBack || onClosePortal}
        <button type="button" class="portal-btn" onclick={handleBack}>
          <ArrowLeft size={14} />
          <span>Volver a plantillas</span>
        </button>
      {/if}
    </div>
  </header>

  <!-- Store Header & Navigation -->
  <nav class="store-nav">
    <div class="nav-container">
      <div class="brand-group">
        {#if onBack || onClosePortal}
          <button type="button" class="btn-back-nav" onclick={handleBack}>
            <ArrowLeft size={16} />
            <span>Volver</span>
          </button>
        {/if}
        <div class="brand">
          <div class="logo-box">
            {#if studio && look.logo}<img src={look.logo} alt="Logo" class="brand-logo-img" />{:else}<Sparkles size={20} />{/if}
          </div>
          <div>
            <h1 class="store-title">{studio ? (look.businessName || tenantName) : tenantName}</h1>
            <p class="store-sub">{studio ? look.tagline : 'Salón y productos para el cabello'}</p>
          </div>
        </div>
      </div>

      <!-- Search Input -->
      <div class="search-wrapper">
        <Search size={18} class="search-icon" />
        <input
          type="text"
          bind:value={searchQuery}
          placeholder="Buscar productos, servicios, tratamientos..."
        />
        {#if searchQuery}
          <button class="clear-btn" onclick={() => (searchQuery = '')} aria-label="Limpiar búsqueda">
            <X size={14} />
          </button>
        {/if}
      </div>

      <!-- Cart Button -->
      <div class="nav-actions">
        <button class="cart-trigger" onclick={() => (isCartOpen = true)} aria-label="Ver carrito">
          <ShoppingBag size={20} />
          <span class="cart-label">Carrito</span>
          {#if cartItemCount > 0}
            <span class="badge">{cartItemCount}</span>
          {/if}
        </button>
      </div>
    </div>
  </nav>

  <!-- Hero Banner -->
  {#if on('hero')}
  <section class="store-hero">
    <div class="hero-inner">
      <div class="hero-badge">Servicios y productos</div>
      <h2 class="hero-heading">Reserva tu servicio o pide tus productos en línea</h2>
      <p class="hero-desc">
        Precios con IVA incluido. Los servicios se reservan con fecha y hora; los productos se recogen en sucursal o llegan a tu casa.
      </p>

      <!-- Category Filter Tabs -->
      <div class="category-tabs">
        <button
          class="cat-tab"
          class:active={selectedCategory === 'all'}
          onclick={() => (selectedCategory = 'all')}
        >
          Todo el catálogo ({activeCatalog.length})
        </button>
        <button
          class="cat-tab"
          class:active={selectedCategory === 'service'}
          onclick={() => (selectedCategory = 'service')}
        >
          Servicios ({activeCatalog.filter(i => i.type === 'service').length})
        </button>
        <button
          class="cat-tab"
          class:active={selectedCategory === 'product'}
          onclick={() => (selectedCategory = 'product')}
        >
          Productos ({activeCatalog.filter(i => i.type === 'product').length})
        </button>
      </div>
    </div>
  </section>
  {/if}

  <!-- Main Product & Service Catalog Grid -->
  <main class="store-main">
    <div class="main-container">
      <div class="section-header">
        <div>
          <h3 class="section-title">
            {#if selectedCategory === 'all'} Todo el catálogo
            {:else if selectedCategory === 'service'} Servicios Disponibles
            {:else} Productos Disponibles
            {/if}
          </h3>
          <p class="section-sub">Mostrando {filteredItems.length} resultado{filteredItems.length === 1 ? '' : 's'}</p>
        </div>
      </div>

      {#if filteredItems.length === 0}
        <div class="empty-results">
          <div class="empty-icon">
            <Search size={32} />
          </div>
          <h4>No se encontraron artículos</h4>
          <p>Intenta con otra palabra clave o cambia la categoría seleccionada.</p>
          <button class="btn-clear" onclick={() => { searchQuery = ''; selectedCategory = 'all'; }}>
            Ver todos los productos
          </button>
        </div>
      {:else}
        <div class="product-grid">
          {#each filteredItems as item}
            <article class="product-card">
              <!-- Item Type Tag & Fav -->
              <div class="card-header">
                <span class="type-pill" class:service={item.type === 'service'} class:product={item.type === 'product'}>
                  {item.type === 'service' ? 'SERVICIO' : 'PRODUCTO'}
                </span>
                {#if on('favoritos')}
                <button
                  class="fav-btn"
                  class:active={favorites.includes(item.id)}
                  onclick={() => toggleFav(item.id)}
                  aria-label="Guardar en favoritos"
                >
                  <Heart size={16} fill={favorites.includes(item.id) ? '#ef4444' : 'none'} color={favorites.includes(item.id) ? '#ef4444' : 'var(--muted)'} />
                </button>
                {/if}
              </div>

              <!-- Product Visual Placeholder Card -->
              <div class="item-visual" class:service-bg={item.type === 'service'}>
                {#if item.type === 'service'}
                  <Sparkles size={36} class="visual-icon" />
                {:else}
                  <ShoppingBag size={36} class="visual-icon" />
                {/if}
                {#if item.sku}
                  <span class="sku-tag">{item.sku}</span>
                {/if}
              </div>

              <!-- Content info -->
              <div class="card-body">
                <h4 class="item-name">{item.name}</h4>
                <p class="item-tax-note">IVA incluido</p>
                <div class="item-pricing">
                  <div class="price-val">{money(item.base_price)}</div>
                </div>
              </div>

              <!-- Footer action -->
              <div class="card-footer">
                {#if on('detalle')}
                <button
                  type="button"
                  class="btn-view-details"
                  onclick={() => (selectedDetailItem = item)}
                  aria-label="Ver detalles de {item.name}"
                >
                  <Eye size={15} />
                  <span>Detalles</span>
                </button>
                {/if}
                <button class="add-btn" onclick={() => addToCart(item)}>
                  <Plus size={16} />
                  <span>{item.type === 'service' ? 'Reservar' : 'Agregar'}</span>
                </button>
              </div>
            </article>
          {/each}
        </div>
      {/if}
    </div>
  </main>

  <!-- Product Detail Modal -->
  {#if on('detalle') && selectedDetailItem}
    <div class="detail-modal-overlay" role="presentation" onclick={() => (selectedDetailItem = null)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="detail-modal-card" role="dialog" aria-modal="true" tabindex="-1" onclick={e => e.stopPropagation()}>
        <div class="modal-card-head">
          <div class="modal-type-row">
            <span class="type-pill" class:service={selectedDetailItem.type === 'service'} class:product={selectedDetailItem.type === 'product'}>
              {selectedDetailItem.type === 'service' ? 'SERVICIO PROFESIONAL' : 'PRODUCTO ORIGINAL'}
            </span>
            {#if selectedDetailItem.sku}
              <span class="modal-sku-badge">SKU: {selectedDetailItem.sku}</span>
            {/if}
          </div>
          <button type="button" class="btn-close-modal" onclick={() => (selectedDetailItem = null)} aria-label="Cerrar">
            <X size={18} />
          </button>
        </div>

        <div class="modal-card-body">
          <div class="modal-visual-hero" class:service-bg={selectedDetailItem.type === 'service'}>
            {#if selectedDetailItem.type === 'service'}
              <Sparkles size={48} class="visual-icon" />
            {:else}
              <ShoppingBag size={48} class="visual-icon" />
            {/if}
          </div>

          <h2 class="modal-prod-title">{selectedDetailItem.name}</h2>
          
          <div class="modal-price-tag">
            <span class="price-big">{money(selectedDetailItem.base_price)}</span>
            <span class="tax-info">+ IVA ({selectedDetailItem.tax_rate_pct || 16}%)</span>
          </div>

          <p class="modal-prod-desc">
            {#if selectedDetailItem.type === 'service'}
              Servicio profesional garantizado impartido por especialistas certificados. Incluye atención personalizada, insumos de primera calidad y seguimiento post-servicio.
            {:else}
              Producto 100% original en presentación para venta retail. Empaque sellado de fábrica con garantía de satisfacción y control de lote vigente.
            {/if}
          </p>

          <div class="modal-perks">
            <div class="perk-item">
              <ShieldCheck size={16} color="#16a34a" />
              <span>Garantía de satisfacción OmniServ</span>
            </div>
            <div class="perk-item">
              <Truck size={16} color="var(--accent)" />
              <span>Disponible para entrega inmediata o pick-up</span>
            </div>
          </div>
        </div>

        <div class="modal-card-foot">
          <button
            type="button"
            class="btn-modal-add"
            onclick={() => {
              if (selectedDetailItem) {
                addToCart(selectedDetailItem);
                selectedDetailItem = null;
              }
            }}
          >
            <Plus size={18} />
            <span>Agregar a mi orden ({money(selectedDetailItem.base_price)})</span>
          </button>
        </div>
      </div>
    </div>
  {/if}

  <!-- Slide-out Cart Drawer -->
  {#if isCartOpen}
    <button
      class="drawer-backdrop"
      onclick={() => (isCartOpen = false)}
      aria-label="Cerrar fondo del carrito"
      type="button"
    ></button>
    <aside class="cart-drawer" aria-label="Carrito de compras">
      <div class="drawer-header">
        <div class="drawer-title">
          <ShoppingBag size={20} />
          <span>Tu Pedido ({cartItemCount})</span>
        </div>
        <button class="drawer-close" onclick={() => (isCartOpen = false)} aria-label="Cerrar carrito">
          <X size={20} />
        </button>
      </div>

      {#if cart.length === 0}
        <div class="drawer-empty">
          <ShoppingBag size={48} class="empty-cart-icon" />
          <h4>Tu carrito está vacío</h4>
          <p>Agrega servicios o productos para continuar con tu compra.</p>
          <button class="btn-continue" onclick={() => (isCartOpen = false)}>
            Explorar catálogo
          </button>
        </div>
      {:else}
        <div class="drawer-items">
          {#each cart as line}
            <div class="cart-line">
              <div class="line-info">
                <span class="line-type">{line.item.type === 'service' ? 'SERVICIO' : 'PRODUCTO'}</span>
                <strong class="line-name">{line.item.name}</strong>
                <span class="line-unit">{money(line.item.base_price)} c/u</span>
              </div>
              <div class="line-controls">
                <div class="qty-stepper">
                  <button onclick={() => updateQty(line.item.id, -1)} aria-label="Restar uno"><Minus size={14} /></button>
                  <span>{line.quantity}</span>
                  <button onclick={() => updateQty(line.item.id, 1)} aria-label="Sumar uno"><Plus size={14} /></button>
                </div>
                <div class="line-total">{money(line.item.base_price * line.quantity)}</div>
                <button class="line-remove" onclick={() => removeFromCart(line.item.id)} aria-label="Eliminar ítem">
                  <Trash2 size={16} />
                </button>
              </div>
            </div>
          {/each}
        </div>

        <div class="drawer-footer">
          <div class="summary-row">
            <span>Subtotal</span>
            <span>{money(cartSubtotal)}</span>
          </div>
          <div class="summary-row">
            <span>Impuestos estimados (IVA)</span>
            <span>{money(estimatedTax)}</span>
          </div>
          <div class="summary-row total">
            <strong>Total a pagar</strong>
            <strong>{money(cartSubtotal + estimatedTax)}</strong>
          </div>

          <button class="checkout-btn" onclick={() => { isCartOpen = false; checkoutStep = 'checkout'; }}>
            <span>Proceder al Pago</span>
            <ArrowRight size={18} />
          </button>
        </div>
      {/if}
    </aside>
  {/if}

  <!-- Checkout Modal Dialog -->
  {#if checkoutStep === 'checkout'}
    <div class="modal-backdrop">
      <div class="checkout-modal">
        <div class="modal-header">
          <div>
            <h3 class="modal-title">Finalizar Compra</h3>
            <p class="modal-sub">Ingresa tus datos para confirmar el pedido</p>
          </div>
          <button class="modal-close" onclick={() => (checkoutStep = 'browse')}>
            <X size={20} />
          </button>
        </div>

        <div class="modal-body">
          <div class="form-grid">
            <div class="form-group">
              <label for="c-name">Nombre completo *</label>
              <input id="c-name" type="text" bind:value={clientName} placeholder="Ej. Juan Pérez" />
            </div>

            <div class="form-group">
              <label for="c-phone">Teléfono de contacto (WhatsApp) *</label>
              <input id="c-phone" type="tel" bind:value={clientPhone} placeholder="Ej. 55 1234 5678" />
            </div>

            <div class="form-group full">
              <label for="c-email">Correo electrónico</label>
              <input id="c-email" type="email" bind:value={clientEmail} placeholder="correo@ejemplo.com" />
            </div>

            <div class="form-group full">
              <span class="form-label">Método de entrega</span>
              <div class="radio-options">
                <label class="radio-card" class:checked={deliveryMethod === 'pickup'}>
                  <input type="radio" value="pickup" bind:group={deliveryMethod} />
                  <div>
                    <strong>Recoger en Sucursal (Pick-up)</strong>
                    <p>Gratis · Disponible para entrega inmediata</p>
                  </div>
                </label>
                <label class="radio-card" class:checked={deliveryMethod === 'shipping'}>
                  <input type="radio" value="shipping" bind:group={deliveryMethod} />
                  <div>
                    <strong>Envío a Domicilio</strong>
                    <p>Costo estándar: +$99.00 MXN</p>
                  </div>
                </label>
              </div>
            </div>

            {#if deliveryMethod === 'shipping'}
              <div class="form-group full">
                <label for="c-address">Dirección completa de entrega *</label>
                <textarea id="c-address" bind:value={deliveryAddress} rows={2} placeholder="Calle, número, colonia, código postal y referencias"></textarea>
              </div>
            {/if}

            <div class="form-group full">
              <span class="form-label">Forma de pago</span>
              <div class="radio-options">
                <label class="radio-card" class:checked={paymentMethod === 'card'}>
                  <input type="radio" value="card" bind:group={paymentMethod} />
                  <div>
                    <strong>Tarjeta de Débito / Crédito</strong>
                    <p>Pago seguro en línea</p>
                  </div>
                </label>
                <label class="radio-card" class:checked={paymentMethod === 'transfer'}>
                  <input type="radio" value="transfer" bind:group={paymentMethod} />
                  <div>
                    <strong>Transferencia Electrónica (SPEI)</strong>
                    <p>Se enviarán los datos bancarios al confirmar</p>
                  </div>
                </label>
                <label class="radio-card" class:checked={paymentMethod === 'cash_on_delivery'}>
                  <input type="radio" value="cash_on_delivery" bind:group={paymentMethod} />
                  <div>
                    <strong>Pago al recibir / en mostrador</strong>
                    <p>Efectivo o terminal física</p>
                  </div>
                </label>
              </div>
            </div>
          </div>

          <div class="checkout-summary">
            <div class="summary-line">
              <span>Artículos ({cartItemCount})</span>
              <span>{money(cartSubtotal)}</span>
            </div>
            {#if deliveryMethod === 'shipping'}
              <div class="summary-line">
                <span>Envío</span>
                <span>{money(shippingCost)}</span>
              </div>
            {/if}
            <div class="summary-line">
              <span>IVA (16%)</span>
              <span>{money(estimatedTax)}</span>
            </div>
            <div class="summary-line final">
              <strong>Total a Confirmar</strong>
              <strong>{money(cartTotal)}</strong>
            </div>
          </div>
        </div>

        <div class="modal-footer">
          <button class="btn-back" onclick={() => (checkoutStep = 'browse')}>Volver</button>
          <button class="btn-confirm" onclick={handleCompleteOrder}>
            Confirmar y Enviar Pedido ({money(cartTotal)})
          </button>
        </div>
      </div>
    </div>
  {/if}

  <!-- Success Confirmation Modal -->
  {#if checkoutStep === 'success'}
    <div class="modal-backdrop">
      <div class="success-card">
        <div class="success-icon">
          <Check size={36} />
        </div>
        <h3>¡Pedido Recibido con Éxito!</h3>
        <p class="order-id">Folio de Orden: <strong>{lastOrderNumber}</strong></p>
        <p class="success-msg">
          Hemos registrado tu solicitud. Nos pondremos en contacto contigo al teléfono <strong>{clientPhone}</strong> para coordinar la entrega o recepción de tu servicio.
        </p>

        <button class="btn-done" onclick={() => (checkoutStep = 'browse')}>
          Volver a la Tienda
        </button>
      </div>
    </div>
  {/if}
</div>

<style>
  .storefront {
    min-height: 100vh;
    background: var(--paper);
    color: var(--ink);
    font-family: var(--font);
    display: flex;
    flex-direction: column;
  }
  .brand-logo-img { width: 100%; height: 100%; object-fit: cover; border-radius: inherit; }
  .store-topbar {
    background: var(--ink);
    color: var(--paper);
    font-size: 12px;
    padding: 8px 24px;
    border-bottom: 1px solid var(--line);
  }
  .topbar-content {
    max-width: 1240px;
    margin: 0 auto;
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .tagline {
    display: flex;
    align-items: center;
    gap: 8px;
    font-weight: 500;
  }
  .portal-btn {
    color: var(--line);
    font-size: 12px;
    font-weight: 600;
    padding: 4px 8px;
    background: var(--ink);
    border-radius: 2px;
  }
  .portal-btn:hover { color: var(--paper); background: var(--ink); }
  .store-nav {
    background: var(--surface);
    border-bottom: 1px solid var(--line);
    padding: 16px 24px;
    position: sticky;
    top: 0;
    z-index: 20;
  }
  .nav-container {
    max-width: 1240px;
    margin: 0 auto;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 20px;
  }
  .brand-group {
    display: flex;
    align-items: center;
    gap: 14px;
  }
  .btn-back-nav {
    padding: 8px 14px;
    background: var(--surface);
    border: 1px solid var(--line);
    border-radius: 4px;
    font-weight: 700;
    font-size: 13px;
    display: flex;
    align-items: center;
    gap: 6px;
    cursor: pointer;
    box-shadow: none;
    transition: all 0.15s ease;
  }
  .btn-back-nav:hover {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    transform: translate(-1px, -1px);
    box-shadow: none;
  }
  .brand {
    display: flex;
    align-items: center;
    gap: 12px;
  }
  .logo-box {
    width: 42px;
    height: 42px;
    background: var(--ink);
    color: var(--paper);
    display: flex;
    align-items: center;
    justify-content: center;
    border-radius: var(--radius);
    border: 1px solid var(--line);
    box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04);
    flex: none;
    overflow: hidden;
  }
  .store-title {
    font-size: 18px;
    font-weight: 800;
    letter-spacing: -0.5px;
    line-height: 1.2;
  }
  .store-sub {
    font-size: 11px;
    color: var(--muted);
    font-weight: 500;
    text-transform: uppercase;
    letter-spacing: 0.05em;
  }
  .search-wrapper {
    flex: 1;
    max-width: 480px;
    position: relative;
    display: flex;
    align-items: center;
  }
  .search-wrapper input {
    width: 100%;
    padding: 10px 36px 10px 38px;
    border: 1px solid var(--line);
    border-radius: 2px;
    font-size: 14px;
    background: var(--paper);
    box-shadow: none;
  }
  .search-wrapper input:focus {
    background: var(--surface);
    outline: none;
  }
  :global(.search-icon) {
    position: absolute;
    left: 12px;
    color: var(--muted);
  }
  .clear-btn {
    position: absolute;
    right: 10px;
    color: var(--muted);
    display: flex;
    align-items: center;
    padding: 4px;
  }
  .cart-trigger {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 10px 18px;
    background: var(--ink);
    color: var(--paper);
    border: 1px solid var(--line);
    border-radius: 2px;
    font-weight: 700;
    font-size: 14px;
    box-shadow: none;
    position: relative;
  }
  .cart-trigger:hover {
    transform: translate(-1px, -1px);
    box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04), 0 14px 36px -20px rgba(15, 23, 42, 0.28);
  }
  .badge {
    background: #ef4444;
    color: var(--paper);
    font-size: 11px;
    font-weight: 800;
    padding: 2px 7px;
    border-radius: 10px;
  }
  .store-hero {
    background: var(--surface);
    border-bottom: 1px solid var(--line);
    padding: 48px 24px 32px;
    text-align: center;
  }
  .hero-inner {
    max-width: 800px;
    margin: 0 auto;
  }
  .hero-badge {
    display: inline-block;
    padding: 0;
    font-size: 13px;
    font-weight: 600;
    color: var(--muted);
    margin-bottom: 14px;
  }
  .hero-heading {
    font-size: clamp(30px, 3.4vw, 44px);
    letter-spacing: -0.03em;
    text-wrap: balance;
    font-weight: 800;
    letter-spacing: -1px;
    margin-bottom: 12px;
    line-height: 1.2;
  }
  .hero-desc {
    font-size: 16px;
    color: var(--muted);
    max-width: 600px;
    margin: 0 auto 28px;
    line-height: 1.5;
  }
  .category-tabs {
    display: flex;
    justify-content: center;
    gap: 8px;
    flex-wrap: wrap;
  }
  .cat-tab {
    padding: 10px 18px;
    border: 1px solid var(--line);
    background: var(--surface);
    font-weight: 700;
    font-size: 13.5px;
    color: var(--ink);
    border-radius: 2px;
    box-shadow: none;
  }
  .cat-tab:hover { background: color-mix(in srgb, var(--ink) 6%, var(--surface)); }
  .cat-tab.active { background: var(--ink); color: var(--paper); }
  .store-main {
    flex: 1;
    padding: 36px 24px 60px;
  }
  .main-container {
    max-width: 1240px;
    margin: 0 auto;
  }
  .section-header { margin-bottom: 24px; }
  .section-title { font-size: 22px; font-weight: 800; letter-spacing: -0.5px; }
  .section-sub { font-size: 13px; color: var(--muted); }
  .product-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
    gap: 20px;
  }
  .product-card {
    background: var(--surface);
    border: 1px solid var(--line);
    border-radius: 2px;
    box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04), 0 14px 36px -20px rgba(15, 23, 42, 0.28);
    display: flex;
    flex-direction: column;
    overflow: hidden;
    transition: transform 0.15s ease, box-shadow 0.15s ease;
  }
  .product-card:hover {
    transform: translateY(-2px);
    box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04), 0 14px 36px -20px rgba(15, 23, 42, 0.28);
  }
  .card-header {
    padding: 12px 14px 8px;
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .type-pill {
    font-size: 10px;
    font-weight: 800;
    letter-spacing: 0.08em;
    padding: 3px 8px;
    border: 1.5px solid var(--ink);
    border-radius: 2px;
    background: var(--paper);
  }
  .type-pill.service { background: #e0e7ff; color: #3730a3; border-color: #3730a3; }
  .type-pill.product { background: #dcfce7; color: #166534; border-color: #166534; }
  .fav-btn { padding: 4px; display: flex; align-items: center; }
  .item-visual {
    height: 140px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border-top: 1px solid var(--line);
    border-bottom: 1px solid var(--line);
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    position: relative;
    color: var(--ink);
  }
  .item-visual.service-bg { background: color-mix(in srgb, var(--ink) 4%, var(--surface)); }
  :global(.visual-icon) { opacity: 0.75; }
  .sku-tag {
    position: absolute;
    bottom: 8px;
    right: 8px;
    font-variant-numeric: tabular-nums;
    font-size: 10px;
    font-weight: 700;
    color: var(--muted);
    background: rgba(255, 255, 255, 0.85);
    padding: 2px 6px;
    border: 1px solid var(--line);
    border-radius: 2px;
  }
  .card-body {
    padding: 16px 16px 12px;
    flex: 1;
    display: flex;
    flex-direction: column;
  }
  .item-name {
    font-size: 16px;
    font-weight: 800;
    line-height: 1.3;
    margin-bottom: 6px;
    color: var(--ink);
  }
  .item-tax-note {
    font-size: 11px;
    color: var(--muted);
    margin-bottom: 12px;
  }
  .item-pricing { margin-top: auto; }
  .price-val {
    font-variant-numeric: tabular-nums;
    font-size: 20px;
    font-weight: 800;
    color: var(--ink);
  }
  .card-footer {
    padding: 12px 16px 16px;
    display: flex;
    gap: 8px;
  }
  .btn-view-details {
    padding: 10px 12px;
    background: var(--surface);
    color: var(--ink);
    border: 1px solid var(--line);
    border-radius: 2px;
    font-size: 13px;
    font-weight: 700;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 6px;
    cursor: pointer;
    box-shadow: none;
    transition: all 0.15s ease;
  }
  .btn-view-details:hover {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    transform: translate(-1px, -1px);
    box-shadow: none;
  }
  .add-btn {
    flex: 1;
    padding: 10px 12px;
    background: var(--ink);
    color: var(--paper);
    border: 1px solid var(--line);
    border-radius: 2px;
    font-size: 13px;
    font-weight: 700;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 6px;
    cursor: pointer;
    box-shadow: none;
    transition: all 0.15s ease;
  }
  .add-btn:hover {
    background: var(--ink);
    transform: translate(-1px, -1px);
    box-shadow: none;
  }

  /* Detail Modal */
  .detail-modal-overlay {
    position: fixed;
    inset: 0;
    background: rgba(15, 23, 42, 0.6);
    backdrop-filter: blur(4px);
    z-index: 60;
    display: flex;
    align-items: center;
    justify-content: center;
    padding: 20px;
  }
  .detail-modal-card {
    width: 100%;
    max-width: 480px;
    background: var(--surface);
    border: 1px solid var(--line);
    border-radius: 4px;
    box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04), 0 14px 36px -20px rgba(15, 23, 42, 0.28);
    overflow: hidden;
    display: flex;
    flex-direction: column;
    max-height: 90vh;
  }
  .modal-card-head {
    padding: 14px 18px;
    border-bottom: 1px solid var(--line);
    display: flex;
    justify-content: space-between;
    align-items: center;
    background: var(--paper);
  }
  .modal-type-row {
    display: flex;
    align-items: center;
    gap: 8px;
  }
  .modal-sku-badge {
    font-variant-numeric: tabular-nums;
    font-size: 11px;
    font-weight: 700;
    color: var(--muted);
    background: var(--line);
    padding: 2px 6px;
    border-radius: 2px;
  }
  .btn-close-modal {
    width: 30px;
    height: 30px;
    border: 1px solid var(--line);
    border-radius: 2px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    background: var(--surface);
  }
  .modal-card-body {
    padding: 20px;
    overflow-y: auto;
    display: flex;
    flex-direction: column;
    gap: 14px;
  }
  .modal-visual-hero {
    height: 140px;
    background: #fffdf5;
    border: 1px solid var(--line);
    border-radius: 2px;
    display: flex;
    align-items: center;
    justify-content: center;
  }
  .modal-visual-hero.service-bg { background: color-mix(in srgb, var(--ink) 4%, var(--surface)); }
  .modal-prod-title {
    font-size: 18px;
    font-weight: 800;
    line-height: 1.3;
    margin: 0;
  }
  .modal-price-tag {
    display: flex;
    align-items: baseline;
    gap: 8px;
  }
  .price-big {
    font-size: 24px;
    font-weight: 900;
    font-variant-numeric: tabular-nums;
  }
  .tax-info {
    font-size: 12px;
    color: var(--muted);
    font-weight: 600;
  }
  .modal-prod-desc {
    font-size: 13.5px;
    color: var(--muted);
    line-height: 1.5;
  }
  .modal-perks {
    background: var(--paper);
    border: 1px solid var(--line);
    border-radius: 4px;
    padding: 12px;
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .perk-item {
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 12px;
    font-weight: 600;
    color: var(--ink);
  }
  .modal-card-foot {
    padding: 14px 20px;
    border-top: 1px solid var(--line);
    background: var(--paper);
  }
  .btn-modal-add {
    width: 100%;
    padding: 12px;
    background: var(--ink);
    color: var(--paper);
    border: 1px solid var(--line);
    border-radius: 2px;
    font-weight: 800;
    font-size: 14px;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    cursor: pointer;
    box-shadow: none;
  }
  .btn-modal-add:hover {
    background: var(--ink);
    transform: translate(-1px, -1px);
    box-shadow: none;
  }
  .empty-results {
    background: var(--surface);
    border: 1px solid var(--line);
    box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04), 0 14px 36px -20px rgba(15, 23, 42, 0.28);
    padding: 48px 24px;
    text-align: center;
    max-width: 480px;
    margin: 32px auto;
  }
  .empty-icon {
    width: 56px;
    height: 56px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 1px solid var(--line);
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    margin: 0 auto 16px;
  }
  .empty-results h4 { font-size: 18px; font-weight: 800; margin-bottom: 8px; }
  .empty-results p { font-size: 13.5px; color: var(--muted); margin-bottom: 20px; }
  .btn-clear {
    padding: 10px 20px;
    background: var(--ink);
    color: var(--paper);
    border: 1px solid var(--line);
    font-weight: 700;
    border-radius: 2px;
  }
  .drawer-backdrop {
    position: fixed;
    inset: 0;
    background: rgba(15, 23, 42, 0.5);
    backdrop-filter: blur(2px);
    z-index: 40;
  }
  .cart-drawer {
    position: fixed;
    top: 0;
    right: 0;
    bottom: 0;
    width: 100%;
    max-width: 440px;
    background: var(--surface);
    border-left: 1px solid var(--line);
    z-index: 50;
    display: flex;
    flex-direction: column;
    box-shadow: -24px 0 48px -24px rgba(15, 23, 42, 0.28);
  }
  .drawer-header {
    padding: 16px 20px;
    border-bottom: 1px solid var(--line);
    display: flex;
    justify-content: space-between;
    align-items: center;
    background: var(--paper);
  }
  .drawer-title {
    display: flex;
    align-items: center;
    gap: 10px;
    font-weight: 800;
    font-size: 16px;
  }
  .drawer-close {
    padding: 4px;
    display: flex;
    align-items: center;
    color: var(--muted);
  }
  .drawer-close:hover { color: var(--ink); }
  .drawer-empty {
    flex: 1;
    padding: 48px 24px;
    text-align: center;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
  }
  :global(.empty-cart-icon) { color: var(--line); margin-bottom: 16px; }
  .drawer-empty h4 { font-size: 18px; font-weight: 800; margin-bottom: 6px; }
  .drawer-empty p { font-size: 13.5px; color: var(--muted); margin-bottom: 20px; }
  .btn-continue {
    padding: 10px 20px;
    background: var(--ink);
    color: var(--paper);
    border: 1px solid var(--line);
    border-radius: 2px;
    font-weight: 700;
  }
  .drawer-items {
    flex: 1;
    overflow-y: auto;
    padding: 16px 20px;
  }
  .cart-line {
    padding: 14px 0;
    border-bottom: 1px dashed var(--line);
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .line-info { display: flex; flex-direction: column; }
  .line-type { font-size: 9px; font-weight: 800; letter-spacing: 0.08em; color: var(--muted); }
  .line-name { font-size: 14px; font-weight: 700; }
  .line-unit { font-size: 12px; color: var(--muted); font-variant-numeric: tabular-nums; }
  .line-controls {
    display: flex;
    align-items: center;
    justify-content: space-between;
  }
  .qty-stepper {
    display: flex;
    align-items: center;
    border: 1.5px solid var(--ink);
    border-radius: 2px;
    background: var(--surface);
  }
  .qty-stepper button { padding: 4px 8px; display: flex; align-items: center; }
  .qty-stepper span {
    padding: 0 8px;
    font-weight: 800;
    font-size: 13px;
    font-variant-numeric: tabular-nums;
  }
  .line-total {
    font-variant-numeric: tabular-nums;
    font-weight: 800;
    font-size: 15px;
  }
  .line-remove { color: #ef4444; padding: 4px; }
  .drawer-footer {
    padding: 20px;
    background: var(--paper);
    border-top: 1px solid var(--line);
  }
  .summary-row {
    display: flex;
    justify-content: space-between;
    font-size: 13px;
    color: var(--muted);
    margin-bottom: 6px;
  }
  .summary-row.total {
    font-size: 18px;
    color: var(--ink);
    font-variant-numeric: tabular-nums;
    margin-top: 10px;
    padding-top: 10px;
    border-top: 1px dashed var(--line);
    margin-bottom: 16px;
  }
  .checkout-btn {
    width: 100%;
    padding: 14px;
    background: var(--ink);
    color: var(--paper);
    border: 1px solid var(--line);
    border-radius: 2px;
    font-size: 15px;
    font-weight: 800;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 10px;
    box-shadow: none;
  }
  .checkout-btn:hover {
    transform: translate(-1px, -1px);
    box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04), 0 14px 36px -20px rgba(15, 23, 42, 0.28);
  }
  .modal-backdrop {
    position: fixed;
    inset: 0;
    background: rgba(15, 23, 42, 0.6);
    backdrop-filter: blur(4px);
    z-index: 60;
    display: flex;
    align-items: center;
    justify-content: center;
    padding: 20px;
  }
  .checkout-modal {
    background: var(--surface);
    border: 1px solid var(--line);
    box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04), 0 14px 36px -20px rgba(15, 23, 42, 0.28);
    width: 100%;
    max-width: 600px;
    max-height: 90vh;
    display: flex;
    flex-direction: column;
    border-radius: 2px;
  }
  .modal-header {
    padding: 18px 24px;
    border-bottom: 1px solid var(--line);
    display: flex;
    justify-content: space-between;
    align-items: center;
    background: var(--paper);
  }
  .modal-title { font-size: 18px; font-weight: 800; }
  .modal-sub { font-size: 12px; color: var(--muted); }
  .modal-close { color: var(--muted); padding: 4px; }
  .modal-body {
    padding: 24px;
    overflow-y: auto;
    flex: 1;
  }
  .form-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 14px;
  }
  .form-group {
    display: flex;
    flex-direction: column;
    gap: 6px;
  }
  .form-group.full { grid-column: 1 / -1; }
  .form-group label, .form-label {
    font-size: 12px;
    font-weight: 700;
    text-transform: uppercase;
    letter-spacing: 0.04em;
  }
  .form-group input, .form-group textarea {
    border: 1px solid var(--line);
    border-radius: 2px;
    padding: 10px 12px;
    font-size: 14px;
    background: var(--surface);
  }
  .radio-options {
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .radio-card {
    border: 1px solid var(--line);
    border-radius: 2px;
    padding: 10px 14px;
    display: flex;
    align-items: flex-start;
    gap: 12px;
    cursor: pointer;
    background: var(--surface);
  }
  .radio-card.checked {
    border-color: var(--ink);
    background: var(--paper);
    box-shadow: none;
  }
  .radio-card input { margin-top: 3px; }
  .radio-card strong { display: block; font-size: 13.5px; font-weight: 700; }
  .radio-card p { font-size: 12px; color: var(--muted); margin-top: 2px; }
  .checkout-summary {
    margin-top: 20px;
    padding: 16px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 1.5px solid var(--ink);
    border-radius: 2px;
  }
  .summary-line {
    display: flex;
    justify-content: space-between;
    font-size: 13px;
    margin-bottom: 4px;
    color: var(--muted);
  }
  .summary-line.final {
    font-size: 16px;
    color: var(--ink);
    font-variant-numeric: tabular-nums;
    margin-top: 8px;
    padding-top: 8px;
    border-top: 1px dashed var(--line);
  }
  .modal-footer {
    padding: 16px 24px;
    border-top: 1px solid var(--line);
    background: var(--paper);
    display: flex;
    justify-content: space-between;
    gap: 12px;
  }
  .btn-back {
    padding: 10px 18px;
    border: 1px solid var(--line);
    font-weight: 700;
    border-radius: 2px;
    background: var(--surface);
  }
  .btn-confirm {
    padding: 12px 24px;
    background: #047857;
    color: var(--paper);
    border: 1px solid var(--line);
    border-radius: 2px;
    font-weight: 800;
    box-shadow: none;
  }
  .success-card {
    background: var(--surface);
    border: 1px solid var(--line);
    box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04), 0 14px 36px -20px rgba(15, 23, 42, 0.28);
    width: 100%;
    max-width: 480px;
    padding: 36px 28px;
    text-align: center;
    border-radius: 2px;
  }
  .success-icon {
    width: 64px;
    height: 64px;
    background: #dcfce7;
    border: 1px solid var(--line);
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    margin: 0 auto 16px;
    color: #047857;
  }
  .success-card h3 { font-size: 22px; font-weight: 800; margin-bottom: 8px; }
  .order-id {
    font-size: 14px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    display: inline-block;
    padding: 4px 12px;
    border: 1.5px solid var(--ink);
    border-radius: 2px;
    margin-bottom: 14px;
  }
  .success-msg {
    font-size: 14px;
    color: var(--muted);
    line-height: 1.5;
    margin-bottom: 24px;
  }
  .btn-done {
    width: 100%;
    padding: 12px;
    background: var(--ink);
    color: var(--paper);
    border: 1px solid var(--line);
    border-radius: 2px;
    font-size: 15px;
    font-weight: 800;
    box-shadow: none;
  }
  @media (max-width: 900px) {
    .store-nav { padding: 12px 16px; }
    .nav-container { flex-direction: column; align-items: stretch; gap: 12px; }
    .search-wrapper { max-width: none; }
    .store-hero { padding: 32px 16px 24px; }
    .hero-heading { font-size: 26px; }
    .hero-desc { font-size: 14px; margin-bottom: 20px; }
    .category-tabs {
      justify-content: flex-start;
      overflow-x: auto;
      padding-bottom: 6px;
      -webkit-overflow-scrolling: touch;
      flex-wrap: nowrap;
    }
    .cat-tab { flex-shrink: 0; white-space: nowrap; }
    .store-main { padding: 24px 16px 48px; }
    .product-grid {
      grid-template-columns: repeat(auto-fill, minmax(240px, 1fr));
      gap: 16px;
    }
  }

  @media (max-width: 640px) {
    .brand-group {
      flex-direction: column;
      align-items: flex-start;
      gap: 8px;
    }
    .product-grid {
      grid-template-columns: 1fr;
    }
    .cart-drawer {
      max-width: 100%;
      border-left: none;
    }
    .detail-modal-card, .checkout-modal {
      width: 100%;
      max-height: 94vh;
      box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04), 0 14px 36px -20px rgba(15, 23, 42, 0.28);
    }
    .modal-backdrop, .detail-modal-overlay {
      padding: 10px;
    }
    .form-grid {
      grid-template-columns: 1fr;
    }
  }
</style>
