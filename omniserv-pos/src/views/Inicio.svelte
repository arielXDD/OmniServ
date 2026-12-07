<script lang="ts">
  import type { Overview, Appointment, Shift, Tab } from '../lib/types';
  import { money, timeHm, payLabel, payClass, apptClass } from '../lib/format';
  import BotonInstalar from '../lib/BotonInstalar.svelte';

  // conAgenda: el plan incluye agenda (D.36: sin ella no se muestran citas en "Hoy").
  let { overview, appointments, shift, conAgenda = true, onGoto, onOpenShift }: {
    overview: Overview | null;
    appointments: Appointment[];
    shift: Shift | null;
    conAgenda?: boolean;
    onGoto: (t: Tab) => void;
    onOpenShift: () => void;
  } = $props();

  const r = $derived(overview);
  const todayTotal = $derived(r?.today_sales_total ?? 0);
  const todayCount = $derived(r?.today_sales_count ?? 0);
  const todayAppts = $derived(
    appointments
      .filter((a) => new Date(a.scheduled_start).toDateString() === new Date().toDateString())
      .sort((a, b) => a.scheduled_start.localeCompare(b.scheduled_start)),
  );
  const nextAppt = $derived(todayAppts.find((a) => a.status !== 'cancelled' && a.status !== 'completed' && a.status !== 'no_show'));
  const alerts = $derived.by(() => {
    const list: { kind: 'warn' | 'bad'; text: string; go?: Tab }[] = [];
    if (!shift) list.push({ kind: 'bad', text: 'No hay turno de caja. No se puede cobrar.', go: 'pos' });
    const low = r?.low_stock_count ?? 0;
    if (low > 0) list.push({ kind: 'warn', text: `${low} ítem${low === 1 ? '' : 's'} en stock mínimo o por debajo.`, go: 'inventario' });
    const voids = (r?.recent_sales ?? []).filter((s) => s.status === 'voided').length;
    if (voids > 0) list.push({ kind: 'warn', text: `${voids} anulación${voids === 1 ? '' : 'es'} en tickets recientes.` });
    return list;
  });
</script>

<div class="page ops">
  <!-- Home de la PWA (PWA.1, C6): instalar la app desde la pantalla de inicio del negocio. -->
  <div class="instalar-home"><BotonInstalar compacto /></div>
  <section class="gate" class:ok={!!shift} class:blocked={!shift}>
    <div>
      <p class="kicker">{shift ? 'Listo para cobrar' : 'Caja cerrada'}</p>
      <h2>{shift ? 'Turno abierto' : 'No se puede cobrar todavía'}</h2>
      <p class="sub">
        {#if shift}
          Fondo {money(shift.opening_amount)} · efectivo esperado {money(r?.shift.expected_amount ?? shift.opening_amount)}
        {:else}
          Abre turno con el fondo del día. El servidor valida cada venta.
        {/if}
      </p>
    </div>
    <div class="gate-acts">
      {#if shift}
        <button class="btn-solid lg" onclick={() => onGoto('pos')}>Ir a cobrar</button>
      {:else}
        <button class="btn-solid lg" onclick={onOpenShift}>Abrir turno</button>
        <button class="btn-outline lg" onclick={() => onGoto('pos')}>Ver POS</button>
      {/if}
    </div>
  </section>

  {#if alerts.length}
    <section class="alerts">
      {#each alerts as a}
        <button class="alert" class:bad={a.kind === 'bad'} class:warn={a.kind === 'warn'} onclick={() => a.go && onGoto(a.go)}>
          {a.text}
        </button>
      {/each}
    </section>
  {/if}

  <section class="today">
    <div class="stat">
      <span class="lbl">Hoy cobrado</span>
      <strong>{money(todayTotal)}</strong>
      <span class="hint">{todayCount} ticket{todayCount === 1 ? '' : 's'}</span>
    </div>
    {#if conAgenda}
    <div class="stat">
      <span class="lbl">Siguiente cita</span>
      {#if nextAppt}
        <strong>{timeHm(nextAppt.scheduled_start)}</strong>
        <span class="hint">{nextAppt.notes || 'Cita'} · {nextAppt.staff_name}</span>
      {:else}
        <strong>—</strong>
        <span class="hint">Nada pendiente hoy</span>
      {/if}
    </div>
    {:else}
    <div class="stat">
      <span class="lbl">Ventas del turno</span>
      <strong>{r?.shift.open ? (r?.today_sales_count ?? 0) : '—'}</strong>
      <span class="hint">{r?.shift.open ? 'tickets de hoy' : 'abre turno para cobrar'}</span>
    </div>
    {/if}
    <div class="stat">
      <span class="lbl">Caja (efectivo)</span>
      {#if r?.shift.open}
        <strong>{money(r.shift.expected_amount)}</strong>
        <span class="hint">fondo + efectivo del turno</span>
      {:else}
        <strong>—</strong>
        <span class="hint">sin turno</span>
      {/if}
    </div>
  </section>

  <section class="split" class:sola={!conAgenda}>
    {#if conAgenda}
    <div>
      <div class="row-head">
        <h3>Agenda de hoy</h3>
        <button class="btn-outline" onclick={() => onGoto('citas')}>Abrir agenda</button>
      </div>
      {#if !todayAppts.length}
        <div class="empty">
          <p>No hay citas para hoy.</p>
          <button class="btn-solid" onclick={() => onGoto('citas')}>Agendar</button>
        </div>
      {:else}
        {#each todayAppts as a}
          <div class="row">
            <time>{timeHm(a.scheduled_start)}</time>
            <div class="grow">
              <strong>{a.notes || 'Cita'}</strong>
              <span class="muted">{a.staff_name}</span>
            </div>
            <span class="status-pill {apptClass(a.status)}">{a.status}</span>
          </div>
        {/each}
      {/if}
    </div>
    {/if}
    <div>
      <div class="row-head">
        <h3>Últimos tickets</h3>
        <button class="btn-outline" onclick={() => onGoto('reportes')}>Historial</button>
      </div>
      {#if !(r?.recent_sales?.length)}
        <div class="empty">
          <p>Aún no hay ventas hoy.</p>
          <button class="btn-solid" onclick={() => onGoto('pos')} disabled={!shift}>Cobrar ahora</button>
        </div>
      {:else}
        {#each r.recent_sales.slice(0, 8) as s}
          <div class="row">
            <span class="money tix">#{s.ticket_number || s.id.slice(-4)}</span>
            <div class="grow">
              <strong>{s.item_summary}</strong>
              <span class="muted">{s.customer_name} · {timeHm(s.created_at)}</span>
            </div>
            <span class="status-pill {payClass(s.pay_method)}">{payLabel(s.pay_method)}</span>
            <span class="money">{money(s.total)}</span>
          </div>
        {/each}
      {/if}
    </div>
  </section>

  {#if r?.low_stock_items?.length}
    <section>
      <div class="row-head">
        <h3>Qué está mal · stock</h3>
        <button class="btn-outline" onclick={() => onGoto('inventario')}>Inventario</button>
      </div>
      <div class="chips">
        {#each r.low_stock_items as i}
          <span class="chip">{i.name} <b>{i.quantity}/{i.min_stock}</b></span>
        {/each}
      </div>
    </section>
  {/if}
</div>

<style>
  .instalar-home { display: flex; justify-content: flex-end; }
  .instalar-home:empty { display: none; }
  .ops { gap: 22px; }
  .gate {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 20px;
    padding: 18px 0 22px;
    border-bottom: 1px solid var(--divider-line);
  }
  .gate.blocked h2 { color: #9f1239; }
  .gate.ok h2 { color: var(--text-main); }
  .kicker {
    font-size: 11px;
    font-weight: 800;
    letter-spacing: 0.12em;
    text-transform: uppercase;
    color: var(--text-muted);
    margin-bottom: 4px;
  }
  h2 { font-size: 26px; font-weight: 800; letter-spacing: -0.4px; }
  .sub { margin-top: 6px; font-size: 13px; color: var(--text-secondary); }
  .gate-acts { display: flex; gap: 8px; flex-shrink: 0; }
  :global(.btn-solid.lg), :global(.btn-outline.lg) { padding: 12px 18px; font-size: 14px; }
  .alerts { display: flex; flex-direction: column; gap: 6px; }
  .alert {
    text-align: left;
    width: 100%;
    padding: 10px 12px;
    font-size: 13px;
    font-weight: 600;
    border-radius: 2px;
  }
  .alert.warn { background: #fffbeb; color: #92400e; border: 1px solid #fde68a; }
  .alert.bad { background: #fff1f2; color: #9f1239; border: 1px solid #fecdd3; }
  .today {
    display: grid;
    grid-template-columns: 1fr 1fr 1fr;
    border-bottom: 1px solid var(--divider-line);
    padding-bottom: 18px;
  }
  .stat { padding: 0 20px; border-right: 1px solid var(--divider-line); }
  .stat:first-child { padding-left: 0; }
  .stat:last-child { border-right: none; padding-right: 0; }
  .lbl { display: block; font-size: 11px; font-weight: 700; letter-spacing: 0.08em; text-transform: uppercase; color: var(--text-muted); margin-bottom: 6px; }
  .stat strong { display: block; font-size: 22px; font-weight: 800; font-family: var(--font-mono); }
  .hint { display: block; margin-top: 4px; font-size: 12px; color: var(--text-secondary); }
  .split { display: grid; grid-template-columns: 1fr 1.2fr; gap: 0; }
  .split.sola { grid-template-columns: 1fr; }
  .split > div { padding-right: 28px; }
  .split > div + div { padding-left: 28px; padding-right: 0; border-left: 1px solid var(--divider-line); }
  h3 { font-size: 14px; font-weight: 800; }
  .row-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px; }
  .row {
    display: flex;
    align-items: center;
    gap: 12px;
    padding: 10px 0;
    border-bottom: 1px solid var(--divider-line);
    font-size: 13px;
  }
  time, .tix { font-family: var(--font-mono); font-size: 12px; color: var(--text-muted); width: 52px; flex-shrink: 0; }
  .grow { flex: 1; display: flex; flex-direction: column; gap: 1px; min-width: 0; }
  .empty { padding: 20px 0; }
  .empty p { color: var(--text-muted); font-size: 13px; margin-bottom: 10px; }
  .chips { display: flex; flex-wrap: wrap; gap: 8px; }
  .chip {
    font-size: 12px;
    padding: 6px 10px;
    background: #fff1f2;
    color: #9f1239;
    border: 1px solid #fecdd3;
    border-radius: 2px;
  }
  .chip b { font-family: var(--font-mono); }
  @media (max-width: 900px) {
    .today, .split { grid-template-columns: 1fr; }
    .stat, .split > div, .split > div + div { border: none; padding: 12px 0; }
    .gate { flex-direction: column; align-items: flex-start; }
  }
</style>
