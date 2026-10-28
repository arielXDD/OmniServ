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
  ]
</script>

<script lang="ts">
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
    { id: 'fraunces', label: 'Fraunces', family: '"Fraunces", Georgia, serif' },
    { id: 'literata', label: 'Literata', family: '"Literata", Georgia, serif' },
    { id: 'newsreader', label: 'Newsreader', family: '"Newsreader", Georgia, serif' },
    { id: 'outfit', label: 'Outfit', family: '"Outfit", "Segoe UI", sans-serif' },
    { id: 'plex', label: 'Plex Sans', family: '"IBM Plex Sans", "Segoe UI", sans-serif' },
    { id: 'mono', label: 'Plex Mono', family: '"IBM Plex Mono", ui-monospace, monospace' },
  ];

  const palettes = [
    { id: 'tinta', label: 'Tinta', ink: '#1c1915', paper: '#f6f1e7', accent: '#c4512c' },
    { id: 'noche', label: 'Noche', ink: '#f4f0e6', paper: '#16181c', accent: '#d6f25c' },
    { id: 'clinica', label: 'Clínica', ink: '#10261f', paper: '#f3f7f4', accent: '#1f8a70' },
    { id: 'mercado', label: 'Mercado', ink: '#2a1208', paper: '#fff6ea', accent: '#e23d2b' },
    { id: 'mar', label: 'Mar', ink: '#082033', paper: '#e7f2f6', accent: '#d97706' },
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
    'cobro-piso': { business: 'Ferretería El Clavo', tagline: 'Caja 2 · piso de venta', font: 'mono', palette: 'noche', mode: 'foco' },
    'agenda-staff': { business: 'Estudio Norte', tagline: 'Hoy, jueves', font: 'fraunces', palette: 'tinta', mode: 'lista' },
    'ruta-reparto': { business: 'Abarrotes Ruta 7', tagline: 'Salida 8:10', font: 'outfit', palette: 'mercado', mode: 'lista' },
    'cocina-mano': { business: 'Fonda La Mesa', tagline: 'Cocina caliente', font: 'newsreader', palette: 'mercado', mode: 'tablero' },
    'corte-turno': { business: 'Refaccionaria Vial', tagline: 'Turno de tarde', font: 'literata', palette: 'mar', mode: 'foco' },
    'tablero-dueno': { business: 'Boutique Umbral', tagline: 'Jueves 28', font: 'fraunces', palette: 'tinta', mode: 'tablero' },
    'compras-prov': { business: 'Ferretería El Clavo', tagline: 'Compras de la semana', font: 'plex', palette: 'clinica', mode: 'lista' },
    'personal-turnos': { business: 'Estudio Norte', tagline: 'Semana del 26', font: 'outfit', palette: 'clinica', mode: 'tablero' },
    'listas-precio': { business: 'Mayoreo Centro', tagline: 'Lista vigente', font: 'mono', palette: 'noche', mode: 'lista' },
    'conteo-escritorio': { business: 'Farmacia Loma', tagline: 'Pasillo frío', font: 'literata', palette: 'mar', mode: 'foco' },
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
      radius: base.font === 'mono' ? 0 : 16,
      mode: base.mode,
      businessName: base.business,
      tagline: base.tagline,
      logo: '',
      cover: '',
      features,
    };
  }

  function storageKey(id: string) {
    return `omniserv.plantilla.${id}`;
  }

  function readLook(id: string): Look {
    const base = fresh(id);
    try {
      const raw = localStorage.getItem(storageKey(id));
      if (!raw) return base;
      const saved = JSON.parse(raw) as Partial<Look>;
      return {
        ...base,
        ...saved,
        features: { ...base.features, ...(saved.features ?? {}) },
      };
    } catch {
      return base;
    }
  }

  let look = $state(fresh('cobro-piso'));
  let imageError = $state('');
  let counted = $state(1840);
  let prices = $state<Record<string, number>>({
    clavo: 18, cinta: 46, foco: 32, tubo: 89,
  });

  $effect(() => {
    look = readLook(templateId);
    imageError = '';
    counted = 1840;
  });

  function save(next: Look) {
    look = next;
    localStorage.setItem(storageKey(templateId), JSON.stringify(next));
  }

  function patch(partial: Partial<Look>) {
    save({ ...look, ...partial });
  }

  function applyPalette(id: string) {
    const palette = palettes.find((item) => item.id === id);
    if (!palette) return;
    patch({ palette: id, ink: palette.ink, paper: palette.paper, accent: palette.accent });
  }

  function toggleFeature(id: string) {
    patch({ features: { ...look.features, [id]: !look.features[id] } });
  }

  function onImage(field: 'logo' | 'cover', file: File | undefined) {
    imageError = '';
    if (!file) return;
    if (!file.type.startsWith('image/')) {
      imageError = 'Elige un archivo de imagen.';
      return;
    }
    if (file.size > 1_200_000) {
      imageError = 'La imagen debe pesar menos de 1.2 MB.';
      return;
    }
    const reader = new FileReader();
    reader.onload = () => patch({ [field]: String(reader.result) });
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
    { id: 'clavo', name: 'Clavo 2"', qty: 2, cents: 1800 },
    { id: 'cinta', name: 'Cinta de aislar', qty: 1, cents: 4600 },
  ]);
  const saleTotal = $derived(lines.reduce((sum, line) => sum + line.cents * line.qty, 0));

  const stops = [
    { id: '1', who: 'Doña Lupe', where: 'Morelos 18', note: 'Tocar el zaguán' },
    { id: '2', who: 'Taller Díaz', where: 'Industrial 4', note: 'Dejar en recepción' },
    { id: '3', who: 'Casa Herrera', where: 'Loma 220', note: 'Preguntar por Raúl' },
  ];
  let doneStops = $state<Record<string, boolean>>({});

  const tickets = [
    { id: '12', table: 'Mesa 4', dish: 'Caldo y dos aguas', note: 'Sin cebolla', min: 6 },
    { id: '13', table: 'Mesa 1', dish: 'Huevos con chorizo', note: 'Bien cocidos', min: 2 },
    { id: '14', table: 'Para llevar', dish: 'Tres tacos de guisado', note: '', min: 11 },
  ];
  let ticketState = $state<Record<string, string>>({ '12': 'Fuego', '13': 'Pase', '14': 'En cola' });

  const visits = [
    { time: '10:00', who: 'Mara Solís', what: 'Corte' },
    { time: '10:40', who: 'Iván Cruz', what: 'Barba' },
    { time: '11:20', who: 'Hueco', what: 'Libre' },
    { time: '12:00', who: 'Elena Paz', what: 'Tinte' },
  ];

  const orders = [
    { id: 'OC-18', who: 'Aceros del Norte', when: 'Mañana', total: 428000, open: true },
    { id: 'OC-19', who: 'Pinturas Lima', when: 'Viernes', total: 96000, open: true },
    { id: 'OC-17', who: 'Tornillería Sur', when: 'Ayer', total: 154000, open: false },
  ];
  let received = $state<Record<string, boolean>>({});

  const staff = [
    { name: 'Ana', place: 'Caja', shift: 'Mañana', missing: false },
    { name: 'Luis', place: 'Piso', shift: 'Tarde', missing: false },
    { name: 'Rosa', place: 'Almacén', shift: 'Mañana', missing: true },
    { name: 'Hugo', place: 'Piso', shift: 'Mañana', missing: false },
  ];

  const counts = [
    { name: 'Paracetamol 500', system: 24, physical: 22 },
    { name: 'Venda 10 cm', system: 11, physical: 11 },
    { name: 'Alcohol 1 L', system: 8, physical: 6 },
  ];
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,560;9..144,680&family=IBM+Plex+Mono:wght@500;600&family=IBM+Plex+Sans:wght@400;600&family=Literata:opsz,wght@7..72,560;7..72,680&family=Newsreader:opsz,wght@6..72,500;6..72,650&family=Outfit:wght@460;640&display=swap" />
</svelte:head>

<div class="studio">
  <aside class="panel">
    <button type="button" class="back" onclick={onBack}>Volver a plantillas</button>
    <p class="kicker">{card.surface === 'phone' ? 'Plantilla de teléfono' : 'Plantilla web'} · negocio</p>
    <h1>{card.name}</h1>
    <p class="lede">{card.summary}</p>

    <label class="field">Nombre del negocio
      <input value={look.businessName} maxlength="48" oninput={(e) => patch({ businessName: (e.currentTarget as HTMLInputElement).value })} />
    </label>
    <label class="field">Frase corta
      <input value={look.tagline} maxlength="48" oninput={(e) => patch({ tagline: (e.currentTarget as HTMLInputElement).value })} />
    </label>

    <div class="field">
      <span>Logo</span>
      <input type="file" accept="image/*" aria-label="Subir logo" onchange={(e) => onImage('logo', (e.currentTarget as HTMLInputElement).files?.[0])} />
      {#if look.logo}<button type="button" class="textish" onclick={() => patch({ logo: '' })}>Quitar logo</button>{/if}
    </div>
    <div class="field">
      <span>Imagen del local o del producto</span>
      <input type="file" accept="image/*" aria-label="Subir imagen" onchange={(e) => onImage('cover', (e.currentTarget as HTMLInputElement).files?.[0])} />
      {#if look.cover}<button type="button" class="textish" onclick={() => patch({ cover: '' })}>Quitar imagen</button>{/if}
    </div>
    {#if imageError}<p class="err">{imageError}</p>{/if}

    <fieldset>
      <legend>Tipografía</legend>
      <div class="choices">
        {#each fonts as font (font.id)}
          <button type="button" class:on={look.font === font.id} style:font-family={font.family} onclick={() => patch({ font: font.id })}>{font.label}</button>
        {/each}
      </div>
    </fieldset>

    <fieldset>
      <legend>Colores</legend>
      <div class="swatches">
        {#each palettes as palette (palette.id)}
          <button type="button" class:on={look.palette === palette.id} onclick={() => applyPalette(palette.id)} aria-label={palette.label}>
            <i style:background={palette.paper}></i>
            <i style:background={palette.ink}></i>
            <i style:background={palette.accent}></i>
          </button>
        {/each}
      </div>
      <div class="custom-colors">
        <label>Tinta <input type="color" value={look.ink} oninput={(e) => patch({ palette: 'custom', ink: (e.currentTarget as HTMLInputElement).value })} /></label>
        <label>Fondo <input type="color" value={look.paper} oninput={(e) => patch({ palette: 'custom', paper: (e.currentTarget as HTMLInputElement).value })} /></label>
        <label>Acento <input type="color" value={look.accent} oninput={(e) => patch({ palette: 'custom', accent: (e.currentTarget as HTMLInputElement).value })} /></label>
      </div>
    </fieldset>

    <fieldset>
      <legend>Diseño</legend>
      <div class="choices">
        <button type="button" class:on={look.mode === 'foco'} onclick={() => patch({ mode: 'foco' })}>Enfoque</button>
        <button type="button" class:on={look.mode === 'lista'} onclick={() => patch({ mode: 'lista' })}>Lista</button>
        <button type="button" class:on={look.mode === 'tablero'} onclick={() => patch({ mode: 'tablero' })}>Tablero</button>
        <button type="button" class:on={look.radius === 0} onclick={() => patch({ radius: 0 })}>Esquinas rectas</button>
        <button type="button" class:on={look.radius === 16} onclick={() => patch({ radius: 16 })}>Suaves</button>
        <button type="button" class:on={look.radius === 28} onclick={() => patch({ radius: 28 })}>Redondas</button>
      </div>
    </fieldset>

    <fieldset>
      <legend>Funciones</legend>
      {#each featureCatalog[templateId] ?? [] as feat (feat.id)}
        <label class="check">
          <input type="checkbox" checked={on(feat.id)} onchange={() => toggleFeature(feat.id)} />
          {feat.label}
        </label>
      {/each}
    </fieldset>

    <button type="button" class="textish" onclick={resetLook}>Volver al diseño original</button>
  </aside>

  <div class="stage">
    <div
      class="canvas"
      class:phone={card.surface === 'phone'}
      data-mode={look.mode}
      style:--ink={look.ink}
      style:--paper={look.paper}
      style:--accent={look.accent}
      style:--radius="{look.radius}px"
      style:--font={fontFamily}
    >
      <header class="brandbar">
        {#if look.logo}
          <img class="logo" src={look.logo} alt="Logo de {look.businessName}" />
        {:else}
          <span class="mark">{look.businessName.slice(0, 1) || 'O'}</span>
        {/if}
        <div>
          <strong>{look.businessName || 'Tu negocio'}</strong>
          <span>{look.tagline}</span>
        </div>
      </header>
      {#if look.cover}
        <img class="cover" src={look.cover} alt="" />
      {/if}

      {#if templateId === 'cobro-piso'}
        {#if look.mode !== 'lista'}
          <p class="hero-num">{money(saleTotal)}</p>
        {/if}
        <ul class="rows">
          {#each lines as line (line.id)}
            <li>
              <span>{line.name} × {line.qty}</span>
              <span>{money(line.cents * line.qty)}</span>
            </li>
          {/each}
        </ul>
        {#if on('propina')}<p class="hint">Propina sugerida {money(Math.round(saleTotal * 0.1))}</p>{/if}
        <div class="pay-row">
          {#if on('efectivo')}<button type="button" onclick={() => lines = [...lines, { id: crypto.randomUUID(), name: 'Clavo 2"', qty: 1, cents: 1800 }]}>Efectivo</button>{/if}
          {#if on('tarjeta')}<button type="button">Tarjeta</button>{/if}
          {#if on('fiado')}<button type="button">Fiado</button>{/if}
        </div>
      {:else if templateId === 'agenda-staff'}
        {#if on('siguiente') && look.mode !== 'lista'}
          <p class="hero-num">10:00</p>
          <p class="hint">Mara Solís · Corte</p>
        {/if}
        <ul class="rows">
          {#each visits as visit}
            {#if visit.what !== 'Libre' || on('huecos')}
              <li>
                <span>{visit.time} {visit.who}</span>
                <span>{visit.what}</span>
              </li>
            {/if}
          {/each}
        </ul>
        {#if on('llegada')}<button type="button" class="wide">Llegó</button>{/if}
      {:else if templateId === 'ruta-reparto'}
        <ol class="stops">
          {#each stops as stop, index}
            <li class:done={doneStops[stop.id]}>
              {#if on('orden')}<b>{index + 1}</b>{/if}
              <div>
                <strong>{stop.who}</strong>
                <span>{stop.where}</span>
                {#if on('puerta')}<small>{stop.note}</small>{/if}
              </div>
              {#if on('entregado')}
                <button type="button" onclick={() => doneStops = { ...doneStops, [stop.id]: !doneStops[stop.id] }}>
                  {doneStops[stop.id] ? 'Entregado' : 'Entregar'}
                </button>
              {/if}
            </li>
          {/each}
        </ol>
      {:else if templateId === 'cocina-mano'}
        <ul class="tickets">
          {#each tickets as ticket (ticket.id)}
            <li>
              {#if on('mesa')}<b>{ticket.table}</b>{/if}
              <strong>{ticket.dish}</strong>
              {#if on('nota') && ticket.note}<small>{ticket.note}</small>{/if}
              {#if on('tiempo')}<span>{ticket.min} min</span>{/if}
              {#if on('estado')}
                <button type="button" onclick={() => ticketState = { ...ticketState, [ticket.id]: ticketState[ticket.id] === 'Pase' ? 'En cola' : 'Pase' }}>
                  {ticketState[ticket.id]}
                </button>
              {/if}
            </li>
          {/each}
        </ul>
      {:else if templateId === 'corte-turno'}
        {#if on('esperado')}<p class="hint">El sistema espera {money(186000)}</p>{/if}
        {#if on('cajon')}
          <p class="hero-num">{money(counted * 100)}</p>
          <div class="pay-row">
            <button type="button" onclick={() => counted = Math.max(0, counted - 20)}>− $20</button>
            <button type="button" onclick={() => counted += 20}>+ $20</button>
          </div>
        {/if}
        {#if on('diferencia')}<p class="hint">Diferencia {money(counted * 100 - 186000)}</p>{/if}
        {#if on('firma')}<p class="hint">{look.tagline}</p>{/if}
      {:else if templateId === 'tablero-dueno'}
        <div class="bento">
          {#if on('venta')}
            <article>
              <span>Vendido hoy</span>
              <strong>{money(1284000)}</strong>
              {#if on('ayer')}<small>Ayer {money(980000)}</small>{/if}
            </article>
          {/if}
          {#if on('abiertos')}
            <article><span>Tickets abiertos</span><strong>4</strong></article>
          {/if}
          {#if on('stock')}
            <article><span>Por acabarse</span><strong>Camisa lino · 2</strong></article>
          {/if}
        </div>
      {:else if templateId === 'compras-prov'}
        {#if on('ordenes')}
          <ul class="rows">
            {#each orders as order (order.id)}
              <li>
                <span>{order.id} · {order.who}{#if on('fecha')} · {order.when}{/if}</span>
                <span>
                  {#if on('total')}{money(order.total)}{/if}
                  {#if on('recibido') && order.open}
                    <button type="button" onclick={() => received = { ...received, [order.id]: !received[order.id] }}>
                      {received[order.id] ? 'Recibido' : 'Recibir'}
                    </button>
                  {/if}
                </span>
              </li>
            {/each}
          </ul>
        {/if}
      {:else if templateId === 'personal-turnos'}
        <ul class="people">
          {#each staff as person}
            {#if !person.missing || on('falta')}
              <li class:missing={person.missing && on('falta')}>
                <strong>{person.name}</strong>
                {#if on('lugar')}<span>{person.place}</span>{/if}
                {#if on('horario')}<span>{person.shift}</span>{/if}
                {#if person.missing && on('falta')}<em>No llegó</em>{/if}
              </li>
            {/if}
          {/each}
        </ul>
        {#if on('semana')}<p class="hint">Lun a sáb · domingo cerrado</p>{/if}
      {:else if templateId === 'listas-precio'}
        <ul class="rows">
          {#each Object.entries(prices) as [id, cents] (id)}
            <li>
              <span>{id}</span>
              <span>
                {#if on('mostrador')}{money(cents * 100)}{/if}
                {#if on('mayoreo')} <small>mayoreo {money(Math.round(cents * 80))}</small>{/if}
                {#if on('margen')}<small> margen 32%</small>{/if}
                {#if on('editar')}
                  <button type="button" onclick={() => prices = { ...prices, [id]: cents + 1 }}>+$1</button>
                {/if}
              </span>
            </li>
          {/each}
        </ul>
      {:else if templateId === 'conteo-escritorio'}
        <ul class="rows">
          {#each counts as row}
            <li>
              <span>{row.name}</span>
              <span>
                {#if on('sistema')}sistema {row.system}{/if}
                {#if on('fisico')} · contado {row.physical}{/if}
                {#if on('diff')} · dif. {row.physical - row.system}{/if}
              </span>
            </li>
          {/each}
        </ul>
        {#if on('motivo')}<p class="hint">Merma anotada: caducidad en anaquel frío.</p>{/if}
      {/if}
    </div>
  </div>
</div>

<style>
  .studio {
    min-height: 100vh;
    min-width: 0;
    display: grid;
    grid-template-columns: minmax(280px, 360px) minmax(0, 1fr);
    background: #e7e2d8;
    color: #1c1915;
    font-family: "IBM Plex Sans", "Segoe UI", sans-serif;
  }
  .panel {
    min-width: 0;
    padding: 20px 18px 40px;
    background: #f7f4ee;
    border-right: 1px solid #d9d2c5;
    display: flex;
    flex-direction: column;
    gap: 12px;
  }
  .panel h1 { margin: 0; font-size: 28px; line-height: 1.1; letter-spacing: -0.03em; }
  .lede, .kicker { margin: 0; color: #5c564c; line-height: 1.45; }
  .kicker { font-size: 13px; }
  .back, .textish, .choices button, .pay-row button, .wide, .rows button, .stops button, .tickets button {
    font: inherit;
    cursor: pointer;
  }
  .back, .textish {
    align-self: flex-start;
    background: transparent;
    border: 0;
    padding: 8px 0;
    color: #1c1915;
    text-decoration: underline;
    text-underline-offset: 3px;
  }
  .field, fieldset { display: flex; flex-direction: column; gap: 6px; border: 0; margin: 0; padding: 0; }
  legend { font-weight: 650; margin-bottom: 4px; }
  input[type="text"], input:not([type]), .field input[type="file"] { font: inherit; max-width: 100%; }
  .field input:not([type="file"]):not([type="color"]) {
    border: 1px solid #1c1915;
    background: #fff;
    border-radius: 8px;
    padding: 10px 12px;
    font-size: 16px;
  }
  .choices, .swatches, .custom-colors { display: flex; flex-wrap: wrap; gap: 8px; }
  .choices button {
    min-height: 44px;
    padding: 8px 12px;
    border: 1px solid #1c1915;
    background: #fff;
    border-radius: 999px;
  }
  .choices button.on { background: #1c1915; color: #f6f1e7; }
  .swatches button {
    width: 64px;
    height: 44px;
    display: flex;
    padding: 4px;
    gap: 3px;
    border: 1px solid transparent;
    background: #fff;
    border-radius: 8px;
    cursor: pointer;
  }
  .swatches button.on { border-color: #1c1915; }
  .swatches i { flex: 1; border-radius: 4px; }
  .custom-colors label { display: flex; align-items: center; gap: 6px; font-size: 14px; }
  .check { display: flex; align-items: center; gap: 8px; min-height: 36px; }
  .err { color: #9f1239; margin: 0; }
  .stage { min-width: 0; padding: 28px 16px 48px; display: flex; justify-content: center; align-items: flex-start; }
  .canvas {
    width: min(920px, 100%);
    max-width: 100%;
    box-sizing: border-box;
    background: var(--paper);
    color: var(--ink);
    font-family: var(--font);
    border-radius: var(--radius);
    padding: 22px;
    display: flex;
    flex-direction: column;
    gap: 14px;
    box-shadow: 0 18px 50px rgba(28, 25, 21, 0.12);
  }
  .canvas.phone { width: min(390px, 100%); max-width: 100%; min-height: 640px; }
  .canvas[data-mode="tablero"] .rows, .canvas[data-mode="tablero"] .people, .canvas[data-mode="tablero"] .tickets, .canvas[data-mode="tablero"] .bento {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 10px;
  }
  .canvas[data-mode="foco"] .rows li:nth-child(n + 3),
  .canvas[data-mode="foco"] .stops li:nth-child(n + 2),
  .canvas[data-mode="foco"] .tickets li:nth-child(n + 2) { display: none; }
  .canvas[data-mode="lista"] .hero-num { font-size: 28px; }
  .brandbar { display: flex; align-items: center; gap: 12px; }
  .brandbar strong, .brandbar span { display: block; }
  .brandbar span, .hint, small { color: color-mix(in srgb, var(--ink) 68%, var(--paper)); }
  .mark, .logo {
    width: 48px; height: 48px; border-radius: var(--radius); object-fit: cover; flex: none;
  }
  .mark {
    display: grid; place-items: center; background: var(--accent); color: var(--paper); font-size: 22px;
  }
  .cover { width: 100%; height: 140px; object-fit: cover; border-radius: var(--radius); }
  .hero-num { margin: 0; font-size: 64px; line-height: 0.95; letter-spacing: -0.04em; }
  .rows, .stops, .tickets, .people, .bento { list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 8px; }
  .rows li, .stops li, .people li, .bento article, .tickets li {
    display: flex; justify-content: space-between; gap: 10px; align-items: center;
    padding: 12px; border: 1px solid color-mix(in srgb, var(--ink) 22%, transparent); border-radius: var(--radius);
  }
  .stops li { align-items: flex-start; }
  .stops li.done { opacity: 0.45; }
  .stops b { font-size: 20px; }
  .tickets li, .people li, .bento article { flex-direction: column; align-items: flex-start; }
  .people li.missing { outline: 2px solid var(--accent); }
  .pay-row { display: flex; flex-wrap: wrap; gap: 8px; }
  .pay-row button, .wide, .rows button, .stops button, .tickets button {
    min-height: 44px; padding: 8px 14px; border: 0; border-radius: var(--radius);
    background: var(--accent); color: var(--paper); font-family: inherit;
  }
  .wide { width: 100%; }
  .bento { display: grid; grid-template-columns: 1.4fr 1fr; gap: 10px; }
  .bento article strong { font-size: 32px; letter-spacing: -0.03em; }
  .bento article:first-child { grid-row: span 2; }
  @media (max-width: 900px) {
    .studio { grid-template-columns: 1fr; }
    .panel { border-right: 0; border-bottom: 1px solid #d9d2c5; }
    .hero-num { font-size: 48px; }
  }
</style>
