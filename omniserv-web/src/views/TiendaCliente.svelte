<script lang="ts">
  import {
    Search, ShoppingBag, Plus, Minus, Trash2, ArrowRight,
    Check, Sparkles, Star, ShieldCheck, Truck, RefreshCw, X, ChevronRight, Phone, MessageCircle, Heart
  } from 'lucide-svelte';
  import type { CatalogItem } from '../lib/types';
  import { money } from '../lib/format';

  let {
    catalog = [],
    tenantName = 'OmniServ Store',
    onClosePortal,
  }: {
    catalog: CatalogItem[];
    tenantName?: string;
    onClosePortal?: () => void;
  } = $props();

  interface CartItem {
    item: CatalogItem;
    quantity: number;
  }

  // Estado local del e-commerce
  let selectedCategory = $state<'all' | 'product' | 'service'>('all');
  let searchQuery = $state('');
  let cart = $state<CartItem[]>([]);
  let isCartOpen = $state(false);
  let checkoutStep = $state<'browse' | 'checkout' | 'success'>('browse');

  // Datos del comprador para el checkout
  let clientName = $state('');
  let clientPhone = $state('');
  let clientEmail = $state('');
  let deliveryMethod = $state<'pickup' | 'shipping'>('pickup');
  let deliveryAddress = $state('');
  let paymentMethod = $state<'card' | 'transfer' | 'cash_on_delivery'>('card');
  let orderNotes = $state('');
  let lastOrderNumber = $state('');
  let favorites = $state<string[]>([]);

  // Demo fallback en caso de que el catálogo venga vacío en dev
  const defaultItems: CatalogItem[] = [
    { id: 'demo-1', name: 'Corte & Estilo Signature', type: 'service', base_price: 350.00, tax_rate_pct: 16, is_active: true, sku: 'SRV-01' },
    { id: 'demo-2', name: 'Tratamiento Capilar Reparador', type: 'service', base_price: 650.00, tax_rate_pct: 16, is_active: true, sku: 'SRV-02' },
    { id: 'demo-3', name: 'Shampoo Orgánico Nutritivo 500ml', type: 'product', base_price: 280.00, tax_rate_pct: 16, is_active: true, sku: 'PRD-01' },
    { id: 'demo-4', name: 'Aceite de Argán Puro 100ml', type: 'product', base_price: 420.00, tax_rate_pct: 16, is_active: true, sku: 'PRD-02' },
    { id: 'demo-5', name: 'Cera Moldeadora Mate Pro', type: 'product', base_price: 195.00, tax_rate_pct: 16, is_active: true, sku: 'PRD-03' },
    { id: 'demo-6', name: 'Sesión Masaje Terapéutico 60m', type: 'service', base_price: 800.00, tax_rate_pct: 16, is_active: true, sku: 'SRV-03' },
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

<div class="storefront">
  <!-- Top Announcement Bar -->
  <header class="store-topbar">
    <div class="topbar-content">
      <div class="tagline">
        <Sparkles size={14} class="text-amber" />
        <span>Tienda Oficial Online · Envíos rápidos y Pick-up en sucursal</span>
      </div>
      <div class="topbar-links">
        {#if onClosePortal}
          <button class="portal-btn" onclick={onClosePortal}>
            ← Volver al Panel Admin
          </button>
        {/if}
      </div>
    </div>
  </header>

  <!-- Store Header & Navigation -->
  <nav class="store-nav">
    <div class="nav-container">
      <div class="brand">
        <div class="logo-box">
          <Sparkles size={20} />
        </div>
        <div>
          <h1 class="store-title">{tenantName}</h1>
          <p class="store-sub">Catálogo de Productos & Servicios</p>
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
  <section class="store-hero">
    <div class="hero-inner">
      <div class="hero-badge">Catálogo Digital 2026</div>
      <h2 class="hero-heading">Calidad profesional a tu alcance</h2>
      <p class="hero-desc">
        Explora nuestros servicios garantizados y productos seleccionados. Agenda tu cita o recibe tu pedido directo en casa.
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
          Servicios & Citas ({activeCatalog.filter(i => i.type === 'service').length})
        </button>
        <button
          class="cat-tab"
          class:active={selectedCategory === 'product'}
          onclick={() => (selectedCategory = 'product')}
        >
          Productos de Venta ({activeCatalog.filter(i => i.type === 'product').length})
        </button>
      </div>
    </div>
  </section>

  <!-- Main Product & Service Catalog Grid -->
  <main class="store-main">
    <div class="main-container">
      <div class="section-header">
        <div>
          <h3 class="section-title">
            {#if selectedCategory === 'all'} Catálogo Completo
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
                  {item.type === 'service' ? '✨ SERVICIO' : '📦 PRODUCTO'}
                </span>
                <button
                  class="fav-btn"
                  class:active={favorites.includes(item.id)}
                  onclick={() => toggleFav(item.id)}
                  aria-label="Guardar en favoritos"
                >
                  <Heart size={16} fill={favorites.includes(item.id) ? '#ef4444' : 'none'} color={favorites.includes(item.id) ? '#ef4444' : '#64748b'} />
                </button>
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
                <p class="item-tax-note">IVA ({item.tax_rate_pct || 16}%) incluido en checkout</p>
                <div class="item-pricing">
                  <div class="price-val">{money(item.base_price)}</div>
                </div>
              </div>

              <!-- Footer action -->
              <div class="card-footer">
                <button class="add-btn" onclick={() => addToCart(item)}>
                  <Plus size={16} />
                  <span>{item.type === 'service' ? 'Reservar' : 'Agregar al carrito'}</span>
                </button>
              </div>
            </article>
          {/each}
        </div>
      {/if}
    </div>
  </main>

  <!-- Highlights & Trust Badges -->
  <section class="trust-strip">
    <div class="trust-container">
      <div class="trust-item">
        <ShieldCheck size={28} class="trust-icon" />
        <div>
          <strong>Compra 100% Segura</strong>
          <p>Garantía directa de la sucursal y comprobante fiscal.</p>
        </div>
      </div>
      <div class="trust-item">
        <Truck size={28} class="trust-icon" />
        <div>
          <strong>Entrega o Pick-up</strong>
          <p>Recoge hoy mismo o recibe en la puerta de tu hogar.</p>
        </div>
      </div>
      <div class="trust-item">
        <MessageCircle size={28} class="trust-icon" />
        <div>
          <strong>Atención Directa</strong>
          <p>Soporte personalizado vía WhatsApp y teléfono.</p>
        </div>
      </div>
    </div>
  </section>

  <!-- Store Footer -->
  <footer class="store-footer">
    <div class="footer-container">
      <div class="footer-brand">
        <h4>{tenantName}</h4>
        <p>Impulsado por la plataforma tecnológica <strong>OmniServ</strong>.</p>
      </div>
      <div class="footer-copy">
        © {new Date().getFullYear()} Todos los derechos reservados.
      </div>
    </div>
  </footer>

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
        <!-- Cart Items List -->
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

        <!-- Order Summary & Checkout Trigger -->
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
              <label for="client-name">Nombre completo *</label>
              <input id="client-name" type="text" bind:value={clientName} placeholder="Ej. Juan Pérez" />
            </div>

            <div class="form-group">
              <label for="client-phone">Teléfono de contacto (WhatsApp) *</label>
              <input id="client-phone" type="tel" bind:value={clientPhone} placeholder="Ej. 55 1234 5678" />
            </div>

            <div class="form-group full">
              <label for="client-email">Correo electrónico</label>
              <input id="client-email" type="email" bind:value={clientEmail} placeholder="correo@ejemplo.com" />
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
                <label for="del-address">Dirección completa de entrega *</label>
                <textarea id="del-address" bind:value={deliveryAddress} rows={2} placeholder="Calle, número, colonia, código postal y referencias"></textarea>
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

            <div class="form-group full">
              <label for="order-notes">Notas adicionales o instrucciones especiales</label>
              <input id="order-notes" type="text" bind:value={orderNotes} placeholder="Ej. Horario preferido de entrega o requerimientos" />
            </div>
          </div>

          <!-- Checkout Mini Summary -->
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

        <div class="success-details">
          <div class="detail-row">
            <span>Cliente:</span>
            <strong>{clientName}</strong>
          </div>
          <div class="detail-row">
            <span>Método:</span>
            <strong>{deliveryMethod === 'pickup' ? 'Recoger en Sucursal' : 'Envío a Domicilio'}</strong>
          </div>
          <div class="detail-row">
            <span>Forma de Pago:</span>
            <strong>{paymentMethod === 'card' ? 'Tarjeta' : paymentMethod === 'transfer' ? 'SPEI' : 'Contra entrega'}</strong>
          </div>
        </div>

        <button class="btn-done" onclick={() => (checkoutStep = 'browse')}>
          Volver a la Tienda
        </button>
      </div>
    </div>
  {/if}
</div>

<style>
  /* ─── Storefront Container ─── */
  .storefront {
    min-height: 100vh;
    background: #f8fafc;
    color: #0f172a;
    font-family: var(--font-sans, 'Plus Jakarta Sans', sans-serif);
    display: flex;
    flex-direction: column;
  }

  /* ─── Topbar ─── */
  .store-topbar {
    background: #0f172a;
    color: #fff;
    font-size: 12px;
    padding: 8px 24px;
    border-bottom: 2px solid #1e293b;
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
  .text-amber { color: #f59e0b; }
  .portal-btn {
    color: #94a3b8;
    font-size: 12px;
    font-weight: 600;
    padding: 4px 8px;
    background: #1e293b;
    border-radius: 2px;
  }
  .portal-btn:hover { color: #fff; background: #334155; }

  /* ─── Store Navigation ─── */
  .store-nav {
    background: #ffffff;
    border-bottom: 2px solid #0f172a;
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
  .brand {
    display: flex;
    align-items: center;
    gap: 12px;
  }
  .logo-box {
    width: 40px;
    height: 40px;
    background: #0f172a;
    color: #fff;
    display: flex;
    align-items: center;
    justify-content: center;
    border-radius: 2px;
    box-shadow: 2px 2px 0px #0f172a;
  }
  .store-title {
    font-size: 18px;
    font-weight: 800;
    letter-spacing: -0.5px;
    line-height: 1.2;
  }
  .store-sub {
    font-size: 11px;
    color: #64748b;
    font-weight: 500;
    text-transform: uppercase;
    letter-spacing: 0.05em;
  }

  /* Search Bar */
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
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-size: 14px;
    background: #f8fafc;
    box-shadow: 2px 2px 0px #0f172a;
  }
  .search-wrapper input:focus {
    background: #fff;
    outline: none;
  }
  :global(.search-icon) {
    position: absolute;
    left: 12px;
    color: #64748b;
  }
  .clear-btn {
    position: absolute;
    right: 10px;
    color: #64748b;
    display: flex;
    align-items: center;
    padding: 4px;
  }

  /* Cart Trigger */
  .cart-trigger {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 10px 18px;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-weight: 700;
    font-size: 14px;
    box-shadow: 3px 3px 0px #0f172a;
    position: relative;
  }
  .cart-trigger:hover {
    transform: translate(-1px, -1px);
    box-shadow: 4px 4px 0px #0f172a;
  }
  .badge {
    background: #ef4444;
    color: #fff;
    font-size: 11px;
    font-weight: 800;
    padding: 2px 7px;
    border-radius: 10px;
  }

  /* ─── Hero Section ─── */
  .store-hero {
    background: #ffffff;
    border-bottom: 2px solid #0f172a;
    padding: 48px 24px 32px;
    text-align: center;
  }
  .hero-inner {
    max-width: 800px;
    margin: 0 auto;
  }
  .hero-badge {
    display: inline-block;
    background: #f1f5f9;
    border: 1.5px solid #0f172a;
    padding: 4px 12px;
    font-size: 11px;
    font-weight: 800;
    letter-spacing: 0.1em;
    text-transform: uppercase;
    margin-bottom: 12px;
  }
  .hero-heading {
    font-size: 34px;
    font-weight: 800;
    letter-spacing: -1px;
    margin-bottom: 12px;
    line-height: 1.2;
  }
  .hero-desc {
    font-size: 16px;
    color: #475569;
    max-width: 600px;
    margin: 0 auto 28px;
    line-height: 1.5;
  }

  /* Category Filter Buttons */
  .category-tabs {
    display: flex;
    justify-content: center;
    gap: 8px;
    flex-wrap: wrap;
  }
  .cat-tab {
    padding: 10px 18px;
    border: 2px solid #0f172a;
    background: #ffffff;
    font-weight: 700;
    font-size: 13.5px;
    color: #0f172a;
    border-radius: 2px;
    box-shadow: 2px 2px 0px #0f172a;
  }
  .cat-tab:hover {
    background: #f1f5f9;
  }
  .cat-tab.active {
    background: #0f172a;
    color: #ffffff;
  }

  /* ─── Main Catalog Grid ─── */
  .store-main {
    flex: 1;
    padding: 36px 24px 60px;
  }
  .main-container {
    max-width: 1240px;
    margin: 0 auto;
  }
  .section-header {
    margin-bottom: 24px;
  }
  .section-title {
    font-size: 22px;
    font-weight: 800;
    letter-spacing: -0.5px;
  }
  .section-sub {
    font-size: 13px;
    color: #64748b;
  }

  .product-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
    gap: 20px;
  }
  .product-card {
    background: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    box-shadow: 4px 4px 0px #0f172a;
    display: flex;
    flex-direction: column;
    overflow: hidden;
    transition: transform 0.15s ease, box-shadow 0.15s ease;
  }
  .product-card:hover {
    transform: translateY(-2px);
    box-shadow: 6px 6px 0px #0f172a;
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
    border: 1.5px solid #0f172a;
    border-radius: 2px;
    background: #f8fafc;
  }
  .type-pill.service { background: #e0e7ff; color: #3730a3; border-color: #3730a3; }
  .type-pill.product { background: #dcfce7; color: #166534; border-color: #166534; }
  .fav-btn {
    padding: 4px;
    display: flex;
    align-items: center;
  }

  .item-visual {
    height: 140px;
    background: #f1f5f9;
    border-top: 1px solid #e2e8f0;
    border-bottom: 2px solid #0f172a;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    position: relative;
    color: #0f172a;
  }
  .item-visual.service-bg {
    background: #faf5ff;
  }
  :global(.visual-icon) {
    opacity: 0.75;
  }
  .sku-tag {
    position: absolute;
    bottom: 8px;
    right: 8px;
    font-family: var(--font-mono, monospace);
    font-size: 10px;
    font-weight: 700;
    color: #64748b;
    background: rgba(255, 255, 255, 0.85);
    padding: 2px 6px;
    border: 1px solid #cbd5e1;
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
    color: #0f172a;
  }
  .item-tax-note {
    font-size: 11px;
    color: #64748b;
    margin-bottom: 12px;
  }
  .item-pricing {
    margin-top: auto;
  }
  .price-val {
    font-family: var(--font-mono, monospace);
    font-size: 20px;
    font-weight: 800;
    color: #0f172a;
  }

  .card-footer {
    padding: 12px 16px 16px;
  }
  .add-btn {
    width: 100%;
    padding: 11px;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-size: 13.5px;
    font-weight: 700;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
  }
  .add-btn:hover {
    background: #1e293b;
  }

  /* Empty Search State */
  .empty-results {
    background: #ffffff;
    border: 2px solid #0f172a;
    box-shadow: 4px 4px 0px #0f172a;
    padding: 48px 24px;
    text-align: center;
    max-width: 480px;
    margin: 32px auto;
  }
  .empty-icon {
    width: 56px;
    height: 56px;
    background: #f1f5f9;
    border: 2px solid #0f172a;
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    margin: 0 auto 16px;
  }
  .empty-results h4 {
    font-size: 18px;
    font-weight: 800;
    margin-bottom: 8px;
  }
  .empty-results p {
    font-size: 13.5px;
    color: #64748b;
    margin-bottom: 20px;
  }
  .btn-clear {
    padding: 10px 20px;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    font-weight: 700;
    border-radius: 2px;
  }

  /* ─── Trust Badges ─── */
  .trust-strip {
    background: #ffffff;
    border-top: 2px solid #0f172a;
    border-bottom: 2px solid #0f172a;
    padding: 32px 24px;
  }
  .trust-container {
    max-width: 1240px;
    margin: 0 auto;
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(260px, 1fr));
    gap: 24px;
  }
  .trust-item {
    display: flex;
    align-items: center;
    gap: 16px;
  }
  :global(.trust-icon) {
    color: #0f172a;
    flex-shrink: 0;
  }
  .trust-item strong {
    display: block;
    font-size: 15px;
    font-weight: 800;
    margin-bottom: 2px;
  }
  .trust-item p {
    font-size: 12.5px;
    color: #64748b;
    line-height: 1.3;
  }

  /* ─── Footer ─── */
  .store-footer {
    background: #0f172a;
    color: #fff;
    padding: 24px;
    font-size: 13px;
  }
  .footer-container {
    max-width: 1240px;
    margin: 0 auto;
    display: flex;
    justify-content: space-between;
    align-items: center;
    flex-wrap: wrap;
    gap: 16px;
  }
  .footer-brand h4 {
    font-size: 16px;
    font-weight: 800;
    margin-bottom: 2px;
  }
  .footer-brand p {
    color: #94a3b8;
    font-size: 12px;
  }
  .footer-copy {
    color: #64748b;
    font-size: 12px;
  }

  /* ─── Cart Drawer ─── */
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
    background: #ffffff;
    border-left: 2px solid #0f172a;
    z-index: 50;
    display: flex;
    flex-direction: column;
    box-shadow: -8px 0px 0px rgba(15, 23, 42, 0.1);
  }
  .drawer-header {
    padding: 16px 20px;
    border-bottom: 2px solid #0f172a;
    display: flex;
    justify-content: space-between;
    align-items: center;
    background: #f8fafc;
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
    color: #64748b;
  }
  .drawer-close:hover { color: #0f172a; }

  .drawer-empty {
    flex: 1;
    padding: 48px 24px;
    text-align: center;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
  }
  :global(.empty-cart-icon) {
    color: #94a3b8;
    margin-bottom: 16px;
  }
  .drawer-empty h4 {
    font-size: 18px;
    font-weight: 800;
    margin-bottom: 6px;
  }
  .drawer-empty p {
    font-size: 13.5px;
    color: #64748b;
    margin-bottom: 20px;
  }
  .btn-continue {
    padding: 10px 20px;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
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
    border-bottom: 1px dashed #cbd5e1;
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .line-info {
    display: flex;
    flex-direction: column;
  }
  .line-type {
    font-size: 9px;
    font-weight: 800;
    letter-spacing: 0.08em;
    color: #64748b;
  }
  .line-name {
    font-size: 14px;
    font-weight: 700;
  }
  .line-unit {
    font-size: 12px;
    color: #64748b;
    font-family: var(--font-mono, monospace);
  }

  .line-controls {
    display: flex;
    align-items: center;
    justify-content: space-between;
  }
  .qty-stepper {
    display: flex;
    align-items: center;
    border: 1.5px solid #0f172a;
    border-radius: 2px;
    background: #fff;
  }
  .qty-stepper button {
    padding: 4px 8px;
    display: flex;
    align-items: center;
  }
  .qty-stepper span {
    padding: 0 8px;
    font-weight: 800;
    font-size: 13px;
    font-family: var(--font-mono, monospace);
  }
  .line-total {
    font-family: var(--font-mono, monospace);
    font-weight: 800;
    font-size: 15px;
  }
  .line-remove {
    color: #ef4444;
    padding: 4px;
  }

  .drawer-footer {
    padding: 20px;
    background: #f8fafc;
    border-top: 2px solid #0f172a;
  }
  .summary-row {
    display: flex;
    justify-content: space-between;
    font-size: 13px;
    color: #475569;
    margin-bottom: 6px;
  }
  .summary-row.total {
    font-size: 18px;
    color: #0f172a;
    font-family: var(--font-mono, monospace);
    margin-top: 10px;
    padding-top: 10px;
    border-top: 2px dashed #cbd5e1;
    margin-bottom: 16px;
  }
  .checkout-btn {
    width: 100%;
    padding: 14px;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-size: 15px;
    font-weight: 800;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 10px;
    box-shadow: 3px 3px 0px #0f172a;
  }
  .checkout-btn:hover {
    transform: translate(-1px, -1px);
    box-shadow: 4px 4px 0px #0f172a;
  }

  /* ─── Modal Dialogs (Checkout & Success) ─── */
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
    background: #ffffff;
    border: 2px solid #0f172a;
    box-shadow: 8px 8px 0px #0f172a;
    width: 100%;
    max-width: 600px;
    max-height: 90vh;
    display: flex;
    flex-direction: column;
    border-radius: 2px;
  }
  .modal-header {
    padding: 18px 24px;
    border-bottom: 2px solid #0f172a;
    display: flex;
    justify-content: space-between;
    align-items: center;
    background: #f8fafc;
  }
  .modal-title {
    font-size: 18px;
    font-weight: 800;
  }
  .modal-sub {
    font-size: 12px;
    color: #64748b;
  }
  .modal-close {
    color: #64748b;
    padding: 4px;
  }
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
  .form-group.full {
    grid-column: 1 / -1;
  }
  .form-group label, .form-label {
    font-size: 12px;
    font-weight: 700;
    text-transform: uppercase;
    letter-spacing: 0.04em;
  }

  .form-group input, .form-group textarea {
    border: 2px solid #0f172a;
    border-radius: 2px;
    padding: 10px 12px;
    font-size: 14px;
    background: #fff;
  }

  .radio-options {
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .radio-card {
    border: 2px solid #cbd5e1;
    border-radius: 2px;
    padding: 10px 14px;
    display: flex;
    align-items: flex-start;
    gap: 12px;
    cursor: pointer;
    background: #fff;
  }
  .radio-card.checked {
    border-color: #0f172a;
    background: #f8fafc;
    box-shadow: 2px 2px 0px #0f172a;
  }
  .radio-card input {
    margin-top: 3px;
  }
  .radio-card strong {
    display: block;
    font-size: 13.5px;
    font-weight: 700;
  }
  .radio-card p {
    font-size: 12px;
    color: #64748b;
    margin-top: 2px;
  }

  .checkout-summary {
    margin-top: 20px;
    padding: 16px;
    background: #f1f5f9;
    border: 1.5px solid #0f172a;
    border-radius: 2px;
  }
  .summary-line {
    display: flex;
    justify-content: space-between;
    font-size: 13px;
    margin-bottom: 4px;
    color: #475569;
  }
  .summary-line.final {
    font-size: 16px;
    color: #0f172a;
    font-family: var(--font-mono, monospace);
    margin-top: 8px;
    padding-top: 8px;
    border-top: 1px dashed #94a3b8;
  }

  .modal-footer {
    padding: 16px 24px;
    border-top: 2px solid #0f172a;
    background: #f8fafc;
    display: flex;
    justify-content: space-between;
    gap: 12px;
  }
  .btn-back {
    padding: 10px 18px;
    border: 2px solid #cbd5e1;
    font-weight: 700;
    border-radius: 2px;
    background: #fff;
  }
  .btn-confirm {
    padding: 12px 24px;
    background: #047857;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-weight: 800;
    box-shadow: 3px 3px 0px #0f172a;
  }

  /* Success Card */
  .success-card {
    background: #ffffff;
    border: 2px solid #0f172a;
    box-shadow: 8px 8px 0px #0f172a;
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
    border: 2px solid #0f172a;
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    margin: 0 auto 16px;
    color: #047857;
  }
  .success-card h3 {
    font-size: 22px;
    font-weight: 800;
    margin-bottom: 8px;
  }
  .order-id {
    font-size: 14px;
    background: #f1f5f9;
    display: inline-block;
    padding: 4px 12px;
    border: 1.5px solid #0f172a;
    border-radius: 2px;
    margin-bottom: 14px;
  }
  .success-msg {
    font-size: 14px;
    color: #475569;
    line-height: 1.5;
    margin-bottom: 24px;
  }
  .success-details {
    text-align: left;
    background: #f8fafc;
    border: 1.5px solid #0f172a;
    padding: 14px;
    border-radius: 2px;
    margin-bottom: 24px;
  }
  .detail-row {
    display: flex;
    justify-content: space-between;
    font-size: 13px;
    padding: 4px 0;
  }
  .btn-done {
    width: 100%;
    padding: 12px;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-size: 15px;
    font-weight: 800;
    box-shadow: 3px 3px 0px #0f172a;
  }

  /* ─── Responsive ─── */
  @media (max-width: 768px) {
    .nav-container {
      flex-direction: column;
      align-items: stretch;
    }
    .search-wrapper {
      max-width: none;
    }
    .hero-heading {
      font-size: 26px;
    }
    .form-grid {
      grid-template-columns: 1fr;
    }
  }
</style>
