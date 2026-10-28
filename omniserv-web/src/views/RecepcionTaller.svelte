<script lang="ts">
  import {
    ArrowLeft,
    Wrench,
    Car,
    User,
    Phone,
    Calendar,
    Clock,
    CheckCircle2,
    AlertCircle,
    FileText,
    Camera,
    Plus,
    Minus,
    Trash2,
    Gauge,
    Fuel,
    ShieldAlert,
    ShieldCheck,
    ClipboardList,
    DollarSign,
    Save,
    RotateCcw,
    Printer,
    Search,
    ChevronRight,
    MapPin,
    PenTool
  } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  interface Props {
    tenantName?: string;
    onBack?: () => void;
    onClosePortal?: () => void;
  }

  let { tenantName = 'OmniServ Taller Mecánico & Centro de Servicio', onBack, onClosePortal }: Props = $props();

  function handleExit() {
    if (onBack) onBack();
    else if (onClosePortal) onClosePortal();
  }

  // --- Personalización de plantilla ---
  const featureCatalog = [
    { id: 'diagnostico', label: 'Diagnóstico / motivo de ingreso' },
    { id: 'inventario', label: 'Inventario de recepción' },
    { id: 'danos', label: 'Daños de carrocería' },
    { id: 'cotizacion', label: 'Cotización de refacciones' },
  ];
  const storageKey = 'omniserv.plantilla.recepcion-taller';
  const defaultLook: Look = {
    font: 'sans', palette: 'graphite', ink: '#1c1917', paper: '#fafaf9', accent: 'var(--accent)',
    radius: 4, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'suave',
    businessName: tenantName, tagline: 'Hoja de inspección vehicular, diagnóstico técnico y asignación de refacciones',
    logo: '', cover: '',
    features: { diagnostico: true, inventario: true, danos: true, cotizacion: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  // Folio de orden generado
  let orderFolio = $state('OS-2026-' + Math.floor(1000 + Math.random() * 9000));
  let receptionDate = $state(new Date().toISOString().substring(0, 10));
  let receptionTime = $state('10:30');
  let technicianAssigned = $state('tech-1');

  // Técnicos disponibles
  const technicians = [
    { id: 'tech-1', name: 'Ing. Carlos Mendoza (Mecánica Mayor & Diagnóstico)' },
    { id: 'tech-2', name: 'Téc. Fernando Ruiz (Frenos, Suspensión & Alineación)' },
    { id: 'tech-3', name: 'Téc. Javier Ortiz (Sistema Eléctrico & Inyección)' }
  ];

  // Datos del Cliente
  let clientName = $state('Lic. Roberto Estrada');
  let clientPhone = $state('+52 (55) 7890-1234');
  let clientEmail = $state('roberto.estrada@empresa.com');

  // Datos del Vehículo / Equipo
  let vehicleMake = $state('Nissan');
  let vehicleModel = $state('Sentra Advance CVT');
  let vehicleYear = $state('2022');
  let vehiclePlate = $state('ABC-458-D');
  let vehicleVin = $state('3N1AB7AP4NY182904');
  let vehicleMileage = $state(48500);
  let fuelLevel = $state(50); // 0 a 100%

  // Diagnóstico / Motivo de ingreso
  let failureDescription = $state('Ruido metálico en tren delantero al frenar y servicio preventivo de los 50,000 km (cambio de aceite, filtros y bujías).');

  // Checklist de recepción de carrocería e inventario interior
  let checklist = $state([
    { id: 'extintor', label: 'Extintor de seguridad', checked: true },
    { id: 'gato', label: 'Gato hidráulico & llave de cruz', checked: true },
    { id: 'refaccion', label: 'Llanta de refacción inflada', checked: true },
    { id: 'antena', label: 'Antena de radio exterior', checked: true },
    { id: 'tapetes', label: 'Juego de tapetes completo (4)', checked: true },
    { id: 'bateria', label: 'Batería en buen estado (sellada)', checked: true },
    { id: 'documentos', label: 'Tarjeta de circulación en guantera', checked: false }
  ]);

  // Zonas de inspección visual de daños preexistentes
  let vehicleDamages = $state([
    { zone: 'Fascia delantera', type: 'Rayón leve', severity: 'Leve', confirmed: true },
    { zone: 'Costado derecho', type: 'Golpe de estacionamiento', severity: 'Medio', confirmed: true }
  ]);

  let newDamageZone = $state('Fascia trasera');
  let newDamageType = $state('Rayón');
  let newDamageSeverity = $state<'Leve' | 'Medio' | 'Grave'>('Leve');

  function addDamageRecord() {
    if (!newDamageType.trim()) return;
    vehicleDamages.push({
      zone: newDamageZone,
      type: newDamageType,
      severity: newDamageSeverity,
      confirmed: true
    });
    newDamageType = '';
  }

  function removeDamageRecord(index: number) {
    vehicleDamages = vehicleDamages.filter((_, i) => i !== index);
  }

  // Refacciones y Mano de Obra presupuestadas
  let serviceItems = $state([
    { id: 'SRV-01', description: 'Servicio de Afinación Mayor 4 Cilindros', type: 'mano_obra', qty: 1, unitPrice: 1850.00 },
    { id: 'REF-01', description: 'Aceite 100% Sintético 5W-30 (Garrafa 5L)', type: 'refaccion', qty: 1, unitPrice: 940.00 },
    { id: 'REF-02', description: 'Filtro de Aceite y Filtro de Aire Original', type: 'refaccion', qty: 1, unitPrice: 420.00 },
    { id: 'REF-03', description: 'Juego de Balatas Cerámicas Delanteras', type: 'refaccion', qty: 1, unitPrice: 1280.00 },
    { id: 'SRV-02', description: 'Rectificado de Discos Delanteros (Par)', type: 'mano_obra', qty: 1, unitPrice: 650.00 }
  ]);

  let newDescription = $state('');
  let newType = $state<'refaccion' | 'mano_obra'>('refaccion');
  let newQty = $state(1);
  let newUnitPrice = $state(0);

  function addItem() {
    if (!newDescription.trim() || newUnitPrice <= 0) return;
    serviceItems.push({
      id: 'ITEM-' + (serviceItems.length + 1),
      description: newDescription,
      type: newType,
      qty: newQty,
      unitPrice: newUnitPrice
    });
    newDescription = '';
    newUnitPrice = 0;
    newQty = 1;
  }

  function removeItem(index: number) {
    serviceItems = serviceItems.filter((_, i) => i !== index);
  }

  const subtotal = $derived(serviceItems.reduce((acc, curr) => acc + curr.qty * curr.unitPrice, 0));
  const iva = $derived(subtotal * 0.16);
  const total = $derived(subtotal + iva);

  let isSaved = $state(false);
  let toastMsg = $state<string | null>(null);

  function showToast(msg: string) {
    toastMsg = msg;
    setTimeout(() => {
      toastMsg = null;
    }, 3500);
  }

  function saveReceptionOrder() {
    isSaved = true;
    showToast('¡Orden de Servicio guardada y registrada en el sistema!');
  }
</script>

<div class="workshop-root" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar recepción de taller" />
  <!-- Toast flotante -->
  {#if toastMsg}
    <div class="toast-floating">
      <CheckCircle2 size={18} />
      <span>{toastMsg}</span>
    </div>
  {/if}

  <!-- Header / Navigation Bar -->
  <header class="workshop-header">
    <div class="workshop-container header-inner">
      <div class="header-left">
        <button type="button" class="btn-back" onclick={handleExit} title="Volver al Catálogo de Plantillas">
          <ArrowLeft size={18} />
          <span>Volver al Catálogo</span>
        </button>
        <div class="tenant-branding">
          <div class="brand-badge">
            {#if look.logo}<img src={look.logo} alt="Logo" class="brand-logo-img" />{:else}<Wrench size={20} />{/if}
          </div>
          <div>
            <div class="badge-title-row">
              <h1 class="store-title">{look.businessName || tenantName}</h1>
              <span class="tech-pill">
                <Car size={13} />
                RECEPCIÓN & CHECK-IN TALLER
              </span>
            </div>
            <p class="store-subtitle">{look.tagline}</p>
          </div>
        </div>
      </div>

      <div class="header-right">
        <div class="order-folio-badge">
          <span class="folio-label">ORDEN DE TRABAJO:</span>
          <strong>{orderFolio}</strong>
        </div>
      </div>
    </div>
  </header>

  <!-- Contenido Principal -->
  <main class="workshop-container main-content">
    {#if isSaved}
      <!-- Resumen / Hoja Imprimible de Entrega -->
      <section class="saved-order-view">
        <div class="saved-card">
          <div class="saved-header">
            <div class="saved-icon-box">
              <CheckCircle2 size={36} />
            </div>
            <div>
              <span class="saved-badge">ORDEN DE SERVICIO REGISTRADA</span>
              <h2>Folio Oficial: {orderFolio}</h2>
              <p>Vehículo ingresado al taller. El cliente recibirá notificaciones de avance por WhatsApp.</p>
            </div>
          </div>

          <div class="saved-grid">
            <div class="saved-block">
              <h3>Datos del Propietario</h3>
              <p><strong>Cliente:</strong> {clientName}</p>
              <p><strong>Teléfono:</strong> {clientPhone}</p>
              <p><strong>Correo:</strong> {clientEmail}</p>
            </div>

            <div class="saved-block">
              <h3>Ficha del Vehículo</h3>
              <p><strong>Unidad:</strong> {vehicleYear} {vehicleMake} {vehicleModel}</p>
              <p><strong>Placas / VIN:</strong> {vehiclePlate} • {vehicleVin}</p>
              <p><strong>Kilometraje:</strong> {vehicleMileage.toLocaleString()} km • <strong>Gasolina:</strong> {fuelLevel}%</p>
            </div>

            <div class="saved-block">
              <h3>Asignación Técnica</h3>
              <p><strong>Técnico Responsable:</strong> {technicians.find(t => t.id === technicianAssigned)?.name}</p>
              <p><strong>Fecha / Hora Recepción:</strong> {receptionDate} a las {receptionTime} hrs</p>
            </div>

            <div class="saved-block">
              <h3>Presupuesto Inicial Estimado</h3>
              <p><strong>Subtotal Partidas:</strong> ${subtotal.toFixed(2)} MXN</p>
              <p><strong>IVA (16%):</strong> ${iva.toFixed(2)} MXN</p>
              <p><strong class="total-saved-price">Total Estimado: ${total.toFixed(2)} MXN</strong></p>
            </div>
          </div>

          <div class="saved-items-table">
            <h3>Refacciones y Trabajos Autorizados</h3>
            <table>
              <thead>
                <tr>
                  <th>Concepto / Descripción</th>
                  <th>Tipo</th>
                  <th>Cant.</th>
                  <th>Precio Unitario</th>
                  <th>Importe</th>
                </tr>
              </thead>
              <tbody>
                {#each serviceItems as item}
                  <tr>
                    <td><strong>{item.description}</strong></td>
                    <td><span class="item-type-badge">{item.type === 'refaccion' ? 'Refacción' : 'Mano de Obra'}</span></td>
                    <td>{item.qty}</td>
                    <td>${item.unitPrice.toFixed(2)}</td>
                    <td><strong>${(item.qty * item.unitPrice).toFixed(2)} MXN</strong></td>
                  </tr>
                {/each}
              </tbody>
            </table>
          </div>

          <div class="saved-actions">
            <button type="button" class="btn-print-order" onclick={() => window.print()}>
              <Printer size={16} />
              <span>Imprimir Hoja de Recepción (Cliente & Taller)</span>
            </button>
            <button type="button" class="btn-edit-order" onclick={() => (isSaved = false)}>
              <RotateCcw size={16} />
              <span>Modificar Orden de Trabajo</span>
            </button>
          </div>
        </div>
      </section>
    {:else}
      <!-- Formulario de Check-In Completo -->
      <form
        class="reception-form"
        onsubmit={(e) => {
          e.preventDefault();
          saveReceptionOrder();
        }}
      >
        <!-- Fila 1: Cliente & Vehículo -->
        <div class="form-two-col">
          <!-- Columna A: Datos del Cliente -->
          <div class="section-card">
            <div class="card-title-row">
              <User size={18} />
              <h2>1. Propietario del Vehículo</h2>
            </div>

            <div class="fields-grid">
              <div class="field-item">
                <label for="c-name">Nombre del Cliente *</label>
                <input id="c-name" type="text" bind:value={clientName} required />
              </div>

              <div class="field-item">
                <label for="c-phone">Teléfono de Contacto (WhatsApp) *</label>
                <input id="c-phone" type="tel" bind:value={clientPhone} required />
              </div>

              <div class="field-item full-width">
                <label for="c-email">Correo Electrónico (Notificaciones de Avance)</label>
                <input id="c-email" type="email" bind:value={clientEmail} />
              </div>

              <div class="field-item full-width">
                <label for="t-assigned">Técnico Mecánico Responsable *</label>
                <select id="t-assigned" bind:value={technicianAssigned}>
                  {#each technicians as tech}
                    <option value={tech.id}>{tech.name}</option>
                  {/each}
                </select>
              </div>
            </div>
          </div>

          <!-- Columna B: Datos de la Unidad -->
          <div class="section-card">
            <div class="card-title-row">
              <Car size={18} />
              <h2>2. Identificación del Vehículo</h2>
            </div>

            <div class="fields-grid">
              <div class="field-item">
                <label for="v-make">Marca</label>
                <input id="v-make" type="text" bind:value={vehicleMake} required />
              </div>

              <div class="field-item">
                <label for="v-model">Modelo / Versión</label>
                <input id="v-model" type="text" bind:value={vehicleModel} required />
              </div>

              <div class="field-item">
                <label for="v-year">Año Modelo</label>
                <input id="v-year" type="text" bind:value={vehicleYear} required />
              </div>

              <div class="field-item">
                <label for="v-plate">Placas de Circulación</label>
                <input id="v-plate" type="text" bind:value={vehiclePlate} required />
              </div>

              <div class="field-item">
                <label for="v-km"><Gauge size={13} /> Kilometraje Actual</label>
                <input id="v-km" type="number" bind:value={vehicleMileage} required />
              </div>

              <div class="field-item">
                <label for="v-fuel"><Fuel size={13} /> Nivel de Combustible: <strong>{fuelLevel}%</strong></label>
                <input
                  id="v-fuel"
                  type="range"
                  min="0"
                  max="100"
                  step="5"
                  bind:value={fuelLevel}
                  class="range-slider"
                />
              </div>
            </div>
          </div>
        </div>

        <!-- Fila 2: Diagnóstico & Motivo de Ingreso -->
        {#if on('diagnostico')}
        <div class="section-card">
          <div class="card-title-row">
            <ClipboardList size={18} />
            <h2>3. Motivo de Ingreso & Diagnóstico Preliminar</h2>
          </div>

          <div class="field-item full-width">
            <label for="f-desc">Falla reportada por el cliente o trabajos solicitados:</label>
            <textarea id="f-desc" rows="3" bind:value={failureDescription} required></textarea>
          </div>
        </div>
        {/if}

        <!-- Fila 3: Inventario de Accesorios & Daños de Carrocería -->
        <div class="form-two-col">
          <!-- Inventario Interior -->
          {#if on('inventario')}
          <div class="section-card">
            <div class="card-title-row">
              <ShieldCheck size={18} />
              <h2>4. Inventario de Recepción</h2>
            </div>

            <div class="checklist-grid">
              {#each checklist as chk}
                <label class="check-box-label">
                  <input type="checkbox" bind:checked={chk.checked} />
                  <span>{chk.label}</span>
                </label>
              {/each}
            </div>
          </div>
          {/if}

          <!-- Inspección de Daños Carrocería -->
          {#if on('danos')}
          <div class="section-card">
            <div class="card-title-row">
              <ShieldAlert size={18} />
              <h2>5. Daños Preexistentes en Carrocería</h2>
            </div>

            <div class="damages-list">
              {#each vehicleDamages as dmg, i}
                <div class="damage-pill">
                  <div class="damage-info">
                    <strong>{dmg.zone}</strong>
                    <span>{dmg.type} ({dmg.severity})</span>
                  </div>
                  <button type="button" class="btn-del-damage" onclick={() => removeDamageRecord(i)}>
                    <Trash2 size={13} />
                  </button>
                </div>
              {/each}
            </div>

            <div class="add-damage-form">
              <div class="damage-inputs">
                <select bind:value={newDamageZone}>
                  <option value="Fascia delantera">Fascia delantera</option>
                  <option value="Fascia trasera">Fascia trasera</option>
                  <option value="Cofre">Cofre</option>
                  <option value="Cajuela">Cajuela</option>
                  <option value="Costado izquierdo">Costado izquierdo</option>
                  <option value="Costado derecho">Costado derecho</option>
                  <option value="Parabrisas / Cristales">Parabrisas / Cristales</option>
                  <option value="Rines / Llantas">Rines / Llantas</option>
                </select>
                <input type="text" placeholder="Detalle (ej. Raspón)" bind:value={newDamageType} />
                <select bind:value={newDamageSeverity}>
                  <option value="Leve">Leve</option>
                  <option value="Medio">Medio</option>
                  <option value="Grave">Grave</option>
                </select>
              </div>
              <button type="button" class="btn-add-dmg" onclick={addDamageRecord}>
                <Plus size={14} />
                <span>Agregar Daño</span>
              </button>
            </div>
          </div>
          {/if}
        </div>

        <!-- Fila 4: Presupuesto de Refacciones y Mano de Obra -->
        {#if on('cotizacion')}
        <div class="section-card">
          <div class="card-title-row">
            <DollarSign size={18} />
            <h2>6. Cotización de Refacciones & Mano de Obra</h2>
          </div>

          <!-- Tabla de partidas -->
          <div class="items-table-wrapper">
            <table class="services-table">
              <thead>
                <tr>
                  <th>Concepto / Refacción</th>
                  <th>Tipo</th>
                  <th>Cant.</th>
                  <th>Precio Unitario (MXN)</th>
                  <th>Total</th>
                  <th>Acción</th>
                </tr>
              </thead>
              <tbody>
                {#each serviceItems as item, idx}
                  <tr>
                    <td><input type="text" bind:value={item.description} class="table-input" /></td>
                    <td>
                      <select bind:value={item.type} class="table-select">
                        <option value="refaccion">Refacción</option>
                        <option value="mano_obra">Mano de Obra</option>
                      </select>
                    </td>
                    <td><input type="number" bind:value={item.qty} min="1" class="table-num-input" /></td>
                    <td><input type="number" bind:value={item.unitPrice} min="0" step="10" class="table-num-input" /></td>
                    <td><strong>${(item.qty * item.unitPrice).toFixed(2)}</strong></td>
                    <td>
                      <button type="button" class="btn-table-del" onclick={() => removeItem(idx)}>
                        <Trash2 size={14} />
                      </button>
                    </td>
                  </tr>
                {/each}
              </tbody>
            </table>
          </div>

          <!-- Agregar nueva partida -->
          <div class="add-item-row">
            <input type="text" placeholder="Nueva Refacción o Mano de Obra..." bind:value={newDescription} />
            <select bind:value={newType}>
              <option value="refaccion">Refacción</option>
              <option value="mano_obra">Mano de Obra</option>
            </select>
            <input type="number" min="1" placeholder="Cant." bind:value={newQty} class="input-qty" />
            <input type="number" min="0" step="10" placeholder="Precio ($)" bind:value={newUnitPrice} class="input-price" />
            <button type="button" class="btn-add-item" onclick={addItem}>
              <Plus size={15} />
              <span>Agregar Partida</span>
            </button>
          </div>

          <!-- Totales -->
          <div class="totals-summary-bar">
            <div class="totals-item">
              <span>Subtotal:</span>
              <strong>${subtotal.toFixed(2)} MXN</strong>
            </div>
            <div class="totals-item">
              <span>IVA (16%):</span>
              <strong>${iva.toFixed(2)} MXN</strong>
            </div>
            <div class="totals-item grand-total">
              <span>TOTAL COTIZADO:</span>
              <strong>${total.toFixed(2)} MXN</strong>
            </div>
          </div>
        </div>
        {/if}

        <!-- Botones de Acción -->
        <div class="form-actions-footer">
          <button type="button" class="btn-cancel" onclick={handleExit}>
            <span>Cancelar</span>
          </button>
          <button type="submit" class="btn-save-order">
            <Save size={18} />
            <span>Guardar & Generar Hoja de Recepción</span>
          </button>
        </div>
      </form>
    {/if}
  </main>
</div>

<style>
  .workshop-root {
    min-height: 100vh;
    background-color: var(--paper);
    color: var(--ink);
    font-family: var(--font);
    padding-bottom: 60px;
  }
  .brand-logo-img { width: 100%; height: 100%; object-fit: cover; border-radius: inherit; }

  .workshop-container {
    max-width: 1280px;
    margin: 0 auto;
    padding: 0 20px;
  }

  /* Floating Toast */
  .toast-floating {
    position: fixed;
    bottom: 24px;
    right: 24px;
    background: var(--ink);
    color: var(--paper);
    padding: 12px 20px;
    border: 2px solid #000000;
    box-shadow: 4px 4px 0px #000000;
    display: flex;
    align-items: center;
    gap: 10px;
    font-size: 0.9rem;
    font-weight: 600;
    z-index: 1000;
  }

  /* Header */
  .workshop-header {
    background: var(--surface);
    border-bottom: 3px solid var(--ink);
    padding: 16px 0;
    box-shadow: 0 4px 0px rgba(15, 23, 42, 0.05);
  }

  .header-inner {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 20px;
    flex-wrap: wrap;
  }

  .header-left {
    display: flex;
    align-items: center;
    gap: 18px;
  }

  .btn-back {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 2px solid var(--ink);
    padding: 8px 14px;
    font-size: 0.85rem;
    font-weight: 700;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
    transition: all 0.15s ease;
  }

  .btn-back:hover {
    background: var(--line);
    transform: translate(-1px, -1px);
    box-shadow: 3px 3px 0px var(--ink);
  }

  .tenant-branding {
    display: flex;
    align-items: center;
    gap: 12px;
  }

  .brand-badge {
    width: 42px;
    height: 42px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: var(--radius);
    box-shadow: var(--shadow-offset) var(--shadow-offset) 0px var(--ink);
    display: flex;
    align-items: center;
    justify-content: center;
    flex: none;
    overflow: hidden;
  }

  .badge-title-row {
    display: flex;
    align-items: center;
    gap: 10px;
  }

  .store-title {
    font-size: 1.25rem;
    font-weight: 800;
    margin: 0;
    letter-spacing: -0.02em;
  }

  .tech-pill {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    background: #ffedd5;
    color: #9a3412;
    border: 1.5px solid var(--accent);
    padding: 2px 8px;
    font-size: 0.7rem;
    font-weight: 800;
    border-radius: 4px;
  }

  .store-subtitle {
    margin: 3px 0 0 0;
    font-size: 0.82rem;
    color: var(--muted);
  }

  .order-folio-badge {
    background: var(--ink);
    color: var(--paper);
    padding: 8px 16px;
    border: 2px solid #000000;
    box-shadow: 3px 3px 0px var(--accent);
    display: flex;
    flex-direction: column;
    align-items: flex-end;
  }

  .folio-label {
    font-size: 0.68rem;
    font-weight: 800;
    color: #fdba74;
  }

  .order-folio-badge strong {
    font-size: 1.15rem;
    font-family: monospace;
  }

  /* Main Content Form */
  .main-content {
    margin-top: 24px;
  }

  .reception-form {
    display: flex;
    flex-direction: column;
    gap: 20px;
  }

  .form-two-col {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 20px;
  }

  @media (max-width: 900px) {
    .form-two-col {
      grid-template-columns: 1fr;
    }
  }

  .section-card {
    background: var(--surface);
    border: 3px solid var(--ink);
    box-shadow: 4px 4px 0px var(--ink);
    padding: 20px;
    display: flex;
    flex-direction: column;
    gap: 16px;
  }

  .card-title-row {
    display: flex;
    align-items: center;
    gap: 10px;
    border-bottom: 2px solid var(--ink);
    padding-bottom: 10px;
  }

  .card-title-row h2 {
    margin: 0;
    font-size: 1.05rem;
    font-weight: 800;
  }

  .fields-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 12px;
  }

  .field-item {
    display: flex;
    flex-direction: column;
    gap: 4px;
  }

  .field-item.full-width {
    grid-column: 1 / -1;
  }

  .field-item label {
    font-size: 0.75rem;
    font-weight: 700;
    color: var(--muted);
    display: flex;
    align-items: center;
    gap: 5px;
  }

  .field-item input, .field-item select, .field-item textarea {
    background: var(--paper);
    border: 2px solid var(--ink);
    padding: 9px 12px;
    font-size: 0.85rem;
    font-weight: 600;
    outline: none;
    font-family: inherit;
  }

  .field-item input:focus, .field-item select:focus, .field-item textarea:focus {
    background: var(--surface);
    border-color: var(--accent);
  }

  .range-slider {
    padding: 0 !important;
    height: 10px;
    cursor: pointer;
    accent-color: var(--accent);
  }

  /* Checklist Grid */
  .checklist-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 10px;
  }

  .check-box-label {
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 0.8rem;
    font-weight: 600;
    background: var(--paper);
    border: 1px solid var(--line);
    padding: 8px 10px;
    cursor: pointer;
  }

  .check-box-label input {
    accent-color: var(--ink);
    width: 16px;
    height: 16px;
  }

  /* Damages Section */
  .damages-list {
    display: flex;
    flex-direction: column;
    gap: 6px;
    max-height: 140px;
    overflow-y: auto;
  }

  .damage-pill {
    display: flex;
    justify-content: space-between;
    align-items: center;
    background: #fff7ed;
    border: 1.5px solid #fdba74;
    padding: 6px 10px;
    font-size: 0.78rem;
  }

  .damage-info strong {
    color: #9a3412;
  }

  .damage-info span {
    color: var(--muted);
    margin-left: 6px;
  }

  .btn-del-damage {
    background: #fee2e2;
    border: 1px solid #ef4444;
    color: #b91c1c;
    padding: 3px 6px;
    cursor: pointer;
  }

  .add-damage-form {
    display: flex;
    gap: 8px;
    flex-wrap: wrap;
    background: var(--paper);
    border: 1px solid var(--line);
    padding: 10px;
  }

  .damage-inputs {
    display: flex;
    gap: 6px;
    flex: 1;
    flex-wrap: wrap;
  }

  .damage-inputs select, .damage-inputs input {
    background: var(--surface);
    border: 1.5px solid var(--ink);
    padding: 6px 8px;
    font-size: 0.78rem;
    font-weight: 600;
  }

  .btn-add-dmg {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    background: var(--ink);
    color: var(--paper);
    border: 1.5px solid #000000;
    padding: 6px 12px;
    font-size: 0.75rem;
    font-weight: 700;
    cursor: pointer;
  }

  /* Partidas & Cotización Table */
  .items-table-wrapper {
    overflow-x: auto;
  }

  .services-table {
    width: 100%;
    border-collapse: collapse;
    text-align: left;
    font-size: 0.82rem;
  }

  .services-table th {
    background: var(--ink);
    color: var(--paper);
    padding: 10px 12px;
    font-size: 0.72rem;
    font-weight: 800;
    text-transform: uppercase;
  }

  .services-table td {
    padding: 8px 10px;
    border: 1px solid var(--line);
    background: var(--surface);
  }

  .table-input {
    width: 100%;
    background: var(--paper);
    border: 1px solid var(--line);
    padding: 6px 8px;
    font-size: 0.8rem;
    font-weight: 600;
  }

  .table-select {
    background: var(--paper);
    border: 1px solid var(--line);
    padding: 6px 8px;
    font-size: 0.78rem;
    font-weight: 600;
  }

  .table-num-input {
    width: 90px;
    background: var(--paper);
    border: 1px solid var(--line);
    padding: 6px 8px;
    font-size: 0.8rem;
    font-weight: 700;
    font-family: monospace;
  }

  .btn-table-del {
    background: #fee2e2;
    border: 1px solid #ef4444;
    color: #b91c1c;
    padding: 4px 8px;
    cursor: pointer;
  }

  .add-item-row {
    display: flex;
    gap: 8px;
    background: var(--paper);
    border: 2px dashed var(--ink);
    padding: 12px;
    flex-wrap: wrap;
    align-items: center;
  }

  .add-item-row input, .add-item-row select {
    background: var(--surface);
    border: 2px solid var(--ink);
    padding: 8px 10px;
    font-size: 0.82rem;
    font-weight: 600;
  }

  .add-item-row input:first-child {
    flex: 1;
    min-width: 220px;
  }

  .input-qty {
    width: 70px;
  }

  .input-price {
    width: 110px;
  }

  .btn-add-item {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    background: var(--accent);
    color: var(--accent-ink);
    border: 2px solid var(--accent);
    padding: 8px 14px;
    font-size: 0.8rem;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }

  .totals-summary-bar {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 2px solid var(--ink);
    padding: 14px 20px;
    display: flex;
    justify-content: flex-end;
    gap: 24px;
    align-items: center;
    flex-wrap: wrap;
  }

  .totals-item {
    display: flex;
    flex-direction: column;
    align-items: flex-end;
    font-size: 0.8rem;
  }

  .totals-item strong {
    font-size: 1rem;
    font-family: monospace;
  }

  .totals-item.grand-total strong {
    font-size: 1.35rem;
    color: var(--accent);
  }

  /* Form Actions Footer */
  .form-actions-footer {
    display: flex;
    justify-content: flex-end;
    gap: 14px;
    margin-top: 10px;
  }

  .btn-cancel {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 2px solid var(--ink);
    padding: 12px 20px;
    font-size: 0.9rem;
    font-weight: 700;
    cursor: pointer;
  }

  .btn-save-order {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid #000000;
    padding: 14px 28px;
    font-size: 0.95rem;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 3px 3px 0px var(--accent);
    transition: all 0.15s ease;
  }

  .btn-save-order:hover {
    background: var(--ink);
    transform: translate(-1px, -1px);
    box-shadow: 4px 4px 0px var(--accent);
  }

  /* Saved View */
  .saved-order-view {
    max-width: 900px;
    margin: 0 auto;
  }

  .saved-card {
    background: var(--surface);
    border: 4px solid var(--ink);
    box-shadow: 8px 8px 0px var(--ink);
    padding: 32px;
    display: flex;
    flex-direction: column;
    gap: 24px;
  }

  .saved-header {
    display: flex;
    align-items: center;
    gap: 20px;
    border-bottom: 2px solid var(--ink);
    padding-bottom: 20px;
  }

  .saved-icon-box {
    width: 60px;
    height: 60px;
    background: #ffedd5;
    color: var(--accent);
    border: 3px solid var(--accent);
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
  }

  .saved-badge {
    background: var(--accent);
    color: var(--accent-ink);
    font-size: 0.7rem;
    font-weight: 800;
    padding: 3px 8px;
  }

  .saved-header h2 {
    margin: 6px 0 2px 0;
    font-size: 1.4rem;
    font-weight: 800;
    font-family: monospace;
  }

  .saved-header p {
    margin: 0;
    font-size: 0.85rem;
    color: var(--muted);
  }

  .saved-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 16px;
  }

  @media (max-width: 768px) {
    .saved-grid {
      grid-template-columns: 1fr;
    }
  }

  .saved-block {
    background: var(--paper);
    border: 1.5px solid var(--line);
    padding: 14px;
    display: flex;
    flex-direction: column;
    gap: 4px;
    font-size: 0.82rem;
  }

  .saved-block h3 {
    margin: 0 0 6px 0;
    font-size: 0.85rem;
    font-weight: 800;
    text-transform: uppercase;
    color: var(--ink);
    border-bottom: 1px solid var(--line);
    padding-bottom: 4px;
  }

  .saved-block p {
    margin: 0;
  }

  .total-saved-price {
    color: var(--accent);
    font-family: monospace;
    font-size: 1.1rem;
  }

  .saved-items-table {
    border: 2px solid var(--ink);
  }

  .saved-items-table h3 {
    background: var(--ink);
    color: var(--paper);
    margin: 0;
    padding: 10px 14px;
    font-size: 0.85rem;
    font-weight: 800;
    text-transform: uppercase;
  }

  .saved-items-table table {
    width: 100%;
    border-collapse: collapse;
    font-size: 0.82rem;
  }

  .saved-items-table th {
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    padding: 8px 12px;
    font-size: 0.75rem;
    font-weight: 800;
    text-align: left;
    border-bottom: 1px solid var(--line);
  }

  .saved-items-table td {
    padding: 10px 12px;
    border-bottom: 1px solid var(--line);
  }

  .item-type-badge {
    background: var(--line);
    padding: 2px 6px;
    font-size: 0.7rem;
    font-weight: 700;
  }

  .saved-actions {
    display: flex;
    gap: 14px;
    flex-wrap: wrap;
  }

  .btn-print-order {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid #000000;
    padding: 12px 22px;
    font-size: 0.9rem;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 3px 3px 0px var(--accent);
  }

  .btn-edit-order {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 2px solid var(--ink);
    padding: 12px 22px;
    font-size: 0.9rem;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
  }

  @media (max-width: 900px) {
    .header-inner {
      flex-direction: column;
      align-items: stretch;
      gap: 14px;
    }
    .form-two-col {
      grid-template-columns: 1fr;
    }
    .totals-summary-bar {
      justify-content: space-between;
      gap: 12px;
    }
  }

  @media (max-width: 640px) {
    .header-left {
      flex-direction: column;
      align-items: flex-start;
      gap: 10px;
    }
    .btn-back {
      width: 100%;
      justify-content: center;
    }
    .tenant-branding {
      width: 100%;
    }
    .fields-grid {
      grid-template-columns: 1fr;
    }
    .checklist-grid {
      grid-template-columns: 1fr;
    }
    .add-damage-form {
      flex-direction: column;
    }
    .damage-inputs {
      flex-direction: column;
    }
    .btn-add-dmg {
      width: 100%;
      justify-content: center;
    }
    .form-actions-footer {
      flex-direction: column;
    }
    .btn-cancel, .btn-save-order {
      width: 100%;
      justify-content: center;
    }
    .saved-card {
      padding: 18px 14px;
    }
    .saved-header {
      flex-direction: column;
      align-items: flex-start;
      gap: 12px;
    }
    .saved-actions {
      flex-direction: column;
    }
    .btn-print-order, .btn-edit-order {
      width: 100%;
      justify-content: center;
    }
  }
</style>
