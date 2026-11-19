<script lang="ts">
  import { flip } from 'svelte/animate';
  import { fade } from 'svelte/transition';
  import { tick } from 'svelte';
  import { mdiStorefrontOutline, mdiAccountGroupOutline, mdiShapeOutline } from '@mdi/js';
  import PlantillaNegocio, { negocioStudioCards } from './PlantillaNegocio.svelte';
  import TemplateMockup from './TemplateMockup.svelte';
  import {
    ArrowRight, ArrowDown, Search, Store, Smartphone, Monitor, User, ShoppingCart, Sun, Moon, Flame,
  } from 'lucide-svelte';

  type ViewMode = 'catalog' | 'tienda-preview' | 'agendar-preview' | 'menu-preview' | 'b2b-preview' | 'vitrina-preview' | 'encargo-preview' | 'tu-cuenta-preview' | 'taller-preview' | 'inventario-movil-preview' | 'arma-tu-plan';
  // ?plan (desde el POS) o ?contratacion=<pedido> (regreso del pago) abren directo "Arma tu plan".
  const q = new URLSearchParams(location.search);
  let activeView = $state<ViewMode>(q.has('plan') || q.has('contratacion') ? 'arma-tu-plan' : 'catalog');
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

  // Cada plantilla se descarga solo al abrirla.
  const previews: Record<Exclude<ViewMode, 'catalog'>, () => Promise<{ default: any }>> = {
    'tienda-preview': () => import('./TiendaCliente.svelte'),
    'agendar-preview': () => import('./AgendarCliente.svelte'),
    'menu-preview': () => import('./MenuRestaurante.svelte'),
    'b2b-preview': () => import('./CatalogoB2B.svelte'),
    'vitrina-preview': () => import('./VitrinaStock.svelte'),
    'encargo-preview': () => import('./EncargoPickUp.svelte'),
    'tu-cuenta-preview': () => import('./PortalCliente.svelte'),
    'taller-preview': () => import('./RecepcionTaller.svelte'),
    'inventario-movil-preview': () => import('./GestorInventarioMovil.svelte'),
    'arma-tu-plan': () => import('./Contratar.svelte'),
  };

  // Las 3 plantillas más compradas, en orden; llevan la llama en el catálogo.
  // shortcut: lista fija porque las compras solo guardan el giro, no la plantilla; cambiar a datos reales cuando billing registre la plantilla elegida.
  const masVendidas = ['tienda-ecommerce', 'cobro-piso', 'inventario-movil'];

  type Category = 'comercio' | 'servicios' | 'ventas' | 'digital';
  const categories: { id: Category; title: string; icon: typeof Store }[] = [
    { id: 'comercio', title: 'Comercio', icon: Store },
    { id: 'servicios', title: 'Servicios', icon: User },
    { id: 'ventas', title: 'Ventas', icon: ShoppingCart },
    { id: 'digital', title: 'Digital', icon: Monitor },
  ];
  const categoryOf = (id: string) => categories.find((c) => c.id === categoryById[id]) ?? categories[3];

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

  // Intercala web y teléfono (empieza por el tipo con más plantillas) y reparte los sobrantes
  // a lo largo de la lista: nunca quedan dos del tipo minoritario seguidos.
  function alternate<T extends { surface: 'phone' | 'web' }>(list: T[]): T[] {
    const web = list.filter((t) => t.surface === 'web');
    const phone = list.filter((t) => t.surface === 'phone');
    const [many, few] = web.length >= phone.length ? [web, phone] : [phone, web];
    const out: T[] = [];
    let j = 0;
    many.forEach((t, i) => {
      out.push(t);
      for (const want = Math.round(((i + 1) * few.length) / many.length); j < want; j++) out.push(few[j]);
    });
    return out;
  }

  // Las más compradas van primero (en su orden) y el resto se intercala web / teléfono.
  const topFirst = <T extends { id: string; surface: 'phone' | 'web' }>(list: T[]): T[] => [
    ...masVendidas.flatMap((id) => list.filter((t) => t.id === id)),
    ...alternate(list.filter((t) => !masVendidas.includes(t.id))),
  ];

  const filteredTemplates = $derived(topFirst(
    templates.filter((t) => {
      const cat = categoryById[t.id];
      const q = searchQuery.trim().toLowerCase();
      return (filterSide === 'all' || t.side === filterSide)
        && (filterSurface === 'all' || t.surface === filterSurface)
        && (filterCategory === 'all' || cat === filterCategory)
        && (!q || t.name.toLowerCase().includes(q) || t.summary.toLowerCase().includes(q) || categoryOf(t.id).title.toLowerCase().includes(q));
    })
  ));
  const filtersOn = $derived(filterSide !== 'all' || filterSurface !== 'all' || filterCategory !== 'all' || searchQuery.trim() !== '');

  // Con "reducir movimiento" del sistema, nada se anima.
  const reduceMotion = typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const ms = (n: number) => (reduceMotion ? 0 : n);

  // Tema claro u oscuro: lo elegido se guarda; la primera vez sigue al sistema.
  const THEME_KEY = 'omniserv-galeria-tema';
  function initialTheme(): 'light' | 'dark' {
    try {
      const saved = localStorage.getItem(THEME_KEY);
      if (saved === 'light' || saved === 'dark') return saved;
    } catch { /* almacenamiento bloqueado: se usa el del sistema */ }
    return typeof window !== 'undefined' && window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
  }
  let theme = $state<'light' | 'dark'>(initialTheme());
  // Cambio de tema como gota: dentro de un círculo que nace del botón ya se ve la página con el tema
  // nuevo y fuera sigue la anterior (View Transitions). Sin capas de color encima: nunca hay gris ni vacío.
  // Durante el cambio el desfile se pausa y se apagan las transiciones de color: menos trabajo por cuadro.
  let switching = $state(false);
  async function toggleTheme(e: MouseEvent) {
    if (switching) return;
    const next = theme === 'light' ? 'dark' : 'light';
    const apply = async () => {
      theme = next;
      try { localStorage.setItem(THEME_KEY, next); } catch { /* sin almacenamiento: dura la sesión */ }
      await tick();
    };
    const doc = document as Document & { startViewTransition?: (cb: () => Promise<void>) => { ready: Promise<void>; finished: Promise<void> } };
    if (!doc.startViewTransition || reduceMotion) { await apply(); return; }
    const b = (e.currentTarget as HTMLElement).getBoundingClientRect();
    const x = b.left + b.width / 2;
    const y = b.top + b.height / 2;
    const r = Math.ceil(Math.hypot(Math.max(x, innerWidth - x), Math.max(y, innerHeight - y)));
    switching = true;
    await tick();
    try {
      const vt = doc.startViewTransition(apply);
      await vt.ready;
      document.documentElement.animate(
        { clipPath: [`circle(0px at ${x}px ${y}px)`, `circle(${r}px at ${x}px ${y}px)`] },
        { duration: 600, easing: 'cubic-bezier(0.4, 0, 0.2, 1)', pseudoElement: '::view-transition-new(root)' },
      );
      await vt.finished;
    } catch { /* si falla, el tema ya quedó aplicado */ } finally {
      switching = false;
    }
  }

  // Botón "origin": un círculo crece desde donde entra el puntero hasta cubrir el botón.
  function originFill(node: HTMLElement) {
    const setOrigin = (x: number, y: number) => {
      const r = node.getBoundingClientRect();
      const d = Math.ceil(2 * Math.max(Math.hypot(x, y), Math.hypot(r.width - x, y), Math.hypot(x, r.height - y), Math.hypot(r.width - x, r.height - y)));
      node.style.setProperty('--ox', `${x}px`);
      node.style.setProperty('--oy', `${y}px`);
      node.style.setProperty('--cover', `${d}px`);
    };
    const fromPointer = (e: PointerEvent) => {
      // En táctil solo al presionar: "pointerenter" sin dedo encima dejaba el botón relleno.
      if (e.type === 'pointerenter' && e.pointerType === 'touch') return;
      const r = node.getBoundingClientRect();
      setOrigin(e.clientX - r.left, e.clientY - r.top);
      node.dataset.fill = '';
    };
    const fromCenter = () => {
      if (!node.matches(':focus-visible')) return;
      const r = node.getBoundingClientRect();
      setOrigin(r.width / 2, r.height / 2);
      node.dataset.fill = '';
    };
    const clear = () => delete node.dataset.fill;
    const clearTouch = (e: PointerEvent) => { if (e.pointerType === 'touch') clear(); };
    node.addEventListener('pointerup', clearTouch);
    node.addEventListener('pointercancel', clear);
    node.addEventListener('pointerenter', fromPointer);
    node.addEventListener('pointerdown', fromPointer);
    node.addEventListener('pointerleave', clear);
    node.addEventListener('focus', fromCenter);
    node.addEventListener('blur', clear);
    return {
      destroy() {
        node.removeEventListener('pointerup', clearTouch);
        node.removeEventListener('pointercancel', clear);
        node.removeEventListener('pointerenter', fromPointer);
        node.removeEventListener('pointerdown', fromPointer);
        node.removeEventListener('pointerleave', clear);
        node.removeEventListener('focus', fromCenter);
        node.removeEventListener('blur', clear);
      },
    };
  }

  // Categorías: una raya pequeña marca la elegida y se desliza solo al hacer clic en otra.
  let segEl = $state<HTMLElement | null>(null);
  let lineX = $state(0);
  let lineOn = $state(false);
  function lineTo(btn: Element | null | undefined) {
    if (!(btn instanceof HTMLElement)) return;
    lineX = btn.offsetLeft + btn.offsetWidth / 2;
    lineOn = true;
  }
  const lineToSelected = () => lineTo(segEl?.querySelector('button[aria-pressed="true"]'));
  $effect(() => {
    void filterCategory;
    tick().then(lineToSelected);
  });
  $effect(() => {
    if (!segEl || typeof ResizeObserver === 'undefined') return;
    const ro = new ResizeObserver(lineToSelected);
    ro.observe(segEl);
    document.fonts?.ready.then(lineToSelected).catch(() => {});
    return () => ro.disconnect();
  });

  // El desfile se pausa cuando el inicio no está en pantalla (ahorra CPU y batería).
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

  async function showCatalog(side: 'all' | 'consumidor' | 'negocio' = 'all') {
    filterSide = side;
    if (activeView !== 'catalog') {
      // Desde "Arma tu plan": vuelve a la galería (y limpia ?plan / ?contratacion) antes de bajar al catálogo.
      activeView = 'catalog';
      history.replaceState({}, '', '/');
      await tick();
    }
    document.getElementById('catalogo')?.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'start' });
  }

  function openPlan() {
    if (activeView === 'arma-tu-plan') window.scrollTo({ top: 0, behavior: reduceMotion ? 'auto' : 'smooth' });
    else { activeView = 'arma-tu-plan'; window.scrollTo({ top: 0 }); }
  }

  // Secciones de "Arma tu plan" en el menú (ids en Contratar.svelte).
  const planSections = [
    { id: 'plan-escala', label: 'Escala' },
    { id: 'plan-giro', label: 'Giro' },
    { id: 'plan-modulos', label: 'Módulos' },
    { id: 'cotizacion', label: 'Cotización' },
  ];
  function goPlanSection(id: string) {
    document.getElementById(id)?.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'start' });
  }

  function clearFilters() {
    searchQuery = '';
    filterSide = 'all';
    filterSurface = 'all';
    filterCategory = 'all';
  }

</script>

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

{#snippet navBar(inPlan = false)}
  <header class="nav">
    <div class="wrap nav-row">
      <span class="brand"><img class="mark" src="/logo_sinfondo-96.png" width="34" height="34" alt="" /><span class="brand-name">OmniServ</span> <span class="brand-sub">{inPlan ? 'Arma tu plan' : 'Plantillas'}</span></span>
      {#if inPlan}
        <nav class="nav-links" aria-label="Secciones del plan">
          {#each planSections as s (s.id)}
            <button type="button" onclick={() => goPlanSection(s.id)}>{s.label}</button>
          {/each}
        </nav>
      {:else}
        <nav class="nav-links" aria-label="Plantillas">
          <button type="button" onclick={() => showCatalog('all')}>Catálogo</button>
          <button type="button" onclick={() => showCatalog('negocio')}>Para tu negocio</button>
          <button type="button" onclick={() => showCatalog('consumidor')}>Para tus clientes</button>
        </nav>
      {/if}
      <div class="nav-actions">
        <button type="button" class="theme" onclick={toggleTheme} aria-label={theme === 'dark' ? 'Cambiar a tema claro' : 'Cambiar a tema oscuro'} title={theme === 'dark' ? 'Tema claro' : 'Tema oscuro'}>
          <span class="ico" class:on={theme === 'light'}><Sun size={19} /></span>
          <span class="ico" class:on={theme === 'dark'}><Moon size={19} /></span>
        </button>
        {#if inPlan}
          <button type="button" class="btn solid" onclick={() => showCatalog('all')}>Ver plantillas</button>
        {:else}
          <button type="button" class="btn solid" onclick={openPlan}>Arma tu plan</button>
        {/if}
      </div>
    </div>
  </header>
{/snippet}

{#if negocioId}
  <PlantillaNegocio templateId={negocioId} onBack={() => (negocioId = null)} />
{:else if activeView === 'arma-tu-plan'}
  <!-- "Arma tu plan" lleva el mismo menú que la galería, fijo arriba. -->
  <div class="gal nav-shell" class:switching data-theme={theme}>{@render navBar(true)}</div>
  {#await previews['arma-tu-plan']()}
    <div class="loading" role="status" aria-label="Cargando plan"><span></span></div>
  {:then { default: Contratar }}
    <Contratar {theme} {switching} />
  {/await}
{:else if activeView !== 'catalog'}
  {#await previews[activeView]()}
    <div class="loading" role="status" aria-label="Cargando plantilla"><span></span></div>
  {:then { default: Preview }}
    <Preview onBack={() => { activeView = 'catalog'; history.replaceState({}, '', '/'); }} />
  {/await}
{:else}
  <div class="gal" class:switching data-theme={theme}>
    {@render navBar()}

    <section class="hero" bind:this={heroEl}>
      <!-- Las plantillas reales desfilan en un plano 3D; cada tarjeta abre su plantilla.
           Se ocultan al lector de pantalla y al teclado: el catálogo de abajo tiene las mismas acciones. -->
      <div class="stage" class:paused={!heroInView || switching} aria-hidden="true">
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
        <h1 class="enter" style="--d:60ms">Plantillas listas para tu negocio.</h1>
        <p class="lede enter" style="--d:120ms">Pruébalas con datos de ejemplo y actívalas con tu plan.</p>
        <ul class="facts enter" style="--d:180ms">
          <li><svg viewBox="0 0 24 24" aria-hidden="true"><path d={mdiStorefrontOutline} /></svg>Para tu negocio</li>
          <li><svg viewBox="0 0 24 24" aria-hidden="true"><path d={mdiAccountGroupOutline} /></svg>Para tus clientes</li>
          <li><svg viewBox="0 0 24 24" aria-hidden="true"><path d={mdiShapeOutline} /></svg>Por categorías</li>
        </ul>
        <div class="hero-actions enter" style="--d:240ms">
          <button type="button" class="btn solid lg" onclick={() => showCatalog('all')}>Ver plantillas <ArrowDown size={18} /></button>
          <button type="button" class="btn origin lg" use:originFill onclick={openPlan}><span>Arma tu plan <ArrowRight size={18} /></span></button>
        </div>
      </div>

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
            <input type="search" bind:value={searchQuery} placeholder="Buscar plantillas…" />
          </label>
          <div class="seg" role="group" aria-label="Categoría" bind:this={segEl}>
            <button type="button" aria-pressed={filterCategory === 'all'} onclick={() => (filterCategory = 'all')}>Todas</button>
            {#each categories as c (c.id)}
              <button type="button" aria-pressed={filterCategory === c.id} onclick={() => (filterCategory = c.id)}>{c.title}</button>
            {/each}
            <span class="seg-line" class:on={lineOn} style="transform: translateX({lineX}px)" aria-hidden="true"></span>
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
                <button type="button" class="card" data-id={t.id} use:originFill onclick={() => launch(t as any)}>
                  <span class="card-ring" aria-hidden="true"></span>
                  <span class="card-stage {cat.id}">
                    <span class="card-side">{t.side === 'negocio' ? 'Para tu negocio' : 'Para tus clientes'}</span>
                    {#if masVendidas.includes(t.id)}
                      <span class="card-hot" title="De las 3 más compradas"><Flame size={14} aria-hidden="true" /> Top {masVendidas.indexOf(t.id) + 1}<span class="sr-only"> en compras</span></span>
                    {/if}
                    <TemplateMockup id={t.id} surface={t.surface} />
                  </span>
                  <span class="card-info">
                    <span class="card-meta">
                      <span class="tile {cat.id}"><Icon size={14} aria-hidden="true" /></span>
                      {cat.title}
                      <span class="card-dev">
                        {#if t.surface === 'phone'}<Smartphone size={13} aria-hidden="true" /> Teléfono{:else}<Monitor size={13} aria-hidden="true" /> Web{/if}
                      </span>
                    </span>
                    <span class="card-title">{t.name}</span>
                    <span class="card-sum">{t.summary}</span>
                    <span class="card-go">{('studio' in t && (t as any).studio) ? 'Personalizar' : 'Probar plantilla'} <ArrowRight size={15} aria-hidden="true" /></span>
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
        <button type="button" class="link" onclick={openPlan}>Arma tu plan <ArrowRight size={15} /></button>
      </div>
    </footer>
  </div>
{/if}

<style>
  .gal {
    --ground: #0a0c10;
    --ground-rgb: 10 12 16;
    --surface: #12161c;
    --surface-2: #181d25;
    --ink: #eef1f5;
    --ink-2: #a8b1bd;
    --ink-3: #7c8794;
    --line: rgba(255, 255, 255, 0.08);
    --line-2: rgba(255, 255, 255, 0.16);
    --hover: rgba(255, 255, 255, 0.06);
    --accent: #4c8dff;
    --solid-bg: #ffffff;
    --solid-ink: #0a0c10;
    --solid-hover: #e6e9ee;
    --solid-glow: rgba(255, 255, 255, 0.35);
    --stage: #0e1218;
    --dot: rgba(255, 255, 255, 0.13);
    --device-shadow: 0 26px 40px -14px rgba(0, 0, 0, 0.85), 0 0 0 1px rgba(255, 255, 255, 0.04);
    --t-blue-bg: rgba(76, 141, 255, 0.14); --t-blue: #7fb0ff;
    --t-green-bg: rgba(16, 185, 129, 0.14); --t-green: #4ade9b;
    --t-amber-bg: rgba(245, 158, 11, 0.14); --t-amber: #fbbf4b;
    --t-gray-bg: rgba(255, 255, 255, 0.08); --t-gray: #cbd5e1;
    --tag: #9cc0ff;
    --r: 14px;
    --ease: cubic-bezier(0.2, 0.7, 0.2, 1);
    color-scheme: dark;
    min-height: 100vh;
    background: var(--ground);
    color: var(--ink);
    font-family: var(--font-sans, 'Plus Jakarta Sans', system-ui, sans-serif);
  }
  .gal[data-theme='light'] {
    --ground: #f6f6f3;
    --ground-rgb: 246 246 243;
    --surface: #ffffff;
    --surface-2: #ffffff;
    --ink: #0f172a;
    --ink-2: #475569;
    --ink-3: #64748b;
    --line: #e2e8f0;
    --line-2: #cbd5e1;
    --hover: rgba(15, 23, 42, 0.05);
    --accent: #2563eb;
    --solid-bg: #0f172a;
    --solid-ink: #ffffff;
    --solid-hover: #1e293b;
    --solid-glow: rgba(15, 23, 42, 0.45);
    --stage: #f3f4f7;
    --dot: rgba(15, 23, 42, 0.14);
    --device-shadow: 0 24px 36px -14px rgba(15, 23, 42, 0.38);
    --t-blue-bg: #eff6ff; --t-blue: #1d4ed8;
    --t-green-bg: #ecfdf5; --t-green: #047857;
    --t-amber-bg: #fffbeb; --t-amber: #b45309;
    --t-gray-bg: #f1f5f9; --t-gray: #334155;
    --tag: #1d4ed8;
    color-scheme: light;
  }
  .wrap { width: min(1200px, 100% - 48px); margin-inline: auto; }
  /* Solo la barra, fija arriba del plan. */
  .gal.nav-shell { min-height: 0; position: sticky; top: 0; z-index: 50; }
  /* En oscuro, el menú del plan toma la paleta grafito de Contratar.svelte para verse como una sola pieza. */
  .gal.nav-shell[data-theme='dark'] {
    --ground: #141416;
    --ground-rgb: 20 20 22;
    --ink: #ece9e2;
    --ink-2: #a8a6a0;
    --ink-3: #8d8b86;
    --line: #34343a;
    --hover: rgba(255, 255, 255, 0.05);
    --solid-bg: #e8e4db;
    --solid-ink: #1a1a1d;
    --solid-hover: #d9d5cc;
    --solid-glow: rgba(232, 228, 219, 0.25);
  }
  .gal.switching :global(*:not(.ico)) { transition: none !important; }
  .loading { min-height: 100vh; }
  .loading span { position: fixed; top: 0; left: 0; width: 40%; height: 3px; background: #4c8dff; animation: load-bar 1s ease-in-out infinite; }
  @keyframes load-bar { from { transform: translateX(-100%); } to { transform: translateX(250%); } }
  @media (prefers-reduced-motion: reduce) { .loading span { animation: none; width: 100%; opacity: 0.5; } }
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
  .btn.solid { background: var(--solid-bg); color: var(--solid-ink); }
  .btn.solid:hover { background: var(--solid-hover); transform: translateY(-1px); box-shadow: 0 8px 22px -10px var(--solid-glow); }
  .btn.outline { background: var(--surface); color: var(--ink); border-color: var(--line-2); }
  .btn.outline:hover { border-color: var(--ink-3); background: var(--surface-2); transform: translateY(-1px); }
  /* Sin recuadro al inicio; al pasar el cursor un círculo lo llena desde el punto de entrada. */
  .btn.origin { position: relative; overflow: hidden; isolation: isolate; background: transparent; color: var(--ink); transition: color 300ms cubic-bezier(0.16, 1, 0.3, 1), transform 160ms var(--ease); }
  .btn.origin::before {
    content: ''; position: absolute; z-index: -1; left: var(--ox, 50%); top: var(--oy, 50%);
    width: var(--cover, 0px); height: var(--cover, 0px); border-radius: 50%; background: var(--ink);
    transform: translate(-50%, -50%) scale(0); transition: transform 500ms cubic-bezier(0.16, 1, 0.3, 1);
    pointer-events: none;
  }
  .btn.origin:global([data-fill]) { color: var(--ground); }
  .btn.origin:global([data-fill])::before { transform: translate(-50%, -50%) scale(1); }
  .btn.origin > span { display: inline-flex; align-items: center; gap: 8px; }
  .btn.origin :global(svg) { transition: transform 300ms var(--ease); }
  .btn.origin:global([data-fill]) :global(svg) { transform: translateX(3px); }
  .btn.origin:active { transform: scale(0.985); }
  .btn.ghost { background: transparent; color: var(--ink-2); }
  .btn.ghost:hover { color: var(--ink); background: var(--hover); }
  .btn:active { transform: translateY(0) scale(0.98); }
  .btn:focus-visible, .card:focus-visible, .seg button:focus-visible, .nav-links button:focus-visible, .link:focus-visible, .clear:focus-visible {
    outline: 2px solid var(--accent); outline-offset: 2px;
  }

  /* Navegación */
  .nav { position: sticky; top: 0; z-index: 20; background: var(--ground); border-bottom: 1px solid var(--line); }
  .nav-row { display: grid; grid-template-columns: 1fr auto 1fr; align-items: center; gap: 24px; min-height: 64px; }
  .brand { display: inline-flex; align-items: center; gap: 10px; font-weight: 700; font-size: 1.02rem; }
  .brand-sub { color: var(--ink-3); font-weight: 500; }
  /* Logo de OmniServ (trazo negro): en tema oscuro se invierte a blanco. */
  .mark { display: block; width: 34px; height: 34px; }
  .gal:not([data-theme='light']) .mark { filter: invert(1); }
  .nav-links { display: flex; gap: 4px; justify-self: center; }
  .nav-links button {
    background: none; border: 0; min-height: 40px; padding: 0 12px; border-radius: 8px; cursor: pointer;
    font-family: inherit; font-weight: 500; font-size: 0.92rem; color: var(--ink-2); transition: color 150ms, background-color 150ms;
  }
  .nav-links button:hover { color: var(--ink); background: var(--hover); }
  .nav-actions { grid-column: 3; justify-self: end; display: flex; align-items: center; gap: 8px; }
  /* Solo el ícono; el área táctil sigue siendo de 40 px. */
  .theme {
    position: relative; display: inline-grid; place-items: center; width: 40px; height: 40px; overflow: hidden;
    border: 0; border-radius: 10px; background: transparent; color: var(--ink-2); cursor: pointer;
    transition: color 150ms;
  }
  .theme:hover { color: var(--ink); }
  .theme:active { transform: scale(0.95); }
  .theme:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
  .theme .ico {
    position: absolute; display: grid; place-items: center;
    opacity: 0; transform: translateY(20px) scale(0.5);
    transition: transform 320ms cubic-bezier(0.34, 1.56, 0.64, 1), opacity 220ms ease;
  }
  .theme .ico.on { opacity: 1; transform: none; }

  /* Inicio: texto a la izquierda, plantillas desfilando detrás en 3D y botones al final. */
  .hero { position: relative; overflow: hidden; min-height: min(calc(100svh - 64px), 760px); display: flex; flex-direction: column; isolation: isolate; }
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
  .mini:hover { transform: translateY(-3px); border-color: var(--accent); background: var(--surface-2); }
  .mini-top { display: flex; align-items: center; gap: 8px; }
  .mini-meta { font-size: 0.72rem; color: var(--ink-3); white-space: nowrap; }
  .mini-title { font-size: 0.92rem; font-weight: 650; line-height: 1.3; }
  .mini-go { display: inline-flex; align-items: center; gap: 4px; font-size: 0.78rem; font-weight: 600; color: var(--accent); }

  /* Velo para leer el texto sobre el desfile. */
  .scrim {
    position: absolute; inset: 0; z-index: 1; pointer-events: none;
    background:
      linear-gradient(90deg, var(--ground) 0%, rgb(var(--ground-rgb) / 0.94) 34%, rgb(var(--ground-rgb) / 0.55) 52%, rgb(var(--ground-rgb) / 0) 72%),
      linear-gradient(0deg, var(--ground) 0%, rgb(var(--ground-rgb) / 0) 22%);
  }
  .hero-copy {
    position: relative; z-index: 2; flex: 1; display: flex; flex-direction: column;
    padding: clamp(56px, 10vh, 104px) 0 clamp(28px, 4.5vh, 44px); pointer-events: none;
  }
  .hero-copy > * { pointer-events: auto; max-width: 36rem; }
  .kicker { margin: 0 0 18px; font-size: 0.85rem; font-weight: 600; color: var(--accent); letter-spacing: 0.01em; }
  h1 { margin: 0; font-size: clamp(2.2rem, 4.4vw, 3.7rem); line-height: 1.05; letter-spacing: -0.035em; font-weight: 750; text-wrap: balance; }
  .lede { margin: 20px 0 0; font-size: 1.08rem; line-height: 1.6; color: var(--ink-2); text-wrap: pretty; }
  .facts { display: flex; flex-wrap: wrap; margin: 30px 0 0; padding: 0; list-style: none; }
  .facts li { display: inline-flex; align-items: center; gap: 10px; padding: 0 22px; border-left: 1px solid var(--line-2); font-size: 0.9rem; color: var(--ink-2); }
  .facts li:first-child { padding-left: 0; border-left: 0; }
  .facts svg { width: 24px; height: 24px; fill: var(--accent); }
  .hero-actions { display: flex; flex-wrap: wrap; gap: 12px; margin-top: auto; padding-top: clamp(44px, 8vh, 84px); }

  /* Entrada única al cargar: solo opacidad y desplazamiento (GPU). */
  .enter { animation: rise 640ms var(--ease) both; animation-delay: var(--d, 0ms); }
  .stage { animation: appear 1200ms var(--ease) 120ms both; }
  @keyframes rise { from { opacity: 0; transform: translateY(14px); } to { opacity: 1; transform: none; } }
  @keyframes appear { from { opacity: 0; } to { opacity: 1; } }

  /* Catálogo */
  .catalog { padding: clamp(8px, 1.5vw, 20px) 0 clamp(56px, 8vw, 104px); scroll-margin-top: 64px; }
  .cat-head { display: flex; align-items: baseline; justify-content: space-between; gap: 16px; }
  h2 { margin: 0; font-size: clamp(1.6rem, 2.6vw, 2.2rem); letter-spacing: -0.03em; font-weight: 720; }
  .count { margin: 0; white-space: nowrap; color: var(--ink-3); font-size: 0.92rem; font-variant-numeric: tabular-nums; }

  .toolbar {
    position: sticky; top: 64px; z-index: 10; display: flex; flex-wrap: wrap; align-items: center; gap: 10px;
    margin: 22px 0 26px; padding: 12px 0; background: var(--ground); border-bottom: 1px solid var(--line);
  }
  .search {
    position: relative; flex: 1 1 260px; display: flex; align-items: center; gap: 10px; min-height: 42px; padding: 0 2px;
    color: var(--ink-3); transition: color 150ms;
  }
  /* Sin recuadro: al escribir, una línea fina debajo indica el foco. */
  .search::after {
    content: ''; position: absolute; left: 0; right: 0; bottom: 4px; height: 1px; background: var(--accent);
    transform: scaleX(0); transform-origin: left; transition: transform 260ms var(--ease);
  }
  .search:focus-within { color: var(--accent); }
  .search:focus-within::after { transform: scaleX(1); }
  .search input { flex: 1; align-self: stretch; min-height: 42px; min-width: 0; border: 0; outline: 0; background: transparent; font: inherit; font-size: 0.95rem; color: var(--ink); }
  .search input::placeholder { color: var(--ink-3); }
  /* app.css da a todo input/select fondo, borde y sombra; aquí van sin cuadro. */
  .search input, .search input:focus, .pick select, .pick select:focus { box-shadow: none; border: 0; -webkit-appearance: none; appearance: none; }
  .seg { position: relative; display: inline-flex; gap: 2px; }
  .seg button {
    border: 0; background: transparent; min-height: 40px; padding: 0 12px; border-radius: 8px; cursor: pointer;
    font-family: inherit; font-weight: 500; font-size: 0.9rem; white-space: nowrap; color: var(--ink-3);
    transition: color 200ms;
  }
  .seg button:hover, .seg button[aria-pressed='true'] { color: var(--ink); }
  .seg-line {
    position: absolute; left: -10px; bottom: 3px; width: 20px; height: 2px; border-radius: 2px;
    background: var(--accent); pointer-events: none; opacity: 0;
    transition: transform 420ms cubic-bezier(0.34, 1.4, 0.64, 1), opacity 200ms;
  }
  .seg-line.on { opacity: 1; }
  .pick select {
    min-height: 42px; padding: 0 26px 0 6px; border: 0; border-radius: 8px; background-color: transparent; transition: color 150ms;
    font-family: inherit; font-weight: 500; font-size: 0.9rem; color: var(--ink); cursor: pointer; appearance: none;
    background-image: linear-gradient(45deg, transparent 50%, var(--ink-3) 50%), linear-gradient(135deg, var(--ink-3) 50%, transparent 50%);
    background-position: right 13px center, right 8px center; background-size: 5px 5px; background-repeat: no-repeat;
  }
  .pick select:hover { color: var(--accent); }
  .pick select:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

  .grid { list-style: none; margin: 0; padding: 0; display: grid; grid-template-columns: repeat(auto-fill, minmax(min(320px, 100%), 1fr)); gap: 24px; }
  .grid li { display: flex; min-width: 0; }
  /* Tarjeta: vista previa del dispositivo arriba y, abajo, qué es, qué hace y para quién. */
  .card {
    position: relative; display: flex; flex-direction: column; width: 100%; min-width: 0; text-align: left; overflow: hidden;
    padding: 0; background: var(--surface); border: 1px solid var(--line); border-radius: 16px;
    font: inherit; color: inherit; cursor: pointer;
  }
  /* Contorno "origin" como el botón Arma tu plan: un círculo de tinta crece desde donde entra el cursor,
     pero la máscara solo deja ver el borde de la tarjeta. */
  .card-ring {
    position: absolute; inset: 0; z-index: 3; border-radius: inherit; padding: 2px; overflow: hidden; pointer-events: none;
    -webkit-mask: linear-gradient(#000 0 0) content-box, linear-gradient(#000 0 0);
    -webkit-mask-composite: xor;
    mask: linear-gradient(#000 0 0) content-box, linear-gradient(#000 0 0);
    mask-composite: exclude;
  }
  .card-ring::before {
    content: ''; position: absolute; left: var(--ox, 50%); top: var(--oy, 50%);
    width: var(--cover, 0px); height: var(--cover, 0px); border-radius: 50%; background: var(--ink);
    transform: translate(-50%, -50%) scale(0); transition: transform 600ms cubic-bezier(0.65, 0, 0.35, 1);
  }
  .card:global([data-fill]) .card-ring::before { transform: translate(-50%, -50%) scale(1); }
  /* Escenario: retícula de puntos que se desvanece y una luz del color de la categoría al pie,
     donde se apoya el dispositivo. El dispositivo baja hasta montarse sobre la información (efecto 3D). */
  .card-stage {
    --rise: 30px;
    position: relative; z-index: 1; display: flex; align-items: flex-end; justify-content: center;
    height: 252px; border-bottom: 1px solid var(--line); isolation: isolate;
    background: radial-gradient(70% 60% at 50% 105%, color-mix(in srgb, var(--tint) 30%, transparent), transparent 70%), var(--stage);
  }
  .card-stage::before {
    content: ''; position: absolute; inset: 0; z-index: -1; pointer-events: none;
    background: radial-gradient(circle at 1px 1px, var(--dot) 1px, transparent 1.5px) 0 0 / 14px 14px;
    -webkit-mask-image: radial-gradient(75% 85% at 50% 40%, #000 20%, transparent 75%);
    mask-image: radial-gradient(75% 85% at 50% 40%, #000 20%, transparent 75%);
  }
  .card-stage.comercio { --tint: var(--t-blue); }
  .card-stage.servicios { --tint: var(--t-green); }
  .card-stage.ventas { --tint: var(--t-amber); }
  .card-stage.digital { --tint: var(--t-gray); }
  .card-stage :global(.device-wrap) { height: auto; padding: 0; transform: translateY(var(--rise)); }
  .card-stage :global(.phone),
  .card-stage :global(.laptop-lid) { box-shadow: var(--device-shadow); }
  .card-side {
    position: absolute; top: 12px; left: 12px; z-index: 1; padding: 4px 9px; border-radius: 999px;
    font-size: 0.72rem; font-weight: 600; color: var(--ink-2); background: var(--surface); border: 1px solid var(--line);
  }
  .card-hot {
    position: absolute; top: 12px; right: 12px; z-index: 1; display: inline-flex; align-items: center; gap: 4px;
    padding: 4px 9px 4px 7px; border-radius: 999px; font-size: 0.72rem; font-weight: 700;
    color: #ffffff; background: linear-gradient(135deg, #f97316, #dc2626); box-shadow: 0 6px 14px -6px rgba(220, 38, 38, 0.6);
  }
  .card-stage :global(.laptop),
  .card-stage :global(.phone) { transition: transform 320ms var(--ease); }
  .card:hover .card-stage :global(.laptop),
  .card:hover .card-stage :global(.phone),
  .card:focus-visible .card-stage :global(.laptop),
  .card:focus-visible .card-stage :global(.phone) { transform: translateY(-5px); }
  .card-info { flex: 1; display: flex; flex-direction: column; gap: 8px; padding: calc(18px + 30px) 20px 20px; min-width: 0; }
  .card-meta { display: flex; align-items: center; gap: 8px; font-size: 0.8rem; font-weight: 600; color: var(--ink-2); }
  .card-meta .tile { width: 24px; height: 24px; border-radius: 7px; }
  .card-dev { margin-left: auto; display: inline-flex; align-items: center; gap: 5px; font-weight: 500; color: var(--ink-3); }
  .card-title { font-size: 1.06rem; font-weight: 680; letter-spacing: -0.015em; line-height: 1.3; color: var(--ink); }
  .card-sum {
    font-size: 0.9rem; line-height: 1.5; color: var(--ink-2);
    display: -webkit-box; -webkit-line-clamp: 2; line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;
  }
  .card-go {
    margin-top: auto; padding-top: 6px; display: inline-flex; align-items: center; gap: 6px;
    font-size: 0.88rem; font-weight: 600; color: var(--accent);
  }
  .card-go :global(svg) { transition: transform 240ms var(--ease); }
  .card:hover .card-go :global(svg) { transform: translateX(4px); }
  .tile { display: inline-grid; place-items: center; width: 34px; height: 34px; border-radius: 10px; flex-shrink: 0; }
  .mini .tile { width: 28px; height: 28px; border-radius: 8px; }
  .tile.comercio { background: var(--t-blue-bg); color: var(--t-blue); }
  .tile.servicios { background: var(--t-green-bg); color: var(--t-green); }
  .tile.ventas { background: var(--t-amber-bg); color: var(--t-amber); }
  .tile.digital { background: var(--t-gray-bg); color: var(--t-gray); }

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
  .foot .link { margin-top: 0; min-height: 44px; }

  /* Tablet y celular (vertical): título arriba, ventana abierta al centro para apreciar el desfile 3D,
     indicadores y los dos botones empujados hasta el final del hero. */
  @media (max-width: 1023px) {
    .nav-links { display: none; }
    .hero { min-height: min(calc(100svh - 58px), 740px); }
    .stage { perspective-origin: 50% 48%; }
    .plane {
      left: 50%; top: -18%;
      transform: translateX(-50%) rotateX(20deg) rotateY(0deg) rotateZ(0deg);
    }
    .scrim {
      background:
        linear-gradient(180deg,
          rgb(var(--ground-rgb) / 0.94) 0%,
          rgb(var(--ground-rgb) / 0.86) 24%,
          rgb(var(--ground-rgb) / 0.34) 38%,
          rgb(var(--ground-rgb) / 0.06) 50%,
          rgb(var(--ground-rgb) / 0.42) 66%,
          rgb(var(--ground-rgb) / 0.88) 79%,
          var(--ground) 90%),
        radial-gradient(ellipse 68% 36% at 14% 72%,
          rgb(var(--ground-rgb) / 0.88) 0%,
          rgb(var(--ground-rgb) / 0.45) 52%,
          transparent 80%);
    }
    .hero-copy { padding: clamp(28px, 6vw, 48px) 0 clamp(24px, 5vw, 36px); }
    .hero-copy > * { max-width: 40rem; }
    .kicker { font-size: 1.1rem; }
    h1 { font-size: clamp(2.85rem, 7.6vw, 4.4rem); line-height: 1.03; }
    .lede { font-size: 1.38rem; line-height: 1.5; }
    .facts {
      position: relative; isolation: isolate; max-width: none;
      flex-direction: row; flex-wrap: wrap; align-items: center; row-gap: 12px;
      margin-top: auto; padding-top: clamp(110px, 18svh, 190px);
    }
    /* Degradado suave detrás de los separadores (sin sombra sobre las letras). */
    .facts::before {
      content: ''; position: absolute; left: -24px; right: -24px; bottom: -18px; top: calc(clamp(110px, 18svh, 190px) - 24px);
      z-index: -1; pointer-events: none;
      background: radial-gradient(ellipse at 38% 58%, rgb(var(--ground-rgb) / 0.92) 0%, rgb(var(--ground-rgb) / 0.65) 55%, transparent 86%);
    }
    .facts li {
      padding: 0 22px; border-left: 1px solid var(--line-2);
      font-size: 1.04rem; gap: 11px; color: var(--ink);
    }
    .facts li:first-child { padding-left: 0; border-left: 0; }
    .facts svg { width: 27px; height: 27px; }
    .hero-actions { margin-top: 22px; padding-top: 0; }
  }

  /* Celular */
  @media (max-width: 639px) {
    .wrap { width: calc(100% - 32px); }
    .nav-row { min-height: 58px; gap: 12px; }
    .brand-sub, .hide-sm { display: none; }
    .nav-actions .ghost { padding: 0 10px; min-width: 44px; }
    .nav-actions .btn { min-height: 44px; }
    .theme { width: 44px; height: 44px; }
    .plane { gap: 12px; top: -16%; }
    .col { width: 176px; }
    .copy { gap: 12px; padding-bottom: 12px; }
    .hero-actions .btn { flex: 1 1 100%; }
    .facts {
      flex-direction: column; align-items: flex-start; gap: 10px;
      padding-top: clamp(88px, 15svh, 160px);
    }
    .facts::before {
      right: -36px; top: calc(clamp(88px, 15svh, 160px) - 24px);
      background: radial-gradient(ellipse at 22% 55%, rgb(var(--ground-rgb) / 0.92) 0%, rgb(var(--ground-rgb) / 0.62) 48%, transparent 80%);
    }
    .facts li, .facts li:first-child {
      padding: 2px 0 2px 14px; border-left: 2px solid var(--line-2);
      font-size: 0.97rem;
    }
    .facts li svg { width: 25px; height: 25px; }
    .toolbar { top: 58px; }
    .seg { width: 100%; display: grid; grid-template-columns: repeat(5, auto); }
    .seg button { min-height: 44px; padding: 0 6px; font-size: 0.84rem; }
    .pick { flex: 1 1 calc(50% - 5px); }
    .pick select { width: 100%; min-height: 44px; font-size: 16px; }
    .search { min-height: 44px; }
    .search input { font-size: 16px; }
    .grid { grid-template-columns: 1fr; gap: 20px; }
    .clear, .link { min-height: 44px; }
  }

  /* Celulares angostos: solo el logo en la barra, título un poco menor, categorías en una fila
     y filtros apilados a lo ancho. */
  @media (max-width: 400px) {
    .seg button { padding: 0 2px; font-size: 0.8rem; }
    .pick { flex: 1 1 100%; }
    .brand-name { display: none; }
    .nav-actions { gap: 4px; }
    .nav-actions .btn.solid { padding: 0 14px; }
    h1 { font-size: 2.45rem; }
    .lede { font-size: 1.24rem; }
  }

  @media (max-width: 359px) {
    .seg button { font-size: 0.74rem; }
  }

  @media (prefers-reduced-motion: reduce) {
    .enter, .stage, .track { animation: none; }
    .btn, .card, .card-ring::before, .card-go :global(svg), .card-stage :global(.laptop), .card-stage :global(.phone), .mini, .seg button, .seg-line, .search::after, .clear, .link, .theme .ico, .btn.origin::before { transition: none; }
    .card:hover .card-stage :global(.laptop), .card:hover .card-stage :global(.phone), .card:hover .card-go :global(svg), .btn:hover, .mini:hover { transform: none; }
  }
</style>
