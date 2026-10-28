<script lang="ts">
  import {
    ArrowLeft,
    Search,
    MapPin,
    Building2,
    CheckCircle2,
    AlertCircle,
    XCircle,
    Clock,
    Phone,
    Share2,
    Navigation,
    Layers,
    Filter,
    Boxes,
    ScanBarcode,
    Sparkles,
    ShieldCheck,
    Eye,
    ChevronRight,
    Compass,
    X
  } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  interface Props {
    tenantName?: string;
    onBack?: () => void;
    onClosePortal?: () => void;
  }

  let { tenantName = 'Ferretería & Refacciones OmniServ', onBack, onClosePortal }: Props = $props();

  function handleExit() {
    if (onBack) onBack();
    else if (onClosePortal) onClosePortal();
  }

  // --- Personalización de plantilla ---
  const featureCatalog = [
    { id: 'sucursales', label: 'Barra de sucursales' },
    { id: 'busqueda', label: 'Buscador y filtros' },
    { id: 'desglose', label: 'Desglose de stock por sucursal' },
    { id: 'ubicacion', label: 'Ubicación de pasillo' },
    { id: 'ficha', label: 'Botón "Ver ficha" / detalle' },
  ];
  const storageKey = 'omniserv.plantilla.vitrina-stock';
  const defaultLook: Look = {
    font: 'sans', palette: 'omniserv', ink: 'var(--ink)', paper: '#f8fafc', accent: '#0284c7',
    radius: 6, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'suave',
    businessName: tenantName, tagline: 'Consulta de inventario físico en tiempo real por sucursal y pasillo',
    logo: '', cover: '',
    features: { sucursales: true, busqueda: true, desglose: true, ubicacion: true, ficha: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  // Sucursales físicas con stock sincronizado
  const branches = [
    {
      id: 'suc-norte',
      name: 'Sucursal Matriz Norte',
      address: 'Av. Constitución #1420, Col. Industrial',
      distance: '1.2 km',
      phone: '+52 (55) 8392-1001',
      schedule: 'Lun - Sáb: 8:00 AM - 7:30 PM | Dom: 9:00 AM - 3:00 PM',
      isMain: true,
      openNow: true
    },
    {
      id: 'suc-sur',
      name: 'Sucursal Centro & Ferretería Sur',
      address: 'Blvd. Las Torres #405, Plaza Alborada',
      distance: '4.8 km',
      phone: '+52 (55) 8392-1002',
      schedule: 'Lun - Sáb: 8:30 AM - 6:30 PM | Dom: Cerrado',
      isMain: false,
      openNow: true
    },
    {
      id: 'suc-oriente',
      name: 'Centro de Distribución Oriente (CEDIS)',
      address: 'Carretera Federal Km 14.5, Bodega 8-B',
      distance: '9.3 km',
      phone: '+52 (55) 8392-1003',
      schedule: 'Lun - Vie: 7:30 AM - 5:30 PM | Sáb: 8:00 AM - 1:00 PM',
      isMain: false,
      openNow: true
    }
  ];

  let selectedBranch = $state('all');
  let selectedCategory = $state('all');
  let searchQuery = $state('');
  let onlyInStock = $state(false);
  let selectedProductModal = $state<any | null>(null);
  let toastMessage = $state<string | null>(null);

  const categories = [
    { id: 'all', label: 'Todo el Catálogo' },
    { id: 'herramientas', label: 'Herramientas Eléctricas' },
    { id: 'refacciones', label: 'Refacciones Automotrices' },
    { id: 'plomeria', label: 'Plomería & Tubería' },
    { id: 'iluminacion', label: 'Electricidad e Iluminación' },
    { id: 'seguridad', label: 'Equipo de Protección' }
  ];

  // Catálogo con existencias en vivo por sucursal
  const inventoryItems = [
    {
      id: 'SKU-7701',
      sku: 'TAL-DEW-20V',
      barcode: '7501234567891',
      name: 'Rotomartillo Inalámbrico 20V Max XR Brushless',
      brand: 'DeWalt Industrial',
      category: 'herramientas',
      categoryLabel: 'Herramientas Eléctricas',
      description: 'Motor sin carbones con 2 velocidades mecánicas, mandril metálico de 1/2" y luz LED integrada para alta visibilidad.',
      image: 'https://images.unsplash.com/photo-1504148455328-c376907d081c?auto=format&fit=crop&w=600&q=80',
      price: 3499.00,
      aisle: 'Pasillo 4 - Estante B2',
      stocks: {
        'suc-norte': 14,
        'suc-sur': 3,
        'suc-oriente': 42
      }
    },
    {
      id: 'SKU-7702',
      sku: 'BAL-BREM-CER',
      barcode: '7501234567892',
      name: 'Juego Balatas Cerámicas Delanteras Premium',
      brand: 'Brembo Racing & Tech',
      category: 'refacciones',
      categoryLabel: 'Refacciones Automotrices',
      description: 'Fórmula de fricción cerámica de bajo desprendimiento de polvo, alta disipación térmica y frenado suave sin chirridos.',
      image: 'https://images.unsplash.com/photo-1486006920555-c77dce18193b?auto=format&fit=crop&w=600&q=80',
      price: 1280.00,
      aisle: 'Pasillo 8 - Gaveta A-12',
      stocks: {
        'suc-norte': 8,
        'suc-sur': 0,
        'suc-oriente': 25
      }
    },
    {
      id: 'SKU-7703',
      sku: 'BOM-SUM-1HP',
      barcode: '7501234567893',
      name: 'Bomba Sumergible de Agua Limpia 1 HP Acero Inox',
      brand: 'Evans HydroPower',
      category: 'plomeria',
      categoryLabel: 'Plomería & Tubería',
      description: 'Cuerpo de acero inoxidable grado 304, flotador automático de nivel de agua y protección térmica contra sobrecargas.',
      image: 'https://images.unsplash.com/photo-1581092160607-ee22621dd758?auto=format&fit=crop&w=600&q=80',
      price: 2850.00,
      aisle: 'Pasillo 2 - Tarima 5',
      stocks: {
        'suc-norte': 5,
        'suc-sur': 2,
        'suc-oriente': 18
      }
    },
    {
      id: 'SKU-7704',
      sku: 'PAN-LED-60W',
      barcode: '7501234567894',
      name: 'Luminario Suburbano Solar LED 60W con Sensor Radar',
      brand: 'Philips CorePro',
      category: 'iluminacion',
      categoryLabel: 'Electricidad e Iluminación',
      description: 'Panel monocristalino de alta eficiencia, batería LiFePO4 de 12 horas continuas y sensor de presencia crepuscular.',
      image: 'https://images.unsplash.com/photo-1513506003901-1e6a229e2d15?auto=format&fit=crop&w=600&q=80',
      price: 890.00,
      aisle: 'Pasillo 6 - Exhibición Central',
      stocks: {
        'suc-norte': 22,
        'suc-sur': 15,
        'suc-oriente': 60
      }
    },
    {
      id: 'SKU-7705',
      sku: 'KIT-CAS-DIE',
      barcode: '7501234567895',
      name: 'Casco de Seguridad Dieléctrico Tipo II con Barbiquejo',
      brand: '3M SecureFit',
      category: 'seguridad',
      categoryLabel: 'Equipo de Protección',
      description: 'Cumple norma NOM-115-STPS y ANSI Z89.1 Clase E (hasta 20,000V). Suspensión de 4 puntos con ajuste de matraca rápida.',
      image: 'https://images.unsplash.com/photo-1578885136359-16c8bd4d3a8e?auto=format&fit=crop&w=600&q=80',
      price: 360.00,
      aisle: 'Pasillo 1 - Rack Seguridad',
      stocks: {
        'suc-norte': 34,
        'suc-sur': 19,
        'suc-oriente': 110
      }
    },
    {
      id: 'SKU-7706',
      sku: 'ACE-SYN-5W30',
      barcode: '7501234567896',
      name: 'Aceite Motor 100% Sintético 5W-30 Dexos1 Gen3 (Garrafa 5L)',
      brand: 'Mobil 1 SuperTech',
      category: 'refacciones',
      categoryLabel: 'Refacciones Automotrices',
      description: 'Protección avanzada contra preignición a baja velocidad (LSPI), reduce el desgaste de cadena y economiza combustible.',
      image: 'https://images.unsplash.com/photo-1619642751034-765dfdf7c58e?auto=format&fit=crop&w=600&q=80',
      price: 940.00,
      aisle: 'Pasillo 8 - Estante C3',
      stocks: {
        'suc-norte': 0,
        'suc-sur': 4,
        'suc-oriente': 48
      }
    }
  ];

  // Cálculo de stock según filtro de sucursal
  function getProductTotalStock(item: typeof inventoryItems[0]) {
    if (selectedBranch === 'all') {
      return Object.values(item.stocks).reduce((a, b) => a + b, 0);
    }
    return item.stocks[selectedBranch as keyof typeof item.stocks] || 0;
  }

  function getStockStatus(stock: number) {
    if (stock >= 10) return { label: 'En Existencia Alta', color: 'success', icon: CheckCircle2 };
    if (stock > 0) return { label: 'Últimas Piezas (' + stock + ')', color: 'warning', icon: AlertCircle };
    return { label: 'Agotado en esta sucursal', color: 'danger', icon: XCircle };
  }

  const filteredItems = $derived(
    inventoryItems.filter((item) => {
      const matchCategory = selectedCategory === 'all' || item.category === selectedCategory;
      const matchSearch = !searchQuery.trim() ||
        item.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
        item.sku.toLowerCase().includes(searchQuery.toLowerCase()) ||
        item.brand.toLowerCase().includes(searchQuery.toLowerCase()) ||
        item.barcode.includes(searchQuery);

      const stock = getProductTotalStock(item);
      const matchStock = !onlyInStock || stock > 0;

      return matchCategory && matchSearch && matchStock;
    })
  );

  function triggerToast(msg: string) {
    toastMessage = msg;
    setTimeout(() => {
      toastMessage = null;
    }, 3500);
  }

  function copySku(sku: string) {
    navigator.clipboard?.writeText(sku);
    triggerToast(`SKU ${sku} copiado al portapapeles`);
  }
</script>

<div class="vitrina-root" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar vitrina de stock" />
  <!-- Toast Notification -->
  {#if toastMessage}
    <div class="toast-floating">
      <CheckCircle2 size={18} />
      <span>{toastMessage}</span>
    </div>
  {/if}

  <!-- Header / Navigation Bar -->
  <header class="vitrina-header">
    <div class="vitrina-container header-content">
      <div class="header-left">
        <button type="button" class="btn-back" onclick={handleExit} title="Volver al Catálogo de Plantillas">
          <ArrowLeft size={18} />
          <span>Volver al Catálogo</span>
        </button>
        <div class="tenant-branding">
          <div class="brand-badge">
            {#if look.logo}
              <img src={look.logo} alt="Logo" class="brand-logo-img" />
            {:else}
              <Boxes size={20} />
            {/if}
          </div>
          <div>
            <div class="badge-title-row">
              <h1 class="store-title">{look.businessName || tenantName}</h1>
              <span class="live-pill">
                <span class="live-pulse"></span>
                STOCK EN VIVO
              </span>
            </div>
            <p class="store-subtitle">{look.tagline}</p>
          </div>
        </div>
      </div>

      <div class="header-right">
        <div class="branch-selector-box">
          <label for="branch-select" class="selector-label">
            <Building2 size={15} />
            <span>Consultando en:</span>
          </label>
          <select id="branch-select" bind:value={selectedBranch} class="branch-dropdown">
            <option value="all">Todas las Sucursales (Consolidado)</option>
            {#each branches as b}
              <option value={b.id}>{b.name} ({b.distance})</option>
            {/each}
          </select>
        </div>
      </div>
    </div>
  </header>

  <!-- Sucursales Banner informativo -->
  {#if on('sucursales')}
  <section class="branches-bar">
    <div class="vitrina-container branches-grid">
      {#each branches as b}
        <button
          type="button"
          class="branch-card"
          class:active={selectedBranch === b.id}
          onclick={() => (selectedBranch = selectedBranch === b.id ? 'all' : b.id)}
        >
          <div class="branch-card-header">
            <span class="branch-name">{b.name}</span>
            {#if b.isMain}
              <span class="main-tag">MATRIZ</span>
            {/if}
          </div>
          <div class="branch-meta">
            <span class="meta-item"><MapPin size={13} /> {b.address}</span>
            <span class="meta-item"><Clock size={13} /> {b.schedule}</span>
            <span class="meta-item"><Phone size={13} /> {b.phone}</span>
          </div>
          <div class="branch-card-footer">
            <span class="status-indicator">
              <span class="dot green"></span> Abierto Ahora
            </span>
            <span class="distance-pill"><Navigation size={12} /> {b.distance}</span>
          </div>
        </button>
      {/each}
    </div>
  </section>
  {/if}

  <!-- Search & Filter Controls -->
  <main class="vitrina-container main-content">
    {#if on('busqueda')}
    <div class="search-panel">
      <div class="search-input-wrapper">
        <Search size={20} class="search-icon" />
        <input
          type="text"
          bind:value={searchQuery}
          placeholder="Buscar por Nombre de Producto, Marca, Código de Barras o SKU (ej. TAL-DEW-20V)..."
          class="search-input"
        />
        {#if searchQuery}
          <button type="button" class="btn-clear-search" onclick={() => (searchQuery = '')}>
            <X size={16} />
          </button>
        {/if}
      </div>

      <div class="filter-row">
        <!-- Categories pills -->
        <div class="category-scroll">
          {#each categories as cat}
            <button
              type="button"
              class="cat-chip"
              class:selected={selectedCategory === cat.id}
              onclick={() => (selectedCategory = cat.id)}
            >
              {cat.label}
            </button>
          {/each}
        </div>

        <!-- Stock Toggle checkbox -->
        <label class="toggle-stock-label">
          <input type="checkbox" bind:checked={onlyInStock} class="checkbox-input" />
          <span>Solo artículos con existencia</span>
        </label>
      </div>
    </div>
    {/if}

    <!-- Inventory Grid -->
    <div class="catalog-results-header">
      <div class="results-count">
        <ScanBarcode size={17} />
        <span>Mostrando <strong>{filteredItems.length}</strong> artículos encontrados</span>
      </div>
      {#if selectedBranch !== 'all'}
        <div class="branch-filter-alert">
          <span>Filtrando stock exclusivo para: <strong>{branches.find(b => b.id === selectedBranch)?.name}</strong></span>
          <button type="button" class="btn-reset-branch" onclick={() => (selectedBranch = 'all')}>Ver todas</button>
        </div>
      {/if}
    </div>

    {#if filteredItems.length === 0}
      <div class="empty-state">
        <Boxes size={48} />
        <h3>No se encontraron artículos con estos criterios</h3>
        <p>Intenta ajustar la búsqueda o seleccionar otra sucursal de la red OmniServ.</p>
        <button
          type="button"
          class="btn-reset-filters"
          onclick={() => {
            searchQuery = '';
            selectedCategory = 'all';
            selectedBranch = 'all';
            onlyInStock = false;
          }}
        >
          Limpiar todos los filtros
        </button>
      </div>
    {:else}
      <div class="inventory-grid">
        {#each filteredItems as item}
          {@const totalStock = getProductTotalStock(item)}
          {@const stockInfo = getStockStatus(totalStock)}
          <div class="product-card">
            <div class="card-image-box">
              <img src={item.image} alt={item.name} loading="lazy" />
              <span class="category-badge">{item.categoryLabel}</span>
              <button
                type="button"
                class="sku-copy-btn"
                onclick={() => copySku(item.sku)}
                title="Copiar SKU"
              >
                <span>{item.sku}</span>
              </button>
            </div>

            <div class="card-body">
              <div class="brand-row">
                <span class="brand-name">{item.brand}</span>
                <span class="barcode-tag"><ScanBarcode size={12} /> {item.barcode}</span>
              </div>

              <h2 class="item-title">{item.name}</h2>
              <p class="item-description">{item.description}</p>

              <!-- Ubicación de pasillo físico -->
              {#if on('ubicacion')}
              <div class="location-banner">
                <Compass size={14} />
                <span>Ubicación en tienda: <strong>{item.aisle}</strong></span>
              </div>
              {/if}

              <!-- Disponibilidad por sucursal -->
              {#if on('desglose')}
              <div class="branch-stock-breakdown">
                <div class="breakdown-title">
                  <span>Disponibilidad por sucursal:</span>
                </div>
                <div class="branch-stock-pills">
                  {#each branches as b}
                    {@const st = item.stocks[b.id as keyof typeof item.stocks] || 0}
                    <div class="branch-pill" class:has-stock={st > 0} class:out-stock={st === 0}>
                      <span class="branch-code">{b.isMain ? 'Norte (Matriz)' : b.name.includes('Sur') ? 'Sur' : 'CEDIS'}:</span>
                      <strong class="stock-qty">{st > 0 ? `${st} pzas` : 'Agotado'}</strong>
                    </div>
                  {/each}
                </div>
              </div>
              {/if}
            </div>

            <div class="card-footer">
              <div class="price-box">
                <span class="price-label">Precio Mostrador:</span>
                <span class="price-val">${item.price.toFixed(2)} <span class="currency">MXN</span></span>
              </div>

              {#if on('ficha')}
              <div class="action-buttons">
                <button
                  type="button"
                  class="btn-detail"
                  onclick={() => (selectedProductModal = item)}
                >
                  <Eye size={16} />
                  <span>Ver Ficha</span>
                </button>
              </div>
              {/if}
            </div>
          </div>
        {/each}
      </div>
    {/if}
  </main>

  <!-- Product Detail Modal -->
  {#if selectedProductModal}
    {@const item = selectedProductModal}
    <div
      class="modal-backdrop"
      onclick={() => (selectedProductModal = null)}
      onkeydown={(e) => { if (e.key === 'Escape') selectedProductModal = null; }}
      role="presentation"
      tabindex="-1"
    >
      <div
        class="modal-card"
        onclick={(e) => e.stopPropagation()}
        onkeydown={(e) => e.stopPropagation()}
        role="dialog"
        aria-modal="true"
        tabindex="0"
      >
        <div class="modal-header">
          <div class="modal-header-info">
            <span class="modal-category">{item.categoryLabel}</span>
            <h2>{item.name}</h2>
          </div>
          <button type="button" class="btn-close-modal" onclick={() => (selectedProductModal = null)}>
            <X size={20} />
          </button>
        </div>

        <div class="modal-grid">
          <div class="modal-image-col">
            <img src={item.image} alt={item.name} />
            <div class="sku-box">
              <span>SKU: <strong>{item.sku}</strong></span>
              <span>Código: <strong>{item.barcode}</strong></span>
            </div>
          </div>

          <div class="modal-details-col">
            <div class="detail-section">
              <h3>Descripción Técnica</h3>
              <p>{item.description}</p>
            </div>

            <div class="detail-section">
              <h3>Ubicación Física en Almacén</h3>
              <div class="location-card">
                <Compass size={20} />
                <div>
                  <strong>{item.aisle}</strong>
                  <p>Muestra esta referencia al personal de mostrador para retiro express.</p>
                </div>
              </div>
            </div>

            <div class="detail-section">
              <h3>Existencias en Vivo por Sucursal</h3>
              <div class="modal-branches-list">
                {#each branches as b}
                  {@const st = item.stocks[b.id as keyof typeof item.stocks] || 0}
                  <div class="modal-branch-row">
                    <div class="branch-info-text">
                      <strong>{b.name}</strong>
                      <span>{b.address} • Tel: {b.phone}</span>
                    </div>
                    <div class="stock-badge" class:available={st > 0} class:unavailable={st === 0}>
                      {#if st > 0}
                        <CheckCircle2 size={14} />
                        <span>{st} unidades disponibles</span>
                      {:else}
                        <XCircle size={14} />
                        <span>Sin existencias</span>
                      {/if}
                    </div>
                  </div>
                {/each}
              </div>
            </div>

            <div class="modal-footer-price">
              <div class="modal-price">
                <span>Precio Unitario (IVA Inc.):</span>
                <strong>${item.price.toFixed(2)} MXN</strong>
              </div>
              <button
                type="button"
                class="btn-copy-full-sku"
                onclick={() => copySku(`${item.name} (SKU: ${item.sku})`)}
              >
                <Share2 size={16} />
                <span>Compartir Ficha / SKU</span>
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>
  {/if}
</div>

<style>
  .vitrina-root {
    min-height: 100vh;
    background-color: var(--paper);
    color: var(--ink);
    font-family: var(--font);
    padding-bottom: 60px;
  }
  .brand-logo-img {
    width: 100%;
    height: 100%;
    object-fit: cover;
    border-radius: inherit;
  }

  .vitrina-container {
    max-width: 1280px;
    margin: 0 auto;
    padding: 0 20px;
  }

  /* Floating Toast */
  .toast-floating {
    position: fixed;
    bottom: 24px;
    right: 24px;
    background: var(--ink);
    color: var(--paper);
    padding: 12px 20px;
    border: 2px solid var(--ink);
    box-shadow: 4px 4px 0px var(--ink);
    display: flex;
    align-items: center;
    gap: 10px;
    font-size: 0.9rem;
    font-weight: 600;
    z-index: 1000;
  }

  /* Header */
  .vitrina-header {
    background: var(--surface);
    border-bottom: 3px solid var(--ink);
    padding: 18px 0;
    box-shadow: 0 4px 0px rgba(15, 23, 42, 0.05);
  }

  .header-content {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 20px;
    flex-wrap: wrap;
  }

  .header-left {
    display: flex;
    align-items: center;
    gap: 20px;
  }

  .btn-back {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 2px solid var(--ink);
    padding: 9px 15px;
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
    gap: 14px;
  }

  .brand-badge {
    width: 42px;
    height: 42px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: var(--radius);
    box-shadow: var(--shadow-offset) var(--shadow-offset) 0px var(--ink);
    overflow: hidden;
    display: flex;
    align-items: center;
    justify-content: center;
    flex: none;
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

  .live-pill {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    background: #dcfce7;
    color: #166534;
    border: 1.5px solid #16a34a;
    padding: 2px 8px;
    font-size: 0.7rem;
    font-weight: 800;
    border-radius: 4px;
  }

  .live-pulse {
    width: 7px;
    height: 7px;
    background: #16a34a;
    border-radius: 50%;
    animation: pulse 1.5s infinite;
  }

  @keyframes pulse {
    0% { opacity: 1; transform: scale(1); }
    50% { opacity: 0.4; transform: scale(1.3); }
    100% { opacity: 1; transform: scale(1); }
  }

  .store-subtitle {
    margin: 3px 0 0 0;
    font-size: 0.82rem;
    color: var(--muted);
  }

  /* Branch selector in header */
  .branch-selector-box {
    display: flex;
    flex-direction: column;
    gap: 4px;
  }

  .selector-label {
    display: flex;
    align-items: center;
    gap: 6px;
    font-size: 0.75rem;
    font-weight: 700;
    color: var(--muted);
    text-transform: uppercase;
  }

  .branch-dropdown {
    background: var(--surface);
    border: 2px solid var(--ink);
    padding: 8px 12px;
    font-size: 0.85rem;
    font-weight: 700;
    box-shadow: 2px 2px 0px var(--ink);
    cursor: pointer;
    outline: none;
  }

  /* Branches Bar */
  .branches-bar {
    background: var(--surface);
    border-bottom: 2px solid var(--line);
    padding: 16px 0;
  }

  .branches-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
    gap: 14px;
  }

  .branch-card {
    background: var(--paper);
    border: 2px solid var(--line);
    padding: 12px 14px;
    text-align: left;
    cursor: pointer;
    transition: all 0.15s ease;
    display: flex;
    flex-direction: column;
    gap: 8px;
  }

  .branch-card:hover {
    border-color: var(--ink);
    background: var(--surface);
    box-shadow: 2px 2px 0px var(--ink);
  }

  .branch-card.active {
    background: color-mix(in srgb, var(--accent) 10%, var(--surface));
    border-color: var(--accent);
    border-width: 2px;
    box-shadow: 3px 3px 0px var(--accent);
  }

  .branch-card-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
  }

  .branch-name {
    font-size: 0.9rem;
    font-weight: 800;
    color: var(--ink);
  }

  .main-tag {
    background: #fef08a;
    color: #854d0e;
    border: 1px solid #ca8a04;
    font-size: 0.65rem;
    font-weight: 800;
    padding: 2px 6px;
  }

  .branch-meta {
    display: flex;
    flex-direction: column;
    gap: 3px;
    font-size: 0.75rem;
    color: var(--muted);
  }

  .meta-item {
    display: flex;
    align-items: center;
    gap: 6px;
  }

  .branch-card-footer {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-top: 4px;
    padding-top: 6px;
    border-top: 1px dashed var(--line);
    font-size: 0.75rem;
  }

  .status-indicator {
    display: flex;
    align-items: center;
    gap: 5px;
    font-weight: 700;
    color: #16a34a;
  }

  .dot.green {
    width: 8px;
    height: 8px;
    background: #16a34a;
    border-radius: 50%;
  }

  .distance-pill {
    display: flex;
    align-items: center;
    gap: 4px;
    font-weight: 700;
    color: var(--muted);
  }

  /* Main Content */
  .main-content {
    margin-top: 24px;
  }

  /* Search Panel */
  .search-panel {
    background: var(--surface);
    border: 3px solid var(--ink);
    box-shadow: 4px 4px 0px var(--ink);
    padding: 20px;
    margin-bottom: 24px;
    display: flex;
    flex-direction: column;
    gap: 16px;
  }

  .search-input-wrapper {
    position: relative;
    display: flex;
    align-items: center;
  }

  :global(.search-icon) {
    position: absolute;
    left: 14px;
    color: var(--muted);
  }

  .search-input {
    width: 100%;
    background: var(--paper);
    border: 2px solid var(--ink);
    padding: 14px 44px 14px 46px;
    font-size: 0.95rem;
    font-weight: 600;
    outline: none;
    transition: background 0.15s;
  }

  .search-input:focus {
    background: var(--surface);
  }

  .btn-clear-search {
    position: absolute;
    right: 12px;
    background: var(--line);
    border: 1px solid var(--ink);
    padding: 4px;
    cursor: pointer;
    display: flex;
  }

  .filter-row {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 16px;
    flex-wrap: wrap;
  }

  .category-scroll {
    display: flex;
    gap: 8px;
    overflow-x: auto;
    padding-bottom: 4px;
  }

  .cat-chip {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 2px solid var(--ink);
    padding: 7px 14px;
    font-size: 0.8rem;
    font-weight: 700;
    cursor: pointer;
    white-space: nowrap;
    transition: all 0.15s ease;
  }

  .cat-chip:hover {
    background: var(--line);
  }

  .cat-chip.selected {
    background: var(--ink);
    color: var(--paper);
    box-shadow: 2px 2px 0px var(--accent);
  }

  .toggle-stock-label {
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 0.85rem;
    font-weight: 700;
    cursor: pointer;
  }

  .checkbox-input {
    width: 18px;
    height: 18px;
    cursor: pointer;
    accent-color: var(--ink);
  }

  /* Catalog Results Header */
  .catalog-results-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 16px;
    font-size: 0.9rem;
    flex-wrap: wrap;
    gap: 10px;
  }

  .results-count {
    display: flex;
    align-items: center;
    gap: 8px;
    font-weight: 600;
    color: var(--ink);
  }

  .branch-filter-alert {
    background: color-mix(in srgb, var(--accent) 10%, var(--surface));
    border: 1.5px solid color-mix(in srgb, var(--accent) 40%, var(--surface));
    padding: 6px 12px;
    display: flex;
    align-items: center;
    gap: 10px;
    font-size: 0.8rem;
    color: var(--accent);
  }

  .btn-reset-branch {
    background: var(--accent);
    color: var(--accent-ink);
    border: none;
    padding: 3px 8px;
    font-size: 0.75rem;
    font-weight: 700;
    cursor: pointer;
  }

  /* Empty State */
  .empty-state {
    background: var(--surface);
    border: 3px dashed var(--line);
    padding: 60px 20px;
    text-align: center;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 12px;
  }

  .empty-state h3 {
    margin: 0;
    font-size: 1.2rem;
    font-weight: 800;
  }

  .empty-state p {
    margin: 0;
    color: var(--muted);
    font-size: 0.9rem;
  }

  .btn-reset-filters {
    margin-top: 10px;
    background: var(--btn-bg);
    color: var(--btn-fg);
    border: 2px solid var(--accent);
    border-radius: var(--radius);
    padding: 10px 18px;
    font-weight: 700;
    font-size: 0.85rem;
    cursor: pointer;
  }

  /* Inventory Grid */
  .inventory-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(360px, 1fr));
    gap: 24px;
  }

  .product-card {
    background: var(--surface);
    border: 3px solid var(--ink);
    box-shadow: 4px 4px 0px var(--ink);
    display: flex;
    flex-direction: column;
    overflow: hidden;
    transition: transform 0.15s ease;
  }

  .product-card:hover {
    transform: translateY(-2px);
    box-shadow: 6px 6px 0px var(--ink);
  }

  .card-image-box {
    position: relative;
    height: 200px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border-bottom: 2px solid var(--ink);
  }

  .card-image-box img {
    width: 100%;
    height: 100%;
    object-fit: cover;
  }

  .category-badge {
    position: absolute;
    top: 10px;
    left: 10px;
    background: var(--ink);
    color: var(--paper);
    font-size: 0.7rem;
    font-weight: 800;
    padding: 4px 8px;
    text-transform: uppercase;
  }

  .sku-copy-btn {
    position: absolute;
    bottom: 10px;
    right: 10px;
    background: var(--surface);
    border: 1.5px solid var(--ink);
    padding: 4px 8px;
    font-size: 0.72rem;
    font-family: monospace;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }

  .sku-copy-btn:hover {
    background: #fef08a;
  }

  .card-body {
    padding: 18px;
    flex: 1;
    display: flex;
    flex-direction: column;
    gap: 10px;
  }

  .brand-row {
    display: flex;
    justify-content: space-between;
    align-items: center;
    font-size: 0.75rem;
  }

  .brand-name {
    font-weight: 800;
    color: var(--accent);
    text-transform: uppercase;
    letter-spacing: 0.04em;
  }

  .barcode-tag {
    display: flex;
    align-items: center;
    gap: 4px;
    color: var(--muted);
    font-family: monospace;
  }

  .item-title {
    margin: 0;
    font-size: 1.05rem;
    font-weight: 800;
    line-height: 1.35;
    color: var(--ink);
  }

  .item-description {
    margin: 0;
    font-size: 0.82rem;
    color: var(--muted);
    line-height: 1.45;
    display: -webkit-box;
    -webkit-line-clamp: 2;
    line-clamp: 2;
    -webkit-box-orient: vertical;
    overflow: hidden;
  }

  .location-banner {
    background: var(--paper);
    border: 1.5px dashed var(--ink);
    padding: 8px 10px;
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 0.78rem;
    color: var(--ink);
  }

  .location-banner strong {
    color: var(--accent);
  }

  .branch-stock-breakdown {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 1.5px solid var(--line);
    padding: 10px;
    margin-top: 4px;
  }

  .breakdown-title {
    font-size: 0.72rem;
    font-weight: 700;
    color: var(--muted);
    margin-bottom: 6px;
    text-transform: uppercase;
  }

  .branch-stock-pills {
    display: flex;
    flex-direction: column;
    gap: 4px;
  }

  .branch-pill {
    display: flex;
    justify-content: space-between;
    align-items: center;
    font-size: 0.75rem;
    padding: 3px 6px;
    background: var(--surface);
    border: 1px solid var(--line);
  }

  .branch-pill.has-stock .stock-qty {
    color: #16a34a;
  }

  .branch-pill.out-stock .stock-qty {
    color: #dc2626;
  }

  .card-footer {
    padding: 14px 18px;
    background: var(--paper);
    border-top: 2px solid var(--ink);
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 12px;
  }

  .price-box {
    display: flex;
    flex-direction: column;
  }

  .price-label {
    font-size: 0.7rem;
    font-weight: 700;
    color: var(--muted);
    text-transform: uppercase;
  }

  .price-val {
    font-size: 1.25rem;
    font-weight: 900;
    font-family: monospace;
    color: var(--ink);
  }

  .currency {
    font-size: 0.75rem;
    font-weight: 700;
  }

  .btn-detail {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    background: var(--btn-bg);
    color: var(--btn-fg);
    border: 2px solid var(--accent);
    border-radius: var(--radius);
    padding: 8px 14px;
    font-size: 0.85rem;
    font-weight: 700;
    cursor: pointer;
    box-shadow: var(--shadow-offset) var(--shadow-offset) 0px var(--accent);
    transition: all 0.15s ease;
  }

  .btn-detail:hover {
    transform: translate(-1px, -1px);
    filter: brightness(0.95);
  }

  /* Modal */
  .modal-backdrop {
    position: fixed;
    inset: 0;
    background: rgba(15, 23, 42, 0.7);
    display: flex;
    align-items: center;
    justify-content: center;
    padding: 20px;
    z-index: 2000;
    backdrop-filter: blur(4px);
  }

  .modal-card {
    background: var(--surface);
    border: 4px solid var(--ink);
    box-shadow: 8px 8px 0px var(--ink);
    max-width: 850px;
    width: 100%;
    max-height: 90vh;
    overflow-y: auto;
  }

  .modal-header {
    background: var(--ink);
    color: var(--paper);
    padding: 16px 20px;
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
  }

  .modal-category {
    font-size: 0.75rem;
    font-weight: 800;
    color: var(--accent);
    text-transform: uppercase;
  }

  .modal-header h2 {
    margin: 4px 0 0 0;
    font-size: 1.25rem;
    font-weight: 800;
  }

  .btn-close-modal {
    background: transparent;
    border: none;
    color: var(--paper);
    cursor: pointer;
    padding: 4px;
  }

  .modal-grid {
    display: grid;
    grid-template-columns: 300px 1fr;
    gap: 24px;
    padding: 24px;
  }

  @media (max-width: 768px) {
    .modal-grid {
      grid-template-columns: 1fr;
    }
  }

  .modal-image-col img {
    width: 100%;
    height: 240px;
    object-fit: cover;
    border: 2px solid var(--ink);
  }

  .sku-box {
    margin-top: 12px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 1.5px solid var(--line);
    padding: 10px;
    display: flex;
    flex-direction: column;
    gap: 6px;
    font-size: 0.8rem;
    font-family: monospace;
  }

  .modal-details-col {
    display: flex;
    flex-direction: column;
    gap: 18px;
  }

  .detail-section h3 {
    margin: 0 0 8px 0;
    font-size: 0.9rem;
    font-weight: 800;
    text-transform: uppercase;
    color: var(--muted);
  }

  .detail-section p {
    margin: 0;
    font-size: 0.88rem;
    line-height: 1.5;
    color: var(--ink);
  }

  .location-card {
    background: color-mix(in srgb, var(--accent) 10%, var(--surface));
    border: 2px solid var(--accent);
    padding: 12px;
    display: flex;
    align-items: center;
    gap: 12px;
  }

  .location-card strong {
    font-size: 0.95rem;
    color: var(--accent);
  }

  .location-card p {
    font-size: 0.78rem;
    color: var(--muted);
    margin-top: 2px;
  }

  .modal-branches-list {
    display: flex;
    flex-direction: column;
    gap: 8px;
  }

  .modal-branch-row {
    background: var(--paper);
    border: 1.5px solid var(--line);
    padding: 10px 14px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 10px;
    flex-wrap: wrap;
  }

  .branch-info-text {
    display: flex;
    flex-direction: column;
  }

  .branch-info-text strong {
    font-size: 0.85rem;
  }

  .branch-info-text span {
    font-size: 0.75rem;
    color: var(--muted);
  }

  .stock-badge {
    display: flex;
    align-items: center;
    gap: 6px;
    font-size: 0.8rem;
    font-weight: 800;
    padding: 4px 8px;
    border: 1.5px solid transparent;
  }

  .stock-badge.available {
    background: #dcfce7;
    color: #166534;
    border-color: #16a34a;
  }

  .stock-badge.unavailable {
    background: #fee2e2;
    color: #991b1b;
    border-color: #dc2626;
  }

  .modal-footer-price {
    margin-top: auto;
    padding-top: 16px;
    border-top: 2px solid var(--line);
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 16px;
    flex-wrap: wrap;
  }

  .modal-price {
    display: flex;
    flex-direction: column;
  }

  .modal-price span {
    font-size: 0.72rem;
    font-weight: 700;
    color: var(--muted);
  }

  .modal-price strong {
    font-size: 1.35rem;
    font-family: monospace;
    color: var(--ink);
  }

  .btn-copy-full-sku {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: var(--btn-bg);
    color: var(--btn-fg);
    border: 2px solid var(--accent);
    border-radius: var(--radius);
    padding: 10px 18px;
    font-size: 0.85rem;
    font-weight: 700;
    cursor: pointer;
    box-shadow: var(--shadow-offset) var(--shadow-offset) 0px var(--accent);
  }

  .btn-copy-full-sku:hover {
    filter: brightness(0.95);
  }

  @media (max-width: 900px) {
    .header-content {
      flex-direction: column;
      align-items: stretch;
      gap: 14px;
    }
    .branch-selector-box {
      width: 100%;
    }
    .branch-dropdown {
      width: 100%;
    }
    .branches-grid {
      grid-template-columns: repeat(auto-fit, minmax(260px, 1fr));
      gap: 12px;
    }
    .inventory-grid {
      grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
      gap: 16px;
    }
    .search-panel {
      padding: 16px;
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
    .branches-grid {
      grid-template-columns: 1fr;
    }
    .inventory-grid {
      grid-template-columns: 1fr;
    }
    .category-scroll {
      overflow-x: auto;
      flex-wrap: nowrap;
      -webkit-overflow-scrolling: touch;
      padding-bottom: 6px;
    }
    .cat-chip {
      flex-shrink: 0;
    }
    .filter-row {
      flex-direction: column;
      align-items: flex-start;
      gap: 12px;
    }
    .modal-card {
      max-height: 94vh;
      border-radius: 4px;
      box-shadow: 4px 4px 0px var(--ink);
    }
    .modal-backdrop {
      padding: 10px;
    }
    .modal-grid {
      padding: 16px;
      gap: 16px;
    }
    .modal-image-col img {
      height: 180px;
    }
  }
</style>
