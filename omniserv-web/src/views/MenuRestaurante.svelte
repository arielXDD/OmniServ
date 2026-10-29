<script lang="ts">
  import {
    Utensils,
    QrCode,
    Plus,
    Minus,
    ShoppingBag,
    Trash2,
    CheckCircle2,
    Flame,
    Clock,
    Sparkles,
    ArrowLeft,
    Bell,
    ChefHat,
    DollarSign,
    X,
    Info,
    Send,
    Eye
  } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  interface Props {
    onBack?: () => void;
  }

  let { onBack }: Props = $props();

  // --- Personalización de plantilla ---
  const featureCatalog = [
    { id: 'categorias', label: 'Barra de categorías' },
    { id: 'mesero', label: 'Botón "Llamar al mesero"' },
    { id: 'detalle', label: 'Ficha detallada del platillo' },
  ];
  const storageKey = 'omniserv.plantilla.menu-restaurante';
  const defaultLook: Look = {
    font: 'sans', palette: 'graphite', ink: '#1c1917', paper: '#fafaf9', accent: '#ea580c',
    radius: 6, mode: 'tablero', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'suave',
    businessName: 'Bistró & Grill Omni',
    tagline: 'Menú Digital Visual & Pedidos Directos a Cocina',
    logo: '', cover: '',
    features: { categorias: true, mesero: true, detalle: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  interface MenuItem {
    id: string;
    name: string;
    category: 'entradas' | 'principales' | 'bebidas' | 'postres';
    price: number;
    description: string;
    imageUrl: string;
    prepTime: string;
    spicy?: boolean;
    popular?: boolean;
    calories?: string;
    ingredients?: string[];
  }

  const menuItems: MenuItem[] = [
    {
      id: 'm-1',
      name: 'Hamburguesa Doble Smash',
      category: 'principales',
      price: 195,
      description: 'Doble carne angus (200g), queso cheddar fundido, tocino crujiente, cebolla caramelizada y salsa secreta en pan brioche artesanal tostado con mantequilla.',
      imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=800&q=80',
      prepTime: '15-20 min',
      popular: true,
      calories: '780 kcal',
      ingredients: ['Carne Angus 200g', 'Queso Cheddar Real', 'Tocino Ahumado', 'Cebolla Caramelizada', 'Pan Brioche']
    },
    {
      id: 'm-2',
      name: 'Tacos de Rib Eye con Costra',
      category: 'principales',
      price: 240,
      description: '3 piezas de Rib eye a la parrilla sobre tortilla de maíz recién hecha, costra de queso manchego, aguacate fresco y cebollitas asadas.',
      imageUrl: 'https://images.unsplash.com/photo-1565299585323-38d6b0865b47?auto=format&fit=crop&w=800&q=80',
      prepTime: '12-15 min',
      popular: true,
      spicy: true,
      calories: '650 kcal',
      ingredients: ['Rib Eye Calidad Prime', 'Costra Manchego', 'Tortilla Maíz Nixtamal', 'Aguacate Hass']
    },
    {
      id: 'm-3',
      name: 'Papas Trufadas al Parmesano',
      category: 'entradas',
      price: 135,
      description: 'Papas corte rústico crujientes bañadas en aceite de trufa blanca de alba, láminas de queso parmesano reggiano y perejil fresco picado.',
      imageUrl: 'https://images.unsplash.com/photo-1573080496219-bb080dd4f877?auto=format&fit=crop&w=800&q=80',
      prepTime: '10 min',
      popular: true,
      calories: '420 kcal',
      ingredients: ['Papas Russet', 'Aceite Trufa Blanca', 'Parmesano Reggiano 24 meses', 'Sal de Mar']
    },
    {
      id: 'm-4',
      name: 'Alitas Mango Habanero Glazed',
      category: 'entradas',
      price: 165,
      description: '8 piezas crujientes bañadas en reducción artesanal de mango ataulfo y chile habanero tatemado al carbón con dip blue cheese casero.',
      imageUrl: 'https://images.unsplash.com/photo-1567620832903-9fc6debc209f?auto=format&fit=crop&w=800&q=80',
      prepTime: '15 min',
      spicy: true,
      calories: '540 kcal',
      ingredients: ['Alitas de Pollo', 'Mango Fresco', 'Habanero Tatemado', 'Aderezo Blue Cheese']
    },
    {
      id: 'm-5',
      name: 'Limonada Frutos Rojos & Menta',
      category: 'bebidas',
      price: 65,
      description: 'Bebida refrescante elaborada con infusión natural de fresas silvestres, zarzamoras, menta fresca del huerto y limón eureka.',
      imageUrl: 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?auto=format&fit=crop&w=800&q=80',
      prepTime: '5 min',
      calories: '110 kcal',
      ingredients: ['Fresas & Zarzamoras', 'Limón Eureka', 'Menta Fresca', 'Agua Mineral de Manantial']
    },
    {
      id: 'm-6',
      name: 'Cerveza Artesanal IPA Local',
      category: 'bebidas',
      price: 95,
      description: 'Cerveza estilo India Pale Ale elaborada en barril local, con intenso perfil cítrico, notas florales y cuerpo equilibrado (6.2% Alc. Vol).',
      imageUrl: 'https://images.unsplash.com/photo-1608270586620-248524c67de9?auto=format&fit=crop&w=800&q=80',
      prepTime: '3 min',
      calories: '180 kcal',
      ingredients: ['Lúpulos Citra & Mosaic', 'Malta de Cebada', 'Agua Filtrada']
    },
    {
      id: 'm-7',
      name: 'Skillet Cookie con Helado Vainilla',
      category: 'postres',
      price: 120,
      description: 'Galleta con chispas de chocolate belga recién horneada al sartén de hierro fundido, coronada con helado de vainilla de Papantla y caramelo salado.',
      imageUrl: 'https://images.unsplash.com/photo-1587314168485-3236d6710814?auto=format&fit=crop&w=800&q=80',
      prepTime: '12 min',
      popular: true,
      calories: '510 kcal',
      ingredients: ['Chocolate Belga 54%', 'Vainilla Natural de Papantla', 'Caramelo a la Sal']
    }
  ];

  interface CartItem {
    item: MenuItem;
    qty: number;
    notes: string;
  }

  let activeCategory = $state<string>('todos');
  let selectedTable = $state('Mesa 04');
  let dinerName = $state('');
  let orderDrawerOpen = $state(false);
  let orderPlaced = $state(false);
  let orderFolio = $state('');
  let waiterCalled = $state(false);
  let customNotes = $state('');

  // Modal de detalle del platillo (click/touch)
  let selectedModalItem = $state<MenuItem | null>(null);
  let modalQty = $state(1);
  let modalNotes = $state('');

  let cart = $state<CartItem[]>([]);

  const filteredMenu = $derived(
    activeCategory === 'todos'
      ? menuItems
      : menuItems.filter(m => m.category === activeCategory)
  );

  const cartTotal = $derived(
    cart.reduce((sum, c) => sum + c.item.price * c.qty, 0)
  );

  const cartCount = $derived(
    cart.reduce((sum, c) => sum + c.qty, 0)
  );

  function openDetailModal(item: MenuItem) {
    selectedModalItem = item;
    modalQty = 1;
    modalNotes = '';
  }

  function addModalItemToCart() {
    if (!selectedModalItem) return;
    const existing = cart.find(c => c.item.id === selectedModalItem!.id);
    if (existing) {
      existing.qty += modalQty;
      if (modalNotes.trim()) {
        existing.notes = existing.notes ? `${existing.notes} | ${modalNotes.trim()}` : modalNotes.trim();
      }
    } else {
      cart = [...cart, { item: selectedModalItem, qty: modalQty, notes: modalNotes.trim() }];
    }
    selectedModalItem = null;
  }

  function addToCartDirect(item: MenuItem, e: MouseEvent) {
    e.stopPropagation();
    const existing = cart.find(c => c.item.id === item.id);
    if (existing) {
      existing.qty += 1;
    } else {
      cart = [...cart, { item, qty: 1, notes: '' }];
    }
  }

  function updateQty(id: string, delta: number) {
    cart = cart
      .map(c => c.item.id === id ? { ...c, qty: c.qty + delta } : c)
      .filter(c => c.qty > 0);
  }

  function removeItem(id: string) {
    cart = cart.filter(c => c.item.id !== id);
  }

  function callWaiter() {
    waiterCalled = true;
    setTimeout(() => {
      waiterCalled = false;
    }, 6000);
  }

  function handleSendOrder(e: Event) {
    e.preventDefault();
    if (cart.length === 0) return;
    orderFolio = 'COCINA-' + Math.floor(100 + Math.random() * 900);
    orderPlaced = true;
    orderDrawerOpen = false;
  }

  function resetNewOrder() {
    orderPlaced = false;
    cart = [];
    customNotes = '';
  }
</script>

<div class="menu-layout" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar menú digital" />
  <!-- Top Bar -->
  <header class="menu-header">
    <div class="header-inner">
      <div class="header-left">
        {#if onBack}
          <button type="button" class="btn-back" onclick={onBack}>
            <ArrowLeft size={16} />
            <span>Volver</span>
          </button>
        {/if}
        <div class="rest-brand">
          <div class="rest-logo">
            {#if look.logo}<img src={look.logo} alt="Logo" class="brand-logo-img" />{:else}<Utensils size={20} />{/if}
          </div>
          <div>
            <div class="rest-title-row">
              <span class="rest-name">{look.businessName || 'Bistró & Grill Omni'}</span>
              <span class="badge-starter">PLAN STARTER / QR</span>
            </div>
            <p class="rest-sub">{look.tagline}</p>
          </div>
        </div>
      </div>

      <div class="header-right">
        <!-- Table Selector / Indicator -->
        <div class="table-badge">
          <QrCode size={16} />
          <span>{selectedTable}</span>
        </div>

        <!-- Call Waiter Button -->
        {#if on('mesero')}
        <button
          type="button"
          class="btn-call-waiter"
          class:called={waiterCalled}
          onclick={callWaiter}
        >
          <Bell size={16} />
          <span>{waiterCalled ? 'Mesero Notificado' : 'Llamar al Mesero'}</span>
        </button>
        {/if}

        <!-- View Order / Cart Button -->
        <button
          type="button"
          class="btn-cart"
          onclick={() => (orderDrawerOpen = true)}
        >
          <ShoppingBag size={18} />
          <span>Mi Orden</span>
          {#if cartCount > 0}
            <span class="cart-pill">{cartCount}</span>
          {/if}
        </button>
      </div>
    </div>
  </header>

  {#if waiterCalled}
    <div class="waiter-alert">
      Hemos avisado al personal de sala que solicitas atención en <strong>{selectedTable}</strong>.
    </div>
  {/if}

  <!-- Order Confirmed View -->
  {#if orderPlaced}
    <div class="order-success-screen">
      <div class="success-card">
        <div class="chef-icon">
          <ChefHat size={48} color="var(--ink)" />
        </div>
        <span class="badge-cooking">ORDEN ENVIADA A COCINA</span>
        <h2>Ticket #{orderFolio}</h2>
        <p class="table-info">{selectedTable} {dinerName ? `· Para: ${dinerName}` : ''}</p>
        <p class="cook-desc">Tus platillos ya se están preparando al momento con ingredientes frescos.</p>

        <div class="ticket-receipt">
          <div class="ticket-header">
            <span>RESUMEN DEL PEDIDO</span>
            <span>PRECIO</span>
          </div>
          <div class="ticket-items">
            {#each cart as item}
              <div class="t-item">
                <span class="t-qty">{item.qty}x</span>
                <span class="t-name">{item.item.name}</span>
                <span class="t-price">${item.item.price * item.qty}</span>
              </div>
            {/each}
          </div>
          <div class="ticket-total-row">
            <span>Total a Pagar en Mesa:</span>
            <span class="t-grand-total">${cartTotal} MXN</span>
          </div>
        </div>

        <div class="success-actions">
          <button type="button" class="btn-primary" onclick={resetNewOrder}>
            Pedir algo más
          </button>
          {#if onBack}
            <button type="button" class="btn-outline" onclick={onBack}>
              Volver a la Galería de Plantillas
            </button>
          {/if}
        </div>
      </div>
    </div>
  {:else}
    <!-- Categories Navigation -->
    {#if on('categorias')}
    <nav class="categories-bar">
      <div class="categories-inner">
        <button
          type="button"
          class="cat-chip"
          class:active={activeCategory === 'todos'}
          onclick={() => (activeCategory = 'todos')}
        >
          Todos ({menuItems.length})
        </button>
        <button
          type="button"
          class="cat-chip"
          class:active={activeCategory === 'entradas'}
          onclick={() => (activeCategory = 'entradas')}
        >
          Entradas ({menuItems.filter(m => m.category === 'entradas').length})
        </button>
        <button
          type="button"
          class="cat-chip"
          class:active={activeCategory === 'principales'}
          onclick={() => (activeCategory = 'principales')}
        >
          Fuertes & Parrilla ({menuItems.filter(m => m.category === 'principales').length})
        </button>
        <button
          type="button"
          class="cat-chip"
          class:active={activeCategory === 'bebidas'}
          onclick={() => (activeCategory = 'bebidas')}
        >
          Bebidas & Cocteles ({menuItems.filter(m => m.category === 'bebidas').length})
        </button>
        <button
          type="button"
          class="cat-chip"
          class:active={activeCategory === 'postres'}
          onclick={() => (activeCategory = 'postres')}
        >
          Postres ({menuItems.filter(m => m.category === 'postres').length})
        </button>
      </div>
    </nav>
    {/if}

    <!-- Visual Menu Grid: Full-bleed Picture Cards -->
    <main class="menu-main">
      <div class="menu-grid">
        {#each filteredMenu as item}
          <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
          <div
            class="food-visual-card"
            role="button"
            tabindex="0"
            onclick={() => { if (on('detalle')) openDetailModal(item); }}
            onkeydown={(e) => { if (on('detalle') && (e.key === 'Enter' || e.key === ' ')) openDetailModal(item); }}
          >
            <!-- Background Full-bleed Food Image -->
            <div
              class="food-bg-img"
              style="background-image: url('{item.imageUrl}')"
            ></div>

            <!-- Top Transparent Header with Title & Badge -->
            <div class="card-top-glass">
              <span class="card-title-text">{item.name}</span>
              {#if item.popular}
                <span class="glass-badge pop">POPULAR</span>
              {:else if item.spicy}
                <span class="glass-badge spicy">PICANTE</span>
              {/if}
            </div>

            <!-- Bottom Floating Price & Quick Action -->
            <div class="card-bottom-overlay">
              <div class="price-chip">
                <span class="curr">$</span>
                <span class="val">{item.price}</span>
              </div>

              {#if on('detalle')}
              <div class="card-hint">
                <Eye size={13} />
                <span>Ver detalles</span>
              </div>
              {/if}

              <button
                type="button"
                class="btn-quick-add"
                title="Agregar directo a la comanda"
                onclick={(e) => addToCartDirect(item, e)}
              >
                <Plus size={18} />
              </button>
            </div>
          </div>
        {/each}
      </div>
    </main>
  {/if}

  <!-- Food Item Detail Modal (Open on Click / Touch) -->
  {#if on('detalle') && selectedModalItem}
    <div class="modal-overlay" role="presentation" onclick={() => (selectedModalItem = null)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="detail-modal" role="dialog" aria-modal="true" tabindex="-1" onclick={e => e.stopPropagation()}>
        <!-- Modal Top Image Banner -->
        <div
          class="modal-hero-img"
          style="background-image: url('{selectedModalItem.imageUrl}')"
        >
          <button type="button" class="btn-modal-close" onclick={() => (selectedModalItem = null)}>
            <X size={20} />
          </button>
          <div class="modal-img-badges">
            {#if selectedModalItem.popular}
              <span class="glass-badge pop">MÁS POPULAR</span>
            {/if}
            {#if selectedModalItem.spicy}
              <span class="glass-badge spicy">PICANTE</span>
            {/if}
          </div>
        </div>

        <!-- Modal Body Content -->
        <div class="modal-content">
          <div class="modal-head-row">
            <div>
              <h2 class="modal-food-title">{selectedModalItem.name}</h2>
              <div class="modal-meta-pills">
                <span class="meta-pill"><Clock size={12} /> {selectedModalItem.prepTime}</span>
                {#if selectedModalItem.calories}
                  <span class="meta-pill"><Flame size={12} /> {selectedModalItem.calories}</span>
                {/if}
              </div>
            </div>
            <div class="modal-price-box">
              <span class="m-price">${selectedModalItem.price}</span>
              <span class="m-curr">MXN</span>
            </div>
          </div>

          <p class="modal-food-desc">{selectedModalItem.description}</p>

          {#if selectedModalItem.ingredients && selectedModalItem.ingredients.length > 0}
            <div class="ingredients-box">
              <span class="box-title">Ingredientes principales:</span>
              <div class="ing-tags">
                {#each selectedModalItem.ingredients as ing}
                  <span class="ing-tag">{ing}</span>
                {/each}
              </div>
            </div>
          {/if}

          <!-- Special instructions input -->
          <div class="modal-field">
            <label for="modal-notes" class="input-label">Instrucciones especiales para cocina:</label>
            <input
              id="modal-notes"
              type="text"
              placeholder="Ej: sin cebolla, término medio, aderezo aparte..."
              bind:value={modalNotes}
              class="modal-text-input"
            />
          </div>

          <!-- Modal Action Bar -->
          <div class="modal-footer-bar">
            <div class="modal-qty-control">
              <button
                type="button"
                class="btn-m-qty"
                onclick={() => modalQty = Math.max(1, modalQty - 1)}
              >
                <Minus size={16} />
              </button>
              <span class="m-qty-val">{modalQty}</span>
              <button
                type="button"
                class="btn-m-qty"
                onclick={() => modalQty += 1}
              >
                <Plus size={16} />
              </button>
            </div>

            <button
              type="button"
              class="btn-add-to-order"
              onclick={addModalItemToCart}
            >
              <span>Agregar a mi orden</span>
              <span class="btn-total-sum">${selectedModalItem.price * modalQty} MXN</span>
            </button>
          </div>
        </div>
      </div>
    </div>
  {/if}

  <!-- Order Drawer Modal -->
  {#if orderDrawerOpen}
    <div class="drawer-overlay" role="presentation" onclick={() => (orderDrawerOpen = false)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="drawer-panel" role="dialog" aria-modal="true" tabindex="-1" onclick={e => e.stopPropagation()}>
        <div class="drawer-head">
          <div class="drawer-title-group">
            <ShoppingBag size={20} />
            <h3>Tu Comanda ({selectedTable})</h3>
          </div>
          <button type="button" class="btn-close" onclick={() => (orderDrawerOpen = false)}>
            <X size={20} />
          </button>
        </div>

        {#if cart.length === 0}
          <div class="empty-cart">
            <div class="empty-icon-box">
              <Utensils size={36} color="var(--muted)" />
            </div>
            <h4>Tu comanda está vacía</h4>
            <p>Selecciona platillos del menú para agregarlos a tu orden.</p>
          </div>
        {:else}
          <form class="drawer-body" onsubmit={handleSendOrder}>
            <div class="cart-items-list">
              {#each cart as cartItem}
                <div class="cart-line-card">
                  <div class="cart-line-top">
                    <img src={cartItem.item.imageUrl} alt={cartItem.item.name} class="line-thumb" />
                    <div class="line-name-group">
                      <span class="line-name">{cartItem.item.name}</span>
                      <span class="line-unit">${cartItem.item.price} c/u</span>
                      {#if cartItem.notes}
                        <span class="line-custom-notes">Nota: {cartItem.notes}</span>
                      {/if}
                    </div>
                    <span class="line-subtotal">${cartItem.item.price * cartItem.qty}</span>
                  </div>

                  <div class="cart-line-bottom">
                    <div class="qty-control">
                      <button
                        type="button"
                        class="btn-qty"
                        onclick={() => updateQty(cartItem.item.id, -1)}
                      >
                        <Minus size={14} />
                      </button>
                      <span class="qty-num">{cartItem.qty}</span>
                      <button
                        type="button"
                        class="btn-qty"
                        onclick={() => updateQty(cartItem.item.id, 1)}
                      >
                        <Plus size={14} />
                      </button>
                    </div>

                    <button
                      type="button"
                      class="btn-remove-line"
                      onclick={() => removeItem(cartItem.item.id)}
                    >
                      <Trash2 size={14} />
                    </button>
                  </div>
                </div>
              {/each}
            </div>

            <!-- Notes & Table config -->
            <div class="order-notes-section">
              <label for="diner-name" class="input-label">Nombre del comensal (opcional):</label>
              <input
                id="diner-name"
                type="text"
                placeholder="Ej. Carlos / Familia Pérez"
                bind:value={dinerName}
                class="text-input"
              />

              <label for="order-notes" class="input-label">Notas generales para cocina:</label>
              <textarea
                id="order-notes"
                rows="2"
                placeholder="Sin cubiertos plásticos, traer la cuenta junta, etc."
                bind:value={customNotes}
                class="textarea-input"
              ></textarea>
            </div>

            <!-- Drawer Footer Summary -->
            <div class="drawer-foot">
              <div class="total-row">
                <span class="total-label">Total de la orden:</span>
                <span class="total-amount">${cartTotal} MXN</span>
              </div>
              <p class="order-pay-note">Se paga al final de tu consumo con mesero o en caja.</p>

              <button type="submit" class="btn-send-kitchen">
                <Send size={16} />
                <span>Enviar Comanda a Cocina</span>
              </button>
            </div>
          </form>
        {/if}
      </div>
    </div>
  {/if}
</div>

<style>
  .menu-layout {
    min-height: 100vh;
    background: var(--paper);
    color: var(--ink);
    font-family: var(--font);
  }
  .brand-logo-img { width: 100%; height: 100%; object-fit: cover; border-radius: inherit; }

  /* Header */
  .menu-header {
    background: var(--surface);
    border-bottom: 2px solid var(--ink);
    padding: 14px 20px;
    position: sticky;
    top: 0;
    z-index: 30;
  }
  .header-inner {
    max-width: 1240px;
    margin: 0 auto;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 16px;
    flex-wrap: wrap;
  }
  .header-left {
    display: flex;
    align-items: center;
    gap: 14px;
  }
  .btn-back {
    padding: 8px 14px;
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 700;
    font-size: 13px;
    display: flex;
    align-items: center;
    gap: 6px;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }
  .btn-back:hover {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
  }

  .rest-brand {
    display: flex;
    align-items: center;
    gap: 12px;
  }
  .rest-logo {
    width: 42px;
    height: 42px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: var(--radius);
    display: flex;
    align-items: center;
    justify-content: center;
    box-shadow: var(--shadow-offset) var(--shadow-offset) 0px var(--ink);
    flex: none;
    overflow: hidden;
  }
  .rest-title-row {
    display: flex;
    align-items: center;
    gap: 8px;
  }
  .rest-name {
    font-size: 16px;
    font-weight: 900;
    letter-spacing: -0.3px;
  }
  .badge-starter {
    font-size: 9.5px;
    font-weight: 800;
    background: #ffedd5;
    color: #c2410c;
    border: 1.5px solid var(--ink);
    padding: 2px 6px;
    border-radius: 4px;
  }
  .rest-sub {
    font-size: 12px;
    color: var(--muted);
    margin: 2px 0 0;
  }

  .header-right {
    display: flex;
    align-items: center;
    gap: 10px;
    flex-wrap: wrap;
  }
  .table-badge {
    display: flex;
    align-items: center;
    gap: 6px;
    padding: 8px 12px;
    background: #e0f2fe;
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 800;
    font-size: 13px;
    color: #0369a1;
  }
  .btn-call-waiter {
    padding: 8px 14px;
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 700;
    font-size: 13px;
    display: flex;
    align-items: center;
    gap: 6px;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
    transition: all 0.15s ease;
  }
  .btn-call-waiter:hover {
    background: #fef08a;
  }
  .btn-call-waiter.called {
    background: #dcfce7;
    border-color: #16a34a;
    color: #166534;
  }

  .btn-cart {
    padding: 8px 16px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 800;
    font-size: 13.5px;
    display: flex;
    align-items: center;
    gap: 8px;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--muted);
  }
  .btn-cart:hover {
    background: var(--ink);
  }
  .cart-pill {
    background: #ef4444;
    color: #ffffff;
    font-size: 11px;
    font-weight: 900;
    padding: 1px 7px;
    border-radius: 12px;
  }

  .waiter-alert {
    background: #fef9c3;
    border-bottom: 2px solid var(--ink);
    padding: 10px 20px;
    font-size: 13px;
    text-align: center;
    font-weight: 700;
    color: #854d0e;
  }

  /* Categories Bar */
  .categories-bar {
    background: var(--surface);
    border-bottom: 2px solid var(--ink);
    padding: 12px 20px;
    overflow-x: auto;
  }
  .categories-inner {
    max-width: 1240px;
    margin: 0 auto;
    display: flex;
    gap: 8px;
  }
  .cat-chip {
    padding: 8px 16px;
    background: var(--paper);
    border: 2px solid var(--line);
    border-radius: 20px;
    font-weight: 800;
    font-size: 13px;
    cursor: pointer;
    white-space: nowrap;
    transition: all 0.15s ease;
  }
  .cat-chip:hover {
    border-color: var(--ink);
    background: var(--surface);
  }
  .cat-chip.active {
    background: var(--ink);
    color: var(--paper);
    border-color: var(--ink);
    box-shadow: 2px 2px 0px var(--muted);
  }

  /* Menu Main Grid */
  .menu-main {
    max-width: 1240px;
    margin: 28px auto;
    padding: 0 20px 60px;
  }
  .menu-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(320px, 1fr));
    gap: 24px;
  }

  /* Full-bleed Food Visual Card */
  .food-visual-card {
    position: relative;
    height: 340px;
    background: var(--ink);
    border: 2px solid var(--ink);
    border-radius: 6px;
    box-shadow: 4px 4px 0px var(--ink);
    overflow: hidden;
    cursor: pointer;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
    text-align: left;
    transition: transform 0.15s ease, box-shadow 0.15s ease;
  }
  .food-visual-card:hover {
    transform: translateY(-3px);
    box-shadow: 6px 6px 0px var(--ink);
  }

  .food-bg-img {
    position: absolute;
    inset: 0;
    background-size: cover;
    background-position: center;
    transition: transform 0.3s ease;
  }
  .food-visual-card:hover .food-bg-img {
    transform: scale(1.04);
  }

  /* Glass Top Header */
  .card-top-glass {
    position: relative;
    z-index: 2;
    background: rgba(15, 23, 42, 0.75);
    backdrop-filter: blur(8px);
    -webkit-backdrop-filter: blur(8px);
    border-bottom: 1.5px solid rgba(255, 255, 255, 0.2);
    padding: 12px 14px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 8px;
  }
  .card-title-text {
    font-size: 14.5px;
    font-weight: 900;
    color: #ffffff;
    letter-spacing: -0.2px;
    text-shadow: 0 1px 2px rgba(0,0,0,0.5);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }
  .glass-badge {
    font-size: 10px;
    font-weight: 900;
    padding: 2px 7px;
    border-radius: 4px;
    border: 1px solid rgba(255,255,255,0.4);
    letter-spacing: 0.04em;
    flex-shrink: 0;
  }
  .glass-badge.pop {
    background: #ef4444;
    color: #ffffff;
  }
  .glass-badge.spicy {
    background: #f97316;
    color: #ffffff;
  }

  /* Card Bottom Floating Bar */
  .card-bottom-overlay {
    position: relative;
    z-index: 2;
    background: linear-gradient(to top, rgba(15, 23, 42, 0.9) 0%, rgba(15, 23, 42, 0.5) 70%, transparent 100%);
    padding: 20px 14px 14px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 8px;
  }
  .price-chip {
    background: var(--surface);
    color: var(--ink);
    border: 1.5px solid var(--ink);
    border-radius: 4px;
    padding: 4px 10px;
    font-weight: 900;
    display: flex;
    align-items: baseline;
    gap: 2px;
    box-shadow: 2px 2px 0px var(--ink);
  }
  .price-chip .curr {
    font-size: 12px;
  }
  .price-chip .val {
    font-size: 16px;
    font-family: var(--font-mono, monospace);
  }

  .card-hint {
    display: flex;
    align-items: center;
    gap: 4px;
    font-size: 11.5px;
    color: color-mix(in srgb, var(--ink) 6%, var(--surface));
    font-weight: 700;
    background: rgba(0,0,0,0.4);
    padding: 4px 8px;
    border-radius: 12px;
    backdrop-filter: blur(4px);
  }

  .btn-quick-add {
    width: 36px;
    height: 36px;
    background: #fef08a;
    color: var(--ink);
    border: 2px solid var(--ink);
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
    transition: transform 0.15s ease;
  }
  .btn-quick-add:hover {
    transform: scale(1.1);
    background: #fde047;
  }

  /* Food Detail Modal */
  .modal-overlay {
    position: fixed;
    inset: 0;
    background: rgba(15, 23, 42, 0.65);
    backdrop-filter: blur(4px);
    z-index: 60;
    display: flex;
    align-items: center;
    justify-content: center;
    padding: 20px;
  }
  .detail-modal {
    width: 100%;
    max-width: 520px;
    max-height: 90vh;
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 6px;
    box-shadow: 6px 6px 0px var(--ink);
    overflow-y: auto;
    display: flex;
    flex-direction: column;
  }
  .modal-hero-img {
    height: 220px;
    background-size: cover;
    background-position: center;
    position: relative;
    border-bottom: 2px solid var(--ink);
  }
  .btn-modal-close {
    position: absolute;
    top: 12px;
    right: 12px;
    width: 34px;
    height: 34px;
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }
  .modal-img-badges {
    position: absolute;
    bottom: 12px;
    left: 14px;
    display: flex;
    gap: 6px;
  }

  .modal-content {
    padding: 20px 24px 24px;
    display: flex;
    flex-direction: column;
    gap: 16px;
  }
  .modal-head-row {
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
    gap: 12px;
  }
  .modal-food-title {
    font-size: 20px;
    font-weight: 900;
    line-height: 1.25;
    margin-bottom: 6px;
  }
  .modal-meta-pills {
    display: flex;
    gap: 8px;
  }
  .meta-pill {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    font-size: 11.5px;
    font-weight: 700;
    color: var(--muted);
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    padding: 3px 8px;
    border-radius: 4px;
  }
  .modal-price-box {
    text-align: right;
    flex-shrink: 0;
  }
  .m-price {
    display: block;
    font-size: 24px;
    font-weight: 900;
    font-family: var(--font-mono, monospace);
  }
  .m-curr {
    font-size: 11px;
    font-weight: 800;
    color: var(--muted);
  }

  .modal-food-desc {
    font-size: 13.5px;
    color: var(--muted);
    line-height: 1.5;
  }

  .ingredients-box {
    background: var(--paper);
    border: 1.5px solid var(--line);
    border-radius: 4px;
    padding: 12px 14px;
  }
  .box-title {
    display: block;
    font-size: 11.5px;
    font-weight: 800;
    color: var(--ink);
    margin-bottom: 6px;
    text-transform: uppercase;
    letter-spacing: 0.04em;
  }
  .ing-tags {
    display: flex;
    flex-wrap: wrap;
    gap: 6px;
  }
  .ing-tag {
    background: var(--surface);
    border: 1px solid var(--line);
    padding: 2px 8px;
    border-radius: 4px;
    font-size: 12px;
    font-weight: 600;
  }

  .modal-field {
    display: flex;
    flex-direction: column;
    gap: 6px;
  }
  .modal-text-input {
    width: 100%;
    padding: 10px 12px;
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-size: 13.5px;
  }

  .modal-footer-bar {
    display: flex;
    gap: 12px;
    padding-top: 12px;
    border-top: 2px solid var(--ink);
    align-items: center;
  }
  .modal-qty-control {
    display: flex;
    align-items: center;
    border: 2px solid var(--ink);
    border-radius: 4px;
    background: var(--surface);
    padding: 2px 4px;
    box-shadow: 2px 2px 0px var(--ink);
  }
  .btn-m-qty {
    width: 32px;
    height: 32px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
  }
  .m-qty-val {
    font-size: 15px;
    font-weight: 900;
    min-width: 28px;
    text-align: center;
    font-family: var(--font-mono, monospace);
  }
  .btn-add-to-order {
    flex: 1;
    padding: 12px 16px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 800;
    font-size: 14px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    cursor: pointer;
    box-shadow: 3px 3px 0px var(--muted);
    transition: all 0.15s ease;
  }
  .btn-add-to-order:hover {
    background: var(--ink);
    transform: translate(-1px, -1px);
    box-shadow: 4px 4px 0px var(--ink);
  }
  .btn-total-sum {
    font-family: var(--font-mono, monospace);
    font-size: 15px;
  }

  /* Drawer Overlay */
  .drawer-overlay {
    position: fixed;
    inset: 0;
    background: rgba(15, 23, 42, 0.5);
    z-index: 50;
    display: flex;
    justify-content: flex-end;
  }
  .drawer-panel {
    width: 100%;
    max-width: 440px;
    height: 100%;
    background: var(--surface);
    border-left: 2px solid var(--ink);
    display: flex;
    flex-direction: column;
    box-shadow: -4px 0px 0px var(--ink);
  }
  .drawer-head {
    padding: 18px 20px;
    border-bottom: 2px solid var(--ink);
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .drawer-title-group {
    display: flex;
    align-items: center;
    gap: 10px;
  }
  .drawer-title-group h3 {
    font-size: 17px;
    font-weight: 800;
  }
  .btn-close {
    width: 32px;
    height: 32px;
    border: 2px solid var(--ink);
    border-radius: 4px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }

  .empty-cart {
    flex: 1;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 40px 20px;
    text-align: center;
  }
  .empty-cart h4 {
    font-size: 16px;
    font-weight: 800;
    margin-bottom: 6px;
  }
  .empty-cart p {
    font-size: 13px;
    color: var(--muted);
  }

  .drawer-body {
    flex: 1;
    display: flex;
    flex-direction: column;
    overflow-y: auto;
    padding: 20px;
  }
  .cart-items-list {
    display: flex;
    flex-direction: column;
    gap: 12px;
    margin-bottom: 20px;
  }
  .cart-line-card {
    background: var(--paper);
    border: 1.5px solid var(--ink);
    border-radius: 4px;
    padding: 12px;
  }
  .cart-line-top {
    display: flex;
    align-items: center;
    gap: 10px;
    margin-bottom: 10px;
  }
  .line-thumb {
    width: 44px;
    height: 44px;
    object-fit: cover;
    border-radius: 4px;
    border: 1px solid var(--ink);
  }
  .line-name-group {
    flex: 1;
    display: flex;
    flex-direction: column;
  }
  .line-name {
    font-size: 13px;
    font-weight: 800;
  }
  .line-unit {
    font-size: 11.5px;
    color: var(--muted);
  }
  .line-custom-notes {
    font-size: 11px;
    color: #854d0e;
    background: #fef9c3;
    padding: 1px 4px;
    border-radius: 2px;
    margin-top: 2px;
  }
  .line-subtotal {
    font-size: 14px;
    font-weight: 900;
    font-family: var(--font-mono, monospace);
  }

  .cart-line-bottom {
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .qty-control {
    display: flex;
    align-items: center;
    gap: 6px;
    background: var(--surface);
    border: 1.5px solid var(--ink);
    border-radius: 4px;
    padding: 2px 6px;
  }
  .btn-qty {
    width: 24px;
    height: 24px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
  }
  .qty-num {
    font-size: 13px;
    font-weight: 800;
    min-width: 20px;
    text-align: center;
  }
  .btn-remove-line {
    color: #ef4444;
    cursor: pointer;
    padding: 4px;
  }

  .order-notes-section {
    margin-top: auto;
    padding-top: 16px;
    border-top: 2px dashed var(--line);
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .input-label {
    font-size: 12px;
    font-weight: 800;
    color: var(--ink);
  }
  .text-input, .textarea-input {
    width: 100%;
    padding: 8px 10px;
    border: 1.5px solid var(--ink);
    border-radius: 4px;
    font-size: 13px;
  }

  .drawer-foot {
    margin-top: 20px;
    padding-top: 16px;
    border-top: 2px solid var(--ink);
  }
  .total-row {
    display: flex;
    justify-content: space-between;
    align-items: baseline;
    margin-bottom: 6px;
  }
  .total-label {
    font-size: 14px;
    font-weight: 800;
  }
  .total-amount {
    font-size: 22px;
    font-weight: 900;
    font-family: var(--font-mono, monospace);
  }
  .order-pay-note {
    font-size: 11.5px;
    color: var(--muted);
    margin-bottom: 14px;
  }

  .btn-send-kitchen {
    width: 100%;
    padding: 12px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 800;
    font-size: 14px;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    cursor: pointer;
    box-shadow: 3px 3px 0px var(--muted);
  }
  .btn-send-kitchen:hover {
    background: var(--ink);
    transform: translate(-1px, -1px);
    box-shadow: 4px 4px 0px var(--ink);
  }

  /* Order Success View */
  .order-success-screen {
    max-width: 560px;
    margin: 40px auto;
    padding: 0 20px;
  }
  .success-card {
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 4px;
    box-shadow: 6px 6px 0px var(--ink);
    padding: 32px 24px;
    text-align: center;
  }
  .chef-icon {
    width: 72px;
    height: 72px;
    background: #fed7aa;
    border: 2px solid var(--ink);
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    margin: 0 auto 16px;
    box-shadow: 3px 3px 0px var(--ink);
  }
  .badge-cooking {
    display: inline-block;
    background: #ffedd5;
    color: #c2410c;
    border: 1.5px solid #c2410c;
    font-size: 11px;
    font-weight: 900;
    padding: 3px 10px;
    border-radius: 20px;
    margin-bottom: 10px;
  }
  .success-card h2 {
    font-size: 26px;
    font-weight: 900;
    margin-bottom: 4px;
  }
  .table-info {
    font-size: 14px;
    font-weight: 800;
    color: #0369a1;
    margin-bottom: 8px;
  }
  .cook-desc {
    font-size: 13px;
    color: var(--muted);
    margin-bottom: 24px;
  }

  .ticket-receipt {
    background: #fffdf7;
    border: 2px dashed var(--ink);
    border-radius: 4px;
    padding: 16px;
    text-align: left;
    margin-bottom: 24px;
  }
  .ticket-header {
    display: flex;
    justify-content: space-between;
    font-size: 11px;
    font-weight: 900;
    color: var(--muted);
    border-bottom: 1px solid var(--line);
    padding-bottom: 6px;
    margin-bottom: 10px;
  }
  .ticket-items {
    display: flex;
    flex-direction: column;
    gap: 8px;
    margin-bottom: 12px;
  }
  .t-item {
    display: flex;
    align-items: center;
    font-size: 13px;
  }
  .t-qty {
    font-weight: 900;
    width: 28px;
  }
  .t-name {
    flex: 1;
    font-weight: 700;
  }
  .t-price {
    font-weight: 800;
    font-family: var(--font-mono, monospace);
  }
  .ticket-total-row {
    border-top: 2px solid var(--ink);
    padding-top: 10px;
    display: flex;
    justify-content: space-between;
    align-items: baseline;
    font-weight: 800;
  }
  .t-grand-total {
    font-size: 18px;
    font-weight: 900;
    font-family: var(--font-mono, monospace);
  }

  .success-actions {
    display: flex;
    flex-direction: column;
    gap: 10px;
  }
  .btn-primary {
    padding: 12px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 800;
    font-size: 14px;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--muted);
  }
  .btn-outline {
    padding: 12px;
    background: var(--surface);
    color: var(--ink);
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 800;
    font-size: 14px;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }

  @media (max-width: 900px) {
    .menu-header {
      padding: 14px 16px;
    }
    .header-inner {
      flex-direction: column;
      align-items: stretch;
      gap: 12px;
    }
    .header-right {
      justify-content: space-between;
      width: 100%;
    }
    .categories-bar {
      padding: 10px 16px;
    }
    .menu-main {
      padding: 20px 16px 48px;
    }
    .menu-grid {
      grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
      gap: 16px;
    }
  }

  @media (max-width: 640px) {
    .header-left {
      flex-direction: column;
      align-items: flex-start;
      gap: 10px;
    }
    .rest-title-row {
      flex-direction: column;
      align-items: flex-start;
      gap: 4px;
    }
    .header-right {
      flex-direction: column;
      align-items: stretch;
      gap: 8px;
    }
    .table-badge, .btn-call-waiter, .btn-cart {
      justify-content: center;
      width: 100%;
    }
    .menu-grid {
      grid-template-columns: 1fr;
    }
    .food-visual-card {
      height: 300px;
    }
    .drawer-panel {
      max-width: 100%;
      border-left: none;
    }
    .detail-modal {
      max-height: 94vh;
      border-radius: 4px;
    }
    .modal-overlay {
      padding: 10px;
    }
    .modal-content {
      padding: 16px;
    }
    .modal-hero-img {
      height: 180px;
    }
    .modal-head-row {
      flex-direction: column;
      gap: 8px;
    }
    .modal-price-box {
      text-align: left;
    }
    .modal-footer-bar {
      flex-direction: column;
      align-items: stretch;
    }
    .modal-qty-control {
      justify-content: center;
    }
  }
</style>
