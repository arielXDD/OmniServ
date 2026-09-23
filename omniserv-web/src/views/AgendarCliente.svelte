<script lang="ts">
  import {
    Calendar, Clock, User, Phone, CheckCircle2, ChevronRight,
    MapPin, Sparkles, Check, ArrowLeft, Shield, AlertCircle
  } from 'lucide-svelte';
  import type { CatalogItem, Staff } from '../lib/types';
  import { money } from '../lib/format';

  let {
    catalog = [],
    staff = [],
    tenantName = 'OmniServ Citas & Spa',
    onClosePortal,
    onBookAppointment,
  }: {
    catalog: CatalogItem[];
    staff?: Staff[];
    tenantName?: string;
    onClosePortal?: () => void;
    onBookAppointment?: (appt: any) => void;
  } = $props();

  // Servicios filtrados
  const serviceItems = $derived(
    catalog.filter(i => i.type === 'service' && i.is_active).length > 0
      ? catalog.filter(i => i.type === 'service' && i.is_active)
      : [
          { id: 'srv-1', name: 'Corte de Cabello & Peinado Deluxe', base_price: 380, tax_rate_pct: 16, type: 'service' as const, is_active: true },
          { id: 'srv-2', name: 'Coloración Global & Brillo Espejo', base_price: 950, tax_rate_pct: 16, type: 'service' as const, is_active: true },
          { id: 'srv-3', name: 'Tratamiento Capilar Plex & Keratina', base_price: 720, tax_rate_pct: 16, type: 'service' as const, is_active: true },
          { id: 'srv-4', name: 'Manicura Rusa & Esmaltado Semipermanente', base_price: 450, tax_rate_pct: 16, type: 'service' as const, is_active: true },
          { id: 'srv-5', name: 'Masaje Relajante con Aromaterapia 60m', base_price: 850, tax_rate_pct: 16, type: 'service' as const, is_active: true },
        ]
  );

  const staffList = $derived(
    staff.length > 0
      ? staff
      : [
          { id: 'st-1', full_name: 'Ana Sofía Garza (Master Stylist)', role: 'tecnico' as const },
          { id: 'st-2', full_name: 'Carlos Mendoza (Especialista Color)', role: 'tecnico' as const },
          { id: 'st-3', full_name: 'Cualquier especialista disponible', role: 'tecnico' as const },
        ]
  );

  // Estados del asistente de reserva
  let selectedService = $state<CatalogItem | null>(null);
  let selectedStaff = $state<string>('');
  let selectedDate = $state<string>(new Date().toISOString().split('T')[0]);
  let selectedTime = $state<string>('11:00');
  
  // Datos del cliente
  let clientName = $state('');
  let clientPhone = $state('');
  let clientNotes = $state('');
  let step = $state<'select' | 'confirm' | 'confirmed'>('select');
  let confirmedFolio = $state('');

  const timeSlots = [
    '09:00', '10:00', '11:00', '12:30', '14:00', '15:30', '16:30', '17:30', '18:30'
  ];

  function handleSelectService(s: CatalogItem) {
    selectedService = s;
  }

  function handleProceedToDetails() {
    if (!selectedService) {
      alert('Por favor selecciona un servicio');
      return;
    }
    step = 'confirm';
  }

  function handleConfirmAppointment() {
    if (!clientName.trim() || !clientPhone.trim()) {
      alert('Por favor llena tu nombre y teléfono para confirmar la reservación.');
      return;
    }

    confirmedFolio = `CIT-${Math.floor(1000 + Math.random() * 9000)}`;
    step = 'confirmed';

    if (onBookAppointment) {
      onBookAppointment({
        folio: confirmedFolio,
        service: selectedService,
        date: selectedDate,
        time: selectedTime,
        clientName,
        clientPhone,
        notes: clientNotes,
      });
    }
  }

  function resetForm() {
    selectedService = null;
    clientName = '';
    clientPhone = '';
    clientNotes = '';
    step = 'select';
  }
</script>

<div class="booking-portal">
  <!-- Top header -->
  <header class="booking-topbar">
    <div class="topbar-inner">
      <div class="brand">
        <div class="logo-box">
          <Calendar size={20} />
        </div>
        <div>
          <h2>{tenantName}</h2>
          <p>Portal de Reservaciones y Citas en Línea</p>
        </div>
      </div>
      {#if onClosePortal}
        <button class="btn-return" onclick={onClosePortal}>
          ← Volver a Plantillas
        </button>
      {/if}
    </div>
  </header>

  <!-- Main wizard content -->
  <main class="booking-main">
    <div class="main-container">

      {#if step === 'select'}
        <div class="wizard-header">
          <span class="step-badge">Paso 1 de 2</span>
          <h1>Elige tu Servicio y Horario</h1>
          <p class="wizard-sub">Selecciona el tratamiento deseado y tu especialista de preferencia.</p>
        </div>

        <div class="booking-grid">
          <!-- Columna 1: Catálogo de Servicios -->
          <section class="section-card">
            <h3 class="section-title">1. Selecciona el Servicio</h3>
            <div class="services-list">
              {#each serviceItems as s}
                <button
                  type="button"
                  class="service-item"
                  class:selected={selectedService?.id === s.id}
                  onclick={() => handleSelectService(s)}
                >
                  <div class="service-info">
                    <span class="service-pill">SERVICIO PROFESIONAL</span>
                    <strong class="service-name">{s.name}</strong>
                    <span class="service-dur">Aprox. 45 - 60 min · Garantía de satisfacción</span>
                  </div>
                  <div class="service-price">
                    {money(s.base_price)}
                  </div>
                </button>
              {/each}
            </div>
          </section>

          <!-- Columna 2: Fecha, Hora y Especialista -->
          <section class="section-card">
            <h3 class="section-title">2. Fecha, Hora y Especialista</h3>

            <div class="field-block">
              <label for="appt-date">Fecha de la cita</label>
              <input
                id="appt-date"
                type="date"
                bind:value={selectedDate}
                min={new Date().toISOString().split('T')[0]}
              />
            </div>

            <div class="field-block">
              <label for="appt-staff">Especialista / Profesional</label>
              <select id="appt-staff" bind:value={selectedStaff}>
                <option value="">Cualquier especialista disponible</option>
                {#each staffList as st}
                  <option value={st.id}>{st.full_name}</option>
                {/each}
              </select>
            </div>

            <div class="field-block">
              <span class="field-label">Horarios disponibles</span>
              <div class="time-grid">

                {#each timeSlots as slot}
                  <button
                    type="button"
                    class="time-pill"
                    class:selected={selectedTime === slot}
                    onclick={() => (selectedTime = slot)}
                  >
                    <Clock size={13} />
                    <span>{slot}</span>
                  </button>
                {/each}
              </div>
            </div>

            <div class="selection-summary">
              <div class="summary-line">
                <span>Servicio:</span>
                <strong>{selectedService?.name || 'Ninguno seleccionado'}</strong>
              </div>
              <div class="summary-line">
                <span>Horario:</span>
                <strong>{selectedDate} a las {selectedTime} hrs</strong>
              </div>
              <div class="summary-line total">
                <span>Total estimado:</span>
                <strong class="price-txt">{selectedService ? money(selectedService.base_price) : '$0.00'}</strong>
              </div>
            </div>

            <button
              class="btn-continue"
              disabled={!selectedService}
              onclick={handleProceedToDetails}
            >
              Continuar con mis datos →
            </button>
          </section>
        </div>

      {:else if step === 'confirm'}
        <div class="wizard-header">
          <span class="step-badge">Paso 2 de 2</span>
          <h1>Confirma tus Datos de Contacto</h1>
          <p class="wizard-sub">Te enviaremos la confirmación y recordatorios por WhatsApp y correo.</p>
        </div>

        <div class="confirm-card">
          <div class="form-container">
            <div class="form-row">
              <div class="input-grp">
                <label for="c-name">Nombre completo *</label>
                <input id="c-name" type="text" bind:value={clientName} placeholder="Ej. Mariana López" />
              </div>
              <div class="input-grp">
                <label for="c-phone">Teléfono WhatsApp *</label>
                <input id="c-phone" type="tel" bind:value={clientPhone} placeholder="Ej. 81 1234 5678" />
              </div>
            </div>

            <div class="input-grp">
              <label for="c-notes">Notas o especificaciones para el especialista</label>
              <textarea id="c-notes" rows={3} bind:value={clientNotes} placeholder="Ej. Preferencia de estilo, alergias o solicitudes especiales..."></textarea>
            </div>

            <div class="booking-summary-box">
              <div class="box-row">
                <span>Tratamiento:</span>
                <strong>{selectedService?.name}</strong>
              </div>
              <div class="box-row">
                <span>Fecha y Hora:</span>
                <strong>{selectedDate} · {selectedTime} hrs</strong>
              </div>
              <div class="box-row total">
                <span>Precio a liquidar en sucursal:</span>
                <strong>{selectedService ? money(selectedService.base_price) : '$0.00'}</strong>
              </div>
            </div>

            <div class="btn-group">
              <button class="btn-back" onclick={() => (step = 'select')}>← Cambiar horario/servicio</button>
              <button class="btn-confirm" onclick={handleConfirmAppointment}>Confirmar Reservación</button>
            </div>
          </div>
        </div>

      {:else}
        <!-- Cita Confirmada -->
        <div class="success-wrap">
          <div class="success-box">
            <div class="check-icon">
              <Check size={40} />
            </div>
            <h2>¡Tu Cita está Confirmada!</h2>
            <div class="folio-tag">Folio: <strong>{confirmedFolio}</strong></div>

            <p class="success-desc">
              Hemos reservado tu espacio en nuestra agenda. Se ha enviado una copia de los detalles al <strong>{clientPhone}</strong>.
            </p>

            <div class="details-card">
              <div class="detail-line">
                <span>Servicio:</span>
                <strong>{selectedService?.name}</strong>
              </div>
              <div class="detail-line">
                <span>Fecha:</span>
                <strong>{selectedDate}</strong>
              </div>
              <div class="detail-line">
                <span>Hora:</span>
                <strong>{selectedTime} hrs</strong>
              </div>
              <div class="detail-line">
                <span>Titular:</span>
                <strong>{clientName}</strong>
              </div>
            </div>

            <button class="btn-finish" onclick={resetForm}>
              Agendar otra cita
            </button>
          </div>
        </div>
      {/if}

    </div>
  </main>
</div>

<style>
  .booking-portal {
    min-height: 100vh;
    background: #f8fafc;
    color: #0f172a;
    font-family: var(--font-sans, 'Plus Jakarta Sans', sans-serif);
  }

  .booking-topbar {
    background: #ffffff;
    border-bottom: 2px solid #0f172a;
    padding: 16px 24px;
  }
  .topbar-inner {
    max-width: 1100px;
    margin: 0 auto;
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  .brand {
    display: flex;
    align-items: center;
    gap: 12px;
  }
  .logo-box {
    width: 40px;
    height: 40px;
    background: #0f172a;
    color: #fff;
    display: flex;
    align-items: center;
    justify-content: center;
    border-radius: 2px;
    box-shadow: 2px 2px 0px #0f172a;
  }
  .brand h2 {
    font-size: 18px;
    font-weight: 800;
  }
  .brand p {
    font-size: 11px;
    color: #64748b;
    font-weight: 600;
  }
  .btn-return {
    padding: 8px 14px;
    border: 2px solid #0f172a;
    background: #ffffff;
    font-weight: 700;
    font-size: 13px;
    box-shadow: 2px 2px 0px #0f172a;
    border-radius: 2px;
  }

  .booking-main {
    padding: 36px 24px 60px;
  }
  .main-container {
    max-width: 1100px;
    margin: 0 auto;
  }

  .wizard-header {
    margin-bottom: 28px;
    text-align: center;
  }
  .step-badge {
    background: #0f172a;
    color: #fff;
    font-size: 11px;
    font-weight: 800;
    padding: 3px 10px;
    border-radius: 2px;
    text-transform: uppercase;
    display: inline-block;
    margin-bottom: 8px;
  }
  .wizard-header h1 {
    font-size: 28px;
    font-weight: 800;
    letter-spacing: -0.5px;
    margin-bottom: 6px;
  }
  .wizard-sub {
    font-size: 14px;
    color: #64748b;
  }

  .booking-grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 24px;
  }

  .section-card {
    background: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    padding: 24px;
    box-shadow: 4px 4px 0px #0f172a;
  }
  .section-title {
    font-size: 16px;
    font-weight: 800;
    margin-bottom: 18px;
    padding-bottom: 10px;
    border-bottom: 2px dashed #cbd5e1;
  }

  .services-list {
    display: flex;
    flex-direction: column;
    gap: 10px;
  }
  .service-item {
    padding: 14px;
    border: 2px solid #cbd5e1;
    border-radius: 2px;
    background: #fff;
    display: flex;
    justify-content: space-between;
    align-items: center;
    text-align: left;
    transition: all 0.15s ease;
  }
  .service-item:hover {
    border-color: #0f172a;
  }
  .service-item.selected {
    border-color: #0f172a;
    background: #0f172a;
    color: #fff;
    box-shadow: 3px 3px 0px #0f172a;
  }
  .service-pill {
    font-size: 9px;
    font-weight: 800;
    letter-spacing: 0.08em;
    color: #64748b;
  }
  .service-item.selected .service-pill {
    color: #94a3b8;
  }
  .service-name {
    display: block;
    font-size: 14px;
    font-weight: 700;
    margin: 2px 0;
  }
  .service-dur {
    font-size: 11.5px;
    color: #64748b;
  }
  .service-item.selected .service-dur {
    color: #cbd5e1;
  }
  .service-price {
    font-family: var(--font-mono, monospace);
    font-weight: 800;
    font-size: 16px;
    white-space: nowrap;
    margin-left: 12px;
  }

  .field-block {
    margin-bottom: 16px;
    display: flex;
    flex-direction: column;
    gap: 6px;
  }
  .field-block label, .field-label {
    font-size: 12px;
    font-weight: 700;
    text-transform: uppercase;
    color: #0f172a;
  }

  .field-block input, .field-block select {
    border: 2px solid #0f172a;
    border-radius: 2px;
    padding: 10px;
    font-size: 14px;
    background: #fff;
  }

  .time-grid {
    display: grid;
    grid-template-columns: repeat(3, 1fr);
    gap: 8px;
  }
  .time-pill {
    padding: 8px 6px;
    border: 2px solid #0f172a;
    border-radius: 2px;
    background: #fff;
    font-weight: 700;
    font-size: 12px;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 6px;
  }
  .time-pill.selected {
    background: #0f172a;
    color: #fff;
  }

  .selection-summary {
    background: #f1f5f9;
    border: 1.5px solid #0f172a;
    padding: 14px;
    border-radius: 2px;
    margin: 20px 0;
  }
  .summary-line {
    display: flex;
    justify-content: space-between;
    font-size: 12.5px;
    margin-bottom: 4px;
    color: #475569;
  }
  .summary-line.total {
    margin-top: 8px;
    padding-top: 8px;
    border-top: 1px dashed #94a3b8;
    color: #0f172a;
  }
  .price-txt {
    font-family: var(--font-mono, monospace);
    font-size: 16px;
  }

  .btn-continue {
    width: 100%;
    padding: 14px;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-size: 14.5px;
    font-weight: 800;
    box-shadow: 3px 3px 0px #0f172a;
  }
  .btn-continue:disabled {
    opacity: 0.4;
    cursor: not-allowed;
  }

  /* Form Step */
  .confirm-card {
    background: #ffffff;
    border: 2px solid #0f172a;
    box-shadow: 6px 6px 0px #0f172a;
    max-width: 600px;
    margin: 0 auto;
    padding: 32px;
    border-radius: 2px;
  }
  .form-container {
    display: flex;
    flex-direction: column;
    gap: 16px;
  }
  .form-row {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 14px;
  }
  .input-grp {
    display: flex;
    flex-direction: column;
    gap: 6px;
  }
  .input-grp label {
    font-size: 12px;
    font-weight: 700;
    text-transform: uppercase;
  }
  .input-grp input, .input-grp textarea {
    border: 2px solid #0f172a;
    border-radius: 2px;
    padding: 10px 12px;
    font-size: 14px;
  }

  .booking-summary-box {
    background: #f8fafc;
    border: 1.5px solid #0f172a;
    padding: 16px;
    border-radius: 2px;
  }
  .box-row {
    display: flex;
    justify-content: space-between;
    font-size: 13px;
    margin-bottom: 6px;
  }
  .box-row.total {
    margin-top: 8px;
    padding-top: 8px;
    border-top: 1px dashed #cbd5e1;
    font-size: 14px;
  }

  .btn-group {
    display: flex;
    justify-content: space-between;
    gap: 12px;
    margin-top: 12px;
  }
  .btn-back {
    padding: 12px 16px;
    border: 2px solid #cbd5e1;
    background: #fff;
    font-weight: 700;
    border-radius: 2px;
  }
  .btn-confirm {
    flex: 1;
    padding: 12px 20px;
    background: #047857;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-weight: 800;
    box-shadow: 3px 3px 0px #0f172a;
  }

  /* Success View */
  .success-wrap {
    max-width: 500px;
    margin: 0 auto;
  }
  .success-box {
    background: #ffffff;
    border: 2px solid #0f172a;
    box-shadow: 6px 6px 0px #0f172a;
    padding: 36px 28px;
    text-align: center;
    border-radius: 2px;
  }
  .check-icon {
    width: 64px;
    height: 64px;
    background: #dcfce7;
    color: #047857;
    border: 2px solid #0f172a;
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    margin: 0 auto 16px;
  }
  .success-box h2 {
    font-size: 22px;
    font-weight: 800;
    margin-bottom: 6px;
  }
  .folio-tag {
    display: inline-block;
    background: #f1f5f9;
    border: 1.5px solid #0f172a;
    padding: 4px 12px;
    border-radius: 2px;
    font-size: 13px;
    margin-bottom: 14px;
  }
  .success-desc {
    font-size: 13.5px;
    color: #475569;
    line-height: 1.5;
    margin-bottom: 20px;
  }
  .details-card {
    text-align: left;
    background: #f8fafc;
    border: 1.5px solid #0f172a;
    padding: 14px;
    border-radius: 2px;
    margin-bottom: 24px;
  }
  .detail-line {
    display: flex;
    justify-content: space-between;
    font-size: 13px;
    padding: 4px 0;
  }
  .btn-finish {
    width: 100%;
    padding: 12px;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    font-weight: 800;
    box-shadow: 3px 3px 0px #0f172a;
  }

  @media (max-width: 768px) {
    .booking-grid, .form-row {
      grid-template-columns: 1fr;
    }
    .topbar-inner {
      flex-direction: column;
      gap: 12px;
      align-items: flex-start;
    }
  }
</style>
