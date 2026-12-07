<script lang="ts">
  import { flip } from 'svelte/animate';
  import { fade } from 'svelte/transition';
  import { tick } from 'svelte';
  import { mdiCursorDefaultClickOutline, mdiPuzzleOutline, mdiLightningBoltOutline } from '@mdi/js';
  import { templates as planTemplates, offerings, offeringById, verticalById, templatesForPayment } from '../lib/offerings';
  import { sesion, cargarSesion, iniciales, plantillasPropias, type Order } from '../lib/sesion.svelte';
  import { posUrl, androidUrlFor, appDelPlan, windowsUrlFor, windowsPorPlantilla } from '../lib/descargas';
  import { money } from '../lib/format';
  import { THEME_KEY, initialTheme } from '../lib/theme';
  import PlantillaNegocio, { negocioStudioCards } from './PlantillaNegocio.svelte';
  import TemplateMockup from './TemplateMockup.svelte';
  import {
    ArrowRight, ArrowDown, Search, Store, Smartphone, Monitor, User, ShoppingCart, Sun, Moon, Flame,
    Download, Globe, ExternalLink, BadgeCheck,
  } from 'lucide-svelte';

  type ViewMode = 'catalog' | 'editor-preview' | 'sitio-panaderia-preview' | 'sitio-floreria-preview' | 'sitio-forja-preview' | 'sitio-dental-preview' | 'sitio-estudio-preview' | 'sitio-reparacion-preview' | 'sitio-contable-preview' | 'sitio-hotel-preview' | 'tienda-preview' | 'agendar-preview' | 'menu-preview' | 'b2b-preview' | 'vitrina-preview' | 'encargo-preview' | 'tu-cuenta-preview' | 'taller-preview' | 'inventario-movil-preview' | 'pos-mostrador-preview' | 'pos-restaurante-preview' | 'inventario-admin-preview' | 'agenda-salon-preview' | 'arma-tu-plan' | 'cuenta';
  // La vista vive en la URL (ver fromUrl): Atrás del navegador funciona y cada plantilla tiene enlace propio.
  let activeView = $state<ViewMode>('catalog');
  let negocioId = $state<string | null>(null);
  let filterSide = $state<'all' | 'consumidor' | 'negocio'>('all');
  // "Tuyas": solo las plantillas que cubre algún negocio pagado de la cuenta.
  let onlyMine = $state(false);
  void cargarSesion();
  let filterSurface = $state<'all' | 'phone' | 'web'>('all');
  let filterCategory = $state<'all' | 'comercio' | 'servicios' | 'ventas' | 'digital'>('all');
  let searchQuery = $state('');

  // Catálogo completo de plantillas sincronizado con los servicios y planes
  const templates = [
    {
      id: 'inventario-movil',
      name: 'Inventario y almacén móvil',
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
    {
      id: 'pos-mostrador',
      name: 'Punto de venta de mostrador',
      side: 'negocio' as const,
      surface: 'web' as const,
      summary: 'Caja de abarrotes pensada para escanear rápido: multiplicador 3*, báscula, consulta de precio, fiado con límite y cobro con billetes y cambio.',
      planIncluded: '',
      features: ['Escáner, 3* y búsqueda por nombre', 'Báscula y teclas rápidas', 'Fiado con límite y abonos', 'Cobro con billetes y corte por denominación'],
      badge: 'APP COMPLETA',
      type: 'interactive',
      target: 'pos-mostrador-preview' as ViewMode
    },
    {
      id: 'pos-restaurante',
      name: 'Punto de venta de restaurante',
      side: 'negocio' as const,
      surface: 'web' as const,
      summary: 'Plano con las sillas ocupadas, orden por comensal y por tiempos, cocina que sabe qué marchar y qué se acabó, y cuenta dividida.',
      planIncluded: '',
      features: ['Plano dibujado con sillas', 'Enviar entradas y marchar fuertes', 'Cocina con tiempos y agotados', 'Cuenta por comensal o partes iguales'],
      badge: 'APP COMPLETA',
      type: 'interactive',
      target: 'pos-restaurante-preview' as ViewMode
    },
    {
      id: 'inventario-admin',
      name: 'Inventario y compras',
      side: 'negocio' as const,
      surface: 'web' as const,
      summary: 'Lo que se acaba antes de que llegue el surtido, pedidos en múltiplos de caja por WhatsApp, recepción contra la orden y conteo a ciegas.',
      planIncluded: '',
      features: ['Días de cobertura contra entrega', 'Pedido por caja del proveedor', 'Recepción con faltantes y alza de costo', 'Conteo a ciegas por pasillo'],
      badge: 'APP COMPLETA',
      type: 'interactive',
      target: 'inventario-admin-preview' as ViewMode
    },
    {
      id: 'agenda-salon',
      name: 'Agenda y cobro de salón',
      side: 'negocio' as const,
      surface: 'web' as const,
      summary: 'Línea del día por estilista con el tiempo de pose libre, fila de quienes llegan sin cita, confirmación por WhatsApp, cobro y comisiones.',
      planIncluded: '',
      features: ['Tiempo de pose para otra clienta', 'Sin cita al hueco más cercano', 'Recordatorio por WhatsApp', 'Cobro con productos y comisiones'],
      badge: 'APP COMPLETA',
      type: 'interactive',
      target: 'agenda-salon-preview' as ViewMode
    },
    ...negocioStudioCards.map((card) => ({
      ...card,
      type: 'interactive',
      target: 'catalog' as ViewMode,
    })),
    {
      id: 'tienda-ecommerce',
      name: 'Tienda en línea',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Catálogo de productos y servicios con carrito, cálculo de IVA, selección de envío y pago en línea.',
      planIncluded: 'Giro Boutique / Ferretería / Refaccionaria o Plan con Módulo "Escaparate"',
      features: [
        'Catálogo con filtros por categoría',
        'Carrito de compras lateral (Drawer)',
        'Checkout con cálculo de envío y pago',
        'Se adapta a celular y computadora'
      ],
      badge: 'MÁS POPULAR',
      type: 'interactive',
      target: 'tienda-preview' as ViewMode
    },
    {
      id: 'portal-citas',
      name: 'Reservas y citas en línea',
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
      name: 'Menú digital con QR',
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
      name: 'Catálogo mayorista y cotizador',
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
      name: 'Vitrina y consulta de existencias',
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
      name: 'Apartados para recoger',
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
      name: 'Portal del cliente',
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
      id: 'editor-sitio',
      name: 'Sitio a tu medida',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Editor visual por bloques: arrastra secciones, escribe sobre la página, sube tus fotos y cambia colores y letras.',
      planIncluded: 'Escaparate',
      features: ['Arrastrar y soltar bloques', 'Edición directa sobre la página', 'Fotos propias o de biblioteca', 'Vista en celular, tablet y escritorio'],
      badge: 'EDITOR',
      type: 'interactive',
      target: 'editor-preview' as ViewMode
    },
    {
      id: 'sitio-panaderia',
      name: 'Sitio de panadería y café',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Página del negocio con carta de precios, horario, ubicación y encargo para recoger en mostrador.',
      planIncluded: 'Escaparate + Pedido para recoger',
      features: ['Carta con precios', 'Encargo con hora de recogida', 'Horario y zona', 'Galería de fotos del local'],
      badge: 'SITIO WEB',
      type: 'interactive',
      target: 'sitio-panaderia-preview' as ViewMode
    },
    {
      id: 'sitio-floreria',
      name: 'Sitio de florería',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Ramos con precio por tamaño, tarjeta con mensaje y pedido para entrega o recoger el mismo día.',
      planIncluded: 'Escaparate + Apartado',
      features: ['Ramos por tamaño', 'Mensaje para la tarjeta', 'Entrega o recoger', 'Ramo de la semana'],
      badge: 'SITIO WEB',
      type: 'interactive',
      target: 'sitio-floreria-preview' as ViewMode
    },
    {
      id: 'sitio-forja',
      name: 'Sitio de taller a medida',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Página para oficios por encargo: trabajos con precio desde, proceso y solicitud de cotización.',
      planIncluded: 'Escaparate + Cotizador web',
      features: ['Trabajos con precio desde', 'Proceso en cuatro pasos', 'Solicitud de cotización', 'Fotos del taller'],
      badge: 'SITIO WEB',
      type: 'interactive',
      target: 'sitio-forja-preview' as ViewMode
    },
    {
      id: 'sitio-dental',
      name: 'Sitio de clínica dental',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Tratamientos con precio y duración, primera visita explicada y cita en línea por día y hora.',
      planIncluded: 'Agenda',
      features: ['Tratamientos con precio', 'Cita por día y hora', 'Primera visita en tres pasos', 'Preguntas frecuentes'],
      badge: 'SITIO WEB',
      type: 'interactive',
      target: 'sitio-dental-preview' as ViewMode
    },
    {
      id: 'sitio-estudio',
      name: 'Sitio de estudio de entrenamiento',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Horario semanal con cupo por clase, reserva de lugar desde el celular y membresías.',
      planIncluded: 'Agenda',
      features: ['Horario por día y tipo', 'Cupo en vivo por clase', 'Membresías mensual o trimestral', 'Fotos del estudio'],
      badge: 'SITIO WEB',
      type: 'interactive',
      target: 'sitio-estudio-preview' as ViewMode
    },
    {
      id: 'sitio-reparacion',
      name: 'Sitio de reparación de celulares',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'El cliente rastrea su reparación con el folio, consulta precios por modelo y aparta su lugar.',
      planIncluded: 'Escaparate + Seguimiento + Cotizador web',
      features: ['Rastreo por folio paso a paso', 'Precios por marca y modelo', 'Apartado con folio', 'Garantía explicada'],
      badge: 'SITIO WEB',
      type: 'interactive',
      target: 'sitio-reparacion-preview' as ViewMode
    },
    {
      id: 'sitio-contable',
      name: 'Sitio de despacho contable',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Servicios, calculadora de iguala mensual por régimen, calendario fiscal y diagnóstico sin costo.',
      planIncluded: 'Escaparate + Cotizador web',
      features: ['Calculadora de iguala', 'Calendario de fechas del SAT', 'Servicios mensuales', 'Solicitud de diagnóstico'],
      badge: 'SITIO WEB',
      type: 'interactive',
      target: 'sitio-contable-preview' as ViewMode
    },
    {
      id: 'sitio-hotel',
      name: 'Sitio de hotel boutique',
      side: 'consumidor' as const,
      surface: 'web' as const,
      summary: 'Habitaciones con tarifa por noche y reserva con fechas, huéspedes e impuestos calculados.',
      planIncluded: 'Escaparate + Agenda',
      features: ['Habitaciones con fotos', 'Reserva por fechas y noches', 'Total con IVA y hospedaje', 'Experiencias del hotel'],
      badge: 'SITIO WEB',
      type: 'interactive',
      target: 'sitio-hotel-preview' as ViewMode
    },
    {
      id: 'taller-pos',
      name: 'Recepción de vehículos',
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

  // ?t=<plantilla> abre esa plantilla; ?plan (desde el POS) o ?contratacion=<pedido> (regreso del pago) abren "Arma tu plan".
  function fromUrl() {
    const q = new URLSearchParams(location.search);
    const t = templates.find((x) => x.id === q.get('t'));
    negocioId = t && 'studio' in t && t.studio ? t.id : null;
    activeView = q.has('cuenta') ? 'cuenta' : q.has('plan') || q.has('contratacion') ? 'arma-tu-plan' : q.has('editor') ? 'editor-preview' : (t && !negocioId ? t.target : 'catalog');
  }
  fromUrl();
  // ?plan&embed: "Tu plan" abierto desde la bolsa de una app; la app pone su propia barra (sin menú de la galería).
  const embed = new URLSearchParams(location.search).has('embed');
  function go(search: string) {
    history.pushState({ app: true }, '', search || '/');
    fromUrl();
    window.scrollTo({ top: 0 });
  }
  // Volver: si se llegó navegando dentro del sitio, es Atrás del navegador; si se entró por enlace directo, va a la galería.
  function back() {
    if (history.state?.app) history.back();
    else { history.replaceState(null, '', '/'); fromUrl(); }
  }

  // Plantillas de la cuenta: el id de la galería se traduce al de lib/offerings (p. ej. taller-pos → taller).
  const owned = $derived(plantillasPropias(sesion.profile));
  const isMine = (id: string) => owned.has(planTemplateId[id] ?? id);
  const mineCount = $derived(templates.filter((t) => isMine(t.id)).length);
  /** Primer negocio pagado que cubre la plantilla (para su sitio, su dominio y la caja). */
  function orderFor(id: string): Order | undefined {
    const key = planTemplateId[id] ?? id;
    return sesion.profile?.orders.find((o) => o.status === 'provisioned' && templatesForPayment(o.service_ids, null).some((x) => x.id === key));
  }

  /** Instalador de Windows de una plantilla propia: el suyo o, si no tiene, el más cercano a su plan (D.25). */
  const exeDe = (id: string, o?: Order) => windowsUrlFor(appDelPlan([planTemplateId[id] ?? id], o?.service_ids ?? []));

  // Con qué parte del plan se activa cada plantilla (fuente: lib/offerings.ts, la misma que usa el cobro).
  const planTemplateId: Record<string, string> = { 'taller-pos': 'taller' };
  function includedWith(t: { id: string; planIncluded?: string }): string {
    const id = planTemplateId[t.id] ?? t.id;
    const giro = verticalById(id);
    if (giro) return `Giro ${giro.name}`;
    const req = planTemplates.find((x) => x.id === id)?.requires;
    return req?.length ? req.map((r) => offeringById(r).name).join(' + ') : (t.planIncluded ?? '').replace(/^Módulo /, '');
  }
  const fromMonthly = money(Math.min(...offerings.map((o) => o.monthlyCents).filter((c) => c > 0)) / 100);

  const categoryById: Record<string, 'comercio' | 'servicios' | 'ventas' | 'digital'> = {
    'inventario-movil': 'comercio',
    'pos-mostrador': 'ventas',
    'pos-restaurante': 'servicios',
    'inventario-admin': 'comercio',
    'agenda-salon': 'servicios',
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
    'editor-sitio': 'digital',
    'sitio-panaderia': 'comercio',
    'sitio-floreria': 'comercio',
    'sitio-forja': 'servicios',
    'sitio-dental': 'servicios',
    'sitio-estudio': 'servicios',
    'sitio-reparacion': 'digital',
    'sitio-contable': 'servicios',
    'sitio-hotel': 'comercio',
  };

  // Cada plantilla se descarga solo al abrirla.
  const previews: Record<Exclude<ViewMode, 'catalog'>, () => Promise<{ default: any }>> = {
    'editor-preview': () => import('./EditorSitio.svelte'),
    'sitio-panaderia-preview': () => import('./SitioPanaderia.svelte'),
    'sitio-floreria-preview': () => import('./SitioFloreria.svelte'),
    'sitio-forja-preview': () => import('./SitioForja.svelte'),
    'sitio-dental-preview': () => import('./SitioDental.svelte'),
    'sitio-estudio-preview': () => import('./SitioEstudio.svelte'),
    'sitio-reparacion-preview': () => import('./SitioReparacion.svelte'),
    'sitio-contable-preview': () => import('./SitioContable.svelte'),
    'sitio-hotel-preview': () => import('./SitioHotel.svelte'),
    'tienda-preview': () => import('./TiendaCliente.svelte'),
    'agendar-preview': () => import('./AgendarCliente.svelte'),
    'menu-preview': () => import('./MenuRestaurante.svelte'),
    'b2b-preview': () => import('./CatalogoB2B.svelte'),
    'vitrina-preview': () => import('./VitrinaStock.svelte'),
    'encargo-preview': () => import('./EncargoPickUp.svelte'),
    'tu-cuenta-preview': () => import('./PortalCliente.svelte'),
    'taller-preview': () => import('./RecepcionTaller.svelte'),
    'inventario-movil-preview': () => import('./GestorInventarioMovil.svelte'),
    'pos-mostrador-preview': () => import('./PosMostrador.svelte'),
    'pos-restaurante-preview': () => import('./PosRestaurante.svelte'),
    'inventario-admin-preview': () => import('./InventarioAdmin.svelte'),
    'agenda-salon-preview': () => import('./AgendaSalon.svelte'),
    'arma-tu-plan': () => import('./Contratar.svelte'),
    cuenta: () => import('./Cuenta.svelte'),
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
      return (!onlyMine || isMine(t.id))
        && (filterSide === 'all' || t.side === filterSide)
        && (filterSurface === 'all' || t.surface === filterSurface)
        && (filterCategory === 'all' || cat === filterCategory)
        && (!q || t.name.toLowerCase().includes(q) || t.summary.toLowerCase().includes(q) || categoryOf(t.id).title.toLowerCase().includes(q));
    })
  ));
  const filtersOn = $derived(onlyMine || filterSide !== 'all' || filterSurface !== 'all' || filterCategory !== 'all' || searchQuery.trim() !== '');

  // Con "reducir movimiento" del sistema, nada se anima.
  const reduceMotion = typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const ms = (n: number) => (reduceMotion ? 0 : n);

  // Tema claro u oscuro: lo elegido se guarda; la primera vez sigue al sistema.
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
      window.dispatchEvent(new CustomEvent('omniserv-tema', { detail: next }));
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

  function launch(t: { id: string }) {
    go(`?t=${t.id}`);
  }

  async function showCatalog(side: 'all' | 'consumidor' | 'negocio' = 'all') {
    filterSide = side;
    if (activeView !== 'catalog') {
      // Desde "Arma tu plan": vuelve a la galería (y limpia ?plan / ?contratacion) antes de bajar al catálogo.
      go('/');
      await tick();
    }
    document.getElementById('catalogo')?.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'start' });
  }

  function openPlan() {
    if (activeView === 'arma-tu-plan') window.scrollTo({ top: 0, behavior: reduceMotion ? 'auto' : 'smooth' });
    else go('?plan');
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

  function scrollToId(id: string) {
    document.getElementById(id)?.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'start' });
  }

  // "Cómo funciona": los tres pasos reales, de la plantilla al negocio activo.
  const steps = [
    { title: 'Prueba una plantilla', text: 'Ábrela con datos de ejemplo, sin cuenta y desde el navegador.' },
    { title: 'Arma tu plan', text: 'Elige tamaño, giro y módulos. Ves el total al momento y pagas solo lo que agregas.' },
    { title: 'Paga y empieza', text: 'Al aprobarse el pago se crea tu negocio y se activan las plantillas de tu plan.' },
  ];

  function clearFilters() {
    searchQuery = '';
    onlyMine = false;
    filterSide = 'all';
    filterSurface = 'all';
    filterCategory = 'all';
  }

</script>

<svelte:window onpopstate={fromUrl} />

{#snippet miniCard(t: (typeof templates)[number])}
  {@const cat = categoryOf(t.id)}
  {@const Icon = cat.icon}
  <button type="button" class="mini" tabindex="-1" onclick={() => launch(t as any)}>
    <span class="mini-top">
      <span class="tile {cat.id}"><Icon size={15} /></span>
      <span class="mini-meta"><span class="cat-name {cat.id}">{cat.title}</span> · {t.surface === 'phone' ? 'Teléfono' : 'Web'}</span>
    </span>
    <span class="mini-title">{t.name}</span>
    <span class="mini-go">{('studio' in t && (t as any).studio) ? 'Personalizar' : 'Probar'} <ArrowRight size={13} /></span>
  </button>
{/snippet}

{#snippet navBar(inPlan = false, inAccount = false)}
  <header class="nav">
    <div class="wrap nav-row">
      <span class="brand"><img class="mark" src="/logo_sinfondo-96.png" width="34" height="34" alt="" /><span class="brand-name">OmniServ</span> <span class="brand-sub">{inAccount ? 'Mi cuenta' : inPlan ? 'Arma tu plan' : 'Plantillas'}</span></span>
      {#if inAccount}
        <span></span>
      {:else if inPlan}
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
          <button type="button" onclick={() => scrollToId('como-funciona')}>Cómo funciona</button>
        </nav>
      {/if}
      <div class="nav-actions">
        <button type="button" class="theme" onclick={toggleTheme} aria-label={theme === 'dark' ? 'Cambiar a tema claro' : 'Cambiar a tema oscuro'} title={theme === 'dark' ? 'Tema claro' : 'Tema oscuro'}>
          <span class="ico" class:on={theme === 'light'}><Sun size={19} /></span>
          <span class="ico" class:on={theme === 'dark'}><Moon size={19} /></span>
        </button>
        {#if sesion.profile}
          <button type="button" class="avatar" onclick={() => go('?cuenta')} title="{sesion.profile.name} · Mi cuenta" aria-label="Mi cuenta ({sesion.profile.name})">
            {iniciales(sesion.profile.name)}
          </button>
        {:else if !inAccount}
          <button type="button" class="btn ghost" onclick={() => go('?cuenta')}><User size={16} /> Mi cuenta</button>
        {/if}
        {#if inPlan || inAccount}
          <button type="button" class="btn solid" onclick={() => showCatalog('all')}>Ver plantillas</button>
        {:else}
          <button type="button" class="btn solid" onclick={openPlan}>Arma tu plan</button>
        {/if}
      </div>
    </div>
  </header>
{/snippet}

{#if negocioId}
  <PlantillaNegocio templateId={negocioId} onBack={back} />
{:else if activeView === 'arma-tu-plan'}
  <!-- "Arma tu plan" lleva el mismo menú que la galería, fijo arriba. -->
  {#if !embed}<div class="gal os-theme nav-shell" class:switching data-theme={theme}>{@render navBar(true)}</div>{/if}
  {#await previews['arma-tu-plan']()}
    <div class="loading" role="status" aria-label="Cargando plan"><span></span></div>
  {:then { default: Contratar }}
    <Contratar {theme} {switching} />
  {/await}
{:else if activeView === 'cuenta'}
  <div class="gal os-theme nav-shell" class:switching data-theme={theme}>{@render navBar(false, true)}</div>
  {#await previews.cuenta()}
    <div class="loading" role="status" aria-label="Cargando tu cuenta"><span></span></div>
  {:then { default: Cuenta }}
    <Cuenta {theme} {switching} />
  {/await}
{:else if activeView !== 'catalog'}
  {#await previews[activeView]()}
    <div class="loading" role="status" aria-label="Cargando plantilla"><span></span></div>
  {:then { default: Preview }}
    <Preview onBack={back} />
  {/await}
{:else}
  <div class="gal os-theme" class:switching data-theme={theme}>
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
        <p class="kicker enter" style="--d:0ms">{counts.total} plantillas · módulos desde {fromMonthly}/mes</p>
        <h1 class="enter" style="--d:60ms">Plantillas listas para tu negocio.</h1>
        <p class="lede enter" style="--d:120ms">Pruébalas con datos de ejemplo y actívalas con tu plan.</p>
        <ul class="facts enter" style="--d:180ms">
          <li><svg viewBox="0 0 24 24" aria-hidden="true"><path d={mdiCursorDefaultClickOutline} /></svg>Pruébalas sin registrarte</li>
          <li><svg viewBox="0 0 24 24" aria-hidden="true"><path d={mdiPuzzleOutline} /></svg>Pagas solo lo que usas</li>
          <li><svg viewBox="0 0 24 24" aria-hidden="true"><path d={mdiLightningBoltOutline} /></svg>Se activa al pagar</li>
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
          {#if sesion.profile && mineCount > 0}
            <button type="button" class="mine-toggle" aria-pressed={onlyMine} onclick={() => (onlyMine = !onlyMine)}>
              <BadgeCheck size={16} aria-hidden="true" /> Tuyas <span class="mine-n">{mineCount}</span>
            </button>
          {/if}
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
              {@const mine = isMine(t.id)}
              <li class:with-acts={onlyMine && mine} animate:flip={{ duration: ms(260) }} in:fade={{ duration: ms(180) }}>
                <button type="button" class="card" data-id={t.id} use:originFill onclick={() => launch(t as any)}>
                  <span class="card-ring" aria-hidden="true"></span>
                  <span class="card-stage {cat.id}">
                    <span class="card-side">{t.side === 'negocio' ? 'Para tu negocio' : 'Para tus clientes'}</span>
                    {#if mine}
                      <span class="card-mine"><BadgeCheck size={13} aria-hidden="true" /> Tuya</span>
                    {:else if masVendidas.includes(t.id)}
                      <span class="card-hot" title="De las 3 más compradas"><Flame size={14} aria-hidden="true" /> Top {masVendidas.indexOf(t.id) + 1}<span class="sr-only"> en compras</span></span>
                    {/if}
                    <TemplateMockup id={t.id} surface={t.surface} />
                  </span>
                  <span class="card-info">
                    <span class="card-meta">
                      <span class="tile {cat.id}"><Icon size={14} aria-hidden="true" /></span>
                      <span class="cat-name {cat.id}">{cat.title}</span>
                      <span class="card-dev">
                        {#if t.surface === 'phone'}<Smartphone size={13} aria-hidden="true" /> Teléfono{:else}<Monitor size={13} aria-hidden="true" /> Web{/if}
                      </span>
                    </span>
                    <span class="card-title">{t.name}</span>
                    <span class="card-sum">{t.summary}</span>
                    <span class="card-plan">Se activa con <strong>{includedWith(t)}</strong></span>
                    <span class="card-go">{('studio' in t && (t as any).studio) ? 'Personalizar' : 'Probar plantilla'} <ArrowRight size={15} aria-hidden="true" /></span>
                  </span>
                </button>
                {#if onlyMine && mine}
                  {@const o = orderFor(t.id)}
                  <div class="mine-acts" aria-label="Usar {t.name}">
                    {#if t.side === 'consumidor'}
                      {#if o?.slug}
                        <a class="act" href="/?sitio={o.slug}" target="_blank" rel="noopener"><Globe size={15} /> Ver mi sitio</a>
                      {/if}
                      <a class="act" href="/?cuenta#dominio-{o?.id ?? ''}"><ExternalLink size={15} /> Dominio propio</a>
                      <p class="act-note">¿Tu propio dominio? Te lo conseguimos (cobro extra) o conectas el tuyo.</p>
                    {:else if t.surface === 'phone'}
                      {#if androidUrlFor(t.id)}
                        <a class="act" href={androidUrlFor(t.id)} download><Download size={15} /> App Android</a>
                      {:else}
                        <span class="act off" title="La app aún no está publicada"><Smartphone size={15} /> Android · en preparación</span>
                      {/if}
                      {#if windowsPorPlantilla}
                        <a class="act" href={exeDe(t.id, o)}><Download size={15} /> Windows (.exe)</a>
                      {/if}
                      {#if posUrl}<a class="act" href={posUrl} target="_blank" rel="noopener"><Monitor size={15} /> Abrir en web</a>{/if}
                    {:else}
                      {#if posUrl}<a class="act" href={posUrl} target="_blank" rel="noopener"><Monitor size={15} /> Abrir en web</a>{/if}
                      {#if o?.service_ids.includes('caja') || windowsPorPlantilla}
                        {#if exeDe(t.id, o)}
                          <a class="act" href={exeDe(t.id, o)}><Download size={15} /> Escritorio (Windows)</a>
                        {:else}
                          <span class="act off" title="El instalador aún no está publicado"><Download size={15} /> Windows · en preparación</span>
                        {/if}
                      {/if}
                      {#if androidUrlFor(t.id)}
                        <a class="act" href={androidUrlFor(t.id)} download><Smartphone size={15} /> Android</a>
                      {/if}
                    {/if}
                  </div>
                {/if}
              </li>
            {/each}
          </ul>
        {/if}
        {#if filtersOn && filteredTemplates.length > 0}
          <button type="button" class="clear" onclick={clearFilters}>Quitar filtros</button>
        {/if}
      </div>
    </section>

    <section class="how" id="como-funciona" aria-labelledby="como-title">
      <div class="wrap">
        <h2 id="como-title">Cómo funciona</h2>
        <ol class="steps">
          {#each steps as st, i (st.title)}
            <li>
              <span class="step-n" aria-hidden="true">{i + 1}</span>
              <h3>{st.title}</h3>
              <p>{st.text}</p>
            </li>
          {/each}
        </ol>
        <div class="how-cta">
          <button type="button" class="btn solid lg" onclick={openPlan}>Arma tu plan <ArrowRight size={18} /></button>
          <span class="how-note">Módulos desde {fromMonthly}/mes + IVA</span>
        </div>
      </div>
    </section>

    <footer class="foot">
      <div class="wrap foot-grid">
        <div class="foot-brand">
          <span class="brand"><img class="mark" src="/logo_sinfondo-96.png" width="28" height="28" alt="" /><span class="brand-name">OmniServ</span></span>
          <p>Plantillas y punto de venta para negocios de servicios y comercio.</p>
        </div>
        <nav class="foot-links" aria-label="Pie de página">
          <button type="button" class="link" onclick={() => showCatalog('all')}>Catálogo</button>
          <button type="button" class="link" onclick={() => scrollToId('como-funciona')}>Cómo funciona</button>
          <button type="button" class="link" onclick={openPlan}>Arma tu plan</button>
          <a class="link" href="/primeros-pasos">Descargas y primeros pasos</a>
        </nav>
        <div class="foot-copy">
          <span>© {new Date().getFullYear()} OmniServ</span>
          <nav class="foot-legal" aria-label="Legal">
            <a href="/terminos">Términos de uso</a>
            <a href="/privacidad">Aviso de privacidad</a>
            <a href="/cookies">Cookies</a>
          </nav>
        </div>
      </div>
    </footer>
  </div>
{/if}

<style>
  /* Colores, radios y movimiento vienen de lib/theme.css (compartido con Arma tu plan). */
  .gal { min-height: 100vh; }
  .wrap { width: min(1200px, 100% - 48px); margin-inline: auto; }
  /* Solo la barra, fija arriba del plan. */
  .gal.nav-shell { min-height: 0; position: sticky; top: 0; z-index: 50; }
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
  .gal[data-theme='dark'] .mark { filter: invert(1); }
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
  .mini-top { display: flex; align-items: center; gap: 4px; }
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
  .hero-copy > * { pointer-events: auto; max-width: 40rem; }
  .kicker { margin: 0 0 18px; font-size: 0.85rem; font-weight: 600; color: var(--accent); letter-spacing: 0.01em; }
  h1 { margin: 0; font-size: clamp(2.2rem, 4.4vw, 3.7rem); line-height: 1.05; letter-spacing: -0.035em; font-weight: 750; text-wrap: balance; }
  .lede { margin: 20px 0 0; font-size: 1.08rem; line-height: 1.6; color: var(--ink-2); text-wrap: pretty; }
  .facts { display: flex; flex-wrap: wrap; row-gap: 10px; margin: 30px 0 0; padding: 0; list-style: none; }
  .facts li { display: inline-flex; align-items: center; gap: 8px; padding: 0 14px; border-left: 1px solid var(--line-2); font-size: 0.9rem; color: var(--ink-2); }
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
  .grid li.with-acts { flex-direction: column; gap: 10px; }
  .mine-acts { display: flex; flex-wrap: wrap; gap: 8px; }
  .act {
    display: inline-flex; align-items: center; gap: 6px; min-height: 38px; padding: 0 12px; border-radius: 10px;
    font-size: 0.85rem; font-weight: 600; text-decoration: none; color: var(--ink); background: var(--surface); border: 1px solid var(--line-2);
  }
  a.act:hover { border-color: var(--ink); }
  .act.off { color: var(--ink-3); border-style: dashed; cursor: default; }
  .act-note { flex-basis: 100%; margin: 0; font-size: 0.78rem; color: var(--ink-3); }
  .card-mine {
    position: absolute; top: 12px; right: 12px; z-index: 1; display: inline-flex; align-items: center; gap: 4px;
    padding: 4px 9px 4px 7px; border-radius: 999px; font-size: 0.72rem; font-weight: 700; color: var(--t-green); background: var(--t-green-bg);
  }
  .mine-toggle {
    display: inline-flex; align-items: center; gap: 6px; min-height: 40px; padding: 0 12px; border-radius: 999px; cursor: pointer;
    font: inherit; font-size: 0.9rem; font-weight: 600; color: var(--ink-2); background: transparent; border: 1px solid var(--line-2);
  }
  .mine-toggle[aria-pressed='true'] { color: var(--solid-ink); background: var(--solid-bg); border-color: var(--solid-bg); }
  .mine-n { font-size: 0.75rem; padding: 1px 7px; border-radius: 999px; background: var(--hover); }
  .mine-toggle[aria-pressed='true'] .mine-n { background: rgba(255, 255, 255, 0.18); }
  .avatar {
    width: 38px; height: 38px; border-radius: 50%; border: 0; cursor: pointer; display: grid; place-items: center;
    font: inherit; font-size: 0.85rem; font-weight: 800; letter-spacing: 0.02em; color: var(--solid-ink); background: var(--solid-bg);
  }
  .avatar:hover { box-shadow: 0 0 0 3px var(--hover); }
  .avatar:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
  .nav-actions .btn.ghost { display: inline-flex; align-items: center; gap: 6px; }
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
  .card-stage.digital { --tint: var(--t-teal); }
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
  .card-meta { display: flex; align-items: center; gap: 4px; font-size: 0.8rem; font-weight: 600; color: var(--ink-2); }
  .card-meta .tile { width: auto; height: auto; }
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
  .mini .tile { width: auto; height: auto; }
  .tile.comercio { color: var(--t-blue); }
  .tile.servicios { color: var(--t-green); }
  .tile.ventas { color: var(--t-amber); }
  .tile.digital { color: var(--t-teal); }
  /* El nombre de la categoría lleva el mismo color que su ícono. */
  .cat-name.comercio { color: var(--t-blue); }
  .cat-name.servicios { color: var(--t-green); }
  .cat-name.ventas { color: var(--t-amber); }
  .cat-name.digital { color: var(--t-teal); }

  .empty { display: grid; justify-items: start; gap: 12px; padding: 32px 0; color: var(--ink-2); }
  .empty p { margin: 0; }
  .clear, .link {
    display: inline-flex; align-items: center; gap: 6px; margin-top: 20px; padding: 0; border: 0; background: none;
    font-family: inherit; font-weight: 600; font-size: 0.9rem; color: var(--accent); cursor: pointer;
    background-image: linear-gradient(currentColor, currentColor); background-size: 0 1px; background-repeat: no-repeat; background-position: 0 100%;
    transition: background-size 220ms var(--ease);
  }
  .clear:hover, .link:hover { background-size: 100% 1px; }

  .card-plan {
    font-size: 0.82rem; line-height: 1.4; color: var(--ink-3);
    /* Separador punteado entre la descripción y "Se activa con". */
    margin-top: 4px; padding-top: 8px; border-top: 1px dashed var(--line-2);
    display: -webkit-box; -webkit-line-clamp: 1; line-clamp: 1; -webkit-box-orient: vertical; overflow: hidden;
  }
  .card-plan strong { font-weight: 600; color: var(--ink-2); }

  /* Cómo funciona */
  .how { padding: clamp(56px, 8vw, 96px) 0; border-top: 1px solid var(--line); scroll-margin-top: 64px; }
  .steps { list-style: none; margin: 28px 0 0; padding: 0; display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 20px; }
  .steps li { padding: 24px; background: var(--surface); border: 1px solid var(--line); border-radius: var(--r); box-shadow: var(--soft-shadow); }
  .step-n {
    display: inline-grid; place-items: center; width: 32px; height: 32px; border-radius: 999px;
    background: var(--t-blue-bg); color: var(--t-blue); font-weight: 700; font-variant-numeric: tabular-nums;
  }
  .steps h3 { margin: 16px 0 6px; font-size: 1.05rem; font-weight: 680; letter-spacing: -0.015em; }
  .steps p { margin: 0; font-size: 0.92rem; line-height: 1.55; color: var(--ink-2); }
  .how-cta { display: flex; flex-wrap: wrap; align-items: center; gap: 16px; margin-top: 32px; }
  .how-note { font-size: 0.9rem; color: var(--ink-3); }

  .foot { padding: 36px 0 28px; border-top: 1px solid var(--line); font-size: 0.88rem; color: var(--ink-3); }
  .foot-grid { display: grid; grid-template-columns: 1fr auto; gap: 20px 32px; align-items: start; }
  .foot-brand p { margin: 10px 0 0; max-width: 34ch; line-height: 1.5; }
  .foot-brand .brand { color: var(--ink); }
  .foot-links { display: flex; flex-wrap: wrap; gap: 4px 24px; }
  .foot .link { margin-top: 0; min-height: 44px; }
  .foot-copy { grid-column: 1 / -1; display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 8px 24px; margin: 8px 0 0; padding-top: 20px; border-top: 1px solid var(--line); }
  .foot-legal { display: flex; flex-wrap: wrap; gap: 4px 20px; }
  .foot-legal a { display: inline-flex; align-items: center; min-height: 44px; color: var(--ink-3); text-decoration: none; }
  .foot-legal a:hover { color: var(--ink); text-decoration: underline; }
  .foot-legal a:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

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
    .kicker { font-size: 0.95rem; }
    h1 { font-size: clamp(2.5rem, 6.4vw, 3.6rem); line-height: 1.04; }
    .lede { font-size: 1.15rem; line-height: 1.55; }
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
      font-size: 0.98rem; gap: 11px; color: var(--ink);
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
    .steps { grid-template-columns: 1fr; gap: 14px; }
    .foot-grid { grid-template-columns: 1fr; }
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
    h1 { font-size: 2.3rem; }
    .lede { font-size: 1.08rem; }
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
