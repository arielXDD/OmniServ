<script lang="ts">
  import TiendaCliente from './TiendaCliente.svelte';
  import AgendarCliente from './AgendarCliente.svelte';
  import MenuRestaurante from './MenuRestaurante.svelte';
  import CatalogoB2B from './CatalogoB2B.svelte';
  import ArmaTuPlan from './Contratar.svelte';
  import VitrinaStock from './VitrinaStock.svelte';
  import EncargoPickUp from './EncargoPickUp.svelte';
  import PortalCliente from './PortalCliente.svelte';
  import RecepcionTaller from './RecepcionTaller.svelte';
  import GestorInventarioMovil from './GestorInventarioMovil.svelte';
  import PlantillaNegocio, { negocioStudioCards } from './PlantillaNegocio.svelte';
  import {
    Sparkles, LayoutTemplate, ShoppingBag, Calendar, ArrowRight,
    CheckCircle2, Search, ExternalLink, Shield, Layers, HelpCircle,
    ArrowLeft, Laptop, Sliders, Store, Crown, Eye, Utensils, Building2,
    Boxes, Smartphone, Monitor
  } from 'lucide-svelte';

  interface Props {
    catalog?: any[];
    staff?: any[];
    tenantName?: string;
    onBack?: () => void;
    onOpenPlan?: () => void;
  }

  let { catalog = [], staff = [], tenantName = 'OmniServ Store', onBack, onOpenPlan }: Props = $props();

  type ViewMode = 'catalog' | 'tienda-preview' | 'agendar-preview' | 'menu-preview' | 'b2b-preview' | 'vitrina-preview' | 'encargo-preview' | 'tu-cuenta-preview' | 'taller-preview' | 'inventario-movil-preview' | 'arma-tu-plan';
  let activeView = $state<ViewMode>('catalog');
  let negocioId = $state<string | null>(null);
  let filterSide = $state<'all' | 'consumidor' | 'negocio'>('all');
  let filterSurface = $state<'all' | 'phone' | 'web'>('all');
  let searchQuery = $state('');

  // Catálogo completo de plantillas sincronizado con los servicios y planes
  const templates = [
    {
      id: 'inventario-movil',
      name: 'Gestor de Inventario & Almacén Móvil',
      side: 'negocio' as const,
      surface: 'phone' as const,
      summary: 'App móvil para recepciones, mermas, auditoría de anaquel y escaneo de códigos de barras en abarrotes y carnicerías.',
      planIncluded: 'Plan Estándar / Giro Abarrotes & Carnes / Módulo Inventario',
      features: [
        'Simulador de escaneo de código de barras',
        'Ajustes rápidos de stock: entradas, salidas y mermas',
        'Kardex de movimientos y trazabilidad por lote',
        'Conteo cíclico y auditoría física de anaquel'
      ],
      badge: 'APP MÓVIL',
      type: 'interactive',
      target: 'inventario-movil-preview' as ViewMode
    },
    ...negocioStudioCards.map((card) => ({
      ...card,
      type: 'interactive',
      target: 'catalog' as ViewMode,
    })),
    {
      id: 'tienda-ecommerce',
      name: 'Tienda Online & Escaparate E-commerce',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Catálogo de productos y servicios con carrito, cálculo de IVA, selección de envío y pago en línea.',
      planIncluded: 'Giro Boutique / Ferretería / Refaccionaria o Plan con Módulo "Escaparate"',
      features: [
        'Catálogo con filtros por categoría',
        'Carrito de compras lateral (Drawer)',
        'Checkout con cálculo de envío y pago',
        'Diseño Neo-Brutalist responsive'
      ],
      badge: 'MÁS POPULAR',
      type: 'interactive',
      target: 'tienda-preview' as ViewMode
    },
    {
      id: 'portal-citas',
      name: 'Portal de Reservas & Citas en Línea',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Agenda pública para que los clientes elijan servicio, especialista, fecha y hora sin llamar.',
      planIncluded: 'Giro Taller / Salón de Belleza / Consultorio o Plan con Módulo "Agenda"',
      features: [
        'Selección de especialista y horario',
        'Confirmación automática con folio',
        'Cálculo de precio y duración',
        'Integración directa con el POS'
      ],
      badge: 'NUEVO',
      type: 'interactive',
      target: 'agendar-preview' as ViewMode
    },
    {
      id: 'menu-qr',
      name: 'Menú Digital Interactivo & QR para Restaurantes',
      side: 'consumidor' as const,
      surface: 'phone' as const,
      summary: 'Carta virtual interactiva para comensales en mesa, llamada al mesero y comanda directa a cocina.',
      planIncluded: 'Giro Restaurante / Bar / Cafetería o Plan Starter',
      features: [
        'Lectura instantánea de QR por mesa',
        'Llamada de atención a meseros en sala',
        'Comanda de cocina con notas personalizadas',
        'Filtros por categorías (Entradas, Fuertes, Bebidas)'
      ],
      badge: 'PLAN STARTER',
      type: 'interactive',
      target: 'menu-preview' as ViewMode
    },
    {
      id: 'catalogo-b2b',
      name: 'Catálogo Mayorista B2B & Cotizador de Volumen',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Muestrario digital industrial con escala de precios por volumen, fichas técnicas y generador de cotizaciones en PDF.',
      planIncluded: 'Plan Empresarial / Multi-sucursal & Mayoreo',
      features: [
        'Matriz de descuentos por escala de volumen',
        'Fichas técnicas y especificaciones industriales',
        'Formulario de cotización con datos de razón social / RFC',
        'Cálculo automático de IVA y flete corporativo'
      ],
      badge: 'PLAN EMPRESARIAL',
      type: 'interactive',
      target: 'b2b-preview' as ViewMode
    },
    {
      id: 'vitrina',
      name: 'Vitrina Digital & Consulta de Stock',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Permite a los clientes consultar qué productos hay en existencia antes de acudir a la tienda.',
      planIncluded: 'Plan Básico de Mostrador + Escaparate',
      features: [
        'Consulta de existencias en tiempo real',
        'Disponibilidad y desglose por sucursal',
        'Ubicación física en tienda por pasillo y estante',
        'Búsqueda instantánea por SKU y código de barras'
      ],
      badge: 'ESENCIAL',
      type: 'interactive',
      target: 'vitrina-preview' as ViewMode
    },
    {
      id: 'encargo',
      name: 'Encargo Pick-up & Apartados',
      side: 'consumidor' as const,
      surface: 'phone' as const,
      summary: 'El cliente aparta su pedido desde su celular y pasa a pagar y recoger en mostrador.',
      planIncluded: 'Giro Ferretería / Refaccionaria / Boutique',
      features: [
        'Reserva y bloqueo temporal de stock (2h a 24h)',
        'Evita doble venta y desabasto en caja',
        'Generación de folio y QR de retiro express',
        'Pago directo en mostrador al recoger'
      ],
      badge: 'OPERATIVO',
      type: 'interactive',
      target: 'encargo-preview' as ViewMode
    },
    {
      id: 'tu-cuenta',
      name: 'Portal del Cliente & Historial de Compras',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Espacio personal para consultar tickets pasados, facturación y puntos de lealtad acumulados.',
      planIncluded: 'Plan Avanzado / Módulo CRM & Fidelización',
      features: [
        'Historial de compras y desglose de tickets',
        'Descarga de facturas CFDI 4.0 (PDF y XML)',
        'Monedero y puntos de lealtad canjeables',
        'Gestión de perfil y datos fiscales del SAT'
      ],
      badge: 'FIDELIZACIÓN',
      type: 'interactive',
      target: 'tu-cuenta-preview' as ViewMode
    },
    {
      id: 'taller-pos',
      name: 'Recepción de Vehículos / Órdenes de Servicio',
      side: 'negocio' as const,
      surface: 'web' as const,
      summary: 'Hoja de recepción técnica, inventario de daños, kilometraje y asignación de refacciones para talleres.',
      planIncluded: 'Giro Taller con Refacciones',
      features: [
        'Inspección de carrocería y nivel de combustible',
        'Checklist de inventario de accesorios y herramientas',
        'Asignación a técnico mecánico responsable',
        'Cotizador integrado de refacciones y mano de obra'
      ],
      badge: 'ESPECIALIZADO',
      type: 'interactive',
      target: 'taller-preview' as ViewMode
    },
  ];

  const filteredTemplates = $derived(
    templates.filter(t => {
      const matchSide = filterSide === 'all' || t.side === filterSide;
      const matchSurface = filterSurface === 'all' || t.surface === filterSurface;
      const matchSearch = !searchQuery || t.name.toLowerCase().includes(searchQuery.toLowerCase()) || t.summary.toLowerCase().includes(searchQuery.toLowerCase());
      return matchSide && matchSurface && matchSearch;
    })
  );
</script>

{#if negocioId}
  <PlantillaNegocio templateId={negocioId} onBack={() => (negocioId = null)} />
{:else if activeView === 'tienda-preview'}
  <TiendaCliente onBack={() => (activeView = 'catalog')} />
{:else if activeView === 'agendar-preview'}
  <AgendarCliente onBack={() => (activeView = 'catalog')} />
{:else if activeView === 'menu-preview'}
  <MenuRestaurante onBack={() => (activeView = 'catalog')} />
{:else if activeView === 'b2b-preview'}
  <CatalogoB2B onBack={() => (activeView = 'catalog')} />
{:else if activeView === 'vitrina-preview'}
  <VitrinaStock onBack={() => (activeView = 'catalog')} />
{:else if activeView === 'encargo-preview'}
  <EncargoPickUp onBack={() => (activeView = 'catalog')} />
{:else if activeView === 'tu-cuenta-preview'}
  <PortalCliente onBack={() => (activeView = 'catalog')} />
{:else if activeView === 'taller-preview'}
  <RecepcionTaller onBack={() => (activeView = 'catalog')} />
{:else if activeView === 'inventario-movil-preview'}
  <GestorInventarioMovil onBack={() => (activeView = 'catalog')} />
{:else if activeView === 'arma-tu-plan'}
  <ArmaTuPlan onBack={() => (activeView = 'catalog')} />
{:else}
  <div class="gallery-layout">
    <!-- Header -->
    <header class="gallery-header">
      <div class="header-container">
        <div class="brand">
          <div class="logo-box">
            <img src="/logo_sinfondo.png" alt="OmniServ Logo" class="brand-logo-img" />
          </div>
          <div>
            <div class="brand-title-row">
              <h1>OmniServ Servicios & Plantillas</h1>
              <span class="hub-pill">PORTAL DEDICADO</span>
            </div>
            <p>Explora y prueba las interfaces interactivas para clientes y negocios según tu plan.</p>
          </div>
        </div>
        
        <div class="header-actions">
          <button type="button" class="btn-arma-plan" onclick={() => (activeView = 'arma-tu-plan')}>
            <Sliders size={16} />
            <span>Arma tu plan</span>
          </button>
          <a href="http://localhost:5173" target="_blank" rel="noreferrer" class="btn-pos">
            <Laptop size={16} />
            <span>Volver a OmniServ Web (POS)</span>
            <ExternalLink size={14} />
          </a>
        </div>
      </div>
    </header>

    <!-- Filter toolbar -->
    <section class="toolbar-section">
      <div class="toolbar-container">
        <!-- Search bar -->
        <div class="search-box">
          <Search size={18} class="search-ico" />
          <input
            type="text"
            bind:value={searchQuery}
            placeholder="Buscar plantilla por nombre o características..."
          />
        </div>

        <!-- Filter tabs: Lado y Formato -->
        <div class="filter-toolbar-groups">
          <div class="filter-group-block">
            <span class="group-label">Destino:</span>
            <div class="filter-tabs">
              <button
                type="button"
                class="tab-btn"
                class:active={filterSide === 'all'}
                onclick={() => (filterSide = 'all')}
              >
                Todas ({templates.length})
              </button>
              <button
                type="button"
                class="tab-btn"
                class:active={filterSide === 'consumidor'}
                onclick={() => (filterSide = 'consumidor')}
              >
                Para Clientes ({templates.filter(t => t.side === 'consumidor').length})
              </button>
              <button
                type="button"
                class="tab-btn"
                class:active={filterSide === 'negocio'}
                onclick={() => (filterSide = 'negocio')}
              >
                Para el Negocio ({templates.filter(t => t.side === 'negocio').length})
              </button>
            </div>
          </div>

          <div class="filter-group-block">
            <span class="group-label">Dispositivo:</span>
            <div class="filter-tabs format-tabs">
              <button
                type="button"
                class="tab-btn format-btn"
                class:active={filterSurface === 'all'}
                onclick={() => (filterSurface = 'all')}
              >
                <span>Todos</span>
              </button>
              <button
                type="button"
                class="tab-btn format-btn"
                class:active={filterSurface === 'phone'}
                onclick={() => (filterSurface = 'phone')}
              >
                <Smartphone size={14} />
                <span>Teléfono ({templates.filter(t => t.surface === 'phone').length})</span>
              </button>
              <button
                type="button"
                class="tab-btn format-btn"
                class:active={filterSurface === 'web'}
                onclick={() => (filterSurface = 'web')}
              >
                <Monitor size={14} />
                <span>Web / Escritorio ({templates.filter(t => t.surface === 'web').length})</span>
              </button>
            </div>
          </div>
        </div>
      </div>
    </section>

    <!-- Grid of Templates -->
    <main class="gallery-main">
      <div class="grid-container">
        <div class="templates-grid">
          {#each filteredTemplates as t}
            <article class="template-card">
              <!-- Header tag -->
              <div class="card-head">
                <div class="card-badges-row">
                  <span class="badge-tag">{t.badge}</span>
                  <span class="badge-surface-mini {t.surface}">
                    {#if t.surface === 'phone'}
                      <Smartphone size={11} />
                      <span>TELÉFONO</span>
                    {:else}
                      <Monitor size={11} />
                      <span>WEB</span>
                    {/if}
                  </span>
                </div>
                <span class="side-tag" class:consumer={t.side === 'consumidor'}>
                  {t.side === 'consumidor' ? 'LADO CLIENTE' : 'LADO NEGOCIO'}
                </span>
              </div>

              <!-- Content -->
              <div class="card-content">
                <h3 class="template-title">{t.name}</h3>
                <p class="template-desc">{t.summary}</p>

                <!-- Plan inclusion box -->
                <div class="plan-box">
                  <div class="plan-label">¿En qué plan está incluida?</div>
                  <div class="plan-name">
                    <Shield size={14} class="shield-ico" />
                    <span>{t.planIncluded}</span>
                  </div>
                </div>

                <!-- Features list -->
                <ul class="features-list">
                  {#each t.features as feat}
                    <li>
                      <CheckCircle2 size={14} class="check-ico" />
                      <span>{feat}</span>
                    </li>
                  {/each}
                </ul>
              </div>

              <!-- Footer action -->
              <div class="card-action">
                {#if 'studio' in t && t.studio}
                  <button type="button" class="btn-launch primary" onclick={() => (negocioId = t.id)}>
                    <span>Personalizar y probar</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'inventario-movil'}
                  <button type="button" class="btn-launch primary" onclick={() => (activeView = 'inventario-movil-preview')}>
                    <span>Probar App de Inventario Móvil</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'tienda-ecommerce'}
                  <button type="button" class="btn-launch primary" onclick={() => (activeView = 'tienda-preview')}>
                    <span>Probar Tienda Online en Vivo</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'portal-citas'}
                  <button type="button" class="btn-launch primary" onclick={() => (activeView = 'agendar-preview')}>
                    <span>Probar Portal de Citas en Vivo</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'menu-qr'}
                  <button type="button" class="btn-launch primary" onclick={() => (activeView = 'menu-preview')}>
                    <span>Probar Menú Digital QR & Cocina</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'catalogo-b2b'}
                  <button type="button" class="btn-launch primary" onclick={() => (activeView = 'b2b-preview')}>
                    <span>Probar Catálogo Mayorista B2B</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'vitrina'}
                  <button type="button" class="btn-launch primary" onclick={() => (activeView = 'vitrina-preview')}>
                    <span>Probar Vitrina & Stock en Vivo</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'encargo'}
                  <button type="button" class="btn-launch primary" onclick={() => (activeView = 'encargo-preview')}>
                    <span>Probar Encargo & Pick-up en Caja</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'tu-cuenta'}
                  <button type="button" class="btn-launch primary" onclick={() => (activeView = 'tu-cuenta-preview')}>
                    <span>Probar Portal Cliente & Mi Cuenta</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'taller-pos'}
                  <button type="button" class="btn-launch primary" onclick={() => (activeView = 'taller-preview')}>
                    <span>Probar Recepción de Vehículos Taller</span>
                    <ArrowRight size={16} />
                  </button>
                {:else}
                  <button type="button" class="btn-launch outline" onclick={() => (activeView = t.target)}>
                    <span>Ver Demostración</span>
                    <ExternalLink size={16} />
                  </button>
                {/if}
              </div>
            </article>
          {/each}
        </div>
      </div>
    </main>
  </div>
{/if}

<style>
  .gallery-layout {
    min-height: 100vh;
    background: #f8fafc;
    color: #0f172a;
    font-family: var(--font-sans, 'Plus Jakarta Sans', sans-serif);
    display: flex;
    flex-direction: column;
  }

  .gallery-header {
    background: #ffffff;
    border-bottom: 2px solid #0f172a;
    padding: 20px 24px;
  }
  .header-container {
    max-width: 1240px;
    margin: 0 auto;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 16px;
    flex-wrap: wrap;
  }
  .brand {
    display: flex;
    align-items: center;
    gap: 14px;
  }
  .logo-box {
    width: 44px;
    height: 44px;
    background: #0f172a;
    color: #fff;
    border-radius: 8px;
    border: 2px solid #0f172a;
    display: flex;
    align-items: center;
    justify-content: center;
    box-shadow: 2px 2px 0px #0f172a;
    padding: 6px;
  }
  .brand-logo-img {
    width: 100%;
    height: 100%;
    object-fit: contain;
    filter: brightness(0) invert(1);
  }
  .brand-title-row {
    display: flex;
    align-items: center;
    gap: 10px;
  }
  .brand h1 {
    font-size: 22px;
    font-weight: 800;
    letter-spacing: -0.5px;
    margin: 0;
  }
  .hub-pill {
    background: #0f172a;
    color: #ffffff;
    font-size: 10px;
    font-weight: 800;
    padding: 2px 6px;
    border-radius: 4px;
    letter-spacing: 0.05em;
  }
  .brand p {
    font-size: 13px;
    color: #64748b;
    margin: 3px 0 0;
  }

  .header-actions {
    display: flex;
    align-items: center;
    gap: 10px;
  }

  .btn-arma-plan {
    padding: 9px 16px;
    background: #fef08a;
    color: #0f172a;
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-weight: 800;
    font-size: 13.5px;
    box-shadow: 2px 2px 0px #0f172a;
    display: flex;
    align-items: center;
    gap: 8px;
    cursor: pointer;
    transition: all 0.15s ease;
  }
  .btn-arma-plan:hover {
    background: #fde047;
    transform: translate(-1px, -1px);
    box-shadow: 3px 3px 0px #0f172a;
  }

  .btn-pos {
    padding: 9px 16px;
    background: #ffffff;
    color: #0f172a;
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-weight: 700;
    font-size: 13.5px;
    box-shadow: 2px 2px 0px #0f172a;
    display: flex;
    align-items: center;
    gap: 8px;
    text-decoration: none;
    transition: all 0.15s ease;
  }
  .btn-pos:hover {
    background: #f1f5f9;
    transform: translate(-1px, -1px);
    box-shadow: 3px 3px 0px #0f172a;
  }

  /* Toolbar */
  .toolbar-section {
    background: #ffffff;
    border-bottom: 2px solid #0f172a;
    padding: 16px 24px;
  }
  .toolbar-container {
    max-width: 1240px;
    margin: 0 auto;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 16px;
    flex-wrap: wrap;
  }
  .search-box {
    position: relative;
    flex: 1;
    max-width: 440px;
    display: flex;
    align-items: center;
  }
  :global(.search-ico) {
    position: absolute;
    left: 12px;
    color: #64748b;
  }
  .search-box input {
    width: 100%;
    padding: 10px 14px 10px 38px;
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-size: 13.5px;
    background: #f8fafc;
  }
  
  .filter-toolbar-groups {
    display: flex;
    align-items: center;
    gap: 16px;
    flex-wrap: wrap;
  }
  .filter-group-block {
    display: flex;
    align-items: center;
    gap: 8px;
    flex-wrap: wrap;
  }
  .group-label {
    font-size: 11px;
    font-weight: 800;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    color: #64748b;
  }
  .format-btn {
    display: inline-flex;
    align-items: center;
    gap: 5px;
  }
  .card-badges-row {
    display: flex;
    align-items: center;
    gap: 6px;
    flex-wrap: wrap;
  }
  .badge-surface-mini {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    font-size: 9.5px;
    font-weight: 800;
    letter-spacing: 0.05em;
    padding: 2px 6px;
    border: 1px solid #0f172a;
    border-radius: 2px;
  }
  .badge-surface-mini.phone {
    background: #e0f2fe;
    color: #0369a1;
  }
  .badge-surface-mini.web {
    background: #fef08a;
    color: #854d0e;
  }

  .filter-tabs {
    display: flex;
    gap: 8px;
    flex-wrap: wrap;
  }
  .tab-btn {
    padding: 8px 14px;
    border: 2px solid #0f172a;
    background: #ffffff;
    font-weight: 700;
    font-size: 13px;
    border-radius: 2px;
    box-shadow: 2px 2px 0px #0f172a;
    cursor: pointer;
  }
  .tab-btn.active {
    background: #0f172a;
    color: #ffffff;
  }

  /* Grid */
  .gallery-main {
    flex: 1;
    padding: 36px 24px 60px;
  }
  .grid-container {
    max-width: 1240px;
    margin: 0 auto;
  }
  .templates-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(340px, 1fr));
    gap: 24px;
  }

  .template-card {
    background: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    box-shadow: 5px 5px 0px #0f172a;
    display: flex;
    flex-direction: column;
    overflow: hidden;
    transition: transform 0.15s ease, box-shadow 0.15s ease;
  }
  .template-card:hover {
    transform: translateY(-2px);
    box-shadow: 7px 7px 0px #0f172a;
  }

  .card-head {
    padding: 14px 16px;
    border-bottom: 2px solid #0f172a;
    background: #f8fafc;
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .badge-tag {
    font-size: 10px;
    font-weight: 800;
    letter-spacing: 0.08em;
    background: #fef08a;
    color: #854d0e;
    border: 1.5px solid #0f172a;
    padding: 2px 8px;
    border-radius: 2px;
  }
  .side-tag {
    font-size: 10px;
    font-weight: 800;
    letter-spacing: 0.08em;
    color: #475569;
  }
  .side-tag.consumer {
    color: #2563eb;
  }

  .card-content {
    padding: 20px;
    flex: 1;
    display: flex;
    flex-direction: column;
  }
  .template-title {
    font-size: 17px;
    font-weight: 800;
    line-height: 1.3;
    margin-bottom: 8px;
    color: #0f172a;
  }
  .template-desc {
    font-size: 13px;
    color: #475569;
    line-height: 1.45;
    margin-bottom: 16px;
  }

  .plan-box {
    background: #f1f5f9;
    border: 1.5px solid #0f172a;
    padding: 10px 12px;
    border-radius: 2px;
    margin-bottom: 16px;
  }
  .plan-label {
    font-size: 10.5px;
    font-weight: 800;
    text-transform: uppercase;
    color: #64748b;
    margin-bottom: 4px;
  }
  .plan-name {
    display: flex;
    align-items: center;
    gap: 6px;
    font-size: 12.5px;
    font-weight: 700;
    color: #0f172a;
  }
  :global(.shield-ico) {
    color: #047857;
    flex-shrink: 0;
  }

  .features-list {
    list-style: none;
    display: flex;
    flex-direction: column;
    gap: 6px;
    margin-top: auto;
    padding-top: 10px;
  }
  .features-list li {
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 12px;
    color: #334155;
  }
  :global(.check-ico) {
    color: #0f172a;
    flex-shrink: 0;
  }

  .card-action {
    padding: 14px 20px 18px;
    border-top: 1px dashed #cbd5e1;
  }
  .btn-launch {
    width: 100%;
    padding: 12px;
    font-weight: 800;
    font-size: 13.5px;
    border: 2px solid #0f172a;
    border-radius: 2px;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    cursor: pointer;
  }
  .btn-launch.primary {
    background: #0f172a;
    color: #ffffff;
    box-shadow: 3px 3px 0px #0f172a;
  }
  .btn-launch.primary:hover {
    background: #1e293b;
    transform: translate(-1px, -1px);
    box-shadow: 4px 4px 0px #0f172a;
  }
  .btn-launch.outline {
    background: #ffffff;
    color: #0f172a;
  }
  .btn-launch.outline:hover {
    background: #f1f5f9;
  }

  @media (max-width: 900px) {
    .gallery-header {
      padding: 16px;
    }
    .header-container {
      flex-direction: column;
      align-items: stretch;
      gap: 14px;
    }
    .header-actions {
      display: flex;
      flex-direction: column;
      width: 100%;
      gap: 8px;
    }
    .btn-arma-plan, .btn-pos {
      width: 100%;
      justify-content: center;
      padding: 11px 16px;
    }
    .toolbar-section {
      padding: 14px 16px;
    }
    .toolbar-container {
      flex-direction: column;
      align-items: stretch;
      gap: 12px;
    }
    .search-box {
      max-width: none;
      width: 100%;
    }
    
  .filter-toolbar-groups {
    display: flex;
    align-items: center;
    gap: 16px;
    flex-wrap: wrap;
  }
  .filter-group-block {
    display: flex;
    align-items: center;
    gap: 8px;
    flex-wrap: wrap;
  }
  .group-label {
    font-size: 11px;
    font-weight: 800;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    color: #64748b;
  }
  .format-btn {
    display: inline-flex;
    align-items: center;
    gap: 5px;
  }
  .card-badges-row {
    display: flex;
    align-items: center;
    gap: 6px;
    flex-wrap: wrap;
  }
  .badge-surface-mini {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    font-size: 9.5px;
    font-weight: 800;
    letter-spacing: 0.05em;
    padding: 2px 6px;
    border: 1px solid #0f172a;
    border-radius: 2px;
  }
  .badge-surface-mini.phone {
    background: #e0f2fe;
    color: #0369a1;
  }
  .badge-surface-mini.web {
    background: #fef08a;
    color: #854d0e;
  }

  .filter-tabs {
      display: flex;
      width: 100%;
      flex-wrap: wrap;
      gap: 8px;
    }
    .tab-btn {
      white-space: normal;
      text-align: center;
    }
    .gallery-main {
      padding: 20px 16px 48px;
    }
    .templates-grid {
      grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
      gap: 16px;
    }
  }

  @media (max-width: 640px) {
    .brand {
      align-items: flex-start;
      gap: 10px;
    }
    .logo-box {
      width: 38px;
      height: 38px;
      padding: 4px;
    }
    .brand-title-row {
      flex-direction: column;
      align-items: flex-start;
      gap: 4px;
    }
    .brand h1 {
      font-size: 19px;
    }
    .brand p {
      font-size: 12px;
    }
    .templates-grid {
      grid-template-columns: 1fr;
    }
    .template-card {
      box-shadow: 3px 3px 0px #0f172a;
    }
    .card-content {
      padding: 16px;
    }
  }
</style>
