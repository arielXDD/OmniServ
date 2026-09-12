<script lang="ts">
  import type { Device, Staff, TenantSettings } from '../lib/types';

  let {
    devices, lastCode, staff, tenant, onPair, onSaveTenant, onCreateUser, onPatchUser,
  }: {
    devices: Device[];
    lastCode: string | null;
    staff: Staff[];
    tenant: TenantSettings | null;
    onPair: (name: string, type: string) => void;
    onSaveTenant: (t: Partial<TenantSettings>) => void;
    onCreateUser: (p: { email: string; password: string; full_name: string; role: string }) => void;
    onPatchUser: (id: string, p: { role?: string; status?: string }) => void;
  } = $props();

  let name = $state('POS Caja 1');
  let type = $state('pos');
  let tName = $state('');
  let brand = $state('');
  let rfc = $state('');
  let legal = $state('');
  let tz = $state('America/Mexico_City');
  let currency = $state('MXN');
  let discount = $state('10');
  let modPos = $state(true);
  let modAgenda = $state(true);
  let modCrm = $state(true);
  let modInv = $state(true);

  let uName = $state('');
  let uEmail = $state('');
  let uPass = $state('');
  let uRole = $state('cajero');

  $effect(() => {
    if (!tenant) return;
    tName = tenant.name;
    brand = tenant.brand_name;
    rfc = tenant.fiscal_rfc;
    legal = tenant.fiscal_name;
    tz = tenant.timezone;
    currency = tenant.currency_code;
    discount = String(tenant.max_discount_pct);
    const m = tenant.modules.map((x) => x.toLowerCase());
    modPos = m.includes('pos') || m.includes('caja');
    modAgenda = m.includes('agenda') || m.includes('citas');
    modCrm = m.includes('crm') || m.includes('clientes');
    modInv = m.includes('inventory') || m.includes('inventario');
  });

  function saveTenant(e: Event) {
    e.preventDefault();
    const modules: string[] = [];
    if (modPos) modules.push('pos');
    if (modAgenda) modules.push('agenda');
    if (modCrm) modules.push('crm');
    if (modInv) modules.push('inventory');
    onSaveTenant({
      name: tName,
      brand_name: brand,
      fiscal_rfc: rfc,
      fiscal_name: legal,
      timezone: tz,
      currency_code: currency,
      max_discount_pct: Number(discount),
      modules,
    });
  }

  function addUser(e: Event) {
    e.preventDefault();
    onCreateUser({ email: uEmail, password: uPass, full_name: uName, role: uRole });
    uName = ''; uEmail = ''; uPass = '';
  }
</script>

<div class="page">
  <div class="page-head">
    <div>
      <h2>Ajustes del tenant</h2>
      <p class="muted">Marca, fiscal, módulos, usuarios y dispositivos enrolados.</p>
    </div>
  </div>

  <form class="stack" onsubmit={saveTenant}>
    <h3>Negocio</h3>
    <label for="t-name">Nombre</label>
    <input id="t-name" bind:value={tName} />
    <label for="t-brand">Nombre visible / marca</label>
    <input id="t-brand" bind:value={brand} />
    <div class="row2">
      <div>
        <label for="t-rfc">RFC</label>
        <input id="t-rfc" bind:value={rfc} />
      </div>
      <div>
        <label for="t-legal">Razón social</label>
        <input id="t-legal" bind:value={legal} />
      </div>
    </div>
    <div class="row2">
      <div>
        <label for="t-tz">Zona horaria</label>
        <input id="t-tz" bind:value={tz} />
      </div>
      <div>
        <label for="t-cur">Moneda</label>
        <input id="t-cur" bind:value={currency} maxlength="3" />
      </div>
    </div>
    <label for="t-disc">Tope de descuento (%)</label>
    <input id="t-disc" bind:value={discount} inputmode="decimal" />
    <p class="mod-lab">Módulos habilitados</p>
    <div class="mods">
      <label><input type="checkbox" bind:checked={modPos} /> POS</label>
      <label><input type="checkbox" bind:checked={modAgenda} /> Agenda</label>
      <label><input type="checkbox" bind:checked={modCrm} /> CRM</label>
      <label><input type="checkbox" bind:checked={modInv} /> Inventario</label>
    </div>
    <button class="btn-solid" type="submit">Guardar ajustes</button>
  </form>

  <h3>Usuarios</h3>
  <form class="inline" onsubmit={addUser}>
    <input bind:value={uName} required placeholder="Nombre" />
    <input type="email" bind:value={uEmail} required placeholder="Correo" />
    <input type="password" bind:value={uPass} required minlength="8" placeholder="Password (≥8)" />
    <select bind:value={uRole}>
      <option value="cajero">cajero</option>
      <option value="admin">admin</option>
      <option value="tecnico">tecnico</option>
      <option value="solo_agenda">solo_agenda</option>
      <option value="owner">owner</option>
    </select>
    <button class="btn-solid" type="submit">Alta</button>
  </form>
  <table class="ui-table">
    <thead><tr><th>Nombre</th><th>Correo</th><th>Rol</th><th>Estado</th></tr></thead>
    <tbody>
      {#each staff as u}
        <tr>
          <td>{u.full_name}</td>
          <td>{u.email || '—'}</td>
          <td>
            <select value={u.role} onchange={(e) => onPatchUser(u.id, { role: (e.currentTarget as HTMLSelectElement).value })}>
              <option value="owner">owner</option>
              <option value="admin">admin</option>
              <option value="cajero">cajero</option>
              <option value="tecnico">tecnico</option>
              <option value="solo_agenda">solo_agenda</option>
            </select>
          </td>
          <td>
            <button class="btn-outline" onclick={() => onPatchUser(u.id, { status: u.status === 'suspended' ? 'active' : 'suspended' })}>
              {u.status === 'suspended' ? 'Activar' : 'Suspender'}
            </button>
          </td>
        </tr>
      {/each}
    </tbody>
  </table>

  <h3>Dispositivos</h3>
  {#if lastCode}
    <div class="code-box">
      <span>Código de emparejamiento</span>
      <strong>{lastCode}</strong>
      <p>Escríbelo en el POS o la app al enrolar. 15 minutos.</p>
    </div>
  {/if}
  <form class="inline" onsubmit={(e) => { e.preventDefault(); onPair(name, type); }}>
    <input bind:value={name} placeholder="Nombre del dispositivo" required />
    <select bind:value={type}>
      <option value="pos">POS</option>
      <option value="mobile">Móvil</option>
    </select>
    <button class="btn-solid" type="submit">Generar pairing</button>
  </form>
  <table class="ui-table">
    <thead><tr><th>Nombre</th><th>Tipo</th><th>Estado</th><th>Código</th></tr></thead>
    <tbody>
      {#each devices as d}
        <tr>
          <td>{d.name}</td>
          <td>{d.type}</td>
          <td><span class="status-pill {d.status === 'active' ? 'success' : d.status === 'pending' ? 'warning' : 'danger'}">{d.status}</span></td>
          <td class="money">{d.pairing_code || '—'}</td>
        </tr>
      {/each}
    </tbody>
  </table>
</div>

<style>
  h2 { font-size: 20px; font-weight: 800; }
  h3 { font-size: 16px; font-weight: 800; margin: 22px 0 10px; }
  .stack { display: flex; flex-direction: column; gap: 6px; max-width: 640px; }
  .stack label, .mod-lab { font-size: 12px; font-weight: 600; color: var(--text-secondary); margin-top: 8px; }
  .row2 { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
  .mods { display: flex; gap: 16px; font-size: 13px; margin: 8px 0 12px; }
  .inline { display: flex; gap: 8px; flex-wrap: wrap; margin-bottom: 12px; }
  .inline input, .inline select { min-width: 140px; }
  .code-box { border: 2px solid #0f172a; padding: 16px 20px; margin-bottom: 12px; background: #fff; }
  .code-box span { font-size: 11px; font-weight: 800; letter-spacing: 0.1em; text-transform: uppercase; color: var(--text-muted); }
  .code-box strong { display: block; font-family: var(--font-mono); font-size: 32px; letter-spacing: 0.2em; margin: 6px 0; }
</style>
