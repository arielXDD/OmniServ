<script lang="ts">
  import { ShieldCheck, LogOut, Search, ArrowLeft, Save } from 'lucide-svelte';
  import { api, platformLogin, loginMFASetup, loginMFAActivate, logout, ApiError } from '../lib/api';
  import type { MFASetup } from '../lib/types';
  import { money } from '../lib/format';
  import {
    SCALE_TIERS, offerings, verticals, toggleService, buildQuote, scaleTierById, selectionForVertical,
    type Billing,
  } from '../lib/offerings';

  type PlanContents = {
    billing: Billing;
    scale_tier: string;
    users: number;
    branches: number;
    service_ids: string[];
    vertical_id: string;
  };
  type Subscription = {
    id: string;
    name: string;
    slug: string;
    status: string;
    plan: string;
    modules: string[];
    created_at: string;
    owner_name: string;
    owner_email: string;
    contents: PlanContents | null;
    period_cents: number | null;
    active_users: number;
    active_devices: number;
    paid_orders: number;
    last_paid_at: string | null;
    last_amount_cents: number | null;
  };
  type TenantUser = { id: string; full_name: string; email: string; role: string; status: string; last_login_at: string | null };
  type Order = {
    id: string; status: string; billing: string; scale_tier: string; users: number; branches: number;
    service_ids: string[]; amount_cents: number; currency: string; created_at: string; paid_at: string | null;
  };
  type Detail = Omit<Subscription, 'owner_name' | 'owner_email' | 'active_users' | 'paid_orders' | 'last_paid_at' | 'last_amount_cents'> & {
    users: TenantUser[];
    orders: Order[];
  };

  const STATUS_LABEL: Record<string, string> = { active: 'Activo', suspended: 'Suspendido', cancelled: 'Cancelado' };
  const MODULE_LABEL: Record<string, string> = { pos: 'Caja', agenda: 'Agenda', crm: 'Clientes', inventory: 'Inventario' };
  const cents = (c: number | null | undefined) => (c == null ? '—' : money(c / 100));
  const date = (iso: string | null) => (iso ? new Date(iso).toLocaleDateString('es-MX', { dateStyle: 'medium' }) : '—');

  let signedIn = $state(false);
  let email = $state('');
  let password = $state('');
  let code = $state('');
  let step = $state<'login' | 'code' | 'setup'>('login');
  let mfaToken = $state('');
  let mfaSetup = $state<MFASetup | null>(null);
  let error = $state('');
  let busy = $state(false);

  let list = $state<Subscription[]>([]);
  let query = $state('');
  let statusFilter = $state('');
  let detail = $state<Detail | null>(null);
  let draft = $state<PlanContents | null>(null);
  let notice = $state('');

  const filtered = $derived(
    list.filter((s) => {
      if (statusFilter && s.status !== statusFilter) return false;
      const q = query.trim().toLowerCase();
      return !q || [s.name, s.slug, s.owner_name, s.owner_email].some((v) => v.toLowerCase().includes(q));
    }),
  );
  const totals = $derived({
    active: list.filter((s) => s.status === 'active').length,
    monthly: list
      .filter((s) => s.status === 'active' && s.contents)
      .reduce((sum, s) => sum + buildQuote(s.contents!.service_ids, s.contents!.vertical_id || null, 'monthly',
        s.contents!.scale_tier, s.contents!.users, s.contents!.branches).monthlyTotalCents, 0),
  });
  const preview = $derived(
    draft ? buildQuote(draft.service_ids, draft.vertical_id || null, draft.billing, draft.scale_tier, draft.users, draft.branches) : null,
  );
  const dirty = $derived(!!draft && !!detail && JSON.stringify(draft) !== JSON.stringify(detail.contents));

  function fail(err: unknown) {
    if (err instanceof ApiError && err.status === 401) {
      // El token del superadmin no se renueva: al vencer se vuelve a entrar.
      signedIn = false;
      detail = null;
      error = 'La sesión venció. Vuelve a entrar.';
      return;
    }
    error = err instanceof Error ? err.message : 'Error inesperado';
  }

  async function loadList() {
    try {
      list = await api<Subscription[]>('/platform/subscriptions');
    } catch (err) {
      fail(err);
    }
  }

  async function onLogin(e: Event) {
    e.preventDefault();
    error = '';
    busy = true;
    try {
      if (step === 'setup') {
        await loginMFAActivate(mfaToken, code.trim());
      } else {
        const data = await platformLogin(email, password, step === 'code' ? code.trim() : '');
        if (data.mfa_required) {
          step = 'code';
          return;
        }
        if (data.mfa_setup_required && data.mfa_token) {
          mfaToken = data.mfa_token;
          mfaSetup = await loginMFASetup(mfaToken);
          step = 'setup';
          return;
        }
      }
      signedIn = true;
      password = '';
      code = '';
      step = 'login';
      await loadList();
    } catch (err) {
      code = '';
      error = err instanceof Error ? err.message : 'Credenciales inválidas';
    } finally {
      busy = false;
    }
  }

  async function onLogout() {
    await logout().catch(() => {});
    signedIn = false;
    list = [];
    detail = null;
  }

  function emptyPlan(): PlanContents {
    return { billing: 'monthly', scale_tier: 'emprendedor', users: 1, branches: 1, service_ids: ['caja'], vertical_id: '' };
  }

  function setDetail(d: Detail) {
    detail = d;
    draft = d.contents ? { ...d.contents, service_ids: [...d.contents.service_ids] } : emptyPlan();
  }

  async function openDetail(id: string) {
    error = '';
    notice = '';
    try {
      setDetail(await api<Detail>(`/platform/subscriptions/${id}`));
    } catch (err) {
      fail(err);
    }
  }

  async function save(body: { plan?: PlanContents; status?: string }, msg: string) {
    if (!detail) return;
    error = '';
    notice = '';
    busy = true;
    try {
      setDetail(await api<Detail>(`/platform/subscriptions/${detail.id}`, 'PATCH', body));
      notice = msg;
      await loadList();
    } catch (err) {
      fail(err);
    } finally {
      busy = false;
    }
  }

  function changeStatus(status: string) {
    if (!detail || status === detail.status) return;
    const warn = status === 'active' ? '' : ' Se cerrarán todas sus sesiones.';
    if (!confirm(`¿Cambiar "${detail.name}" a ${STATUS_LABEL[status]}?${warn}`)) return;
    save({ status }, `Estado cambiado a ${STATUS_LABEL[status]}.`);
  }

  function applyVertical(id: string) {
    if (!draft) return;
    draft.vertical_id = id;
    if (id) draft.service_ids = selectionForVertical(id);
  }

  function applyTier(id: string) {
    if (!draft) return;
    const tier = scaleTierById(id);
    draft.scale_tier = tier.id;
    draft.users = Math.max(draft.users, tier.users);
    draft.branches = Math.max(draft.branches, tier.branches);
  }
</script>

{#if !signedIn}
  <div class="login-wrap">
    <form class="login-card" onsubmit={onLogin}>
      <div class="brand"><ShieldCheck size={22} /> <h1>Plataforma OmniServ</h1></div>
      <p class="muted">Acceso solo para administradores de la plataforma.</p>
      {#if step === 'login'}
        <label for="pa-email">Correo</label>
        <input id="pa-email" type="email" bind:value={email} autocomplete="username" required />
        <label for="pa-pass">Contraseña</label>
        <input id="pa-pass" type="password" bind:value={password} autocomplete="current-password" required />
      {:else}
        {#if step === 'setup' && mfaSetup}
          <p class="muted">Tu cuenta requiere verificación en dos pasos. Agrega esta clave en tu app de autenticación:</p>
          <code class="secret">{mfaSetup.secret}</code>
        {/if}
        <label for="pa-code">Código de 6 dígitos</label>
        <input id="pa-code" bind:value={code} inputmode="numeric" autocomplete="one-time-code" pattern={'[0-9]{6}'} maxlength="6" required />
      {/if}
      {#if error}<p class="error" role="alert">{error}</p>{/if}
      <button class="btn-solid" type="submit" disabled={busy}>{step === 'login' ? 'Entrar' : 'Verificar'}</button>
      {#if step !== 'login'}
        <button type="button" class="btn-outline" onclick={() => { step = 'login'; code = ''; }}>Volver</button>
      {/if}
    </form>
  </div>
{:else}
  <div class="page plat">
    <header class="page-head">
      <div class="brand"><ShieldCheck size={20} /> <h1>Plataforma<span class="h1-sub"> · Planes contratados</span></h1></div>
      <button class="btn-outline" onclick={onLogout}><LogOut size={15} /> Salir</button>
    </header>

    {#if error}<p class="error" role="alert">{error}</p>{/if}
    {#if notice}<p class="ok" role="status">{notice}</p>{/if}

    {#if !detail}
      <section class="kpis">
        <div><span class="muted">Negocios</span><strong>{list.length}</strong></div>
        <div><span class="muted">Activos</span><strong>{totals.active}</strong></div>
        <div class="kpi-wide"><span class="muted">Ingreso mensual estimado (activos, IVA incl.)</span><strong>{cents(totals.monthly)}</strong></div>
      </section>

      <div class="filters">
        <label class="search"><Search size={15} /><input placeholder="Buscar negocio, dueño o correo" bind:value={query} aria-label="Buscar" /></label>
        <select bind:value={statusFilter} aria-label="Filtrar por estado">
          <option value="">Todos los estados</option>
          {#each Object.entries(STATUS_LABEL) as [id, label] (id)}<option value={id}>{label}</option>{/each}
        </select>
      </div>

      <table class="ui-table stack">
        <thead>
          <tr><th>Negocio</th><th>Dueño</th><th>Plan</th><th>Servicios</th><th>Usuarios</th><th>Disp.</th><th>Cobro por periodo</th><th>Último pago</th><th>Estado</th></tr>
        </thead>
        <tbody>
          {#each filtered as s (s.id)}
            <tr class="row" onclick={() => openDetail(s.id)}>
              <td class="lead"><span class="lead-row"><button class="link" onclick={(e) => { e.stopPropagation(); openDetail(s.id); }}>{s.name}</button><span class="status-pill st-{s.status} only-stack">{STATUS_LABEL[s.status] ?? s.status}</span></span><div class="muted small">{s.slug}</div></td>
              <td data-label="Dueño"><span>{s.owner_name || '—'}<div class="muted small">{s.owner_email}</div></span></td>
              <td data-label="Plan"><span>{s.contents ? scaleTierById(s.contents.scale_tier).name : 'Sin compra'}<div class="muted small">{s.contents?.billing === 'annual' ? 'Anual' : s.contents ? 'Mensual' : s.plan}</div></span></td>
              <td data-label="Servicios">{s.contents?.service_ids.length ?? 0}</td>
              <td data-label="Usuarios activos / contratados">{s.active_users}{s.contents ? ` / ${s.contents.users}` : ''}</td>
              <td data-label="Dispositivos">{s.active_devices}</td>
              <td class="money" data-label="Cobro por periodo">{cents(s.period_cents)}</td>
              <td data-label="Último pago"><span>{date(s.last_paid_at)}<div class="muted small">{cents(s.last_amount_cents)}</div></span></td>
              <td class="hide-stack"><span class="status-pill st-{s.status}">{STATUS_LABEL[s.status] ?? s.status}</span></td>
            </tr>
          {:else}
            <tr><td colspan="9" class="empty-state lead">No hay negocios que coincidan.</td></tr>
          {/each}
        </tbody>
      </table>
    {:else}
      <button class="btn-outline back" onclick={() => { detail = null; notice = ''; }}><ArrowLeft size={15} /> Todos los negocios</button>

      <section class="card">
        <div class="card-head">
          <div>
            <h2>{detail.name}</h2>
            <p class="muted small">{detail.slug} · alta {date(detail.created_at)} · {detail.active_devices} dispositivos activos</p>
            <p class="small">Módulos de la app: {detail.modules.map((m) => MODULE_LABEL[m] ?? m).join(', ') || '—'}</p>
          </div>
          <label class="inline">Estado
            <select value={detail.status} onchange={(e) => changeStatus((e.currentTarget as HTMLSelectElement).value)} disabled={busy}>
              {#each Object.entries(STATUS_LABEL) as [id, label] (id)}<option value={id}>{label}</option>{/each}
            </select>
          </label>
        </div>
      </section>

      {#if draft && preview}
        <section class="card">
          <h3>Plan contratado</h3>
          {#if !detail.contents}<p class="muted small">Este negocio no tiene compra registrada; al guardar se le asigna este plan.</p>{/if}
          <div class="grid">
            <label>Periodo
              <select bind:value={draft.billing}><option value="monthly">Mensual</option><option value="annual">Anual</option></select>
            </label>
            <label>Nivel
              <select value={draft.scale_tier} onchange={(e) => applyTier((e.currentTarget as HTMLSelectElement).value)}>
                {#each SCALE_TIERS as t (t.id)}<option value={t.id}>{t.name}</option>{/each}
              </select>
            </label>
            <label>Usuarios <input type="number" min="1" max="200" bind:value={draft.users} /></label>
            <label>Sucursales <input type="number" min="1" max="50" bind:value={draft.branches} /></label>
            <label>Giro (paquete)
              <select value={draft.vertical_id} onchange={(e) => applyVertical((e.currentTarget as HTMLSelectElement).value)}>
                <option value="">Personalizado</option>
                {#each verticals as v (v.id)}<option value={v.id}>{v.name}</option>{/each}
              </select>
            </label>
          </div>

          <h4>Servicios <span class="muted small">(al agregar uno se agregan sus requisitos; al quitarlo, lo que depende de él)</span></h4>
          <div class="services">
            {#each offerings as o (o.id)}
              <label class="svc" class:on={draft.service_ids.includes(o.id)}>
                <input type="checkbox" checked={draft.service_ids.includes(o.id)}
                  onchange={() => { if (draft) draft.service_ids = toggleService(draft.service_ids, o.id); }} />
                <span>{o.name}</span><span class="muted small">{money(o.monthlyCents / 100)}</span>
              </label>
            {/each}
          </div>

          <div class="summary">
            <div>
              <span class="muted small">Actual</span>
              <strong>{cents(detail.period_cents)}</strong>
            </div>
            <div>
              <span class="muted small">Con los cambios ({draft.billing === 'annual' ? 'anual' : 'mensual'}, IVA incl.)</span>
              <strong>{money(preview.dueCents / 100)}</strong>
            </div>
            <button class="btn-solid" disabled={!dirty || busy || draft.service_ids.length === 0 && preview.dueCents === 0}
              onclick={() => draft && save({ plan: draft }, 'Plan actualizado.')}>
              <Save size={15} /> Guardar plan
            </button>
            {#if dirty}<button class="btn-outline" onclick={() => detail && setDetail(detail)}>Descartar</button>{/if}
          </div>
          <p class="muted small">Cambiar el plan aquí no genera un cobro: solo ajusta lo que el negocio tiene habilitado.</p>
        </section>
      {/if}

      <section class="card">
        <h3>Usuarios ({detail.users.length})</h3>
        <table class="ui-table stack">
          <thead><tr><th>Nombre</th><th>Correo</th><th>Rol</th><th>Estado</th><th>Último acceso</th></tr></thead>
          <tbody>
            {#each detail.users as u (u.id)}
              <tr><td class="lead stack-only-cell"><strong>{u.full_name}</strong><div class="muted small">{u.email}</div></td><td class="hide-stack">{u.full_name}</td><td class="hide-stack">{u.email}</td><td data-label="Rol">{u.role}</td><td data-label="Estado">{u.status}</td><td data-label="Último acceso">{date(u.last_login_at)}</td></tr>
            {:else}
              <tr><td colspan="5" class="empty-state lead">Sin usuarios.</td></tr>
            {/each}
          </tbody>
        </table>
      </section>

      <section class="card">
        <h3>Compras ({detail.orders.length})</h3>
        <table class="ui-table stack">
          <thead><tr><th>Fecha</th><th>Pagado</th><th>Nivel</th><th>Periodo</th><th>Servicios</th><th>Monto</th><th>Estado</th></tr></thead>
          <tbody>
            {#each detail.orders as o (o.id)}
              <tr>
                <td data-label="Fecha">{date(o.created_at)}</td><td data-label="Pagado">{date(o.paid_at)}</td><td data-label="Nivel">{scaleTierById(o.scale_tier).name}</td>
                <td data-label="Periodo">{o.billing === 'annual' ? 'Anual' : 'Mensual'}</td><td data-label="Servicios">{o.service_ids.length}</td>
                <td class="money" data-label="Monto">{cents(o.amount_cents)}</td><td data-label="Estado">{o.status}</td>
              </tr>
            {:else}
              <tr><td colspan="7" class="empty-state lead">Sin compras registradas (negocio creado a mano o de demo).</td></tr>
            {/each}
          </tbody>
        </table>
      </section>
    {/if}
  </div>
{/if}

<style>
  .login-wrap { min-height: 100vh; display: grid; place-items: center; padding: 16px; }
  .login-card { width: min(380px, 100%); display: flex; flex-direction: column; gap: 8px; background: #fff; border: 1px solid var(--divider-line); border-radius: var(--radius-sm); padding: 24px; }
  .login-card input { padding: 9px 10px; border: 1px solid var(--divider-line); border-radius: var(--radius-sm); }
  .brand { display: flex; align-items: center; gap: 8px; }
  .brand h1 { font-size: 1.15rem; }
  .secret { font-family: var(--font-mono); word-break: break-all; background: var(--bg-hover); padding: 8px; }
  .error { color: var(--accent-rose); }
  .ok { color: var(--accent-emerald); }
  .plat { max-width: 1200px; margin: 0 auto; padding: 20px; display: flex; flex-direction: column; gap: 14px; }
  .kpis { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 10px; }
  .kpis div, .card { background: #fff; border: 1px solid var(--divider-line); border-radius: var(--radius-sm); padding: 14px; display: flex; flex-direction: column; gap: 6px; }
  .kpis strong { font-size: 1.4rem; }
  .filters { display: flex; gap: 8px; flex-wrap: wrap; }
  .search { display: flex; align-items: center; gap: 6px; flex: 1; min-width: 220px; border: 1px solid var(--divider-line); border-radius: var(--radius-sm); padding: 0 10px; background: #fff; }
  .search input { border: 0; outline: 0; padding: 9px 0; flex: 1; background: transparent; }
  select, .grid input { padding: 8px; border: 1px solid var(--divider-line); border-radius: var(--radius-sm); background: #fff; }
  .row { cursor: pointer; }
  .row:hover { background: var(--bg-hover); }
  .link { background: none; border: 0; padding: 0; font: inherit; font-weight: 600; color: var(--accent-blue); cursor: pointer; text-align: left; }
  .small { font-size: 0.8rem; }
  .back { align-self: flex-start; display: inline-flex; gap: 6px; align-items: center; }
  .card-head { display: flex; justify-content: space-between; gap: 12px; flex-wrap: wrap; }
  .inline { display: flex; flex-direction: column; gap: 4px; font-size: 0.85rem; }
  .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap: 10px; }
  .grid label { display: flex; flex-direction: column; gap: 4px; font-size: 0.85rem; }
  .services { display: grid; grid-template-columns: repeat(auto-fill, minmax(220px, 1fr)); gap: 6px; }
  .svc { display: grid; grid-template-columns: auto 1fr auto; gap: 8px; align-items: center; padding: 8px; border: 1px solid var(--divider-line); border-radius: var(--radius-sm); cursor: pointer; }
  .svc.on { border-color: var(--primary); background: var(--bg-hover); }
  .summary { display: flex; gap: 18px; align-items: flex-end; flex-wrap: wrap; border-top: 1px solid var(--divider-line); padding-top: 12px; }
  .summary div { display: flex; flex-direction: column; }
  .summary strong { font-size: 1.2rem; }
  .st-suspended { background: #fef3c7; color: #92400e; }
  .st-cancelled { background: #fee2e2; color: #991b1b; }
  button { display: inline-flex; align-items: center; gap: 6px; justify-content: center; }
  .ui-table td { overflow-wrap: anywhere; }
  .status-pill { white-space: nowrap; overflow-wrap: normal; }
  .st-active { background: #ecfdf5; color: #047857; }
  .lead-row { display: flex; justify-content: space-between; align-items: center; gap: 8px; }
  .only-stack, .stack-only-cell { display: none; }

  /* Tablet y celular: las tablas pasan a tarjetas y "Guardar plan" queda siempre a la mano. */
  @media (max-width: 1023px) {
    .plat { padding: 16px; }
    table.stack, table.stack tbody, table.stack tr, table.stack td { display: block; width: 100%; }
    table.stack thead, table.stack .hide-stack { display: none; }
    table.stack tbody { display: grid; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr)); gap: 10px; }
    table.stack tr { background: #fff; border: 1px solid var(--divider-line); border-radius: var(--radius-sm); padding: 10px 14px; }
    table.stack td { border: 0; padding: 5px 0; display: flex; justify-content: space-between; align-items: baseline; gap: 12px; text-align: right; }
    table.stack td::before { content: attr(data-label); color: var(--text-secondary); font-family: var(--font-sans); font-weight: 400; font-size: 0.8rem; text-align: left; flex-shrink: 0; }
    table.stack tr:hover td, table.stack td { background: transparent; }
    table.stack td.lead { display: block; text-align: left; padding-bottom: 8px; margin-bottom: 4px; border-bottom: 1px solid var(--divider-line); }
    table.stack td.lead::before { content: none; }
    table.stack td.empty-state { border-bottom: 0; text-align: center; }
    .only-stack { display: inline-block; flex-shrink: 0; }
    .row:hover { background: #fff; }
    .row:active { background: var(--bg-hover); }
    .services { grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); }
    .summary { position: sticky; bottom: 0; z-index: 2; background: #fff; margin: 0 -14px; padding: 12px 14px; box-shadow: 0 -6px 14px rgba(15, 23, 42, 0.08); }
  }

  @media (max-width: 639px) {
    .plat { padding: 12px; gap: 12px; }
    .h1-sub { display: none; }
    .kpis { grid-template-columns: 1fr 1fr; gap: 8px; }
    .kpi-wide { grid-column: 1 / -1; }
    .kpis div { padding: 10px 12px; gap: 2px; }
    .kpis strong { font-size: 1.25rem; }
    .search { flex: 1 1 100%; min-width: 0; }
    .filters select { flex: 1 1 100%; }
    input, select { font-size: 16px; min-height: 44px; }
    .btn-outline, .btn-solid { min-height: 44px; }
    .back { align-self: stretch; }
    .card-head .inline, .card-head select { width: 100%; }
    .grid { grid-template-columns: 1fr 1fr; }
    .grid label:last-child { grid-column: 1 / -1; }
    .services { grid-template-columns: 1fr; }
    .svc { min-height: 48px; }
    .summary { gap: 10px 16px; }
    .summary button { flex: 1 1 140px; }
  }
</style>
