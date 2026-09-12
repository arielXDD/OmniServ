<script lang="ts">
  import type { Customer } from '../lib/types';
  import { money, timeHm } from '../lib/format';

  type Hist = {
    sales: { id: string; total: number; status: string; created_at: string }[];
    appointments: { id: string; scheduled_start: string; status: string; notes: string }[];
  };

  let { customers, onCreate, onUpdate, onHistory }: {
    customers: Customer[];
    onCreate: (p: { full_name: string; phone: string; email: string; notes: string }) => void;
    onUpdate: (id: string, p: { full_name: string; phone: string; email: string; notes: string }) => void;
    onHistory: (id: string) => Promise<Hist>;
  } = $props();

  let editing = $state<string | null>(null);
  let full_name = $state('');
  let phone = $state('');
  let email = $state('');
  let notes = $state('');
  let hist = $state<Hist | null>(null);
  let histFor = $state<string | null>(null);

  function fill(c: Customer) {
    editing = c.id;
    full_name = c.full_name;
    phone = c.phone;
    email = c.email;
    notes = c.notes;
  }

  function reset() {
    editing = null;
    full_name = ''; phone = ''; email = ''; notes = '';
  }

  function submit(e: Event) {
    e.preventDefault();
    const payload = { full_name, phone, email, notes };
    if (editing) onUpdate(editing, payload);
    else onCreate(payload);
    reset();
  }

  async function showHist(c: Customer) {
    histFor = c.full_name;
    hist = await onHistory(c.id);
  }
</script>

<div class="page">
  <div class="page-head">
    <div>
      <h2>Clientes</h2>
      <p class="muted">Ficha + historial. Sin DNI si el giro no lo pide.</p>
    </div>
  </div>
  <div class="split">
    <form onsubmit={submit}>
      <h3>{editing ? 'Editar ficha' : 'Nueva ficha'}</h3>
      <input bind:value={full_name} required placeholder="Nombre completo" />
      <input bind:value={phone} placeholder="Teléfono" />
      <input type="email" bind:value={email} placeholder="Correo" />
      <textarea bind:value={notes} placeholder="Notas" rows="3"></textarea>
      <button class="btn-solid" type="submit">{editing ? 'Guardar cambios' : 'Crear'}</button>
      {#if editing}
        <button class="btn-outline" type="button" onclick={reset}>Cancelar</button>
      {/if}
    </form>
    <div>
      {#if !customers.length}
        <p class="empty-state">Sin clientes. El POS puede vender a mostrador.</p>
      {:else}
        <table class="ui-table">
          <thead><tr><th>Nombre</th><th>Teléfono</th><th>Correo</th><th></th></tr></thead>
          <tbody>
            {#each customers as c}
              <tr>
                <td>{c.full_name}</td>
                <td>{c.phone || '—'}</td>
                <td>{c.email || '—'}</td>
                <td>
                  <button class="btn-outline" onclick={() => fill(c)}>Editar</button>
                  <button class="btn-outline" onclick={() => showHist(c)}>Historial</button>
                </td>
              </tr>
            {/each}
          </tbody>
        </table>
      {/if}

      {#if hist && histFor}
        <h3>Historial · {histFor}</h3>
        <p class="muted">Ventas</p>
        {#each hist.sales as s}
          <div class="hrow"><span>{timeHm(s.created_at)}</span><span>{s.status}</span><span class="money">{money(s.total)}</span></div>
        {/each}
        {#if !hist.sales.length}<p class="empty-state">Sin ventas ligadas.</p>{/if}
        <p class="muted">Citas</p>
        {#each hist.appointments as a}
          <div class="hrow"><span>{timeHm(a.scheduled_start)}</span><span>{a.status}</span><span>{a.notes || '—'}</span></div>
        {/each}
        {#if !hist.appointments.length}<p class="empty-state">Sin citas ligadas.</p>{/if}
      {/if}
    </div>
  </div>
</div>

<style>
  h2 { font-size: 20px; font-weight: 800; }
  h3 { font-size: 16px; font-weight: 700; margin: 16px 0 10px; }
  .split { display: grid; grid-template-columns: 320px 1fr; gap: 32px; }
  form { display: flex; flex-direction: column; gap: 10px; }
  .hrow { display: flex; gap: 16px; padding: 8px 0; border-bottom: 1px solid var(--divider-line); font-size: 13px; }
</style>
