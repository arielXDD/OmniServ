<script lang="ts">
  import {
    ArrowLeft,
    Boxes,
    Barcode,
    ScanLine,
    Search,
    Plus,
    Minus,
    ArrowUpDown,
    AlertTriangle,
    CheckCircle2,
    History,
    FileSpreadsheet,
    Warehouse,
    Tag,
    Layers,
    Filter,
    SlidersHorizontal,
    QrCode,
    Sparkles,
    Calendar,
    Building2,
    RefreshCw,
    Trash2,
    Eye,
    TrendingDown,
    TrendingUp,
    Smartphone,
    Key,
    Download,
    Check,
    Lock,
    Unlock,
    Shield,
    CloudDownload,
    PackageCheck,
    RotateCcw,
    Sliders,
    Type,
    Palette,
    Layout,
    CheckSquare,
    Image,
    Monitor
  } from 'lucide-svelte';
  import EditorTabs from '../lib/EditorTabs.svelte';

  // En celular y tablet: se ve la vista previa o el editor, uno a la vez.
  let editorTab = $state<'preview' | 'edit'>('preview');

  interface Props {
    tenantName?: string;
    onBack?: () => void;
    onClosePortal?: () => void;
  }

  let { tenantName = 'Abarrotes & Carnes La Esmeralda', onBack, onClosePortal }: Props = $props();

  function handleExit() {
    if (onBack) onBack();
    else if (onClosePortal) onClosePortal();
  }

  type TabMode = 'almacen' | 'entradas' | 'auditoria' | 'lotes';
  let currentTab = $state<TabMode>('almacen');

  type Category = 'todos' | 'carnes' | 'abarrotes' | 'lacteos' | 'bebidas';
  let selectedCategory = $state<Category>('todos');
  let searchQuery = $state('');
  let selectedBranch = $state('Matriz Centro');
  let filterLowStock = $state(false);

  interface ItemStock {
    id: string;
    sku: string;
    barcode: string;
    name: string;
    category: Category;
    unit: 'kg' | 'pza' | 'caja' | 'litro';
    stock: number;
    minStock: number;
    cost: number;
    price: number;
    batch?: string;
    expiresAt?: string;
    location: string;
    isWeighable?: boolean;
    image?: string;
  }

  let inventory = $state<ItemStock[]>([
    {
      id: 'inv-1',
      sku: 'CAR-ARR-01',
      barcode: '750100234001',
      name: 'Arrachera Marinada Premium Suave',
      category: 'carnes',
      unit: 'kg',
      stock: 14.85,
      minStock: 25.0,
      cost: 175.0,
      price: 249.0,
      batch: 'L-2026-0922',
      expiresAt: '2026-09-29',
      location: 'Cámara Fría 1 - Pasillo A',
      isWeighable: true
    },
    {
      id: 'inv-2',
      sku: 'CAR-RIB-02',
      barcode: '750100234002',
      name: 'Rib Eye Corte Grueso Choice',
      category: 'carnes',
      unit: 'kg',
      stock: 32.4,
      minStock: 15.0,
      cost: 290.0,
      price: 399.0,
      batch: 'L-2026-0920',
      expiresAt: '2026-10-04',
      location: 'Vitrina Principal 02',
      isWeighable: true
    },
    {
      id: 'inv-3',
      sku: 'CAR-MOL-03',
      barcode: '750100234003',
      name: 'Carne Molida Especial 90/10',
      category: 'carnes',
      unit: 'kg',
      stock: 6.2,
      minStock: 20.0,
      cost: 110.0,
      price: 159.0,
      batch: 'L-2026-0924',
      expiresAt: '2026-09-27',
      location: 'Vitrina 01 - Charola 3',
      isWeighable: true
    },
    {
      id: 'inv-4',
      sku: 'ABA-ACE-01',
      barcode: '750103045012',
      name: 'Aceite Vegetal Mixto 1L (Caja x 12)',
      category: 'abarrotes',
      unit: 'caja',
      stock: 48,
      minStock: 20,
      cost: 410.0,
      price: 520.0,
      batch: 'L-ABR-881',
      expiresAt: '2027-03-15',
      location: 'Almacén Seco - Tarima 4',
      isWeighable: false
    },
    {
      id: 'inv-5',
      sku: 'ABA-ARR-02',
      barcode: '750103045099',
      name: 'Arroz Super Extra 1kg Costal 25kg',
      category: 'abarrotes',
      unit: 'pza',
      stock: 5,
      minStock: 12,
      cost: 480.0,
      price: 610.0,
      batch: 'L-AR-2401',
      expiresAt: '2027-01-20',
      location: 'Estantería B - Nivel 2',
      isWeighable: false
    },
    {
      id: 'inv-6',
      sku: 'LAC-QUE-01',
      barcode: '750221349001',
      name: 'Queso Oaxaca Artesanal de Hebra',
      category: 'lacteos',
      unit: 'kg',
      stock: 8.5,
      minStock: 18.0,
      cost: 120.0,
      price: 175.0,
      batch: 'L-OX-0921',
      expiresAt: '2026-10-02',
      location: 'Refrigerador 03',
      isWeighable: true
    },
    {
      id: 'inv-7',
      sku: 'BEB-REF-01',
      barcode: '750105530005',
      name: 'Refresco Cola Familiar 3 Litros',
      category: 'bebidas',
      unit: 'pza',
      stock: 84,
      minStock: 30,
      cost: 38.5,
      price: 52.0,
      batch: 'L-CC-9902',
      expiresAt: '2027-05-10',
      location: 'Pasillo 1 - Cabecera',
      isWeighable: false
    }
  ]);

  // Auditoría rápida (Conteo físico)
  let countingMode = $state(false);
  let auditCounts = $state<Record<string, number>>({});

  // Modal para ajuste rápido o nuevo producto
  let selectedItemForAdjust = $state<ItemStock | null>(null);
  let adjustType = $state<'entrada' | 'salida' | 'merma'>('entrada');
  let adjustQty = $state<number>(1);
  let adjustNote = $state('');

  // Scanner Simulator
  let scannerActive = $state(false);
  let scannedCode = $state('');
  let scanToast = $state<string | null>(null);

  // Nuevo Producto Modal
  let showNewProductModal = $state(false);
  let newName = $state('');
  let newSku = $state('');
  let newBarcode = $state('');
  let newCategory = $state<Category>('carnes');
  let newUnit = $state<'kg' | 'pza' | 'caja' | 'litro'>('kg');
  let newStock = $state(10);
  let newMinStock = $state(5);
  let newCost = $state(100);
  let newPrice = $state(140);
  let newLocation = $state('');

  // Historial de movimientos
  interface Movement {
    id: string;
    sku: string;
    name: string;
    type: 'entrada' | 'salida' | 'merma' | 'ajuste';
    qty: number;
    unit: string;
    date: string;
    user: string;
    note: string;
  }

  let movements = $state<Movement[]>([
    {
      id: 'mov-101',
      sku: 'CAR-ARR-01',
      name: 'Arrachera Marinada Premium',
      type: 'entrada',
      qty: 30.0,
      unit: 'kg',
      date: 'Hoy, 14:20',
      user: 'Don Roberto (Encargado)',
      note: 'Recepción proveedor Carnes del Norte'
    },
    {
      id: 'mov-102',
      sku: 'CAR-ARR-01',
      name: 'Arrachera Marinada Premium',
      type: 'salida',
      qty: 15.15,
      unit: 'kg',
      date: 'Hoy, 13:10',
      user: 'Terminal POS Mostrador #1',
      note: 'Ventas de corte en báscula'
    },
    {
      id: 'mov-103',
      sku: 'CAR-MOL-03',
      name: 'Carne Molida Especial 90/10',
      type: 'merma',
      qty: 1.5,
      unit: 'kg',
      date: 'Hoy, 11:00',
      user: 'Téc. Carnicero Javier',
      note: 'Merma por recorte y desangrado'
    },
    {
      id: 'mov-104',
      sku: 'ABA-ACE-01',
      name: 'Aceite Vegetal Mixto 1L',
      type: 'entrada',
      qty: 24,
      unit: 'caja',
      date: 'Ayer, 18:45',
      user: 'Don Roberto',
      note: 'Factura F-8991 Distribuidora Abarrotera'
    }
  ]);

  const filteredItems = $derived(
    inventory.filter(item => {
      const matchCat = selectedCategory === 'todos' || item.category === selectedCategory;
      const matchQuery = !searchQuery ||
        item.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
        item.sku.toLowerCase().includes(searchQuery.toLowerCase()) ||
        item.barcode.includes(searchQuery);
      const matchLow = !filterLowStock || item.stock <= item.minStock;
      return matchCat && matchQuery && matchLow;
    })
  );

  const totalValuation = $derived(
    inventory.reduce((sum, item) => sum + (item.stock * item.cost), 0)
  );

  const totalSaleValue = $derived(
    inventory.reduce((sum, item) => sum + (item.stock * item.price), 0)
  );

  const lowStockCount = $derived(
    inventory.filter(i => i.stock <= i.minStock).length
  );

  function triggerScanSimulation(barcode: string) {
    scannerActive = true;
    scannedCode = barcode;
    const found = inventory.find(i => i.barcode === barcode);
    if (found) {
      scanToast = `Código detectado: ${found.name} (${found.stock} ${found.unit} en existencia)`;
      selectedItemForAdjust = found;
    } else {
      scanToast = `Código ${barcode} no registrado. ¿Deseas darlo de alta?`;
    }
    setTimeout(() => {
      scanToast = null;
    }, 4500);
  }

  function applyAdjust() {
    if (!selectedItemForAdjust || adjustQty <= 0) return;
    const delta = adjustType === 'entrada' ? adjustQty : -adjustQty;
    selectedItemForAdjust.stock = Math.max(0, Number((selectedItemForAdjust.stock + delta).toFixed(2)));

    movements.unshift({
      id: 'mov-' + Math.floor(1000 + Math.random() * 9000),
      sku: selectedItemForAdjust.sku,
      name: selectedItemForAdjust.name,
      type: adjustType,
      qty: adjustQty,
      unit: selectedItemForAdjust.unit,
      date: 'Justo ahora',
      user: 'Supervisor Móvil',
      note: adjustNote.trim() || (adjustType === 'entrada' ? 'Reabastecimiento manual' : 'Ajuste operativo')
    });

    selectedItemForAdjust = null;
    adjustQty = 1;
    adjustNote = '';
  }

  function handleCreateProduct() {
    if (!newName.trim() || newPrice <= 0) return;
    const autoSku = newSku.trim() || 'SKU-' + Math.floor(1000 + Math.random() * 9000);
    const autoBarcode = newBarcode.trim() || '750' + Math.floor(100000000 + Math.random() * 900000000);

    inventory.push({
      id: 'inv-' + (inventory.length + 1),
      sku: autoSku,
      barcode: autoBarcode,
      name: newName.trim(),
      category: newCategory,
      unit: newUnit,
      stock: newStock,
      minStock: newMinStock,
      cost: newCost,
      price: newPrice,
      location: newLocation.trim() || 'Anaquel General',
      isWeighable: newUnit === 'kg'
    });

    movements.unshift({
      id: 'mov-' + Math.floor(1000 + Math.random() * 9000),
      sku: autoSku,
      name: newName.trim(),
      type: 'entrada',
      qty: newStock,
      unit: newUnit,
      date: 'Justo ahora',
      user: 'Alta en Catálogo Móvil',
      note: 'Inventario inicial registrado'
    });

    showNewProductModal = false;
    newName = '';
    newSku = '';
    newBarcode = '';
    newStock = 10;
    newPrice = 140;
    newCost = 100;
  }

  // ─── LÓGICA DE CLAVE DE PLANTILLA Y DESCARGA MODULAR MÓVIL ────────────────
  // Inicia en estado "bloqueado / sin módulos" si no se ha activado la clave
  let isAppActivated = $state(false);
  let templateKeyInput = $state('');
  let activationError = $state('');
  let isDownloadingModule = $state(false);
  let downloadProgress = $state(0);
  let downloadStatusText = $state('');
  let unlockedModuleName = $state('');
  let showActivationModal = $state(false);

  // Este componente es un SIMULADOR de la app móvil para la galería de plantillas.
  // Ya no hay claves fijas que "desbloqueen" nada (antes OMNI-*-2026, iguales para
  // todos: hallazgo C4). Los códigos reales los genera el servidor y se canjean en la
  // app del teléfono (POST /activation/redeem); aquí solo se muestran demostraciones.
  const DEMO_TEMPLATES: Record<string, { name: string; type: string; summary: string }> = {
    inventario: {
      name: 'Gestor de Almacén & Inventario Físico',
      type: 'inventario',
      summary: 'Módulos de pesaje, kardex, auditoría, mermas y escaneo de códigos para abarrotes y carnes.'
    },
    caja: {
      name: 'Punto de Venta & Caja Móvil',
      type: 'caja',
      summary: 'Módulos de turnos de efectivo, cobro con tarjeta, tickets y cortes de caja.'
    },
    full: {
      name: 'Paquete Completo Operación Pro',
      type: 'full',
      summary: 'Todos los servicios de mostrador, almacén, agenda de citas y auditoría sincronizados.'
    }
  };

  // Un código real tiene el formato OMNI-XXXX-XXXX-XXXX; el simulador no lo canjea.
  function activateWithKey() {
    const key = templateKeyInput.trim();
    activationError = key
      ? 'Este es un simulador: los códigos de activación reales se ingresan en la app OmniServ del teléfono. Usa "Ver demostración" para recorrer la app.'
      : 'Ingresa tu código o usa "Ver demostración".';
  }

  async function startDemo(templateId: string) {
    activationError = '';
    const templateInfo = DEMO_TEMPLATES[templateId];
    if (!templateInfo) return;

    isDownloadingModule = true;
    downloadProgress = 0;
    unlockedModuleName = templateInfo.name;
    downloadStatusText = 'Preparando demostración (sin conexión con el servidor)...';

    // Simulación de descarga por etapas de los módulos correspondientes
    await new Promise(r => setTimeout(r, 600));
    downloadProgress = 25;
    downloadStatusText = `Descargando paquetes de ${templateInfo.name}...`;

    await new Promise(r => setTimeout(r, 700));
    downloadProgress = 60;
    downloadStatusText = 'Configurando base de datos local y catálogo de productos...';

    await new Promise(r => setTimeout(r, 650));
    downloadProgress = 90;
    downloadStatusText = 'Sincronizando lectores de códigos de barras y báscula...';

    await new Promise(r => setTimeout(r, 500));
    downloadProgress = 100;
    downloadStatusText = '¡Instalación completada con éxito!';

    await new Promise(r => setTimeout(r, 400));
    isDownloadingModule = false;
    isAppActivated = true;
    showActivationModal = false;
    scanToast = `¡Plantilla "${templateInfo.name}" instalada y lista para operar!`;
    setTimeout(() => { scanToast = null; }, 5000);
  }

  function resetAppToEmpty() {
    isAppActivated = false;
    templateKeyInput = '';
    activationError = '';
  }

  import { studioFonts, studioPalettes, type Look } from '../lib/studioLook';

  const fonts = studioFonts;
  const palettes = studioPalettes;

  const featureCatalog = [
    { id: 'scanner', label: 'Escáner de código de barras' },
    { id: 'criticos', label: 'Filtro de stock crítico' },
    { id: 'kardex', label: 'Módulo Kardex / Movimientos' },
    { id: 'auditoria', label: 'Módulo Conteo / Auditoría física' },
    { id: 'alta', label: 'Botón alta de nuevo producto' },
    { id: 'lotes', label: 'Etiquetas de lote y caducidad' }
  ];

  const defaultLook: Look = {
    font: 'sans',
    palette: 'omniserv',
    ink: '#0f172a',
    paper: '#f8fafc',
    accent: '#0284c7',
    radius: 4,
    mode: 'foco',
    businessName: 'Abarrotes & Carnes La Esmeralda',
    tagline: 'Terminal Móvil · Almacén & POS',
    logo: '',
    cover: '',
    features: {
      scanner: true,
      criticos: true,
      kardex: true,
      auditoria: true,
      alta: true,
      lotes: true
    }
  };

  const storageKey = 'omniserv.plantilla-movil.gestor-inventario';

  function loadInitialLook(): Look {
    try {
      const raw = localStorage.getItem(storageKey);
      if (!raw) return defaultLook;
      return { ...defaultLook, ...JSON.parse(raw) };
    } catch {
      return defaultLook;
    }
  }

  let look = $state<Look>(loadInitialLook());
  let imageError = $state('');

  function persistLook(next: Look) {
    try {
      localStorage.setItem(storageKey, JSON.stringify(next));
    } catch {
      /* quota exceeded or private mode */
    }
  }

  function patchLook(partial: Partial<Look>) {
    look = { ...look, ...partial };
    persistLook(look);
  }

  function applyPalette(id: string) {
    const p = palettes.find((item) => item.id === id);
    if (!p) return;
    patchLook({ palette: p.id, ink: p.ink, paper: p.paper, accent: p.accent });
  }

  function toggleFeature(id: string) {
    const current = look.features[id] !== false;
    patchLook({ features: { ...look.features, [id]: !current } });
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
        patchLook(kind === 'logo' ? { logo: reader.result } : { cover: reader.result });
      }
    };
    reader.readAsDataURL(file);
  }

  function resetLook() {
    localStorage.removeItem(storageKey);
    look = { ...defaultLook };
  }

  const fontFamily = $derived(fonts.find((item) => item.id === look.font)?.family ?? fonts[0].family);
  const on = (id: string) => look.features[id] !== false;

</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,560;9..144,680&family=Literata:opsz,wght@7..72,560;7..72,680&family=Newsreader:opsz,wght@6..72,500;6..72,650&family=Outfit:wght@500;700&display=swap" />
</svelte:head>

<div class="studio-wrapper">
  <!-- Barra Superior OmniServ -->
  <header class="studio-topbar">
    <div class="topbar-left">
      <button type="button" class="btn-topbar-back" onclick={handleExit}>
        <ArrowLeft size={16} />
        <span>Volver a Galería de Plantillas</span>
      </button>
      <div class="separator-v"></div>
      <div class="template-meta">
        <span class="badge-surface phone">
          <Smartphone size={13} />
          Plantilla Móvil
        </span>
        <h1 class="template-title">Gestor de Inventario & Almacén Móvil</h1>
      </div>
    </div>
    <div class="topbar-right">
      <span class="tag-plan-included">
        <Building2 size={13} />
        <span>Plan Almacén / POS Móvil</span>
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
          <p class="panel-sub">Ajusta identidad, paleta de colores, tipografía y módulos en tiempo real.</p>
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
            oninput={(e) => patchLook({ businessName: (e.currentTarget as HTMLInputElement).value })}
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
            oninput={(e) => patchLook({ tagline: (e.currentTarget as HTMLInputElement).value })}
            placeholder="Ej. Terminal Móvil · Almacén & POS"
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
              <button type="button" class="btn-delete-img" onclick={() => patchLook({ logo: '' })} title="Quitar logo">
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
              <button type="button" class="btn-delete-img" onclick={() => patchLook({ cover: '' })} title="Quitar portada">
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
              onclick={() => patchLook({ font: font.id })}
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
              <input type="color" value={look.ink} oninput={(e) => patchLook({ palette: 'custom', ink: (e.currentTarget as HTMLInputElement).value })} />
            </label>
            <label class="color-chip">
              <span>Fondo</span>
              <input type="color" value={look.paper} oninput={(e) => patchLook({ palette: 'custom', paper: (e.currentTarget as HTMLInputElement).value })} />
            </label>
            <label class="color-chip">
              <span>Acento</span>
              <input type="color" value={look.accent} oninput={(e) => patchLook({ palette: 'custom', accent: (e.currentTarget as HTMLInputElement).value })} />
            </label>
          </div>
        </div>
      </div>

      <!-- Distribución y Bordes -->
      <div class="custom-card">
        <h3 class="custom-title"><Layout size={14} /> Distribución y Bordes</h3>
        <div class="field-subblock">
          <span class="field-sublabel">Modo de visualización:</span>
          <div class="choices-grid">
            <button type="button" class="choice-btn" class:on={look.mode === 'foco'} onclick={() => patchLook({ mode: 'foco' })}>
              {#if look.mode === 'foco'}<Check size={13} />{/if} Foco / POS
            </button>
            <button type="button" class="choice-btn" class:on={look.mode === 'lista'} onclick={() => patchLook({ mode: 'lista' })}>
              {#if look.mode === 'lista'}<Check size={13} />{/if} Lista Detallada
            </button>
            <button type="button" class="choice-btn" class:on={look.mode === 'tablero'} onclick={() => patchLook({ mode: 'tablero' })}>
              {#if look.mode === 'tablero'}<Check size={13} />{/if} Tablero Bento
            </button>
          </div>
        </div>
        <div class="field-subblock" style="margin-top: 10px;">
          <span class="field-sublabel">Bordes de tarjetas:</span>
          <div class="choices-grid">
            <button type="button" class="choice-btn" class:on={look.radius === 0} onclick={() => patchLook({ radius: 0 })}>
              {#if look.radius === 0}<Check size={13} />{/if} Recto (0px)
            </button>
            <button type="button" class="choice-btn" class:on={look.radius === 4} onclick={() => patchLook({ radius: 4 })}>
              {#if look.radius === 4}<Check size={13} />{/if} Estándar (4px)
            </button>
            <button type="button" class="choice-btn" class:on={look.radius === 12} onclick={() => patchLook({ radius: 12 })}>
              {#if look.radius === 12}<Check size={13} />{/if} Curvo (12px)
            </button>
          </div>
        </div>
      </div>

      <!-- Módulos y Funciones Habilitadas -->
      <div class="custom-card">
        <h3 class="custom-title"><CheckSquare size={14} /> Funciones Activas</h3>
        <div class="checkbox-list">
          {#each featureCatalog as feat (feat.id)}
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
        <span>Terminal móvil interactiva — prueba el escáner de códigos, ajustes de inventario o activación con clave demo.</span>
      </div>

      <!-- Smartphone Mockup Container -->
      <div
        class="device-frame"
        data-mode={look.mode}
        style:--ink={look.ink}
        style:--paper={look.paper}
        style:--accent={look.accent}
        style:--radius="{look.radius}px"
        style:--font={fontFamily}
      >
    <!-- Status Bar Simulator -->
    <div class="status-bar">
      <span class="time-clock">9:41</span>
      <div class="notch-pill"></div>
      <div class="status-icons">
        <span>5G</span>
        <div class="battery-ico"><div class="battery-fill"></div></div>
      </div>
    </div>

    <!-- App Top Bar -->
    <header class="app-header">
      <div class="top-nav-row">
        <button type="button" class="btn-app-icon" onclick={handleExit} title="Volver">
          <ArrowLeft size={18} />
        </button>
        <div class="app-brand-info">
          <div class="app-badge-title">
            {#if look.logo}
              <img src={look.logo} alt="Logo" class="brand-mini-logo" />
            {:else}
              <Boxes size={16} class="brand-icon" />
            {/if}
            <span class="app-name">{look.businessName || 'OmniStock Manager'}</span>
            <span class="pill-app-type">{isAppActivated ? 'MÓVIL' : 'SIN ACTIVAR'}</span>
          </div>
          <span class="tenant-tagline">{look.tagline || (isAppActivated ? tenantName : 'Terminal Móvil en Blanco')}</span>
        </div>
        {#if isAppActivated && on('scanner')}
          <button
            type="button"
            class="btn-scanner-trigger"
            onclick={() => triggerScanSimulation('750100234001')}
            title="Simular Lector de Códigos"
          >
            <Barcode size={18} />
            <ScanLine size={12} class="scan-overlay-ico" />
          </button>
        {:else}
          <button
            type="button"
            class="btn-key-trigger"
            onclick={() => (showActivationModal = true)}
            title="Ingresar clave de plantilla"
          >
            <Key size={16} />
          </button>
        {/if}
      </div>

      {#if isAppActivated}
        <!-- Quick Branch Selector & Valuation Banner -->
        <div class="branch-valuation-strip">
          <div class="branch-chip">
            <Warehouse size={13} />
            <select bind:value={selectedBranch} class="branch-select">
              <option value="Matriz Centro">Matriz: Carnicería Centro</option>
              <option value="Sucursal Norte">Sucursal 2: Abarrotes Norte</option>
              <option value="Bodega Fría">Bodega y Almacén Frío</option>
            </select>
          </div>
          <div class="quick-stats">
            <span class="val-cost">Costo: <strong>${totalValuation.toLocaleString('es-MX', { minimumFractionDigits: 2 })}</strong></span>
          </div>
        </div>

        <!-- Module Navigation Tabs -->
        <nav class="app-tabs">
          <button
            type="button"
            class="tab-link"
            class:active={currentTab === 'almacen'}
            onclick={() => (currentTab = 'almacen')}
          >
            <Boxes size={15} />
            <span>Stock ({inventory.length})</span>
          </button>
          {#if on('kardex')}
          <button
            type="button"
            class="tab-link"
            class:active={currentTab === 'entradas'}
            onclick={() => (currentTab = 'entradas')}
          >
            <History size={15} />
            <span>Kardex / Movs</span>
          </button>
          {/if}
          {#if on('auditoria')}
          <button
            type="button"
            class="tab-link"
            class:active={currentTab === 'auditoria'}
            onclick={() => (currentTab = 'auditoria')}
          >
            <CheckCircle2 size={15} />
            <span>Conteo Físico</span>
          </button>
          {/if}
        </nav>
      {/if}
    </header>

    <!-- Scan Toast Notification -->
    {#if scanToast}
      <div class="scan-alert-floating">
        <Barcode size={18} />
        <span>{scanToast}</span>
      </div>
    {/if}

    <!-- Main Screen Content Area -->
    <main class="app-body">
      {#if !isAppActivated}
        <!-- PANTALLA INICIAL: APP VACÍA SIN MÓDULOS HASTA QUE SE INGRESE LA CLAVE -->
        <div class="empty-app-state">
          {#if look.cover}
            <div class="app-cover-banner">
              <img src={look.cover} alt="Portada del Negocio" />
            </div>
          {/if}
          <div class="empty-device-badge">
            <Smartphone size={32} class="empty-phone-ico" />
            <Lock size={18} class="lock-sub-ico" />
          </div>

          <h3 class="empty-title">Terminal Móvil Sin Módulos</h3>
          <p class="empty-subtitle">
            Al contratar o pagar tu plantilla de <strong>Inventario Físico</strong> o <strong>Punto de Venta</strong> en OmniServ, se genera una <strong>Clave de Licencia</strong> para descargar automáticamente los servicios en este dispositivo.
          </p>

          <!-- Formulario de ingreso de clave -->
          <div class="activation-card-box">
            <label for="key-input" class="key-input-label">
              <Key size={14} />
              <span>Ingresa tu Clave de Plantilla / Módulo:</span>
            </label>
            <div class="key-input-row">
              <input
                id="key-input"
                type="text"
                bind:value={templateKeyInput}
                placeholder="OMNI-XXXX-XXXX-XXXX"
                class="key-text-field"
                disabled={isDownloadingModule}
                onkeydown={(e) => { if (e.key === 'Enter') activateWithKey(); }}
              />
              <button
                type="button"
                class="btn-activate-submit"
                disabled={isDownloadingModule || !templateKeyInput.trim()}
                onclick={() => activateWithKey()}
              >
                {#if isDownloadingModule}
                  <CloudDownload size={16} class="spin-icon" />
                  <span>Instalando...</span>
                {:else}
                  <Download size={16} />
                  <span>Desbloquear</span>
                {/if}
              </button>
            </div>

            {#if activationError}
              <div class="activation-error-msg">
                <AlertTriangle size={13} />
                <span>{activationError}</span>
              </div>
            {/if}
          </div>

          <!-- Barra de progreso interactiva si está descargando -->
          {#if isDownloadingModule}
            <div class="downloading-progress-box">
              <div class="progress-info-row">
                <span class="progress-task">{downloadStatusText}</span>
                <span class="progress-pct">{downloadProgress}%</span>
              </div>
              <div class="progress-bar-track">
                <div class="progress-bar-fill" style="width: {downloadProgress}%"></div>
              </div>
              <p class="progress-subnote">Instalando módulos de balanza, kardex y almacén offline...</p>
            </div>
          {/if}

          <!-- Claves rápidas de demostración -->
          <div class="demo-keys-section">
            <span class="demo-keys-title">O recorre la app con una demostración (sin código):</span>
            <div class="keys-chips-list">
              <button
                type="button"
                class="demo-key-chip primary"
                onclick={() => startDemo('inventario')}
              >
                <Boxes size={13} />
                <div class="chip-text">
                  <strong>Ver demostración: Inventario</strong>
                  <small>Descargar Gestor de Inventario & Almacén (Carnes/Abarrotes)</small>
                </div>
              </button>

              <button
                type="button"
                class="demo-key-chip secondary"
                onclick={() => startDemo('full')}
              >
                <PackageCheck size={13} />
                <div class="chip-text">
                  <strong>Ver demostración: Paquete completo</strong>
                  <small>Descargar Paquete Completo (Inventario + POS + Auditoría)</small>
                </div>
              </button>
            </div>
          </div>
        </div>

      {:else if currentTab === 'almacen'}
        <!-- Search and Quick Category Bar -->
        <div class="search-section">
          <div class="search-bar-input">
            <Search size={16} class="search-ico" />
            <input
              type="text"
              bind:value={searchQuery}
              placeholder="Buscar por corte, abarrotes, SKU o código..."
            />
          </div>
          {#if on('criticos')}
          <button
            type="button"
            class="btn-filter-toggle"
            class:active={filterLowStock}
            onclick={() => (filterLowStock = !filterLowStock)}
          >
            <AlertTriangle size={15} />
            <span>Críticos ({lowStockCount})</span>
          </button>
          {/if}
        </div>

        <!-- Categories Chips Carousel -->
        <div class="categories-scroll-row">
          <button
            type="button"
            class="chip-tag"
            class:selected={selectedCategory === 'todos'}
            onclick={() => (selectedCategory = 'todos')}
          >
            Todos ({inventory.length})
          </button>
          <button
            type="button"
            class="chip-tag"
            class:selected={selectedCategory === 'carnes'}
            onclick={() => (selectedCategory = 'carnes')}
          >
            Carnes & Cortes ({inventory.filter(i => i.category === 'carnes').length})
          </button>
          <button
            type="button"
            class="chip-tag"
            class:selected={selectedCategory === 'abarrotes'}
            onclick={() => (selectedCategory = 'abarrotes')}
          >
            Abarrotes ({inventory.filter(i => i.category === 'abarrotes').length})
          </button>
          <button
            type="button"
            class="chip-tag"
            class:selected={selectedCategory === 'lacteos'}
            onclick={() => (selectedCategory = 'lacteos')}
          >
            Lácteos & Quesos
          </button>
          <button
            type="button"
            class="chip-tag"
            class:selected={selectedCategory === 'bebidas'}
            onclick={() => (selectedCategory = 'bebidas')}
          >
            Bebidas
          </button>
        </div>

        <!-- Inventory List (Mobile Cards) -->
        <div class="items-list">
          {#if filteredItems.length === 0}
            <div class="empty-list-state">
              <Boxes size={36} color="#94a3b8" />
              <h4>No se encontraron artículos</h4>
              <p>Intenta con otro término o limpia los filtros.</p>
            </div>
          {:else}
            {#each filteredItems as item}
              <div class="inventory-card" class:low-stock={item.stock <= item.minStock}>
                <div class="card-head-row">
                  <div class="sku-box">
                    <span class="sku-code">{item.sku}</span>
                    <span class="category-pill {item.category}">{item.category.toUpperCase()}</span>
                  </div>
                  <div class="barcode-preview" onclick={() => triggerScanSimulation(item.barcode)} title="Simular escaneo">
                    <Barcode size={14} />
                    <span>{item.barcode}</span>
                  </div>
                </div>

                <div class="card-title-row">
                  <h3 class="product-name">{item.name}</h3>
                </div>

                <div class="card-specs-row">
                  <div class="loc-spec">
                    <Warehouse size={12} />
                    <span>{item.location}</span>
                  </div>
                  {#if item.batch && on('lotes')}
                    <div class="batch-spec">
                      <Tag size={12} />
                      <span>Lote: {item.batch} (Cad: {item.expiresAt})</span>
                    </div>
                  {/if}
                </div>

                <!-- Stock Gauge and Quick Adjustment -->
                <div class="card-stock-footer">
                  <div class="stock-amount-box">
                    <span class="stock-label">Stock actual:</span>
                    <div class="stock-visual">
                      <strong class="stock-val" class:critical={item.stock <= item.minStock}>
                        {item.stock} {item.unit}
                      </strong>
                      {#if item.stock <= item.minStock}
                        <span class="low-stock-alert">
                          <AlertTriangle size={11} /> Mín: {item.minStock}
                        </span>
                      {/if}
                    </div>
                  </div>

                  <div class="stock-actions-group">
                    <button
                      type="button"
                      class="btn-stock-quick in"
                      onclick={() => { selectedItemForAdjust = item; adjustType = 'entrada'; }}
                      title="Entrada / Reabastecer"
                    >
                      <Plus size={14} /> Entrada
                    </button>
                    <button
                      type="button"
                      class="btn-stock-quick out"
                      onclick={() => { selectedItemForAdjust = item; adjustType = 'salida'; }}
                      title="Salida / Venta manual"
                    >
                      <Minus size={14} /> Salida
                    </button>
                    <button
                      type="button"
                      class="btn-stock-quick merma"
                      onclick={() => { selectedItemForAdjust = item; adjustType = 'merma'; }}
                      title="Registrar merma o desecho"
                    >
                      <Trash2 size={13} />
                    </button>
                  </div>
                </div>

                <!-- Prices & Margins Bar -->
                <div class="card-prices-bar">
                  <div class="price-col">
                    <span class="p-sub">Costo compra:</span>
                    <span class="p-val cost">${item.cost.toFixed(2)}</span>
                  </div>
                  <div class="price-col">
                    <span class="p-sub">Precio venta:</span>
                    <span class="p-val sell">${item.price.toFixed(2)}</span>
                  </div>
                  <div class="price-col right">
                    <span class="p-sub">Margen bruto:</span>
                    <span class="p-val margin">{(((item.price - item.cost) / item.price) * 100).toFixed(0)}%</span>
                  </div>
                </div>
              </div>
            {/each}
          {/if}
        </div>

        <!-- Floating Add Button -->
        {#if on('alta')}
        <button
          type="button"
          class="fab-add-product"
          onclick={() => (showNewProductModal = true)}
          aria-label="Registrar nuevo producto"
        >
          <Plus size={22} />
          <span>Nuevo Producto</span>
        </button>
        {/if}

      {:else if currentTab === 'entradas'}
        <!-- Kardex & Movements History Tab -->
        <div class="kardex-view">
          <div class="kardex-summary-header">
            <h3>Movimientos Recientes</h3>
            <p>Auditoría en tiempo real de entradas, ventas y mermas.</p>
          </div>

          <div class="movements-timeline">
            {#each movements as mov}
              <div class="movement-item {mov.type}">
                <div class="mov-icon-box">
                  {#if mov.type === 'entrada'}
                    <TrendingUp size={16} />
                  {:else if mov.type === 'salida'}
                    <TrendingDown size={16} />
                  {:else}
                    <AlertTriangle size={16} />
                  {/if}
                </div>
                <div class="mov-details">
                  <div class="mov-head">
                    <strong>{mov.name}</strong>
                    <span class="mov-qty {mov.type}">
                      {mov.type === 'entrada' ? '+' : '-'}{mov.qty} {mov.unit}
                    </span>
                  </div>
                  <div class="mov-note">{mov.note}</div>
                  <div class="mov-meta">
                    <span>{mov.user}</span> · <span>{mov.date}</span>
                  </div>
                </div>
              </div>
            {/each}
          </div>
        </div>

      {:else if currentTab === 'auditoria'}
        <!-- Conteo Físico y Auditoría de Anaquel -->
        <div class="audit-view">
          <div class="audit-hero-card">
            <CheckCircle2 size={24} color="#16a34a" />
            <div>
              <h3>Conteo Cíclico en Anaquel</h3>
              <p>Verifica físicamente el peso o piezas sin pausar la venta.</p>
            </div>
          </div>

          <div class="audit-list">
            {#each inventory as item}
              <div class="audit-row-item">
                <div class="audit-info">
                  <strong>{item.name}</strong>
                  <span class="sys-stock">Sistema: {item.stock} {item.unit} ({item.location})</span>
                </div>
                <div class="audit-input-group">
                  <input
                    type="number"
                    step="0.01"
                    placeholder="Conteo"
                    bind:value={auditCounts[item.id]}
                    class="audit-num-input"
                  />
                  <span class="unit-tag">{item.unit}</span>
                </div>
              </div>
            {/each}
          </div>

          <button
            type="button"
            class="btn-save-audit"
            onclick={() => {
              alert('Conteo físico registrado y cotejado contra el sistema.');
              auditCounts = {};
            }}
          >
            <CheckCircle2 size={16} />
            <span>Guardar y Aplicar Ajustes de Auditoría</span>
          </button>
        </div>
      {/if}
    </main>

    <!-- Bottom App Navigation Footer -->
    <footer class="app-footer">
      {#if isAppActivated}
        <button type="button" class="footer-nav-btn active" onclick={() => (currentTab = 'almacen')}>
          <Boxes size={17} />
          <span>Inventario</span>
        </button>
        <button type="button" class="footer-nav-btn" onclick={handleExit}>
          <Smartphone size={17} />
          <span>POS Móvil</span>
        </button>
        <button type="button" class="footer-nav-btn" onclick={() => (currentTab = 'entradas')}>
          <History size={17} />
          <span>Kardex</span>
        </button>
        <button type="button" class="footer-nav-btn reset" onclick={resetAppToEmpty} title="Probar con otra clave">
          <Key size={17} />
          <span>Clave</span>
        </button>
      {:else}
        <div class="footer-unactivated-bar">
          <Lock size={14} />
          <span>Ingresa una clave para habilitar módulos</span>
        </div>
      {/if}
    </footer>
  </div>

  <!-- Modal Ajuste de Stock -->
  {#if selectedItemForAdjust}
    <div class="modal-backdrop" onclick={() => (selectedItemForAdjust = null)}>
      <div class="modal-card-mobile" onclick={(e) => e.stopPropagation()}>
        <div class="modal-head">
          <div>
            <h3>Ajustar Inventario</h3>
            <span class="modal-sub">{selectedItemForAdjust.name}</span>
          </div>
          <button type="button" class="btn-close" onclick={() => (selectedItemForAdjust = null)}>✕</button>
        </div>

        <div class="modal-body">
          <div class="adjust-type-chips">
            <button
              type="button"
              class="type-btn in"
              class:selected={adjustType === 'entrada'}
              onclick={() => (adjustType = 'entrada')}
            >
              <Plus size={14} /> Entrada / Compra
            </button>
            <button
              type="button"
              class="type-btn out"
              class:selected={adjustType === 'salida'}
              onclick={() => (adjustType = 'salida')}
            >
              <Minus size={14} /> Salida
            </button>
            <button
              type="button"
              class="type-btn waste"
              class:selected={adjustType === 'merma'}
              onclick={() => (adjustType = 'merma')}
            >
              <Trash2 size={14} /> Merma
            </button>
          </div>

          <div class="field-box">
            <label for="adjust-qty">Cantidad a {adjustType} ({selectedItemForAdjust.unit}):</label>
            <div class="stepper-input">
              <button type="button" onclick={() => adjustQty = Math.max(0.1, Number((adjustQty - 1).toFixed(2)))}> - </button>
              <input id="adjust-qty" type="number" step="0.1" bind:value={adjustQty} />
              <button type="button" onclick={() => adjustQty = Number((adjustQty + 1).toFixed(2))}> + </button>
            </div>
          </div>

          <div class="field-box">
            <label for="adjust-note">Motivo / Proveedor / Folio:</label>
            <input id="adjust-note" type="text" bind:value={adjustNote} placeholder="Ej. Reabastecimiento de corte, merma por grasa..." />
          </div>
        </div>

        <div class="modal-foot">
          <button type="button" class="btn-cancel" onclick={() => (selectedItemForAdjust = null)}>Cancelar</button>
          <button type="button" class="btn-confirm-adjust" onclick={applyAdjust}>
            Confirmar Movimiento
          </button>
        </div>
      </div>
    </div>
  {/if}

  <!-- Modal Nuevo Producto -->
  {#if showNewProductModal}
    <div class="modal-backdrop" onclick={() => (showNewProductModal = false)}>
      <div class="modal-card-mobile" onclick={(e) => e.stopPropagation()}>
        <div class="modal-head">
          <div>
            <h3>Alta de Producto</h3>
            <span class="modal-sub">Catálogo & Código de Barras</span>
          </div>
          <button type="button" class="btn-close" onclick={() => (showNewProductModal = false)}>✕</button>
        </div>

        <div class="modal-body form-grid">
          <div class="field-box">
            <label for="new-name">Nombre del Producto / Corte:</label>
            <input id="new-name" type="text" bind:value={newName} placeholder="Ej. T-Bone Sonora Choice" />
          </div>

          <div class="field-row">
            <div class="field-box">
              <label for="new-cat">Categoría:</label>
              <select id="new-cat" bind:value={newCategory}>
                <option value="carnes">Carnes & Cortes</option>
                <option value="abarrotes">Abarrotes</option>
                <option value="lacteos">Lácteos & Quesos</option>
                <option value="bebidas">Bebidas</option>
              </select>
            </div>
            <div class="field-box">
              <label for="new-unit">Unidad:</label>
              <select id="new-unit" bind:value={newUnit}>
                <option value="kg">Kilogramo (kg)</option>
                <option value="pza">Pieza (pza)</option>
                <option value="caja">Caja cerrada</option>
                <option value="litro">Litro</option>
              </select>
            </div>
          </div>

          <div class="field-row">
            <div class="field-box">
              <label for="new-stock">Stock Inicial:</label>
              <input id="new-stock" type="number" bind:value={newStock} />
            </div>
            <div class="field-box">
              <label for="new-min">Stock Mínimo:</label>
              <input id="new-min" type="number" bind:value={newMinStock} />
            </div>
          </div>

          <div class="field-row">
            <div class="field-box">
              <label for="new-cost">Costo Compra ($):</label>
              <input id="new-cost" type="number" bind:value={newCost} />
            </div>
            <div class="field-box">
              <label for="new-price">Precio Venta ($):</label>
              <input id="new-price" type="number" bind:value={newPrice} />
            </div>
          </div>

          <div class="field-box">
            <label for="new-loc">Ubicación en Tienda:</label>
            <input id="new-loc" type="text" bind:value={newLocation} placeholder="Ej. Vitrina 01, Cámara Fría 2, Pasillo 3..." />
          </div>
        </div>

        <div class="modal-foot">
          <button type="button" class="btn-cancel" onclick={() => (showNewProductModal = false)}>Cancelar</button>
          <button type="button" class="btn-confirm-adjust" onclick={handleCreateProduct}>
            Guardar en Catálogo
          </button>
        </div>
      </div>
    </div>
  {/if}
    </main>
  </div>
</div>
<style>
  /* -------------------------------------------------------------
     ESTRUCTURA PRINCIPAL NEO-BRUTALIST STUDIO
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

  /* VISTA PREVIA */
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

  /* Branding mini logo in device frame */
  .brand-mini-logo {
    width: 22px;
    height: 22px;
    border-radius: 4px;
    object-fit: cover;
    border: 1.5px solid #0f172a;
  }
  .app-cover-banner {
    width: 100%;
    height: 90px;
    border-radius: 10px;
    overflow: hidden;
    margin-bottom: 12px;
    border: 2px solid #0f172a;
    box-shadow: 2px 2px 0px #0f172a;
  }
  .app-cover-banner img {
    width: 100%;
    height: 100%;
    object-fit: cover;
  }

  .mobile-app-wrapper {
    min-height: 100vh;
    background: #0f172a;
    display: flex;
    justify-content: center;
    align-items: center;
    padding: 24px 16px;
    font-family: var(--font-sans, 'Plus Jakarta Sans', sans-serif);
  }

  /* Smartphone Mockup Frame */
  .device-frame {
    width: 100%;
    max-width: 440px;
    min-height: 860px;
    height: 92vh;
    max-height: 920px;
    background: var(--paper, #f8fafc);
    font-family: var(--font, inherit);
    border: 4px solid #1e293b;
    border-radius: 40px;
    box-shadow: 0px 25px 60px rgba(0, 0, 0, 0.6), 0px 0px 0px 10px #020617;
    display: flex;
    flex-direction: column;
    overflow: hidden;
    position: relative;
  }

  /* Status Bar */
  .status-bar {
    height: 40px;
    background: #ffffff;
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 0 20px;
    font-size: 13px;
    font-weight: 800;
    color: #0f172a;
    border-bottom: 1px solid #e2e8f0;
    flex-shrink: 0;
  }
  .notch-pill {
    width: 110px;
    height: 18px;
    background: #0f172a;
    border-radius: 12px;
  }
  .status-icons {
    display: flex;
    align-items: center;
    gap: 6px;
    font-size: 11px;
  }
  .battery-ico {
    width: 20px;
    height: 10px;
    border: 1.5px solid #0f172a;
    border-radius: 2px;
    padding: 1px;
  }
  .battery-fill {
    width: 80%;
    height: 100%;
    background: #16a34a;
  }

  /* Header */
  .app-header {
    background: #ffffff;
    border-bottom: 2px solid #0f172a;
    display: flex;
    flex-direction: column;
    flex-shrink: 0;
  }
  .top-nav-row {
    padding: 12px 14px 8px;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 10px;
  }
  .btn-app-icon {
    width: 36px;
    height: 36px;
    background: #f1f5f9;
    border: 2px solid #0f172a;
    border-radius: 8px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    box-shadow: 2px 2px 0px #0f172a;
  }
  .app-brand-info {
    flex: 1;
    display: flex;
    flex-direction: column;
  }
  .app-badge-title {
    display: flex;
    align-items: center;
    gap: 6px;
  }
  .app-name {
    font-size: 14.5px;
    font-weight: 900;
    color: #0f172a;
    letter-spacing: -0.3px;
  }
  .pill-app-type {
    background: #0f172a;
    color: #ffffff;
    font-size: 9px;
    font-weight: 800;
    padding: 1px 5px;
    border-radius: 3px;
  }
  .tenant-tagline {
    font-size: 11px;
    color: #64748b;
    font-weight: 600;
  }
  .btn-scanner-trigger {
    position: relative;
    width: 40px;
    height: 36px;
    background: #fef08a;
    border: 2px solid #0f172a;
    border-radius: 8px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    box-shadow: 2px 2px 0px #0f172a;
  }
  :global(.scan-overlay-ico) {
    position: absolute;
    color: #dc2626;
  }

  /* Branch & Valuation Strip */
  .branch-valuation-strip {
    background: #f8fafc;
    border-top: 1px solid #e2e8f0;
    border-bottom: 1px solid #e2e8f0;
    padding: 6px 14px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    font-size: 11.5px;
  }
  .branch-chip {
    display: flex;
    align-items: center;
    gap: 4px;
    color: #0f172a;
    font-weight: 700;
  }
  .branch-select {
    border: none;
    background: transparent;
    font-size: 11.5px;
    font-weight: 800;
    color: #0284c7;
    outline: none;
    cursor: pointer;
  }
  .quick-stats .val-cost strong {
    font-family: var(--font-mono, monospace);
    color: #16a34a;
  }

  /* Navigation Tabs */
  .app-tabs {
    display: flex;
    background: #ffffff;
    border-top: 1px solid #cbd5e1;
  }
  .tab-link {
    flex: 1;
    padding: 9px 4px;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 6px;
    font-size: 11.5px;
    font-weight: 800;
    color: #64748b;
    border-bottom: 3px solid transparent;
    cursor: pointer;
    transition: all 0.15s ease;
  }
  .tab-link.active {
    color: #0f172a;
    border-bottom-color: #0f172a;
    background: #f1f5f9;
  }

  /* Scan Toast */
  .scan-alert-floating {
    position: absolute;
    top: 140px;
    left: 14px;
    right: 14px;
    z-index: 50;
    background: #0f172a;
    color: #ffffff;
    border: 2px solid #38bdf8;
    box-shadow: 0 6px 16px rgba(0,0,0,0.3);
    border-radius: 8px;
    padding: 10px 14px;
    display: flex;
    align-items: center;
    gap: 10px;
    font-size: 12px;
    font-weight: 700;
    animation: fadeIn 0.2s ease-out;
  }
  @keyframes fadeIn {
    from { opacity: 0; transform: translateY(-8px); }
    to { opacity: 1; transform: translateY(0); }
  }

  /* Main Body */
  .app-body {
    flex: 1;
    overflow-y: auto;
    padding: 12px 14px 80px;
    display: flex;
    flex-direction: column;
    gap: 12px;
    -webkit-overflow-scrolling: touch;
  }

  /* Search & Filters */
  .search-section {
    display: flex;
    gap: 8px;
  }
  .search-bar-input {
    flex: 1;
    position: relative;
    display: flex;
    align-items: center;
  }
  :global(.search-ico) {
    position: absolute;
    left: 10px;
    color: #64748b;
  }
  .search-bar-input input {
    width: 100%;
    padding: 8px 10px 8px 32px;
    background: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 6px;
    font-size: 12px;
    font-weight: 600;
  }
  .btn-filter-toggle {
    display: flex;
    align-items: center;
    gap: 4px;
    padding: 0 10px;
    background: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 6px;
    font-size: 11px;
    font-weight: 800;
    color: #0f172a;
    cursor: pointer;
    box-shadow: 2px 2px 0px #0f172a;
  }
  .btn-filter-toggle.active {
    background: #fee2e2;
    border-color: #dc2626;
    color: #b91c1c;
  }

  /* Categories carousel */
  .categories-scroll-row {
    display: flex;
    gap: 6px;
    overflow-x: auto;
    padding-bottom: 4px;
    scrollbar-width: none;
  }
  .categories-scroll-row::-webkit-scrollbar { display: none; }
  .chip-tag {
    flex-shrink: 0;
    padding: 5px 10px;
    background: #ffffff;
    border: 1.5px solid #cbd5e1;
    border-radius: 20px;
    font-size: 11px;
    font-weight: 700;
    color: #475569;
    cursor: pointer;
    white-space: nowrap;
  }
  .chip-tag.selected {
    background: #0f172a;
    color: #ffffff;
    border-color: #0f172a;
  }

  /* Cards List */
  .items-list {
    display: flex;
    flex-direction: column;
    gap: 12px;
  }
  .inventory-card {
    background: #ffffff;
    border: 2px solid var(--ink, #0f172a);
    border-radius: var(--radius, 8px);
    box-shadow: 3px 3px 0px #0f172a;
    padding: 12px;
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .inventory-card.low-stock {
    border-left: 5px solid #dc2626;
    background: #fffafa;
  }
  .card-head-row {
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .sku-box {
    display: flex;
    align-items: center;
    gap: 6px;
  }
  .sku-code {
    font-family: var(--font-mono, monospace);
    font-size: 10px;
    font-weight: 800;
    color: #0284c7;
    background: #f0f9ff;
    padding: 2px 5px;
    border-radius: 3px;
  }
  .category-pill {
    font-size: 9px;
    font-weight: 800;
    padding: 1px 5px;
    border-radius: 3px;
  }
  .category-pill.carnes { background: #fee2e2; color: #b91c1c; }
  .category-pill.abarrotes { background: #fef3c7; color: #b45309; }
  .category-pill.lacteos { background: #e0e7ff; color: #3730a3; }
  .category-pill.bebidas { background: #e0f2fe; color: #0369a1; }

  .barcode-preview {
    display: flex;
    align-items: center;
    gap: 4px;
    font-family: var(--font-mono, monospace);
    font-size: 10px;
    color: #64748b;
    background: #f1f5f9;
    padding: 2px 6px;
    border-radius: 4px;
    cursor: pointer;
  }
  .product-name {
    font-size: 13.5px;
    font-weight: 900;
    color: #0f172a;
    line-height: 1.3;
    margin: 0;
  }
  .card-specs-row {
    display: flex;
    flex-direction: column;
    gap: 2px;
    font-size: 11px;
    color: #64748b;
  }
  .loc-spec, .batch-spec {
    display: flex;
    align-items: center;
    gap: 4px;
  }

  /* Stock Footer */
  .card-stock-footer {
    background: #f8fafc;
    border: 1.5px solid #e2e8f0;
    border-radius: 6px;
    padding: 8px 10px;
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .stock-amount-box {
    display: flex;
    flex-direction: column;
  }
  .stock-label {
    font-size: 10px;
    color: #64748b;
    font-weight: 700;
    text-transform: uppercase;
  }
  .stock-visual {
    display: flex;
    align-items: baseline;
    gap: 6px;
  }
  .stock-val {
    font-size: 16px;
    font-weight: 900;
    font-family: var(--font-mono, monospace);
    color: #0f172a;
  }
  .stock-val.critical {
    color: #dc2626;
  }
  .low-stock-alert {
    display: inline-flex;
    align-items: center;
    gap: 2px;
    font-size: 9.5px;
    font-weight: 800;
    color: #dc2626;
    background: #fee2e2;
    padding: 1px 4px;
    border-radius: 3px;
  }

  .stock-actions-group {
    display: flex;
    gap: 5px;
  }
  .btn-stock-quick {
    padding: 5px 8px;
    border: 1.5px solid #0f172a;
    border-radius: 4px;
    font-size: 11px;
    font-weight: 800;
    cursor: pointer;
    display: flex;
    align-items: center;
    gap: 3px;
    box-shadow: 1px 1px 0px #0f172a;
  }
  .btn-stock-quick.in { background: #dcfce7; color: #166534; }
  .btn-stock-quick.out { background: #fee2e2; color: #b91c1c; }
  .btn-stock-quick.merma { background: #f1f5f9; color: #64748b; }

  /* Prices bar */
  .card-prices-bar {
    display: flex;
    justify-content: space-between;
    padding-top: 4px;
    border-top: 1px dashed #cbd5e1;
    font-size: 11px;
  }
  .price-col {
    display: flex;
    flex-direction: column;
  }
  .price-col.right { text-align: right; }
  .p-sub { font-size: 9.5px; color: #64748b; font-weight: 600; }
  .p-val { font-family: var(--font-mono, monospace); font-weight: 800; }
  .p-val.cost { color: #475569; }
  .p-val.sell { color: #0f172a; }
  .p-val.margin { color: #16a34a; }

  /* Floating action button */
  .fab-add-product {
    position: absolute;
    bottom: 60px;
    right: 20px;
    z-index: 30;
    background: #0f172a;
    color: #ffffff;
    border: 2px solid #000000;
    border-radius: 24px;
    padding: 10px 16px;
    display: flex;
    align-items: center;
    gap: 6px;
    font-size: 12.5px;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 3px 3px 0px #38bdf8;
    transition: transform 0.15s ease;
  }
  .fab-add-product:hover {
    transform: scale(1.04);
  }

  /* Kardex View */
  .kardex-summary-header {
    background: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 8px;
    padding: 12px 14px;
    box-shadow: 2px 2px 0px #0f172a;
  }
  .kardex-summary-header h3 { margin: 0; font-size: 14px; font-weight: 800; }
  .kardex-summary-header p { margin: 2px 0 0; font-size: 11px; color: #64748b; }
  .movements-timeline {
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .movement-item {
    background: #ffffff;
    border: 1.5px solid #cbd5e1;
    border-radius: 6px;
    padding: 10px 12px;
    display: flex;
    gap: 10px;
    align-items: flex-start;
  }
  .movement-item.entrada { border-left: 4px solid #16a34a; }
  .movement-item.salida { border-left: 4px solid #2563eb; }
  .movement-item.merma { border-left: 4px solid #dc2626; }
  .mov-icon-box {
    width: 28px;
    height: 28px;
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    background: #f1f5f9;
    flex-shrink: 0;
  }
  .movement-item.entrada .mov-icon-box { background: #dcfce7; color: #166534; }
  .movement-item.salida .mov-icon-box { background: #dbeafe; color: #1e40af; }
  .movement-item.merma .mov-icon-box { background: #fee2e2; color: #991b1b; }
  .mov-details { flex: 1; display: flex; flex-direction: column; gap: 2px; }
  .mov-head { display: flex; justify-content: space-between; font-size: 12.5px; }
  .mov-qty { font-family: var(--font-mono, monospace); font-weight: 800; }
  .mov-qty.entrada { color: #16a34a; }
  .mov-qty.salida { color: #2563eb; }
  .mov-qty.merma { color: #dc2626; }
  .mov-note { font-size: 11px; color: #475569; }
  .mov-meta { font-size: 10px; color: #94a3b8; }

  /* Audit View */
  .audit-hero-card {
    background: #f0fdf4;
    border: 2px solid #16a34a;
    border-radius: 8px;
    padding: 12px 14px;
    display: flex;
    align-items: center;
    gap: 10px;
  }
  .audit-hero-card h3 { margin: 0; font-size: 13px; font-weight: 800; color: #166534; }
  .audit-hero-card p { margin: 2px 0 0; font-size: 11px; color: #475569; }
  .audit-list {
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .audit-row-item {
    background: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 6px;
    padding: 10px 12px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 10px;
  }
  .audit-info { display: flex; flex-direction: column; gap: 2px; }
  .audit-info strong { font-size: 12.5px; color: #0f172a; }
  .sys-stock { font-size: 10.5px; color: #64748b; font-family: var(--font-mono, monospace); }
  .audit-input-group {
    display: flex;
    align-items: center;
    gap: 4px;
  }
  .audit-num-input {
    width: 65px;
    padding: 6px;
    border: 2px solid #0f172a;
    border-radius: 4px;
    font-weight: 800;
    font-family: var(--font-mono, monospace);
    font-size: 12px;
    text-align: center;
  }
  .unit-tag { font-size: 10px; font-weight: 800; color: #64748b; }
  .btn-save-audit {
    margin-top: 10px;
    width: 100%;
    padding: 12px;
    background: #0f172a;
    color: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 8px;
    font-size: 13px;
    font-weight: 800;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 6px;
    cursor: pointer;
    box-shadow: 2px 2px 0px #16a34a;
  }

  /* Bottom Footer */
  .app-footer {
    position: absolute;
    bottom: 0;
    left: 0;
    right: 0;
    height: 52px;
    background: #ffffff;
    border-top: 2px solid #0f172a;
    display: flex;
    justify-content: space-around;
    align-items: center;
    z-index: 40;
  }
  .footer-nav-item {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 2px;
    font-size: 10px;
    font-weight: 800;
    color: #64748b;
    cursor: pointer;
  }
  .footer-nav-item.active {
    color: #0f172a;
  }

  /* Modals */
  .modal-backdrop {
    position: absolute;
    inset: 0;
    background: rgba(15, 23, 42, 0.6);
    backdrop-filter: blur(3px);
    z-index: 100;
    display: flex;
    align-items: flex-end;
  }
  .modal-card-mobile {
    width: 100%;
    background: #ffffff;
    border-top: 3px solid #0f172a;
    border-radius: 20px 20px 0 0;
    padding: 18px 16px 24px;
    display: flex;
    flex-direction: column;
    gap: 14px;
    max-height: 85vh;
    overflow-y: auto;
    animation: slideUp 0.2s ease-out;
  }
  @keyframes slideUp {
    from { transform: translateY(100%); }
    to { transform: translateY(0); }
  }
  .modal-head {
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
  }
  .modal-head h3 { margin: 0; font-size: 15px; font-weight: 900; }
  .modal-sub { font-size: 11px; color: #64748b; }
  .btn-close {
    background: #f1f5f9;
    border: 1.5px solid #0f172a;
    border-radius: 50%;
    width: 26px;
    height: 26px;
    display: flex;
    align-items: center;
    justify-content: center;
    font-weight: 800;
    cursor: pointer;
  }
  .adjust-type-chips {
    display: flex;
    gap: 6px;
  }
  .type-btn {
    flex: 1;
    padding: 8px 4px;
    border: 1.5px solid #0f172a;
    border-radius: 6px;
    font-size: 11px;
    font-weight: 800;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 4px;
    cursor: pointer;
    background: #f8fafc;
  }
  .type-btn.selected.in { background: #dcfce7; border-color: #16a34a; color: #166534; }
  .type-btn.selected.out { background: #fee2e2; border-color: #dc2626; color: #b91c1c; }
  .type-btn.selected.waste { background: #fef08a; border-color: #ca8a04; color: #854d0e; }

  .field-box {
    display: flex;
    flex-direction: column;
    gap: 4px;
  }
  .field-box label {
    font-size: 11px;
    font-weight: 700;
    color: #475569;
  }
  .field-box input, .field-box select {
    padding: 8px 10px;
    border: 1.5px solid #0f172a;
    border-radius: 4px;
    font-size: 12.5px;
    font-weight: 600;
  }
  .stepper-input {
    display: flex;
    align-items: center;
    border: 2px solid #0f172a;
    border-radius: 6px;
    overflow: hidden;
  }
  .stepper-input button {
    width: 44px;
    height: 38px;
    background: #f1f5f9;
    font-size: 18px;
    font-weight: 900;
    cursor: pointer;
    border: none;
  }
  .stepper-input input {
    flex: 1;
    border: none;
    text-align: center;
    font-size: 15px;
    font-weight: 800;
    font-family: var(--font-mono, monospace);
  }
  .field-row {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 8px;
  }
  .modal-foot {
    display: flex;
    gap: 10px;
  }
  .btn-cancel {
    flex: 1;
    padding: 10px;
    background: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 6px;
    font-size: 12px;
    font-weight: 800;
    cursor: pointer;
  }
  .btn-confirm-adjust {
    flex: 2;
    padding: 10px;
    background: #0f172a;
    color: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 6px;
    font-size: 12px;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px #0f172a;
  }

  /* ─── ESTILOS DE ACTIVACIÓN POR CLAVE & ESTADO VACÍO ─── */
  .btn-key-trigger {
    background: #fef08a;
    border: 2px solid #0f172a;
    border-radius: 6px;
    width: 34px;
    height: 34px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    color: #854d0e;
    box-shadow: 1.5px 1.5px 0px #0f172a;
  }

  .empty-app-state {
    padding: 24px 16px;
    display: flex;
    flex-direction: column;
    align-items: center;
    text-align: center;
    gap: 12px;
  }

  .empty-device-badge {
    position: relative;
    width: 68px;
    height: 68px;
    background: #f1f5f9;
    border: 2.5px solid #0f172a;
    border-radius: 16px;
    display: flex;
    align-items: center;
    justify-content: center;
    color: #475569;
    box-shadow: 3px 3px 0px #0f172a;
    margin-bottom: 6px;
  }

  .lock-sub-ico {
    position: absolute;
    bottom: -4px;
    right: -4px;
    background: #fee2e2;
    color: #dc2626;
    border: 1.5px solid #0f172a;
    border-radius: 50%;
    padding: 2px;
  }

  .empty-title {
    margin: 0;
    font-size: 16px;
    font-weight: 900;
    color: #0f172a;
  }

  .empty-subtitle {
    margin: 0;
    font-size: 11.5px;
    color: #64748b;
    line-height: 1.45;
    max-width: 320px;
  }

  .activation-card-box {
    width: 100%;
    background: #f8fafc;
    border: 2px solid #0f172a;
    border-radius: 10px;
    padding: 14px 12px;
    display: flex;
    flex-direction: column;
    gap: 8px;
    text-align: left;
    box-shadow: 2.5px 2.5px 0px #0f172a;
    margin-top: 4px;
  }

  .key-input-label {
    font-size: 11px;
    font-weight: 800;
    color: #334155;
    display: flex;
    align-items: center;
    gap: 6px;
  }

  .key-input-row {
    display: flex;
    gap: 6px;
  }

  .key-text-field {
    flex: 1;
    padding: 9px 10px;
    border: 2px solid #0f172a;
    border-radius: 6px;
    font-size: 12.5px;
    font-weight: 800;
    font-family: var(--font-mono, monospace);
    text-transform: uppercase;
    letter-spacing: 0.5px;
    background: #ffffff;
  }

  .btn-activate-submit {
    display: flex;
    align-items: center;
    gap: 5px;
    padding: 9px 12px;
    background: #0f172a;
    color: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 6px;
    font-size: 11.5px;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px #0f172a;
  }

  .btn-activate-submit:disabled {
    opacity: 0.6;
    cursor: not-allowed;
  }

  .activation-error-msg {
    display: flex;
    align-items: center;
    gap: 5px;
    font-size: 11px;
    font-weight: 700;
    color: #dc2626;
  }

  .downloading-progress-box {
    width: 100%;
    background: #ecfdf5;
    border: 2px solid #059669;
    border-radius: 10px;
    padding: 12px;
    display: flex;
    flex-direction: column;
    gap: 6px;
    text-align: left;
    box-shadow: 2px 2px 0px #059669;
    animation: fadeIn 0.2s ease;
  }

  .progress-info-row {
    display: flex;
    justify-content: space-between;
    font-size: 11px;
    font-weight: 800;
    color: #065f46;
  }

  .progress-bar-track {
    width: 100%;
    height: 8px;
    background: #a7f3d0;
    border: 1.5px solid #065f46;
    border-radius: 4px;
    overflow: hidden;
  }

  .progress-bar-fill {
    height: 100%;
    background: #059669;
    transition: width 0.3s ease;
  }

  .progress-subnote {
    margin: 0;
    font-size: 10px;
    font-weight: 600;
    color: #047857;
  }

  .demo-keys-section {
    width: 100%;
    display: flex;
    flex-direction: column;
    gap: 8px;
    text-align: left;
    margin-top: 6px;
  }

  .demo-keys-title {
    font-size: 10.5px;
    font-weight: 800;
    color: #64748b;
    text-transform: uppercase;
    letter-spacing: 0.5px;
  }

  .keys-chips-list {
    display: flex;
    flex-direction: column;
    gap: 8px;
  }

  .demo-key-chip {
    padding: 10px 12px;
    border: 2px solid #0f172a;
    border-radius: 8px;
    display: flex;
    align-items: flex-start;
    gap: 8px;
    cursor: pointer;
    background: #ffffff;
    box-shadow: 2px 2px 0px #0f172a;
    text-align: left;
    transition: transform 0.1s ease;
  }

  .demo-key-chip:hover {
    transform: translateY(-1px);
  }

  .demo-key-chip.primary {
    border-color: #16a34a;
    background: #f0fdf4;
    box-shadow: 2px 2px 0px #16a34a;
    color: #15803d;
  }

  .demo-key-chip.secondary {
    border-color: #3b82f6;
    background: #eff6ff;
    box-shadow: 2px 2px 0px #3b82f6;
    color: #1d4ed8;
  }

  .chip-text {
    display: flex;
    flex-direction: column;
    gap: 2px;
  }

  .chip-text strong {
    font-size: 12px;
    font-weight: 900;
    font-family: var(--font-mono, monospace);
  }

  .chip-text small {
    font-size: 10px;
    color: #475569;
    line-height: 1.25;
  }

  .footer-nav-btn {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 2px;
    background: transparent;
    border: none;
    font-size: 10px;
    font-weight: 800;
    color: #64748b;
    cursor: pointer;
  }

  .footer-nav-btn.active {
    color: #0f172a;
  }

  .footer-nav-btn.reset {
    color: #b45309;
  }

  .footer-unactivated-bar {
    display: flex;
    align-items: center;
    gap: 6px;
    font-size: 11px;
    font-weight: 700;
    color: #64748b;
  }

  .spin-icon {
    animation: spin 1s linear infinite;
  }

  @keyframes spin {
    from { transform: rotate(0deg); }
    to { transform: rotate(360deg); }
  }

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
