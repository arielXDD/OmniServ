<script lang="ts">
  import {
    Package,
    Search,
    Download,
    FileText,
    ArrowLeft,
    CheckCircle2,
    Building2,
    DollarSign,
    Layers,
    ShoppingCart,
    Plus,
    Minus,
    Trash2,
    Send,
    Truck,
    Shield,
    TrendingDown,
    Boxes,
    FileSpreadsheet,
    Mail,
    Phone,
    User,
    Eye,
    X
  } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  interface Props {
    onBack?: () => void;
  }

  let { onBack }: Props = $props();

  // --- Personalización de plantilla ---
  const featureCatalog = [
    { id: 'buscador', label: 'Buscador y filtros por categoría' },
    { id: 'escala', label: 'Escala de precios por volumen' },
    { id: 'ficha', label: 'Ficha técnica de productos' },
  ];
  const storageKey = 'omniserv.plantilla.catalogo-b2b';
  const defaultLook: Look = {
    font: 'sans', palette: 'violet', ink: '#1e1b2e', paper: '#f8fafc', accent: '#7c3aed',
    radius: 4, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'suave',
    businessName: 'OmniServ B2B Distribución',
    tagline: 'Catálogo de Mayoreo con Escala de Descuentos por Volumen',
    logo: '', cover: '',
    features: { buscador: true, escala: true, ficha: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  interface PriceTier {
    minQty: number;
    unitPrice: number;
    discountPct: number;
  }

  interface B2BProduct {
    id: string;
    sku: string;
    name: string;
    category: 'ferreteria' | 'refacciones' | 'electricidad' | 'plomeria';
    description: string;
    imageUrl: string;
    packaging: string; // ej. Caja con 50 piezas
    stockAvailable: number;
    minOrderQty: number;
    retailPrice: number;
    priceTiers: PriceTier[];
    specSheet: {
      material: string;
      brand: string;
      origin: string;
      warranty: string;
    };
  }

  const b2bCatalog: B2BProduct[] = [
    {
      id: 'b2b-1',
      sku: 'DISC-CORTE-115',
      name: 'Disco de Corte Fino para Metal 4-1/2" (115mm x 1.0mm)',
      category: 'ferreteria',
      description: 'Disco abrasivo de óxido de aluminio reforzado con doble malla de fibra de vidrio. Alto rendimiento para acero y acero inoxidable.',
      imageUrl: 'https://images.unsplash.com/photo-1504917599217-d4dc5ebe6122?auto=format&fit=crop&w=800&q=80',
      packaging: 'Caja con 50 unidades',
      stockAvailable: 2400,
      minOrderQty: 50,
      retailPrice: 28.00,
      priceTiers: [
        { minQty: 50, unitPrice: 22.50, discountPct: 20 },
        { minQty: 250, unitPrice: 18.00, discountPct: 35 },
        { minQty: 1000, unitPrice: 14.50, discountPct: 48 }
      ],
      specSheet: {
        material: 'Óxido de Aluminio Grano 60',
        brand: 'OmniForce Pro',
        origin: 'México',
        warranty: '12 meses contra defectos de fabricación'
      }
    },
    {
      id: 'b2b-2',
      sku: 'ACEITE-SINT-5W30',
      name: 'Aceite de Motor 100% Sintético 5W-30 (Garrafa 5L)',
      category: 'refacciones',
      description: 'Lubricante sintético de alto desempeño con certificación API SP / ILSAC GF-6A. Protección avanzada contra el desgaste y ahorro de combustible.',
      imageUrl: 'https://images.unsplash.com/photo-1619642751034-765dfdf7c58e?auto=format&fit=crop&w=800&q=80',
      packaging: 'Caja master con 4 garrafas de 5L',
      stockAvailable: 320,
      minOrderQty: 4,
      retailPrice: 780.00,
      priceTiers: [
        { minQty: 4, unitPrice: 620.00, discountPct: 20 },
        { minQty: 24, unitPrice: 540.00, discountPct: 30 },
        { minQty: 80, unitPrice: 485.00, discountPct: 38 }
      ],
      specSheet: {
        material: 'Bases Sintéticas Grupo III + Aditivos Anti-fricción',
        brand: 'LubeMax Ultra',
        origin: 'Estados Unidos',
        warranty: 'Certificado de lote vigente'
      }
    },
    {
      id: 'b2b-3',
      sku: 'CABLE-THW-12AWG',
      name: 'Carrete Cable Eléctrico THW-LS Calibre 12 AWG (100m)',
      category: 'electricidad',
      description: 'Conductor de cobre suave 100% puro con aislamiento de PVC antiflama, resistente a 90°C y baja emisión de humos densos.',
      imageUrl: 'https://images.unsplash.com/photo-1558346490-a72e53ae2d4f?auto=format&fit=crop&w=800&q=80',
      packaging: 'Carrete individual 100 metros',
      stockAvailable: 150,
      minOrderQty: 2,
      retailPrice: 1150.00,
      priceTiers: [
        { minQty: 2, unitPrice: 920.00, discountPct: 20 },
        { minQty: 10, unitPrice: 810.00, discountPct: 29 },
        { minQty: 50, unitPrice: 725.00, discountPct: 37 }
      ],
      specSheet: {
        material: 'Cobre Electrolítico 99.99%',
        brand: 'VoltPro Industrial',
        origin: 'México (NOM-001-SEDE)',
        warranty: '5 años de vida útil certificada'
      }
    },
    {
      id: 'b2b-4',
      sku: 'VALVULA-ESF-34',
      name: 'Válvula de Esfera Roscable Latón Forjado 3/4" NPT',
      category: 'plomeria',
      description: 'Paso completo, cuerpo de latón niquelado resistente a corrosión con sello de PTFE. Presión de trabajo 600 WOG.',
      imageUrl: 'https://images.unsplash.com/photo-1581092160607-ee22621dd758?auto=format&fit=crop&w=800&q=80',
      packaging: 'Caja con 20 piezas',
      stockAvailable: 600,
      minOrderQty: 20,
      retailPrice: 145.00,
      priceTiers: [
        { minQty: 20, unitPrice: 112.00, discountPct: 22 },
        { minQty: 100, unitPrice: 94.00, discountPct: 35 },
        { minQty: 400, unitPrice: 79.00, discountPct: 45 }
      ],
      specSheet: {
        material: 'Latón CW617N Forjado',
        brand: 'HydroFlow Pro',
        origin: 'Italia / México',
        warranty: '3 años de garantía hidrostática'
      }
    }
  ];

  interface QuoteLine {
    product: B2BProduct;
    quantity: number;
  }

  let selectedCategory = $state<string>('todos');
  let searchQuery = $state('');
  let quoteLines = $state<QuoteLine[]>([]);
  let isQuoteDrawerOpen = $state(false);
  let quoteSent = $state(false);
  let quoteFolio = $state('');

  // Formulario corporativo B2B
  let companyName = $state('');
  let rfcTaxId = $state('');
  let contactName = $state('');
  let contactEmail = $state('');
  let contactPhone = $state('');
  let deliveryCity = $state('');
  let quoteNotes = $state('');

  // Modal de Ficha Técnica
  let selectedDetailProduct = $state<B2BProduct | null>(null);

  const filteredCatalog = $derived(
    b2bCatalog.filter(p => {
      const matchCat = selectedCategory === 'todos' || p.category === selectedCategory;
      const matchSearch = !searchQuery ||
        p.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
        p.sku.toLowerCase().includes(searchQuery.toLowerCase()) ||
        p.specSheet.brand.toLowerCase().includes(searchQuery.toLowerCase());
      return matchCat && matchSearch;
    })
  );

  function getEffectivePrice(product: B2BProduct, qty: number): { price: number; discountPct: number } {
    let bestTier = product.priceTiers[0];
    for (const tier of product.priceTiers) {
      if (qty >= tier.minQty) {
        bestTier = tier;
      }
    }
    return { price: bestTier.unitPrice, discountPct: bestTier.discountPct };
  }

  const quoteSubtotal = $derived(
    quoteLines.reduce((sum, line) => {
      const { price } = getEffectivePrice(line.product, line.quantity);
      return sum + price * line.quantity;
    }, 0)
  );

  const quoteTax = $derived(quoteSubtotal * 0.16);
  const quoteTotal = $derived(quoteSubtotal + quoteTax);
  const totalVolumeUnits = $derived(quoteLines.reduce((sum, line) => sum + line.quantity, 0));

  function addProductToQuote(product: B2BProduct, qty: number = product.minOrderQty) {
    const existing = quoteLines.find(l => l.product.id === product.id);
    if (existing) {
      existing.quantity += qty;
    } else {
      quoteLines = [...quoteLines, { product, quantity: qty }];
    }
    isQuoteDrawerOpen = true;
  }

  function updateLineQty(productId: string, newQty: number) {
    const prod = b2bCatalog.find(p => p.id === productId);
    if (!prod) return;
    if (newQty < prod.minOrderQty) {
      removeLine(productId);
      return;
    }
    quoteLines = quoteLines.map(l => l.product.id === productId ? { ...l, quantity: newQty } : l);
  }

  function removeLine(productId: string) {
    quoteLines = quoteLines.filter(l => l.product.id !== productId);
  }

  function handleSendQuote(e: Event) {
    e.preventDefault();
    if (quoteLines.length === 0 || !companyName || !contactEmail) return;
    quoteFolio = 'COT-B2B-' + Math.floor(100000 + Math.random() * 900000);
    quoteSent = true;
    isQuoteDrawerOpen = false;
  }

  function resetNewQuote() {
    quoteSent = false;
    quoteLines = [];
    companyName = '';
    rfcTaxId = '';
    contactName = '';
    contactEmail = '';
    contactPhone = '';
    deliveryCity = '';
    quoteNotes = '';
  }
</script>

<div class="b2b-layout" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar catálogo B2B" />
  <!-- Top Navigation -->
  <header class="b2b-header">
    <div class="header-inner">
      <div class="header-left">
        {#if onBack}
          <button type="button" class="btn-back" onclick={onBack}>
            <ArrowLeft size={16} />
            <span>Volver</span>
          </button>
        {/if}
        <div class="b2b-brand">
          <div class="b2b-logo">
            {#if look.logo}<img src={look.logo} alt="Logo" class="brand-logo-img" />{:else}<Building2 size={22} />{/if}
          </div>
          <div>
            <div class="brand-row">
              <span class="brand-name">{look.businessName || 'OmniServ B2B Distribución'}</span>
              <span class="badge-enterprise">PLAN EMPRESARIAL / MAYORISTA</span>
            </div>
            <p class="brand-sub">{look.tagline}</p>
          </div>
        </div>
      </div>

      <div class="header-right">
        <button
          type="button"
          class="btn-quote-cart"
          onclick={() => (isQuoteDrawerOpen = true)}
        >
          <FileText size={18} />
          <span>Mi Cotización ({totalVolumeUnits} u.)</span>
          {#if quoteLines.length > 0}
            <span class="quote-pill">${Math.round(quoteTotal).toLocaleString()}</span>
          {/if}
        </button>
      </div>
    </div>
  </header>

  <!-- Quote Confirmed Screen -->
  {#if quoteSent}
    <div class="success-wrap">
      <div class="success-box">
        <div class="success-icon-box">
          <CheckCircle2 size={48} color="#16a34a" />
        </div>
        <span class="badge-sent">SOLICITUD DE COTIZACIÓN REGISTRADA</span>
        <h2>Folio: {quoteFolio}</h2>
        <p class="co-info">Empresa: <strong>{companyName}</strong> (RFC: {rfcTaxId || 'N/A'})</p>
        <p class="desc">
          Hemos enviado la cotización formal con precios por escala y tiempos de entrega a <strong>{contactEmail}</strong>. Un ejecutivo corporativo se pondrá en contacto en breve.
        </p>

        <!-- Quote Summary Table -->
        <div class="quote-table-summary">
          <div class="table-head-row">
            <span>SKU / PRODUCTO</span>
            <span>CANTIDAD</span>
            <span>P. UNITARIO</span>
            <span>SUBTOTAL</span>
          </div>
          <div class="table-body">
            {#each quoteLines as line}
              {@const { price, discountPct } = getEffectivePrice(line.product, line.quantity)}
              <div class="table-row">
                <div class="col-sku-name">
                  <strong>{line.product.sku}</strong>
                  <span>{line.product.name}</span>
                </div>
                <div class="col-qty">{line.quantity} u.</div>
                <div class="col-price">${price.toFixed(2)} (-{discountPct}%)</div>
                <div class="col-subtotal">${(price * line.quantity).toLocaleString('es-MX', { minimumFractionDigits: 2 })}</div>
              </div>
            {/each}
          </div>

          <div class="table-foot-totals">
            <div class="foot-row">
              <span>Subtotal:</span>
              <span>${quoteSubtotal.toLocaleString('es-MX', { minimumFractionDigits: 2 })} MXN</span>
            </div>
            <div class="foot-row">
              <span>IVA (16%):</span>
              <span>${quoteTax.toLocaleString('es-MX', { minimumFractionDigits: 2 })} MXN</span>
            </div>
            <div class="foot-row grand">
              <span>Total Estimado:</span>
              <span>${quoteTotal.toLocaleString('es-MX', { minimumFractionDigits: 2 })} MXN</span>
            </div>
          </div>
        </div>

        <div class="success-acts">
          <button type="button" class="btn-primary" onclick={resetNewQuote}>
            Realizar otra cotización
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
    <!-- Search & Category Filters -->
    {#if on('buscador')}
    <section class="toolbar-section">
      <div class="toolbar-inner">
        <!-- Search bar -->
        <div class="search-wrap">
          <Search size={18} class="search-ico" />
          <input
            type="text"
            placeholder="Buscar por SKU, nombre de artículo, marca o ficha técnica..."
            bind:value={searchQuery}
          />
        </div>

        <!-- Filter Chips -->
        <div class="filter-chips">
          <button
            type="button"
            class="chip-btn"
            class:active={selectedCategory === 'todos'}
            onclick={() => (selectedCategory = 'todos')}
          >
            Todos ({b2bCatalog.length})
          </button>
          <button
            type="button"
            class="chip-btn"
            class:active={selectedCategory === 'ferreteria'}
            onclick={() => (selectedCategory = 'ferreteria')}
          >
            Ferretería Industrial
          </button>
          <button
            type="button"
            class="chip-btn"
            class:active={selectedCategory === 'refacciones'}
            onclick={() => (selectedCategory = 'refacciones')}
          >
            Autopartes & Lubricantes
          </button>
          <button
            type="button"
            class="chip-btn"
            class:active={selectedCategory === 'electricidad'}
            onclick={() => (selectedCategory = 'electricidad')}
          >
            Conductores & Eléctrico
          </button>
          <button
            type="button"
            class="chip-btn"
            class:active={selectedCategory === 'plomeria'}
            onclick={() => (selectedCategory = 'plomeria')}
          >
            Válvulas & Plomería
          </button>
        </div>
      </div>
    </section>
    {/if}

    <!-- Main B2B Products Grid -->
    <main class="b2b-main">
      <div class="catalog-grid">
        {#each filteredCatalog as prod}
          {@const inQuote = quoteLines.find(l => l.product.id === prod.id)}
          <div class="b2b-card">
            <!-- Top Image & Quick Badges -->
            <div class="card-visual" style="background-image: url('{prod.imageUrl}')">
              <div class="visual-glass-header">
                <span class="sku-badge">{prod.sku}</span>
                <span class="stock-badge">
                  <Boxes size={12} /> Stock: {prod.stockAvailable} u.
                </span>
              </div>
            </div>

            <!-- Content -->
            <div class="card-body">
              <h3 class="prod-title">{prod.name}</h3>
              <p class="prod-desc">{prod.description}</p>
              
              <div class="packaging-row">
                <span class="pkg-label">Presentación:</span>
                <span class="pkg-val">{prod.packaging} · Min: {prod.minOrderQty} u.</span>
              </div>

              <!-- Price Tiers Matrix -->
              {#if on('escala')}
              <div class="tiers-matrix">
                <div class="matrix-head">ESCALA DE PRECIOS POR VOLUMEN</div>
                <div class="tiers-row">
                  {#each prod.priceTiers as tier}
                    <div class="tier-cell">
                      <span class="t-min">Desde {tier.minQty} u.</span>
                      <span class="t-price">${tier.unitPrice.toFixed(2)}</span>
                      <span class="t-disc">-{tier.discountPct}%</span>
                    </div>
                  {/each}
                </div>
              </div>
              {/if}
            </div>

            <!-- Card Actions -->
            <div class="card-footer">
              {#if on('ficha')}
              <button
                type="button"
                class="btn-spec-sheet"
                onclick={() => (selectedDetailProduct = prod)}
              >
                <FileSpreadsheet size={15} />
                <span>Ficha Técnica</span>
              </button>
              {/if}

              <button
                type="button"
                class="btn-add-quote"
                onclick={() => addProductToQuote(prod, prod.minOrderQty)}
              >
                <Plus size={16} />
                <span>{inQuote ? 'Agregar más' : 'Cotizar Mayoreo'}</span>
              </button>
            </div>
          </div>
        {/each}
      </div>
    </main>
  {/if}

  <!-- Modal Ficha Técnica -->
  {#if on('ficha') && selectedDetailProduct}
    <div class="modal-overlay" role="presentation" onclick={() => (selectedDetailProduct = null)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="spec-modal" role="dialog" aria-modal="true" tabindex="-1" onclick={e => e.stopPropagation()}>
        <div class="modal-head">
          <div>
            <span class="modal-sku">{selectedDetailProduct.sku}</span>
            <h2 class="modal-title">{selectedDetailProduct.name}</h2>
          </div>
          <button type="button" class="btn-close-modal" onclick={() => (selectedDetailProduct = null)}>
            <X size={20} />
          </button>
        </div>

        <div class="modal-body">
          <div class="modal-banner-img" style="background-image: url('{selectedDetailProduct.imageUrl}')"></div>

          <div class="specs-table-box">
            <h4>Especificaciones Industriales:</h4>
            <div class="spec-grid">
              <div class="spec-item">
                <span class="s-k">Marca:</span>
                <span class="s-v">{selectedDetailProduct.specSheet.brand}</span>
              </div>
              <div class="spec-item">
                <span class="s-k">Material / Composición:</span>
                <span class="s-v">{selectedDetailProduct.specSheet.material}</span>
              </div>
              <div class="spec-item">
                <span class="s-k">País de Origen / Norma:</span>
                <span class="s-v">{selectedDetailProduct.specSheet.origin}</span>
              </div>
              <div class="spec-item">
                <span class="s-k">Garantía Corporativa:</span>
                <span class="s-v">{selectedDetailProduct.specSheet.warranty}</span>
              </div>
            </div>
          </div>

          <div class="modal-order-min">
            <span>Empaque de distribución: <strong>{selectedDetailProduct.packaging}</strong></span>
            <span>Mínimo de orden: <strong>{selectedDetailProduct.minOrderQty} unidades</strong></span>
          </div>
        </div>

        <div class="modal-foot">
          <button
            type="button"
            class="btn-modal-add"
            onclick={() => {
              if (selectedDetailProduct) {
                addProductToQuote(selectedDetailProduct, selectedDetailProduct.minOrderQty);
                selectedDetailProduct = null;
              }
            }}
          >
            <Plus size={16} />
            <span>Agregar lote mínimo a la cotización ({selectedDetailProduct.minOrderQty} u.)</span>
          </button>
        </div>
      </div>
    </div>
  {/if}

  <!-- Quote Drawer (Panel lateral de cotización) -->
  {#if isQuoteDrawerOpen}
    <div class="drawer-overlay" role="presentation" onclick={() => (isQuoteDrawerOpen = false)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="drawer-panel" role="dialog" aria-modal="true" tabindex="-1" onclick={e => e.stopPropagation()}>
        <div class="drawer-head">
          <div class="drawer-title-group">
            <FileText size={20} />
            <h3>Cotización de Mayoreo B2B</h3>
          </div>
          <button type="button" class="btn-close" onclick={() => (isQuoteDrawerOpen = false)}>
            <X size={20} />
          </button>
        </div>

        {#if quoteLines.length === 0}
          <div class="empty-drawer">
            <Boxes size={40} color="var(--muted)" />
            <h4>Tu lista de cotización está vacía</h4>
            <p>Selecciona productos del catálogo para armar tu pedido mayorista con precios por volumen.</p>
          </div>
        {:else}
          <form class="drawer-body" onsubmit={handleSendQuote}>
            <div class="lines-list">
              {#each quoteLines as line}
                {@const { price, discountPct } = getEffectivePrice(line.product, line.quantity)}
                <div class="quote-item-card">
                  <div class="item-head">
                    <div>
                      <span class="item-sku">{line.product.sku}</span>
                      <h4 class="item-name">{line.product.name}</h4>
                    </div>
                    <button
                      type="button"
                      class="btn-remove"
                      onclick={() => removeLine(line.product.id)}
                    >
                      <Trash2 size={15} />
                    </button>
                  </div>

                  <div class="item-tier-applied">
                    <span>Precio escala: <strong>${price.toFixed(2)}</strong> c/u (-{discountPct}%)</span>
                    <span>Subtotal: <strong>${(price * line.quantity).toFixed(2)}</strong></span>
                  </div>

                  <!-- Volume adjustment control -->
                  <div class="volume-control">
                    <span class="vol-label">Unidades:</span>
                    <div class="qty-stepper">
                      <button
                        type="button"
                        class="btn-step"
                        onclick={() => updateLineQty(line.product.id, line.quantity - line.product.minOrderQty)}
                      >
                        <Minus size={14} />
                      </button>
                      <input
                        type="number"
                        min={line.product.minOrderQty}
                        step={line.product.minOrderQty}
                        bind:value={line.quantity}
                        class="qty-input"
                      />
                      <button
                        type="button"
                        class="btn-step"
                        onclick={() => updateLineQty(line.product.id, line.quantity + line.product.minOrderQty)}
                      >
                        <Plus size={14} />
                      </button>
                    </div>
                  </div>
                </div>
              {/each}
            </div>

            <!-- Company Form Data -->
            <div class="company-form">
              <h4>Datos de la Empresa para la Cotización</h4>

              <div class="form-grid">
                <div class="field">
                  <label for="co-name" class="label">Razón Social / Nombre Comercial *</label>
                  <input
                    id="co-name"
                    type="text"
                    required
                    placeholder="Ej. Construcciones del Norte S.A. de C.V."
                    bind:value={companyName}
                  />
                </div>

                <div class="field">
                  <label for="co-rfc" class="label">RFC / ID Fiscal (opcional)</label>
                  <input
                    id="co-rfc"
                    type="text"
                    placeholder="CNO120415XXX"
                    bind:value={rfcTaxId}
                  />
                </div>

                <div class="field">
                  <label for="co-contact" class="label">Contacto Responsable *</label>
                  <input
                    id="co-contact"
                    type="text"
                    required
                    placeholder="Ing. Fernando Gómez"
                    bind:value={contactName}
                  />
                </div>

                <div class="field">
                  <label for="co-email" class="label">Correo Corporativo *</label>
                  <input
                    id="co-email"
                    type="email"
                    required
                    placeholder="compras@construcciones.com"
                    bind:value={contactEmail}
                  />
                </div>

                <div class="field">
                  <label for="co-phone" class="label">Teléfono / WhatsApp *</label>
                  <input
                    id="co-phone"
                    type="tel"
                    required
                    placeholder="81 8345 6789"
                    bind:value={contactPhone}
                  />
                </div>

                <div class="field">
                  <label for="co-city" class="label">Ciudad de Entrega / Destino</label>
                  <input
                    id="co-city"
                    type="text"
                    placeholder="Monterrey, N.L."
                    bind:value={deliveryCity}
                  />
                </div>
              </div>

              <div class="field">
                <label for="co-notes" class="label">Instrucciones o Condiciones de Entrega:</label>
                <textarea
                  id="co-notes"
                  rows="2"
                  placeholder="Requerimiento de maniobra, factura crédito a 30 días, etc."
                  bind:value={quoteNotes}
                ></textarea>
              </div>
            </div>

            <!-- Drawer Footer Summary -->
            <div class="drawer-foot">
              <div class="totals-box">
                <div class="row">
                  <span>Subtotal Volumen:</span>
                  <span>${quoteSubtotal.toLocaleString('es-MX', { minimumFractionDigits: 2 })} MXN</span>
                </div>
                <div class="row">
                  <span>IVA Trasladado (16%):</span>
                  <span>${quoteTax.toLocaleString('es-MX', { minimumFractionDigits: 2 })} MXN</span>
                </div>
                <div class="row grand">
                  <span>Total Formal:</span>
                  <span>${quoteTotal.toLocaleString('es-MX', { minimumFractionDigits: 2 })} MXN</span>
                </div>
              </div>

              <button type="submit" class="btn-submit-b2b">
                <Send size={16} />
                <span>Solicitar Cotización Formal en PDF</span>
              </button>
            </div>
          </form>
        {/if}
      </div>
    </div>
  {/if}
</div>

<style>
  .b2b-layout {
    min-height: 100vh;
    background: var(--paper);
    color: var(--ink);
    font-family: var(--font);
  }
  .brand-logo-img { width: 100%; height: 100%; object-fit: cover; border-radius: inherit; }

  /* Header */
  .b2b-header {
    background: var(--surface);
    border-bottom: 2px solid var(--ink);
    padding: 14px 24px;
    position: sticky;
    top: 0;
    z-index: 30;
  }
  .header-inner {
    max-width: 1280px;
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

  .b2b-brand {
    display: flex;
    align-items: center;
    gap: 12px;
  }
  .b2b-logo {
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
  .brand-row {
    display: flex;
    align-items: center;
    gap: 8px;
  }
  .brand-name {
    font-size: 16px;
    font-weight: 900;
    letter-spacing: -0.3px;
  }
  .badge-enterprise {
    font-size: 9.5px;
    font-weight: 800;
    background: color-mix(in srgb, var(--accent) 14%, var(--surface));
    color: var(--accent);
    border: 1.5px solid var(--ink);
    padding: 2px 6px;
    border-radius: 4px;
  }
  .brand-sub {
    font-size: 12px;
    color: var(--muted);
    margin: 2px 0 0;
  }

  .btn-quote-cart {
    padding: 9px 18px;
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
  .btn-quote-cart:hover {
    background: var(--ink);
  }
  .quote-pill {
    background: #fde047;
    color: var(--ink);
    font-size: 12px;
    font-weight: 900;
    font-family: var(--font-mono, monospace);
    padding: 2px 6px;
    border-radius: 4px;
  }

  /* Toolbar */
  .toolbar-section {
    background: var(--surface);
    border-bottom: 2px solid var(--ink);
    padding: 16px 24px;
  }
  .toolbar-inner {
    max-width: 1280px;
    margin: 0 auto;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 16px;
    flex-wrap: wrap;
  }
  .search-wrap {
    position: relative;
    flex: 1;
    max-width: 460px;
    display: flex;
    align-items: center;
  }
  :global(.search-ico) {
    position: absolute;
    left: 12px;
    color: var(--muted);
  }
  .search-wrap input {
    width: 100%;
    padding: 10px 14px 10px 38px;
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-size: 13.5px;
    background: var(--paper);
  }
  .filter-chips {
    display: flex;
    gap: 8px;
    flex-wrap: wrap;
  }
  .chip-btn {
    padding: 8px 14px;
    background: var(--surface);
    border: 2px solid var(--line);
    border-radius: 4px;
    font-weight: 800;
    font-size: 12.5px;
    cursor: pointer;
    transition: all 0.15s ease;
  }
  .chip-btn:hover {
    border-color: var(--ink);
  }
  .chip-btn.active {
    background: var(--ink);
    color: var(--paper);
    border-color: var(--ink);
    box-shadow: 2px 2px 0px var(--muted);
  }

  /* Main Grid */
  .b2b-main {
    max-width: 1280px;
    margin: 32px auto;
    padding: 0 24px 80px;
  }
  .catalog-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(360px, 1fr));
    gap: 28px;
  }

  /* Card */
  .b2b-card {
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 6px;
    box-shadow: 4px 4px 0px var(--ink);
    display: flex;
    flex-direction: column;
    overflow: hidden;
    transition: transform 0.15s ease, box-shadow 0.15s ease;
  }
  .b2b-card:hover {
    transform: translateY(-2px);
    box-shadow: 6px 6px 0px var(--ink);
  }

  .card-visual {
    height: 180px;
    background-size: cover;
    background-position: center;
    border-bottom: 2px solid var(--ink);
    position: relative;
  }
  .visual-glass-header {
    background: rgba(15, 23, 42, 0.75);
    backdrop-filter: blur(6px);
    padding: 8px 12px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    border-bottom: 1px solid rgba(255,255,255,0.2);
  }
  .sku-badge {
    font-family: var(--font-mono, monospace);
    font-size: 11px;
    font-weight: 800;
    color: #fde047;
  }
  .stock-badge {
    display: flex;
    align-items: center;
    gap: 4px;
    font-size: 11px;
    color: var(--paper);
    font-weight: 700;
  }

  .card-body {
    padding: 18px 20px;
    flex: 1;
    display: flex;
    flex-direction: column;
  }
  .prod-title {
    font-size: 15.5px;
    font-weight: 800;
    line-height: 1.35;
    margin-bottom: 8px;
    color: var(--ink);
  }
  .prod-desc {
    font-size: 12.5px;
    color: var(--muted);
    line-height: 1.45;
    margin-bottom: 14px;
    flex: 1;
  }

  .packaging-row {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 1px solid var(--line);
    border-radius: 4px;
    padding: 6px 10px;
    font-size: 11.5px;
    display: flex;
    justify-content: space-between;
    margin-bottom: 14px;
  }
  .pkg-label {
    font-weight: 700;
    color: var(--muted);
  }
  .pkg-val {
    font-weight: 800;
    color: var(--ink);
  }

  /* Matrix */
  .tiers-matrix {
    border: 1.5px solid var(--ink);
    border-radius: 4px;
    background: var(--surface);
    overflow: hidden;
  }
  .matrix-head {
    background: var(--ink);
    color: var(--paper);
    font-size: 10px;
    font-weight: 900;
    letter-spacing: 0.06em;
    padding: 4px 8px;
    text-align: center;
  }
  .tiers-row {
    display: grid;
    grid-template-columns: repeat(3, 1fr);
  }
  .tier-cell {
    padding: 8px 4px;
    display: flex;
    flex-direction: column;
    align-items: center;
    text-align: center;
    border-right: 1px solid var(--line);
  }
  .tier-cell:last-child {
    border-right: none;
  }
  .t-min {
    font-size: 10.5px;
    color: var(--muted);
    font-weight: 700;
  }
  .t-price {
    font-size: 13.5px;
    font-weight: 900;
    font-family: var(--font-mono, monospace);
    color: var(--ink);
    margin: 2px 0;
  }
  .t-disc {
    font-size: 10px;
    font-weight: 800;
    color: #16a34a;
    background: #dcfce7;
    padding: 1px 4px;
    border-radius: 2px;
  }

  .card-footer {
    padding: 12px 20px 16px;
    border-top: 1px dashed var(--line);
    display: flex;
    gap: 8px;
  }
  .btn-spec-sheet {
    padding: 9px 12px;
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 700;
    font-size: 12.5px;
    display: flex;
    align-items: center;
    gap: 6px;
    cursor: pointer;
  }
  .btn-spec-sheet:hover {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
  }
  .btn-add-quote {
    flex: 1;
    padding: 9px 14px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 800;
    font-size: 13px;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 6px;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--muted);
  }
  .btn-add-quote:hover {
    background: var(--ink);
    transform: translate(-1px, -1px);
    box-shadow: 3px 3px 0px var(--ink);
  }

  /* Spec Modal */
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
  .spec-modal {
    width: 100%;
    max-width: 580px;
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 6px;
    box-shadow: 6px 6px 0px var(--ink);
    display: flex;
    flex-direction: column;
    max-height: 90vh;
    overflow-y: auto;
  }
  .modal-head {
    padding: 16px 20px;
    border-bottom: 2px solid var(--ink);
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
  }
  .modal-sku {
    font-family: var(--font-mono, monospace);
    font-size: 12px;
    font-weight: 800;
    color: var(--accent);
    background: color-mix(in srgb, var(--accent) 12%, var(--surface));
    padding: 2px 6px;
    border-radius: 4px;
    border: 1px solid color-mix(in srgb, var(--accent) 40%, var(--surface));
  }
  .modal-title {
    font-size: 17px;
    font-weight: 800;
    margin: 6px 0 0;
  }
  .btn-close-modal {
    width: 32px;
    height: 32px;
    border: 2px solid var(--ink);
    border-radius: 4px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
  }

  .modal-body {
    padding: 20px;
    display: flex;
    flex-direction: column;
    gap: 16px;
  }
  .modal-banner-img {
    height: 180px;
    background-size: cover;
    background-position: center;
    border: 2px solid var(--ink);
    border-radius: 4px;
  }
  .specs-table-box {
    background: var(--paper);
    border: 1.5px solid var(--ink);
    border-radius: 4px;
    padding: 14px;
  }
  .specs-table-box h4 {
    font-size: 13px;
    font-weight: 800;
    margin-bottom: 10px;
  }
  .spec-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 10px;
  }
  .spec-item {
    display: flex;
    flex-direction: column;
    font-size: 12px;
  }
  .s-k {
    font-weight: 700;
    color: var(--muted);
  }
  .s-v {
    font-weight: 800;
    color: var(--ink);
  }
  .modal-order-min {
    display: flex;
    justify-content: space-between;
    font-size: 12px;
    background: #fef9c3;
    padding: 8px 12px;
    border: 1.5px solid #ca8a04;
    border-radius: 4px;
  }

  .modal-foot {
    padding: 16px 20px;
    border-top: 2px solid var(--ink);
  }
  .btn-modal-add {
    width: 100%;
    padding: 12px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 800;
    font-size: 13.5px;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    cursor: pointer;
  }

  /* Drawer */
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
    max-width: 480px;
    height: 100%;
    background: var(--surface);
    border-left: 2px solid var(--ink);
    display: flex;
    flex-direction: column;
    box-shadow: -4px 0px 0px var(--ink);
  }
  .drawer-head {
    padding: 16px 20px;
    border-bottom: 2px solid var(--ink);
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .drawer-title-group {
    display: flex;
    align-items: center;
    gap: 8px;
  }
  .drawer-title-group h3 {
    font-size: 16.5px;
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
  }

  .empty-drawer {
    flex: 1;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: 40px 24px;
    text-align: center;
    gap: 10px;
  }
  .empty-drawer h4 {
    font-size: 16px;
    font-weight: 800;
  }
  .empty-drawer p {
    font-size: 13px;
    color: var(--muted);
  }

  .drawer-body {
    flex: 1;
    display: flex;
    flex-direction: column;
    overflow-y: auto;
    padding: 20px;
    gap: 20px;
  }
  .lines-list {
    display: flex;
    flex-direction: column;
    gap: 12px;
  }
  .quote-item-card {
    background: var(--paper);
    border: 1.5px solid var(--ink);
    border-radius: 4px;
    padding: 12px;
  }
  .item-head {
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
    gap: 8px;
    margin-bottom: 8px;
  }
  .item-sku {
    font-family: var(--font-mono, monospace);
    font-size: 11px;
    font-weight: 800;
    color: var(--accent);
  }
  .item-name {
    font-size: 13px;
    font-weight: 800;
    margin-top: 2px;
  }
  .btn-remove {
    color: #ef4444;
    cursor: pointer;
  }
  .item-tier-applied {
    display: flex;
    justify-content: space-between;
    font-size: 12px;
    background: var(--surface);
    border: 1px solid var(--line);
    padding: 6px 8px;
    border-radius: 4px;
    margin-bottom: 10px;
  }
  .volume-control {
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .vol-label {
    font-size: 12px;
    font-weight: 700;
  }
  .qty-stepper {
    display: flex;
    align-items: center;
    border: 1.5px solid var(--ink);
    border-radius: 4px;
    background: var(--surface);
  }
  .btn-step {
    width: 28px;
    height: 28px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
  }
  .qty-input {
    width: 70px;
    border: none;
    text-align: center;
    font-weight: 800;
    font-family: var(--font-mono, monospace);
    font-size: 13px;
  }

  /* Form */
  .company-form {
    border-top: 2px dashed var(--line);
    padding-top: 16px;
    display: flex;
    flex-direction: column;
    gap: 10px;
  }
  .company-form h4 {
    font-size: 13.5px;
    font-weight: 800;
  }
  .form-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 10px;
  }
  .field {
    display: flex;
    flex-direction: column;
    gap: 4px;
  }
  .label {
    font-size: 11px;
    font-weight: 700;
    color: var(--muted);
  }
  .field input, .field textarea {
    padding: 8px 10px;
    border: 1.5px solid var(--ink);
    border-radius: 4px;
    font-size: 12.5px;
  }

  .drawer-foot {
    border-top: 2px solid var(--ink);
    padding-top: 16px;
  }
  .totals-box {
    background: var(--paper);
    border: 1.5px solid var(--line);
    border-radius: 4px;
    padding: 10px 12px;
    display: flex;
    flex-direction: column;
    gap: 4px;
    margin-bottom: 12px;
  }
  .totals-box .row {
    display: flex;
    justify-content: space-between;
    font-size: 12.5px;
  }
  .totals-box .row.grand {
    border-top: 1px solid var(--line);
    padding-top: 6px;
    margin-top: 2px;
    font-size: 15px;
    font-weight: 900;
  }
  .btn-submit-b2b {
    width: 100%;
    padding: 12px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: 4px;
    font-weight: 800;
    font-size: 13.5px;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    cursor: pointer;
    box-shadow: 3px 3px 0px var(--muted);
  }
  .btn-submit-b2b:hover {
    background: var(--ink);
    transform: translate(-1px, -1px);
    box-shadow: 4px 4px 0px var(--ink);
  }

  /* Success Screen */
  .success-wrap {
    max-width: 680px;
    margin: 40px auto;
    padding: 0 24px;
  }
  .success-box {
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 6px;
    box-shadow: 6px 6px 0px var(--ink);
    padding: 32px 24px;
    text-align: center;
  }
  .success-icon-box {
    margin-bottom: 12px;
  }
  .badge-sent {
    display: inline-block;
    background: #dcfce7;
    color: #166534;
    border: 1.5px solid #16a34a;
    font-size: 10.5px;
    font-weight: 900;
    padding: 3px 10px;
    border-radius: 20px;
    margin-bottom: 8px;
  }
  .success-box h2 {
    font-size: 24px;
    font-weight: 900;
    margin-bottom: 4px;
  }
  .co-info {
    font-size: 13px;
    color: var(--ink);
    margin-bottom: 8px;
  }
  .desc {
    font-size: 13px;
    color: var(--muted);
    margin-bottom: 24px;
  }

  .quote-table-summary {
    background: var(--paper);
    border: 2px solid var(--ink);
    border-radius: 4px;
    text-align: left;
    margin-bottom: 24px;
    overflow: hidden;
  }
  .table-head-row {
    background: var(--ink);
    color: var(--paper);
    display: grid;
    grid-template-columns: 2fr 1fr 1fr 1fr;
    padding: 8px 12px;
    font-size: 11px;
    font-weight: 800;
  }
  .table-body {
    display: flex;
    flex-direction: column;
  }
  .table-row {
    display: grid;
    grid-template-columns: 2fr 1fr 1fr 1fr;
    padding: 10px 12px;
    border-bottom: 1px dashed var(--line);
    font-size: 12px;
    align-items: center;
  }
  .col-sku-name {
    display: flex;
    flex-direction: column;
  }
  .col-sku-name strong {
    font-family: var(--font-mono, monospace);
    font-size: 11px;
  }
  .col-qty, .col-price, .col-subtotal {
    font-weight: 700;
  }
  .col-subtotal {
    font-weight: 900;
    font-family: var(--font-mono, monospace);
  }

  .table-foot-totals {
    padding: 12px;
    background: var(--surface);
    border-top: 2px solid var(--ink);
    display: flex;
    flex-direction: column;
    gap: 4px;
  }
  .foot-row {
    display: flex;
    justify-content: space-between;
    font-size: 12.5px;
  }
  .foot-row.grand {
    font-size: 15px;
    font-weight: 900;
    border-top: 1px solid var(--line);
    padding-top: 6px;
    margin-top: 2px;
  }

  .success-acts {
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
  }

  @media (max-width: 900px) {
    .b2b-header {
      padding: 12px 16px;
    }
    .header-inner {
      flex-direction: column;
      align-items: stretch;
      gap: 12px;
    }
    .btn-quote-cart {
      width: 100%;
      justify-content: center;
    }
    .toolbar-section {
      padding: 12px 16px;
    }
    .toolbar-inner {
      flex-direction: column;
      align-items: stretch;
      gap: 12px;
    }
    .search-wrap {
      max-width: none;
      width: 100%;
    }
    .filter-chips {
      overflow-x: auto;
      flex-wrap: nowrap;
      padding-bottom: 4px;
      -webkit-overflow-scrolling: touch;
    }
    .chip-btn {
      flex-shrink: 0;
      white-space: nowrap;
    }
    .b2b-main {
      padding: 20px 16px 48px;
    }
    .catalog-grid {
      grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
      gap: 16px;
    }
    .table-head-row, .table-row {
      grid-template-columns: 1.5fr 1fr 1fr 1fr;
      font-size: 11px;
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
    .b2b-brand {
      width: 100%;
    }
    .catalog-grid {
      grid-template-columns: 1fr;
    }
    .drawer-panel {
      max-width: 100%;
      border-left: none;
    }
    .spec-modal {
      max-height: 94vh;
      border-radius: 4px;
    }
    .modal-overlay {
      padding: 10px;
    }
    .spec-grid {
      grid-template-columns: 1fr;
    }
    .form-grid {
      grid-template-columns: 1fr;
    }
    .table-head-row, .table-row {
      grid-template-columns: 1fr 1fr;
      gap: 6px;
    }
    .col-price {
      display: none;
    }
    .success-wrap {
      padding: 0 12px;
    }
  }
</style>
