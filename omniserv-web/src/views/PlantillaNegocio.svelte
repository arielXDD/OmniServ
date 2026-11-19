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

  const fonts = [
    { id: 'sans', label: 'Plus Jakarta', family: 'var(--font-sans, "Plus Jakarta Sans", sans-serif)' },
    { id: 'mono', label: 'Monoespaciada', family: 'var(--font-mono, "JetBrains Mono", monospace)' },
    { id: 'fraunces', label: 'Fraunces', family: '"Fraunces", Georgia, serif' },
    { id: 'literata', label: 'Literata', family: '"Literata", Georgia, serif' },
    { id: 'newsreader', label: 'Newsreader', family: '"Newsreader", Georgia, serif' },
    { id: 'outfit', label: 'Outfit', family: '"Outfit", sans-serif' },
  ];

  const palettes = [
    { id: 'omniserv', label: 'OmniServ Slate', ink: '#0f172a', paper: '#f8fafc', accent: '#0284c7' },
    { id: 'emerald', label: 'Negocio Verde', ink: '#064e3b', paper: '#f0fdf4', accent: '#059669' },
    { id: 'amber', label: 'Mostrador Cálido', ink: '#451a03', paper: '#fffbeb', accent: '#d97706' },
    { id: 'indigo', label: 'Gestión Pro', ink: '#1e1b4b', paper: '#eef2ff', accent: '#4f46e5' },
    { id: 'dark', label: 'Modo Oscuro', ink: '#f8fafc', paper: '#0f172a', accent: '#38bdf8' },
  ];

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
    'cobro-piso': { business: 'Ferretería El Clavo', tagline: 'Caja 2 · Piso de venta', font: 'sans', palette: 'omniserv', mode: 'foco' },
    'agenda-staff': { business: 'Estudio Norte Barber', tagline: 'Citas de hoy · Jueves', font: 'sans', palette: 'indigo', mode: 'lista' },
    'ruta-reparto': { business: 'Abarrotes & Carnes Ruta 7', tagline: 'Ruta Matutina · 08:30 hrs', font: 'sans', palette: 'emerald', mode: 'lista' },
    'cocina-mano': { business: 'Fonda y Cocina La Mesa', tagline: 'Línea de Comandas', font: 'sans', palette: 'amber', mode: 'tablero' },
    'corte-turno': { business: 'Refaccionaria Vial', tagline: 'Arqueo de Turno Tarde', font: 'mono', palette: 'omniserv', mode: 'foco' },
    'tablero-dueno': { business: 'Boutique & Retail Umbral', tagline: 'Métricas Ejecutivas en Tiempo Real', font: 'sans', palette: 'omniserv', mode: 'tablero' },
    'compras-prov': { business: 'Ferretería El Clavo', tagline: 'Recepción y Órdenes de Compra', font: 'sans', palette: 'indigo', mode: 'lista' },
    'personal-turnos': { business: 'Estudio Norte', tagline: 'Rol Semanal de Turnos', font: 'sans', palette: 'emerald', mode: 'tablero' },
    'listas-precio': { business: 'Mayoreo & Distribuidora Centro', tagline: 'Catálogo de Precios y Márgenes', font: 'mono', palette: 'omniserv', mode: 'lista' },
    'conteo-escritorio': { business: 'Farmacia Loma', tagline: 'Auditoría de Existencias y Mermas', font: 'sans', palette: 'amber', mode: 'foco' },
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
      radius: 4,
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
      const parsed = JSON.parse(raw);
      return { ...fresh(id), ...parsed };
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
      localStorage.setItem(storageKey(templateId), JSON.stringify(next));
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

  let lines = $state([
    { id: 'clavo', name: 'Clavo de Acero 2"', qty: 2, cents: 1800 },
    { id: 'cinta', name: 'Cinta de Aislar Super Pro', qty: 1, cents: 4600 },
  ]);
  const saleTotal = $derived(lines.reduce((sum, line) => sum + line.cents * line.qty, 0));

  const stops = [
    { id: '1', who: 'Doña Lupe Martínez', where: 'Av. Morelos #18 Int. 4', note: 'Tocar el timbre blanco del zaguán' },
    { id: '2', who: 'Taller Mecánico Díaz', where: 'Parque Industrial Sur #4', note: 'Entregar en recepción con firma' },
    { id: '3', who: 'Casa Familia Herrera', where: 'Col. Loma Verde #220', note: 'Preguntar por el Ing. Raúl' },
  ];
  let doneStops = $state<Record<string, boolean>>({});

  const tickets = [
    { id: '12', table: 'Mesa 4', dish: 'Caldo de Res y 2 Aguas Frescas', note: 'Sin cilantro ni cebolla', min: 6 },
    { id: '13', table: 'Mesa 1', dish: 'Huevos al Gusto con Frijoles', note: 'Tortillas de maíz bien doradas', min: 2 },
    { id: '14', table: 'Para Llevar', dish: 'Orden 3 Tacos de Asada', note: 'Salsa verde aparte', min: 11 },
  ];
  let ticketState = $state<Record<string, string>>({ '12': 'En Fuego', '13': 'Listo para Mesa', '14': 'En Cola' });

  const visits = [
    { time: '10:00', who: 'Mara Solís', what: 'Corte & Estilo Signature' },
    { time: '10:45', who: 'Iván Cruz', what: 'Afeitado Tradicional Spa' },
    { time: '11:30', who: 'Turno Libre', what: 'Espacio Disponible' },
    { time: '12:15', who: 'Elena Paz', what: 'Tratamiento y Colorimetría' },
  ];

  const orders = [
    { id: 'OC-1082', who: 'Aceros & Materiales del Norte', when: 'Mañana 09:00', total: 428000, open: true },
    { id: 'OC-1083', who: 'Pinturas & Barnices Lima', when: 'Viernes 14:00', total: 96000, open: true },
    { id: 'OC-1081', who: 'Tornillería & Fijaciones Sur', when: 'Ayer (Recibido)', total: 154000, open: false },
  ];
  let received = $state<Record<string, boolean>>({});
  let counted = $state(1840);
  let prices = $state<Record<string, number>>({
    Clavo: 18,
    Cinta: 46,
    Foco: 32,
    Tubo: 89,
  });

  const staff = [
    { name: 'Ana Gómez', place: 'Caja Principal', shift: 'Matutino (08:00 - 15:00)', missing: false },
    { name: 'Luis Morales', place: 'Piso de Venta', shift: 'Vespertino (14:00 - 21:00)', missing: false },
    { name: 'Rosa Del Valle', place: 'Almacén Central', shift: 'Matutino (07:30 - 14:30)', missing: true },
    { name: 'Hugo Ramos', place: 'Atención a Clientes', shift: 'Matutino (08:00 - 15:00)', missing: false },
  ];

  const counts = [
    { name: 'Paracetamol 500mg (Caja 20 tabletas)', system: 24, physical: 22 },
    { name: 'Venda Elástica 10 cm', system: 11, physical: 11 },
    { name: 'Alcohol Antiséptico 1 L', system: 8, physical: 6 },
  ];
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,560;9..144,680&family=Literata:opsz,wght@7..72,560;7..72,680&family=Newsreader:opsz,wght@6..72,500;6..72,650&family=Outfit:wght@500;700&display=swap" />
</svelte:head>

<div class="studio-wrapper">
  <!-- Barra Superior OmniServ -->
  <header class="studio-topbar">
    <div class="topbar-left">
      <button type="button" class="btn-topbar-back" onclick={onBack}>
        <ArrowLeft size={16} />
        <span>Volver a Galería de Plantillas</span>
      </button>
      <div class="separator-v"></div>
      <div class="template-meta">
        <span class="badge-surface {card.surface}">
          {#if card.surface === 'phone'}<Smartphone size={13} />{:else}<Monitor size={13} />{/if}
          {card.surface === 'phone' ? 'Plantilla Móvil' : 'Plantilla Web'}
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
        <span>Restablecer Diseño</span>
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
          <h2>Personalizador de Plantilla</h2>
          <p class="panel-sub">Ajusta tipografía, colores, diseño y lógica visual en tiempo real.</p>
        </div>
      </div>

      <!-- Datos del Negocio -->
      <div class="custom-card">
        <h3 class="custom-title"><Building2 size={14} /> Identidad del Negocio</h3>
        <div class="field-block">
          <label for="input-biz-name">Nombre comercial</label>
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
          <label for="input-biz-tagline">Eslogan o encabezado de turno</label>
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
          <label for="input-biz-logo">Logo corporativo</label>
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
          <label for="input-biz-cover">Imagen de cabecera / portada</label>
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
        <h3 class="custom-title"><Type size={14} /> Tipografía del Sistema</h3>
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
        <h3 class="custom-title"><Palette size={14} /> Paleta de Colores</h3>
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
            <button type="button" class="choice-btn" class:on={look.radius === 4} onclick={() => patch({ radius: 4 })}>
              {#if look.radius === 4}<Check size={13} />{/if} Estándar (4px)
            </button>
            <button type="button" class="choice-btn" class:on={look.radius === 12} onclick={() => patch({ radius: 12 })}>
              {#if look.radius === 12}<Check size={13} />{/if} Curvo (12px)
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
        <span>Vista previa interactiva — puedes hacer clic en botones de cobro, entrega y estado.</span>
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

        <div class="canvas-content">
          <!-- Cabecera de la plantilla -->
          <header class="brandbar">
            {#if look.logo}
              <img class="brand-logo" src={look.logo} alt="Logo de {look.businessName}" />
            {:else}
              <span class="brand-mark">{look.businessName.slice(0, 1) || 'O'}</span>
            {/if}
            <div class="brand-info">
              <strong>{look.businessName || 'Tu negocio'}</strong>
              <span>{look.tagline}</span>
            </div>
          </header>

          {#if look.cover}
            <img class="brand-cover" src={look.cover} alt="Portada del negocio" />
          {/if}

          <!-- CONTENIDO ESPECÍFICO SEGÚN LA PLANTILLA -->
          {#if templateId === 'cobro-piso'}
            {#if look.mode !== 'lista'}
              <div class="hero-amount-box">
                <span class="hero-amount-label">TOTAL A COBRAR</span>
                <p class="hero-num">{money(saleTotal)}</p>
              </div>
            {/if}
            <ul class="omni-rows">
              {#each lines as line (line.id)}
                <li class="omni-row-item">
                  <div class="item-desc">
                    <span class="item-name">{line.name}</span>
                    <span class="item-sub">Cantidad: {line.qty} pza</span>
                  </div>
                  <strong class="item-price">{money(line.cents * line.qty)}</strong>
                </li>
              {/each}
            </ul>
            {#if on('propina')}
              <div class="hint-badge">
                <Sparkles size={13} />
                <span>Propina sugerida (10%): <strong>{money(Math.round(saleTotal * 0.1))}</strong></span>
              </div>
            {/if}
            <div class="action-grid">
              {#if on('efectivo')}
                <button
                  type="button"
                  class="action-btn"
                  onclick={() => lines = [...lines, { id: crypto.randomUUID(), name: 'Disco Corte 4-1/2"', qty: 1, cents: 2500 }]}
                >
                  <DollarSign size={15} /> Efectivo (+ Agregar)
                </button>
              {/if}
              {#if on('tarjeta')}
                <button type="button" class="action-btn">
                  <Receipt size={15} /> Tarjeta Terminal
                </button>
              {/if}
              {#if on('fiado')}
                <button type="button" class="action-btn secondary">
                  <Tag size={15} /> Cuenta / Fiado
                </button>
              {/if}
            </div>

          {:else if templateId === 'agenda-staff'}
            {#if on('siguiente') && look.mode !== 'lista'}
              <div class="hero-amount-box">
                <span class="hero-amount-label">PRÓXIMA CITA EN TURNO</span>
                <p class="hero-num">10:00 AM</p>
                <div class="hint-badge" style="justify-content: center; margin-top: 6px;">
                  <Clock size={13} /> Mara Solís · Corte Signature
                </div>
              </div>
            {/if}
            <ul class="omni-rows">
              {#each visits as visit}
                {#if visit.what !== 'Espacio Disponible' || on('huecos')}
                  <li class="omni-row-item" class:is-empty-slot={visit.what === 'Espacio Disponible'}>
                    <div class="item-desc">
                      <span class="item-name">{visit.time} — {visit.who}</span>
                      <span class="item-sub">{visit.what}</span>
                    </div>
                    {#if visit.what !== 'Espacio Disponible'}
                      <span class="status-pill green">Confirmada</span>
                    {:else}
                      <span class="status-pill gray">Libre</span>
                    {/if}
                  </li>
                {/if}
              {/each}
            </ul>
            {#if on('llegada')}
              <button type="button" class="action-btn full-w">
                <CheckCircle2 size={16} /> Marcar Llegada de Cliente
              </button>
            {/if}

          {:else if templateId === 'ruta-reparto'}
            <ol class="omni-stops-list">
              {#each stops as stop, index}
                <li class="omni-stop-card" class:done={doneStops[stop.id]}>
                  {#if on('orden')}
                    <div class="stop-badge">{index + 1}</div>
                  {/if}
                  <div class="stop-info">
                    <strong>{stop.who}</strong>
                    <span>{stop.where}</span>
                    {#if on('puerta')}<small class="stop-note">Nota: {stop.note}</small>{/if}
                  </div>
                  {#if on('entregado')}
                    <button
                      type="button"
                      class="btn-mark-stop"
                      class:is-done={doneStops[stop.id]}
                      onclick={() => doneStops = { ...doneStops, [stop.id]: !doneStops[stop.id] }}
                    >
                      <Truck size={14} />
                      <span>{doneStops[stop.id] ? 'Entregado' : 'Marcar Entregado'}</span>
                    </button>
                  {/if}
                </li>
              {/each}
            </ol>

          {:else if templateId === 'cocina-mano'}
            <div class="tickets-grid">
              {#each tickets as ticket (ticket.id)}
                <div class="ticket-card">
                  <div class="ticket-head">
                    {#if on('mesa')}<span class="ticket-table">{ticket.table}</span>{/if}
                    {#if on('tiempo')}
                      <span class="ticket-timer"><Clock size={12} /> {ticket.min}m en cola</span>
                    {/if}
                  </div>
                  <strong class="ticket-dish">{ticket.dish}</strong>
                  {#if on('nota') && ticket.note}
                    <p class="ticket-spec">Nota: {ticket.note}</p>
                  {/if}
                  {#if on('estado')}
                    <button
                      type="button"
                      class="btn-ticket-state"
                      class:ready={ticketState[ticket.id] === 'Listo para Mesa'}
                      onclick={() => ticketState = {
                        ...ticketState,
                        [ticket.id]: ticketState[ticket.id] === 'Listo para Mesa' ? 'En Fuego' : 'Listo para Mesa'
                      }}
                    >
                      <Utensils size={13} />
                      <span>{ticketState[ticket.id]}</span>
                    </button>
                  {/if}
                </div>
              {/each}
            </div>

          {:else if templateId === 'corte-turno'}
            {#if on('esperado')}
              <div class="hint-badge" style="margin-bottom: 10px;">
                <Receipt size={13} />
                <span>Efectivo esperado por el sistema: <strong>{money(186000)}</strong></span>
              </div>
            {/if}
            {#if on('cajon')}
              <div class="hero-amount-box">
                <span class="hero-amount-label">TOTAL CONTADO EN CAJÓN</span>
                <p class="hero-num">{money(counted * 100)}</p>
                <div class="adjust-stepper-row">
                  <button type="button" class="btn-step" onclick={() => counted = Math.max(0, counted - 20)}>
                    <Minus size={14} /> $20
                  </button>
                  <button type="button" class="btn-step" onclick={() => counted += 20}>
                    <Plus size={14} /> $20
                  </button>
                </div>
              </div>
            {/if}
            {#if on('diferencia')}
              <div
                class="diff-banner"
                class:positive={counted * 100 - 186000 >= 0}
                class:negative={counted * 100 - 186000 < 0}
              >
                <span>Diferencia de Caja:</span>
                <strong>{money(counted * 100 - 186000)}</strong>
              </div>
            {/if}
            {#if on('firma')}
              <div class="signature-box">
                <span>Responsable de turno: {look.businessName}</span>
                <small>{look.tagline}</small>
              </div>
            {/if}

          {:else if templateId === 'tablero-dueno'}
            <div class="bento-grid">
              {#if on('venta')}
                <article class="bento-card hero">
                  <span class="bento-label">VENTAS DEL DÍA</span>
                  <strong class="bento-val">{money(1284000)}</strong>
                  {#if on('ayer')}
                    <div class="bento-comparison">Ayer mismo horario: {money(980000)} (+31%)</div>
                  {/if}
                </article>
              {/if}
              {#if on('abiertos')}
                <article class="bento-card">
                  <span class="bento-label">TICKETS ABIERTOS</span>
                  <strong class="bento-val">4</strong>
                  <span class="bento-sub">Mesas y ventas en curso</span>
                </article>
              {/if}
              {#if on('stock')}
                <article class="bento-card warning">
                  <span class="bento-label">STOCK CRÍTICO</span>
                  <strong class="bento-val" style="font-size: 20px;">2 pzas</strong>
                  <span class="bento-sub">Camisa Lino Premium · Reponer</span>
                </article>
              {/if}
            </div>

          {:else if templateId === 'compras-prov'}
            {#if on('ordenes')}
              <ul class="omni-rows">
                {#each orders as order (order.id)}
                  <li class="omni-row-item">
                    <div class="item-desc">
                      <span class="item-name"><strong>{order.id}</strong> — {order.who}</span>
                      {#if on('fecha')}<span class="item-sub">Entrega: {order.when}</span>{/if}
                    </div>
                    <div class="item-right-actions">
                      {#if on('total')}<strong class="item-price">{money(order.total)}</strong>{/if}
                      {#if on('recibido') && order.open}
                        <button
                          type="button"
                          class="btn-row-action"
                          class:received={received[order.id]}
                          onclick={() => received = { ...received, [order.id]: !received[order.id] }}
                        >
                          <Check size={13} />
                          <span>{received[order.id] ? 'Recibido' : 'Recibir'}</span>
                        </button>
                      {/if}
                    </div>
                  </li>
                {/each}
              </ul>
            {/if}

          {:else if templateId === 'personal-turnos'}
            <div class="staff-grid">
              {#each staff as person}
                {#if !person.missing || on('falta')}
                  <div class="staff-card" class:is-missing={person.missing && on('falta')}>
                    <div class="staff-avatar">{person.name.slice(0, 1)}</div>
                    <div class="staff-details">
                      <strong>{person.name}</strong>
                      {#if on('lugar')}<span class="staff-pos"><Building2 size={12} /> {person.place}</span>{/if}
                      {#if on('horario')}<span class="staff-shift"><Clock size={12} /> {person.shift}</span>{/if}
                    </div>
                    {#if person.missing && on('falta')}
                      <span class="missing-badge">No Asistió</span>
                    {/if}
                  </div>
                {/if}
              {/each}
            </div>
            {#if on('semana')}
              <div class="hint-badge" style="margin-top: 12px;">
                <Calendar size={13} />
                <span>Horario semanal activo: Lunes a Sábado · Domingos descanso</span>
              </div>
            {/if}

          {:else if templateId === 'listas-precio'}
            <ul class="omni-rows">
              {#each Object.entries(prices) as [id, cents] (id)}
                <li class="omni-row-item">
                  <div class="item-desc">
                    <span class="item-name">{id}</span>
                    <div class="price-tags-row">
                      {#if on('mayoreo')}
                        <span class="tag-price-mayoreo">Mayoreo: {money(Math.round(cents * 80))}</span>
                      {/if}
                      {#if on('margen')}
                        <span class="tag-price-margin">Margen: 32%</span>
                      {/if}
                    </div>
                  </div>
                  <div class="item-right-actions">
                    {#if on('mostrador')}
                      <strong class="item-price">{money(cents * 100)}</strong>
                    {/if}
                    {#if on('editar')}
                      <button
                        type="button"
                        class="btn-adjust-quick"
                        onclick={() => prices = { ...prices, [id]: cents + 1 }}
                        title="Ajuste rápido +$1.00 MXN"
                      >
                        +$1
                      </button>
                    {/if}
                  </div>
                </li>
              {/each}
            </ul>

          {:else if templateId === 'conteo-escritorio'}
            <ul class="omni-rows">
              {#each counts as row}
                <li class="omni-row-item">
                  <div class="item-desc">
                    <span class="item-name">{row.name}</span>
                    <span class="item-sub">
                      {#if on('sistema')}Sistema: <strong>{row.system}</strong>{/if}
                      {#if on('fisico')} · Anaquel: <strong>{row.physical}</strong>{/if}
                    </span>
                  </div>
                  {#if on('diff')}
                    <span
                      class="diff-indicator"
                      class:has-diff={row.physical - row.system !== 0}
                    >
                      Dif: {row.physical - row.system}
                    </span>
                  {/if}
                </li>
              {/each}
            </ul>
            {#if on('motivo')}
              <div class="hint-badge warning" style="margin-top: 12px;">
                <Tag size={13} />
                <span>Causa principal de merma registrada: Caducidad en anaquel refrigerado.</span>
              </div>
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
    background: #f8fafc;
    color: #0f172a;
    font-family: var(--font-sans, 'Plus Jakarta Sans', sans-serif);
    display: flex;
    flex-direction: column;
    overflow: hidden;
  }

  /* BARRA SUPERIOR */
  .studio-topbar {
    background: #ffffff;
    border-bottom: 2px solid #0f172a;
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
    border: 2px solid #0f172a;
    border-radius: 4px;
    font-weight: 800;
    font-size: 13px;
    color: #0f172a;
    box-shadow: 2px 2px 0px #0f172a;
    cursor: pointer;
    transition: all 0.15s ease;
  }
  .btn-topbar-back:hover {
    background: #f1f5f9;
    transform: translate(-1px, -1px);
    box-shadow: 3px 3px 0px #0f172a;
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
    font-weight: 800;
    text-transform: uppercase;
    padding: 3px 8px;
    border: 1.5px solid #0f172a;
    border-radius: 4px;
    box-shadow: 1.5px 1.5px 0px #0f172a;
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
    font-weight: 800;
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
    border: 1.5px solid #0f172a;
    border-radius: 4px;
  }
  .btn-reset-studio {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 7px 12px;
    background: #ffffff;
    border: 1.5px solid #0f172a;
    border-radius: 4px;
    font-size: 12px;
    font-weight: 700;
    color: #64748b;
    box-shadow: 1.5px 1.5px 0px #0f172a;
    cursor: pointer;
    transition: all 0.15s ease;
  }
  .btn-reset-studio:hover {
    color: #0f172a;
    background: #f8fafc;
    transform: translate(-1px, -1px);
    box-shadow: 2px 2px 0px #0f172a;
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
    border-right: 2px solid #0f172a;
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
    border-radius: 4px;
    border: 1.5px solid #0f172a;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
    box-shadow: 2px 2px 0px #0f172a;
  }
  .panel-section-head h2 {
    font-size: 15px;
    font-weight: 800;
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
    border: 2px solid #0f172a;
    border-radius: 4px;
    padding: 14px;
    box-shadow: 3px 3px 0px #0f172a;
    display: flex;
    flex-direction: column;
    gap: 12px;
  }
  .custom-title {
    font-size: 13.5px;
    font-weight: 800;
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
    border: 1.5px solid #0f172a;
    border-radius: 4px;
    padding: 8px 10px;
    font-size: 13px;
    font-family: inherit;
    background: #ffffff;
    color: #0f172a;
    box-shadow: 1.5px 1.5px 0px #0f172a;
    outline: none;
    transition: all 0.15s ease;
  }
  .omni-input:focus {
    border-color: #0284c7;
    box-shadow: 2px 2px 0px #0284c7;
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
    border-radius: 4px;
    background: #f8fafc;
  }
  .btn-delete-img {
    padding: 6px 10px;
    background: #fee2e2;
    border: 1.5px solid #991b1b;
    border-radius: 4px;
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
    border: 1.5px solid #0f172a;
    border-radius: 4px;
    font-size: 12px;
    font-weight: 700;
    color: #0f172a;
    cursor: pointer;
    box-shadow: 1.5px 1.5px 0px #0f172a;
    transition: all 0.15s ease;
  }
  .choice-btn:hover {
    background: #f1f5f9;
    transform: translate(-1px, -1px);
    box-shadow: 2px 2px 0px #0f172a;
  }
  .choice-btn.on {
    background: #0f172a;
    color: #ffffff;
    border-color: #0f172a;
    box-shadow: 2px 2px 0px #0284c7;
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
    border-radius: 4px;
    cursor: pointer;
    transition: all 0.15s ease;
  }
  .palette-btn.on {
    border: 2px solid #0f172a;
    box-shadow: 2.5px 2.5px 0px #0f172a;
    background: #f8fafc;
  }
  .palette-swatch-box {
    width: 100%;
    height: 18px;
    display: flex;
    gap: 3px;
    border-radius: 2px;
    overflow: hidden;
    margin-bottom: 6px;
    border: 1px solid #0f172a;
  }
  .palette-swatch-box .swatch {
    flex: 1;
    height: 100%;
  }
  .palette-name {
    font-size: 11px;
    font-weight: 800;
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
    border-radius: 4px;
    padding: 4px 6px;
    font-size: 11px;
    font-weight: 700;
    cursor: pointer;
  }
  .color-chip input[type="color"] {
    width: 20px;
    height: 20px;
    padding: 0;
    border: 1px solid #0f172a;
    border-radius: 2px;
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
    border-radius: 4px;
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
    box-shadow: 1.5px 1.5px 0px #0f172a;
    color: #0f172a;
    font-weight: 700;
  }
  .checkbox-label input[type="checkbox"] {
    display: none;
  }
  .checkbox-box {
    width: 18px;
    height: 18px;
    border: 1.5px solid #0f172a;
    border-radius: 2px;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 12px;
    font-weight: 900;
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
    border: 1.5px solid #0f172a;
    border-radius: 4px;
    padding: 6px 14px;
    font-size: 12px;
    font-weight: 700;
    color: #334155;
    box-shadow: 2px 2px 0px #0f172a;
    margin-bottom: 20px;
  }
  .dot-live {
    width: 8px;
    height: 8px;
    background: #16a34a;
    border-radius: 50%;
    box-shadow: 0 0 0 2px rgba(22, 163, 74, 0.3);
  }

  /* MARCO DEL CANVAS */
  .canvas-frame {
    width: min(920px, 100%);
    box-sizing: border-box;
    background: var(--paper);
    color: var(--ink);
    font-family: var(--font);
    border: 2.5px solid #0f172a;
    border-radius: var(--radius);
    box-shadow: 6px 6px 0px #0f172a;
    overflow: hidden;
    position: relative;
    transition: all 0.2s ease;
  }

  /* Simulador Teléfono */
  .canvas-frame.is-phone {
    width: min(390px, 100%);
    min-height: 640px;
    border: 3px solid #0f172a;
    border-radius: 28px;
    box-shadow: 8px 8px 0px #0f172a;
  }
  .phone-status-notch {
    height: 32px;
    background: rgba(15, 23, 42, 0.04);
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 0 16px;
    font-size: 11px;
    font-weight: 800;
    border-bottom: 1px solid rgba(15, 23, 42, 0.1);
  }
  .notch-pill {
    width: 80px;
    height: 14px;
    background: #0f172a;
    border-radius: 10px;
  }

  .canvas-content {
    padding: 20px;
    display: flex;
    flex-direction: column;
    gap: 14px;
  }

  /* BRANDBAR */
  .brandbar {
    display: flex;
    align-items: center;
    gap: 12px;
    border-bottom: 2px dashed color-mix(in srgb, var(--ink) 25%, transparent);
    padding-bottom: 12px;
  }
  .brand-logo, .brand-mark {
    width: 44px;
    height: 44px;
    border-radius: var(--radius);
    border: 2px solid var(--ink);
    box-shadow: 2px 2px 0px var(--ink);
    flex-shrink: 0;
  }
  .brand-logo {
    object-fit: cover;
  }
  .brand-mark {
    display: grid;
    place-items: center;
    background: var(--accent);
    color: #ffffff;
    font-size: 20px;
    font-weight: 900;
  }
  .brand-info strong {
    display: block;
    font-size: 16px;
    font-weight: 800;
    line-height: 1.2;
  }
  .brand-info span {
    display: block;
    font-size: 12px;
    opacity: 0.75;
    margin-top: 2px;
  }
  .brand-cover {
    width: 100%;
    height: 140px;
    object-fit: cover;
    border: 2px solid var(--ink);
    border-radius: var(--radius);
    box-shadow: 2px 2px 0px var(--ink);
  }

  /* HERO AMOUNT / TOTAL BOX */
  .hero-amount-box {
    background: color-mix(in srgb, var(--ink) 4%, var(--paper));
    border: 2px solid var(--ink);
    border-radius: var(--radius);
    padding: 16px;
    text-align: center;
    box-shadow: 3px 3px 0px var(--ink);
  }
  .hero-amount-label {
    font-size: 11px;
    font-weight: 800;
    letter-spacing: 0.08em;
    opacity: 0.75;
  }
  .hero-num {
    margin: 4px 0 0;
    font-size: 44px;
    font-weight: 900;
    line-height: 1;
    letter-spacing: -0.03em;
    color: var(--accent);
  }

  /* LISTAS Y FILAS OMNISERV */
  .omni-rows {
    list-style: none;
    margin: 0;
    padding: 0;
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .omni-row-item {
    background: var(--paper);
    border: 1.5px solid var(--ink);
    border-radius: var(--radius);
    padding: 10px 14px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 12px;
    box-shadow: 2px 2px 0px var(--ink);
    transition: transform 0.1s ease;
  }
  .omni-row-item.is-empty-slot {
    border-style: dashed;
    opacity: 0.65;
    box-shadow: none;
  }
  .item-desc {
    display: flex;
    flex-direction: column;
    gap: 2px;
    min-width: 0;
  }
  .item-name {
    font-size: 13.5px;
    font-weight: 800;
  }
  .item-sub {
    font-size: 11.5px;
    opacity: 0.75;
  }
  .item-price {
    font-size: 14.5px;
    font-weight: 900;
    color: var(--accent);
    flex-shrink: 0;
  }
  .item-right-actions {
    display: flex;
    align-items: center;
    gap: 10px;
    flex-shrink: 0;
  }

  .hint-badge {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    font-size: 12px;
    font-weight: 700;
    background: color-mix(in srgb, var(--accent) 15%, var(--paper));
    color: var(--ink);
    padding: 6px 10px;
    border: 1.5px solid var(--ink);
    border-radius: var(--radius);
  }
  .hint-badge.warning {
    background: #fef3c7;
    border-color: #b45309;
    color: #92400e;
  }

  /* BOTONES DE ACCIÓN NEO-BRUTALIST */
  .action-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(130px, 1fr));
    gap: 8px;
    margin-top: 4px;
  }
  .action-btn {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 6px;
    padding: 10px 14px;
    background: var(--accent);
    color: #ffffff;
    border: 2px solid var(--ink);
    border-radius: var(--radius);
    font-size: 13px;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2.5px 2.5px 0px var(--ink);
    transition: all 0.1s ease;
  }
  .action-btn:hover {
    transform: translate(-1px, -1px);
    box-shadow: 3.5px 3.5px 0px var(--ink);
  }
  .action-btn.secondary {
    background: var(--paper);
    color: var(--ink);
  }
  .action-btn.full-w {
    width: 100%;
  }

  /* PARADAS DE REPARTO */
  .omni-stops-list {
    list-style: none;
    margin: 0;
    padding: 0;
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .omni-stop-card {
    background: var(--paper);
    border: 1.5px solid var(--ink);
    border-radius: var(--radius);
    padding: 12px;
    display: flex;
    align-items: center;
    gap: 12px;
    box-shadow: 2px 2px 0px var(--ink);
    transition: opacity 0.2s ease;
  }
  .omni-stop-card.done {
    opacity: 0.5;
    background: color-mix(in srgb, var(--ink) 5%, var(--paper));
  }
  .stop-badge {
    width: 28px;
    height: 28px;
    background: var(--ink);
    color: var(--paper);
    border-radius: var(--radius);
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 13px;
    font-weight: 900;
    flex-shrink: 0;
  }
  .stop-info {
    flex: 1;
    display: flex;
    flex-direction: column;
    gap: 2px;
  }
  .stop-info strong {
    font-size: 13.5px;
    font-weight: 800;
  }
  .stop-info span {
    font-size: 12px;
    opacity: 0.8;
  }
  .stop-note {
    font-size: 11px;
    color: var(--accent);
    font-weight: 700;
  }
  .btn-mark-stop {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    padding: 6px 12px;
    background: var(--accent);
    color: #ffffff;
    border: 1.5px solid var(--ink);
    border-radius: var(--radius);
    font-size: 12px;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }
  .btn-mark-stop.is-done {
    background: #16a34a;
    border-color: #14532d;
  }

  /* COMANDAS COCINA */
  .tickets-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(160px, 1fr));
    gap: 10px;
  }
  .ticket-card {
    background: var(--paper);
    border: 2px solid var(--ink);
    border-radius: var(--radius);
    padding: 12px;
    box-shadow: 3px 3px 0px var(--ink);
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .ticket-head {
    display: flex;
    justify-content: space-between;
    align-items: center;
    border-bottom: 1px dashed color-mix(in srgb, var(--ink) 25%, transparent);
    padding-bottom: 6px;
  }
  .ticket-table {
    font-size: 12px;
    font-weight: 900;
    background: var(--ink);
    color: var(--paper);
    padding: 2px 6px;
    border-radius: 2px;
  }
  .ticket-timer {
    font-size: 11px;
    font-weight: 700;
    display: inline-flex;
    align-items: center;
    gap: 3px;
    opacity: 0.8;
  }
  .ticket-dish {
    font-size: 13.5px;
    font-weight: 800;
    line-height: 1.25;
  }
  .ticket-spec {
    font-size: 11.5px;
    color: var(--accent);
    font-weight: 700;
    margin: 0;
  }
  .btn-ticket-state {
    margin-top: auto;
    display: inline-flex;
    align-items: center;
    justify-content: center;
    gap: 5px;
    padding: 6px 10px;
    background: #f97316;
    color: #ffffff;
    border: 1.5px solid var(--ink);
    border-radius: var(--radius);
    font-size: 11.5px;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 1.5px 1.5px 0px var(--ink);
  }
  .btn-ticket-state.ready {
    background: #16a34a;
  }

  /* CORTE TURNO STEPPERS */
  .adjust-stepper-row {
    display: flex;
    justify-content: center;
    gap: 10px;
    margin-top: 10px;
  }
  .btn-step {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    padding: 6px 14px;
    background: var(--paper);
    color: var(--ink);
    border: 1.5px solid var(--ink);
    border-radius: var(--radius);
    font-size: 12px;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }
  .diff-banner {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 10px 14px;
    border: 2px solid var(--ink);
    border-radius: var(--radius);
    box-shadow: 2.5px 2.5px 0px var(--ink);
    font-size: 13px;
    font-weight: 800;
  }
  .diff-banner.positive {
    background: #dcfce7;
    color: #15803d;
  }
  .diff-banner.negative {
    background: #fee2e2;
    color: #991b1b;
  }
  .signature-box {
    border-top: 2px dashed color-mix(in srgb, var(--ink) 25%, transparent);
    padding-top: 10px;
    display: flex;
    flex-direction: column;
    font-size: 12px;
    opacity: 0.8;
  }

  /* BENTO GRID DUENO */
  .bento-grid {
    display: grid;
    grid-template-columns: 1.4fr 1fr;
    gap: 12px;
  }
  .bento-card {
    background: var(--paper);
    border: 2px solid var(--ink);
    border-radius: var(--radius);
    padding: 14px;
    box-shadow: 3px 3px 0px var(--ink);
    display: flex;
    flex-direction: column;
    gap: 4px;
  }
  .bento-card.hero {
    grid-row: span 2;
    background: color-mix(in srgb, var(--accent) 8%, var(--paper));
  }
  .bento-card.warning {
    border-color: #b45309;
    background: #fffbeb;
  }
  .bento-label {
    font-size: 11px;
    font-weight: 800;
    opacity: 0.75;
    letter-spacing: 0.05em;
  }
  .bento-val {
    font-size: 28px;
    font-weight: 900;
    letter-spacing: -0.03em;
    color: var(--accent);
    margin: 4px 0;
  }
  .bento-sub {
    font-size: 11.5px;
    opacity: 0.8;
  }
  .bento-comparison {
    font-size: 12px;
    font-weight: 700;
    color: #16a34a;
    margin-top: 6px;
  }

  /* BOTONES DE TABLA Y FILAS */
  .btn-row-action {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    padding: 5px 10px;
    background: var(--accent);
    color: #ffffff;
    border: 1.5px solid var(--ink);
    border-radius: var(--radius);
    font-size: 11.5px;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 1.5px 1.5px 0px var(--ink);
  }
  .btn-row-action.received {
    background: #16a34a;
  }
  .btn-adjust-quick {
    padding: 4px 8px;
    background: var(--ink);
    color: var(--paper);
    border: 1px solid var(--ink);
    border-radius: var(--radius);
    font-size: 11px;
    font-weight: 800;
    cursor: pointer;
  }

  /* PERSONAL Y TURNOS */
  .staff-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(180px, 1fr));
    gap: 10px;
  }
  .staff-card {
    background: var(--paper);
    border: 1.5px solid var(--ink);
    border-radius: var(--radius);
    padding: 10px;
    display: flex;
    align-items: center;
    gap: 10px;
    box-shadow: 2px 2px 0px var(--ink);
    position: relative;
  }
  .staff-card.is-missing {
    border-color: #b91c1c;
    background: #fef2f2;
  }
  .staff-avatar {
    width: 34px;
    height: 34px;
    background: var(--ink);
    color: var(--paper);
    border-radius: var(--radius);
    display: flex;
    align-items: center;
    justify-content: center;
    font-weight: 900;
    font-size: 14px;
    flex-shrink: 0;
  }
  .staff-details {
    display: flex;
    flex-direction: column;
    gap: 2px;
    min-width: 0;
  }
  .staff-details strong {
    font-size: 13px;
    font-weight: 800;
  }
  .staff-pos, .staff-shift {
    font-size: 11px;
    opacity: 0.75;
    display: inline-flex;
    align-items: center;
    gap: 4px;
  }
  .missing-badge {
    position: absolute;
    top: 6px;
    right: 6px;
    background: #b91c1c;
    color: #ffffff;
    font-size: 9px;
    font-weight: 800;
    padding: 2px 5px;
    border-radius: 2px;
  }

  /* PRECIOS Y MARGENES */
  .price-tags-row {
    display: flex;
    gap: 6px;
    margin-top: 3px;
  }
  .tag-price-mayoreo {
    font-size: 11px;
    font-weight: 700;
    background: #f1f5f9;
    border: 1px solid #cbd5e1;
    padding: 2px 6px;
    border-radius: 2px;
    color: #334155;
  }
  .tag-price-margin {
    font-size: 11px;
    font-weight: 700;
    background: #dcfce7;
    border: 1px solid #86efac;
    padding: 2px 6px;
    border-radius: 2px;
    color: #15803d;
  }

  .diff-indicator {
    font-size: 12px;
    font-weight: 800;
    padding: 3px 8px;
    border: 1.5px solid var(--ink);
    border-radius: var(--radius);
    background: #ffffff;
  }
  .diff-indicator.has-diff {
    background: #fee2e2;
    border-color: #991b1b;
    color: #991b1b;
  }

  .status-pill {
    font-size: 10.5px;
    font-weight: 800;
    padding: 3px 7px;
    border: 1px solid var(--ink);
    border-radius: var(--radius);
  }
  .status-pill.green {
    background: #dcfce7;
    color: #15803d;
  }
  .status-pill.gray {
    background: #f1f5f9;
    color: #64748b;
  }

  /* MODO TABLERO Y FOCO EN CANVAS */
  .canvas-frame[data-mode="tablero"] .omni-rows {
    display: grid;
    grid-template-columns: repeat(2, 1fr);
    gap: 10px;
  }
  .canvas-frame[data-mode="foco"] .omni-rows li:nth-child(n + 3),
  .canvas-frame[data-mode="foco"] .omni-stops-list li:nth-child(n + 2),
  .canvas-frame[data-mode="foco"] .tickets-grid .ticket-card:nth-child(n + 2) {
    display: none;
  }
  .canvas-frame[data-mode="lista"] .hero-num {
    font-size: 32px;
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
    .bento-grid {
      grid-template-columns: 1fr;
    }
    .bento-card.hero {
      grid-row: span 1;
    }
  }

  @media (max-width: 640px) {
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
    .hero-num {
      font-size: 36px;
    }
    .canvas-frame[data-mode="tablero"] .omni-rows {
      grid-template-columns: 1fr;
    }
  }
</style>
