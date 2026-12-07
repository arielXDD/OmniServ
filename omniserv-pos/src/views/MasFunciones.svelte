<script lang="ts">
  import { onMount } from 'svelte';
  import { api } from '../lib/api';
  import { money } from '../lib/format';

  // "Más funciones" (D.23): las funciones de la membresía, con su precio, y las que se pueden
  // agregar pagando más; igual que la pantalla del teléfono (D.15). La API decide precios y
  // permisos (/tenant/membership): agregar crea una solicitud que se activa al pagarse; quitar
  // es inmediato. Tras cada cambio, `onChanged` renueva la sesión y recarga las secciones.
  let { plantilla = '', onChanged, notify }: {
    plantilla?: string;
    onChanged: () => Promise<void>;
    notify: (msg: string, type?: 'success' | 'error') => void;
  } = $props();

  type Feature = { id: string; name: string; description: string; monthly_cents: number; active: boolean; request_id?: string };
  type Membership = { modules: string[]; features: Feature[]; active_monthly_cents: number; tax_rate: number; can_manage: boolean; dev_payment: boolean; plan_monthly_cents?: number; plan_name?: string; plan_billing?: string };

  let m = $state<Membership | null>(null);
  let error = $state('');
  let busy = $state(false);
  let selected = $state<string[]>([]);
  /** Solicitudes recién creadas que esperan el pago (simulado en desarrollo). */
  let pagar = $state<Feature[] | null>(null);
  let quitar = $state<Feature | null>(null);

  const pesos = (cents: number) => money(cents / 100);
  const activas = $derived(m?.features.filter((f) => f.active) ?? []);
  const disponibles = $derived(m?.features.filter((f) => !f.active) ?? []);
  const selCents = $derived(disponibles.filter((f) => selected.includes(f.id)).reduce((s, f) => s + f.monthly_cents, 0));

  async function cargar() {
    try {
      m = await api<Membership>('/tenant/membership');
      error = '';
    } catch (err) {
      error = err instanceof Error ? err.message : 'No se pudo cargar tu membresía';
    }
  }
  onMount(cargar);

  async function run(fn: () => Promise<void>) {
    busy = true;
    try { await fn(); } catch (err) { notify(err instanceof Error ? err.message : 'No se pudo completar', 'error'); } finally { busy = false; }
  }

  function toggle(id: string) {
    selected = selected.includes(id) ? selected.filter((x) => x !== id) : [...selected, id];
  }

  async function agregar() {
    await run(async () => {
      for (const id of selected) await api('/tenant/membership/requests', 'POST', { module: id });
      await cargar();
      const pendientes = disponibles.filter((f) => selected.includes(f.id) && f.request_id);
      selected = [];
      if (!m?.dev_payment) {
        notify('Solicitud enviada. La función se activa al confirmarse el pago de tu membresía.');
        return;
      }
      pagar = pendientes;
    });
  }

  async function aprobar(lista: Feature[]) {
    await run(async () => {
      for (const f of lista) await api(`/tenant/membership/requests/${f.request_id}/dev-approve`, 'POST');
      pagar = null;
      await onChanged();
      await cargar();
      notify(lista.length === 1 ? `${lista[0].name} ya está activa.` : 'Funciones activadas.');
    });
  }

  async function cancelar(f: Feature) {
    await run(async () => {
      await api(`/tenant/membership/requests/${f.request_id}/cancel`, 'POST');
      await cargar();
    });
  }

  async function confirmarQuitar(f: Feature) {
    await run(async () => {
      await api(`/tenant/membership/modules/${f.id}/remove`, 'POST');
      quitar = null;
      await onChanged();
      await cargar();
      notify(`${f.name} se quitó de tu membresía.`);
    });
  }
</script>

<div class="page">
  {#if error}
    <p class="aviso">{error}</p>
  {:else if !m}
    <p class="muted">Cargando tu membresía…</p>
  {:else}
    <div class="resumen">
      {#if plantilla}<p class="muted chico">Tu plantilla: {plantilla}</p>{/if}
      {#if m.plan_monthly_cents}
        <!-- D.36: lo que se contrató en la web (escala, usuarios, sucursales y todos los servicios). -->
        <h3>Tu plan{m.plan_name ? ` ${m.plan_name}` : ''}: {pesos(m.plan_monthly_cents)}/mes + IVA</h3>
        <p class="muted chico">
          {m.plan_billing === 'annual' ? 'Pagas al año con 15 % de descuento. ' : ''}Incluye la escala (usuarios y sucursales) y todos
          los servicios que elegiste. De eso, las funciones de esta app suman {pesos(m.active_monthly_cents)}/mes.
        </p>
      {:else}
        <h3>Funciones de la app: {pesos(m.active_monthly_cents)}/mes</h3>
      {/if}
      <p class="muted chico">Precios sin IVA ({Math.round(m.tax_rate * 100)}%). Las secciones de la app se muestran según las funciones de tu membresía.</p>
      {#if !m.can_manage}<p class="aviso">Solo el dueño del negocio puede agregar o quitar funciones.</p>{/if}
    </div>

    <section>
      <p class="kicker">En tu membresía</p>
      {#each activas as f (f.id)}
        <div class="fila">
          <div><strong>{f.name}</strong><span class="muted">{pesos(f.monthly_cents)}/mes · {f.description}</span></div>
          {#if m.can_manage && activas.length > 1}
            <button type="button" class="btn-outline rojo" disabled={busy} onclick={() => (quitar = f)}>Quitar</button>
          {/if}
        </div>
      {/each}
    </section>

    <section>
      <p class="kicker">Agrega más funciones</p>
      {#if !disponibles.length}
        <p class="muted">Ya tienes todas las funciones de la app.</p>
      {/if}
      {#each disponibles as f (f.id)}
        {#if f.request_id}
          <div class="fila">
            <div><strong>{f.name}</strong><span class="muted">+{pesos(f.monthly_cents)}/mes · Pendiente de pago</span></div>
            {#if m.can_manage}
              <div class="acciones">
                {#if m.dev_payment}<button type="button" class="btn-solid" disabled={busy} onclick={() => (pagar = [f])}>Pagar</button>{/if}
                <button type="button" class="btn-outline" disabled={busy} onclick={() => cancelar(f)}>Cancelar solicitud</button>
              </div>
            {/if}
          </div>
        {:else}
          <label class="fila elegible" class:on={selected.includes(f.id)}>
            <div><strong>{f.name}</strong><span class="muted">+{pesos(f.monthly_cents)}/mes · {f.description}</span></div>
            <input type="checkbox" checked={selected.includes(f.id)} disabled={!m.can_manage || busy} onchange={() => toggle(f.id)} aria-label="Agregar {f.name}" />
          </label>
        {/if}
      {/each}
    </section>

    {#if selected.length}
      {@const base = m.plan_monthly_cents || m.active_monthly_cents}
      <div class="barra">
        <span>Tu {m.plan_monthly_cents ? 'plan' : 'membresía'} pasa de <b>{pesos(base)}</b> a <b>{pesos(base + selCents)}</b> al mes</span>
        <button type="button" class="btn-solid" disabled={busy} onclick={agregar}>Agregar a mi membresía (+{pesos(selCents)}/mes)</button>
      </div>
    {/if}
  {/if}
</div>

{#if pagar}
  <div class="modal-bg" role="presentation">
    <div class="modal" role="dialog" aria-modal="true" aria-labelledby="pago-t">
      <h3 id="pago-t">Pago simulado</h3>
      <p>Servidor de pruebas sin Mercado Pago: el cobro no es real.</p>
      <ul>{#each pagar as f (f.id)}<li>{f.name} +{pesos(f.monthly_cents)}/mes</li>{/each}</ul>
      <p><b>Se suma a tu membresía: +{pesos(pagar.reduce((s, f) => s + f.monthly_cents, 0))}/mes más IVA</b></p>
      <div class="modal-acts">
        <button type="button" class="btn-outline" onclick={() => { pagar = null; notify('Quedó pendiente de pago.'); }}>Dejar pendiente</button>
        <button type="button" class="btn-solid" disabled={busy} onclick={() => aprobar(pagar!)}>Aprobar pago</button>
      </div>
    </div>
  </div>
{/if}

{#if quitar}
  <div class="modal-bg" role="presentation">
    <div class="modal" role="dialog" aria-modal="true" aria-labelledby="quitar-t">
      <h3 id="quitar-t">Quitar {quitar.name}</h3>
      <p>Dejará de verse en la app y tu membresía baja {pesos(quitar.monthly_cents)} al mes. Los datos no se borran: si la vuelves a agregar, siguen ahí.</p>
      <div class="modal-acts">
        <button type="button" class="btn-outline" onclick={() => (quitar = null)}>Cancelar</button>
        <button type="button" class="btn-solid rojo-solid" disabled={busy} onclick={() => confirmarQuitar(quitar!)}>Quitar</button>
      </div>
    </div>
  </div>
{/if}

<style>
  .resumen h3 { margin: 2px 0; font-size: 1.3rem; }
  .chico { font-size: 0.85rem; margin: 0; }
  .muted { color: var(--text-muted); }
  .aviso { padding: 10px 12px; border-radius: var(--radius-sm); background: #fff4e5; color: #8a4b00; font-weight: 600; margin: 8px 0 0; }
  section { display: flex; flex-direction: column; max-width: 760px; }
  .kicker { font-size: 0.75rem; font-weight: 700; letter-spacing: 0.06em; text-transform: uppercase; color: var(--text-muted); margin: 0 0 6px; }
  .fila { display: flex; align-items: center; justify-content: space-between; gap: 16px; padding: 12px 0; border-bottom: 1px solid var(--divider-line); }
  .fila > div:first-child { display: flex; flex-direction: column; gap: 2px; }
  .fila span { font-size: 0.88rem; }
  .elegible { cursor: pointer; }
  .elegible input { width: 20px; height: 20px; flex: none; }
  .elegible.on strong { color: var(--primary); }
  .acciones { display: flex; gap: 8px; flex: none; }
  .rojo { color: #c0392b; border-color: #e3b4ae; }
  .rojo-solid { background: #c0392b; border-color: #c0392b; }
  .barra { position: sticky; bottom: 0; display: flex; align-items: center; justify-content: space-between; gap: 16px; flex-wrap: wrap; max-width: 760px; padding: 14px 16px; background: #fff; border: 1px solid var(--divider-line); border-radius: var(--radius-sm); box-shadow: var(--shadow-sm); }
  /* Mismo diálogo que el de App.svelte (sus estilos son locales a ese componente). */
  .modal-bg { position: fixed; inset: 0; background: rgba(15, 23, 42, 0.45); display: flex; align-items: center; justify-content: center; z-index: 40; }
  .modal { width: min(420px, 92vw); background: #fff; padding: 24px; border: 2px solid #0f172a; display: flex; flex-direction: column; gap: 8px; }
  .modal h3 { font-size: 18px; font-weight: 800; margin: 0; }
  .modal p { font-size: 13px; color: var(--text-secondary); margin: 0 0 8px; }
  .modal ul { margin: 0; padding-left: 20px; font-size: 13px; }
  .modal-acts { display: flex; justify-content: flex-end; gap: 8px; margin-top: 12px; }
</style>
