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
    Sparkles, ShoppingBag, ArrowRight, Search, ExternalLink, Shield,
    SlidersHorizontal, Store, Smartphone, Monitor, Zap, Users,
    Headphones, Home, Package, ChartLine, Settings, Menu, Signal, Wifi,
    BatteryFull, ChevronDown, User, ShoppingCart, MonitorSmartphone, Ellipsis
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
  let filterCategory = $state<'all' | 'comercio' | 'servicios' | 'ventas' | 'digital'>('all');
  let searchQuery = $state('');
  let activeNav = $state<'inicio' | 'planes' | 'negocios' | 'dispositivos'>('inicio');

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

  const categoryById: Record<string, 'comercio' | 'servicios' | 'ventas' | 'digital'> = {
    'inventario-movil': 'comercio',
    'cobro-piso': 'ventas',
    'agenda-staff': 'servicios',
    'ruta-reparto': 'digital',
    'cocina-mano': 'servicios',
    'corte-turno': 'ventas',
    'tablero-dueno': 'ventas',
    'compras-prov': 'comercio',
    'personal-turnos': 'servicios',
    'listas-precio': 'comercio',
    'conteo-escritorio': 'comercio',
    'tienda-ecommerce': 'comercio',
    'portal-citas': 'servicios',
    'menu-qr': 'servicios',
    'catalogo-b2b': 'ventas',
    vitrina: 'comercio',
    encargo: 'comercio',
    'tu-cuenta': 'digital',
    'taller-pos': 'servicios',
  };

  const categories = [
    { id: 'comercio' as const, title: 'Comercio', desc: 'Plantillas y herramientas para tiendas y negocios minoristas.', icon: Store, tone: 'blue' },
    { id: 'servicios' as const, title: 'Servicios', desc: 'Soluciones para profesionales y prestadores de servicios.', icon: User, tone: 'green' },
    { id: 'ventas' as const, title: 'Ventas', desc: 'Optimiza tu proceso de ventas y atención al cliente.', icon: ShoppingCart, tone: 'violet' },
    { id: 'digital' as const, title: 'Digital', desc: 'Herramientas digitales para llevar tu negocio al siguiente nivel.', icon: Monitor, tone: 'peach' },
  ];

  const filteredTemplates = $derived(
    templates.filter(t => {
      const matchSide = filterSide === 'all' || t.side === filterSide;
      const matchSurface = filterSurface === 'all' || t.surface === filterSurface;
      const cat = categoryById[t.id];
      const matchCategory = filterCategory === 'all' || cat === filterCategory;
      const catTitle = categories.find((c) => c.id === cat)?.title ?? '';
      const q = searchQuery.trim().toLowerCase();
      const matchSearch = !q || t.name.toLowerCase().includes(q) || t.summary.toLowerCase().includes(q) || catTitle.toLowerCase().includes(q);
      return matchSide && matchSurface && matchCategory && matchSearch;
    })
  );

  function launch(t: { id: string; target?: ViewMode; studio?: boolean }) {
    if ('studio' in t && (t as any).studio) negocioId = t.id;
    else if (t.target) activeView = t.target;
  }

  function scrollTo(id: string) {
    document.getElementById(id)?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }

  function goNav(id: 'inicio' | 'planes' | 'negocios' | 'dispositivos') {
    activeNav = id;
    if (id === 'inicio') {
      filterSide = 'all';
      filterCategory = 'all';
      filterSurface = 'all';
      scrollTo('inicio');
      return;
    }
    if (id === 'negocios') {
      filterSide = 'negocio';
      filterCategory = 'all';
    }
    if (id === 'dispositivos' || id === 'planes') {
      filterSide = 'all';
      filterCategory = 'all';
    }
    scrollTo('todas');
  }

  function openCategory(id: 'comercio' | 'servicios' | 'ventas' | 'digital') {
    filterCategory = id;
    filterSide = 'all';
    filterSurface = 'all';
    activeNav = 'inicio';
    scrollTo('todas');
  }

  function runSearch() {
    filterCategory = 'all';
    filterSide = 'all';
    filterSurface = 'all';
    scrollTo('todas');
  }

  function exploreAll() {
    searchQuery = '';
    filterCategory = 'all';
    filterSide = 'all';
    filterSurface = 'all';
    scrollTo('todas');
  }

  function backToPos() {
    if (onBack) onBack();
    else window.location.assign('http://localhost:5173');
  }
</script>

{#snippet brandMark()}
  <svg viewBox="0 0 24 24" aria-hidden="true">
    <rect x="2.5" y="2.5" width="8.2" height="8.2" rx="2.2" />
    <rect x="13.3" y="2.5" width="8.2" height="8.2" rx="2.2" />
    <rect x="2.5" y="13.3" width="8.2" height="8.2" rx="2.2" />
    <rect x="13.3" y="13.3" width="8.2" height="8.2" rx="2.2" opacity="0.45" />
  </svg>
{/snippet}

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
  <div class="landing" id="inicio">
    <div class="hero-stage">
      <div class="hero-arc" aria-hidden="true"></div>
      <header class="site-nav">
        <div class="nav-inner">
          <div class="brand">
            <span class="mark">{@render brandMark()}</span>
            <span class="brand-text">
              <span class="brand-name">OmniServ</span>
              <span class="brand-sub">Servicios &amp; Plantillas</span>
            </span>
          </div>

          <nav class="nav-links" aria-label="Secciones">
            <button type="button" class="nav-link" class:active={activeNav === 'inicio'} aria-current={activeNav === 'inicio' ? 'page' : undefined} onclick={() => goNav('inicio')}>Inicio</button>
            <button type="button" class="nav-link" class:active={activeNav === 'planes'} aria-current={activeNav === 'planes' ? 'page' : undefined} onclick={() => goNav('planes')}>Planes</button>
            <button type="button" class="nav-link" class:active={activeNav === 'negocios'} aria-current={activeNav === 'negocios' ? 'page' : undefined} onclick={() => goNav('negocios')}>Negocios</button>
            <button type="button" class="nav-link" class:active={activeNav === 'dispositivos'} aria-current={activeNav === 'dispositivos' ? 'page' : undefined} onclick={() => goNav('dispositivos')}>Dispositivos</button>
          </nav>

          <div class="nav-actions">
            <button type="button" class="btn-plan" onclick={() => (activeView = 'arma-tu-plan')}>
              <SlidersHorizontal size={16} />
              <span>Arma tu plan</span>
            </button>
            <button type="button" class="btn-pos" onclick={backToPos}>
              <span>Volver a OmniServ Web (POS)</span>
              <ExternalLink size={15} />
            </button>
          </div>
        </div>
      </header>

      <section class="hero">
        <div class="hero-inner">
          <div class="hero-copy">
            <span class="hero-pill"><Sparkles size={14} /> +100 plantillas y servicios</span>
            <h1>Tu negocio, más <br />simple y <span class="fade">organizado.</span></h1>
            <p class="hero-sub">Explora plantillas listas para usar, servicios digitales y herramientas que te ayudan a gestionar, vender y hacer crecer tu negocio.</p>

            <form class="hero-search" onsubmit={(e) => { e.preventDefault(); runSearch(); }}>
              <label class="sr-only" for="plantilla-search">Buscar plantilla por nombre o categoría</label>
              <Search size={18} aria-hidden="true" />
              <input
                id="plantilla-search"
                type="search"
                bind:value={searchQuery}
                placeholder="Buscar plantilla por nombre o categoría..."
              />
              <button type="submit" class="hs-go" aria-label="Buscar">
                <ArrowRight size={18} />
              </button>
            </form>

            <ul class="hero-features">
              <li class="hf"><Zap size={18} aria-hidden="true" /><span>Rápido y fácil<br />de implementar</span></li>
              <li class="hf"><Shield size={18} aria-hidden="true" /><span>Seguridad<br />garantizada</span></li>
              <li class="hf"><MonitorSmartphone size={18} aria-hidden="true" /><span>Compatible en<br />todos tus dispositivos</span></li>
              <li class="hf"><Headphones size={18} aria-hidden="true" /><span>Soporte y<br />actualizaciones</span></li>
            </ul>
          </div>

          <div class="stage" aria-hidden="true">
            <div class="pedestal">
              <div class="pedestal-top"></div>
              <div class="pedestal-body"></div>
            </div>

            <div class="laptop">
              <div class="laptop-bezel">
                <div class="laptop-screen">
                  <aside class="d-side">
                    <div class="d-brand">
                      <span class="mark inv">{@render brandMark()}</span>
                      <strong>OmniServ</strong>
                    </div>
                    <nav class="d-nav">
                      <span class="d-item on"><Home size={14} /> Inicio</span>
                      <span class="d-item"><ShoppingBag size={14} /> Ventas</span>
                      <span class="d-item"><Users size={14} /> Clientes</span>
                      <span class="d-item"><Package size={14} /> Inventario</span>
                      <span class="d-item"><ChartLine size={14} /> Reportes</span>
                      <span class="d-item"><Settings size={14} /> Configuración</span>
                    </nav>
                  </aside>
                  <div class="d-main">
                    <header class="d-top">
                      <span></span>
                      <span class="d-user"><span class="d-avatar">AG</span> Ariel Guevara <ChevronDown size={12} /></span>
                    </header>
                    <h2>Hola, Bienvenido</h2>
                    <p>Aquí tienes un resumen de tu negocio.</p>
                    <div class="d-stats">
                      <article>
                        <span>Ventas de hoy</span>
                        <strong>$12,480</strong>
                        <em>+ 12%</em>
                      </article>
                      <article>
                        <span>Clientes nuevos</span>
                        <strong>48</strong>
                        <em>+ 9%</em>
                      </article>
                      <article>
                        <span>Productos vendidos</span>
                        <strong>124</strong>
                        <em>+ 15%</em>
                      </article>
                    </div>
                    <div class="d-chart">
                      <div class="d-chart-head">
                        <strong>Ventas</strong>
                        <span>Últimos 7 días <ChevronDown size={11} /></span>
                      </div>
                      <svg viewBox="0 0 340 128" class="d-line">
                        <text x="0" y="16">100</text>
                        <text x="0" y="42">80</text>
                        <text x="0" y="68">60</text>
                        <text x="0" y="100">20</text>
                        <text x="0" y="122">0</text>
                        <path d="M36 96 C 54 92, 66 74, 84 80 C 104 86, 112 60, 132 66 C 154 72, 162 50, 184 56 C 206 62, 216 38, 238 44 C 262 50, 274 30, 298 28 C 316 26, 326 16, 336 12" />
                      </svg>
                      <div class="d-days"><span>Lun</span><span>Mar</span><span>Mié</span><span>Jue</span><span>Vie</span><span>Sáb</span><span>Dom</span></div>
                    </div>
                  </div>
                </div>
                <div class="laptop-chin"></div>
              </div>
            </div>

            <div class="phone">
              <div class="phone-screen">
                <div class="p-status"><span>9:41</span><span class="p-sys"><Signal size={11} /><Wifi size={11} /><BatteryFull size={13} /></span></div>
                <div class="p-head">
                  <span class="mark inv">{@render brandMark()}</span>
                  <strong>OmniServ</strong>
                  <Menu size={16} />
                </div>
                <h3>Hola, Ariel</h3>
                <p>Tu negocio en<br />un solo lugar.</p>
                <article class="p-card">
                  <div class="p-card-top"><span>Ventas de hoy</span><em>+ 12%</em></div>
                  <strong>$12,480</strong>
                  <svg viewBox="0 0 148 56" class="p-line">
                    <path d="M2 42 C 16 40, 22 30, 36 34 C 52 38, 56 22, 72 26 C 88 30, 94 16, 110 20 C 124 24, 132 12, 146 10" />
                  </svg>
                </article>
                <nav class="p-tab">
                  <span class="on"><Home size={14} /> Inicio</span>
                  <span><User size={14} /> Clientes</span>
                  <span><Ellipsis size={14} /> Más</span>
                </nav>
              </div>
            </div>
          </div>
        </div>
      </section>
    </div>

    <section class="solutions" id="soluciones" aria-labelledby="soluciones-title">
      <div class="solutions-inner">
        <div class="sol-copy">
          <p class="eyebrow">Plantillas y servicios <span></span></p>
          <h2 id="soluciones-title">Soluciones para cada<br /><span class="sol-line">necesidad de tu <span>negocio.</span></span></h2>
          <p>Encuentra la plantilla o servicio ideal y empieza a crear, organizar y gestionar tu negocio de forma fácil y profesional.</p>
          <button type="button" class="explore" onclick={exploreAll}>
            Explorar todas las categorías <ArrowRight size={16} />
          </button>
        </div>

        <div class="sol-right">
          <dl class="stats">
            <div><dt>+100</dt><dd>Plantillas y servicios</dd></div>
            <div><dt>6</dt><dd>Categorías principales</dd></div>
            <div><dt>99.9%</dt><dd>Disponibilidad</dd></div>
            <div><dt>24/7</dt><dd>Soporte técnico</dd></div>
          </dl>

          <div class="cat-grid">
            {#each categories as card (card.id)}
              {@const Icon = card.icon}
              <button type="button" class="cat-card {card.tone}" onclick={() => openCategory(card.id)}>
                <span class="cat-ico"><Icon size={20} /></span>
                <span class="cat-title">{card.title}</span>
                <span class="cat-desc">{card.desc}</span>
                <span class="cat-go" aria-hidden="true"><ArrowRight size={16} /></span>
              </button>
            {/each}
          </div>
        </div>
      </div>
    </section>

    <section class="all" id="todas">
      <div class="section-inner">
        <div class="section-head">
          <h2>
            {#if filterCategory === 'all'}
              Todas las plantillas y servicios
            {:else}
              {categories.find((c) => c.id === filterCategory)?.title}
            {/if}
          </h2>
        </div>

        <div class="filters">
          <div class="filter-group" role="group" aria-label="Destino">
            <button type="button" class="chip" class:on={filterSide === 'all'} aria-pressed={filterSide === 'all'} onclick={() => (filterSide = 'all')}>Todas ({templates.length})</button>
            <button type="button" class="chip" class:on={filterSide === 'consumidor'} aria-pressed={filterSide === 'consumidor'} onclick={() => (filterSide = 'consumidor')}>Para clientes ({templates.filter(t => t.side === 'consumidor').length})</button>
            <button type="button" class="chip" class:on={filterSide === 'negocio'} aria-pressed={filterSide === 'negocio'} onclick={() => (filterSide = 'negocio')}>Para el negocio ({templates.filter(t => t.side === 'negocio').length})</button>
          </div>
          <div class="filter-group" role="group" aria-label="Dispositivo">
            <button type="button" class="chip" class:on={filterSurface === 'all'} aria-pressed={filterSurface === 'all'} onclick={() => (filterSurface = 'all')}>Todos</button>
            <button type="button" class="chip" class:on={filterSurface === 'phone'} aria-pressed={filterSurface === 'phone'} onclick={() => (filterSurface = 'phone')}><Smartphone size={14} /> Teléfono</button>
            <button type="button" class="chip" class:on={filterSurface === 'web'} aria-pressed={filterSurface === 'web'} onclick={() => (filterSurface = 'web')}><Monitor size={14} /> Web</button>
          </div>
          <div class="filter-group" role="group" aria-label="Categoría">
            <button type="button" class="chip" class:on={filterCategory === 'all'} aria-pressed={filterCategory === 'all'} onclick={() => (filterCategory = 'all')}>Todas las categorías</button>
            {#each categories as c (c.id)}
              <button type="button" class="chip" class:on={filterCategory === c.id} aria-pressed={filterCategory === c.id} onclick={() => (filterCategory = c.id)}>{c.title}</button>
            {/each}
          </div>
        </div>

        {#if filteredTemplates.length === 0}
          <p class="empty">Ninguna plantilla coincide con esa búsqueda.</p>
        {/if}

        <div class="all-grid">
          {#each filteredTemplates as t (t.id)}
            <article class="tpl-card">
              <div class="tpl-top">
                <span class="tpl-badge" class:hot={t.badge === 'MÁS POPULAR'}>{t.badge}</span>
                <span class="tpl-surface">
                  {#if t.surface === 'phone'}<Smartphone size={13} /> Teléfono{:else}<Monitor size={13} /> Web{/if}
                </span>
              </div>
              <h3 class="tpl-title">{t.name}</h3>
              <p class="tpl-desc">{t.summary}</p>
              <div class="tpl-plan"><Shield size={13} /> <span>{t.planIncluded}</span></div>
              <button type="button" class="tpl-btn" onclick={() => launch(t as any)}>
                <span>{('studio' in t && (t as any).studio) ? 'Personalizar y probar' : 'Probar en vivo'}</span>
                <ArrowRight size={16} />
              </button>
            </article>
          {/each}
        </div>
      </div>
    </section>

    <footer class="site-foot">
      <span>OmniServ · Servicios &amp; Plantillas</span>
      <button type="button" class="foot-link" onclick={() => (activeView = 'arma-tu-plan')}>Arma tu plan →</button>
    </footer>
  </div>
{/if}

<style>
  .landing {
    min-height: 100vh;
    background: #f4f6f8;
    color: #121826;
    font-family: var(--font-sans, 'Plus Jakarta Sans', system-ui, sans-serif);
  }
  .landing :global(*) { box-sizing: border-box; }
  .sr-only {
    position: absolute; width: 1px; height: 1px; padding: 0; margin: -1px;
    overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; border: 0;
  }

  .hero-stage {
    position: relative;
    color: #f7f8fb;
    background:
      radial-gradient(48% 70% at 96% -12%, rgba(255, 255, 255, 0.34), transparent 46%),
      radial-gradient(36% 42% at 78% 0%, rgba(226, 232, 240, 0.12), transparent 62%),
      linear-gradient(180deg, #161d26 0%, #0e141b 68%, #10161c 100%);
    overflow: hidden;
  }
  .hero-arc {
    position: absolute;
    width: 880px; height: 880px;
    right: -240px; top: -360px;
    border-radius: 50%;
    background: radial-gradient(circle, rgba(255,255,255,0.2), rgba(255,255,255,0.04) 40%, transparent 66%);
    pointer-events: none;
  }

  .site-nav { position: relative; z-index: 2; }
  .nav-inner {
    position: relative;
    max-width: 1500px;
    margin: 0 auto;
    padding: 20px 36px 4px;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 20px;
  }
  .brand { display: flex; align-items: center; gap: 12px; min-width: 0; }
  .mark {
    width: 42px; height: 42px; flex: none;
    display: grid; place-items: center;
    background: #f4f6f8; color: #1b2128;
    border-radius: 12px;
  }
  .mark :global(svg) { width: 22px; height: 22px; display: block; }
  .mark :global(rect) { fill: currentColor; }
  .mark.inv {
    width: 22px; height: 22px; border-radius: 6px;
    background: #1b2128; color: #fff;
  }
  .mark.inv :global(svg) { width: 13px; height: 13px; }
  .brand-text { display: flex; flex-direction: column; line-height: 1.15; }
  .brand-name { font-size: 16px; font-weight: 800; letter-spacing: -0.03em; color: #fff; }
  .brand-sub { font-size: 12px; font-weight: 500; color: #b4bdc8; }

  .nav-links {
    position: absolute; left: 50%; transform: translateX(-50%);
    display: flex; align-items: center; gap: 8px;
  }
  .nav-link {
    background: none; border: none; cursor: pointer;
    color: #d5dbe3; font-size: 15px; font-weight: 500;
    min-height: 44px; padding: 8px 14px;
    position: relative;
  }
  .nav-link:hover { color: #fff; }
  .nav-link.active { color: #fff; font-weight: 600; }
  .nav-link.active::after {
    content: '';
    position: absolute; left: 14px; right: 14px; bottom: 6px;
    height: 2px; border-radius: 2px; background: #fff;
  }
  .nav-actions { display: flex; justify-content: flex-end; align-items: center; gap: 12px; margin-left: auto; }
  .btn-plan, .btn-pos {
    display: inline-flex; align-items: center; justify-content: center; gap: 8px;
    min-height: 44px; padding: 0 16px; border-radius: 999px;
    font-size: 14px; font-weight: 600; cursor: pointer; white-space: nowrap;
  }
  .btn-plan { background: #f6f3ee; color: #1c1c1c; border: 1px solid #f6f3ee; }
  .btn-plan:hover { background: #fff; }
  .btn-pos { background: transparent; color: #fff; border: 1px solid rgba(255,255,255,0.42); }
  .btn-pos:hover { background: rgba(255,255,255,0.06); }

  .hero { position: relative; z-index: 1; }
  .hero-inner {
    max-width: 1500px; margin: 0 auto;
    padding: 12px 36px 0;
    display: grid; grid-template-columns: minmax(0, 1fr) minmax(460px, 1fr);
    gap: 32px; align-items: center;
  }
  .hero-pill {
    display: inline-flex; align-items: center; gap: 8px;
    padding: 7px 12px; border-radius: 999px;
    background: rgba(255,255,255,0.06);
    border: 1px solid rgba(255,255,255,0.12);
    color: #e7edf3; font-size: 13px; font-weight: 600;
  }
  .hero-copy h1 {
    margin: 20px 0 18px;
    font-size: clamp(50px, 4.4vw, 66px);
    font-weight: 800; letter-spacing: -0.038em; line-height: 1.12; color: #f7f8fb;
  }
  .fade { color: #e7eef5; }
  @supports ((-webkit-background-clip: text) or (background-clip: text)) {
    .fade {
      background: linear-gradient(100deg, #ffffff 8%, #eef3f8 72%, #d5dee8 100%);
      -webkit-background-clip: text; background-clip: text; color: transparent;
    }
  }
  .hero-sub {
    margin: 0 0 26px; max-width: 500px;
    color: #c9d2dc; font-size: 17px; line-height: 1.7; font-weight: 450;
  }
  .hero-search {
    display: flex; align-items: center; gap: 8px;
    width: 100%; max-width: 540px; min-height: 58px;
    padding: 6px 6px 6px 16px; border-radius: 999px;
    background: #f4f6f8; color: #98a2ae;
    box-shadow: 0 16px 40px -24px rgba(0,0,0,0.7);
  }
  .hero-search input {
    flex: 1; min-width: 0; border: none; outline: none; background: transparent;
    color: #121826; font-size: 15px; font-family: inherit; padding: 8px 4px;
  }
  .hero-search input::placeholder { color: #9aa6b2; }
  .hs-go {
    width: 44px; height: 44px; flex: none; border: none; border-radius: 50%;
    background: #1a2129; color: #fff; cursor: pointer;
    display: grid; place-items: center;
  }
  .hs-go:hover { background: #0e141b; }
  .hero-features {
    list-style: none; margin: 32px 0 8px; padding: 0;
    display: grid; grid-template-columns: 1.02fr 0.92fr 1.38fr 1.05fr;
    max-width: none; gap: 0;
  }
  .hf {
    display: flex; align-items: flex-start; gap: 8px;
    padding: 0 8px; color: #e4ebf2;
    border-left: 1px solid rgba(255,255,255,0.14);
  }
  .hf:first-child { border-left: none; padding-left: 0; }
  .hf :global(svg) { flex: none; margin-top: 1px; }
  .hf span { font-size: 13px; font-weight: 600; line-height: 1.35; letter-spacing: -0.015em; color: #e4ebf2; }

  .stage { position: relative; height: 508px; min-width: 0; }
  .pedestal {
    position: absolute; left: -8%; right: -6%; bottom: -24px; height: 128px;
    z-index: 0; pointer-events: none;
  }
  .pedestal-top {
    position: absolute; left: 4%; right: 2%; top: 0; height: 58px; z-index: 2;
    border-radius: 50%;
    background: radial-gradient(ellipse at 50% 38%, #e4eaef 0%, #b4bdc6 22%, #7d868e 55%, #4a525a 100%);
    box-shadow: inset 0 1px 0 rgba(255,255,255,0.65), 0 12px 18px rgba(0,0,0,0.2);
  }
  .pedestal-body {
    position: absolute; left: 8%; right: 6%; top: 26px; bottom: 0; height: auto; margin: 0; z-index: 1;
    background: linear-gradient(180deg, #8b949c 0%, #5c656d 16%, #343b42 46%, #161b20 100%);
    border-radius: 0 0 50% 50% / 0 0 30% 30%;
  }
  .laptop {
    position: absolute; z-index: 1; left: 0; bottom: 76px; width: calc(100% - 108px);
    filter: drop-shadow(0 26px 14px rgba(0,0,0,0.34));
  }
  .laptop-bezel {
    background: linear-gradient(180deg, #2a3038, #14181d);
    border: 1px solid #3a424c;
    border-radius: 16px 16px 12px 12px;
    padding: 8px 8px 0;
  }
  .laptop-screen {
    background: #f3f5f7; color: #1c2430;
    border-radius: 8px 8px 0 0;
    height: 372px; overflow: hidden;
    display: grid; grid-template-columns: 136px minmax(0, 1fr);
  }
  .laptop-chin {
    height: 13px; position: relative;
    background: linear-gradient(180deg, #2c333b, #12161a);
    border-radius: 0 0 10px 10px;
  }
  .laptop-chin::after {
    content: ''; position: absolute; left: 50%; top: 0; transform: translateX(-50%);
    width: 64px; height: 5px; background: #0c0f13; border-radius: 0 0 8px 8px;
  }
  .d-side { background: #f7f8fa; border-right: 1px solid #e7ebf0; padding: 16px 10px 12px; }
  .d-brand { display: flex; align-items: center; gap: 8px; margin-bottom: 18px; }
  .d-brand strong { font-size: 13px; letter-spacing: -0.02em; }
  .d-nav { display: flex; flex-direction: column; gap: 2px; }
  .d-item {
    display: flex; align-items: center; gap: 8px;
    font-size: 12px; font-weight: 600; color: #66707c;
    padding: 7px 8px; border-radius: 8px; white-space: nowrap;
  }
  .d-item.on { background: #eceff3; color: #1c2430; }
  .d-main { padding: 14px 58px 12px 16px; min-width: 0; }
  .d-top { display: flex; justify-content: flex-end; margin-bottom: 6px; }
  .d-user {
    display: inline-flex; align-items: center; gap: 6px;
    font-size: 12px; font-weight: 700; color: #334155;
  }
  .d-avatar {
    width: 22px; height: 22px; border-radius: 50%;
    background: #d9dee6; color: #334155;
    display: grid; place-items: center; font-size: 9px; font-weight: 800;
  }
  .d-main h2 { margin: 0; font-size: 20px; letter-spacing: -0.03em; line-height: 1.2; }
  .d-main > p { margin: 4px 0 14px; font-size: 13px; line-height: 1.4; color: #8b95a3; }
  .d-stats { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; }
  .d-stats article {
    background: #fff; border: 1px solid #eef1f4; border-radius: 12px; padding: 12px 8px 10px;
  }
  .d-stats span {
    display: block;
    font-size: 11.5px; color: #8b95a3; font-weight: 600; line-height: 1.3;
    letter-spacing: -0.02em; white-space: nowrap;
  }
  .d-stats strong { display: block; margin-top: 6px; font-size: 18px; letter-spacing: -0.03em; line-height: 1.15; }
  .d-stats em { font-style: normal; color: #1f9d57; font-size: 12px; font-weight: 700; }
  .d-chart {
    margin-top: 12px; background: #fff; border: 1px solid #eef1f4; border-radius: 12px; padding: 12px 12px 10px;
  }
  .d-chart-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 4px; }
  .d-chart-head strong { font-size: 13px; }
  .d-chart-head span { display: inline-flex; align-items: center; gap: 4px; font-size: 11px; color: #8b95a3; font-weight: 600; }
  .d-line { width: 100%; height: 108px; display: block; }
  .d-line text { font-size: 10px; fill: #b0b8c2; }
  .d-line path { fill: none; stroke: #4f86e8; stroke-width: 2.4; stroke-linecap: round; }
  .d-days {
    display: grid; grid-template-columns: repeat(7, 1fr);
    margin-left: 22px; font-size: 11px; color: #9aa3ae; text-align: center;
  }
  .phone {
    position: absolute; z-index: 2; right: -12px; bottom: 66px; width: 168px;
    background: #111418; border-radius: 28px; padding: 7px;
    border: 1px solid #2c3138;
    box-shadow: 0 22px 28px rgba(0,0,0,0.32);
  }
  .phone-screen {
    background: #f7f8fa; color: #1c2430; border-radius: 22px;
    min-height: 378px; padding: 10px 12px 0;
    display: flex; flex-direction: column;
  }
  .p-status, .p-sys { display: flex; align-items: center; justify-content: space-between; }
  .p-status { font-size: 11px; font-weight: 700; padding: 0 2px 8px; }
  .p-sys { gap: 4px; }
  .p-head { display: grid; grid-template-columns: 22px 1fr auto; align-items: center; gap: 8px; }
  .p-head strong { font-size: 13px; }
  .phone-screen h3 { margin: 16px 0 0; font-size: 16px; letter-spacing: -0.03em; line-height: 1.2; }
  .phone-screen > p { margin: 4px 0 12px; font-size: 11px; line-height: 1.4; color: #8b95a3; }
  .p-card { background: #fff; border: 1px solid #e8edf2; border-radius: 14px; padding: 10px 12px; }
  .p-card-top { display: flex; justify-content: space-between; align-items: center; gap: 8px; }
  .p-card-top span { font-size: 11px; color: #8b95a3; font-weight: 600; white-space: nowrap; }
  .p-card-top em, .p-card strong { font-style: normal; }
  .p-card-top em { color: #1f9d57; font-size: 11px; font-weight: 700; }
  .p-card strong { display: block; margin: 6px 0 2px; font-size: 18px; letter-spacing: -0.03em; }
  .p-line { width: 100%; height: 52px; display: block; }
  .p-line path { fill: none; stroke: #4f86e8; stroke-width: 2; stroke-linecap: round; }
  .p-tab {
    margin-top: auto; display: grid; grid-template-columns: repeat(3, 1fr);
    border-top: 1px solid #e7ebf0; padding: 7px 0 8px; text-align: center;
  }
  .p-tab span {
    display: flex; flex-direction: column; align-items: center; gap: 2px;
    font-size: 11px; font-weight: 700; color: #98a2ae; line-height: 1.2;
  }
  .p-tab .on { color: #1c2430; }

  .solutions { padding: 44px 36px 36px; background: #f7f8fa; }
  .solutions-inner {
    max-width: 1500px; margin: 0 auto;
    display: grid; grid-template-columns: minmax(300px, 0.78fr) minmax(0, 1.28fr);
    gap: 36px 56px; align-items: start;
  }
  .eyebrow {
    display: flex; align-items: center; gap: 12px;
    margin: 8px 0 0;
    font-size: 12px; font-weight: 700; letter-spacing: 0.14em;
    text-transform: uppercase; color: #9aa8c0;
  }
  .eyebrow span { width: 42px; height: 1px; background: #d5dbe6; }
  .sol-copy h2 {
    margin: 16px 0 18px;
    font-size: clamp(36px, 3.1vw, 48px);
    font-weight: 800; letter-spacing: -0.035em; line-height: 1.16; color: #151b26;
  }
  .sol-line { display: block; white-space: nowrap; }
  .sol-copy h2 .sol-line span { color: #8b97ab; font-weight: 700; }
  .sol-copy p { margin: 0 0 28px; max-width: 380px; color: #5d6b80; font-size: 16px; line-height: 1.65; }
  .explore {
    display: inline-flex; align-items: center; gap: 8px;
    min-height: 46px; padding: 0 18px; border: none; border-radius: 999px;
    background: #151b24; color: #fff; cursor: pointer;
    font-size: 14px; font-weight: 650; font-family: inherit;
  }
  .explore:hover { background: #0e141b; }
  .stats {
    display: grid; grid-template-columns: repeat(4, 1fr);
    margin: 6px 0 22px;
  }
  .stats div { padding: 0 16px; border-left: 1px solid #e3e7ee; }
  .stats div:first-child { border-left: none; padding-left: 2px; }
  .stats dt { font-size: 34px; font-weight: 800; letter-spacing: -0.03em; line-height: 1.1; color: #151b26; }
  .stats dd { margin: 8px 0 0; font-size: 14px; line-height: 1.35; color: #8b95a6; }
  .cat-grid { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 18px; }
  .cat-card {
    display: flex; flex-direction: column; align-items: flex-start; text-align: left;
    min-height: 208px; padding: 22px 18px 16px;
    background: #fff; border: 1px solid #eef1f5; border-radius: 22px;
    box-shadow: 0 10px 28px -18px rgba(16, 24, 40, 0.35);
    cursor: pointer; font-family: inherit; color: inherit;
  }
  .cat-card:hover { border-color: #e2e8f0; box-shadow: 0 16px 32px -20px rgba(16, 24, 40, 0.4); }
  .cat-ico {
    width: 46px; height: 46px; border-radius: 50%;
    display: grid; place-items: center; margin-bottom: 20px;
  }
  .blue .cat-ico { background: #e7eefc; color: #3e4f78; }
  .green .cat-ico { background: #e5f6ea; color: #3c8f5c; }
  .violet .cat-ico { background: #f3e9fb; color: #8b5cf6; }
  .peach .cat-ico { background: #fde8df; color: #d26a45; }
  .cat-title { font-size: 17px; font-weight: 800; letter-spacing: -0.02em; margin-bottom: 8px; line-height: 1.25; }
  .cat-desc { font-size: 14px; line-height: 1.5; color: #7b8798; }
  .cat-go {
    margin-top: auto; align-self: flex-end;
    width: 34px; height: 34px; border-radius: 50%;
    border: 1px solid #e6e8ee; display: grid; place-items: center; color: #1c2430;
  }
  .green .cat-go { background: #e7f6ec; border-color: transparent; color: #3c8f5c; }

  .all { background: #f4f6f8; padding: 12px 32px 64px; }
  .section-inner { max-width: 1500px; margin: 0 auto; border-top: 1px solid #e6e9ef; padding-top: 48px; }
  .section-head h2 { margin: 0; font-size: clamp(26px, 3vw, 34px); font-weight: 800; letter-spacing: -0.03em; }
  .filters { display: flex; flex-wrap: wrap; gap: 14px 18px; margin: 18px 0 22px; }
  .filter-group { display: flex; flex-wrap: wrap; gap: 8px; }
  .chip {
    display: inline-flex; align-items: center; gap: 6px;
    min-height: 40px; padding: 0 14px; border-radius: 999px;
    background: #fff; border: 1px solid #e5e7eb; color: #475569;
    font-size: 13px; font-weight: 600; font-family: inherit; cursor: pointer;
  }
  .chip:hover { border-color: #cbd5e1; }
  .chip.on { background: #151b24; color: #fff; border-color: #151b24; }
  .empty { margin: 0 0 16px; color: #64748b; }
  .all-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(280px, 1fr)); gap: 16px; }
  .tpl-card {
    background: #fff; border: 1px solid #e8edf2; border-radius: 16px;
    padding: 18px; display: flex; flex-direction: column; gap: 10px;
  }
  .tpl-card:hover { border-color: #dbe2ea; box-shadow: 0 14px 28px -20px rgba(15, 23, 42, 0.35); }
  .tpl-top { display: flex; align-items: center; justify-content: space-between; gap: 8px; }
  .tpl-badge {
    font-size: 10px; font-weight: 800; letter-spacing: 0.04em;
    background: #f3f0e8; color: #6b5b3e; padding: 3px 8px; border-radius: 999px;
  }
  .tpl-badge.hot { background: #e7eefc; color: #31456f; }
  .tpl-surface { display: inline-flex; align-items: center; gap: 4px; font-size: 11px; font-weight: 700; color: #94a3b8; }
  .tpl-title { margin: 0; font-size: 16px; font-weight: 800; letter-spacing: -0.02em; line-height: 1.3; }
  .tpl-desc { margin: 0; flex: 1; font-size: 13.5px; line-height: 1.5; color: #64748b; }
  .tpl-plan {
    display: flex; align-items: center; gap: 7px;
    font-size: 12px; font-weight: 600; color: #475569;
    background: #f8fafc; border: 1px solid #eef1f6; border-radius: 10px; padding: 8px 10px;
  }
  .tpl-btn {
    min-height: 44px; display: inline-flex; align-items: center; justify-content: center; gap: 8px;
    background: #151b24; color: #fff; border: none; border-radius: 12px;
    font-size: 14px; font-weight: 700; font-family: inherit; cursor: pointer;
  }
  .tpl-btn:hover { background: #0e141b; }
  .site-foot {
    max-width: 1500px; margin: 0 auto; padding: 8px 36px 36px;
    display: flex; justify-content: space-between; align-items: center; gap: 12px;
    color: #94a3b8; font-size: 13px;
  }
  .foot-link { background: none; border: none; cursor: pointer; font-size: 13px; font-weight: 700; color: #151b26; font-family: inherit; min-height: 44px; }
  .foot-link:hover { color: #31456f; }

  .nav-link:focus-visible, .btn-plan:focus-visible, .btn-pos:focus-visible,
  .hs-go:focus-visible, .explore:focus-visible, .cat-card:focus-visible,
  .chip:focus-visible, .tpl-btn:focus-visible, .foot-link:focus-visible {
    outline: 2px solid #8eb4f5; outline-offset: 3px;
  }
  .hero-search:focus-within { box-shadow: 0 0 0 3px rgba(255,255,255,0.28); }

  @media (prefers-reduced-motion: reduce) {
    .landing { scroll-behavior: auto; }
    .cat-card, .tpl-card, .btn-plan, .btn-pos, .hs-go, .explore, .tpl-btn { transition: none; }
  }

  @media (max-width: 1360px) {
    .nav-links { position: static; transform: none; }
  }
  @media (max-width: 1180px) {
    .nav-links { position: static; transform: none; flex-wrap: wrap; }
    .nav-inner { flex-wrap: wrap; }
    .nav-actions { margin-left: 0; }
    .hero-inner, .solutions-inner { grid-template-columns: 1fr; }
    .hero-inner { align-items: center; }
    .stage { height: 500px; max-width: 720px; }
    .laptop { width: calc(100% - 100px); bottom: 76px; }
    .phone { width: 156px; right: 0; bottom: 66px; }
    .laptop-screen { height: 360px; }
    .d-main { padding-right: 48px; }
    .sol-line { white-space: normal; }
    .cat-grid { grid-template-columns: 1fr 1fr; }
    .hero-features { max-width: none; }
  }
  @media (max-width: 720px) {
    .nav-inner, .hero-inner, .solutions, .all { padding-left: 16px; padding-right: 16px; }
    .hero-copy h1 { font-size: 34px; line-height: 1.16; margin: 16px 0 14px; }
    .hero-sub { font-size: 16px; line-height: 1.6; }
    .hero-search input { font-size: 14px; }
    .sol-copy h2 { font-size: 32px; }
    .nav-actions, .btn-plan, .btn-pos { width: 100%; }
    .nav-actions { flex-direction: column; }
    .hero-features { grid-template-columns: 1fr 1fr; gap: 14px 10px; }
    .hf { border-left: none; padding: 0; }
    .stats { grid-template-columns: 1fr 1fr; gap: 16px 8px; }
    .stats div { border-left: none; padding-left: 0; }
    .cat-grid { grid-template-columns: 1fr; }
    .stage { display: none; }
    .sol-copy h2 br { display: none; }
  }
</style>
