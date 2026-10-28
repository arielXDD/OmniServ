<script lang="ts">
  import {
    ArrowLeft,
    User,
    Receipt,
    Coins,
    FileText,
    Download,
    Calendar,
    CheckCircle2,
    Clock,
    AlertCircle,
    Building2,
    Mail,
    Phone,
    CreditCard,
    ChevronRight,
    Search,
    Filter,
    ShieldCheck,
    Store,
    Sparkles,
    Eye,
    X,
    TrendingUp,
    ExternalLink,
    HelpCircle,
    ArrowUpRight
  } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  interface Props {
    tenantName?: string;
    onBack?: () => void;
    onClosePortal?: () => void;
  }

  let { tenantName = 'OmniServ Club & Portal Cliente', onBack, onClosePortal }: Props = $props();

  function handleExit() {
    if (onBack) onBack();
    else if (onClosePortal) onClosePortal();
  }

  // --- Personalización de plantilla ---
  const featureCatalog = [
    { id: 'metricas', label: 'Tarjetas de métricas' },
    { id: 'facturacion', label: 'Pestaña de facturación CFDI' },
    { id: 'puntos', label: 'Pestaña de monedero y puntos' },
    { id: 'perfil', label: 'Pestaña de datos fiscales' },
  ];
  const storageKey = 'omniserv.plantilla.portal-cliente';
  const defaultLook: Look = {
    font: 'sans', palette: 'indigo', ink: 'var(--ink)', paper: '#f8fafc', accent: 'var(--accent)',
    radius: 4, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'suave',
    businessName: tenantName, tagline: 'Portal de autogestión de compras, facturas electrónicas y monedero de lealtad',
    logo: '', cover: '',
    features: { metricas: true, facturacion: true, puntos: true, perfil: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  // Datos simulados del cliente logueado
  let clientProfile = $state({
    name: 'Ing. Alejandro Morales Vega',
    clientCode: 'CLI-882910',
    email: 'alejandro.morales@innovacion.mx',
    phone: '+52 (55) 4192-8830',
    rfc: 'MOVA850612HT3',
    regime: '612 - Personas Físicas con Actividades Empresariales',
    cfdiUsage: 'G03 - Gastos en general',
    memberSince: 'Marzo 2024',
    tier: 'Nivel Oro (Gold Member)',
    loyaltyPoints: 3450,
    pointsValueMXN: 345.00,
    walletBalance: 1200.00
  });

  // Pestaña activa
  let activeTab = $state<'historial' | 'puntos' | 'facturacion' | 'perfil'>('historial');
  let selectedTicketModal = $state<any | null>(null);
  let toastMsg = $state<string | null>(null);
  let invoiceSearchQuery = $state('');

  function showToast(msg: string) {
    toastMsg = msg;
    setTimeout(() => {
      toastMsg = null;
    }, 3500);
  }

  // Historial de compras / tickets
  const purchaseHistory = [
    {
      id: 'TCK-2024-0984',
      date: '2026-09-18 14:32',
      branch: 'OmniServ Sucursal Matriz Norte',
      paymentMethod: 'Tarjeta de Débito (Visa **** 4920)',
      total: 4779.00,
      status: 'Completado',
      invoiced: true,
      uuidFiscal: '9F8B2C4E-71A2-4D39-9B81-562F9C0184A2',
      earnedPoints: 238,
      items: [
        { name: 'Rotomartillo Inalámbrico 20V Max XR Brushless', sku: 'TAL-DEW-20V', qty: 1, price: 3499.00 },
        { name: 'Juego Balatas Cerámicas Delanteras Premium', sku: 'BAL-BREM-CER', qty: 1, price: 1280.00 }
      ]
    },
    {
      id: 'TCK-2024-0912',
      date: '2026-09-02 11:15',
      branch: 'OmniServ Centro & Mostrador Express',
      paymentMethod: 'Efectivo en Caja',
      total: 1830.00,
      status: 'Completado',
      invoiced: true,
      uuidFiscal: '3A1C9D88-5F02-4A73-A338-72DF8012A9E1',
      earnedPoints: 91,
      items: [
        { name: 'Aceite Motor 100% Sintético 5W-30 (Garrafa 5L)', sku: 'ACE-SYN-5W30', qty: 1, price: 940.00 },
        { name: 'Luminario Suburbano Solar LED 60W', sku: 'PAN-LED-60W', qty: 1, price: 890.00 }
      ]
    },
    {
      id: 'TCK-2024-0845',
      date: '2026-08-20 17:48',
      branch: 'OmniServ Tienda Online (Entrega a Domicilio)',
      paymentMethod: 'Transferencia SPEI',
      total: 2850.00,
      status: 'Completado',
      invoiced: false,
      uuidFiscal: null,
      earnedPoints: 142,
      items: [
        { name: 'Bomba Sumergible de Agua Limpia 1 HP Acero Inox', sku: 'BOM-SUM-1HP', qty: 1, price: 2850.00 }
      ]
    },
    {
      id: 'TCK-2024-0730',
      date: '2026-07-14 09:20',
      branch: 'OmniServ Taller Mecánico Especializado',
      paymentMethod: 'Tarjeta de Crédito (Mastercard **** 8114)',
      total: 3600.00,
      status: 'Completado',
      invoiced: true,
      uuidFiscal: 'C78F90A1-33B2-45EF-B900-112233445566',
      earnedPoints: 180,
      items: [
        { name: 'Servicio Mayor de Afinación y Cambio de Frenos', sku: 'SRV-AFIN-MAYOR', qty: 1, price: 3600.00 }
      ]
    }
  ];

  // Movimientos del monedero / puntos
  const pointsHistory = [
    { date: '18 Sep 2026', concept: 'Compra en Mostrador Norte (TCK-2024-0984)', type: 'earn', pts: 238 },
    { date: '10 Sep 2026', concept: 'Canje de descuento en tienda en línea', type: 'spend', pts: -500 },
    { date: '02 Sep 2026', concept: 'Compra en Sucursal Centro (TCK-2024-0912)', type: 'earn', pts: 91 },
    { date: '20 Ago 2026', concept: 'Compra Tienda Web (TCK-2024-0845)', type: 'earn', pts: 142 },
    { date: '01 Ago 2026', concept: 'Bonificación por Aniversario OmniServ', type: 'earn', pts: 1000 }
  ];

  function downloadCfdi(type: 'pdf' | 'xml', uuid: string) {
    showToast(`Descargando comprobante ${type.toUpperCase()} para UUID: ${uuid.substring(0, 8)}...`);
  }

  function requestNewInvoice(ticketId: string) {
    showToast(`Solicitud de factura enviada para ticket ${ticketId}. Tu CFDI 4.0 llegará al correo registrado.`);
  }

  const filteredTickets = $derived(
    purchaseHistory.filter(t => {
      if (!invoiceSearchQuery.trim()) return true;
      return t.id.toLowerCase().includes(invoiceSearchQuery.toLowerCase()) ||
        t.branch.toLowerCase().includes(invoiceSearchQuery.toLowerCase()) ||
        t.items.some(i => i.name.toLowerCase().includes(invoiceSearchQuery.toLowerCase()));
    })
  );
</script>

<div class="account-root" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar portal del cliente" />
  <!-- Toast flotante -->
  {#if toastMsg}
    <div class="toast-floating">
      <CheckCircle2 size={18} />
      <span>{toastMsg}</span>
    </div>
  {/if}

  <!-- Header / Navigation Bar -->
  <header class="account-header">
    <div class="account-container header-inner">
      <div class="header-left">
        <button type="button" class="btn-back" onclick={handleExit} title="Volver al Catálogo de Plantillas">
          <ArrowLeft size={18} />
          <span>Volver al Catálogo</span>
        </button>
        <div class="tenant-branding">
          <div class="brand-badge">
            {#if look.logo}<img src={look.logo} alt="Logo" class="brand-logo-img" />{:else}<User size={20} />{/if}
          </div>
          <div>
            <div class="badge-title-row">
              <h1 class="store-title">{look.businessName || tenantName}</h1>
              <span class="user-pill">
                <ShieldCheck size={13} />
                SESIÓN ACTIVA
              </span>
            </div>
            <p class="store-subtitle">{look.tagline}</p>
          </div>
        </div>
      </div>

      <div class="header-right">
        <div class="client-mini-card">
          <div class="client-avatar">
            <span>AM</span>
          </div>
          <div class="client-quick-info">
            <strong>{clientProfile.name}</strong>
            <span class="tier-tag">{clientProfile.tier}</span>
          </div>
        </div>
      </div>
    </div>
  </header>

  <!-- Resumen de Tarjetas Métricas Superiores -->
  {#if on('metricas')}
  <section class="metrics-bar">
    <div class="account-container metrics-grid">
      <div class="metric-card">
        <div class="metric-icon-box gold">
          <Coins size={22} />
        </div>
        <div class="metric-content">
          <span class="metric-label">Puntos de Lealtad Acumulados:</span>
          <strong class="metric-val">{clientProfile.loyaltyPoints} pts</strong>
          <span class="metric-sub">Equivalente a ${clientProfile.pointsValueMXN.toFixed(2)} MXN en compras</span>
        </div>
      </div>

      <div class="metric-card">
        <div class="metric-icon-box green">
          <CreditCard size={22} />
        </div>
        <div class="metric-content">
          <span class="metric-label">Monedero Electrónico OmniServ:</span>
          <strong class="metric-val">${clientProfile.walletBalance.toFixed(2)} MXN</strong>
          <span class="metric-sub">Saldo a favor disponible para aplicar en caja</span>
        </div>
      </div>

      <div class="metric-card">
        <div class="metric-icon-box blue">
          <Receipt size={22} />
        </div>
        <div class="metric-content">
          <span class="metric-label">Compras Realizadas (Año 2026):</span>
          <strong class="metric-val">{purchaseHistory.length} Tickets</strong>
          <span class="metric-sub">Total facturado: $13,059.00 MXN</span>
        </div>
      </div>
    </div>
  </section>
  {/if}

  <!-- Pestañas de Navegación del Portal -->
  <main class="account-container main-content">
    <div class="nav-tabs-wrapper">
      <button
        type="button"
        class="tab-button"
        class:active={activeTab === 'historial'}
        onclick={() => (activeTab = 'historial')}
      >
        <Receipt size={17} />
        <span>Historial de Compras & Tickets</span>
      </button>

      {#if on('facturacion')}
      <button
        type="button"
        class="tab-button"
        class:active={activeTab === 'facturacion'}
        onclick={() => (activeTab = 'facturacion')}
      >
        <FileText size={17} />
        <span>Facturación CFDI 4.0</span>
      </button>
      {/if}

      {#if on('puntos')}
      <button
        type="button"
        class="tab-button"
        class:active={activeTab === 'puntos'}
        onclick={() => (activeTab = 'puntos')}
      >
        <Coins size={17} />
        <span>Monedero & Puntos Club</span>
      </button>
      {/if}

      {#if on('perfil')}
      <button
        type="button"
        class="tab-button"
        class:active={activeTab === 'perfil'}
        onclick={() => (activeTab = 'perfil')}
      >
        <User size={17} />
        <span>Datos Fiscales & Perfil</span>
      </button>
      {/if}
    </div>

    <!-- TAB 1: Historial de Compras -->
    {#if activeTab === 'historial'}
      <section class="tab-panel">
        <div class="panel-header">
          <div class="panel-title-box">
            <h2>Tus Compras & Tickets de Mostrador</h2>
            <p>Consulta el desglose de productos de cada visita, sucursal y comprobantes emitidos.</p>
          </div>
          <div class="search-ticket-box">
            <Search size={16} />
            <input
              type="text"
              bind:value={invoiceSearchQuery}
              placeholder="Buscar por folio, sucursal o artículo..."
            />
          </div>
        </div>

        <div class="tickets-table-container">
          <table class="brutalist-table">
            <thead>
              <tr>
                <th>Folio Ticket</th>
                <th>Fecha & Hora</th>
                <th>Sucursal / Canal</th>
                <th>Método de Pago</th>
                <th>Total (MXN)</th>
                <th>Puntos Ganados</th>
                <th>Acciones</th>
              </tr>
            </thead>
            <tbody>
              {#each filteredTickets as ticket}
                <tr>
                  <td>
                    <strong class="ticket-folio-text">{ticket.id}</strong>
                    {#if ticket.invoiced}
                      <span class="pill-facturado">FACTURADO</span>
                    {:else}
                      <span class="pill-pendiente">SIN FACTURAR</span>
                    {/if}
                  </td>
                  <td><span class="date-text"><Clock size={13} /> {ticket.date}</span></td>
                  <td><strong>{ticket.branch}</strong></td>
                  <td><span class="payment-method-tag">{ticket.paymentMethod}</span></td>
                  <td><strong class="price-val">${ticket.total.toFixed(2)}</strong></td>
                  <td>
                    <span class="pts-badge">+{ticket.earnedPoints} pts</span>
                  </td>
                  <td>
                    <div class="action-cell">
                      <button
                        type="button"
                        class="btn-view-ticket"
                        onclick={() => (selectedTicketModal = ticket)}
                      >
                        <Eye size={14} />
                        <span>Ver Ticket</span>
                      </button>
                    </div>
                  </td>
                </tr>
              {/each}
            </tbody>
          </table>
        </div>
      </section>
    {/if}

    <!-- TAB 2: Facturación CFDI 4.0 -->
    {#if on('facturacion') && activeTab === 'facturacion'}
      <section class="tab-panel">
        <div class="panel-header">
          <div class="panel-title-box">
            <h2>Comprobantes Fiscales Digitales (CFDI 4.0)</h2>
            <p>Descarga tus archivos PDF y XML timbrados ante el SAT o genera facturas de tickets pendientes.</p>
          </div>
        </div>

        <div class="fiscal-card-banner">
          <div class="fiscal-banner-info">
            <span class="rfc-badge">RFC: {clientProfile.rfc}</span>
            <h3>{clientProfile.name}</h3>
            <p>Régimen: <strong>{clientProfile.regime}</strong> | Uso CFDI: <strong>{clientProfile.cfdiUsage}</strong></p>
          </div>
          <button type="button" class="btn-edit-fiscal" onclick={() => (activeTab = 'perfil')}>
            <span>Modificar Datos Fiscales</span>
          </button>
        </div>

        <div class="invoices-list">
          {#each purchaseHistory as ticket}
            <div class="invoice-row-card">
              <div class="invoice-row-left">
                <div class="invoice-icon-box">
                  <FileText size={22} />
                </div>
                <div class="invoice-info-text">
                  <div class="invoice-title-line">
                    <strong>Factura por Compra {ticket.id}</strong>
                    <span class="invoice-date">{ticket.date}</span>
                  </div>
                  {#if ticket.uuidFiscal}
                    <span class="uuid-text">UUID: {ticket.uuidFiscal}</span>
                  {:else}
                    <span class="uuid-missing">Ticket pendiente de timbrado fiscal</span>
                  {/if}
                  <span class="invoice-amount">Importe Total: <strong>${ticket.total.toFixed(2)} MXN</strong></span>
                </div>
              </div>

              <div class="invoice-row-right">
                {#if ticket.invoiced && ticket.uuidFiscal}
                  <button
                    type="button"
                    class="btn-download-xml"
                    onclick={() => downloadCfdi('xml', ticket.uuidFiscal!)}
                  >
                    <Download size={14} />
                    <span>XML</span>
                  </button>
                  <button
                    type="button"
                    class="btn-download-pdf"
                    onclick={() => downloadCfdi('pdf', ticket.uuidFiscal!)}
                  >
                    <Download size={14} />
                    <span>PDF</span>
                  </button>
                {:else}
                  <button
                    type="button"
                    class="btn-generate-invoice"
                    onclick={() => requestNewInvoice(ticket.id)}
                  >
                    <Sparkles size={14} />
                    <span>Solicitar Factura Ahora</span>
                  </button>
                {/if}
              </div>
            </div>
          {/each}
        </div>
      </section>
    {/if}

    <!-- TAB 3: Monedero y Puntos Club -->
    {#if on('puntos') && activeTab === 'puntos'}
      <section class="tab-panel">
        <div class="panel-header">
          <div class="panel-title-box">
            <h2>Programa de Recompensas & Monedero OmniServ</h2>
            <p>Acumulas el 5% de todas tus compras en puntos canjeables en mostrador y tienda en línea.</p>
          </div>
        </div>

        <div class="rewards-hero">
          <div class="rewards-status-card">
            <span class="club-badge">PROGRAMA DE LEALTAD VIP</span>
            <h3>Tu Balance Actual</h3>
            <div class="points-hero-display">
              <span class="pts-big">{clientProfile.loyaltyPoints}</span>
              <span class="pts-label">PUNTOS CLUB</span>
            </div>
            <p class="money-equiv">= <strong>${clientProfile.pointsValueMXN.toFixed(2)} MXN</strong> disponibles para pagar compras</p>
            <div class="tier-progress-bar">
              <div class="tier-progress-fill" style="width: 75%;"></div>
            </div>
            <span class="tier-next-sub">Faltan 1,550 pts para subir al <strong>Nivel Platino</strong> (Beneficio: 8% en puntos y envíos gratis).</span>
          </div>

          <div class="rewards-benefits-card">
            <h3>Beneficios de tu Nivel Actual ({clientProfile.tier})</h3>
            <ul class="benefits-checklist">
              <li>
                <CheckCircle2 size={16} />
                <span>5% de cashback en puntos en todas tus compras de mostrador y web.</span>
              </li>
              <li>
                <CheckCircle2 size={16} />
                <span>Atención prioritaria y caja rápida de entrega express.</span>
              </li>
              <li>
                <CheckCircle2 size={16} />
                <span>Vigencia extendida de hasta 48 horas en pedidos de apartado sin pago anticipado.</span>
              </li>
              <li>
                <CheckCircle2 size={16} />
                <span>Acceso anticipado a promociones de temporada y liquidaciones de mayoreo.</span>
              </li>
            </ul>
          </div>
        </div>

        <div class="points-history-section">
          <h3>Historial de Movimientos de Puntos</h3>
          <div class="points-table-wrap">
            {#each pointsHistory as mv}
              <div class="points-row">
                <div class="points-row-left">
                  <span class="points-date">{mv.date}</span>
                  <strong>{mv.concept}</strong>
                </div>
                <div class="points-row-right">
                  <span class="pts-change" class:positive={mv.type === 'earn'} class:negative={mv.type === 'spend'}>
                    {mv.pts > 0 ? `+${mv.pts} pts` : `${mv.pts} pts`}
                  </span>
                </div>
              </div>
            {/each}
          </div>
        </div>
      </section>
    {/if}

    <!-- TAB 4: Datos Fiscales y Perfil -->
    {#if on('perfil') && activeTab === 'perfil'}
      <section class="tab-panel">
        <div class="panel-header">
          <div class="panel-title-box">
            <h2>Datos de Contacto & Facturación Fiscal</h2>
            <p>Mantén actualizada tu información fiscal para que tus facturas se emitan de forma automática.</p>
          </div>
        </div>

        <form
          class="profile-form-grid"
          onsubmit={(e) => {
            e.preventDefault();
            showToast('Tus datos de perfil y facturación se han actualizado correctamente.');
          }}
        >
          <div class="form-card">
            <h3>Datos de Contacto</h3>
            <div class="field-group">
              <label for="prof-name">Nombre Completo o Razón Social</label>
              <input id="prof-name" type="text" bind:value={clientProfile.name} required />
            </div>
            <div class="field-group">
              <label for="prof-email">Correo Electrónico</label>
              <input id="prof-email" type="email" bind:value={clientProfile.email} required />
            </div>
            <div class="field-group">
              <label for="prof-phone">Teléfono / WhatsApp</label>
              <input id="prof-phone" type="tel" bind:value={clientProfile.phone} required />
            </div>
          </div>

          <div class="form-card">
            <h3>Información Fiscal SAT (CFDI 4.0)</h3>
            <div class="field-group">
              <label for="prof-rfc">Registro Federal de Contribuyentes (RFC)</label>
              <input id="prof-rfc" type="text" bind:value={clientProfile.rfc} required />
            </div>
            <div class="field-group">
              <label for="prof-regime">Régimen Fiscal</label>
              <select id="prof-regime" bind:value={clientProfile.regime}>
                <option value="612 - Personas Físicas con Actividades Empresariales">612 - Personas Físicas con Actividades Empresariales</option>
                <option value="601 - General de Ley Personas Morales">601 - General de Ley Personas Morales</option>
                <option value="626 - Régimen Simplificado de Confianza (RESICO)">626 - Régimen Simplificado de Confianza (RESICO)</option>
                <option value="605 - Sueldos y Salarios e Ingresos Asimilados">605 - Sueldos y Salarios</option>
              </select>
            </div>
            <div class="field-group">
              <label for="prof-cfdi">Uso Predeterminado de CFDI</label>
              <select id="prof-cfdi" bind:value={clientProfile.cfdiUsage}>
                <option value="G03 - Gastos en general">G03 - Gastos en general</option>
                <option value="G01 - Adquisición de mercancías">G01 - Adquisición de mercancías</option>
                <option value="I08 - Otra maquinaria y equipo">I08 - Otra maquinaria y equipo</option>
                <option value="CP01 - Pagos">CP01 - Pagos</option>
              </select>
            </div>
          </div>

          <div class="form-full-action">
            <button type="submit" class="btn-save-profile">
              <CheckCircle2 size={16} />
              <span>Guardar Cambios de Perfil</span>
            </button>
          </div>
        </form>
      </section>
    {/if}
  </main>

  <!-- Modal Detalle de Ticket -->
  {#if selectedTicketModal}
    {@const ticket = selectedTicketModal}
    <div
      class="modal-backdrop"
      onclick={() => (selectedTicketModal = null)}
      onkeydown={(e) => { if (e.key === 'Escape') selectedTicketModal = null; }}
      role="presentation"
      tabindex="-1"
    >
      <div
        class="modal-receipt-card"
        onclick={(e) => e.stopPropagation()}
        onkeydown={(e) => e.stopPropagation()}
        role="dialog"
        aria-modal="true"
        tabindex="0"
      >
        <div class="receipt-header">
          <div class="receipt-header-top">
            <span class="store-brand-text">OMNISERV SERVICIOS INTEGRALES</span>
            <button type="button" class="btn-close-modal" onclick={() => (selectedTicketModal = null)}>
              <X size={18} />
            </button>
          </div>
          <h2>Ticket de Venta #{ticket.id}</h2>
          <p>{ticket.branch}</p>
          <span class="receipt-date">{ticket.date}</span>
        </div>

        <div class="receipt-body">
          <div class="receipt-table-head">
            <span>Artículo</span>
            <span>Cant.</span>
            <span>Importe</span>
          </div>

          <div class="receipt-items-list">
            {#each ticket.items as item}
              <div class="receipt-item-line">
                <div class="line-item-desc">
                  <strong>{item.name}</strong>
                  <span>SKU: {item.sku}</span>
                </div>
                <span class="line-qty">{item.qty}</span>
                <strong class="line-price">${(item.price * item.qty).toFixed(2)}</strong>
              </div>
            {/each}
          </div>

          <div class="receipt-totals-box">
            <div class="total-calc-line">
              <span>Subtotal:</span>
              <strong>${(ticket.total / 1.16).toFixed(2)}</strong>
            </div>
            <div class="total-calc-line">
              <span>IVA (16%):</span>
              <strong>${(ticket.total - ticket.total / 1.16).toFixed(2)}</strong>
            </div>
            <div class="total-calc-line main-total">
              <span>TOTAL PAGADO:</span>
              <strong>${ticket.total.toFixed(2)} MXN</strong>
            </div>
          </div>

          <div class="receipt-meta-info">
            <span>Método de pago: <strong>{ticket.paymentMethod}</strong></span>
            <span>Puntos abonados a tu cuenta: <strong>+{ticket.earnedPoints} pts</strong></span>
            {#if ticket.uuidFiscal}
              <span class="uuid-receipt-line">Folio Fiscal SAT: <strong>{ticket.uuidFiscal}</strong></span>
            {/if}
          </div>
        </div>

        <div class="receipt-actions">
          <button type="button" class="btn-print-ticket" onclick={() => window.print()}>
            <Receipt size={16} />
            <span>Imprimir Ticket</span>
          </button>
          {#if !ticket.invoiced}
            <button
              type="button"
              class="btn-modal-facturar"
              onclick={() => {
                requestNewInvoice(ticket.id);
                selectedTicketModal = null;
              }}
            >
              <FileText size={16} />
              <span>Facturar este Ticket</span>
            </button>
          {/if}
        </div>
      </div>
    </div>
  {/if}
</div>

<style>
  .account-root {
    min-height: 100vh;
    background-color: var(--paper);
    color: var(--ink);
    font-family: var(--font);
    padding-bottom: 60px;
  }
  .brand-logo-img { width: 100%; height: 100%; object-fit: cover; border-radius: inherit; }

  .account-container {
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
    border: 2px solid #000000;
    box-shadow: 4px 4px 0px #000000;
    display: flex;
    align-items: center;
    gap: 10px;
    font-size: 0.9rem;
    font-weight: 600;
    z-index: 1000;
  }

  /* Header */
  .account-header {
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

  .user-pill {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    background: #e0e7ff;
    color: #3730a3;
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

  .client-mini-card {
    display: flex;
    align-items: center;
    gap: 12px;
    background: var(--paper);
    border: 2px solid var(--ink);
    padding: 6px 12px;
    box-shadow: 2px 2px 0px var(--ink);
  }

  .client-avatar {
    width: 36px;
    height: 36px;
    background: var(--ink);
    color: var(--paper);
    font-size: 0.85rem;
    font-weight: 800;
    display: flex;
    align-items: center;
    justify-content: center;
  }

  .client-quick-info {
    display: flex;
    flex-direction: column;
  }

  .client-quick-info strong {
    font-size: 0.85rem;
  }

  .tier-tag {
    font-size: 0.7rem;
    font-weight: 800;
    color: #b45309;
  }

  /* Metrics Bar */
  .metrics-bar {
    background: var(--surface);
    border-bottom: 2px solid var(--line);
    padding: 20px 0;
  }

  .metrics-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(280px, 1fr));
    gap: 16px;
  }

  .metric-card {
    background: var(--paper);
    border: 2px solid var(--ink);
    box-shadow: 3px 3px 0px var(--ink);
    padding: 16px;
    display: flex;
    align-items: center;
    gap: 16px;
  }

  .metric-icon-box {
    width: 48px;
    height: 48px;
    border: 2px solid var(--ink);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
  }

  .metric-icon-box.gold {
    background: #fef08a;
    color: #854d0e;
  }

  .metric-icon-box.green {
    background: #dcfce7;
    color: #166534;
  }

  .metric-icon-box.blue {
    background: #dbeafe;
    color: #1e40af;
  }

  .metric-content {
    display: flex;
    flex-direction: column;
  }

  .metric-label {
    font-size: 0.75rem;
    font-weight: 700;
    color: var(--muted);
  }

  .metric-val {
    font-size: 1.3rem;
    font-weight: 900;
    font-family: monospace;
    color: var(--ink);
  }

  .metric-sub {
    font-size: 0.72rem;
    color: var(--muted);
  }

  /* Main Content */
  .main-content {
    margin-top: 24px;
  }

  .nav-tabs-wrapper {
    display: flex;
    gap: 10px;
    border-bottom: 3px solid var(--ink);
    padding-bottom: 0;
    overflow-x: auto;
  }

  .tab-button {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: var(--line);
    border: 2px solid var(--ink);
    border-bottom: none;
    padding: 12px 20px;
    font-size: 0.88rem;
    font-weight: 800;
    cursor: pointer;
    transition: all 0.15s ease;
    white-space: nowrap;
  }

  .tab-button:hover {
    background: var(--line);
  }

  .tab-button.active {
    background: var(--surface);
    color: var(--ink);
    padding-bottom: 14px;
    margin-bottom: -3px;
    border-bottom: 3px solid var(--surface);
    box-shadow: 0 -2px 0px var(--ink);
  }

  /* Tab Panel */
  .tab-panel {
    background: var(--surface);
    border: 3px solid var(--ink);
    border-top: none;
    box-shadow: 4px 4px 0px var(--ink);
    padding: 24px;
  }

  .panel-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 16px;
    margin-bottom: 20px;
    flex-wrap: wrap;
  }

  .panel-title-box h2 {
    margin: 0;
    font-size: 1.25rem;
    font-weight: 800;
  }

  .panel-title-box p {
    margin: 4px 0 0 0;
    font-size: 0.82rem;
    color: var(--muted);
  }

  .search-ticket-box {
    display: flex;
    align-items: center;
    gap: 8px;
    background: var(--paper);
    border: 2px solid var(--ink);
    padding: 8px 12px;
    min-width: 280px;
  }

  .search-ticket-box input {
    border: none;
    background: transparent;
    font-size: 0.85rem;
    font-weight: 600;
    outline: none;
    width: 100%;
  }

  /* Brutalist Table */
  .tickets-table-container {
    overflow-x: auto;
  }

  .brutalist-table {
    width: 100%;
    border-collapse: collapse;
    text-align: left;
    font-size: 0.85rem;
  }

  .brutalist-table th {
    background: var(--ink);
    color: var(--paper);
    padding: 12px 14px;
    font-size: 0.75rem;
    font-weight: 800;
    text-transform: uppercase;
    border: 1px solid var(--ink);
  }

  .brutalist-table td {
    padding: 12px 14px;
    border: 1px solid var(--line);
    background: var(--surface);
  }

  .brutalist-table tr:nth-child(even) td {
    background: var(--paper);
  }

  .ticket-folio-text {
    font-family: monospace;
    font-size: 0.9rem;
    display: block;
  }

  .pill-facturado {
    display: inline-block;
    background: #dcfce7;
    color: #166534;
    border: 1px solid #16a34a;
    font-size: 0.65rem;
    font-weight: 800;
    padding: 1px 4px;
    margin-top: 2px;
  }

  .pill-pendiente {
    display: inline-block;
    background: #fee2e2;
    color: #991b1b;
    border: 1px solid #dc2626;
    font-size: 0.65rem;
    font-weight: 800;
    padding: 1px 4px;
    margin-top: 2px;
  }

  .date-text {
    display: flex;
    align-items: center;
    gap: 5px;
    color: var(--muted);
    font-size: 0.78rem;
  }

  .payment-method-tag {
    font-size: 0.75rem;
    color: var(--ink);
  }

  .price-val {
    font-family: monospace;
    font-size: 1rem;
    color: var(--ink);
  }

  .pts-badge {
    background: #fef08a;
    color: #854d0e;
    border: 1px solid #ca8a04;
    font-size: 0.75rem;
    font-weight: 800;
    padding: 2px 6px;
    border-radius: 2px;
  }

  .btn-view-ticket {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    background: var(--ink);
    color: var(--paper);
    border: 1.5px solid #000000;
    padding: 6px 10px;
    font-size: 0.75rem;
    font-weight: 700;
    cursor: pointer;
    box-shadow: 1.5px 1.5px 0px var(--accent);
  }

  .btn-view-ticket:hover {
    background: #1e293b;
  }

  /* Facturación Tab */
  .fiscal-card-banner {
    background: color-mix(in srgb, var(--accent) 10%, var(--surface));
    border: 2px solid var(--accent);
    padding: 16px 20px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 24px;
    flex-wrap: wrap;
    gap: 14px;
  }

  .rfc-badge {
    background: var(--accent);
    color: var(--accent-ink);
    font-family: monospace;
    font-size: 0.75rem;
    font-weight: 800;
    padding: 2px 6px;
  }

  .fiscal-banner-info h3 {
    margin: 6px 0 2px 0;
    font-size: 1.1rem;
    font-weight: 800;
  }

  .fiscal-banner-info p {
    margin: 0;
    font-size: 0.8rem;
    color: var(--muted);
  }

  .btn-edit-fiscal {
    background: var(--surface);
    border: 2px solid var(--ink);
    padding: 8px 14px;
    font-size: 0.8rem;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }

  .invoices-list {
    display: flex;
    flex-direction: column;
    gap: 12px;
  }

  .invoice-row-card {
    background: var(--paper);
    border: 2px solid var(--ink);
    padding: 16px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 16px;
    flex-wrap: wrap;
  }

  .invoice-row-left {
    display: flex;
    align-items: center;
    gap: 14px;
  }

  .invoice-icon-box {
    width: 44px;
    height: 44px;
    background: var(--surface);
    border: 2px solid var(--ink);
    display: flex;
    align-items: center;
    justify-content: center;
    color: var(--accent);
  }

  .invoice-info-text {
    display: flex;
    flex-direction: column;
    gap: 2px;
  }

  .invoice-title-line {
    display: flex;
    align-items: center;
    gap: 10px;
  }

  .invoice-date {
    font-size: 0.75rem;
    color: var(--muted);
  }

  .uuid-text {
    font-family: monospace;
    font-size: 0.75rem;
    color: #166534;
    font-weight: 700;
  }

  .uuid-missing {
    font-size: 0.75rem;
    color: #dc2626;
    font-weight: 700;
  }

  .invoice-amount {
    font-size: 0.8rem;
    color: var(--muted);
  }

  .invoice-row-right {
    display: flex;
    gap: 8px;
  }

  .btn-download-xml, .btn-download-pdf {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    background: var(--surface);
    border: 2px solid var(--ink);
    padding: 8px 12px;
    font-size: 0.8rem;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }

  .btn-download-xml:hover, .btn-download-pdf:hover {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
  }

  .btn-generate-invoice {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid #000000;
    padding: 8px 14px;
    font-size: 0.8rem;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--accent);
  }

  /* Puntos & Recompensas Hero */
  .rewards-hero {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 20px;
    margin-bottom: 28px;
  }

  @media (max-width: 768px) {
    .rewards-hero {
      grid-template-columns: 1fr;
    }
  }

  .rewards-status-card {
    background: #fefce8;
    border: 3px solid #ca8a04;
    box-shadow: 4px 4px 0px #ca8a04;
    padding: 24px;
  }

  .club-badge {
    background: #ca8a04;
    color: var(--paper);
    font-size: 0.7rem;
    font-weight: 800;
    padding: 2px 6px;
  }

  .rewards-status-card h3 {
    margin: 8px 0 12px 0;
    font-size: 1.15rem;
    font-weight: 800;
  }

  .points-hero-display {
    display: flex;
    align-items: baseline;
    gap: 8px;
  }

  .pts-big {
    font-size: 2.8rem;
    font-weight: 900;
    font-family: monospace;
    color: #854d0e;
  }

  .pts-label {
    font-size: 0.85rem;
    font-weight: 800;
    color: #854d0e;
  }

  .money-equiv {
    margin: 6px 0 16px 0;
    font-size: 0.9rem;
    color: #713f12;
  }

  .tier-progress-bar {
    height: 10px;
    background: #fde047;
    border: 1.5px solid #ca8a04;
    overflow: hidden;
  }

  .tier-progress-fill {
    height: 100%;
    background: #854d0e;
  }

  .tier-next-sub {
    display: block;
    margin-top: 6px;
    font-size: 0.75rem;
    color: #713f12;
  }

  .rewards-benefits-card {
    background: var(--paper);
    border: 2px solid var(--ink);
    box-shadow: 3px 3px 0px var(--ink);
    padding: 24px;
  }

  .rewards-benefits-card h3 {
    margin: 0 0 14px 0;
    font-size: 1.1rem;
    font-weight: 800;
  }

  .benefits-checklist {
    list-style: none;
    padding: 0;
    margin: 0;
    display: flex;
    flex-direction: column;
    gap: 10px;
  }

  .benefits-checklist li {
    display: flex;
    align-items: flex-start;
    gap: 8px;
    font-size: 0.82rem;
    color: var(--ink);
    line-height: 1.4;
  }

  :global(.benefits-checklist li svg) {
    color: #16a34a;
    flex-shrink: 0;
    margin-top: 2px;
  }

  .points-history-section h3 {
    margin: 0 0 12px 0;
    font-size: 1rem;
    font-weight: 800;
  }

  .points-table-wrap {
    display: flex;
    flex-direction: column;
    gap: 8px;
  }

  .points-row {
    background: var(--paper);
    border: 1.5px solid var(--line);
    padding: 10px 14px;
    display: flex;
    justify-content: space-between;
    align-items: center;
  }

  .points-row-left {
    display: flex;
    flex-direction: column;
    gap: 2px;
    font-size: 0.82rem;
  }

  .points-date {
    font-size: 0.72rem;
    color: var(--muted);
  }

  .pts-change {
    font-family: monospace;
    font-weight: 800;
    font-size: 0.95rem;
  }

  .pts-change.positive {
    color: #16a34a;
  }

  .pts-change.negative {
    color: #dc2626;
  }

  /* Profile Form Grid */
  .profile-form-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 24px;
  }

  @media (max-width: 768px) {
    .profile-form-grid {
      grid-template-columns: 1fr;
    }
  }

  .form-card {
    background: var(--paper);
    border: 2px solid var(--ink);
    padding: 20px;
    display: flex;
    flex-direction: column;
    gap: 14px;
  }

  .form-card h3 {
    margin: 0 0 4px 0;
    font-size: 1rem;
    font-weight: 800;
    border-bottom: 2px solid var(--line);
    padding-bottom: 8px;
  }

  .field-group {
    display: flex;
    flex-direction: column;
    gap: 4px;
  }

  .field-group label {
    font-size: 0.78rem;
    font-weight: 700;
    color: var(--muted);
  }

  .field-group input, .field-group select {
    background: var(--surface);
    border: 2px solid var(--ink);
    padding: 9px 12px;
    font-size: 0.85rem;
    font-weight: 600;
    outline: none;
  }

  .form-full-action {
    grid-column: 1 / -1;
    display: flex;
    justify-content: flex-end;
  }

  .btn-save-profile {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid #000000;
    padding: 12px 24px;
    font-size: 0.9rem;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 3px 3px 0px var(--accent);
  }

  /* Modal Detalle Ticket */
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

  .modal-receipt-card {
    background: var(--surface);
    border: 4px solid var(--ink);
    box-shadow: 8px 8px 0px var(--ink);
    max-width: 520px;
    width: 100%;
    max-height: 90vh;
    overflow-y: auto;
  }

  .receipt-header {
    background: var(--ink);
    color: var(--paper);
    padding: 16px 20px;
    text-align: center;
  }

  .receipt-header-top {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 8px;
  }

  .store-brand-text {
    font-size: 0.7rem;
    font-weight: 800;
    letter-spacing: 0.05em;
    color: #a5b4fc;
  }

  .receipt-header h2 {
    margin: 0;
    font-size: 1.25rem;
    font-weight: 800;
  }

  .receipt-header p {
    margin: 2px 0 0 0;
    font-size: 0.78rem;
    color: var(--line);
  }

  .receipt-date {
    display: block;
    margin-top: 4px;
    font-size: 0.72rem;
    color: var(--muted);
  }

  .receipt-body {
    padding: 20px;
    display: flex;
    flex-direction: column;
    gap: 16px;
  }

  .receipt-table-head {
    display: flex;
    justify-content: space-between;
    font-size: 0.72rem;
    font-weight: 800;
    color: var(--muted);
    border-bottom: 1px solid var(--line);
    padding-bottom: 6px;
    text-transform: uppercase;
  }

  .receipt-items-list {
    display: flex;
    flex-direction: column;
    gap: 10px;
  }

  .receipt-item-line {
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
    font-size: 0.82rem;
    gap: 10px;
  }

  .line-item-desc {
    flex: 1;
    display: flex;
    flex-direction: column;
  }

  .line-item-desc span {
    font-size: 0.7rem;
    color: var(--muted);
    font-family: monospace;
  }

  .line-qty {
    font-weight: 700;
    padding: 0 6px;
  }

  .line-price {
    font-family: monospace;
  }

  .receipt-totals-box {
    border-top: 2px dashed var(--ink);
    padding-top: 12px;
    display: flex;
    flex-direction: column;
    gap: 4px;
  }

  .total-calc-line {
    display: flex;
    justify-content: space-between;
    font-size: 0.8rem;
  }

  .total-calc-line.main-total {
    font-size: 1.1rem;
    font-weight: 900;
    border-top: 1px solid var(--line);
    padding-top: 6px;
    margin-top: 4px;
  }

  .receipt-meta-info {
    background: var(--paper);
    border: 1px solid var(--line);
    padding: 10px;
    display: flex;
    flex-direction: column;
    gap: 4px;
    font-size: 0.75rem;
  }

  .uuid-receipt-line {
    word-break: break-all;
    font-family: monospace;
    color: #166534;
  }

  .receipt-actions {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border-top: 2px solid var(--ink);
    padding: 14px 20px;
    display: flex;
    justify-content: flex-end;
    gap: 10px;
  }

  .btn-print-ticket {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    background: var(--surface);
    border: 2px solid var(--ink);
    padding: 8px 14px;
    font-size: 0.8rem;
    font-weight: 800;
    cursor: pointer;
  }

  .btn-modal-facturar {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid #000000;
    padding: 8px 14px;
    font-size: 0.8rem;
    font-weight: 800;
    cursor: pointer;
  }

  @media (max-width: 900px) {
    .header-inner {
      flex-direction: column;
      align-items: stretch;
      gap: 12px;
    }
    .metrics-grid {
      grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
      gap: 12px;
    }
    .tab-panel {
      padding: 16px;
    }
    .panel-header {
      flex-direction: column;
      align-items: stretch;
      gap: 12px;
    }
    .search-ticket-box {
      min-width: 0;
      width: 100%;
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
    .metrics-grid {
      grid-template-columns: 1fr;
    }
    .nav-tabs-wrapper {
      overflow-x: auto;
      flex-wrap: nowrap;
      -webkit-overflow-scrolling: touch;
      padding-bottom: 2px;
    }
    .tab-button {
      flex-shrink: 0;
      padding: 10px 14px;
      font-size: 0.8rem;
    }
    .rewards-hero {
      grid-template-columns: 1fr;
    }
    .profile-form-grid {
      grid-template-columns: 1fr;
    }
    .modal-receipt-card {
      max-height: 94vh;
      border-radius: 4px;
      box-shadow: 4px 4px 0px var(--ink);
    }
    .modal-backdrop {
      padding: 10px;
    }
    .fiscal-card-banner {
      flex-direction: column;
      align-items: stretch;
    }
    .btn-edit-fiscal {
      width: 100%;
      justify-content: center;
    }
  }
</style>
