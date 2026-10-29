<script lang="ts">
  import {
    Calendar,
    Clock,
    User,
    Phone,
    Mail,
    CheckCircle2,
    Scissors,
    Sparkles,
    ShieldCheck,
    ChevronRight,
    MapPin,
    ArrowLeft,
    Star
  } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  interface Props {
    catalog?: any[];
    staff?: any[];
    tenantName?: string;
    onBack?: () => void;
    onClosePortal?: () => void;
  }

  let { onBack, onClosePortal }: Props = $props();

  const handleBack = () => {
    if (onBack) onBack();
    else if (onClosePortal) onClosePortal();
  };

  // --- Personalización de plantilla ---
  const featureCatalog = [
    { id: 'especialista', label: 'Paso: elegir especialista' },
    { id: 'instrucciones', label: 'Campo de instrucciones especiales' },
    { id: 'garantia', label: 'Sello de garantía / cancelación' },
  ];
  const storageKey = 'omniserv.plantilla.agendar-cliente';
  const defaultLook: Look = {
    font: 'sans', palette: 'omniserv', ink: '#0f172a', paper: '#f8fafc', accent: '#0ea5e9',
    radius: 10, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'suave',
    businessName: 'Studio Barber & Spa',
    tagline: 'Reserva tu cita en línea en segundos',
    logo: '', cover: '',
    features: { especialista: true, instrucciones: true, garantia: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  interface Service {
    id: string;
    name: string;
    duration: string;
    price: number;
    description: string;
    icon: string;
    popular?: boolean;
  }

  const services: Service[] = [
    {
      id: 'srv-1',
      name: 'Corte de Cabello & Styling Pro',
      duration: '45 min',
      price: 250,
      description: 'Asesoría de imagen personalizada, corte con tijera/máquina, lavado revitalizante y peinado.',
      icon: 'scissors',
      popular: true
    },
    {
      id: 'srv-2',
      name: 'Barba de Precisión & Toalla Caliente',
      duration: '35 min',
      price: 180,
      description: 'Perfilado con navaja tradicional, exfoliación, tratamiento con aceites esenciales y toalla al vapor.',
      icon: 'sparkles'
    },
    {
      id: 'srv-3',
      name: 'Combo Completo OmniStyle',
      duration: '75 min',
      price: 380,
      description: 'Corte estilizado + Ritual de barba completo + Mascarilla purificante facial + Bebida de cortesía.',
      icon: 'sparkles',
      popular: true
    },
    {
      id: 'srv-4',
      name: 'Tratamiento Capilar & Hidratación',
      duration: '50 min',
      price: 320,
      description: 'Terapia nutritiva de keratina y colágeno para reparar puntas y devolver brillo natural.',
      icon: 'shield'
    }
  ];

  const specialists = [
    { id: 'esp-1', name: 'Carlos Mendoza', role: 'Master Stylist', rating: 4.9, reviews: 142 },
    { id: 'esp-2', name: 'Valeria Ramos', role: 'Colorista & Barber Pro', rating: 5.0, reviews: 98 },
    { id: 'esp-3', name: 'Cualquier especialista disponible', role: 'Asignación automática más rápida', rating: 4.9, reviews: 300 }
  ];

  const availableTimes = [
    '10:00 AM', '11:00 AM', '12:30 PM', '02:00 PM', '03:30 PM', '05:00 PM', '06:30 PM', '07:30 PM'
  ];

  let selectedService = $state<Service>(services[0]);
  let selectedSpecialist = $state(specialists[0].id);
  let selectedDate = $state('2026-09-25');
  let selectedTime = $state('11:00 AM');

  let clientName = $state('');
  let clientPhone = $state('');
  let clientEmail = $state('');
  let clientNotes = $state('');

  let bookingConfirmed = $state(false);
  let bookingId = $state('');

  function handleConfirmBooking(e: Event) {
    e.preventDefault();
    if (!clientName || !clientPhone) return;
    bookingId = 'AG-' + Math.floor(100000 + Math.random() * 900000);
    bookingConfirmed = true;
  }

  function resetBooking() {
    bookingConfirmed = false;
    clientName = '';
    clientPhone = '';
    clientEmail = '';
    clientNotes = '';
  }
</script>

<div class="booking-portal" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar agenda de citas" />
  <!-- Header -->
  <header class="top-nav">
    <div class="nav-content">
      {#if onBack || onClosePortal}
        <button type="button" class="btn-back" onclick={handleBack}>
          <ArrowLeft size={18} />
          <span>Volver al Catálogo</span>
        </button>
      {/if}
      <div class="brand">
        <div class="brand-logo">
          {#if look.logo}<img src={look.logo} alt="Logo" class="brand-logo-img" />{:else}<Scissors size={20} />{/if}
        </div>
        <div>
          <span class="brand-name">{look.businessName || 'Studio Barber & Spa'}</span>
          <span class="badge-tech">PLANTILLA SERVICIOS / CITAS</span>
        </div>
      </div>
      <div class="shop-status">
        <span class="status-dot"></span> Abierto Hoy · 9:00 AM - 8:30 PM
      </div>
    </div>
  </header>

  <main class="main-container">
    {#if bookingConfirmed}
      <!-- Success Confirmation Screen -->
      <div class="confirmation-card">
        <div class="confirm-icon">
          <CheckCircle2 size={56} color="#16a34a" />
        </div>
        <div class="badge-success">CITA CONFIRMADA EXITOSAMENTE</div>
        <h2>¡Listo, te esperamos pronto!</h2>
        <p class="confirm-desc">Hemos reservado tu horario y enviado la confirmación vía WhatsApp y correo.</p>

        <div class="ticket-box">
          <div class="ticket-row">
            <span class="ticket-label">Código de Reserva:</span>
            <span class="ticket-val mono">{bookingId}</span>
          </div>
          <div class="ticket-row">
            <span class="ticket-label">Servicio:</span>
            <span class="ticket-val bold">{selectedService.name}</span>
          </div>
          <div class="ticket-row">
            <span class="ticket-label">Fecha y Hora:</span>
            <span class="ticket-val">{selectedDate} · {selectedTime}</span>
          </div>
          <div class="ticket-row">
            <span class="ticket-label">Especialista:</span>
            <span class="ticket-val">{specialists.find(s => s.id === selectedSpecialist)?.name}</span>
          </div>
          <div class="ticket-row">
            <span class="ticket-label">Total a Pagar en Local:</span>
            <span class="ticket-val price">${selectedService.price} MXN</span>
          </div>
          <div class="ticket-row">
            <span class="ticket-label">Cliente:</span>
            <span class="ticket-val">{clientName} ({clientPhone})</span>
          </div>
        </div>

        <div class="location-box">
          <MapPin size={18} />
          <span>Av. Reforma 450, Piso 2, Ciudad de México (Estacionamiento incluido)</span>
        </div>

        <div class="confirm-actions">
          <button type="button" class="btn-primary" onclick={resetBooking}>
            Hacer otra reservación
          </button>
          {#if onBack || onClosePortal}
            <button type="button" class="btn-outline" onclick={handleBack}>
              Regresar al Selector de Plantillas
            </button>
          {/if}
        </div>
      </div>
    {:else}
      <!-- Booking Workflow -->
      <div class="booking-grid">
        <!-- Left: Selection Steps -->
        <div class="booking-flow">
          <!-- Step 1: Select Service -->
          <section class="step-card">
            <div class="step-header">
              <span class="step-number">1</span>
              <div>
                <h3>Selecciona tu Servicio</h3>
                <p class="step-subtitle">Elige el tratamiento o experiencia que deseas recibir</p>
              </div>
            </div>

            <div class="services-list">
              {#each services as srv}
                <button
                  type="button"
                  class="service-item"
                  class:active={selectedService.id === srv.id}
                  onclick={() => selectedService = srv}
                >
                  <div class="srv-left">
                    <div class="srv-icon-box">
                      <Scissors size={20} />
                    </div>
                    <div class="srv-info">
                      <div class="srv-title-row">
                        <span class="srv-name">{srv.name}</span>
                        {#if srv.popular}
                          <span class="badge-pop">POPULAR</span>
                        {/if}
                      </div>
                      <p class="srv-desc">{srv.description}</p>
                      <div class="srv-meta">
                        <Clock size={13} /> <span>{srv.duration}</span>
                      </div>
                    </div>
                  </div>
                  <div class="srv-price">
                    <span class="price-val">${srv.price}</span>
                    <span class="price-curr">MXN</span>
                  </div>
                </button>
              {/each}
            </div>
          </section>

          <!-- Step 2: Select Specialist -->
          {#if on('especialista')}
          <section class="step-card">
            <div class="step-header">
              <span class="step-number">2</span>
              <div>
                <h3>Elige tu Especialista</h3>
                <p class="step-subtitle">Profesionales certificados listos para atenderte</p>
              </div>
            </div>

            <div class="specialists-grid">
              {#each specialists as esp}
                <button
                  type="button"
                  class="specialist-card"
                  class:active={selectedSpecialist === esp.id}
                  onclick={() => selectedSpecialist = esp.id}
                >
                  <div class="esp-avatar">
                    <User size={22} />
                  </div>
                  <div class="esp-details">
                    <span class="esp-name">{esp.name}</span>
                    <span class="esp-role">{esp.role}</span>
                    <div class="esp-rating">
                      <Star size={13} fill="#eab308" color="#eab308" />
                      <span>{esp.rating} ({esp.reviews} opiniones)</span>
                    </div>
                  </div>
                </button>
              {/each}
            </div>
          </section>
          {/if}

          <!-- Step 3: Select Date & Time -->
          <section class="step-card">
            <div class="step-header">
              <span class="step-number">3</span>
              <div>
                <h3>Fecha y Horario</h3>
                <p class="step-subtitle">Disponibilidad en tiempo real sincronizada</p>
              </div>
            </div>

            <div class="datetime-container">
              <div class="date-picker-group">
                <span class="input-label">Día de la Cita:</span>
                <input
                  type="date"
                  bind:value={selectedDate}
                  min="2026-09-22"
                  class="custom-date-input"
                />
              </div>

              <div class="time-picker-group">
                <span class="input-label">Horarios Disponibles:</span>
                <div class="time-slots">
                  {#each availableTimes as time}
                    <button
                      type="button"
                      class="time-btn"
                      class:active={selectedTime === time}
                      onclick={() => selectedTime = time}
                    >
                      {time}
                    </button>
                  {/each}
                </div>
              </div>
            </div>
          </section>
        </div>

        <!-- Right: Summary & Customer Data -->
        <aside class="booking-sidebar">
          <form class="summary-card" onsubmit={handleConfirmBooking}>
            <h3 class="summary-title">Resumen de tu Cita</h3>

            <div class="summary-breakdown">
              <div class="summary-item">
                <span class="s-label">Servicio</span>
                <span class="s-value">{selectedService.name}</span>
              </div>
              <div class="summary-item">
                <span class="s-label">Duración</span>
                <span class="s-value">{selectedService.duration}</span>
              </div>
              <div class="summary-item">
                <span class="s-label">Fecha & Hora</span>
                <span class="s-value">{selectedDate} @ {selectedTime}</span>
              </div>
              <div class="summary-item">
                <span class="s-label">Especialista</span>
                <span class="s-value">{specialists.find(s => s.id === selectedSpecialist)?.name}</span>
              </div>
              <div class="divider"></div>
              <div class="summary-total">
                <span>Total Estimado</span>
                <span class="total-price">${selectedService.price} MXN</span>
              </div>
            </div>

            <div class="customer-form-section">
              <h4>Tus Datos de Contacto</h4>
              
              <div class="field-group">
                <label for="c-name" class="field-label">Nombre Completo *</label>
                <div class="input-wrapper">
                  <User size={16} />
                  <input
                    id="c-name"
                    type="text"
                    required
                    placeholder="Ej. Rodrigo Morales"
                    bind:value={clientName}
                  />
                </div>
              </div>

              <div class="field-group">
                <label for="c-phone" class="field-label">Teléfono / WhatsApp *</label>
                <div class="input-wrapper">
                  <Phone size={16} />
                  <input
                    id="c-phone"
                    type="tel"
                    required
                    placeholder="55 1234 5678"
                    bind:value={clientPhone}
                  />
                </div>
              </div>

              <div class="field-group">
                <label for="c-email" class="field-label">Correo Electrónico (opcional)</label>
                <div class="input-wrapper">
                  <Mail size={16} />
                  <input
                    id="c-email"
                    type="email"
                    placeholder="rodrigo@ejemplo.com"
                    bind:value={clientEmail}
                  />
                </div>
              </div>

              {#if on('instrucciones')}
              <div class="field-group">
                <label for="c-notes" class="field-label">Instrucciones Especiales</label>
                <textarea
                  id="c-notes"
                  rows="2"
                  placeholder="¿Algún requerimiento o alergia?"
                  bind:value={clientNotes}
                ></textarea>
              </div>
              {/if}

              <button type="submit" class="btn-submit-booking">
                Confirmar y Agendar Cita
              </button>

              {#if on('garantia')}
              <div class="guarantee-badge">
                <ShieldCheck size={16} color="#16a34a" />
                <span>Sin cargos anticipados · Cancela gratis hasta 2h antes</span>
              </div>
              {/if}
            </div>
          </form>
        </aside>
      </div>
    {/if}
  </main>
</div>

<style>
  .booking-portal {
    min-height: 100vh;
    background-color: var(--paper);
    color: var(--ink);
    font-family: var(--font);
  }
  .brand-logo-img { width: 100%; height: 100%; object-fit: cover; border-radius: inherit; }

  .top-nav {
    background: var(--surface);
    border-bottom: 2px solid var(--ink);
    padding: 1rem 1.5rem;
    position: sticky;
    top: 0;
    z-index: 40;
  }

  .nav-content {
    max-width: 1200px;
    margin: 0 auto;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 1rem;
  }

  .btn-back {
    display: inline-flex;
    align-items: center;
    gap: 0.5rem;
    padding: 0.5rem 0.85rem;
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 8px;
    font-weight: 700;
    font-size: 0.85rem;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--ink);
    transition: all 0.15s ease;
  }
  .btn-back:hover {
    transform: translate(-1px, -1px);
    box-shadow: 3px 3px 0px var(--ink);
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
  }

  .brand {
    display: flex;
    align-items: center;
    gap: 0.75rem;
  }
  .brand-logo {
    background: var(--ink);
    color: var(--paper);
    width: 42px;
    height: 42px;
    display: flex;
    align-items: center;
    justify-content: center;
    border: 2px solid var(--ink);
    border-radius: var(--radius);
    box-shadow: var(--shadow-offset) var(--shadow-offset) 0px var(--ink);
    flex: none;
    overflow: hidden;
  }
  .brand-name {
    display: block;
    font-size: 1.1rem;
    font-weight: 900;
    letter-spacing: -0.02em;
  }
  .badge-tech {
    display: inline-block;
    background: color-mix(in srgb, var(--accent) 14%, var(--surface));
    color: var(--accent);
    font-size: 0.65rem;
    font-weight: 800;
    padding: 0.15rem 0.4rem;
    border: 1.5px solid var(--ink);
    border-radius: 4px;
    letter-spacing: 0.04em;
  }

  .shop-status {
    display: inline-flex;
    align-items: center;
    gap: 0.5rem;
    font-size: 0.85rem;
    font-weight: 600;
    color: var(--muted);
    background: var(--paper);
    padding: 0.4rem 0.75rem;
    border-radius: 20px;
    border: 1px solid var(--line);
  }
  .status-dot {
    width: 8px;
    height: 8px;
    background: #22c55e;
    border-radius: 50%;
    animation: pulse 2s infinite;
  }

  .main-container {
    max-width: 1200px;
    margin: 2rem auto;
    padding: 0 1.5rem 3rem;
  }

  .booking-grid {
    display: grid;
    grid-template-columns: 1fr 380px;
    gap: 2rem;
    align-items: start;
  }

  @media (max-width: 960px) {
    .booking-grid {
      grid-template-columns: 1fr;
    }
  }

  .booking-flow {
    display: flex;
    flex-direction: column;
    gap: 1.75rem;
  }

  .step-card {
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 12px;
    box-shadow: 4px 4px 0px var(--ink);
    padding: 1.5rem;
  }

  .step-header {
    display: flex;
    align-items: center;
    gap: 1rem;
    margin-bottom: 1.25rem;
  }
  .step-number {
    width: 34px;
    height: 34px;
    background: var(--ink);
    color: var(--paper);
    font-weight: 900;
    border-radius: 8px;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 1.1rem;
  }
  .step-header h3 {
    margin: 0;
    font-size: 1.15rem;
    font-weight: 800;
  }
  .step-subtitle {
    margin: 0.15rem 0 0;
    font-size: 0.85rem;
    color: var(--muted);
  }

  /* Services List */
  .services-list {
    display: flex;
    flex-direction: column;
    gap: 0.75rem;
  }
  .service-item {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 1rem 1.25rem;
    background: var(--surface);
    border: 2px solid var(--line);
    border-radius: 10px;
    cursor: pointer;
    text-align: left;
    transition: all 0.15s ease;
  }
  .service-item:hover {
    border-color: var(--ink);
    background: var(--paper);
  }
  .service-item.active {
    border-color: var(--ink);
    background: color-mix(in srgb, var(--accent) 10%, var(--surface));
    box-shadow: 3px 3px 0px var(--ink);
  }
  .srv-left {
    display: flex;
    align-items: flex-start;
    gap: 1rem;
  }
  .srv-icon-box {
    width: 40px;
    height: 40px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 1.5px solid var(--ink);
    border-radius: 8px;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
  }
  .service-item.active .srv-icon-box {
    background: color-mix(in srgb, var(--accent) 30%, var(--surface));
  }
  .srv-title-row {
    display: flex;
    align-items: center;
    gap: 0.5rem;
    margin-bottom: 0.25rem;
  }
  .srv-name {
    font-weight: 800;
    font-size: 0.95rem;
  }
  .badge-pop {
    background: #dc2626;
    color: #ffffff;
    font-size: 0.65rem;
    font-weight: 900;
    padding: 0.1rem 0.4rem;
    border-radius: 4px;
    letter-spacing: 0.05em;
  }
  .srv-desc {
    margin: 0 0 0.4rem;
    font-size: 0.8rem;
    color: var(--muted);
    line-height: 1.35;
  }
  .srv-meta {
    display: flex;
    align-items: center;
    gap: 0.35rem;
    font-size: 0.75rem;
    font-weight: 700;
    color: var(--muted);
  }
  .srv-price {
    text-align: right;
    margin-left: 1rem;
    flex-shrink: 0;
  }
  .price-val {
    display: block;
    font-size: 1.25rem;
    font-weight: 900;
    color: var(--ink);
  }
  .price-curr {
    font-size: 0.7rem;
    font-weight: 700;
    color: var(--muted);
  }

  /* Specialists */
  .specialists-grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
    gap: 0.85rem;
  }
  .specialist-card {
    display: flex;
    align-items: center;
    gap: 0.85rem;
    padding: 0.85rem;
    background: var(--surface);
    border: 2px solid var(--line);
    border-radius: 10px;
    cursor: pointer;
    text-align: left;
    transition: all 0.15s ease;
  }
  .specialist-card:hover {
    border-color: var(--ink);
  }
  .specialist-card.active {
    border-color: var(--ink);
    background: color-mix(in srgb, var(--accent) 14%, var(--surface));
    box-shadow: 3px 3px 0px var(--ink);
  }
  .esp-avatar {
    width: 44px;
    height: 44px;
    background: color-mix(in srgb, var(--ink) 6%, var(--surface));
    border: 1.5px solid var(--ink);
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    flex-shrink: 0;
  }
  .specialist-card.active .esp-avatar {
    background: var(--accent);
    color: var(--ink);
  }
  .esp-name {
    display: block;
    font-weight: 800;
    font-size: 0.85rem;
  }
  .esp-role {
    display: block;
    font-size: 0.75rem;
    color: var(--muted);
  }
  .esp-rating {
    display: flex;
    align-items: center;
    gap: 0.25rem;
    font-size: 0.7rem;
    font-weight: 700;
    margin-top: 0.2rem;
  }

  /* Datetime */
  .datetime-container {
    display: flex;
    flex-direction: column;
    gap: 1.25rem;
  }
  .input-label {
    display: block;
    font-size: 0.85rem;
    font-weight: 800;
    margin-bottom: 0.5rem;
  }
  .custom-date-input {
    width: 100%;
    max-width: 280px;
    padding: 0.75rem 1rem;
    border: 2px solid var(--ink);
    border-radius: 8px;
    font-weight: 700;
    font-size: 0.95rem;
    box-shadow: 2px 2px 0px var(--ink);
  }
  .time-slots {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(100px, 1fr));
    gap: 0.6rem;
  }
  .time-btn {
    padding: 0.6rem 0.5rem;
    background: var(--surface);
    border: 2px solid var(--line);
    border-radius: 8px;
    font-weight: 800;
    font-size: 0.85rem;
    cursor: pointer;
    transition: all 0.15s ease;
  }
  .time-btn:hover {
    border-color: var(--ink);
    background: var(--paper);
  }
  .time-btn.active {
    background: var(--ink);
    color: var(--paper);
    border-color: var(--ink);
    box-shadow: 2px 2px 0px var(--muted);
  }

  /* Sidebar */
  .summary-card {
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 12px;
    box-shadow: 4px 4px 0px var(--ink);
    padding: 1.5rem;
    position: sticky;
    top: 5rem;
  }
  .summary-title {
    margin: 0 0 1rem;
    font-size: 1.1rem;
    font-weight: 900;
    border-bottom: 2px dashed var(--line);
    padding-bottom: 0.75rem;
  }
  .summary-breakdown {
    background: var(--paper);
    border: 1.5px solid var(--line);
    border-radius: 8px;
    padding: 1rem;
    display: flex;
    flex-direction: column;
    gap: 0.5rem;
    margin-bottom: 1.25rem;
  }
  .summary-item {
    display: flex;
    justify-content: space-between;
    font-size: 0.85rem;
  }
  .s-label {
    color: var(--muted);
    font-weight: 600;
  }
  .s-value {
    font-weight: 800;
    text-align: right;
  }
  .divider {
    height: 1px;
    background: var(--line);
    margin: 0.4rem 0;
  }
  .summary-total {
    display: flex;
    justify-content: space-between;
    align-items: center;
    font-weight: 900;
    font-size: 1rem;
  }
  .total-price {
    font-size: 1.3rem;
    color: var(--ink);
  }

  .customer-form-section h4 {
    margin: 0 0 1rem;
    font-size: 0.95rem;
    font-weight: 800;
  }
  .field-group {
    margin-bottom: 0.85rem;
  }
  .field-label {
    display: block;
    font-size: 0.8rem;
    font-weight: 700;
    margin-bottom: 0.35rem;
    color: var(--ink);
  }
  .input-wrapper {
    display: flex;
    align-items: center;
    gap: 0.5rem;
    background: var(--surface);
    border: 2px solid var(--line);
    border-radius: 8px;
    padding: 0.5rem 0.75rem;
    transition: border-color 0.15s;
  }
  .input-wrapper:focus-within {
    border-color: var(--ink);
    box-shadow: 2px 2px 0px var(--ink);
  }
  .input-wrapper input {
    border: none;
    outline: none;
    width: 100%;
    font-size: 0.85rem;
    font-weight: 600;
  }
  textarea {
    width: 100%;
    border: 2px solid var(--line);
    border-radius: 8px;
    padding: 0.5rem 0.75rem;
    font-size: 0.85rem;
    font-family: inherit;
    resize: none;
    box-sizing: border-box;
  }
  textarea:focus {
    border-color: var(--ink);
    outline: none;
    box-shadow: 2px 2px 0px var(--ink);
  }

  .btn-submit-booking {
    width: 100%;
    margin-top: 0.75rem;
    padding: 0.85rem;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: 8px;
    font-weight: 800;
    font-size: 0.95rem;
    cursor: pointer;
    box-shadow: 3px 3px 0px var(--muted);
    transition: all 0.15s ease;
  }
  .btn-submit-booking:hover {
    background: var(--ink);
    transform: translate(-1px, -1px);
    box-shadow: 4px 4px 0px var(--ink);
  }

  .guarantee-badge {
    display: flex;
    align-items: center;
    gap: 0.4rem;
    margin-top: 0.85rem;
    font-size: 0.75rem;
    font-weight: 600;
    color: var(--muted);
    justify-content: center;
    text-align: center;
  }

  /* Confirmation */
  .confirmation-card {
    max-width: 620px;
    margin: 2rem auto;
    background: var(--surface);
    border: 2px solid var(--ink);
    border-radius: 16px;
    box-shadow: 6px 6px 0px var(--ink);
    padding: 2.5rem 2rem;
    text-align: center;
  }
  .confirm-icon {
    margin-bottom: 1rem;
  }
  .badge-success {
    display: inline-block;
    background: #dcfce7;
    color: #166534;
    font-size: 0.75rem;
    font-weight: 900;
    padding: 0.3rem 0.75rem;
    border: 1.5px solid #16a34a;
    border-radius: 20px;
    letter-spacing: 0.05em;
    margin-bottom: 0.75rem;
  }
  .confirmation-card h2 {
    margin: 0 0 0.5rem;
    font-size: 1.75rem;
    font-weight: 900;
  }
  .confirm-desc {
    color: var(--muted);
    font-size: 0.95rem;
    margin: 0 0 1.75rem;
  }
  .ticket-box {
    background: var(--paper);
    border: 2px dashed var(--line);
    border-radius: 12px;
    padding: 1.25rem 1.5rem;
    margin-bottom: 1.5rem;
    text-align: left;
    display: flex;
    flex-direction: column;
    gap: 0.65rem;
  }
  .ticket-row {
    display: flex;
    justify-content: space-between;
    font-size: 0.9rem;
  }
  .ticket-label {
    color: var(--muted);
    font-weight: 600;
  }
  .ticket-val {
    font-weight: 700;
    color: var(--ink);
  }
  .ticket-val.mono {
    font-family: var(--font-mono, monospace);
    font-weight: 900;
    background: var(--line);
    padding: 0.1rem 0.4rem;
    border-radius: 4px;
  }
  .ticket-val.price {
    font-size: 1.1rem;
    font-weight: 900;
    color: #16a34a;
  }
  .location-box {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 0.5rem;
    font-size: 0.85rem;
    color: var(--muted);
    font-weight: 600;
    margin-bottom: 1.75rem;
  }
  .confirm-actions {
    display: flex;
    flex-direction: column;
    gap: 0.75rem;
  }
  .btn-primary {
    padding: 0.85rem;
    background: var(--ink);
    color: var(--paper);
    border: 2px solid var(--ink);
    border-radius: 8px;
    font-weight: 800;
    font-size: 0.95rem;
    cursor: pointer;
    box-shadow: 3px 3px 0px var(--muted);
  }
  .btn-outline {
    padding: 0.85rem;
    background: var(--surface);
    color: var(--ink);
    border: 2px solid var(--ink);
    border-radius: 8px;
    font-weight: 800;
    font-size: 0.95rem;
    cursor: pointer;
    box-shadow: 3px 3px 0px var(--ink);
  }

  @media (max-width: 960px) {
    .main-container {
      padding: 0 1rem 2rem;
      margin: 1rem auto;
    }
    .booking-grid {
      grid-template-columns: 1fr;
    }
    .summary-card {
      position: static;
      top: auto;
    }
  }

  @media (max-width: 640px) {
    .top-nav {
      padding: 0.75rem 1rem;
    }
    .nav-content {
      flex-direction: column;
      align-items: stretch;
      gap: 0.75rem;
    }
    .nav-content > div:last-child {
      display: flex;
      justify-content: space-between;
      align-items: center;
    }
    .service-item {
      flex-direction: column;
      align-items: stretch;
      gap: 0.75rem;
      padding: 0.85rem 1rem;
    }
    .srv-price {
      text-align: left;
      margin-left: 0;
      padding-top: 0.5rem;
      border-top: 1px dashed var(--line);
      display: flex;
      justify-content: space-between;
      align-items: center;
    }
    .specialists-grid {
      grid-template-columns: 1fr;
    }
    .time-slots {
      grid-template-columns: repeat(3, 1fr);
    }
    .custom-date-input {
      max-width: 100%;
    }
    .confirmation-card {
      padding: 1.5rem 1rem;
      margin: 1rem auto;
    }
    .ticket-row {
      flex-direction: column;
      gap: 2px;
    }
    .ticket-val {
      text-align: left;
    }
  }
</style>
