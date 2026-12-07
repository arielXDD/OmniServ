<script lang="ts">
  // "Mi cuenta" (cuenta del sitio): entrar con correo y contraseña (AccesoCuenta) y ver el perfil
  // con los negocios contratados, sus instalables y sus plantillas.
  // La sesión es una cookie HttpOnly que el navegador manda solo a /api/v1/cuenta.
  import { onMount, tick } from 'svelte';
  import { LogOut, ShieldCheck, UserRound, Store } from 'lucide-svelte';
  import { money } from '../lib/format';
  import EntregaPlan from '../lib/EntregaPlan.svelte';
  import DominioSitio from '../lib/DominioSitio.svelte';
  import AccesoCuenta from '../lib/AccesoCuenta.svelte';
  import { scaleTierById, verticalById, templatesForPayment } from '../lib/offerings';
  import { sesion, type Order, type Profile } from '../lib/sesion.svelte';

  let { theme = 'light', switching = false }: { theme?: string; switching?: boolean } = $props();


  let step = $state<'loading' | 'acceso' | 'profile'>('loading');
  let error = $state('');
  let notice = $state('');
  let busy = $state(false);
  let profile = $state<Profile | null>(null);
  let editName = $state('');
  // Clave de activación nueva por negocio (la anterior se revoca; los equipos activados siguen).
  let claves = $state<Record<string, { code?: string; seats?: number; error?: string; busy?: boolean }>>({});

  async function nuevaClave(o: Order) {
    claves[o.id] = { busy: true };
    try {
      const r = await api<{ code: string; seats: number; message?: string }>('/clave', 'POST', { order_id: o.id });
      if (r.status === 401) {
        signedOut();
        return;
      }
      claves[o.id] = { code: r.data.code, seats: r.data.seats };
    } catch (err) {
      claves[o.id] = { error: err instanceof Error ? err.message : 'No se pudo generar la clave.' };
    }
  }

  async function api<T>(path: string, method = 'GET', body?: unknown): Promise<{ status: number; data: T }> {
    const res = await fetch('/api/v1/cuenta' + path, {
      method,
      credentials: 'same-origin',
      headers: body === undefined ? undefined : { 'Content-Type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    let data: any = null;
    if (res.status !== 204) {
      try {
        data = await res.json();
      } catch {
        /* sin cuerpo JSON */
      }
    }
    if (!res.ok && res.status !== 401) throw new Error(data?.message || 'No se pudo completar. Intenta de nuevo.');
    return { status: res.status, data };
  }

  function showProfile(p: Profile) {
    profile = p;
    sesion.profile = p;
    sesion.checked = true;
    editName = p.name;
    step = 'profile';
  }

  // Con sitio web en el plan (alguna plantilla para clientes) se ofrece el dominio propio.
  const hasSite = (o: Order) => templatesForPayment(o.service_ids, null).some((t) => t.side === 'consumidor');

  onMount(async () => {
    try {
      const r = await api<Profile>('/perfil');
      if (r.status === 200) {
        showProfile(r.data);
        // Desde "Tuyas" se llega con #dominio-<pedido>: abre ese negocio y baja a su dominio.
        const anchor = location.hash.slice(1);
        if (anchor) {
          await tick();
          const el = document.getElementById(anchor);
          el?.closest('details')?.setAttribute('open', '');
          el?.scrollIntoView({ block: 'start' });
        }
      } else step = 'acceso';
    } catch {
      step = 'acceso';
    }
  });

  async function saveName(e: Event) {
    e.preventDefault();
    if (busy || !profile) return;
    error = '';
    notice = '';
    busy = true;
    try {
      const r = await api<Profile>('/perfil', 'PATCH', { name: editName.trim() });
      if (r.status === 401) return signedOut();
      showProfile(r.data);
      notice = 'Nombre guardado.';
    } catch (err) {
      error = err instanceof Error ? err.message : 'No se pudo guardar.';
    } finally {
      busy = false;
    }
  }

  async function logout(all: boolean) {
    busy = true;
    try {
      await api('/salir', 'POST', { todas: all });
    } catch {
      /* la cookie se borra igual del lado del servidor al vencer */
    }
    busy = false;
    signedOut();
    notice = all ? 'Cerraste sesión en todos tus dispositivos.' : 'Cerraste sesión.';
  }

  function signedOut() {
    profile = null;
    sesion.profile = null;
    step = 'acceso';
  }

  const dateFmt = new Intl.DateTimeFormat('es-MX', { day: 'numeric', month: 'long', year: 'numeric' });
  const fmtDate = (iso: string | null) => (iso ? dateFmt.format(new Date(iso)) : '');

  function planLabel(o: Order): string {
    const giro = o.vertical_id ? verticalById(o.vertical_id)?.name : '';
    let tier = o.scale_tier;
    try {
      tier = scaleTierById(o.scale_tier).name;
    } catch {
      /* escala que ya no existe en el catálogo */
    }
    return [giro || 'Plan a la medida', tier].filter(Boolean).join(' · ');
  }
</script>

<div class="cuenta os-theme" class:switching data-theme={theme}>
  <main class="wrap">
    {#if step === 'loading'}
      <div class="loading" role="status" aria-label="Cargando tu cuenta"><span></span></div>
    {:else if step === 'acceso'}
      <section class="auth" aria-labelledby="auth-title">
        <span class="auth-ico"><UserRound size={22} /></span>
        <h1 id="auth-title">Mi cuenta</h1>
        <p class="muted">Entra con tu correo y tu contraseña. Aquí ves tus negocios, tus descargas y tu clave de activación.</p>
        {#if notice}<p class="ok" role="status">{notice}</p>{/if}
        <AccesoCuenta onEntrar={(p) => { notice = ''; showProfile(p); }} />
      </section>
    {:else if profile}
      <header class="head">
        <div>
          <p class="kicker">Mi cuenta</p>
          <h1>Hola, {profile.name}</h1>
          <p class="muted">{profile.email} · desde el {fmtDate(profile.created_at)}</p>
        </div>
        <button type="button" class="btn-outline" onclick={() => logout(false)} disabled={busy}><LogOut size={16} /> Cerrar sesión</button>
      </header>

      <div class="grid">
        <section class="panel" aria-labelledby="datos-title">
          <h2 id="datos-title"><UserRound size={18} /> Tus datos</h2>
          <form onsubmit={saveName}>
            <label for="p-name">Nombre</label>
            <input id="p-name" bind:value={editName} required minlength="2" maxlength="80" autocomplete="name" />
            <label for="p-email">Correo</label>
            <input id="p-email" value={profile.email} readonly />
            {#if error}<p class="error" role="alert">{error}</p>{/if}
            {#if notice}<p class="ok" role="status">{notice}</p>{/if}
            <button class="btn-solid" type="submit" disabled={busy || editName.trim() === profile.name}>Guardar nombre</button>
          </form>
        </section>
        <section class="panel" aria-labelledby="seg-title">
          <h2 id="seg-title"><ShieldCheck size={18} /> Seguridad</h2>
          <p class="muted">{profile.has_password ? 'Entras con tu correo y tu contraseña.' : 'Tu cuenta todavía no tiene contraseña: cierra sesión y usa "Olvidé mi contraseña" para ponerle una.'} La sesión dura 7 días en este navegador. Esta es tu cuenta del sitio; cada negocio tiene su propia cuenta (correo y contraseña) para el punto de venta.</p>
          <button type="button" class="btn-outline" onclick={() => logout(true)} disabled={busy}>Cerrar sesión en todos los dispositivos</button>
        </section>
      </div>

      <h2 class="section-title"><Store size={20} /> Tus negocios</h2>
      {#if profile.orders.length === 0}
        <div class="empty">
          <p>Todavía no tienes un plan con este correo.</p>
          <a class="btn-solid" href="/?plan">Arma tu plan</a>
        </div>
      {:else}
        {#each profile.orders as o, i (o.id)}
          <details class="biz" open={i === 0}>
            <summary>
              <span class="biz-name">{o.business_name}</span>
              <span class="pill" class:active={o.status === 'provisioned'}>{o.status === 'provisioned' ? 'Activo' : 'Pago pendiente'}</span>
              <span class="biz-meta">{planLabel(o)} · {o.users} {o.users === 1 ? 'usuario' : 'usuarios'} · {o.branches} {o.branches === 1 ? 'sucursal' : 'sucursales'}</span>
              <span class="biz-amount">{money(o.amount_cents / 100)} {o.billing === 'annual' ? 'al año' : 'al mes'}</span>
            </summary>
            {#if o.status === 'provisioned'}
              <p class="muted small">Pagado el {fmtDate(o.paid_at)} · pedido {o.id}</p>
              <div class="clave">
                <h3>Tu clave de activación</h3>
                <p class="muted small">Es la llave de tus apps: ábrelas en el teléfono, la computadora (app de Windows) o el navegador ("Entrar a mi negocio"), escribe la clave y quedan con tu negocio, tu plan y tu personalización. Después cada persona entra con su PIN. Por seguridad no guardamos la clave a la vista: si la perdiste, genera una nueva (la anterior deja de servir, pero los equipos ya activados siguen funcionando).</p>
                {#if claves[o.id]?.code}
                  <p class="clave-code"><strong>{claves[o.id].code}</strong></p>
                  <p class="muted small">Sirve para {claves[o.id].seats} {claves[o.id].seats === 1 ? 'equipo más' : 'equipos más'}. Anótala: no se vuelve a mostrar.</p>
                {:else}
                  {#if claves[o.id]?.error}<p class="err">{claves[o.id].error}</p>{/if}
                  <button type="button" class="btn-outline" disabled={claves[o.id]?.busy} onclick={() => nuevaClave(o)}>
                    {claves[o.id]?.busy ? 'Generando…' : 'Generar una clave nueva'}
                  </button>
                {/if}
              </div>
              <p class="muted small">Cuenta del negocio: <strong>{o.owner_email || profile.email}</strong></p>
              <EntregaPlan serviceIds={o.service_ids} verticalId={o.vertical_id} email={o.owner_email || profile.email} />
              {#if hasSite(o)}
                <div id="dominio-{o.id}"><DominioSitio order={o} ownerName={profile.name} /></div>
              {/if}
            {:else}
              <p class="muted small">Creado el {fmtDate(o.created_at)}. Cuando Mercado Pago confirme el pago, aquí aparecen tus instalables y plantillas.</p>
            {/if}
          </details>
        {/each}
      {/if}
    {/if}
  </main>
</div>

<style>
  .cuenta { min-height: 100vh; }
  .clave { margin: 12px 0 16px; padding: 14px 16px; border: 1px solid var(--line); border-radius: var(--r); background: var(--surface); }
  .clave h3 { margin: 0 0 4px; font-size: 15px; }
  .clave-code strong { font-family: var(--font-mono, monospace); font-size: 22px; letter-spacing: 0.08em; }
  .clave .err { color: #b42318; font-weight: 600; font-size: 13px; }
  .clave :global(.btn-outline) { margin-top: 8px; }
  .wrap { max-width: 1040px; margin: 0 auto; padding: 32px 20px 64px; }
  h1 { font-size: 30px; margin: 0; letter-spacing: -0.02em; }
  h2 { font-size: 17px; margin: 0 0 12px; display: flex; align-items: center; gap: 8px; }
  .muted { color: var(--ink-3); font-size: 14px; margin: 6px 0 0; line-height: 1.5; }
  .small { font-size: 13px; margin-bottom: 4px; }
  .kicker { margin: 0 0 4px; font-size: 12px; font-weight: 800; letter-spacing: 0.08em; text-transform: uppercase; color: var(--ink-3); }

  .auth { max-width: 420px; margin: 40px auto; padding: 28px; background: var(--surface); border: 1px solid var(--line); border-radius: var(--r); box-shadow: var(--soft-shadow); }
  .auth-ico { display: inline-grid; place-items: center; width: 44px; height: 44px; border-radius: 12px; background: var(--hover); margin-bottom: 12px; }
  form { display: grid; gap: 6px; margin-top: 18px; }
  label { font-size: 12px; font-weight: 800; text-transform: uppercase; letter-spacing: 0.05em; color: var(--ink-2); margin-top: 6px; }
  input { font: inherit; font-size: 15px; padding: 11px 12px; border: 1px solid var(--line-2); border-radius: 10px; background: var(--surface); color: var(--ink); }
  input:focus-visible { outline: 2px solid var(--accent); outline-offset: 1px; }
  input[readonly] { background: var(--hover); color: var(--ink-2); }
  form :global(.btn-solid), form :global(.btn-outline) { margin-top: 12px; display: inline-flex; align-items: center; justify-content: center; gap: 8px; }
  .error { color: #b91c1c; font-size: 13px; font-weight: 600; margin: 6px 0 0; }
  .ok { color: var(--t-green); font-size: 13px; font-weight: 600; margin: 6px 0 0; }

  .head { display: flex; justify-content: space-between; align-items: flex-end; gap: 16px; flex-wrap: wrap; margin-bottom: 24px; }
  .head :global(.btn-outline) { display: inline-flex; align-items: center; gap: 8px; }
  .grid { display: grid; gap: 16px; grid-template-columns: repeat(auto-fit, minmax(300px, 1fr)); }
  .panel { padding: 20px; background: var(--surface); border: 1px solid var(--line); border-radius: var(--r); }
  .panel form { margin-top: 0; }
  .panel > :global(.btn-outline) { margin-top: 14px; }

  .section-title { font-size: 22px; margin: 36px 0 12px; }
  .empty { padding: 24px; border: 1px dashed var(--line-2); border-radius: var(--r); display: flex; align-items: center; justify-content: space-between; gap: 16px; flex-wrap: wrap; }
  .empty p { margin: 0; }
  .empty :global(.btn-solid) { text-decoration: none; }

  .biz { background: var(--surface); border: 1px solid var(--line); border-radius: var(--r); padding: 16px 20px; margin-bottom: 12px; }
  .biz summary { cursor: pointer; display: grid; grid-template-columns: 1fr auto; gap: 4px 12px; list-style: none; }
  .biz summary::-webkit-details-marker { display: none; }
  .biz-name { font-weight: 800; font-size: 17px; }
  .pill { justify-self: end; font-size: 12px; font-weight: 700; padding: 3px 10px; border-radius: 999px; background: var(--t-amber-bg); color: var(--t-amber); }
  .pill.active { background: var(--t-green-bg); color: var(--t-green); }
  .biz-meta { font-size: 13px; color: var(--ink-2); }
  .biz-amount { justify-self: end; font-family: var(--font-mono, monospace); font-size: 14px; }

  .loading { display: grid; place-items: center; padding: 120px 0; }
  .loading span { width: 28px; height: 28px; border-radius: 50%; border: 3px solid var(--line-2); border-top-color: var(--ink); animation: spin 0.8s linear infinite; }
  @keyframes spin { to { transform: rotate(360deg); } }
  @media (prefers-reduced-motion: reduce) { .loading span { animation: none; } }
  @media (max-width: 560px) { h1 { font-size: 24px; } .auth { padding: 20px; margin-top: 16px; } }
</style>
