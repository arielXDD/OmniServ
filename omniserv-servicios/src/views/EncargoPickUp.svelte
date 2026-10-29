<script lang="ts">
  import {
    ArrowLeft,
    ShoppingBag,
    Clock,
    MapPin,
    CheckCircle2,
    AlertCircle,
    User,
    Phone,
    Mail,
    Plus,
    Minus,
    Trash2,
    Calendar,
    Timer,
    QrCode,
    Receipt,
    Store,
    ShieldCheck,
    Search,
    ChevronRight,
    Sparkles,
    CreditCard,
    DollarSign,
    Lock
  } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  interface Props {
    tenantName?: string;
    onBack?: () => void;
    onClosePortal?: () => void;
  }

  let { tenantName = 'OmniServ Express Pick-up & Apartados', onBack, onClosePortal }: Props = $props();

  function handleExit() {
    if (onBack) onBack();
    else if (onClosePortal) onClosePortal();
  }

  // --- Personalización de plantilla ---
  const featureCatalog = [
    { id: 'buscador', label: 'Buscador y categorías' },
    { id: 'sucursal', label: 'Selección de sucursal de retiro' },
    { id: 'vigencia', label: 'Vigencia de reserva de stock' },
  ];
  const storageKey = 'omniserv.plantilla.encargo-pickup';
  const defaultLook: Look = {
    font: 'sans', palette: 'amber', ink: '#1c1917', paper: '#fffbeb', accent: '#f59e0b',
    radius: 4, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'suave',
    businessName: tenantName, tagline: 'Aparta tus artículos en línea y retíralos sin filas pagando en caja',
    logo: '', cover: '',
    features: { buscador: true, sucursal: true, vigencia: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  // Sucursales disponibles para recoger
  const branches = [
    {
      id: 'matriz-centro',
      name: 'OmniServ Sucursal Centro (Mostrador Express)',
      address: 'Calle Hidalgo #210, Zona Centro',
      hours: 'Hoy: 9:00 AM a 8:00 PM',
      readyEstimate: 'Listo en 20 minutos'
    },
    {
      id: 'plaza-norte',
      name: 'OmniServ Plaza Norte (Caja 3 Apartados)',
      address: 'Av. Universidad #880, Local 14',
      hours: 'Hoy: 10:00 AM a 9:00 PM',
      readyEstimate: 'Listo en 35 minutos'
    }
  ];

  // Catálogo de productos aptos para apartado rápido
  const items = [
    {
      id: 'p-101',
      sku: 'PWR-ANK-20K',
      name: 'Batería Portátil PowerBank 20,000mAh Ultra Rápida 65W',
      category: 'Tecnología',
      price: 890.00,
      stock: 6,
      image: 'https://images.unsplash.com/photo-1609592424362-e64e9a595ef3?auto=format&fit=crop&w=600&q=80',
      description: 'Carga laptops, tablets y smartphones. 3 puertos de salida USB-C y USB-A.'
    },
    {
      id: 'p-102',
      sku: 'AUD-SON-WH',
      name: 'Audífonos Inalámbricos con Cancelación Activa de Ruido',
      category: 'Audio',
      price: 1650.00,
      stock: 4,
      image: 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&w=600&q=80',
      description: 'Hasta 30 horas de batería continua, micrófono HD para videollamadas.'
    },
    {
      id: 'p-103',
      sku: 'MOU-LOG-MX3',
      name: 'Mouse Ergonómico Inalámbrico Bluetooth Multidispositivo',
      category: 'Oficina',
      price: 1120.00,
      stock: 8,
      image: 'https://images.unsplash.com/photo-1527864550417-7fd91fc51a46?auto=format&fit=crop&w=600&q=80',
      description: 'Sensor óptico de alta precisión 4000 DPI, scroll hiperrápido silencioso.'
    },
    {
      id: 'p-104',
      sku: 'HUB-USB-8IN1',
      name: 'Adaptador Hub USB-C 8 en 1 HDMI 4K + Ethernet Gigabit',
      category: 'Accesorios',
      price: 740.00,
      stock: 11,
      image: 'https://images.unsplash.com/photo-1544652478-6653e09f18a2?auto=format&fit=crop&w=600&q=80',
      description: 'Carcasa de aluminio térmico, compatible con Mac, Windows y consolas.'
    },
    {
      id: 'p-105',
      sku: 'CAM-SEC-WIFI',
      name: 'Cámara de Seguridad WiFi 2K 360° con Visión Nocturna',
      category: 'Seguridad',
      price: 699.00,
      stock: 5,
      image: 'https://images.unsplash.com/photo-1557597774-9d273605dfa9?auto=format&fit=crop&w=600&q=80',
      description: 'Detección inteligente de movimiento, audio bidireccional y guardado en la nube.'
    },
    {
      id: 'p-106',
      sku: 'CAR-GAN-100W',
      name: 'Cargador de Pared GaN 100W Multipuerto Ultracompacto',
      category: 'Energía',
      price: 850.00,
      stock: 7,
      image: 'https://images.unsplash.com/photo-1583863788434-e58a36330cf0?auto=format&fit=crop&w=600&q=80',
      description: 'Tecnología GaN III que reduce calentamiento y entrega carga simultánea a 4 equipos.'
    }
  ];

  // Estado del carrito de apartado
  let cart = $state<Array<{ item: typeof items[0]; qty: number }>>([
    { item: items[0], qty: 1 }
  ]);

  let selectedBranchId = $state('matriz-centro');
  let selectedHoldTime = $state('4h'); // '2h', '4h', '24h', '48h'
  let pickupDate = $state('today'); // 'today' | 'tomorrow'

  // Datos del cliente
  let clientName = $state('');
  let clientPhone = $state('');
  let clientEmail = $state('');
  let clientNotes = $state('');
  let paymentPreference = $state<'counter' | 'online_deposit'>('counter');

  // Estado de la confirmación
  let orderConfirmed = $state<any | null>(null);
  let searchQuery = $state('');
  let selectedCategory = $state('all');

  const categories = [
    { id: 'all', label: 'Todos los Artículos' },
    { id: 'Tecnología', label: 'Tecnología' },
    { id: 'Audio', label: 'Audio' },
    { id: 'Oficina', label: 'Oficina' },
    { id: 'Accesorios', label: 'Accesorios' },
    { id: 'Seguridad', label: 'Seguridad' },
    { id: 'Energía', label: 'Energía' }
  ];

  function addToCart(product: typeof items[0]) {
    const existing = cart.find(c => c.item.id === product.id);
    if (existing) {
      if (existing.qty < product.stock) {
        existing.qty += 1;
      }
    } else {
      cart.push({ item: product, qty: 1 });
    }
  }

  function updateQty(id: string, delta: number) {
    const entry = cart.find(c => c.item.id === id);
    if (!entry) return;
    const next = entry.qty + delta;
    if (next <= 0) {
      cart = cart.filter(c => c.item.id !== id);
    } else if (next <= entry.item.stock) {
      entry.qty = next;
    }
  }

  function removeItem(id: string) {
    cart = cart.filter(c => c.item.id !== id);
  }

  const subtotal = $derived(cart.reduce((acc, curr) => acc + curr.item.price * curr.qty, 0));
  const totalItemsCount = $derived(cart.reduce((acc, curr) => acc + curr.qty, 0));

  // Generar Apartado
  function submitApartado() {
    if (!clientName.trim() || !clientPhone.trim()) {
      alert('Por favor introduce tu nombre y teléfono para apartar tus artículos.');
      return;
    }

    if (cart.length === 0) {
      alert('Agrega al menos un artículo para apartar.');
      return;
    }

    const folio = 'AP-' + Math.floor(100000 + Math.random() * 900000);
    const branch = branches.find(b => b.id === selectedBranchId) || branches[0];

    const expirationTime = new Date();
    if (selectedHoldTime === '2h') expirationTime.setHours(expirationTime.getHours() + 2);
    else if (selectedHoldTime === '4h') expirationTime.setHours(expirationTime.getHours() + 4);
    else if (selectedHoldTime === '24h') expirationTime.setHours(expirationTime.getHours() + 24);
    else expirationTime.setHours(expirationTime.getHours() + 48);

    orderConfirmed = {
      folio,
      branch,
      client: {
        name: clientName,
        phone: clientPhone,
        email: clientEmail,
        notes: clientNotes
      },
      items: [...cart],
      total: subtotal,
      holdTime: selectedHoldTime,
      expiresAt: expirationTime.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) + ' (' + expirationTime.toLocaleDateString() + ')',
      paymentPreference
    };
  }

  function resetFlow() {
    orderConfirmed = null;
    cart = [];
    clientName = '';
    clientPhone = '';
    clientEmail = '';
    clientNotes = '';
  }

  const filteredProducts = $derived(
    items.filter(p => {
      const matchCat = selectedCategory === 'all' || p.category === selectedCategory;
      const matchSearch = !searchQuery.trim() ||
        p.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
        p.sku.toLowerCase().includes(searchQuery.toLowerCase()) ||
        p.category.toLowerCase().includes(searchQuery.toLowerCase());
      return matchCat && matchSearch;
    })
  );
</script>

<div class="pickup-root" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar apartado / pick-up" />
  <!-- Header / Navigation Bar -->
  <header class="pickup-header">
    <div class="pickup-container header-inner">
      <div class="header-left">
        <button type="button" class="btn-back" onclick={handleExit} title="Volver al Catálogo de Plantillas">
          <ArrowLeft size={18} />
          <span>Volver al Catálogo</span>
        </button>
        <div class="tenant-branding">
          <div class="brand-badge">
            {#if look.logo}<img src={look.logo} alt="Logo" class="brand-logo-img" />{:else}<Store size={20} />{/if}
          </div>
          <div>
            <div class="badge-title-row">
              <h1 class="store-title">{look.businessName || tenantName}</h1>
              <span class="pickup-pill">
                <Timer size={13} />
                APARTADO & PICK-UP EXPRESS
              </span>
            </div>
            <p class="store-subtitle">{look.tagline}</p>
          </div>
        </div>
      </div>

      <div class="header-right">
        <div class="cart-summary-badge">
          <ShoppingBag size={18} />
          <span>{totalItemsCount} artículos apartados (${subtotal.toFixed(2)} MXN)</span>
        </div>
      </div>
    </div>
  </header>

  {#if orderConfirmed}
    <!-- Pantalla de Confirmación con Folio y QR de Retiro -->
    <main class="pickup-container confirmed-view">
      <div class="confirmed-card">
        <div class="confirmed-header">
          <div class="success-icon-box">
            <CheckCircle2 size={36} />
          </div>
          <div class="confirmed-title-group">
            <span class="confirmed-badge">STOCK BLOQUEADO Y RESERVADO</span>
            <h2>¡Apartado Confirmado con Éxito!</h2>
            <p>Muestra este código o folio al dependiente en mostrador para pagar y retirar tu mercancía.</p>
          </div>
        </div>

        <div class="voucher-box">
          <div class="voucher-top">
            <div class="folio-col">
              <span class="voucher-label">FOLIO DE APARTADO:</span>
              <strong class="voucher-folio">{orderConfirmed.folio}</strong>
            </div>
            <div class="qr-col">
              <div class="qr-placeholder">
                <QrCode size={64} />
                <span>Escanear en Caja</span>
              </div>
            </div>
          </div>

          <div class="voucher-meta-grid">
            <div class="meta-block">
              <span class="block-title"><Store size={14} /> Sucursal de Retiro:</span>
              <strong>{orderConfirmed.branch.name}</strong>
              <p>{orderConfirmed.branch.address}</p>
            </div>
            <div class="meta-block">
              <span class="block-title"><Clock size={14} /> Tiempo Límite de Retiro:</span>
              <strong class="time-highlight">{orderConfirmed.expiresAt}</strong>
              <p>Tu producto estará resguardado hasta esta hora.</p>
            </div>
            <div class="meta-block">
              <span class="block-title"><User size={14} /> Titular del Apartado:</span>
              <strong>{orderConfirmed.client.name}</strong>
              <p>Teléfono: {orderConfirmed.client.phone}</p>
            </div>
            <div class="meta-block">
              <span class="block-title"><Receipt size={14} /> Total a Pagar en Mostrador:</span>
              <strong class="total-highlight">${orderConfirmed.total.toFixed(2)} MXN</strong>
              <p>Efectivo, Tarjeta o Transferencia en Caja</p>
            </div>
          </div>

          <div class="voucher-items">
            <h3>Artículos Apartados ({orderConfirmed.items.length})</h3>
            <div class="items-table">
              {#each orderConfirmed.items as item}
                <div class="voucher-item-row">
                  <div class="item-info">
                    <strong>{item.item.name}</strong>
                    <span>SKU: {item.item.sku} • Cantidad: {item.qty} pza(s)</span>
                  </div>
                  <strong class="item-subtotal">${(item.item.price * item.qty).toFixed(2)} MXN</strong>
                </div>
              {/each}
            </div>
          </div>
        </div>

        <div class="confirmed-actions">
          <button type="button" class="btn-primary-action" onclick={() => window.print()}>
            <Receipt size={16} />
            <span>Imprimir Comprobante de Apartado</span>
          </button>
          <button type="button" class="btn-secondary-action" onclick={resetFlow}>
            <span>Apartar Nuevos Productos</span>
          </button>
        </div>
      </div>
    </main>
  {:else}
    <!-- Flujo Principal: Catálogo + Resumen de Apartado -->
    <main class="pickup-container main-grid">
      <!-- Columna Izquierda: Catálogo de Selección -->
      <section class="catalog-column">
        <!-- Search & Filter Bar -->
        {#if on('buscador')}
        <div class="catalog-filters-card">
          <div class="search-input-box">
            <Search size={18} />
            <input
              type="text"
              bind:value={searchQuery}
              placeholder="Buscar producto por nombre o SKU..."
            />
          </div>

          <div class="category-chips">
            {#each categories as cat}
              <button
                type="button"
                class="chip-btn"
                class:active={selectedCategory === cat.id}
                onclick={() => (selectedCategory = cat.id)}
              >
                {cat.label}
              </button>
            {/each}
          </div>
        </div>
        {/if}

        <!-- Product Cards Grid -->
        <div class="products-grid">
          {#each filteredProducts as product}
            {@const inCart = cart.find(c => c.item.id === product.id)}
            <div class="product-card">
              <div class="card-img-wrap">
                <img src={product.image} alt={product.name} loading="lazy" />
                <span class="badge-category">{product.category}</span>
                <span class="badge-stock">Disponibles: {product.stock}</span>
              </div>

              <div class="card-info">
                <span class="sku-tag">SKU: {product.sku}</span>
                <h3 class="product-name">{product.name}</h3>
                <p class="product-desc">{product.description}</p>
              </div>

              <div class="card-bottom">
                <div class="price-wrap">
                  <span class="label-price">Precio:</span>
                  <strong class="val-price">${product.price.toFixed(2)}</strong>
                </div>

                {#if inCart}
                  <div class="qty-pill">
                    <button type="button" onclick={() => updateQty(product.id, -1)} aria-label="Disminuir"><Minus size={14} /></button>
                    <span>{inCart.qty} en carrito</span>
                    <button type="button" onclick={() => updateQty(product.id, 1)} aria-label="Aumentar" disabled={inCart.qty >= product.stock}><Plus size={14} /></button>
                  </div>
                {:else}
                  <button
                    type="button"
                    class="btn-add-apartado"
                    onclick={() => addToCart(product)}
                  >
                    <Plus size={16} />
                    <span>Apartar</span>
                  </button>
                {/if}
              </div>
            </div>
          {/each}
        </div>
      </section>

      <!-- Columna Derecha: Configuración de Entrega y Datos del Cliente -->
      <aside class="checkout-column">
        <div class="checkout-card">
          <div class="checkout-header">
            <h2>Resumen de tu Apartado</h2>
            <span class="counter-badge">{totalItemsCount} productos</span>
          </div>

          <!-- Items list in Drawer -->
          <div class="cart-items-box">
            {#if cart.length === 0}
              <div class="empty-cart">
                <ShoppingBag size={32} />
                <p>No tienes productos en tu apartado.</p>
                <span>Selecciona artículos del catálogo para apartarlos.</span>
              </div>
            {:else}
              <div class="cart-list">
                {#each cart as c}
                  <div class="cart-row">
                    <div class="cart-row-info">
                      <strong>{c.item.name}</strong>
                      <span>${c.item.price.toFixed(2)} x {c.qty} = <strong>${(c.item.price * c.qty).toFixed(2)}</strong></span>
                    </div>
                    <div class="cart-row-controls">
                      <button type="button" class="btn-micro" onclick={() => updateQty(c.item.id, -1)} aria-label="Disminuir"><Minus size={12} /></button>
                      <span class="qty-num">{c.qty}</span>
                      <button type="button" class="btn-micro" onclick={() => updateQty(c.item.id, 1)} aria-label="Aumentar" disabled={c.qty >= c.item.stock}><Plus size={12} /></button>
                      <button type="button" class="btn-micro-del" onclick={() => removeItem(c.item.id)} aria-label="Eliminar"><Trash2 size={13} /></button>
                    </div>
                  </div>
                {/each}
              </div>
            {/if}
          </div>

          <!-- Selección de Sucursal de Retiro -->
          {#if on('sucursal')}
          <div class="form-section">
            <label class="section-label" for="branch-select">
              <Store size={15} />
              <span>1. Sucursal de Retiro:</span>
            </label>
            <div class="branch-options">
              {#each branches as b}
                <label class="branch-radio-label" class:selected={selectedBranchId === b.id}>
                  <input
                    type="radio"
                    name="branch"
                    value={b.id}
                    bind:group={selectedBranchId}
                  />
                  <div class="branch-info-text">
                    <strong>{b.name}</strong>
                    <span>{b.address} • <em>{b.readyEstimate}</em></span>
                  </div>
                </label>
              {/each}
            </div>
          </div>
          {/if}

          <!-- Tiempo de Apartado / Vigencia -->
          {#if on('vigencia')}
          <div class="form-section">
            <label class="section-label" for="hold-time">
              <Timer size={15} />
              <span>2. Vigencia de Reserva de Stock:</span>
            </label>
            <div class="hold-time-grid">
              <button
                type="button"
                class="time-chip"
                class:active={selectedHoldTime === '2h'}
                onclick={() => (selectedHoldTime = '2h')}
              >
                <strong>2 Horas</strong>
                <span>Retiro express hoy</span>
              </button>
              <button
                type="button"
                class="time-chip"
                class:active={selectedHoldTime === '4h'}
                onclick={() => (selectedHoldTime = '4h')}
              >
                <strong>4 Horas</strong>
                <span>Más recomendado</span>
              </button>
              <button
                type="button"
                class="time-chip"
                class:active={selectedHoldTime === '24h'}
                onclick={() => (selectedHoldTime = '24h')}
              >
                <strong>24 Horas</strong>
                <span>Paso mañana</span>
              </button>
            </div>
          </div>
          {/if}

          <!-- Datos de Contacto del Cliente -->
          <div class="form-section">
            <label class="section-label" for="client-name">
              <User size={15} />
              <span>3. Datos para el Registro en Caja:</span>
            </label>
            <div class="inputs-grid">
              <div class="input-field">
                <label for="client-name">Nombre Completo *</label>
                <input
                  id="client-name"
                  type="text"
                  bind:value={clientName}
                  placeholder="Ej. Roberto Sánchez"
                  required
                />
              </div>

              <div class="input-field">
                <label for="client-phone">Teléfono / WhatsApp *</label>
                <input
                  id="client-phone"
                  type="tel"
                  bind:value={clientPhone}
                  placeholder="Ej. 55 1234 5678"
                  required
                />
              </div>

              <div class="input-field">
                <label for="client-email">Correo Electrónico (Para envío de folio)</label>
                <input
                  id="client-email"
                  type="email"
                  bind:value={clientEmail}
                  placeholder="ejemplo@correo.com"
                />
              </div>
            </div>
          </div>

          <!-- Total y Botón de Confirmación -->
          <div class="checkout-footer">
            <div class="total-row">
              <div class="total-text">
                <span>Total a Pagar en Tienda:</span>
                <p>Sin cargos por anticipado</p>
              </div>
              <strong class="total-val">${subtotal.toFixed(2)} MXN</strong>
            </div>

            <button
              type="button"
              class="btn-submit-order"
              disabled={cart.length === 0 || !clientName.trim() || !clientPhone.trim()}
              onclick={submitApartado}
            >
              <Lock size={16} />
              <span>Confirmar Apartado de Stock</span>
            </button>
            <p class="disclaimer-text">
              <ShieldCheck size={14} />
              El inventario se reserva de forma exclusiva. Si no acudes dentro del tiempo límite, las piezas volverán al anaquel general.
            </p>
          </div>
        </div>
      </aside>
    </main>
  {/if}
</div>

<style>
  .pickup-root {
    min-height: 100vh;
    background-color: var(--paper);
    color: var(--ink);
    font-family: var(--font);
    padding-bottom: 60px;
  }
  .brand-logo-img { width: 100%; height: 100%; object-fit: cover; border-radius: inherit; }

  .pickup-container {
    max-width: 1320px;
    margin: 0 auto;
    padding: 0 20px;
  }

  /* Header */
  .pickup-header {
    background: var(--surface);
    border-bottom: 3px solid var(--ink);
    padding: 16px 0;
    box-shadow: 0 4px 0px rgba(15, 23, 42, 0.05);
  }

  .header-inner {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 20px;
    flex-wrap: wrap;
  }

  .header-left {
    display: flex;
    align-items: center;
    gap: 18px;
  }

  .btn-back {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 2px solid var(--ink);
    padding: 8px 14px;
    font-size: 0.85rem;
    font-weight: 700;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
    transition: all 0.15s ease;
  }

  .btn-back:hover {
    background: var(--line);
    transform: translate(-1px, -1px);
    box-shadow: 3px 3px 0px var(--ink);
  }

  .tenant-branding {
    display: flex;
    align-items: center;
    gap: 12px;
  }

  .brand-badge {
    width: 42px;
    height: 42px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: var(--radius);
    box-shadow: var(--shadow-offset) var(--shadow-offset) 0px var(--ink);
    display: flex;
    align-items: center;
    justify-content: center;
    flex: none;
    overflow: hidden;
  }

  .badge-title-row {
    display: flex;
    align-items: center;
    gap: 10px;
  }

  .store-title {
    font-size: 1.25rem;
    font-weight: 800;
    margin: 0;
    letter-spacing: -0.02em;
  }

  .pickup-pill {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    background: #fef3c7;
    color: #92400e;
    border: 1.5px solid var(--accent);
    padding: 2px 8px;
    font-size: 0.7rem;
    font-weight: 800;
    border-radius: 4px;
  }

  .store-subtitle {
    margin: 3px 0 0 0;
    font-size: 0.82rem;
    color: var(--muted);
  }

  .cart-summary-badge {
    display: flex;
    align-items: center;
    gap: 8px;
    background: var(--ink);
    color: var(--paper);
    padding: 8px 16px;
    font-size: 0.85rem;
    font-weight: 700;
    border: 2px solid var(--ink);
    box-shadow: 3px 3px 0px var(--accent);
  }

  /* Main Grid */
  .main-grid {
    display: grid;
    grid-template-columns: 1fr 440px;
    gap: 28px;
    margin-top: 28px;
    align-items: start;
  }

  @media (max-width: 1024px) {
    .main-grid {
      grid-template-columns: 1fr;
    }
  }

  /* Catalog Column */
  .catalog-filters-card {
    background: var(--surface);
    border: 3px solid var(--ink);
    box-shadow: 4px 4px 0px var(--ink);
    padding: 16px;
    margin-bottom: 20px;
    display: flex;
    flex-direction: column;
    gap: 12px;
  }

  .search-input-box {
    display: flex;
    align-items: center;
    gap: 10px;
    background: var(--paper);
    border: 2px solid var(--ink);
    padding: 10px 14px;
  }

  .search-input-box input {
    width: 100%;
    border: none;
    background: transparent;
    font-size: 0.9rem;
    font-weight: 600;
    outline: none;
  }

  .category-chips {
    display: flex;
    gap: 8px;
    overflow-x: auto;
    padding-bottom: 4px;
  }

  .chip-btn {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 2px solid var(--ink);
    padding: 6px 12px;
    font-size: 0.78rem;
    font-weight: 700;
    cursor: pointer;
    white-space: nowrap;
    transition: all 0.15s ease;
  }

  .chip-btn.active {
    background: var(--ink);
    color: var(--paper);
    box-shadow: 2px 2px 0px var(--accent);
  }

  /* Products Grid */
  .products-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
    gap: 20px;
  }

  .product-card {
    background: var(--surface);
    border: 3px solid var(--ink);
    box-shadow: 4px 4px 0px var(--ink);
    display: flex;
    flex-direction: column;
    overflow: hidden;
  }

  .card-img-wrap {
    position: relative;
    height: 160px;
    background: var(--line);
    border-bottom: 2px solid var(--ink);
  }

  .card-img-wrap img {
    width: 100%;
    height: 100%;
    object-fit: cover;
  }

  .badge-category {
    position: absolute;
    top: 8px;
    left: 8px;
    background: var(--ink);
    color: var(--paper);
    font-size: 0.65rem;
    font-weight: 800;
    padding: 3px 6px;
    text-transform: uppercase;
  }

  .badge-stock {
    position: absolute;
    bottom: 8px;
    right: 8px;
    background: var(--surface);
    border: 1px solid var(--ink);
    font-size: 0.68rem;
    font-weight: 800;
    padding: 2px 6px;
    box-shadow: 1.5px 1.5px 0px var(--ink);
  }

  .card-info {
    padding: 14px;
    flex: 1;
    display: flex;
    flex-direction: column;
    gap: 6px;
  }

  .sku-tag {
    font-size: 0.7rem;
    font-family: monospace;
    color: var(--muted);
    font-weight: 700;
  }

  .product-name {
    margin: 0;
    font-size: 0.95rem;
    font-weight: 800;
    line-height: 1.35;
  }

  .product-desc {
    margin: 0;
    font-size: 0.78rem;
    color: var(--muted);
    line-height: 1.4;
    display: -webkit-box;
    -webkit-line-clamp: 2;
    line-clamp: 2;
    -webkit-box-orient: vertical;
    overflow: hidden;
  }

  .card-bottom {
    padding: 12px 14px;
    background: var(--paper);
    border-top: 2px solid var(--ink);
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 10px;
  }

  .price-wrap {
    display: flex;
    flex-direction: column;
  }

  .label-price {
    font-size: 0.65rem;
    font-weight: 700;
    color: var(--muted);
  }

  .val-price {
    font-size: 1.1rem;
    font-weight: 900;
    font-family: monospace;
  }

  .btn-add-apartado {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    background: var(--accent);
    color: var(--ink);
    border: 2px solid var(--ink);
    padding: 7px 12px;
    font-size: 0.8rem;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
    transition: all 0.15s ease;
  }

  .btn-add-apartado:hover {
    transform: translate(-1px, -1px);
    box-shadow: 3px 3px 0px var(--ink);
  }

  .qty-pill {
    display: flex;
    align-items: center;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    font-size: 0.75rem;
    font-weight: 700;
  }

  .qty-pill button {
    background: transparent;
    border: none;
    color: var(--paper);
    padding: 6px 8px;
    cursor: pointer;
    display: flex;
    align-items: center;
  }

  .qty-pill span {
    padding: 0 6px;
    font-size: 0.72rem;
  }

  /* Checkout Column */
  .checkout-card {
    background: var(--surface);
    border: 3px solid var(--ink);
    box-shadow: 5px 5px 0px var(--ink);
    padding: 20px;
    display: flex;
    flex-direction: column;
    gap: 20px;
  }

  .checkout-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    border-bottom: 2px solid var(--ink);
    padding-bottom: 12px;
  }

  .checkout-header h2 {
    margin: 0;
    font-size: 1.15rem;
    font-weight: 800;
  }

  .counter-badge {
    background: var(--ink);
    color: var(--paper);
    font-size: 0.75rem;
    font-weight: 800;
    padding: 3px 8px;
  }

  /* Cart List in Drawer */
  .cart-items-box {
    background: var(--paper);
    border: 2px solid var(--line);
    padding: 12px;
    max-height: 200px;
    overflow-y: auto;
  }

  .empty-cart {
    text-align: center;
    padding: 20px 0;
    color: var(--muted);
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 6px;
  }

  .empty-cart p {
    margin: 0;
    font-weight: 700;
    font-size: 0.85rem;
    color: var(--ink);
  }

  .empty-cart span {
    font-size: 0.75rem;
  }

  .cart-list {
    display: flex;
    flex-direction: column;
    gap: 8px;
  }

  .cart-row {
    display: flex;
    justify-content: space-between;
    align-items: center;
    background: var(--surface);
    border: 1px solid var(--line);
    padding: 8px 10px;
    font-size: 0.8rem;
  }

  .cart-row-info {
    display: flex;
    flex-direction: column;
    gap: 2px;
  }

  .cart-row-controls {
    display: flex;
    align-items: center;
    gap: 4px;
  }

  .btn-micro {
    background: var(--line);
    border: 1px solid var(--ink);
    width: 22px;
    height: 22px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
  }

  .qty-num {
    font-weight: 800;
    font-family: monospace;
    padding: 0 4px;
  }

  .btn-micro-del {
    background: #fee2e2;
    border: 1px solid #ef4444;
    color: #b91c1c;
    width: 22px;
    height: 22px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    margin-left: 4px;
  }

  /* Form Section */
  .form-section {
    display: flex;
    flex-direction: column;
    gap: 8px;
  }

  .section-label {
    display: flex;
    align-items: center;
    gap: 6px;
    font-size: 0.82rem;
    font-weight: 800;
    color: var(--ink);
    text-transform: uppercase;
  }

  .branch-options {
    display: flex;
    flex-direction: column;
    gap: 8px;
  }

  .branch-radio-label {
    display: flex;
    align-items: flex-start;
    gap: 10px;
    background: var(--paper);
    border: 2px solid var(--line);
    padding: 10px;
    cursor: pointer;
    transition: all 0.15s ease;
  }

  .branch-radio-label.selected {
    background: #fefce8;
    border-color: #ca8a04;
    box-shadow: 2px 2px 0px #ca8a04;
  }

  .branch-info-text {
    display: flex;
    flex-direction: column;
    font-size: 0.78rem;
  }

  .branch-info-text span {
    color: var(--muted);
    margin-top: 2px;
  }

  .hold-time-grid {
    display: grid;
    grid-template-columns: repeat(3, 1fr);
    gap: 8px;
  }

  .time-chip {
    background: var(--paper);
    border: 2px solid var(--line);
    padding: 8px 6px;
    display: flex;
    flex-direction: column;
    align-items: center;
    text-align: center;
    cursor: pointer;
    transition: all 0.15s ease;
  }

  .time-chip.active {
    background: var(--ink);
    color: var(--paper);
    border-color: var(--ink);
    box-shadow: 2px 2px 0px var(--accent);
  }

  .time-chip strong {
    font-size: 0.85rem;
  }

  .time-chip span {
    font-size: 0.65rem;
    opacity: 0.8;
  }

  .inputs-grid {
    display: flex;
    flex-direction: column;
    gap: 10px;
  }

  .input-field {
    display: flex;
    flex-direction: column;
    gap: 4px;
  }

  .input-field label {
    font-size: 0.75rem;
    font-weight: 700;
    color: var(--muted);
  }

  .input-field input {
    background: var(--paper);
    border: 2px solid var(--ink);
    padding: 9px 12px;
    font-size: 0.85rem;
    font-weight: 600;
    outline: none;
  }

  .input-field input:focus {
    background: var(--surface);
    border-color: #3b82f6;
  }

  /* Checkout Footer */
  .checkout-footer {
    border-top: 2px solid var(--ink);
    padding-top: 16px;
    display: flex;
    flex-direction: column;
    gap: 12px;
  }

  .total-row {
    display: flex;
    justify-content: space-between;
    align-items: center;
  }

  .total-text span {
    font-size: 0.75rem;
    font-weight: 700;
    color: var(--muted);
  }

  .total-text p {
    margin: 0;
    font-size: 0.7rem;
    color: #16a34a;
    font-weight: 700;
  }

  .total-val {
    font-size: 1.35rem;
    font-weight: 900;
    font-family: monospace;
  }

  .btn-submit-order {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    padding: 14px;
    font-size: 0.95rem;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 3px 3px 0px var(--accent);
    transition: all 0.15s ease;
  }

  .btn-submit-order:hover:not(:disabled) {
    background: var(--ink);
    transform: translate(-1px, -1px);
    box-shadow: 4px 4px 0px var(--accent);
  }

  .btn-submit-order:disabled {
    opacity: 0.5;
    cursor: not-allowed;
    box-shadow: none;
  }

  .disclaimer-text {
    margin: 0;
    font-size: 0.72rem;
    color: var(--muted);
    line-height: 1.4;
    display: flex;
    gap: 6px;
  }

  /* Confirmed Voucher View */
  .confirmed-view {
    margin-top: 30px;
    max-width: 860px;
  }

  .confirmed-card {
    background: var(--surface);
    border: 4px solid var(--ink);
    box-shadow: 8px 8px 0px var(--ink);
    padding: 32px;
    display: flex;
    flex-direction: column;
    gap: 24px;
  }

  .confirmed-header {
    display: flex;
    align-items: center;
    gap: 20px;
    border-bottom: 2px solid var(--ink);
    padding-bottom: 20px;
  }

  .success-icon-box {
    width: 60px;
    height: 60px;
    background: #dcfce7;
    color: #166534;
    border: 3px solid #16a34a;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
  }

  .confirmed-badge {
    background: #dcfce7;
    color: #166534;
    border: 1px solid #16a34a;
    font-size: 0.7rem;
    font-weight: 800;
    padding: 3px 8px;
    letter-spacing: 0.04em;
  }

  .confirmed-title-group h2 {
    margin: 6px 0 4px 0;
    font-size: 1.4rem;
    font-weight: 800;
  }

  .confirmed-title-group p {
    margin: 0;
    font-size: 0.85rem;
    color: var(--muted);
  }

  /* Voucher Box */
  .voucher-box {
    background: var(--paper);
    border: 2px dashed var(--ink);
    padding: 24px;
    display: flex;
    flex-direction: column;
    gap: 20px;
  }

  .voucher-top {
    display: flex;
    justify-content: space-between;
    align-items: center;
    border-bottom: 2px solid var(--line);
    padding-bottom: 16px;
  }

  .voucher-label {
    font-size: 0.8rem;
    font-weight: 800;
    color: var(--muted);
  }

  .voucher-folio {
    display: block;
    font-size: 2rem;
    font-family: monospace;
    font-weight: 900;
    color: var(--ink);
    letter-spacing: 0.05em;
  }

  .qr-placeholder {
    background: var(--surface);
    border: 2px solid var(--ink);
    padding: 10px;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 4px;
    font-size: 0.65rem;
    font-weight: 700;
  }

  .voucher-meta-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
    gap: 16px;
  }

  .meta-block {
    background: var(--surface);
    border: 1.5px solid var(--line);
    padding: 12px;
    display: flex;
    flex-direction: column;
    gap: 4px;
  }

  .block-title {
    display: flex;
    align-items: center;
    gap: 5px;
    font-size: 0.72rem;
    font-weight: 800;
    color: var(--muted);
    text-transform: uppercase;
  }

  .meta-block strong {
    font-size: 0.9rem;
    color: var(--ink);
  }

  .meta-block p {
    margin: 0;
    font-size: 0.75rem;
    color: var(--muted);
  }

  .time-highlight {
    color: var(--accent) !important;
  }

  .total-highlight {
    color: #166534 !important;
    font-family: monospace;
    font-size: 1.1rem !important;
  }

  .voucher-items h3 {
    margin: 0 0 10px 0;
    font-size: 0.9rem;
    font-weight: 800;
    text-transform: uppercase;
    color: var(--muted);
  }

  .items-table {
    display: flex;
    flex-direction: column;
    gap: 6px;
  }

  .voucher-item-row {
    background: var(--surface);
    border: 1px solid var(--line);
    padding: 8px 12px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    font-size: 0.82rem;
  }

  .item-info {
    display: flex;
    flex-direction: column;
  }

  .item-info span {
    font-size: 0.72rem;
    color: var(--muted);
  }

  .item-subtotal {
    font-family: monospace;
    font-weight: 800;
  }

  .confirmed-actions {
    display: flex;
    gap: 14px;
    flex-wrap: wrap;
  }

  .btn-primary-action {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    padding: 12px 20px;
    font-weight: 700;
    font-size: 0.88rem;
    cursor: pointer;
    box-shadow: 3px 3px 0px var(--accent);
  }

  .btn-secondary-action {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 2px solid var(--ink);
    padding: 12px 20px;
    font-weight: 700;
    font-size: 0.88rem;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }

  @media (max-width: 1024px) {
    .main-grid {
      grid-template-columns: 1fr;
    }
    .checkout-card {
      position: static;
      top: auto;
    }
  }

  @media (max-width: 768px) {
    .header-inner {
      flex-direction: column;
      align-items: stretch;
      gap: 12px;
    }
    .cart-summary-badge {
      width: 100%;
      justify-content: center;
    }
    .products-grid {
      grid-template-columns: repeat(auto-fill, minmax(240px, 1fr));
      gap: 16px;
    }
  }

  @media (max-width: 640px) {
    .header-left {
      flex-direction: column;
      align-items: flex-start;
      gap: 10px;
    }
    .btn-back {
      width: 100%;
      justify-content: center;
    }
    .tenant-branding {
      width: 100%;
    }
    .products-grid {
      grid-template-columns: 1fr;
    }
    .category-chips {
      overflow-x: auto;
      flex-wrap: nowrap;
      -webkit-overflow-scrolling: touch;
      padding-bottom: 6px;
    }
    .chip-btn {
      flex-shrink: 0;
    }
    .confirmed-card {
      padding: 20px 14px;
    }
    .confirmed-actions {
      flex-direction: column;
    }
    .btn-primary-action, .btn-secondary-action {
      width: 100%;
      justify-content: center;
    }
  }
</style>
