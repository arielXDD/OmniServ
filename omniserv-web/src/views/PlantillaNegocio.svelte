<script module lang="ts">
  /** Tarjetas del apartado Negocio. Las dos galerías importan esta lista. */
  export const negocioStudioCards = [
    {
      id: 'cobro-piso',
      name: 'Caja en el piso',
      side: 'negocio' as const,
      surface: 'phone' as const,
      summary: 'Cobro de mostrador en el teléfono: efectivo, tarjeta y fiado, con el total siempre a la vista.',
      planIncluded: 'Módulo Caja',
      features: ['Total grande para enseñarlo al cliente', 'Efectivo, tarjeta y fiado', 'Propina opcional', 'Logo y foto del local'],
      badge: 'TELÉFONO',
      studio: true,
    },
    {
      id: 'agenda-staff',
      name: 'Agenda del personal',
      side: 'negocio' as const,
      surface: 'phone' as const,
      summary: 'El día de cada persona: siguiente cita, llegada y huecos, en la palma de la mano.',
      planIncluded: 'Módulo Agenda',
      features: ['Siguiente cita en grande', 'Marcar llegada o listo', 'Huecos del día', 'Nombre y foto del local'],
      badge: 'TELÉFONO',
      studio: true,
    },
    {
      id: 'ruta-reparto',
      name: 'Ruta de reparto',
      side: 'negocio' as const,
      surface: 'phone' as const,
      summary: 'Paradas del día, qué llevar y qué ya se entregó, pensada para quien va en la calle.',
      planIncluded: 'Módulo Pedidos',
      features: ['Paradas en orden', 'Marcar entregado', 'Notas de la puerta', 'Logo en la ruta'],
      badge: 'TELÉFONO',
      studio: true,
    },
    {
      id: 'cocina-mano',
      name: 'Comanda de cocina',
      side: 'negocio' as const,
      surface: 'phone' as const,
      summary: 'Tickets de cocina en el teléfono: en preparación, listo y pasado a mesa.',
      planIncluded: 'Módulo Mostrador',
      features: ['Tickets por mesa', 'Pasar de estado', 'Notas del platillo', 'Tiempo en cola'],
      badge: 'TELÉFONO',
      studio: true,
    },
    {
      id: 'corte-turno',
      name: 'Corte de turno',
      side: 'negocio' as const,
      surface: 'phone' as const,
      summary: 'El encargado cuenta el cajón, compara con el sistema y deja la diferencia anotada.',
      planIncluded: 'Módulo Caja',
      features: ['Efectivo esperado', 'Conteo del cajón', 'Diferencia', 'Firma del turno'],
      badge: 'TELÉFONO',
      studio: true,
    },
    {
      id: 'tablero-dueno',
      name: 'Tablero del día',
      side: 'negocio' as const,
      surface: 'web' as const,
      summary: 'Lo que el dueño mira al abrir: vendido hoy, tickets abiertos y lo que se está acabando.',
      planIncluded: 'Módulo Reportes',
      features: ['Venta del día', 'Tickets abiertos', 'Stock bajo', 'Comparar con ayer'],
      badge: 'WEB',
      studio: true,
    },
    {
      id: 'compras-prov',
      name: 'Compras y proveedores',
      side: 'negocio' as const,
      surface: 'web' as const,
      summary: 'Pedidos a proveedores, qué ya llegó y qué sigue en camino.',
      planIncluded: 'Módulo Compras',
      features: ['Órdenes abiertas', 'Marcar recibido', 'Proveedor y fecha', 'Total de la orden'],
      badge: 'WEB',
      studio: true,
    },
    {
      id: 'personal-turnos',
      name: 'Personal y turnos',
      side: 'negocio' as const,
      surface: 'web' as const,
      summary: 'Quién entra hoy, en qué horario y en qué lugar del negocio.',
      planIncluded: 'Usuarios del plan',
      features: ['Semana visible', 'Turno de mañana o tarde', 'Lugar asignado', 'Quién falta'],
      badge: 'WEB',
      studio: true,
    },
    {
      id: 'listas-precio',
      name: 'Listas de precios',
      side: 'negocio' as const,
      surface: 'web' as const,
      summary: 'Precio de mostrador y de mayoreo en la misma hoja, para corregirlo sin salir del escritorio.',
      planIncluded: 'Módulo Listas de precios',
      features: ['Precio de mostrador', 'Precio de mayoreo', 'Editar un precio', 'Margen visible'],
      badge: 'WEB',
      studio: true,
    },
    {
      id: 'conteo-escritorio',
      name: 'Conteos y mermas',
      side: 'negocio' as const,
      surface: 'web' as const,
      summary: 'Lo que dice el sistema contra lo contado en anaquel, con la diferencia a la vista.',
      planIncluded: 'Módulo Conteos',
      features: ['Existencia del sistema', 'Conteo físico', 'Diferencia', 'Motivo de merma'],
      badge: 'WEB',
      studio: true,
    },
  ];
</script>

<script lang="ts">
  import { studioFonts, studioPalettes, migrateLook, LOOK_REV } from '../lib/studioLook';
  import {
    ArrowLeft,
    RotateCcw,
    Sliders,
    Type,
    Palette,
    Layout,
    CheckSquare,
    Image,
    Sparkles,
    Smartphone,
    Monitor,
    Building2,
    Check,
    Plus,
    Minus,
    CheckCircle2,
    Receipt,
    Clock,
    DollarSign,
    Calendar,
    Truck,
    Utensils,
    Layers,
    Tag,
    Trash2,
  } from 'lucide-svelte';
  import EditorTabs from '../lib/EditorTabs.svelte';

  // En celular y tablet: se ve la vista previa o el editor, uno a la vez.
  let editorTab = $state<'preview' | 'edit'>('preview');

  let { templateId, onBack }: { templateId: string; onBack: () => void } = $props();

  type Mode = 'foco' | 'lista' | 'tablero';
  type Look = {
    font: string;
    palette: string;
    ink: string;
    paper: string;
    accent: string;
    radius: number;
    mode: Mode;
    businessName: string;
    tagline: string;
    logo: string;
    cover: string;
    features: Record<string, boolean>;
  };

  // Las mismas fuentes y paletas que el resto de las plantillas (lib/studioLook.ts).
  const fonts = studioFonts;
  const palettes = studioPalettes;

  const featureCatalog: Record<string, { id: string; label: string }[]> = {
    'cobro-piso': [
      { id: 'efectivo', label: 'Efectivo' },
      { id: 'tarjeta', label: 'Tarjeta' },
      { id: 'fiado', label: 'Fiado' },
      { id: 'propina', label: 'Propina' },
    ],
    'agenda-staff': [
      { id: 'siguiente', label: 'Siguiente cita' },
      { id: 'llegada', label: 'Marcar llegada' },
      { id: 'huecos', label: 'Huecos del día' },
    ],
    'ruta-reparto': [
      { id: 'orden', label: 'Orden de paradas' },
      { id: 'entregado', label: 'Marcar entregado' },
      { id: 'puerta', label: 'Nota de la puerta' },
    ],
    'cocina-mano': [
      { id: 'mesa', label: 'Número de mesa' },
      { id: 'estado', label: 'Cambiar estado' },
      { id: 'nota', label: 'Nota del platillo' },
      { id: 'tiempo', label: 'Minutos en cola' },
    ],
    'corte-turno': [
      { id: 'esperado', label: 'Efectivo esperado' },
      { id: 'cajon', label: 'Conteo del cajón' },
      { id: 'diferencia', label: 'Diferencia' },
      { id: 'firma', label: 'Nombre del turno' },
    ],
    'tablero-dueno': [
      { id: 'venta', label: 'Venta del día' },
      { id: 'abiertos', label: 'Tickets abiertos' },
      { id: 'stock', label: 'Stock bajo' },
      { id: 'ayer', label: 'Comparar con ayer' },
    ],
    'compras-prov': [
      { id: 'ordenes', label: 'Órdenes abiertas' },
      { id: 'recibido', label: 'Marcar recibido' },
      { id: 'fecha', label: 'Fecha prometida' },
      { id: 'total', label: 'Total de la orden' },
    ],
    'personal-turnos': [
      { id: 'semana', label: 'Vista de la semana' },
      { id: 'horario', label: 'Mañana o tarde' },
      { id: 'lugar', label: 'Lugar asignado' },
      { id: 'falta', label: 'Quién falta' },
    ],
    'listas-precio': [
      { id: 'mostrador', label: 'Precio de mostrador' },
      { id: 'mayoreo', label: 'Precio de mayoreo' },
      { id: 'editar', label: 'Editar precio' },
      { id: 'margen', label: 'Margen' },
    ],
    'conteo-escritorio': [
      { id: 'sistema', label: 'Existencia del sistema' },
      { id: 'fisico', label: 'Conteo físico' },
      { id: 'diff', label: 'Diferencia' },
      { id: 'motivo', label: 'Motivo de merma' },
    ],
  };

  const defaults: Record<string, { business: string; tagline: string; font: string; palette: string; mode: Mode }> = {
    'cobro-piso': { business: 'Ferretería El Clavo', tagline: 'Caja 2 · Piso de venta', font: 'spacegrotesk', palette: 'omniserv', mode: 'lista' },
    'agenda-staff': { business: 'Barbería Norte', tagline: 'Citas de hoy · jueves', font: 'outfit', palette: 'indigo', mode: 'lista' },
    'ruta-reparto': { business: 'Abarrotes Ruta 7', tagline: 'Ruta de la mañana · 8:30', font: 'outfit', palette: 'emerald', mode: 'lista' },
    'cocina-mano': { business: 'Fonda La Mesa', tagline: 'Comandas en línea', font: 'fraunces', palette: 'amber', mode: 'lista' },
    'corte-turno': { business: 'Refaccionaria Vial', tagline: 'Corte del turno de la tarde', font: 'spacegrotesk', palette: 'violet', mode: 'foco' },
    'tablero-dueno': { business: 'Boutique Umbral', tagline: 'Así va el día', font: 'dmserif', palette: 'rose', mode: 'tablero' },
    'compras-prov': { business: 'Ferretería El Clavo', tagline: 'Pedidos y recepción', font: 'sans', palette: 'graphite', mode: 'lista' },
    'personal-turnos': { business: 'Barbería Norte', tagline: 'Turnos de la semana', font: 'outfit', palette: 'teal', mode: 'tablero' },
    'listas-precio': { business: 'Distribuidora Centro', tagline: 'Precios y márgenes', font: 'spacegrotesk', palette: 'omniserv', mode: 'lista' },
    'conteo-escritorio': { business: 'Farmacia Loma', tagline: 'Conteo y mermas', font: 'literata', palette: 'teal', mode: 'foco' },
  };

  function cardOf(id: string) {
    return negocioStudioCards.find((item) => item.id === id) ?? negocioStudioCards[0];
  }

  function fresh(id: string): Look {
    const base = defaults[id] ?? defaults['cobro-piso'];
    const palette = palettes.find((item) => item.id === base.palette) ?? palettes[0];
    const features: Record<string, boolean> = {};
    for (const feat of featureCatalog[id] ?? []) features[feat.id] = true;
    return {
      font: base.font,
      palette: palette.id,
      ink: palette.ink,
      paper: palette.paper,
      accent: palette.accent,
      radius: 10,
      mode: base.mode,
      businessName: base.business,
      tagline: base.tagline,
      logo: '',
      cover: '',
      features,
    };
  }

  const storageKey = (id: string) => `omniserv.plantilla-negocio.${id}`;

  function loadInitial(id: string): Look {
    try {
      const raw = localStorage.getItem(storageKey(id));
      if (!raw) return fresh(id);
      return migrateLook(JSON.parse(raw), fresh(id));
    } catch {
      return fresh(id);
    }
  }

  let look = $state<Look>(fresh('cobro-piso'));
  let imageError = $state('');

  $effect(() => {
    look = loadInitial(templateId);
  });

  function persist(next: Look) {
    try {
      localStorage.setItem(storageKey(templateId), JSON.stringify({ ...next, rev: LOOK_REV }));
    } catch {
      /* almacenamiento local lleno o no disponible */
    }
  }

  function patch(partial: Partial<Look>) {
    look = { ...look, ...partial };
    persist(look);
  }

  function applyPalette(id: string) {
    const p = palettes.find((item) => item.id === id);
    if (!p) return;
    patch({ palette: p.id, ink: p.ink, paper: p.paper, accent: p.accent });
  }

  function toggleFeature(id: string) {
    const current = look.features[id] !== false;
    patch({ features: { ...look.features, [id]: !current } });
  }

  function onImage(kind: 'logo' | 'cover', file?: File) {
    imageError = '';
    if (!file) return;
    if (file.size > 1_500_000) {
      imageError = 'La imagen debe pesar menos de 1.5 MB para guardarse en la plantilla.';
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      if (typeof reader.result === 'string') {
        patch(kind === 'logo' ? { logo: reader.result } : { cover: reader.result });
      }
    };
    reader.readAsDataURL(file);
  }

  function resetLook() {
    localStorage.removeItem(storageKey(templateId));
    look = fresh(templateId);
  }

  const card = $derived(cardOf(templateId));
  const fontFamily = $derived(fonts.find((item) => item.id === look.font)?.family ?? fonts[0].family);
  const on = (id: string) => look.features[id] !== false;
  const money = (cents: number) =>
    new Intl.NumberFormat('es-MX', { style: 'currency', currency: 'MXN' }).format(cents / 100);

  // ── Datos de ejemplo de cada app ──────────────────────────────────────────
  // Caja en el piso
  let lines = $state([
    { id: 'clavo', name: 'Clavo de acero 2"', qty: 2, cents: 1800 },
    { id: 'cinta', name: 'Cinta de aislar', qty: 1, cents: 4600 },
    { id: 'disco', name: 'Disco de corte 4½"', qty: 1, cents: 2500 },
  ]);
  const saleTotal = $derived(lines.reduce((sum, line) => sum + line.cents * line.qty, 0));
  let payMethod = $state<'efectivo' | 'tarjeta' | 'fiado'>('efectivo');
  let tip = $state(false);
  let charged = $state(false);
  const toCharge = $derived(saleTotal + (tip && on('propina') ? Math.round(saleTotal * 0.1) : 0));
  function stepLine(id: string, d: number) {
    lines = lines.map((l) => (l.id === id ? { ...l, qty: l.qty + d } : l)).filter((l) => l.qty > 0);
    charged = false;
  }

  // Agenda del personal
  const visits = [
    { time: '10:00', end: '10:40', who: 'Mara Solís', what: 'Corte y peinado' },
    { time: '10:45', end: '11:20', who: 'Iván Cruz', what: 'Afeitado con navaja' },
    { time: '11:30', end: '12:10', who: '', what: 'Hora libre' },
    { time: '12:15', end: '13:30', who: 'Elena Paz', what: 'Tratamiento y color' },
    { time: '14:00', end: '14:40', who: 'Jorge Lara', what: 'Corte clásico' },
  ];
  let arrived = $state<Record<string, boolean>>({ '10:00': true });
  const nextVisit = $derived(visits.find((v) => v.who && !arrived[v.time]));

  // Ruta de reparto
  const stops = [
    { id: '1', who: 'Doña Lupe Martínez', where: 'Av. Morelos, Centro', note: 'Tocar el timbre blanco del zaguán', items: 4, eta: '8:50' },
    { id: '2', who: 'Taller Díaz', where: 'Parque Industrial Sur', note: 'Entregar en recepción con firma', items: 12, eta: '9:25' },
    { id: '3', who: 'Casa Familia Herrera', where: 'Loma Verde', note: 'Preguntar por Raúl', items: 6, eta: '10:05' },
    { id: '4', who: 'Cocina Económica Tere', where: 'Mercado Juárez', note: 'Dejar con la encargada', items: 9, eta: '10:40' },
  ];
  let doneStops = $state<Record<string, boolean>>({ '1': true });
  const currentStop = $derived(stops.find((st) => !doneStops[st.id]));
  const doneCount = $derived(stops.filter((st) => doneStops[st.id]).length);

  // Comandas de cocina
  const tickets = [
    { id: '12', table: 'Mesa 4', dish: 'Caldo de res', extra: '2 aguas frescas', note: 'Sin cilantro ni cebolla', min: 6 },
    { id: '13', table: 'Mesa 1', dish: 'Huevos al gusto', extra: 'Frijoles y café', note: 'Tortillas bien doradas', min: 2 },
    { id: '14', table: 'Para llevar', dish: '3 tacos de asada', extra: '', note: 'Salsa verde aparte', min: 11 },
    { id: '15', table: 'Mesa 7', dish: 'Enchiladas suizas', extra: 'Agua de horchata', note: '', min: 9 },
  ];
  const ticketFlow = ['En cola', 'En fuego', 'Listo'] as const;
  let ticketState = $state<Record<string, number>>({ '12': 1, '13': 2, '14': 0, '15': 1 });

  // Corte de turno: conteo por denominación
  const denoms = [1000, 500, 200, 100, 50, 20, 10, 5, 1];
  let denomCount = $state<Record<number, number>>({ 1000: 0, 500: 2, 200: 2, 100: 2, 50: 4, 20: 0, 10: 0, 5: 0, 1: 0 });
  const expectedCash = 186000;
  const counted = $derived(denoms.reduce((s, d) => s + d * (denomCount[d] ?? 0), 0) * 100);
  let signed = $state(false);

  // Tablero del día: ventas por hora (hoy y ayer) en pesos
  const hourly = { hours: ['10', '11', '12', '13', '14', '15', '16', '17'], today: [820, 1450, 2310, 1980, 2640, 1720, 1150, 770], yesterday: [600, 1100, 1700, 1650, 1900, 1300, 900, 650] };
  const topProducts = [
    { name: 'Camisa de lino', units: 9, cents: 405000 },
    { name: 'Pantalón chino', units: 6, cents: 354000 },
    { name: 'Cinturón de piel', units: 7, cents: 168000 },
  ];
  function spark(values: number[], w = 560, h = 120) {
    const max = Math.max(...hourly.today, ...hourly.yesterday);
    return values.map((v, i) => `${(i / (values.length - 1)) * w},${h - (v / max) * (h - 8) - 4}`).join(' ');
  }

  // Compras y proveedores
  const orders = [
    { id: 'OC-1082', who: 'Aceros del Norte', what: 'Varilla, alambre y clavo', when: 'Mañana, 9:00', total: 428000, open: true, lines: 6 },
    { id: 'OC-1083', who: 'Pinturas Lima', what: 'Vinílica y esmalte', when: 'Viernes, 14:00', total: 96000, open: true, lines: 3 },
    { id: 'OC-1084', who: 'Eléctricos del Bajío', what: 'Cable THW y contactos', when: 'Lunes, 10:00', total: 212000, open: true, lines: 8 },
    { id: 'OC-1081', who: 'Tornillería Sur', what: 'Tornillo y taquete', when: 'Ayer', total: 154000, open: false, lines: 5 },
  ];
  let received = $state<Record<string, boolean>>({});

  // Personal y turnos: rol semanal (M mañana, T tarde, D descanso, F falta)
  const weekDays = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  const todayIdx = 3;
  const roster = [
    { name: 'Ana Gómez', place: 'Caja principal', days: ['M', 'M', 'M', 'M', 'M', 'T', 'D'] },
    { name: 'Luis Morales', place: 'Piso de venta', days: ['T', 'T', 'D', 'T', 'T', 'M', 'M'] },
    { name: 'Rosa Del Valle', place: 'Almacén', days: ['M', 'M', 'M', 'F', 'M', 'D', 'D'] },
    { name: 'Hugo Ramos', place: 'Atención a clientes', days: ['D', 'T', 'T', 'M', 'T', 'T', 'M'] },
  ];
  const shiftName: Record<string, string> = { M: 'Mañana', T: 'Tarde', D: 'Descanso', F: 'Faltó' };

  // Listas de precios: costo y precio en centavos
  let priceRows = $state([
    { sku: 'CLV-2', name: 'Clavo de acero 2", kg', cost: 3400, price: 4800 },
    { sku: 'CNT-19', name: 'Cinta de aislar 19 mm', cost: 2900, price: 4600 },
    { sku: 'FOC-9', name: 'Foco LED 9 W', cost: 2100, price: 3200 },
    { sku: 'TUB-CP', name: 'Tubo de cobre ½", tramo', cost: 6200, price: 8900 },
  ]);
  const margin = (r: { cost: number; price: number }) => Math.round(((r.price - r.cost) / r.price) * 100);

  // Conteos y mermas
  let counts = $state([
    { name: 'Paracetamol 500 mg, caja con 20', system: 24, physical: 22, cost: 3800 },
    { name: 'Venda elástica 10 cm', system: 11, physical: 11, cost: 2400 },
    { name: 'Alcohol antiséptico 1 L', system: 8, physical: 6, cost: 5200 },
    { name: 'Suero oral 625 ml', system: 30, physical: 27, cost: 2100 },
  ]);
  const lossCents = $derived(counts.reduce((s, r) => s + Math.max(0, r.system - r.physical) * r.cost, 0));
  let lossReason = $state('Caducidad');
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,560;9..144,680&family=Literata:opsz,wght@7..72,560;7..72,680&family=Newsreader:opsz,wght@6..72,500;6..72,650&family=Outfit:wght@500;700&family=Space+Grotesk:wght@500;700&family=DM+Serif+Display&display=swap" />
</svelte:head>

<div class="studio-wrapper">
  <!-- Barra Superior OmniServ -->
  <header class="studio-topbar">
    <div class="topbar-left">
      <button type="button" class="btn-topbar-back" onclick={onBack}>
        <ArrowLeft size={16} />
        <span>Plantillas</span>
      </button>
      <div class="separator-v"></div>
      <div class="template-meta">
        <span class="badge-surface {card.surface}">
          {#if card.surface === 'phone'}<Smartphone size={13} />{:else}<Monitor size={13} />{/if}
          {card.surface === 'phone' ? 'Teléfono' : 'Web'}
        </span>
        <h1 class="template-title">{card.name}</h1>
      </div>
    </div>
    <div class="topbar-right">
      <span class="tag-plan-included">
        <Building2 size={13} />
        <span>{card.planIncluded}</span>
      </span>
      <button type="button" class="btn-reset-studio" onclick={resetLook} title="Restablecer valores predeterminados">
        <RotateCcw size={14} />
        <span>Restablecer</span>
      </button>
    </div>
  </header>

  <EditorTabs bind:tab={editorTab} />

  <div class="studio-body" data-tab={editorTab}>
    <!-- Panel de Personalización Neo-Brutalist -->
    <aside class="customizer-panel">
      <div class="panel-section-head">
        <div class="panel-icon-badge">
          <Sliders size={16} />
        </div>
        <div>
          <h2>Personalizar</h2>
          <p class="panel-sub">Los cambios se ven al momento en la vista previa.</p>
        </div>
      </div>

      <!-- Datos del Negocio -->
      <div class="custom-card">
        <h3 class="custom-title"><Building2 size={14} /> Identidad</h3>
        <div class="field-block">
          <label for="input-biz-name">Nombre del negocio</label>
          <input
            id="input-biz-name"
            class="omni-input"
            value={look.businessName}
            maxlength="48"
            oninput={(e) => patch({ businessName: (e.currentTarget as HTMLInputElement).value })}
            placeholder="Ej. Mi Negocio Store"
          />
        </div>
        <div class="field-block">
          <label for="input-biz-tagline">Subtítulo</label>
          <input
            id="input-biz-tagline"
            class="omni-input"
            value={look.tagline}
            maxlength="48"
            oninput={(e) => patch({ tagline: (e.currentTarget as HTMLInputElement).value })}
            placeholder="Ej. Sucursal Centro · Caja 1"
          />
        </div>
        <div class="field-block file-group">
          <label for="input-biz-logo">Logo</label>
          <div class="file-row">
            <input
              id="input-biz-logo"
              type="file"
              accept="image/*"
              class="omni-file"
              onchange={(e) => onImage('logo', (e.currentTarget as HTMLInputElement).files?.[0])}
            />
            {#if look.logo}
              <button type="button" class="btn-delete-img" onclick={() => patch({ logo: '' })} title="Quitar logo">
                <Trash2 size={14} />
              </button>
            {/if}
          </div>
        </div>
        <div class="field-block file-group">
          <label for="input-biz-cover">Imagen de portada</label>
          <div class="file-row">
            <input
              id="input-biz-cover"
              type="file"
              accept="image/*"
              class="omni-file"
              onchange={(e) => onImage('cover', (e.currentTarget as HTMLInputElement).files?.[0])}
            />
            {#if look.cover}
              <button type="button" class="btn-delete-img" onclick={() => patch({ cover: '' })} title="Quitar imagen">
                <Trash2 size={14} />
              </button>
            {/if}
          </div>
        </div>
        {#if imageError}<p class="field-error">{imageError}</p>{/if}
      </div>

      <!-- Tipografías -->
      <div class="custom-card">
        <h3 class="custom-title"><Type size={14} /> Tipografía</h3>
        <div class="choices-grid">
          {#each fonts as font (font.id)}
            <button
              type="button"
              class="choice-btn"
              class:on={look.font === font.id}
              style:font-family={font.family}
              onclick={() => patch({ font: font.id })}
            >
              {#if look.font === font.id}<Check size={13} />{/if}
              <span>{font.label}</span>
            </button>
          {/each}
        </div>
      </div>

      <!-- Paletas de Color -->
      <div class="custom-card">
        <h3 class="custom-title"><Palette size={14} /> Colores</h3>
        <div class="palettes-grid">
          {#each palettes as palette (palette.id)}
            <button
              type="button"
              class="palette-btn"
              class:on={look.palette === palette.id}
              onclick={() => applyPalette(palette.id)}
              title={palette.label}
            >
              <div class="palette-swatch-box">
                <span class="swatch" style:background={palette.paper}></span>
                <span class="swatch" style:background={palette.ink}></span>
                <span class="swatch" style:background={palette.accent}></span>
              </div>
              <span class="palette-name">{palette.label}</span>
            </button>
          {/each}
        </div>
        <div class="custom-color-pickers">
          <span class="color-picker-label">Ajuste fino manual:</span>
          <div class="pickers-row">
            <label class="color-chip">
              <span>Texto</span>
              <input type="color" value={look.ink} oninput={(e) => patch({ palette: 'custom', ink: (e.currentTarget as HTMLInputElement).value })} />
            </label>
            <label class="color-chip">
              <span>Fondo</span>
              <input type="color" value={look.paper} oninput={(e) => patch({ palette: 'custom', paper: (e.currentTarget as HTMLInputElement).value })} />
            </label>
            <label class="color-chip">
              <span>Acento</span>
              <input type="color" value={look.accent} oninput={(e) => patch({ palette: 'custom', accent: (e.currentTarget as HTMLInputElement).value })} />
            </label>
          </div>
        </div>
      </div>

      <!-- Diseño y Bordes -->
      <div class="custom-card">
        <h3 class="custom-title"><Layout size={14} /> Distribución y Bordes</h3>
        <div class="field-subblock">
          <span class="field-sublabel">Modo de visualización:</span>
          <div class="choices-grid">
            <button type="button" class="choice-btn" class:on={look.mode === 'foco'} onclick={() => patch({ mode: 'foco' })}>
              {#if look.mode === 'foco'}<Check size={13} />{/if} Enfoque / POS
            </button>
            <button type="button" class="choice-btn" class:on={look.mode === 'lista'} onclick={() => patch({ mode: 'lista' })}>
              {#if look.mode === 'lista'}<Check size={13} />{/if} Lista Detallada
            </button>
            <button type="button" class="choice-btn" class:on={look.mode === 'tablero'} onclick={() => patch({ mode: 'tablero' })}>
              {#if look.mode === 'tablero'}<Check size={13} />{/if} Tablero Bento
            </button>
          </div>
        </div>
        <div class="field-subblock" style="margin-top: 10px;">
          <span class="field-sublabel">Bordes de tarjeta:</span>
          <div class="choices-grid">
            <button type="button" class="choice-btn" class:on={look.radius === 0} onclick={() => patch({ radius: 0 })}>
              {#if look.radius === 0}<Check size={13} />{/if} Recto (0px)
            </button>
            <button type="button" class="choice-btn" class:on={look.radius === 10} onclick={() => patch({ radius: 10 })}>
              {#if look.radius === 10}<Check size={13} />{/if} Suave (10px)
            </button>
            <button type="button" class="choice-btn" class:on={look.radius === 16} onclick={() => patch({ radius: 16 })}>
              {#if look.radius === 16}<Check size={13} />{/if} Curvo (16px)
            </button>
          </div>
        </div>
      </div>

      <!-- Módulos y Funciones Habilitadas -->
      <div class="custom-card">
        <h3 class="custom-title"><CheckSquare size={14} /> Funciones Activas</h3>
        <div class="checkbox-list">
          {#each featureCatalog[templateId] ?? [] as feat (feat.id)}
            <label class="checkbox-label" class:active={on(feat.id)}>
              <input type="checkbox" checked={on(feat.id)} onchange={() => toggleFeature(feat.id)} />
              <span class="checkbox-box">{#if on(feat.id)}✓{/if}</span>
              <span class="checkbox-text">{feat.label}</span>
            </label>
          {/each}
        </div>
      </div>
    </aside>

    <!-- Vista Previa / Canvas de la Plantilla -->
    <main class="preview-stage">
      <div class="preview-notice-bar">
        <span class="dot-live"></span>
        <span>Vista previa: los botones funcionan.</span>
      </div>

      <div
        class="canvas-frame"
        class:is-phone={card.surface === 'phone'}
        data-mode={look.mode}
        style:--ink={look.ink}
        style:--paper={look.paper}
        style:--accent={look.accent}
        style:--radius="{look.radius}px"
        style:--font={fontFamily}
      >
        <!-- Simulación marco de teléfono si aplica -->
        {#if card.surface === 'phone'}
          <div class="phone-status-notch">
            <span class="notch-time">09:41</span>
            <div class="notch-pill"></div>
            <span class="notch-icons">5G 100%</span>
          </div>
        {/if}

        <div class="canvas-content app-{templateId}">
          <header class="brandbar">
            {#if look.logo}
              <img class="brand-logo" src={look.logo} alt="Logo de {look.businessName}" />
            {:else}
              <span class="brand-mark" aria-hidden="true">{look.businessName.slice(0, 1) || 'O'}</span>
            {/if}
            <div class="brand-info">
              <strong>{look.businessName || 'Tu negocio'}</strong>
              <span>{look.tagline}</span>
            </div>
          </header>

          {#if look.cover}
            <img class="brand-cover" src={look.cover} alt="Portada del negocio" />
          {/if}

          {#if templateId === 'cobro-piso'}
            <!-- Caja en el piso: el total grande para enseñarlo, líneas con cantidad y método de pago. -->
            <section class="pos-total" aria-live="polite">
              <span class="eyebrow">{charged ? 'Cobrado' : 'Total a cobrar'}</span>
              <p class="pos-num">{money(toCharge)}</p>
              {#if on('propina')}
                <label class="pos-tip"><input type="checkbox" bind:checked={tip} /> Propina 10% · {money(Math.round(saleTotal * 0.1))}</label>
              {/if}
            </section>
            <ul class="pos-lines secondary">
              {#each lines as line (line.id)}
                <li>
                  <span class="pl-name">{line.name}<small>{money(line.cents)} c/u</small></span>
                  <span class="mini-step">
                    <button type="button" onclick={() => stepLine(line.id, -1)} aria-label="Quitar uno"><Minus size={13} /></button>
                    <output>{line.qty}</output>
                    <button type="button" onclick={() => stepLine(line.id, 1)} aria-label="Sumar uno"><Plus size={13} /></button>
                  </span>
                  <strong>{money(line.cents * line.qty)}</strong>
                </li>
              {/each}
            </ul>
            <div class="pos-methods" role="radiogroup" aria-label="Forma de pago">
              {#if on('efectivo')}<button type="button" role="radio" aria-checked={payMethod === 'efectivo'} onclick={() => (payMethod = 'efectivo')}><DollarSign size={18} />Efectivo</button>{/if}
              {#if on('tarjeta')}<button type="button" role="radio" aria-checked={payMethod === 'tarjeta'} onclick={() => (payMethod = 'tarjeta')}><Receipt size={18} />Tarjeta</button>{/if}
              {#if on('fiado')}<button type="button" role="radio" aria-checked={payMethod === 'fiado'} onclick={() => (payMethod = 'fiado')}><Tag size={18} />Fiado</button>{/if}
            </div>
            <button type="button" class="app-cta" class:done={charged} onclick={() => (charged = true)} disabled={saleTotal === 0}>
              {#if charged}<Check size={18} /> Venta registrada{:else}Cobrar {money(toCharge)}{/if}
            </button>

          {:else if templateId === 'agenda-staff'}
            <!-- Agenda: la siguiente cita arriba y el día como línea de tiempo. -->
            {#if on('siguiente') && nextVisit}
              <section class="next">
                <span class="eyebrow">Sigue · {nextVisit.time}</span>
                <strong>{nextVisit.who}</strong>
                <span>{nextVisit.what} · hasta {nextVisit.end}</span>
                {#if on('llegada')}
                  <button type="button" class="app-cta" onclick={() => (arrived = { ...arrived, [nextVisit.time]: true })}><Check size={17} /> Ya llegó</button>
                {/if}
              </section>
            {/if}
            <ol class="timeline">
              {#each visits as v (v.time)}
                {#if v.who || on('huecos')}
                  <li class:free={!v.who} class:in={arrived[v.time]} class:secondary={!v.who}>
                    <span class="tl-time">{v.time}</span>
                    <span class="tl-dot" aria-hidden="true"></span>
                    <span class="tl-body">
                      <strong>{v.who || 'Hueco libre'}</strong>
                      <small>{v.who ? v.what : `${v.time} a ${v.end}`}</small>
                    </span>
                    {#if arrived[v.time]}<span class="tl-tag">En silla</span>{/if}
                  </li>
                {/if}
              {/each}
            </ol>

          {:else if templateId === 'ruta-reparto'}
            <!-- Ruta: progreso, la parada actual grande y las demás como pasos. -->
            <section class="route-progress">
              <span class="eyebrow">{doneCount} de {stops.length} entregadas</span>
              <span class="rp-bar"><span style="width: {(doneCount / stops.length) * 100}%"></span></span>
            </section>
            {#if currentStop}
              <section class="stop-now">
                <span class="eyebrow">Parada actual · llega {currentStop.eta}</span>
                <strong>{currentStop.who}</strong>
                <span>{currentStop.where} · {currentStop.items} piezas</span>
                {#if on('puerta')}<p class="door">{currentStop.note}</p>{/if}
                {#if on('entregado')}
                  <button type="button" class="app-cta" onclick={() => (doneStops = { ...doneStops, [currentStop.id]: true })}><Truck size={17} /> Marcar entregado</button>
                {/if}
              </section>
            {:else}
              <section class="stop-now done"><strong>Ruta terminada</strong><span>Regresa al almacén para el corte.</span></section>
            {/if}
            <ol class="stops secondary">
              {#each stops as st, i (st.id)}
                <li class:done={doneStops[st.id]} class:now={currentStop?.id === st.id}>
                  {#if on('orden')}<span class="st-n">{#if doneStops[st.id]}<Check size={13} />{:else}{i + 1}{/if}</span>{/if}
                  <span class="st-body"><strong>{st.who}</strong><small>{st.where}</small></span>
                  <span class="st-eta">{st.eta}</span>
                </li>
              {/each}
            </ol>

          {:else if templateId === 'cocina-mano'}
            <!-- Cocina: comandas como tickets de papel; el tiempo se pone ámbar y rojo. -->
            <div class="kitchen">
              {#each tickets as t (t.id)}
                {@const st = ticketState[t.id]}
                <article class="kt" class:late={t.min >= 10 && st < 2} class:warm={t.min >= 8 && t.min < 10 && st < 2} class:ready={st === 2}>
                  <header>
                    {#if on('mesa')}<strong>{t.table}</strong>{/if}
                    <span>#{t.id}</span>
                    {#if on('tiempo')}<span class="kt-min"><Clock size={12} /> {t.min} min</span>{/if}
                  </header>
                  <p class="kt-dish">{t.dish}</p>
                  {#if t.extra}<p class="kt-extra">{t.extra}</p>{/if}
                  {#if on('nota') && t.note}<p class="kt-note">{t.note}</p>{/if}
                  {#if on('estado')}
                    <button type="button" class="kt-state" onclick={() => (ticketState = { ...ticketState, [t.id]: (st + 1) % 3 })}>
                      <Utensils size={13} /> {ticketFlow[st]}
                    </button>
                  {/if}
                </article>
              {/each}
            </div>

          {:else if templateId === 'corte-turno'}
            <!-- Corte: se cuentan billetes y monedas; la diferencia sale sola. -->
            {#if on('cajon')}
              <section class="cash-sum">
                <span class="eyebrow">Contado en el cajón</span>
                <p class="pos-num">{money(counted)}</p>
                {#if on('esperado')}<span class="cs-exp">El sistema espera {money(expectedCash)}</span>{/if}
              </section>
              <ul class="denoms">
                {#each denoms as d (d)}
                  <li>
                    <span class="dn-face" class:coin={d < 20}>${d}</span>
                    <span class="mini-step">
                      <button type="button" onclick={() => (denomCount = { ...denomCount, [d]: Math.max(0, (denomCount[d] ?? 0) - 1) })} aria-label="Quitar uno de {d}"><Minus size={13} /></button>
                      <output>{denomCount[d] ?? 0}</output>
                      <button type="button" onclick={() => (denomCount = { ...denomCount, [d]: (denomCount[d] ?? 0) + 1 })} aria-label="Sumar uno de {d}"><Plus size={13} /></button>
                    </span>
                    <span class="dn-sub">{money(d * (denomCount[d] ?? 0) * 100)}</span>
                  </li>
                {/each}
              </ul>
            {/if}
            {#if on('diferencia')}
              {@const diff = counted - expectedCash}
              <p class="diff" class:ok={diff === 0} class:short={diff < 0} class:over={diff > 0}>
                <span>{diff === 0 ? 'Cuadra exacto' : diff < 0 ? 'Faltante' : 'Sobrante'}</span><strong>{money(Math.abs(diff))}</strong>
              </p>
            {/if}
            {#if on('firma')}
              <button type="button" class="app-cta" class:done={signed} onclick={() => (signed = true)}>
                {#if signed}<Check size={17} /> Corte cerrado por {look.businessName}{:else}Cerrar corte{/if}
              </button>
            {/if}

          {:else if templateId === 'tablero-dueno'}
            <!-- Tablero: la venta en grande, la curva contra ayer y lo que más se vende. -->
            <div class="dash">
              {#if on('venta')}
                <section class="dash-hero">
                  <span class="eyebrow">Vendido hoy hasta las 17:00</span>
                  <p class="dash-num">{money(1284000)}</p>
                  {#if on('ayer')}<p class="dash-vs"><span class="up">+31%</span> contra ayer a esta hora ({money(980000)})</p>{/if}
                  <svg class="spark" viewBox="0 0 560 120" preserveAspectRatio="none" role="img" aria-label="Venta por hora de hoy comparada con ayer">
                    {#if on('ayer')}<polyline points={spark(hourly.yesterday)} class="sp-y" />{/if}
                    <polyline points={spark(hourly.today)} class="sp-t" />
                  </svg>
                  <div class="sp-hours" aria-hidden="true">{#each hourly.hours as h (h)}<span>{h}h</span>{/each}</div>
                </section>
              {/if}
              <div class="dash-side">
                {#if on('abiertos')}
                  <section class="kpi"><span class="eyebrow">Tickets abiertos</span><strong>4</strong><small>2 en probador, 2 en caja</small></section>
                {/if}
                {#if on('stock')}
                  <section class="kpi alert"><span class="eyebrow">Por agotarse</span><strong>Camisa de lino</strong><small>Quedan 2 en talla M</small></section>
                {/if}
                <section class="top secondary">
                  <span class="eyebrow">Lo más vendido</span>
                  <ol>{#each topProducts as p (p.name)}<li><span>{p.name}<small>{p.units} pzas</small></span><strong>{money(p.cents)}</strong></li>{/each}</ol>
                </section>
              </div>
            </div>

          {:else if templateId === 'compras-prov'}
            <!-- Compras: tabla de órdenes con estado y recepción. -->
            {#if on('ordenes')}
              <div class="po-head">
                <span class="eyebrow">{orders.filter((o) => !o.open || received[o.id]).length} de {orders.length} recibidas esta semana</span>
              </div>
              <table class="po">
                <thead><tr><th>Orden</th><th>Proveedor</th>{#if on('fecha')}<th>Llega</th>{/if}{#if on('total')}<th class="r">Total</th>{/if}<th class="r">Estado</th></tr></thead>
                <tbody>
                  {#each orders as o (o.id)}
                    {@const isIn = !o.open || received[o.id]}
                    <tr class:in={isIn}>
                      <td class="mono">{o.id}</td>
                      <td><strong>{o.who}</strong><small>{o.what} · {o.lines} partidas</small></td>
                      {#if on('fecha')}<td>{o.when}</td>{/if}
                      {#if on('total')}<td class="r num">{money(o.total)}</td>{/if}
                      <td class="r">
                        {#if isIn}<span class="chip ok"><Check size={12} /> Recibida</span>
                        {:else if on('recibido')}<button type="button" class="chip-btn" onclick={() => (received = { ...received, [o.id]: true })}>Recibir</button>
                        {:else}<span class="chip">En camino</span>{/if}
                      </td>
                    </tr>
                  {/each}
                </tbody>
              </table>
            {/if}

          {:else if templateId === 'personal-turnos'}
            <!-- Personal: rol de la semana en cuadrícula; hoy resaltado. -->
            <div class="roster" style="--cols: {on('semana') ? 7 : 1}">
              <div class="rs-row rs-head">
                <span></span>
                {#each weekDays as d, i (d)}{#if on('semana') || i === todayIdx}<span class:today={i === todayIdx}>{d}</span>{/if}{/each}
              </div>
              {#each roster as p (p.name)}
                <div class="rs-row">
                  <span class="rs-who"><span class="rs-av" aria-hidden="true">{p.name.split(' ').map((n) => n[0]).join('').slice(0, 2)}</span><span><strong>{p.name}</strong>{#if on('lugar')}<small>{p.place}</small>{/if}</span></span>
                  {#each p.days as code, i (i)}
                    {#if on('semana') || i === todayIdx}
                      {@const shown = code === 'F' && !on('falta') ? 'M' : code}
                      <span class="rs-cell s-{shown}" class:today={i === todayIdx} title={shiftName[shown]}>{on('horario') || shown === 'D' || shown === 'F' ? shiftName[shown] : ''}</span>
                    {/if}
                  {/each}
                </div>
              {/each}
            </div>

          {:else if templateId === 'listas-precio'}
            <!-- Precios: hoja editable; el margen se recalcula al escribir. -->
            <table class="sheet">
              <thead><tr><th>Producto</th><th class="r">Costo</th>{#if on('mostrador')}<th class="r">Mostrador</th>{/if}{#if on('mayoreo')}<th class="r">Mayoreo</th>{/if}{#if on('margen')}<th>Margen</th>{/if}</tr></thead>
              <tbody>
                {#each priceRows as r, i (r.sku)}
                  <tr>
                    <td><strong>{r.name}</strong><small class="mono">{r.sku}</small></td>
                    <td class="r num">{money(r.cost)}</td>
                    {#if on('mostrador')}
                      <td class="r">
                        {#if on('editar')}
                          <input class="cell-in" type="number" min="0" step="0.5" value={r.price / 100} aria-label="Precio de {r.name}"
                            oninput={(e) => { const v = Math.round(Number((e.currentTarget as HTMLInputElement).value) * 100); if (v >= 0) priceRows[i].price = v; }} />
                        {:else}<span class="num">{money(r.price)}</span>{/if}
                      </td>
                    {/if}
                    {#if on('mayoreo')}<td class="r num">{money(Math.round(r.price * 0.88))}</td>{/if}
                    {#if on('margen')}
                      <td><span class="mg" class:low={margin(r) < 25}><span class="mg-bar"><span style="width: {Math.max(0, Math.min(100, margin(r) * 2))}%"></span></span>{margin(r)}%</span></td>
                    {/if}
                  </tr>
                {/each}
              </tbody>
            </table>
            {#if on('mayoreo')}<p class="foot-note secondary">Mayoreo: 12% menos que mostrador, desde 12 piezas.</p>{/if}

          {:else if templateId === 'conteo-escritorio'}
            <!-- Conteo: sistema contra anaquel, la merma valorizada y su motivo. -->
            <section class="loss">
              <span class="eyebrow">Merma de este conteo</span>
              <p class="dash-num">{money(lossCents)}</p>
              <small>{counts.filter((r) => r.physical !== r.system).length} de {counts.length} productos con diferencia</small>
            </section>
            <table class="sheet">
              <thead><tr><th>Producto</th>{#if on('sistema')}<th class="r">Sistema</th>{/if}{#if on('fisico')}<th class="c">Anaquel</th>{/if}{#if on('diff')}<th class="r">Dif.</th>{/if}</tr></thead>
              <tbody>
                {#each counts as r, i (r.name)}
                  {@const d = r.physical - r.system}
                  <tr>
                    <td><strong>{r.name}</strong></td>
                    {#if on('sistema')}<td class="r num">{r.system}</td>{/if}
                    {#if on('fisico')}
                      <td class="c">
                        <span class="mini-step">
                          <button type="button" onclick={() => (counts[i].physical = Math.max(0, r.physical - 1))} aria-label="Quitar uno"><Minus size={12} /></button>
                          <output>{r.physical}</output>
                          <button type="button" onclick={() => (counts[i].physical = r.physical + 1)} aria-label="Sumar uno"><Plus size={12} /></button>
                        </span>
                      </td>
                    {/if}
                    {#if on('diff')}<td class="r"><span class="dchip" class:neg={d < 0} class:pos={d > 0}>{d > 0 ? '+' : ''}{d}</span></td>{/if}
                  </tr>
                {/each}
              </tbody>
            </table>
            {#if on('motivo')}
              <label class="reason secondary">
                <span>Motivo principal</span>
                <select bind:value={lossReason}>
                  <option>Caducidad</option><option>Daño en anaquel</option><option>Robo hormiga</option><option>Error de captura</option>
                </select>
              </label>
            {/if}
          {/if}
        </div>
      </div>
    </main>
  </div>
</div>

<style>
  /* -------------------------------------------------------------
     ESTRUCTURA PRINCIPAL NEO-BRUTALIST
     ------------------------------------------------------------- */
  .studio-wrapper {
    height: 100vh;
    max-height: 100vh;
    background: #f4f4f1;
    color: #0f172a;
    font-family: var(--font-sans, 'Plus Jakarta Sans', sans-serif);
    display: flex;
    flex-direction: column;
    overflow: hidden;
  }

  /* BARRA SUPERIOR */
  .studio-topbar {
    background: #ffffff;
    border-bottom: 1px solid rgba(15, 23, 42, 0.12);
    padding: 12px 20px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 16px;
    flex-wrap: wrap;
    box-shadow: 0 1px 3px rgba(15, 23, 42, 0.08);
    flex-shrink: 0;
    z-index: 20;
  }
  .topbar-left {
    display: flex;
    align-items: center;
    gap: 14px;
    flex-wrap: wrap;
  }
  .btn-topbar-back {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    padding: 8px 14px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.12);
    border-radius: 8px;
    font-weight: 650;
    font-size: 13px;
    color: #0f172a;
    box-shadow: none;
    cursor: pointer;
    transition: all 0.15s ease;
  }
  .btn-topbar-back:hover {
    background: #f1f5f9;
    transform: translateY(-1px);
    box-shadow: none;
  }
  .separator-v {
    width: 2px;
    height: 24px;
    background: #cbd5e1;
  }
  .template-meta {
    display: flex;
    align-items: center;
    gap: 10px;
  }
  .badge-surface {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    font-size: 11px;
    font-weight: 650;
    text-transform: uppercase;
    padding: 3px 8px;
    border: 1px solid rgba(15, 23, 42, 0.12);
    border-radius: 8px;
    box-shadow: none;
  }
  .badge-surface.phone {
    background: #e0f2fe;
    color: #0369a1;
  }
  .badge-surface.web {
    background: #fef08a;
    color: #854d0e;
  }
  .template-title {
    font-size: 17px;
    font-weight: 650;
    letter-spacing: -0.3px;
    margin: 0;
    color: #0f172a;
  }

  .topbar-right {
    display: flex;
    align-items: center;
    gap: 10px;
    flex-wrap: wrap;
  }
  .tag-plan-included {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    font-size: 12px;
    font-weight: 700;
    background: #f1f5f9;
    padding: 6px 12px;
    border: 1px solid rgba(15, 23, 42, 0.12);
    border-radius: 8px;
  }
  .btn-reset-studio {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 7px 12px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.12);
    border-radius: 8px;
    font-size: 12px;
    font-weight: 700;
    color: #64748b;
    box-shadow: none;
    cursor: pointer;
    transition: all 0.15s ease;
  }
  .btn-reset-studio:hover {
    color: #0f172a;
    background: #f8fafc;
    transform: translateY(-1px);
    box-shadow: none;
  }

  /* CUERPO DEL ESTUDIO */
  .studio-body {
    flex: 1;
    display: grid;
    grid-template-columns: minmax(320px, 380px) minmax(0, 1fr);
    height: calc(100vh - 65px);
    overflow: hidden;
  }

  /* PANEL LATERAL DE CONTROLES */
  .customizer-panel {
    background: #f8fafc;
    border-right: 1px solid rgba(15, 23, 42, 0.12);
    padding: 20px 18px 48px;
    height: 100%;
    overflow-y: auto;
    display: flex;
    flex-direction: column;
    gap: 16px;
    -webkit-overflow-scrolling: touch;
  }
  .panel-section-head {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    padding-bottom: 8px;
    border-bottom: 2px dashed #cbd5e1;
  }
  .panel-icon-badge {
    width: 34px;
    height: 34px;
    background: #0f172a;
    color: #ffffff;
    border-radius: 8px;
    border: 1px solid rgba(15, 23, 42, 0.12);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
    box-shadow: none;
  }
  .panel-section-head h2 {
    font-size: 15px;
    font-weight: 650;
    margin: 0;
    color: #0f172a;
  }
  .panel-sub {
    font-size: 12px;
    color: #64748b;
    margin: 2px 0 0;
    line-height: 1.35;
  }

  /* TARJETAS DE GRUPOS DE OPCIONES */
  .custom-card {
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.12);
    border-radius: 8px;
    padding: 14px;
    box-shadow: none;
    display: flex;
    flex-direction: column;
    gap: 12px;
  }
  .custom-title {
    font-size: 13.5px;
    font-weight: 650;
    color: #0f172a;
    margin: 0;
    display: flex;
    align-items: center;
    gap: 8px;
    border-bottom: 1px solid #e2e8f0;
    padding-bottom: 8px;
  }
  .field-block {
    display: flex;
    flex-direction: column;
    gap: 4px;
  }
  .field-block label {
    font-size: 12px;
    font-weight: 700;
    color: #334155;
  }
  .omni-input {
    width: 100%;
    border: 1px solid rgba(15, 23, 42, 0.12);
    border-radius: 8px;
    padding: 8px 10px;
    font-size: 13px;
    font-family: inherit;
    background: #ffffff;
    color: #0f172a;
    box-shadow: none;
    outline: none;
    transition: all 0.15s ease;
  }
  .omni-input:focus {
    border-color: #0284c7;
    box-shadow: none;
  }
  .file-row {
    display: flex;
    align-items: center;
    gap: 8px;
  }
  .omni-file {
    flex: 1;
    font-size: 12px;
    color: #475569;
    border: 1px dashed #0f172a;
    padding: 6px 8px;
    border-radius: 8px;
    background: #f8fafc;
  }
  .btn-delete-img {
    padding: 6px 10px;
    background: #fee2e2;
    border: 1.5px solid #991b1b;
    border-radius: 8px;
    color: #991b1b;
    cursor: pointer;
  }
  .field-error {
    font-size: 12px;
    color: #b91c1c;
    font-weight: 600;
    margin: 0;
  }

  /* BOTONES DE SELECCIÓN (CHOICES) */
  .choices-grid {
    display: grid;
    grid-template-columns: repeat(2, 1fr);
    gap: 6px;
  }
  .choice-btn {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 5px;
    padding: 8px 10px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.12);
    border-radius: 8px;
    font-size: 12px;
    font-weight: 700;
    color: #0f172a;
    cursor: pointer;
    box-shadow: none;
    transition: all 0.15s ease;
  }
  .choice-btn:hover {
    background: #f1f5f9;
    transform: translateY(-1px);
    box-shadow: none;
  }
  .choice-btn.on {
    background: #0f172a;
    color: #ffffff;
    border-color: #0f172a;
    box-shadow: none;
  }

  /* PALETAS DE COLOR */
  .palettes-grid {
    display: grid;
    grid-template-columns: repeat(2, 1fr);
    gap: 8px;
  }
  .palette-btn {
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    padding: 8px;
    background: #ffffff;
    border: 1.5px solid #cbd5e1;
    border-radius: 8px;
    cursor: pointer;
    transition: all 0.15s ease;
  }
  .palette-btn.on {
    border: 1px solid rgba(15, 23, 42, 0.12);
    box-shadow: none;
    background: #f8fafc;
  }
  .palette-swatch-box {
    width: 100%;
    height: 18px;
    display: flex;
    gap: 3px;
    border-radius: 8px;
    overflow: hidden;
    margin-bottom: 6px;
    border: 1px solid rgba(15, 23, 42, 0.12);
  }
  .palette-swatch-box .swatch {
    flex: 1;
    height: 100%;
  }
  .palette-name {
    font-size: 11px;
    font-weight: 650;
    color: #0f172a;
  }

  .custom-color-pickers {
    margin-top: 6px;
    border-top: 1px dashed #cbd5e1;
    padding-top: 8px;
  }
  .color-picker-label {
    font-size: 11px;
    font-weight: 700;
    color: #64748b;
    display: block;
    margin-bottom: 6px;
  }
  .pickers-row {
    display: flex;
    gap: 8px;
  }
  .color-chip {
    flex: 1;
    display: flex;
    align-items: center;
    justify-content: space-between;
    background: #f8fafc;
    border: 1px solid #cbd5e1;
    border-radius: 8px;
    padding: 4px 6px;
    font-size: 11px;
    font-weight: 700;
    cursor: pointer;
  }
  .color-chip input[type="color"] {
    width: 20px;
    height: 20px;
    padding: 0;
    border: 1px solid rgba(15, 23, 42, 0.12);
    border-radius: 8px;
    cursor: pointer;
  }

  .field-subblock {
    display: flex;
    flex-direction: column;
    gap: 6px;
  }
  .field-sublabel {
    font-size: 11.5px;
    font-weight: 700;
    color: #475569;
  }

  /* LISTA DE CHECKBOXES */
  .checkbox-list {
    display: flex;
    flex-direction: column;
    gap: 6px;
  }
  .checkbox-label {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 6px 8px;
    background: #f8fafc;
    border: 1px solid #e2e8f0;
    border-radius: 8px;
    cursor: pointer;
    font-size: 12.5px;
    font-weight: 600;
    color: #334155;
    transition: all 0.1s ease;
  }
  .checkbox-label:hover {
    background: #f1f5f9;
  }
  .checkbox-label.active {
    border-color: #0f172a;
    background: #ffffff;
    box-shadow: none;
    color: #0f172a;
    font-weight: 700;
  }
  .checkbox-label input[type="checkbox"] {
    display: none;
  }
  .checkbox-box {
    width: 18px;
    height: 18px;
    border: 1px solid rgba(15, 23, 42, 0.12);
    border-radius: 8px;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 12px;
    font-weight: 650;
    background: #ffffff;
    color: #0f172a;
    flex-shrink: 0;
  }
  .checkbox-label.active .checkbox-box {
    background: #0f172a;
    color: #ffffff;
  }

  /* -------------------------------------------------------------
     ÁREA DE VISTA PREVIA (CANVAS NEO-BRUTALIST)
     ------------------------------------------------------------- */
  .preview-stage {
    background: #e2e8f0;
    padding: 24px 20px 48px;
    display: flex;
    flex-direction: column;
    align-items: center;
    height: 100%;
    overflow-y: auto;
    position: relative;
  }
  .preview-notice-bar {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.12);
    border-radius: 8px;
    padding: 6px 14px;
    font-size: 12px;
    font-weight: 700;
    color: #334155;
    box-shadow: none;
    margin-bottom: 20px;
  }
  .dot-live {
    width: 8px;
    height: 8px;
    background: #16a34a;
    border-radius: 50%;
    box-shadow: 0 0 0 2px rgba(22, 163, 74, 0.3);
  }

  /* MARCO DEL CANVAS: cada app toma tinta, papel, acento, radio y fuente del diseño elegido. */
  .canvas-frame {
    --line: color-mix(in srgb, var(--ink) 13%, transparent);
    --soft: color-mix(in srgb, var(--ink) 5%, var(--paper));
    --muted: color-mix(in srgb, var(--ink) 58%, var(--paper));
    --surface: color-mix(in srgb, #ffffff 70%, var(--paper));
    width: min(960px, 100%);
    box-sizing: border-box;
    background: var(--paper);
    color: var(--ink);
    font-family: var(--font);
    border: 1px solid rgba(15, 23, 42, 0.14);
    border-radius: calc(var(--radius) + 6px);
    box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04), 0 30px 60px -36px rgba(15, 23, 42, 0.45);
    overflow: hidden;
    position: relative;
  }
  .canvas-frame.is-phone {
    width: min(390px, 100%);
    min-height: 720px;
    border: 9px solid #121316;
    border-radius: 46px;
    box-shadow: 0 0 0 1px rgba(0, 0, 0, 0.3), 0 40px 70px -40px rgba(15, 23, 42, 0.6);
  }
  .phone-status-notch { height: 34px; display: flex; justify-content: space-between; align-items: center; padding: 0 22px; font-size: 12px; font-weight: 600; }
  .notch-pill { width: 92px; height: 24px; background: #121316; border-radius: 999px; }
  .canvas-content { padding: 18px 20px 24px; display: flex; flex-direction: column; gap: 16px; }
  .canvas-frame:not(.is-phone) .canvas-content { padding: 24px 28px 28px; }

  .brandbar { display: flex; align-items: center; gap: 12px; padding-bottom: 14px; border-bottom: 1px solid var(--line); }
  .brand-logo, .brand-mark { width: 40px; height: 40px; border-radius: calc(var(--radius) + 2px); flex-shrink: 0; }
  .brand-logo { object-fit: cover; }
  .brand-mark { display: grid; place-items: center; background: var(--ink); color: var(--paper); font-size: 18px; font-weight: 600; }
  .brand-info strong { display: block; font-size: 16px; font-weight: 650; line-height: 1.2; letter-spacing: -0.01em; }
  .brand-info span { display: block; font-size: 12.5px; color: var(--muted); margin-top: 2px; }
  .brand-cover { width: 100%; height: 130px; object-fit: cover; border-radius: var(--radius); }

  .eyebrow { display: block; font-size: 12px; font-weight: 600; letter-spacing: 0.02em; color: var(--muted); }
  .num, .mono { font-variant-numeric: tabular-nums; }
  .mono { font-family: var(--font-mono, ui-monospace, monospace); font-size: 0.86em; }
  .r { text-align: right; }
  .c { text-align: center; }
  .canvas-content button { font-family: inherit; }
  .canvas-content :is(button, input, select):focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

  .app-cta {
    display: flex; align-items: center; justify-content: center; gap: 8px; width: 100%; min-height: 52px; padding: 0 18px;
    border: 0; border-radius: calc(var(--radius) + 4px); background: var(--accent); color: #fff; font-size: 15px; font-weight: 650; cursor: pointer;
    transition: filter 150ms, transform 120ms;
  }
  .app-cta:hover { filter: brightness(1.08); }
  .app-cta:active { transform: scale(0.985); }
  .app-cta.done { background: color-mix(in srgb, #2f7d4f 90%, var(--paper)); }
  .app-cta:disabled { opacity: 0.4; cursor: not-allowed; }
  .mini-step { display: inline-flex; align-items: center; gap: 2px; border: 1px solid var(--line); border-radius: 999px; }
  .mini-step button { display: grid; place-items: center; width: 34px; height: 34px; border: 0; border-radius: 999px; background: transparent; color: var(--ink); cursor: pointer; }
  .mini-step button:hover { background: var(--soft); }
  .mini-step output { min-width: 22px; text-align: center; font-weight: 600; font-variant-numeric: tabular-nums; }

  /* Caja en el piso */
  .pos-total { padding: 20px 4px 6px; text-align: center; }
  .pos-num { margin: 6px 0 0; font-size: 54px; font-weight: 600; letter-spacing: -0.04em; line-height: 1; font-variant-numeric: tabular-nums; }
  .pos-tip { display: inline-flex; align-items: center; gap: 8px; margin-top: 14px; padding: 6px 12px; border-radius: 999px; background: var(--soft); font-size: 13px; cursor: pointer; }
  .pos-tip input { accent-color: var(--accent); }
  .pos-lines { list-style: none; margin: 0; padding: 0; border-top: 1px solid var(--line); }
  .pos-lines li { display: grid; grid-template-columns: 1fr auto 76px; align-items: center; gap: 10px; padding: 10px 0; border-bottom: 1px solid var(--line); }
  .pl-name { display: flex; flex-direction: column; font-weight: 550; font-size: 14px; }
  .pl-name small { font-weight: 400; color: var(--muted); font-size: 12px; }
  .pos-lines strong { text-align: right; font-variant-numeric: tabular-nums; }
  .pos-methods { display: grid; grid-template-columns: repeat(auto-fit, minmax(0, 1fr)); gap: 8px; }
  .pos-methods button {
    display: flex; flex-direction: column; align-items: center; gap: 6px; min-height: 72px; padding: 10px; border: 1px solid var(--line); border-radius: calc(var(--radius) + 2px);
    background: var(--surface); color: var(--ink); font-size: 13px; font-weight: 600; cursor: pointer; transition: border-color 150ms, background-color 150ms;
  }
  .pos-methods button[aria-checked='true'] { border-color: var(--ink); box-shadow: inset 0 0 0 1px var(--ink); }

  /* Agenda del personal */
  .next { display: flex; flex-direction: column; gap: 3px; padding: 18px; border-radius: calc(var(--radius) + 6px); background: var(--ink); color: var(--paper); }
  .next .eyebrow { color: color-mix(in srgb, var(--paper) 70%, transparent); }
  .next strong { font-size: 24px; font-weight: 600; letter-spacing: -0.02em; margin-top: 4px; }
  .next > span:not(.eyebrow) { font-size: 13.5px; opacity: 0.8; }
  .next .app-cta { margin-top: 14px; background: var(--paper); color: var(--ink); }
  .timeline { list-style: none; margin: 0; padding: 0; position: relative; }
  .timeline::before { content: ''; position: absolute; left: 61px; top: 8px; bottom: 8px; width: 1px; background: var(--line); }
  .timeline li { position: relative; display: grid; grid-template-columns: 48px 26px 1fr auto; align-items: center; gap: 0 4px; padding: 10px 0; }
  .tl-time { font-size: 13px; font-weight: 600; font-variant-numeric: tabular-nums; }
  .tl-dot { width: 11px; height: 11px; margin-left: 8px; border-radius: 999px; background: var(--paper); border: 2px solid var(--accent); z-index: 1; }
  .timeline li.in .tl-dot { background: var(--accent); }
  .timeline li.free .tl-dot { border-style: dashed; border-color: var(--muted); }
  .tl-body { display: flex; flex-direction: column; padding: 10px 12px; border-radius: var(--radius); background: var(--surface); border: 1px solid var(--line); }
  .timeline li.free .tl-body { background: transparent; border-style: dashed; color: var(--muted); }
  .tl-body strong { font-size: 14px; font-weight: 600; }
  .tl-body small { font-size: 12px; color: var(--muted); }
  .tl-tag { margin-left: 8px; padding: 3px 8px; border-radius: 999px; background: color-mix(in srgb, var(--accent) 15%, var(--paper)); color: var(--accent); font-size: 11px; font-weight: 650; }

  /* Ruta de reparto */
  .rp-bar { display: block; height: 6px; margin-top: 8px; border-radius: 999px; background: var(--soft); overflow: hidden; }
  .rp-bar span { display: block; height: 100%; background: var(--accent); border-radius: inherit; transition: width 400ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .stop-now { display: flex; flex-direction: column; gap: 3px; padding: 18px; border-radius: calc(var(--radius) + 6px); border: 1px solid var(--line); background: var(--surface); }
  .stop-now strong { font-size: 22px; font-weight: 600; letter-spacing: -0.02em; margin-top: 4px; }
  .stop-now > span:not(.eyebrow) { font-size: 13.5px; color: var(--muted); }
  .door { margin: 10px 0 0; padding: 10px 12px; border-left: 3px solid var(--accent); background: var(--soft); font-size: 13px; border-radius: 0 var(--radius) var(--radius) 0; }
  .stop-now .app-cta { margin-top: 14px; }
  .stops { list-style: none; margin: 0; padding: 0; }
  .stops li { display: grid; grid-template-columns: 28px 1fr auto; align-items: center; gap: 12px; padding: 10px 0; border-bottom: 1px solid var(--line); }
  .st-n { display: grid; place-items: center; width: 26px; height: 26px; border-radius: 999px; border: 1.5px solid var(--line); font-size: 12px; font-weight: 650; }
  .stops li.done .st-n { background: var(--accent); border-color: var(--accent); color: #fff; }
  .stops li.now .st-n { border-color: var(--ink); }
  .stops li.done .st-body { color: var(--muted); text-decoration: line-through; }
  .st-body { display: flex; flex-direction: column; font-size: 14px; }
  .st-body strong { font-weight: 600; }
  .st-body small { font-size: 12px; color: var(--muted); }
  .st-eta { font-size: 12.5px; color: var(--muted); font-variant-numeric: tabular-nums; }

  /* Comandas de cocina: tickets de papel con borde perforado */
  .kitchen { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
  .canvas-frame.is-phone .kitchen { grid-template-columns: 1fr; }
  .canvas-frame.is-phone[data-mode='tablero'] .kitchen { grid-template-columns: 1fr 1fr; }
  .kt {
    position: relative; display: flex; flex-direction: column; gap: 4px; padding: 14px 14px 16px; background: #fffdf7; color: #2a2017;
    border-radius: 4px 4px 0 0; box-shadow: 0 1px 0 rgba(0, 0, 0, 0.04), 0 8px 18px -12px rgba(0, 0, 0, 0.35);
    --perf: radial-gradient(circle at 6px 0, transparent 5px, #fffdf7 5.5px) 0 0 / 12px 10px repeat-x;
  }
  .kt::after { content: ''; position: absolute; left: 0; right: 0; bottom: -9px; height: 10px; background: var(--perf); transform: scaleY(-1); }
  .kt header { display: flex; flex-wrap: wrap; align-items: baseline; gap: 4px 8px; white-space: nowrap; padding-bottom: 8px; border-bottom: 1px dashed rgba(42, 32, 23, 0.3); font-size: 12px; }
  .kt header strong { font-size: 15px; }
  .kt-min { margin-left: auto; display: inline-flex; align-items: center; gap: 3px; font-weight: 600; font-variant-numeric: tabular-nums; }
  .kt.warm .kt-min { color: #a35d00; }
  .kt.late .kt-min { color: #b42318; }
  .kt.late { box-shadow: inset 0 3px 0 #b42318, 0 8px 18px -12px rgba(0, 0, 0, 0.35); }
  .kt-dish { margin: 6px 0 0; font-size: 17px; font-weight: 600; line-height: 1.2; }
  .kt-extra { margin: 0; font-size: 12.5px; opacity: 0.75; }
  .kt-note { margin: 4px 0 0; font-size: 12.5px; font-style: italic; color: #8a3b12; }
  .kt-state { display: inline-flex; align-items: center; justify-content: center; gap: 6px; margin-top: 10px; min-height: 38px; border: 1px solid rgba(42, 32, 23, 0.25); border-radius: 999px; background: transparent; color: inherit; font-size: 12.5px; font-weight: 650; cursor: pointer; }
  .kt.ready .kt-state { background: #2f7d4f; border-color: #2f7d4f; color: #fff; }
  .kt.ready { opacity: 0.7; }

  /* Corte de turno */
  .cash-sum { padding: 10px 0 4px; }
  .cash-sum .pos-num { font-size: 46px; }
  .cs-exp { display: block; margin-top: 6px; font-size: 13px; color: var(--muted); }
  .denoms { list-style: none; margin: 0; padding: 0; display: grid; gap: 6px; }
  .denoms li { display: grid; grid-template-columns: 70px auto 1fr; align-items: center; gap: 12px; }
  .dn-face { display: grid; place-items: center; height: 34px; border-radius: 6px; background: color-mix(in srgb, var(--accent) 14%, var(--paper)); color: var(--ink); font-weight: 650; font-size: 13px; font-variant-numeric: tabular-nums; }
  .dn-face.coin { width: 34px; border-radius: 999px; justify-self: center; font-size: 11px; background: var(--soft); }
  .dn-sub { text-align: right; font-size: 13px; color: var(--muted); font-variant-numeric: tabular-nums; }
  .diff { display: flex; justify-content: space-between; align-items: baseline; margin: 0; padding: 14px 16px; border-radius: calc(var(--radius) + 2px); font-size: 14px; font-weight: 600; }
  .diff strong { font-size: 20px; font-variant-numeric: tabular-nums; }
  .diff.ok { background: #e3efe6; color: #1f5a37; }
  .diff.short { background: #f6e1de; color: #8f2617; }
  .diff.over { background: #f6efd9; color: #7a5300; }

  /* Tablero del día */
  .dash { display: grid; grid-template-columns: minmax(0, 1.7fr) minmax(220px, 1fr); gap: 16px; }
  .dash-hero { display: flex; flex-direction: column; padding: 20px 22px 14px; border-radius: calc(var(--radius) + 6px); background: var(--surface); border: 1px solid var(--line); }
  .dash-num { margin: 6px 0 0; font-size: 48px; font-weight: 500; letter-spacing: -0.03em; line-height: 1; font-variant-numeric: tabular-nums; }
  .dash-vs { margin: 8px 0 14px; font-size: 13px; color: var(--muted); }
  .dash-vs .up { color: #2f7d4f; font-weight: 650; }
  .spark { display: block; flex: 1; width: 100%; min-height: 120px; overflow: visible; }
  .spark polyline { fill: none; stroke-width: 2.5; stroke-linejoin: round; stroke-linecap: round; vector-effect: non-scaling-stroke; }
  .sp-t { stroke: var(--accent); }
  .sp-y { stroke: var(--muted); stroke-dasharray: 4 5; stroke-width: 1.5; opacity: 0.6; }
  .sp-hours { display: flex; justify-content: space-between; margin-top: 6px; font-size: 11px; color: var(--muted); }
  .dash-side { display: grid; gap: 12px; align-content: start; }
  .kpi, .top { display: flex; flex-direction: column; gap: 2px; padding: 14px 16px; border-radius: calc(var(--radius) + 4px); border: 1px solid var(--line); background: var(--surface); }
  .kpi strong { font-size: 26px; font-weight: 550; letter-spacing: -0.02em; margin-top: 4px; }
  .kpi small { font-size: 12.5px; color: var(--muted); }
  .kpi.alert { background: color-mix(in srgb, var(--accent) 9%, var(--paper)); border-color: color-mix(in srgb, var(--accent) 30%, transparent); }
  .kpi.alert strong { font-size: 18px; }
  .top ol { list-style: none; margin: 8px 0 0; padding: 0; }
  .top li { display: flex; justify-content: space-between; gap: 8px; padding: 7px 0; border-top: 1px solid var(--line); font-size: 13px; }
  .top li span { display: flex; flex-direction: column; }
  .top li small { color: var(--muted); font-size: 11.5px; }
  .top li strong { font-variant-numeric: tabular-nums; font-weight: 600; }

  /* Tablas: compras, precios y conteo */
  .po, .sheet { width: 100%; border-collapse: collapse; font-size: 14px; }
  .po th, .sheet th { padding: 0 10px 10px; text-align: left; font-size: 11.5px; font-weight: 600; letter-spacing: 0.03em; text-transform: uppercase; color: var(--muted); border-bottom: 1px solid var(--ink); }
  .po th.r, .sheet th.r { text-align: right; }
  .sheet th.c { text-align: center; }
  .po td, .sheet td { padding: 12px 10px; border-bottom: 1px solid var(--line); vertical-align: middle; }
  .po td:first-child, .sheet td:first-child, .po th:first-child, .sheet th:first-child { padding-left: 0; }
  .po td:last-child, .sheet td:last-child, .po th:last-child, .sheet th:last-child { padding-right: 0; }
  .po td small, .sheet td small { display: block; margin-top: 2px; font-size: 12px; color: var(--muted); }
  .po td strong, .sheet td strong { font-weight: 600; }
  .po tr.in td { color: var(--muted); }
  .po-head { display: flex; justify-content: space-between; }
  .chip { display: inline-flex; align-items: center; gap: 4px; padding: 4px 10px; border-radius: 999px; background: var(--soft); font-size: 12px; font-weight: 600; }
  .chip.ok { background: #e3efe6; color: #1f5a37; }
  .chip-btn { min-height: 34px; padding: 0 14px; border: 0; border-radius: 999px; background: var(--accent); color: #fff; font-size: 12.5px; font-weight: 650; cursor: pointer; }
  .chip-btn:hover { filter: brightness(1.08); }
  .cell-in { width: 96px; min-height: 36px; padding: 0 10px; border: 1px solid var(--line); border-radius: 6px; background: var(--surface); color: var(--ink); font: inherit; font-variant-numeric: tabular-nums; text-align: right; box-shadow: none; }
  .cell-in:focus { border-color: var(--accent); box-shadow: none; }
  .mg { display: inline-flex; align-items: center; gap: 8px; font-weight: 600; font-variant-numeric: tabular-nums; font-size: 13px; }
  .mg-bar { width: 70px; height: 6px; border-radius: 999px; background: var(--soft); overflow: hidden; }
  .mg-bar span { display: block; height: 100%; background: #2f7d4f; transition: width 250ms; }
  .mg.low { color: #a3401f; }
  .mg.low .mg-bar span { background: #c2531a; }
  .foot-note { margin: 0; font-size: 12.5px; color: var(--muted); }

  /* Personal y turnos: cuadrícula semanal */
  .roster { display: grid; gap: 6px; overflow-x: auto; }
  .rs-row { display: grid; grid-template-columns: 190px repeat(var(--cols), minmax(64px, 1fr)); gap: 6px; align-items: stretch; }
  .rs-head span { padding: 0 0 6px; font-size: 12px; font-weight: 600; color: var(--muted); text-align: center; }
  .rs-head span.today { color: var(--ink); }
  .rs-who { display: flex; align-items: center; gap: 10px; font-size: 13.5px; }
  .rs-who > span:last-child { display: flex; flex-direction: column; }
  .rs-who small { font-size: 11.5px; color: var(--muted); }
  .rs-av { display: grid; place-items: center; flex: none; width: 34px; height: 34px; border-radius: 999px; background: var(--soft); font-size: 12px; font-weight: 650; }
  .rs-cell { display: grid; place-items: center; min-height: 44px; border-radius: 8px; font-size: 11.5px; font-weight: 600; }
  .rs-cell.s-M { background: color-mix(in srgb, var(--accent) 18%, var(--paper)); color: color-mix(in srgb, var(--accent) 70%, var(--ink)); }
  .rs-cell.s-T { background: color-mix(in srgb, var(--ink) 80%, var(--paper)); color: var(--paper); }
  .rs-cell.s-D { background: repeating-linear-gradient(135deg, transparent 0 6px, var(--soft) 6px 12px); color: var(--muted); border: 1px solid var(--line); }
  .rs-cell.s-F { background: #f6e1de; color: #8f2617; border: 1px solid #e7b8b0; }
  .rs-cell.today { outline: 2px solid var(--ink); outline-offset: 1px; }

  /* Conteos y mermas */
  .loss { padding: 4px 0; }
  .loss small { font-size: 13px; color: var(--muted); }
  .dchip { display: inline-block; min-width: 36px; padding: 3px 8px; border-radius: 999px; background: var(--soft); text-align: center; font-size: 12.5px; font-weight: 650; font-variant-numeric: tabular-nums; }
  .dchip.neg { background: #f6e1de; color: #8f2617; }
  .dchip.pos { background: #f6efd9; color: #7a5300; }
  .reason { display: flex; align-items: center; justify-content: space-between; gap: 12px; font-size: 13.5px; font-weight: 600; }
  .reason select { min-height: 40px; padding: 0 10px; border: 1px solid var(--line); border-radius: 8px; background: var(--surface); color: var(--ink); font: inherit; box-shadow: none; }

  /* Modos de diseño: foco quita lo secundario; tablero pone listas en dos columnas. */
  .canvas-frame[data-mode='foco'] .secondary { display: none; }
  .canvas-frame[data-mode='tablero'] .stops,
  .canvas-frame[data-mode='tablero'] .pos-lines { display: grid; grid-template-columns: 1fr 1fr; column-gap: 14px; }
  .canvas-frame[data-mode='tablero'] .denoms { grid-template-columns: 1fr 1fr; column-gap: 14px; }

  @media (prefers-reduced-motion: reduce) {
    .rp-bar span, .mg-bar span, .app-cta { transition: none; }
  }

  /* -------------------------------------------------------------
     RESPONSIVIDAD CELULAR Y TABLET
     ------------------------------------------------------------- */
  @media (max-width: 960px) {
    .studio-wrapper {
      height: auto;
      max-height: none;
      overflow: visible;
    }
    .studio-body {
      grid-template-columns: 1fr;
      height: auto;
      overflow: visible;
    }
    .customizer-panel {
      border-right: none;
      height: auto;
      max-height: none;
    }
    .studio-body[data-tab='preview'] .customizer-panel,
    .studio-body[data-tab='edit'] .preview-stage {
      display: none;
    }
    .preview-stage {
      height: auto;
    }
    .preview-stage {
      padding: 16px 12px 36px;
    }
  }

  @media (max-width: 640px) {
    .dash, .kitchen { grid-template-columns: 1fr; }
    .studio-topbar {
      padding: 10px 14px;
    }
    .topbar-left {
      width: 100%;
      justify-content: space-between;
    }
    .separator-v {
      display: none;
    }
    .topbar-right {
      width: 100%;
      justify-content: space-between;
      margin-top: 6px;
    }
    .choices-grid, .palettes-grid {
      grid-template-columns: 1fr;
    }
  }
</style>
