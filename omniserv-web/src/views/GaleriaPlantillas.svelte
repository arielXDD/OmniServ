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
    Sliders, Store, Smartphone, Monitor, Zap, Users, FileText, Truck,
    Headphones, ChevronRight, Flame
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

  // Selección destacada ("Más populares") mostrada en tarjetas limpias.
  const featured = [
    { id: 'tablero-dueno', title: 'Tablero del día', desc: 'Lo que el dueño mira al abrir: vendido hoy, tickets abiertos y lo que se está acabando.', icon: Store, badge: 'WEB' },
    { id: 'compras-prov', title: 'Compras y proveedores', desc: 'Pedidos a proveedores, qué ya llegó y qué sigue en camino.', icon: Truck, badge: 'WEB' },
    { id: 'personal-turnos', title: 'Personal y turnos', desc: 'Quién entra hoy, en qué horario y en qué lugar del negocio.', icon: Users, badge: 'WEB' },
    { id: 'listas-precio', title: 'Listas de precios', desc: 'Precio de mostrador y de mayoreo en la misma hoja, para corregirlo sin salir del escritorio.', icon: FileText, badge: 'WEB' },
    { id: 'conteo-escritorio', title: 'Conteos y mermas', desc: 'Lo que dice el sistema contra lo contado en anaquel, con la diferencia a la vista.', icon: Sliders, badge: 'WEB' },
    { id: 'tienda-ecommerce', title: 'Tienda Online & Escaparate', desc: 'Catálogo de productos y servicios con carrito, cálculo de IVA y selección de envío y pago en línea.', icon: ShoppingBag, badge: 'MÁS POPULAR' },
  ];

  // Abre una plantilla por id: las de estudio (negocio) usan negocioId; el resto, su target.
  function launch(t: { id: string; target?: ViewMode; studio?: boolean }) {
    if ('studio' in t && (t as any).studio) negocioId = t.id;
    else if (t.target) activeView = t.target;
  }

  function openCard(id: string) {
    const t = templates.find((x) => x.id === id);
    if (t) launch(t as any);
  }

  function scrollTo(id: string) {
    document.getElementById(id)?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Caveat:wght@600;700&display=swap" />
</svelte:head>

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
    <!-- Barra de navegación -->
    <header class="site-nav">
      <div class="nav-inner">
        <div class="brand">
          <div class="brand-logo"><img src="/logo_sinfondo.png" alt="OmniServ" /></div>
          <div class="brand-text">
            <span class="brand-name">OmniServ</span>
            <span class="brand-sub">Servicios &amp; Plantillas</span>
          </div>
          <span class="nav-tagline">Explora y prueba las interfaces interactivas para clientes y negocios según tu plan.</span>
        </div>

        <nav class="nav-links">
          <button type="button" class="nav-link active" onclick={() => scrollTo('inicio')}>Inicio</button>
          <button type="button" class="nav-link" onclick={() => scrollTo('populares')}>Planes</button>
          <button type="button" class="nav-link" onclick={() => { filterSide = 'negocio'; scrollTo('todas'); }}>Negocios</button>
          <button type="button" class="nav-link" onclick={() => scrollTo('todas')}>Dispositivos</button>
        </nav>

        <div class="nav-actions">
          <button type="button" class="btn-plan" onclick={() => (activeView = 'arma-tu-plan')}>
            <Sliders size={16} />
            <span>Arma tu plan</span>
          </button>
          <a href="http://localhost:5173" target="_blank" rel="noreferrer" class="btn-pos">
            <ExternalLink size={15} />
            <span>Volver a OmniServ Web (POS)</span>
          </a>
        </div>
      </div>
    </header>

    <!-- Hero -->
    <section class="hero">
      <div class="hero-inner">
        <div class="hero-copy">
          <span class="hero-pill"><Sparkles size={14} /> +100 plantillas y servicios</span>
          <h1 class="hero-title">Gestiona tu negocio<br />con soluciones <span class="accent">reales.</span></h1>
          <p class="hero-sub">Encuentra plantillas y servicios listos para usar, diseñados para ayudarte a vender, organizar y hacer crecer tu negocio.</p>

          <div class="hero-search">
            <Search size={20} class="hs-ico" />
            <input
              type="text"
              bind:value={searchQuery}
              placeholder="Buscar plantilla por nombre o categoría..."
              onkeydown={(e) => { if (e.key === 'Enter') scrollTo('todas'); }}
            />
            <button type="button" class="hs-go" aria-label="Buscar" onclick={() => scrollTo('todas')}>
              <ArrowRight size={20} />
            </button>
          </div>

          <div class="hero-features">
            <div class="hf"><Zap size={18} /><span>Rápido y fácil<br />de implementar</span></div>
            <div class="hf"><Shield size={18} /><span>Seguridad<br />garantizada</span></div>
            <div class="hf"><Monitor size={18} /><span>Compatible en<br />todos tus dispositivos</span></div>
            <div class="hf"><Headphones size={18} /><span>Soporte y<br />actualizaciones</span></div>
          </div>
        </div>

        <div class="hero-visual">
          <div class="hero-blob"></div>
          <img class="hero-img" src="/hero_devices.png" alt="OmniServ en laptop y teléfono" />
          <div class="hero-note-wrapper">
            <span class="hero-note-text">¡Tu negocio en un solo lugar!</span>
            <svg class="hero-note-arrow" viewBox="0 0 70 50" fill="none" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
              <path d="M 58 6 C 48 18, 30 28, 12 38" stroke="#dc2626" stroke-width="3" stroke-linecap="round" fill="none" />
              <path d="M 24 28 L 10 38 L 20 46" stroke="#dc2626" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" fill="none" />
            </svg>
          </div>
        </div>
      </div>
    </section>

    <!-- Más populares -->
    <section class="popular" id="populares">
      <div class="section-inner">
        <span class="section-pill"><Flame size={14} /> Más populares</span>
        <div class="section-head">
          <h2>Planes y plantillas más populares</h2>
          <button type="button" class="see-all" onclick={() => scrollTo('todas')}>
            Ver todos los planes <ArrowRight size={16} />
          </button>
        </div>
        <p class="section-sub">Las soluciones que más negocios están eligiendo.</p>

        <div class="pop-grid">
          {#each featured as card (card.id)}
            {@const Icon = card.icon}
            <button type="button" class="pop-card" onclick={() => openCard(card.id)}>
              <div class="pop-top">
                <span class="pop-icon"><Icon size={20} /></span>
                <span class="pop-badge" class:hot={card.badge === 'MÁS POPULAR'}>{card.badge}</span>
              </div>
              <h3 class="pop-title">{card.title}</h3>
              <p class="pop-desc">{card.desc}</p>
              <span class="pop-go" aria-hidden="true"><ChevronRight size={18} /></span>
            </button>
          {/each}
        </div>
      </div>
    </section>

    <!-- Todas las plantillas (catálogo completo + filtros) -->
    <section class="all" id="todas">
      <div class="section-inner">
        <div class="section-head">
          <h2>Todas las plantillas y servicios</h2>
        </div>

        <div class="filters">
          <div class="filter-group">
            <button type="button" class="chip" class:on={filterSide === 'all'} onclick={() => (filterSide = 'all')}>Todas ({templates.length})</button>
            <button type="button" class="chip" class:on={filterSide === 'consumidor'} onclick={() => (filterSide = 'consumidor')}>Para clientes ({templates.filter(t => t.side === 'consumidor').length})</button>
            <button type="button" class="chip" class:on={filterSide === 'negocio'} onclick={() => (filterSide = 'negocio')}>Para el negocio ({templates.filter(t => t.side === 'negocio').length})</button>
          </div>
          <div class="filter-group">
            <button type="button" class="chip" class:on={filterSurface === 'all'} onclick={() => (filterSurface = 'all')}>Todos</button>
            <button type="button" class="chip" class:on={filterSurface === 'phone'} onclick={() => (filterSurface = 'phone')}><Smartphone size={14} /> Teléfono</button>
            <button type="button" class="chip" class:on={filterSurface === 'web'} onclick={() => (filterSurface = 'web')}><Monitor size={14} /> Web</button>
          </div>
        </div>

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
    background: #ffffff;
    color: #0f172a;
    font-family: var(--font-sans, 'Plus Jakarta Sans', system-ui, sans-serif);
    scroll-behavior: smooth;
  }
  .landing :global(*) { box-sizing: border-box; }

  /* ---------- Nav ---------- */
  .site-nav {
    position: sticky;
    top: 0;
    z-index: 40;
    background: rgba(255, 255, 255, 0.9);
    backdrop-filter: saturate(180%) blur(8px);
    border-bottom: 1px solid #eef1f6;
  }
  .nav-inner {
    max-width: 1280px;
    margin: 0 auto;
    padding: 14px 28px;
    display: flex;
    align-items: center;
    gap: 20px;
  }
  .brand { display: flex; align-items: center; gap: 12px; min-width: 0; }
  .brand-logo {
    width: 44px; height: 44px; flex: none;
    background: #0f172a; border-radius: 12px;
    display: flex; align-items: center; justify-content: center; padding: 8px;
  }
  .brand-logo img { width: 100%; height: 100%; object-fit: contain; filter: brightness(0) invert(1); }
  .brand-text { display: flex; flex-direction: column; line-height: 1.1; }
  .brand-name { font-size: 17px; font-weight: 800; letter-spacing: -0.3px; }
  .brand-sub { font-size: 12px; color: #64748b; font-weight: 600; }
  .nav-tagline {
    max-width: 230px; margin-left: 6px; padding-left: 16px;
    border-left: 1px solid #e5e7eb;
    font-size: 11.5px; color: #94a3b8; line-height: 1.35;
  }

  .nav-links { display: flex; gap: 6px; margin-left: auto; }
  .nav-link {
    background: none; border: none; cursor: pointer;
    font-size: 14px; font-weight: 600; color: #475569;
    padding: 6px 10px; border-radius: 8px;
    position: relative;
  }
  .nav-link:hover { color: #0f172a; }
  .nav-link.active { color: #0f172a; }
  .nav-link.active::after {
    content: ''; position: absolute; left: 10px; right: 10px; bottom: -2px;
    height: 2px; background: #0f172a; border-radius: 2px;
  }

  .nav-actions { display: flex; align-items: center; gap: 10px; }
  .btn-plan, .btn-pos {
    display: inline-flex; align-items: center; gap: 8px;
    font-size: 13.5px; font-weight: 700; cursor: pointer;
    padding: 10px 16px; border-radius: 10px; text-decoration: none;
    transition: transform 0.12s ease, box-shadow 0.12s ease, background 0.12s ease;
  }
  .btn-plan { background: #fde68a; color: #1f2937; border: 1px solid #fcd34d; }
  .btn-plan:hover { background: #fcd34d; transform: translateY(-1px); }
  .btn-pos { background: #0f172a; color: #fff; border: 1px solid #0f172a; }
  .btn-pos:hover { background: #1e293b; transform: translateY(-1px); }

  /* ---------- Hero ---------- */
  .hero { background: #ffffff; padding: 40px 28px 64px; }
  .hero-inner {
    max-width: 1280px; margin: 0 auto;
    display: grid; grid-template-columns: 1.05fr 1fr; gap: 48px; align-items: center;
  }
  .hero-pill {
    display: inline-flex; align-items: center; gap: 7px;
    background: #eef2ff; color: #4f46e5;
    font-size: 12.5px; font-weight: 700;
    padding: 6px 14px; border-radius: 999px; margin-bottom: 22px;
  }
  .hero-title {
    font-size: clamp(38px, 5vw, 62px); font-weight: 800;
    letter-spacing: -1.5px; line-height: 1.04; margin: 0 0 18px;
  }
  .hero-title .accent {
    background: linear-gradient(90deg, #2563eb, #4f46e5);
    -webkit-background-clip: text; background-clip: text; color: transparent;
  }
  .hero-sub { font-size: 18px; color: #64748b; line-height: 1.5; margin: 0 0 28px; max-width: 520px; }

  .hero-search {
    display: flex; align-items: center; gap: 10px;
    background: #fff; border: 1px solid #e5e7eb; border-radius: 16px;
    padding: 8px 8px 8px 16px; box-shadow: 0 10px 30px -12px rgba(15, 23, 42, 0.18);
    max-width: 560px;
  }
  :global(.hs-ico) { color: #94a3b8; flex: none; }
  .hero-search input {
    flex: 1; border: none; outline: none; background: transparent;
    font-size: 15.5px; color: #0f172a; padding: 8px 4px;
  }
  .hero-search input::placeholder { color: #9aa6b6; }
  .hs-go {
    flex: none; width: 48px; height: 48px; border-radius: 12px;
    background: #0f172a; color: #fff; border: none; cursor: pointer;
    display: flex; align-items: center; justify-content: center;
    transition: background 0.12s ease, transform 0.12s ease;
  }
  .hs-go:hover { background: #1e293b; transform: translateX(2px); }

  .hero-features { display: flex; flex-wrap: wrap; gap: 28px; margin-top: 30px; }
  .hf { display: flex; align-items: center; gap: 10px; color: #0f172a; }
  .hf :global(svg) { color: #0f172a; flex: none; }
  .hf span { font-size: 12.5px; font-weight: 600; color: #475569; line-height: 1.3; }

  .hero-visual { position: relative; display: flex; justify-content: center; align-items: center; }
  .hero-blob {
    position: absolute; inset: -6% 0 0 6%;
    background: radial-gradient(60% 60% at 60% 40%, #eef2ff 0%, rgba(238, 242, 255, 0) 70%);
    border-radius: 50%; z-index: 0;
  }
  .hero-img {
    position: relative; z-index: 1; width: 100%; max-width: 620px;
    display: block;
    filter: drop-shadow(0 26px 36px rgba(15, 23, 42, 0.28)) drop-shadow(0 10px 14px rgba(15, 23, 42, 0.18));
    transition: transform 0.3s cubic-bezier(0.16, 1, 0.3, 1);
  }
  .hero-img:hover {
    transform: translateY(-4px);
  }
  .hero-note-wrapper {
    position: absolute;
    top: -12px;
    right: -10px;
    z-index: 3;
    display: flex;
    flex-direction: column;
    align-items: flex-end;
    pointer-events: none;
  }
  .hero-note-text {
    background: #ffffff;
    color: #0f172a;
    border: 2px solid #0f172a;
    border-radius: 8px;
    box-shadow: 3px 3px 0px #0f172a;
    padding: 6px 14px;
    font-family: 'Caveat', 'Segoe Print', cursive, sans-serif;
    font-size: 19px;
    font-weight: 700;
    line-height: 1.15;
    letter-spacing: -0.01em;
    transform: rotate(3deg);
    white-space: nowrap;
  }
  .hero-note-arrow {
    width: 62px;
    height: 44px;
    margin-top: -4px;
    margin-right: 18px;
    transform: rotate(5deg);
    filter: drop-shadow(1px 2px 0px rgba(15, 23, 42, 0.2));
  }

  /* ---------- Secciones (populares / todas) ---------- */
  .popular { background: #f8fafc; border-top: 1px solid #eef1f6; padding: 56px 28px; }
  .all { background: #ffffff; padding: 56px 28px 72px; }
  .section-inner { max-width: 1280px; margin: 0 auto; }
  .section-pill {
    display: inline-flex; align-items: center; gap: 7px;
    background: #fef3c7; color: #92400e;
    font-size: 12.5px; font-weight: 700;
    padding: 6px 14px; border-radius: 999px; margin-bottom: 16px;
  }
  .section-head { display: flex; align-items: center; justify-content: space-between; gap: 16px; flex-wrap: wrap; }
  .section-head h2 { font-size: clamp(26px, 3vw, 34px); font-weight: 800; letter-spacing: -0.8px; margin: 0; }
  .see-all {
    display: inline-flex; align-items: center; gap: 6px;
    background: none; border: none; cursor: pointer;
    font-size: 14px; font-weight: 700; color: #0f172a;
  }
  .see-all:hover { color: #2563eb; }
  .section-sub { font-size: 15px; color: #64748b; margin: 8px 0 28px; }

  .pop-grid {
    display: grid; grid-template-columns: repeat(6, 1fr); gap: 16px;
  }
  .pop-card {
    position: relative; text-align: left; cursor: pointer;
    background: #fff; border: 1px solid #ededf2; border-radius: 16px;
    padding: 18px 18px 46px; display: flex; flex-direction: column; gap: 10px;
    transition: transform 0.15s ease, box-shadow 0.15s ease, border-color 0.15s ease;
  }
  .pop-card:hover {
    transform: translateY(-3px); border-color: #dbe2ea;
    box-shadow: 0 16px 30px -18px rgba(15, 23, 42, 0.3);
  }
  .pop-top { display: flex; align-items: center; justify-content: space-between; gap: 8px; }
  .pop-icon {
    width: 38px; height: 38px; border-radius: 10px;
    background: #f1f5f9; color: #0f172a;
    display: flex; align-items: center; justify-content: center; flex: none;
  }
  .pop-badge {
    font-size: 9.5px; font-weight: 800; letter-spacing: 0.05em;
    background: #f1f5f9; color: #64748b; padding: 3px 7px; border-radius: 999px;
  }
  .pop-badge.hot { background: #fef3c7; color: #92400e; }
  .pop-title { font-size: 15px; font-weight: 800; letter-spacing: -0.2px; margin: 2px 0 0; }
  .pop-desc { font-size: 12.5px; color: #64748b; line-height: 1.45; margin: 0; }
  .pop-go {
    position: absolute; right: 16px; bottom: 14px;
    width: 30px; height: 30px; border-radius: 999px;
    border: 1px solid #e5e7eb; color: #0f172a;
    display: flex; align-items: center; justify-content: center;
    transition: background 0.15s ease, transform 0.15s ease;
  }
  .pop-card:hover .pop-go { background: #0f172a; color: #fff; transform: translateX(2px); }

  /* Filtros chips */
  .filters { display: flex; flex-wrap: wrap; gap: 18px; margin: 18px 0 26px; }
  .filter-group { display: flex; gap: 8px; flex-wrap: wrap; }
  .chip {
    display: inline-flex; align-items: center; gap: 6px;
    background: #fff; border: 1px solid #e5e7eb; border-radius: 999px;
    padding: 8px 14px; font-size: 13px; font-weight: 600; color: #475569; cursor: pointer;
    transition: all 0.12s ease;
  }
  .chip:hover { border-color: #cbd5e1; }
  .chip.on { background: #0f172a; color: #fff; border-color: #0f172a; }

  /* Grid completo */
  .all-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr)); gap: 20px; }
  .tpl-card {
    background: #fff; border: 1px solid #ededf2; border-radius: 16px;
    padding: 20px; display: flex; flex-direction: column; gap: 10px;
    transition: transform 0.15s ease, box-shadow 0.15s ease, border-color 0.15s ease;
  }
  .tpl-card:hover {
    transform: translateY(-3px); border-color: #dbe2ea;
    box-shadow: 0 16px 30px -18px rgba(15, 23, 42, 0.3);
  }
  .tpl-top { display: flex; align-items: center; justify-content: space-between; gap: 8px; }
  .tpl-badge {
    font-size: 9.5px; font-weight: 800; letter-spacing: 0.05em;
    background: #fef3c7; color: #92400e; padding: 3px 8px; border-radius: 999px;
  }
  .tpl-badge.hot { background: #dbeafe; color: #1e40af; }
  .tpl-surface { display: inline-flex; align-items: center; gap: 4px; font-size: 11px; font-weight: 700; color: #94a3b8; }
  .tpl-title { font-size: 16px; font-weight: 800; letter-spacing: -0.2px; line-height: 1.3; margin: 2px 0 0; }
  .tpl-desc { font-size: 13px; color: #64748b; line-height: 1.5; margin: 0; flex: 1; }
  .tpl-plan {
    display: flex; align-items: center; gap: 7px;
    font-size: 11.5px; font-weight: 600; color: #475569;
    background: #f8fafc; border: 1px solid #eef1f6; border-radius: 10px; padding: 8px 10px;
  }
  .tpl-plan :global(svg) { color: #059669; flex: none; }
  .tpl-btn {
    margin-top: 4px; display: inline-flex; align-items: center; justify-content: center; gap: 8px;
    background: #0f172a; color: #fff; border: none; border-radius: 12px;
    padding: 11px 14px; font-size: 13.5px; font-weight: 700; cursor: pointer;
    transition: background 0.12s ease, transform 0.12s ease;
  }
  .tpl-btn:hover { background: #1e293b; transform: translateY(-1px); }

  .site-foot {
    max-width: 1280px; margin: 0 auto; padding: 24px 28px 40px;
    display: flex; justify-content: space-between; align-items: center; gap: 12px;
    border-top: 1px solid #eef1f6; font-size: 13px; color: #94a3b8;
  }
  .foot-link { background: none; border: none; cursor: pointer; font-size: 13px; font-weight: 700; color: #0f172a; }
  .foot-link:hover { color: #2563eb; }

  /* ---------- Responsive ---------- */
  @media (max-width: 1100px) {
    .nav-tagline { display: none; }
    .pop-grid { grid-template-columns: repeat(3, 1fr); }
  }
  @media (max-width: 960px) {
    .hero-inner { grid-template-columns: 1fr; gap: 32px; }
    .hero-visual { order: -1; }
    .nav-links { display: none; }
  }
  @media (max-width: 720px) {
    .nav-inner { flex-wrap: wrap; gap: 12px; padding: 12px 16px; }
    .nav-actions { width: 100%; }
    .btn-plan, .btn-pos { flex: 1; justify-content: center; }
    .hero, .popular, .all { padding-left: 16px; padding-right: 16px; }
    .pop-grid { grid-template-columns: 1fr 1fr; }
    .hero-features { gap: 18px; }
  }
  @media (max-width: 480px) {
    .pop-grid { grid-template-columns: 1fr; }
    .hero-title { letter-spacing: -1px; }
    .hero-note-wrapper { top: -6px; right: 0; }
    .hero-note-text { font-size: 16px; padding: 4px 10px; }
    .hero-note-arrow { width: 48px; height: 36px; margin-right: 10px; }
  }
</style>
