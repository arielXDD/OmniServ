<script lang="ts">
  import type { ActivationCode, Device, PaymentAccount, Staff, TenantSettings } from '../lib/types';
  import { api, getDeviceId, sessionHasDevice, pedirCodigo, contrasenaConCodigo } from '../lib/api';
  import QRCode from 'qrcode';
  import QrTransferencia from '../lib/QrTransferencia.svelte';
  import Notificaciones from '../lib/Notificaciones.svelte';

  let {
    devices, lastCode, staff, tenant, onPair, onRevokeDevice, onSaveTenant, onCreateUser, onPatchUser, onSetPin, onEnrollThis, onEnrollQuick, miCorreo = '', onPasswordChanged,
  }: {
    devices: Device[];
    lastCode: string | null;
    staff: Staff[];
    tenant: TenantSettings | null;
    onPair: (name: string, type: string) => void;
    onRevokeDevice: (id: string, reason: string) => Promise<void>;
    onSaveTenant: (t: Partial<TenantSettings>) => void;
    onCreateUser: (p: { email: string; password: string; full_name: string; role: string }) => void;
    onPatchUser: (id: string, p: { role?: string; status?: string }) => void;
    /** Devuelve el mensaje de error o null. pin = null quita el PIN. */
    onSetPin: (id: string, pin: string | null) => Promise<string | null>;
    /** Vincula esta terminal con un código de pairing (F2.11). */
    onEnrollThis: (code: string, name: string) => Promise<void>;
    /** Genera el código y vincula en un paso (dueño o administrador). */
    onEnrollQuick: (name: string) => Promise<void>;
    /** Correo con el que se entró (si se conoce), para "Cambiar mi contraseña". */
    miCorreo?: string;
    /** Tras cambiar la contraseña las sesiones se cierran: hay que volver a entrar. */
    onPasswordChanged?: () => void;
  } = $props();

  // ─── Cambiar mi contraseña con un código al correo (D.35) ───────────────
  let pwEmail = $state(miCorreo);
  let pwEnviado = $state(false);
  let pwDevCode = $state('');
  let pwCodigo = $state('');
  let pwNueva = $state('');
  let pwMsg = $state('');
  let pwError = $state('');

  async function pwPedir(e?: Event) {
    e?.preventDefault();
    pwError = ''; pwMsg = '';
    try {
      const r = await pedirCodigo(pwEmail);
      pwDevCode = r.dev_code ?? '';
      pwEnviado = true;
      pwMsg = pwDevCode ? '' : 'Te enviamos un código a tu correo.';
    } catch (err) {
      pwError = err instanceof Error ? err.message : 'No se pudo enviar el código';
    }
  }

  async function pwGuardar(e: Event) {
    e.preventDefault();
    pwError = '';
    try {
      await contrasenaConCodigo(pwEmail, pwCodigo, pwNueva);
      pwEnviado = false; pwCodigo = ''; pwNueva = ''; pwDevCode = '';
      alert('Contraseña cambiada. Por seguridad se cerraron las sesiones: vuelve a entrar con la nueva.');
      onPasswordChanged?.();
    } catch (err) {
      pwCodigo = '';
      pwError = err instanceof Error ? err.message : 'No se pudo cambiar la contraseña';
    }
  }

  // ─── Esta terminal (F2.11) ──────────────────────────────────────────────
  // Las ventas hechas sin conexión solo se pueden enviar desde una terminal vinculada.
  let thisCode = $state('');
  let thisName = $state('Caja principal');
  const thisDeviceId = getDeviceId();
  const thisLinked = sessionHasDevice();
  const thisDevice = $derived(devices.find((d) => d.id === thisDeviceId));

  // ─── PIN de la app móvil por empleado (M2.4) ────────────────────────────
  let pinFor = $state<string | null>(null);
  let pinValue = $state('');
  let pinError = $state('');

  async function savePin(e: Event) {
    e.preventDefault();
    if (!pinFor) return;
    if (!/^[0-9]{4,8}$/.test(pinValue)) {
      pinError = 'El PIN debe tener entre 4 y 8 dígitos.';
      return;
    }
    const err = await onSetPin(pinFor, pinValue);
    if (err) {
      pinError = err;
      return;
    }
    pinFor = null;
    pinValue = '';
    pinError = '';
  }

  async function removePin(id: string, name: string) {
    if (!confirm(`¿Quitar el PIN de ${name}? Ya no podrá entrar en los teléfonos después de su siguiente sincronización.`)) return;
    const err = await onSetPin(id, null);
    if (err) pinError = err;
  }

  // ─── Códigos de activación de la app móvil (M1.2) ───────────────────────
  // El código en claro solo lo devuelve el servidor al crearlo; después solo se
  // ven sus últimos 4 caracteres.
  let codes = $state<ActivationCode[]>([]);
  let newCode = $state<ActivationCode | null>(null);
  let codeTemplate = $state('inventario');
  let codeDevices = $state('1');
  let codeError = $state('');
  // QR del código recién creado, generado en el navegador (el código nunca sale a un servicio externo).
  let codeQR = $state('');

  $effect(() => {
    const code = newCode?.code;
    if (!code) {
      codeQR = '';
      return;
    }
    QRCode.toString(code, { type: 'svg', margin: 1, errorCorrectionLevel: 'M' })
      .then((svg) => (codeQR = svg))
      .catch(() => (codeQR = ''));
  });

  const codeStatus: Record<ActivationCode['status'], string> = {
    active: 'Activo', used: 'Usado', expired: 'Vencido', revoked: 'Revocado',
  };

  async function loadCodes() {
    try {
      codes = await api<ActivationCode[]>('/activation/codes');
    } catch {
      codes = [];
    }
  }

  async function createCode(e: Event) {
    e.preventDefault();
    codeError = '';
    try {
      newCode = await api<ActivationCode>('/activation/codes', 'POST', {
        template: codeTemplate,
        max_devices: Number(codeDevices),
      });
      await loadCodes();
    } catch (err) {
      codeError = err instanceof Error ? err.message : 'No se pudo generar el código';
    }
  }

  async function revokeCode(id: string) {
    try {
      await api(`/activation/codes/${id}/revoke`, 'POST');
      if (newCode?.id === id) newCode = null;
      await loadCodes();
    } catch (err) {
      codeError = err instanceof Error ? err.message : 'No se pudo revocar';
    }
  }

  $effect(() => {
    void loadCodes();
  });

  // ─── Desvincular dispositivos (M1.8) ──────────────────────────────────────
  let revoking = $state<Device | null>(null);
  let revokeReason = $state('');

  function askRevoke(d: Device) {
    revoking = d;
    revokeReason = '';
  }

  async function confirmRevoke(e: Event) {
    e.preventDefault();
    if (!revoking) return;
    await onRevokeDevice(revoking.id, revokeReason.trim());
    revoking = null;
  }

  function when(iso?: string | null) {
    return iso ? new Date(iso).toLocaleString() : '—';
  }

  let name = $state('POS Caja 1');
  let type = $state('pos');
  let tName = $state('');
  let brand = $state('');
  let rfc = $state('');
  let legal = $state('');
  let accounts = $state<PaymentAccount[]>([]);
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
    accounts = (tenant.payment_accounts ?? []).map((a) => ({ ...a }));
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
    onSaveTenant({
      name: tName,
      brand_name: brand,
      fiscal_rfc: rfc,
      fiscal_name: legal,
      payment_accounts: accounts,
      timezone: tz,
      currency_code: currency,
      max_discount_pct: Number(discount),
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
    <p class="mod-lab">Módulos habilitados <span class="muted">(se cambian desde tu plan)</span></p>
    <div class="mods">
      <label><input type="checkbox" checked={modPos} disabled /> POS</label>
      <label><input type="checkbox" checked={modAgenda} disabled /> Agenda</label>
      <label><input type="checkbox" checked={modCrm} disabled /> CRM</label>
      <label><input type="checkbox" checked={modInv} disabled /> Inventario</label>
    </div>
    <h3>Cobro por transferencia</h3>
    <p class="muted">Cada cuenta se muestra como código QR al cobrar con transferencia, aquí y en la app del teléfono.</p>
    {#each accounts as acc, i (i)}
      <div class="acct">
        <div class="row2">
          <div>
            <label for="t-clabe-{i}">CLABE de la cuenta {i + 1} (18 números)</label>
            <input id="t-clabe-{i}" bind:value={acc.clabe} inputmode="numeric" maxlength="18" pattern={'[0-9]{18}'} required />
          </div>
          <div>
            <label for="t-holder-{i}">Nombre del titular (opcional)</label>
            <input id="t-holder-{i}" bind:value={acc.name} maxlength="80" />
          </div>
        </div>
        {#if /^[0-9]{18}$/.test(acc.clabe)}
          <QrTransferencia clabe={acc.clabe} name={acc.name} size={130} />
        {/if}
        <button type="button" class="btn-outline" onclick={() => (accounts = accounts.filter((_, j) => j !== i))}>Quitar cuenta {i + 1}</button>
      </div>
    {/each}
    {#if accounts.length < 10}
      <button type="button" class="btn-outline" onclick={() => (accounts = [...accounts, { clabe: '', name: '' }])}>+ Agregar cuenta</button>
    {/if}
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
    <thead><tr><th>Nombre</th><th>Correo</th><th>Rol</th><th>Estado</th><th>PIN de la app</th></tr></thead>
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
          <td>
            {#if pinFor === u.id}
              <form class="inline" onsubmit={savePin}>
                <input
                  type="password"
                  inputmode="numeric"
                  autocomplete="new-password"
                  maxlength="8"
                  bind:value={pinValue}
                  placeholder="4 a 8 dígitos"
                  aria-label={`PIN de ${u.full_name}`}
                />
                <button class="btn-solid" type="submit">Guardar</button>
                <button class="btn-outline" type="button" onclick={() => { pinFor = null; pinValue = ''; pinError = ''; }}>Cancelar</button>
              </form>
            {:else}
              <span class="muted small">{u.has_pin ? 'Asignado' : 'Sin PIN'}</span>
              {#if u.status !== 'suspended'}
                <button class="btn-outline" onclick={() => { pinFor = u.id; pinValue = ''; pinError = ''; }}>
                  {u.has_pin ? 'Cambiar' : 'Asignar'}
                </button>
              {/if}
              {#if u.has_pin}
                <button class="btn-outline" onclick={() => removePin(u.id, u.full_name)}>Quitar</button>
              {/if}
            {/if}
          </td>
        </tr>
      {/each}
    </tbody>
  </table>

  {#if pinError}<p class="error-text" role="alert">{pinError}</p>{/if}
  <p class="muted small">
    El PIN sirve para que cada empleado entre en los teléfonos activados con código, incluso sin internet.
    Evita PINs fáciles (1234, 0000). Los cambios llegan a los teléfonos en su siguiente sincronización.
  </p>

  <h3>Códigos de activación de la app móvil</h3>
  <p class="muted small">
    Cada código activa la app en uno o más teléfonos con los módulos que tu negocio tiene contratados.
    Se muestra una sola vez: cópialo o escanéalo en el momento. Vence en 7 días si no se usa.
  </p>
  {#if newCode?.code}
    <div class="code-box">
      <span>Código de activación (solo se muestra ahora)</span>
      <strong class="activation-code">{newCode.code}</strong>
      {#if codeQR}
        <!-- SVG generado localmente por la librería qrcode a partir del código -->
        <div class="qr" aria-label="QR del código de activación">{@html codeQR}</div>
        <p>Escanéalo con la app OmniServ del teléfono (botón «Escanear código QR»).</p>
      {/if}
      <p>Módulos: {newCode.modules.join(', ')} · hasta {newCode.max_devices} dispositivo(s)</p>
      <button type="button" class="btn-outline" onclick={() => navigator.clipboard?.writeText(newCode?.code ?? '')}>Copiar</button>
      <button type="button" class="btn-outline" onclick={() => (newCode = null)}>Ya lo guardé</button>
    </div>
  {/if}
  <form class="inline" onsubmit={createCode}>
    <input bind:value={codeTemplate} placeholder="Plantilla (ej. inventario)" pattern={'[a-z0-9_-]{2,40}'} required />
    <select bind:value={codeDevices}>
      <option value="1">1 dispositivo</option>
      <option value="2">2 dispositivos</option>
      <option value="3">3 dispositivos</option>
    </select>
    <button class="btn-solid" type="submit">Generar código</button>
  </form>
  {#if codeError}<p class="error-text">{codeError}</p>{/if}
  <table class="ui-table">
    <thead><tr><th>Código</th><th>Plantilla</th><th>Módulos</th><th>Uso</th><th>Vence</th><th>Estado</th><th></th></tr></thead>
    <tbody>
      {#each codes as c}
        <tr>
          <td class="money">OMNI-····-····-{c.code_hint}</td>
          <td>{c.template}</td>
          <td>{c.modules.join(', ')}</td>
          <td>{c.used_devices} / {c.max_devices}</td>
          <td>{new Date(c.expires_at).toLocaleDateString()}</td>
          <td><span class="status-pill {c.status === 'active' ? 'success' : c.status === 'used' ? 'warning' : 'danger'}">{codeStatus[c.status]}</span></td>
          <td>
            {#if c.status === 'active'}
              <button type="button" class="btn-outline" onclick={() => revokeCode(c.id)}>Revocar</button>
            {/if}
          </td>
        </tr>
      {:else}
        <tr><td colspan="7" class="muted">Aún no hay códigos.</td></tr>
      {/each}
    </tbody>
  </table>

  <h3>Mi contraseña</h3>
  <p class="muted small">Te mandamos un código a tu correo y con él pones una contraseña nueva. También puedes entrar siempre con un código, sin contraseña.</p>
  {#if !pwEnviado}
    <form class="inline" onsubmit={pwPedir}>
      <input type="email" bind:value={pwEmail} placeholder="Tu correo" autocomplete="email" required />
      <button class="btn-outline" type="submit">Cambiar mi contraseña</button>
    </form>
  {:else}
    {#if pwDevCode}<p class="small">Modo de prueba (sin correo configurado). Tu código es <strong>{pwDevCode}</strong></p>{/if}
    <form class="inline" onsubmit={pwGuardar}>
      <input bind:value={pwCodigo} placeholder="Código de 6 dígitos" inputmode="numeric" pattern={'[0-9]{6}'} maxlength="6" autocomplete="one-time-code" required />
      <input type="password" bind:value={pwNueva} placeholder="Contraseña nueva (mín. 8)" minlength="8" maxlength="72" autocomplete="new-password" required />
      <button class="btn-solid" type="submit">Guardar</button>
      <button class="btn-outline" type="button" onclick={() => { pwEnviado = false; pwDevCode = ''; pwCodigo = ''; }}>Cancelar</button>
    </form>
  {/if}
  {#if pwMsg}<p class="small">{pwMsg}</p>{/if}
  {#if pwError}<p class="error-text">{pwError}</p>{/if}

  <Notificaciones />

  <h3>Esta terminal</h3>
  {#if thisLinked}
    <p class="muted">
      Vinculada como «{thisDevice?.name ?? 'esta terminal'}». Las ventas hechas sin conexión se envían al sincronizar.
    </p>
  {:else}
    <p class="muted">
      {thisDeviceId
        ? 'Vinculada, pero la sesión actual no la usa: cierra sesión y vuelve a entrar.'
        : 'Sin vincular: puede cobrar con conexión, pero las ventas hechas sin internet no se podrán enviar. Genera un código abajo (tipo POS) y escríbelo aquí.'}
    </p>
    <form class="inline" onsubmit={(e) => { e.preventDefault(); onEnrollQuick(thisName); }}>
      <input bind:value={thisName} placeholder="Nombre de esta terminal" required />
      <button class="btn-solid" type="submit">Vincular esta terminal en un paso</button>
    </form>
    <p class="muted">¿Te dieron un código? Escríbelo aquí:</p>
    <form class="inline" onsubmit={(e) => { e.preventDefault(); onEnrollThis(thisCode, thisName); }}>
      <input bind:value={thisCode} placeholder="Código de 8 caracteres" maxlength="8" required />
      <input bind:value={thisName} placeholder="Nombre de esta terminal" required />
      <button class="btn-solid" type="submit">Vincular esta terminal</button>
    </form>
  {/if}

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
  {#if revoking}
    <form class="revoke-box" onsubmit={confirmRevoke}>
      <strong>¿Desvincular «{revoking.name}»?</strong>
      <p>
        El dispositivo deja de funcionar de inmediato y, en cuanto se conecte, borra los datos del negocio
        que tenga guardados. Para volver a usarlo hará falta un código de activación nuevo.
      </p>
      <input bind:value={revokeReason} maxlength="200" placeholder="Motivo (opcional): extravío, cambio de equipo…" />
      <div class="inline">
        <button class="btn-solid danger" type="submit">Desvincular</button>
        <button class="btn-outline" type="button" onclick={() => (revoking = null)}>Cancelar</button>
      </div>
    </form>
  {/if}
  <table class="ui-table">
    <thead><tr><th>Nombre</th><th>Tipo</th><th>Origen</th><th>Sistema / versión</th><th>Último uso</th><th>Estado</th><th></th></tr></thead>
    <tbody>
      {#each devices as d}
        <tr class:revoked={d.status === 'revoked'}>
          <td>{d.name}</td>
          <td>{d.type}</td>
          <td class="money">
            {#if d.activation_code_hint}
              Código ····{d.activation_code_hint}{d.activation_template ? ` · ${d.activation_template}` : ''}
            {:else if d.pairing_code}
              Pairing {d.pairing_code}
            {:else}
              —
            {/if}
          </td>
          <td>{[d.os_info, d.app_version].filter(Boolean).join(' · ') || '—'}</td>
          <td>{when(d.last_seen_at)}</td>
          <td>
            <span class="status-pill {d.status === 'active' ? 'success' : d.status === 'pending' ? 'warning' : 'danger'}">
              {d.status === 'active' ? 'Activo' : d.status === 'pending' ? 'Pendiente' : 'Desvinculado'}
            </span>
            {#if d.status === 'revoked' && d.revoke_reason}<div class="muted small-note">{d.revoke_reason}</div>{/if}
          </td>
          <td>
            {#if d.status !== 'revoked'}
              <button type="button" class="btn-outline" onclick={() => askRevoke(d)}>Desvincular</button>
            {/if}
          </td>
        </tr>
      {:else}
        <tr><td colspan="7" class="muted">Aún no hay dispositivos.</td></tr>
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
  .code-box .activation-code { font-size: clamp(18px, 5vw, 28px); letter-spacing: 0.08em; word-break: break-all; }
  .small { font-size: 13px; margin: 0 0 10px; }
  .revoke-box { border: 2px solid var(--danger, #dc2626); padding: 14px 16px; margin-bottom: 12px; background: #fff; display: flex; flex-direction: column; gap: 8px; max-width: 640px; }
  .revoke-box p { font-size: 13px; margin: 0; }
  .btn-solid.danger { background: var(--danger, #dc2626); border-color: var(--danger, #dc2626); }
  tr.revoked td { opacity: 0.6; }
  .small-note { font-size: 11px; }
  .acct { border: 1px solid #e2e8f0; padding: 12px; margin: 4px 0 8px; display: flex; flex-direction: column; gap: 8px; background: #fff; }
  .qr { width: 180px; height: 180px; margin: 8px 0; background: #fff; }
  .qr :global(svg) { width: 100%; height: 100%; }
  .error-text { color: var(--danger, #dc2626); font-size: 13px; margin: 0 0 10px; }
</style>
