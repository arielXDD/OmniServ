<script lang="ts">
  import {
    Sparkles, LayoutTemplate, ShoppingBag, Calendar, ArrowRight,
    CheckCircle2, Search, ExternalLink, Shield, Layers, HelpCircle, ArrowLeft
  } from 'lucide-svelte';
  import { templates, verticals, offeringById } from '../lib/offerings';
  import type { CatalogItem, Staff } from '../lib/types';
  import TiendaCliente from './TiendaCliente.svelte';
  import AgendarCliente from './AgendarCliente.svelte';
  import MenuRestaurante from './MenuRestaurante.svelte';
  import CatalogoB2B from './CatalogoB2B.svelte';
  import VitrinaStock from './VitrinaStock.svelte';
  import EncargoPickUp from './EncargoPickUp.svelte';
  import PortalCliente from './PortalCliente.svelte';
  import RecepcionTaller from './RecepcionTaller.svelte';

  let {
    catalog = [],
    staff = [],
    tenantName = 'OmniServ Demo',
    onBack,
    onOpenPlan,
  }: {
    catalog: CatalogItem[];
    staff?: Staff[];
    tenantName?: string;
    onBack: () => void;
    onOpenPlan?: () => void;
  } = $props();

  // Tipo de vista actual
  let activePreview = $state<string | null>(null);
  let filterSide = $state<'all' | 'consumidor' | 'negocio'>('all');
  let searchQuery = $state('');

  // Enriquecer plantillas con información del plan donde están incluidas
  const enrichedTemplates = [
    {
      id: 'tienda-ecommerce',
      name: 'Tienda Online & Escaparate E-commerce',
      side: 'consumidor' as const,
      summary: 'Catálogo de productos y servicios con carrito, cálculo de IVA, selección de envío y pago en línea.',
      planIncluded: 'Giro Boutique / Ferretería / Refaccionaria o Plan con Módulo "Escaparate"',
      features: ['Catálogo con filtros por categoría', 'Carrito de compras lateral (Drawer)', 'Checkout con cálculo de envío y pago', 'Diseño Neo-Brutalist responsive'],
      badge: 'MÁS POPULAR',
      type: 'interactive',
    },
    {
      id: 'portal-citas',
      name: 'Portal de Reservas & Citas en Línea',
      side: 'consumidor' as const,
      summary: 'Agenda pública para que los clientes elijan servicio, especialista, fecha y hora sin llamar.',
      planIncluded: 'Giro Taller / Salón de Belleza / Consultorio o Plan con Módulo "Agenda"',
      features: ['Selección de especialista y horario', 'Confirmación automática con folio', 'Cálculo de precio y duración', 'Integración directa con el POS'],
      badge: 'NUEVO',
      type: 'interactive',
    },
    {
      id: 'menu-qr',
      name: 'Menú Digital Interactivo & QR para Restaurantes',
      side: 'consumidor' as const,
      summary: 'Carta virtual interactiva para comensales en mesa, llamada al mesero y comanda directa a cocina.',
      planIncluded: 'Giro Restaurante / Bar / Cafetería o Plan Starter',
      features: ['Lectura instantánea de QR por mesa', 'Llamada de atención a meseros en sala', 'Comanda de cocina con notas personalizadas', 'Filtros por categorías (Entradas, Fuertes, Bebidas)'],
      badge: 'PLAN STARTER',
      type: 'interactive',
    },
    {
      id: 'catalogo-b2b',
      name: 'Catálogo Mayorista B2B & Cotizador de Volumen',
      side: 'consumidor' as const,
      summary: 'Muestrario digital industrial con escala de precios por volumen, fichas técnicas y generador de cotizaciones en PDF.',
      planIncluded: 'Plan Empresarial / Multi-sucursal & Mayoreo',
      features: ['Matriz de descuentos por escala de volumen', 'Fichas técnicas y especificaciones industriales', 'Formulario de cotización con datos de razón social / RFC', 'Cálculo automático de IVA y flete corporativo'],
      badge: 'PLAN EMPRESARIAL',
      type: 'interactive',
    },
    {
      id: 'vitrina',
      name: 'Vitrina Digital & Consulta de Stock',
      side: 'consumidor' as const,
      summary: 'Permite a los clientes consultar qué productos hay en existencia antes de acudir a la tienda.',
      planIncluded: 'Plan Básico de Mostrador + Escaparate',
      features: ['Consulta de existencias en tiempo real', 'Disponibilidad y desglose por sucursal', 'Ubicación física en tienda por pasillo y estante', 'Búsqueda instantánea por SKU y código de barras'],
      badge: 'ESENCIAL',
      type: 'interactive',
    },
    {
      id: 'encargo',
      name: 'Encargo Pick-up & Apartados',
      side: 'consumidor' as const,
      summary: 'El cliente aparta su pedido desde su celular y pasa a pagar y recoger en mostrador.',
      planIncluded: 'Giro Ferretería / Refaccionaria / Boutique',
      features: ['Reserva y bloqueo temporal de stock (2h a 24h)', 'Evita doble venta y desabasto en caja', 'Generación de folio y QR de retiro express', 'Pago directo en mostrador al recoger'],
      badge: 'OPERATIVO',
      type: 'interactive',
    },
    {
      id: 'tu-cuenta',
      name: 'Portal del Cliente & Historial de Compras',
      side: 'consumidor' as const,
      summary: 'Espacio personal para consultar tickets pasados, facturación y puntos de lealtad acumulados.',
      planIncluded: 'Plan Avanzado / Módulo CRM & Fidelización',
      features: ['Historial de compras y desglose de tickets', 'Descarga de facturas CFDI 4.0 (PDF y XML)', 'Monedero y puntos de lealtad canjeables', 'Gestión de perfil y datos fiscales del SAT'],
      badge: 'FIDELIZACIÓN',
      type: 'interactive',
    },
    {
      id: 'taller-pos',
      name: 'Recepción de Vehículos / Órdenes de Servicio',
      side: 'negocio' as const,
      summary: 'Hoja de recepción técnica, inventario de daños, kilometraje y asignación de refacciones para talleres.',
      planIncluded: 'Giro Taller con Refacciones',
      features: ['Inspección de carrocería y nivel de combustible', 'Checklist de inventario de accesorios y herramientas', 'Asignación a técnico mecánico responsable', 'Cotizador integrado de refacciones y mano de obra'],
      badge: 'ESPECIALIZADO',
      type: 'interactive',
    },
  ];

  const filteredTemplates = $derived(
    enrichedTemplates.filter(t => {
      const matchSide = filterSide === 'all' || t.side === filterSide;
      const matchSearch = !searchQuery || t.name.toLowerCase().includes(searchQuery.toLowerCase()) || t.summary.toLowerCase().includes(searchQuery.toLowerCase());
      return matchSide && matchSearch;
    })
  );
</script>

{#if activePreview === 'tienda-ecommerce'}
  <TiendaCliente
    {catalog}
    {tenantName}
    onClosePortal={() => (activePreview = null)}
  />
{:else if activePreview === 'portal-citas'}
  <AgendarCliente
    {catalog}
    {staff}
    {tenantName}
    onClosePortal={() => (activePreview = null)}
  />
{:else if activePreview === 'menu-qr'}
  <MenuRestaurante
    onBack={() => (activePreview = null)}
  />
{:else if activePreview === 'catalogo-b2b'}
  <CatalogoB2B
    onBack={() => (activePreview = null)}
  />
{:else if activePreview === 'vitrina'}
  <VitrinaStock
    {tenantName}
    onBack={() => (activePreview = null)}
  />
{:else if activePreview === 'encargo'}
  <EncargoPickUp
    {tenantName}
    onBack={() => (activePreview = null)}
  />
{:else if activePreview === 'tu-cuenta'}
  <PortalCliente
    {tenantName}
    onBack={() => (activePreview = null)}
  />
{:else if activePreview === 'taller-pos'}
  <RecepcionTaller
    {tenantName}
    onBack={() => (activePreview = null)}
  />
{:else}
  <div class="gallery-layout">
    <!-- Header -->
    <header class="gallery-header">
      <div class="header-container">
        <div class="brand">
          <div class="logo-box">
            <img src="/logo_sinfondo.png" alt="OmniServ" class="brand-logo-img" />
          </div>
          <div>
            <h1>Galería de Plantillas OmniServ</h1>
            <p>Explora y prueba las interfaces interactivas para clientes y negocios según tu plan.</p>
          </div>
        </div>
        <div style="display:flex;align-items:center;gap:10px;">
          {#if onOpenPlan}
            <button class="btn-arma-plan" type="button" onclick={onOpenPlan}>
              <Sparkles size={16} /> Arma tu plan
            </button>
          {/if}
          <button class="btn-back" onclick={onBack}>
            <ArrowLeft size={16} /> Volver al Inicio
          </button>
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

        <!-- Filter tabs -->
        <div class="filter-tabs">
          <button
            class="tab-btn"
            class:active={filterSide === 'all'}
            onclick={() => (filterSide = 'all')}
          >
            Todas ({enrichedTemplates.length})
          </button>
          <button
            class="tab-btn"
            class:active={filterSide === 'consumidor'}
            onclick={() => (filterSide = 'consumidor')}
          >
            Para Clientes / Consumidor ({enrichedTemplates.filter(t => t.side === 'consumidor').length})
          </button>
          <button
            class="tab-btn"
            class:active={filterSide === 'negocio'}
            onclick={() => (filterSide = 'negocio')}
          >
            Para el Negocio ({enrichedTemplates.filter(t => t.side === 'negocio').length})
          </button>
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
                <span class="badge-tag">{t.badge}</span>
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
                {#if t.id === 'tienda-ecommerce'}
                  <button class="btn-launch primary" onclick={() => (activePreview = 'tienda-ecommerce')}>
                    <span>Probar Tienda Online en Vivo</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'portal-citas'}
                  <button class="btn-launch primary" onclick={() => (activePreview = 'portal-citas')}>
                    <span>Probar Portal de Citas en Vivo</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'menu-qr'}
                  <button class="btn-launch primary" onclick={() => (activePreview = 'menu-qr')}>
                    <span>Probar Menú Digital QR & Cocina</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'catalogo-b2b'}
                  <button class="btn-launch primary" onclick={() => (activePreview = 'catalogo-b2b')}>
                    <span>Probar Catálogo Mayorista B2B</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'vitrina'}
                  <button class="btn-launch primary" onclick={() => (activePreview = 'vitrina')}>
                    <span>Probar Vitrina & Stock en Vivo</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'encargo'}
                  <button class="btn-launch primary" onclick={() => (activePreview = 'encargo')}>
                    <span>Probar Encargo & Pick-up en Caja</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'tu-cuenta'}
                  <button class="btn-launch primary" onclick={() => (activePreview = 'tu-cuenta')}>
                    <span>Probar Portal Cliente & Mi Cuenta</span>
                    <ArrowRight size={16} />
                  </button>
                {:else if t.id === 'taller-pos'}
                  <button class="btn-launch primary" onclick={() => (activePreview = 'taller-pos')}>
                    <span>Probar Recepción de Vehículos Taller</span>
                    <ArrowRight size={16} />
                  </button>
                {:else}
                  <button class="btn-launch outline" onclick={() => (activePreview = 'tienda-ecommerce')}>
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
    padding: 24px;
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
  .brand h1 {
    font-size: 22px;
    font-weight: 800;
    letter-spacing: -0.5px;
  }
  .brand p {
    font-size: 13px;
    color: #64748b;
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
  .btn-back {
    padding: 8px 14px;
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
  }
  .btn-back:hover {
    background: #f1f5f9;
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

  @media (max-width: 768px) {
    .templates-grid {
      grid-template-columns: 1fr;
    }
  }
</style>
