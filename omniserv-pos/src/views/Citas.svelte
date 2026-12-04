<script lang="ts">
  const statusLabel: Record<string, string> = {
    scheduled: 'Agendada', confirmed: 'Confirmada', in_progress: 'En atención',
    completed: 'Completada', cancelled: 'Cancelada', no_show: 'No vino',
  };
  import { RefreshCw } from 'lucide-svelte';
  import type { Appointment, CatalogItem, Customer, Staff } from '../lib/types';
  import { timeHm, apptClass, money } from '../lib/format';

  let { appointments, catalog, customers, staff, onCreate, onStatus, onSync }: {
    appointments: Appointment[];
    catalog: CatalogItem[];
    customers: Customer[];
    staff: Staff[];
    onCreate: (p: { customer_id: string; staff_id: string; serviceId: string; start: string; notes: string }) => void;
    onStatus: (id: string, status: string) => void;
    onSync: () => void;
  } = $props();

  let customerId = $state('');
  let notes = $state('');
  let serviceId = $state('');
  let staffId = $state('');
  let start = $state('');
  const services = $derived(catalog.filter((i) => i.type === 'service'));

  $effect(() => {
    if (!serviceId && services[0]) serviceId = services[0].id;
    if (!staffId && staff[0]) staffId = staff[0].id;
    if (!start) {
      const d = new Date(Date.now() + 60 * 60 * 1000);
      d.setMinutes(0, 0, 0);
      start = d.toISOString().slice(0, 16);
    }
  });

  function submit(e: Event) {
    e.preventDefault();
    if (!serviceId || !staffId || !start) return;
    onCreate({ customer_id: customerId, staff_id: staffId, serviceId, start, notes });
    notes = '';
  }
</script>

<div class="page">
  <div class="page-head">
    <div>
      <h2>Agenda</h2>
      <p class="muted">Turnos del tenant. El cobro se hace en POS.</p>
    </div>
    <button class="btn-outline" onclick={onSync}><RefreshCw size={14} /> Actualizar</button>
  </div>
  <div class="split">
    <form onsubmit={submit}>
      <h3>Nueva cita</h3>
      <label for="appt-cust">Cliente</label>
      <select id="appt-cust" bind:value={customerId}>
        <option value="">Mostrador / walk-in</option>
        {#each customers as c}
          <option value={c.id}>{c.full_name}</option>
        {/each}
      </select>
      <label for="appt-notes">Nota / nombre</label>
      <input id="appt-notes" bind:value={notes} placeholder="Opcional" />
      <label for="appt-staff">Profesional</label>
      <select id="appt-staff" bind:value={staffId} required>
        {#each staff as s}
          <option value={s.id}>{s.full_name} ({s.role})</option>
        {/each}
      </select>
      <label for="appt-service">Servicio</label>
      <select id="appt-service" bind:value={serviceId} required>
        {#each services as s}
          <option value={s.id}>{s.name} ({money(s.base_price)})</option>
        {/each}
      </select>
      <label for="appt-start">Inicio</label>
      <input id="appt-start" type="datetime-local" bind:value={start} required />
      <button class="btn-solid" type="submit" style="margin-top:10px">Confirmar cita</button>
    </form>
    <div class="list">
      <h3>Programadas</h3>
      {#if !appointments.length}
        <p class="empty-state">No hay citas.</p>
      {:else}
        {#each appointments as a}
          <div class="row">
            <div>
              <strong>{a.notes || 'Cita'}</strong>
              <div class="muted">{timeHm(a.scheduled_start)} · {a.staff_name}</div>
            </div>
            <div class="acts">
              <span class="status-pill {apptClass(a.status)}">{statusLabel[a.status] ?? a.status}</span>
              {#if a.status === 'scheduled'}
                <button class="btn-outline" onclick={() => onStatus(a.id, 'confirmed')}>Confirmar</button>
              {/if}
              {#if a.status === 'scheduled' || a.status === 'confirmed'}
                <button class="btn-outline" onclick={() => onStatus(a.id, 'completed')}>Completar</button>
                <button class="btn-outline" onclick={() => onStatus(a.id, 'cancelled')}>Cancelar</button>
              {/if}
            </div>
          </div>
        {/each}
      {/if}
    </div>
  </div>
</div>

<style>
  h2 { font-size: 20px; font-weight: 800; }
  h3 { font-size: 16px; font-weight: 700; margin-bottom: 12px; }
  .split { display: grid; grid-template-columns: 360px 1fr; gap: 24px; }
  form { display: flex; flex-direction: column; gap: 6px; }
  form label { font-size: 12px; font-weight: 600; color: var(--text-secondary); margin-top: 8px; }
  .list { padding-left: 24px; border-left: 1px solid var(--divider-line); }
  .row { display: flex; justify-content: space-between; padding: 12px 0; border-bottom: 1px solid var(--divider-line); }
  .acts { display: flex; gap: 8px; align-items: center; }
</style>
