<script lang="ts">
  import type { Overview, RecentSale } from '../lib/types';
  import { money, payLabel, payClass, timeHm } from '../lib/format';

  let { overview, salesHistory, canVoid, onVoid, onPrintTicket }: {
    overview: Overview | null;
    salesHistory: RecentSale[];
    canVoid: boolean;
    onVoid: (id: string) => void;
    onPrintTicket: (id: string) => void;
  } = $props();
</script>

<div class="page">
  <div class="page-head">
    <div>
      <h2>Reportes</h2>
      <p class="muted">Agregados del tenant. Anular ticket es un evento nuevo, no se borra el original.</p>
    </div>
  </div>
  <div class="kpis">
    <div><span class="muted">Hoy</span><strong>{money(overview?.today_sales_total ?? 0)}</strong></div>
    <div><span class="muted">Mes</span><strong>{money(overview?.month_sales_total ?? 0)}</strong></div>
    <div><span class="muted">Tickets mes</span><strong>{overview?.month_sales_count ?? 0}</strong></div>
  </div>
  <table class="ui-table">
    <thead><tr><th>Ticket</th><th>Cliente</th><th>Ítem</th><th>Total</th><th>Pago</th><th>Estado</th><th>Hora</th><th>Acciones</th></tr></thead>
    <tbody>
      {#each salesHistory as s}
        <tr>
          <td>#{s.ticket_number || s.id.slice(-6)}</td>
          <td>{s.customer_name}</td>
          <td>{s.item_summary}</td>
          <td class="money">{money(s.total)}</td>
          <td><span class="status-pill {payClass(s.pay_method)}">{payLabel(s.pay_method)}</span></td>
          <td>{({ confirmed: 'Pagada', voided: 'Anulada', pending: 'Pendiente' } as Record<string, string>)[s.status] ?? s.status}</td>
          <td>{timeHm(s.created_at)}</td>
          <td style="display: flex; gap: 6px;">
            <button class="btn-outline" onclick={() => onPrintTicket(s.id)}>Ticket</button>
            {#if canVoid && s.status === 'confirmed'}
              <button class="btn-outline" onclick={() => onVoid(s.id)}>Anular</button>
            {/if}
          </td>
        </tr>
      {/each}
    </tbody>
  </table>
  {#if !salesHistory.length}<p class="empty-state">Sin ventas.</p>{/if}
</div>

<style>
  h2 { font-size: 20px; font-weight: 800; }
  .kpis { display: grid; grid-template-columns: repeat(3, 1fr); gap: 16px; padding-bottom: 16px; border-bottom: 1px solid var(--divider-line); }
  .kpis strong { display: block; font-size: 22px; font-weight: 800; }
</style>
