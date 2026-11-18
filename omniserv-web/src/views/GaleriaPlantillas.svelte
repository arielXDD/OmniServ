<script lang="ts">
  import { flip } from 'svelte/animate';
  import { fade } from 'svelte/transition';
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
    ArrowRight, ArrowLeft, ArrowDown, Search, Store, Smartphone, Monitor, User, ShoppingCart, Pause, Play,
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

  type Category = 'comercio' | 'servicios' | 'ventas' | 'digital';
  const categories: { id: Category; title: string; icon: typeof Store }[] = [
    { id: 'comercio', title: 'Comercio', icon: Store },
    { id: 'servicios', title: 'Servicios', icon: User },
    { id: 'ventas', title: 'Ventas', icon: ShoppingCart },
    { id: 'digital', title: 'Digital', icon: Monitor },
  ];
  const categoryOf = (id: string) => categories.find((c) => c.id === categoryById[id]) ?? categories[3];
  // Solo dos etiquetas aportan información; las demás repetían plan o dispositivo.
  const highlight: Record<string, string> = { 'MÁS POPULAR': 'Más popular', NUEVO: 'Nuevo' };

  const counts = {
    total: templates.length,
    negocio: templates.filter((t) => t.side === 'negocio').length,
    clientes: templates.filter((t) => t.side === 'consumidor').length,
  };

  // Fondo del inicio: 4 columnas de 10 plantillas (entre todas aparecen las 19),
  // cada una desplazada para que no se lean iguales.
  const COLS = 4;
  const PER_COL = 10;
  const columns = Array.from({ length: COLS }, (_, i) =>
    Array.from({ length: PER_COL }, (_, j) => templates[(i * 5 + j) % templates.length]),
  );
  const durations = [46, 54, 50, 58];

  const filteredTemplates = $derived(
    templates.filter((t) => {
      const cat = categoryById[t.id];
      const q = searchQuery.trim().toLowerCase();
      return (filterSide === 'all' || t.side === filterSide)
        && (filterSurface === 'all' || t.surface === filterSurface)
        && (filterCategory === 'all' || cat === filterCategory)
        && (!q || t.name.toLowerCase().includes(q) || t.summary.toLowerCase().includes(q) || categoryOf(t.id).title.toLowerCase().includes(q));
    })
  );
  const filtersOn = $derived(filterSide !== 'all' || filterSurface !== 'all' || filterCategory !== 'all' || searchQuery.trim() !== '');

  // Con "reducir movimiento" del sistema, nada se anima.
  const reduceMotion = typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const ms = (n: number) => (reduceMotion ? 0 : n);

  // El desfile se pausa con el botón o cuando el inicio no está en pantalla (ahorra CPU y batería).
  let paused = $state(false);
  let heroInView = $state(true);
  let heroEl = $state<HTMLElement | null>(null);
  $effect(() => {
    if (!heroEl || typeof IntersectionObserver === 'undefined') return;
    const io = new IntersectionObserver(([e]) => (heroInView = e.isIntersecting), { threshold: 0 });
    io.observe(heroEl);
    return () => io.disconnect();
  });

  function launch(t: { id: string; target?: ViewMode; studio?: boolean }) {
    if ('studio' in t && (t as any).studio) negocioId = t.id;
    else if (t.target) activeView = t.target;
  }

  function showCatalog(side: 'all' | 'consumidor' | 'negocio' = 'all') {
    filterSide = side;
    document.getElementById('catalogo')?.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'start' });
  }

  function clearFilters() {
    searchQuery = '';
    filterSide = 'all';
    filterSurface = 'all';
    filterCategory = 'all';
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

{#snippet miniCard(t: (typeof templates)[number])}
  {@const cat = categoryOf(t.id)}
  {@const Icon = cat.icon}
  <button type="button" class="mini" tabindex="-1" onclick={() => launch(t as any)}>
    <span class="mini-top">
      <span class="tile {cat.id}"><Icon size={15} /></span>
      <span class="mini-meta">{cat.title} · {t.surface === 'phone' ? 'Teléfono' : 'Web'}</span>
    </span>
    <span class="mini-title">{t.name}</span>
    <span class="mini-go">{('studio' in t && (t as any).studio) ? 'Personalizar' : 'Probar'} <ArrowRight size={13} /></span>
  </button>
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
  <div class="gal">
    <header class="nav">
      <div class="wrap nav-row">
        <span class="brand"><span class="mark">{@render brandMark()}</span>OmniServ <span class="brand-sub">Plantillas</span></span>
        <nav class="nav-links" aria-label="Plantillas">
          <button type="button" onclick={() => showCatalog('all')}>Catálogo</button>
          <button type="button" onclick={() => showCatalog('negocio')}>Para tu negocio</button>
          <button type="button" onclick={() => showCatalog('consumidor')}>Para tus clientes</button>
        </nav>
        <div class="nav-actions">
          <button type="button" class="btn ghost" onclick={backToPos} aria-label="Volver al POS"><ArrowLeft size={16} /> <span class="hide-sm">Volver al POS</span></button>
          <button type="button" class="btn solid" onclick={() => (activeView = 'arma-tu-plan')}>Arma tu plan</button>
        </div>
      </div>
    </header>

    <section class="hero" bind:this={heroEl}>
      <!-- Las plantillas reales desfilan en un plano 3D; cada tarjeta abre su plantilla.
           Se ocultan al lector de pantalla y al teclado: el catálogo de abajo tiene las mismas acciones. -->
      <div class="stage" class:paused={paused || !heroInView} aria-hidden="true">
        <div class="plane">
          {#each columns as col, i (i)}
            <div class="col" class:rev={i % 2 === 1} style="--dur:{durations[i]}s">
              <div class="track">
                {#each [0, 1] as copy (copy)}
                  <div class="copy">
                    {#each col as t, j (t.id + copy + j)}{@render miniCard(t)}{/each}
                  </div>
                {/each}
              </div>
            </div>
          {/each}
        </div>
      </div>
      <div class="scrim" aria-hidden="true"></div>

      <div class="wrap hero-copy">
        <p class="kicker enter" style="--d:0ms">{counts.total} plantillas · web y teléfono</p>
        <h1 class="enter" style="--d:60ms">Plantillas listas para tu negocio. Pruébalas antes de contratar.</h1>
        <p class="lede enter" style="--d:120ms">Tienda en línea, agenda de citas, menú con QR, caja en el teléfono e inventario. Toca cualquiera para abrirla con datos de ejemplo; se activa con tu plan.</p>
        <div class="hero-actions enter" style="--d:180ms">
          <button type="button" class="btn solid lg" onclick={() => showCatalog('all')}>Ver las {counts.total} plantillas <ArrowDown size={18} /></button>
          <button type="button" class="btn outline lg" onclick={() => (activeView = 'arma-tu-plan')}>Arma tu plan</button>
        </div>
        <dl class="facts enter" style="--d:240ms">
          <div><dt>{counts.negocio}</dt><dd>para tu negocio</dd></div>
          <div><dt>{counts.clientes}</dt><dd>para tus clientes</dd></div>
          <div><dt>{categories.length}</dt><dd>categorías</dd></div>
        </dl>
      </div>

      {#if !reduceMotion}
        <button type="button" class="pause" aria-pressed={paused} onclick={() => (paused = !paused)}>
          {#if paused}<Play size={14} /> Reanudar{:else}<Pause size={14} /> Pausar{/if}
          <span class="sr-only">el desfile de plantillas</span>
        </button>
      {/if}
    </section>

    <section class="catalog" id="catalogo" aria-labelledby="catalogo-title">
      <div class="wrap">
        <div class="cat-head">
          <h2 id="catalogo-title">Catálogo de plantillas</h2>
          <p class="count" aria-live="polite">{filteredTemplates.length} de {counts.total}</p>
        </div>

        <div class="toolbar">
          <label class="search">
            <Search size={17} aria-hidden="true" />
            <span class="sr-only">Buscar plantilla</span>
            <input type="search" bind:value={searchQuery} placeholder="Buscar: agenda, tienda, inventario…" />
          </label>
          <div class="seg" role="group" aria-label="Categoría">
            <button type="button" aria-pressed={filterCategory === 'all'} onclick={() => (filterCategory = 'all')}>Todas</button>
            {#each categories as c (c.id)}
              <button type="button" aria-pressed={filterCategory === c.id} onclick={() => (filterCategory = c.id)}>{c.title}</button>
            {/each}
          </div>
          <label class="pick">
            <span class="sr-only">Para quién</span>
            <select bind:value={filterSide}>
              <option value="all">Para todos</option>
              <option value="negocio">Para tu negocio</option>
              <option value="consumidor">Para tus clientes</option>
            </select>
          </label>
          <label class="pick">
            <span class="sr-only">Dispositivo</span>
            <select bind:value={filterSurface}>
              <option value="all">Web y teléfono</option>
              <option value="web">Web</option>
              <option value="phone">Teléfono</option>
            </select>
          </label>
        </div>

        {#if filteredTemplates.length === 0}
          <div class="empty">
            <p>Ninguna plantilla coincide con esos filtros.</p>
            <button type="button" class="btn outline" onclick={clearFilters}>Quitar filtros</button>
          </div>
        {:else}
          <ul class="grid">
            {#each filteredTemplates as t (t.id)}
              {@const cat = categoryOf(t.id)}
              {@const Icon = cat.icon}
              <li animate:flip={{ duration: ms(260) }} in:fade={{ duration: ms(180) }}>
                <button type="button" class="card" onclick={() => launch(t as any)}>
                  <span class="card-top">
                    <span class="tile {cat.id}"><Icon size={18} /></span>
                    <span class="meta">{cat.title} · {#if t.surface === 'phone'}<Smartphone size={13} /> Teléfono{:else}<Monitor size={13} /> Web{/if}</span>
                    {#if highlight[t.badge]}<span class="tag">{highlight[t.badge]}</span>{/if}
                  </span>
                  <span class="card-title">{t.name}</span>
                  <span class="card-desc">{t.summary}</span>
                  <span class="card-foot">
                    <span class="plan">{t.planIncluded}</span>
                    <span class="go">{('studio' in t && (t as any).studio) ? 'Personalizar' : 'Probar'} <ArrowRight size={16} /></span>
                  </span>
                </button>
              </li>
            {/each}
          </ul>
        {/if}
        {#if filtersOn && filteredTemplates.length > 0}
          <button type="button" class="clear" onclick={clearFilters}>Quitar filtros</button>
        {/if}
      </div>
    </section>

    <footer class="foot">
      <div class="wrap foot-row">
        <span>OmniServ · Plantillas para negocios de servicios y comercio</span>
        <button type="button" class="link" onclick={() => (activeView = 'arma-tu-plan')}>Arma tu plan <ArrowRight size={15} /></button>
      </div>
    </footer>
  </div>
{/if}

<style>
  .gal {
    --ground: #0a0c10;
    --surface: #12161c;
    --surface-2: #181d25;
    --ink: #eef1f5;
    --ink-2: #a8b1bd;
    --ink-3: #7c8794;
    --line: rgba(255, 255, 255, 0.08);
    --line-2: rgba(255, 255, 255, 0.16);
    --accent: #4c8dff;
    --r: 14px;
    --ease: cubic-bezier(0.2, 0.7, 0.2, 1);
    min-height: 100vh;
    background: var(--ground);
    color: var(--ink);
    color-scheme: dark;
    font-family: var(--font-sans, 'Plus Jakarta Sans', system-ui, sans-serif);
  }
  .wrap { width: min(1200px, 100% - 48px); margin-inline: auto; }
  .sr-only { position: absolute; width: 1px; height: 1px; padding: 0; margin: -1px; overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; border: 0; }
  .gal :global(svg) { flex-shrink: 0; }

  /* Botones: un solo sistema (sólido, contorno, fantasma). */
  .btn {
    display: inline-flex; align-items: center; justify-content: center; gap: 8px;
    min-height: 40px; padding: 0 16px; border-radius: 10px;
    font-family: inherit; font-weight: 600; font-size: 0.92rem; line-height: 1; white-space: nowrap;
    cursor: pointer; border: 1px solid transparent;
    transition: transform 160ms var(--ease), background-color 160ms, border-color 160ms, box-shadow 160ms;
  }
  .btn.lg { min-height: 48px; padding: 0 22px; font-size: 1rem; }
  .btn.solid { background: #fff; color: #0a0c10; }
  .btn.solid:hover { background: #e6e9ee; transform: translateY(-1px); box-shadow: 0 8px 22px -10px rgba(255, 255, 255, 0.35); }
  .btn.outline { background: rgba(255, 255, 255, 0.04); color: var(--ink); border-color: var(--line-2); }
  .btn.outline:hover { border-color: rgba(255, 255, 255, 0.4); background: rgba(255, 255, 255, 0.07); transform: translateY(-1px); }
  .btn.ghost { background: transparent; color: var(--ink-2); }
  .btn.ghost:hover { color: var(--ink); background: rgba(255, 255, 255, 0.06); }
  .btn:active { transform: translateY(0) scale(0.98); }
  .btn:focus-visible, .card:focus-visible, .seg button:focus-visible, .nav-links button:focus-visible, .link:focus-visible, .clear:focus-visible, .pause:focus-visible {
    outline: 2px solid var(--accent); outline-offset: 2px;
  }

  /* Navegación */
  .nav { position: sticky; top: 0; z-index: 20; background: var(--ground); border-bottom: 1px solid var(--line); }
  .nav-row { display: flex; align-items: center; gap: 24px; min-height: 64px; }
  .brand { display: inline-flex; align-items: center; gap: 10px; font-weight: 700; font-size: 1.02rem; }
  .brand-sub { color: var(--ink-3); font-weight: 500; }
  .mark { display: inline-grid; place-items: center; width: 30px; height: 30px; border-radius: 9px; background: #fff; }
  .mark :global(svg) { width: 17px; height: 17px; fill: #0a0c10; }
  .nav-links { display: flex; gap: 4px; margin-left: 8px; }
  .nav-links button {
    background: none; border: 0; padding: 8px 12px; border-radius: 8px; cursor: pointer;
    font-family: inherit; font-weight: 500; font-size: 0.92rem; color: var(--ink-2); transition: color 150ms, background-color 150ms;
  }
  .nav-links button:hover { color: var(--ink); background: rgba(255, 255, 255, 0.06); }
  .nav-actions { margin-left: auto; display: flex; gap: 8px; }

  /* Inicio: texto a la izquierda, plantillas desfilando detrás en 3D. */
  .hero { position: relative; overflow: hidden; min-height: calc(100svh - 64px); display: grid; align-items: center; isolation: isolate; }
  .stage {
    position: absolute; inset: 0; z-index: 0; perspective: 1100px; perspective-origin: 70% 40%;
    -webkit-mask-image: linear-gradient(180deg, transparent 0%, #000 16%, #000 80%, transparent 100%);
    mask-image: linear-gradient(180deg, transparent 0%, #000 16%, #000 80%, transparent 100%);
  }
  .plane {
    position: absolute; top: -28%; left: 38%; display: flex; gap: 16px;
    transform: rotateX(22deg) rotateY(-14deg) rotateZ(16deg);
    transform-style: preserve-3d;
  }
  .col { width: 236px; flex-shrink: 0; }
  .track { display: flex; flex-direction: column; will-change: transform; animation: slide var(--dur) linear infinite; }
  .col.rev .track { animation-direction: reverse; }
  .col:hover .track, .stage.paused .track { animation-play-state: paused; }
  .copy { display: flex; flex-direction: column; gap: 16px; padding-bottom: 16px; }
  @keyframes slide { from { transform: translate3d(0, 0, 0); } to { transform: translate3d(0, -50%, 0); } }

  .mini {
    display: flex; flex-direction: column; gap: 10px; width: 100%; text-align: left; padding: 16px;
    background: var(--surface); border: 1px solid var(--line); border-radius: 14px;
    font-family: inherit; color: var(--ink); cursor: pointer;
    transition: transform 200ms var(--ease), border-color 200ms, background-color 200ms;
  }
  .mini:hover { transform: translateY(-3px); border-color: rgba(76, 141, 255, 0.55); background: var(--surface-2); }
  .mini-top { display: flex; align-items: center; gap: 8px; }
  .mini-meta { font-size: 0.72rem; color: var(--ink-3); white-space: nowrap; }
  .mini-title { font-size: 0.92rem; font-weight: 650; line-height: 1.3; }
  .mini-go { display: inline-flex; align-items: center; gap: 4px; font-size: 0.78rem; font-weight: 600; color: var(--accent); }

  /* Velo para leer el texto sobre el desfile. */
  .scrim {
    position: absolute; inset: 0; z-index: 1; pointer-events: none;
    background:
      linear-gradient(90deg, var(--ground) 0%, rgba(10, 12, 16, 0.94) 34%, rgba(10, 12, 16, 0.55) 52%, rgba(10, 12, 16, 0) 72%),
      linear-gradient(0deg, var(--ground) 0%, rgba(10, 12, 16, 0) 22%);
  }
  .hero-copy { position: relative; z-index: 2; padding: clamp(48px, 8vh, 96px) 0; pointer-events: none; }
  .hero-copy > * { pointer-events: auto; max-width: 36rem; }
  .kicker { margin: 0 0 18px; font-size: 0.85rem; font-weight: 600; color: var(--accent); letter-spacing: 0.01em; }
  h1 { margin: 0; font-size: clamp(2.2rem, 4.4vw, 3.7rem); line-height: 1.05; letter-spacing: -0.035em; font-weight: 750; text-wrap: balance; }
  .lede { margin: 20px 0 0; font-size: 1.08rem; line-height: 1.6; color: var(--ink-2); text-wrap: pretty; }
  .hero-actions { display: flex; flex-wrap: wrap; gap: 12px; margin-top: 30px; }
  .facts { display: flex; margin: 40px 0 0; padding: 0; }
  .facts div { padding: 0 24px; border-left: 1px solid var(--line-2); }
  .facts div:first-child { padding-left: 0; border-left: 0; }
  .facts dt { font-size: 1.6rem; font-weight: 700; letter-spacing: -0.02em; }
  .facts dd { margin: 2px 0 0; font-size: 0.86rem; color: var(--ink-3); }
  .pause {
    position: absolute; right: 24px; bottom: 20px; z-index: 3;
    display: inline-flex; align-items: center; gap: 6px; min-height: 36px; padding: 0 12px;
    font-family: inherit; font-size: 0.8rem; font-weight: 600; color: var(--ink-2);
    background: rgba(18, 22, 28, 0.8); border: 1px solid var(--line-2); border-radius: 999px; cursor: pointer;
    transition: color 150ms, border-color 150ms;
  }
  .pause:hover { color: var(--ink); border-color: rgba(255, 255, 255, 0.4); }

  /* Entrada única al cargar: solo opacidad y desplazamiento (GPU). */
  .enter { animation: rise 640ms var(--ease) both; animation-delay: var(--d, 0ms); }
  .stage { animation: appear 1200ms var(--ease) 120ms both; }
  @keyframes rise { from { opacity: 0; transform: translateY(14px); } to { opacity: 1; transform: none; } }
  @keyframes appear { from { opacity: 0; } to { opacity: 1; } }

  /* Catálogo */
  .catalog { padding: clamp(48px, 7vw, 88px) 0 clamp(56px, 8vw, 104px); border-top: 1px solid var(--line); scroll-margin-top: 64px; }
  .cat-head { display: flex; align-items: baseline; justify-content: space-between; gap: 16px; }
  h2 { margin: 0; font-size: clamp(1.6rem, 2.6vw, 2.2rem); letter-spacing: -0.03em; font-weight: 720; }
  .count { margin: 0; color: var(--ink-3); font-size: 0.92rem; font-variant-numeric: tabular-nums; }

  .toolbar {
    position: sticky; top: 64px; z-index: 10; display: flex; flex-wrap: wrap; align-items: center; gap: 10px;
    margin: 22px 0 26px; padding: 12px 0; background: var(--ground); border-bottom: 1px solid var(--line);
  }
  .search {
    flex: 1 1 260px; display: flex; align-items: center; gap: 8px; min-height: 42px; padding: 0 12px;
    border: 1px solid var(--line-2); border-radius: 10px; color: var(--ink-3); background: var(--surface);
    transition: border-color 150ms, box-shadow 150ms;
  }
  .search:focus-within { border-color: var(--accent); box-shadow: 0 0 0 3px rgba(76, 141, 255, 0.2); }
  .search input { flex: 1; min-width: 0; border: 0; outline: 0; background: transparent; font: inherit; font-size: 0.95rem; color: var(--ink); }
  .search input::placeholder { color: var(--ink-3); }
  .seg { display: inline-flex; padding: 3px; gap: 2px; background: var(--surface); border: 1px solid var(--line); border-radius: 11px; }
  .seg button {
    border: 0; background: transparent; min-height: 34px; padding: 0 13px; border-radius: 8px; cursor: pointer;
    font-family: inherit; font-weight: 500; font-size: 0.88rem; white-space: nowrap; color: var(--ink-2);
    transition: background-color 160ms, color 160ms;
  }
  .seg button:hover { color: var(--ink); }
  .seg button[aria-pressed='true'] { background: #fff; color: #0a0c10; font-weight: 600; }
  .pick select {
    min-height: 42px; padding: 0 34px 0 12px; border: 1px solid var(--line-2); border-radius: 10px; background-color: var(--surface);
    font-family: inherit; font-weight: 500; font-size: 0.9rem; color: var(--ink); cursor: pointer; appearance: none;
    background-image: linear-gradient(45deg, transparent 50%, var(--ink-3) 50%), linear-gradient(135deg, var(--ink-3) 50%, transparent 50%);
    background-position: right 16px center, right 11px center; background-size: 5px 5px; background-repeat: no-repeat;
  }
  .pick select:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

  .grid { list-style: none; margin: 0; padding: 0; display: grid; grid-template-columns: repeat(auto-fill, minmax(min(280px, 100%), 1fr)); gap: 16px; }
  .grid li { display: flex; min-width: 0; }
  .card {
    display: flex; flex-direction: column; gap: 10px; width: 100%; min-width: 0; text-align: left;
    padding: 20px; background: var(--surface); border: 1px solid var(--line); border-radius: var(--r);
    font: inherit; color: inherit; cursor: pointer;
    transition: transform 200ms var(--ease), border-color 200ms, background-color 200ms;
  }
  .card:hover { transform: translateY(-2px); border-color: var(--line-2); background: var(--surface-2); }
  .card:active { transform: translateY(0); }
  .card-top { display: flex; align-items: center; gap: 10px; }
  .tile { display: inline-grid; place-items: center; width: 34px; height: 34px; border-radius: 10px; flex-shrink: 0; }
  .mini .tile { width: 28px; height: 28px; border-radius: 8px; }
  .tile.comercio { background: rgba(76, 141, 255, 0.14); color: #7fb0ff; }
  .tile.servicios { background: rgba(16, 185, 129, 0.14); color: #4ade9b; }
  .tile.ventas { background: rgba(245, 158, 11, 0.14); color: #fbbf4b; }
  .tile.digital { background: rgba(255, 255, 255, 0.08); color: #cbd5e1; }
  .meta { display: inline-flex; align-items: center; gap: 5px; min-width: 0; white-space: nowrap; font-size: 0.8rem; color: var(--ink-3); }
  .tag { margin-left: auto; flex-shrink: 0; white-space: nowrap; font-size: 0.72rem; font-weight: 600; color: #9cc0ff; background: rgba(76, 141, 255, 0.14); padding: 3px 8px; border-radius: 999px; }
  .card-title { font-size: 1.05rem; font-weight: 650; letter-spacing: -0.01em; line-height: 1.3; margin-top: 4px; }
  .card-desc {
    font-size: 0.9rem; line-height: 1.55; color: var(--ink-2);
    display: -webkit-box; -webkit-line-clamp: 2; line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;
  }
  .card-foot { margin-top: auto; padding-top: 14px; display: flex; align-items: center; justify-content: space-between; gap: 12px; border-top: 1px solid var(--line); }
  .plan { min-width: 0; font-size: 0.78rem; color: var(--ink-3); overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .go { display: inline-flex; align-items: center; gap: 4px; flex-shrink: 0; font-size: 0.88rem; font-weight: 600; color: var(--ink); }
  .go :global(svg) { transition: transform 200ms var(--ease); }
  .card:hover .go :global(svg) { transform: translateX(3px); }

  .empty { display: grid; justify-items: start; gap: 12px; padding: 32px 0; color: var(--ink-2); }
  .empty p { margin: 0; }
  .clear, .link {
    display: inline-flex; align-items: center; gap: 6px; margin-top: 20px; padding: 0; border: 0; background: none;
    font-family: inherit; font-weight: 600; font-size: 0.9rem; color: var(--accent); cursor: pointer;
    background-image: linear-gradient(currentColor, currentColor); background-size: 0 1px; background-repeat: no-repeat; background-position: 0 100%;
    transition: background-size 220ms var(--ease);
  }
  .clear:hover, .link:hover { background-size: 100% 1px; }

  .foot { padding: 28px 0; border-top: 1px solid var(--line); font-size: 0.88rem; color: var(--ink-3); }
  .foot-row { display: flex; align-items: center; justify-content: space-between; gap: 16px; flex-wrap: wrap; }
  .foot .link { margin-top: 0; }

  /* Tablet: el desfile queda detrás de todo el texto, más tenue. */
  @media (max-width: 1023px) {
    .nav-links { display: none; }
    .plane { left: 18%; top: -20%; }
    .scrim {
      background:
        linear-gradient(90deg, rgba(10, 12, 16, 0.94) 0%, rgba(10, 12, 16, 0.7) 50%, rgba(10, 12, 16, 0.15) 100%),
        linear-gradient(0deg, var(--ground) 0%, rgba(10, 12, 16, 0) 30%);
    }
  }

  /* Celular */
  @media (max-width: 639px) {
    .wrap { width: calc(100% - 32px); }
    .nav-row { min-height: 58px; gap: 12px; }
    .brand-sub, .hide-sm { display: none; }
    .nav-actions .ghost { padding: 0 10px; }
    .nav-actions .btn { min-height: 44px; }
    .hero { min-height: calc(100svh - 58px); align-items: end; }
    .plane { left: -62%; top: -6%; gap: 12px; }
    .col { width: 190px; }
    .scrim {
      background:
        linear-gradient(0deg, var(--ground) 0%, rgba(10, 12, 16, 0.96) 52%, rgba(10, 12, 16, 0.35) 76%, rgba(10, 12, 16, 0) 100%);
    }
    .hero-actions .btn { flex: 1 1 100%; }
    .facts div { padding: 0 16px; }
    .pause { top: 12px; bottom: auto; right: 16px; min-height: 44px; }
    .toolbar { top: 58px; }
    .seg { width: 100%; display: grid; grid-template-columns: repeat(5, auto); }
    .seg button { min-height: 44px; padding: 0 6px; font-size: 0.84rem; }
    .pick { flex: 1 1 calc(50% - 5px); }
    .pick select { width: 100%; min-height: 44px; font-size: 16px; }
    .search { min-height: 44px; }
    .search input { font-size: 16px; }
    .grid { grid-template-columns: 1fr; }
    .card { padding: 18px; }
    .clear, .link { min-height: 44px; }
  }

  @media (max-width: 359px) {
    .seg { grid-template-columns: repeat(3, 1fr); }
    .facts div { padding: 0 10px; }
  }

  @media (prefers-reduced-motion: reduce) {
    .enter, .stage, .track { animation: none; }
    .btn, .card, .mini, .go :global(svg), .seg button, .clear, .link { transition: none; }
    .card:hover, .btn:hover, .mini:hover { transform: none; }
  }
</style>
