<script lang="ts">
  // Dominio propio del sitio de un negocio: buscar uno nuevo (lo registramos y administramos, cobro extra)
  // o conectar uno que el cliente ya tiene (registros DNS + verificación por TXT).
  import { onMount } from 'svelte';
  import { Globe, Search, Check, X, CircleHelp, Copy, ExternalLink } from 'lucide-svelte';
  import { money } from './format';
  import type { Order } from './sesion.svelte';

  let { order, ownerName = '' }: { order: Order; ownerName?: string } = $props();

  type Result = { dominio: string; tld: string; estado: 'disponible' | 'ocupado' | 'desconocido'; precio_cents: number };
  type Dns = { tipo: string; nombre: string; valor: string; nota: string };
  type Domain = {
    id: string; order_id: string; dominio: string; modo: 'administrado' | 'propio';
    estado: 'solicitado' | 'pendiente_dns' | 'activo' | 'rechazado';
    anios?: number; precio_cents?: number; dns?: Dns[];
  };

  let tab = $state<'nuevo' | 'propio'>('nuevo');
  let domains = $state<Domain[]>([]);
  let query = $state('');
  let searching = $state(false);
  let results = $state<Result[]>([]);
  let searchError = $state('');
  let chosen = $state<Result | null>(null);
  let holder = $state('');
  let phone = $state('');
  let years = $state(1);
  let own = $state('');
  let busy = $state(false);
  let error = $state('');
  let notice = $state('');
  let copied = $state('');

  const mine = $derived(domains.filter((d) => d.order_id === order.id));
  const siteUrl = $derived(order.slug ? `/?sitio=${order.slug}` : '');

  async function api<T>(path: string, method = 'GET', body?: unknown): Promise<T> {
    const res = await fetch('/api/v1' + path, {
      method,
      credentials: 'same-origin',
      headers: body === undefined ? undefined : { 'Content-Type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const data = res.status === 204 ? null : await res.json().catch(() => null);
    if (!res.ok) throw new Error(data?.message || 'No se pudo completar. Intenta de nuevo.');
    return data as T;
  }

  onMount(async () => {
    holder = ownerName;
    try {
      domains = (await api<{ dominios: Domain[] }>('/cuenta/dominios')).dominios;
    } catch {
      /* sin dominios todavía o sesión vencida: la cuenta lo vuelve a pedir */
    }
  });

  // Búsqueda en vivo: espera a que deje de escribir y cancela la consulta anterior.
  let timer: ReturnType<typeof setTimeout> | undefined;
  let ctrl: AbortController | null = null;
  function onQuery() {
    chosen = null;
    searchError = '';
    clearTimeout(timer);
    ctrl?.abort();
    const q = query.trim();
    if (q.length < 2) {
      results = [];
      searching = false;
      return;
    }
    searching = true;
    timer = setTimeout(async () => {
      ctrl = new AbortController();
      try {
        const res = await fetch(`/api/v1/dominios/disponibles?nombre=${encodeURIComponent(q)}`, { signal: ctrl.signal });
        const data = await res.json();
        if (!res.ok) throw new Error(data?.message || 'No se pudo buscar.');
        results = data.resultados;
      } catch (err) {
        if ((err as Error).name === 'AbortError') return;
        results = [];
        searchError = err instanceof Error ? err.message : 'No se pudo buscar.';
      }
      searching = false;
    }, 450);
  }

  async function submit(body: Record<string, unknown>, ok: string) {
    if (busy) return;
    busy = true;
    error = '';
    notice = '';
    try {
      domains = (await api<{ dominios: Domain[] }>('/cuenta/dominios', 'POST', { order_id: order.id, ...body })).dominios;
      notice = ok;
      chosen = null;
      results = [];
      query = '';
      own = '';
    } catch (err) {
      error = err instanceof Error ? err.message : 'No se pudo guardar.';
    } finally {
      busy = false;
    }
  }

  function requestManaged(e: Event) {
    e.preventDefault();
    if (!chosen) return;
    submit(
      { modo: 'administrado', dominio: chosen.dominio, titular: holder.trim(), telefono: phone.trim(), anios: years },
      `Listo: pedimos ${chosen.dominio}. Te escribimos para el cobro y lo activamos al quedar registrado.`,
    );
  }

  function addOwn(e: Event) {
    e.preventDefault();
    submit({ modo: 'propio', dominio: own.trim() }, 'Agrega estos registros en tu proveedor de dominio y luego pulsa "Verificar".');
  }

  async function act(d: Domain, how: 'verificar' | 'cancelar') {
    if (busy) return;
    busy = true;
    error = '';
    notice = '';
    try {
      const path = how === 'verificar' ? `/cuenta/dominios/${d.id}/verificar` : `/cuenta/dominios/${d.id}`;
      domains = (await api<{ dominios: Domain[] }>(path, how === 'verificar' ? 'POST' : 'DELETE')).dominios;
      notice = how === 'verificar' ? `${d.dominio} quedó conectado. El certificado de seguridad se crea en la primera visita.` : 'Solicitud cancelada.';
    } catch (err) {
      error = err instanceof Error ? err.message : 'No se pudo completar.';
    } finally {
      busy = false;
    }
  }

  function copy(v: string) {
    navigator.clipboard?.writeText(v);
    copied = v;
    setTimeout(() => (copied = ''), 2000);
  }

  const statusLabel: Record<Domain['estado'], string> = {
    solicitado: 'Solicitado: lo estamos registrando',
    pendiente_dns: 'Falta configurar el DNS',
    activo: 'Activo',
    rechazado: 'Rechazado',
  };
</script>

<section class="dom" aria-labelledby="dom-{order.id}">
  <div class="dom-head">
    <span class="dom-ico"><Globe size={20} /></span>
    <div>
      <h3 id="dom-{order.id}">¿Quieres tu propio dominio?</h3>
      <p>
        Hoy tu sitio abre en la dirección de OmniServ{#if siteUrl} (<a href={siteUrl} target="_blank" rel="noopener">ver mi sitio</a>){/if}.
        Ponle uno como <strong>{order.slug || 'tunegocio'}.com.mx</strong>: te lo conseguimos y lo administramos (cobro extra por año) o conectas uno que ya tengas, sin costo.
      </p>
    </div>
  </div>

  {#if mine.length > 0}
    <ul class="list">
      {#each mine as d (d.id)}
        <li>
          <div class="row">
            <strong>{d.dominio}</strong>
            <span class="pill {d.estado}">{statusLabel[d.estado]}</span>
            <span class="mode">{d.modo === 'administrado' ? 'Lo administramos nosotros' : 'Dominio tuyo'}</span>
          </div>
          {#if d.estado === 'activo'}
            <a class="go" href="https://{d.dominio}" target="_blank" rel="noopener">Abrir {d.dominio} <ExternalLink size={13} /></a>
          {:else if d.modo === 'administrado'}
            <p class="small">{d.anios} {d.anios === 1 ? 'año' : 'años'} · {money((d.precio_cents ?? 0) / 100)}. Te contactamos para el cobro; se activa en cuanto el registro lo confirma.</p>
          {:else if d.dns}
            <p class="small">En el panel de tu proveedor (GoDaddy, Namecheap, Akky, Cloudflare…) agrega:</p>
            <div class="dns" role="table" aria-label="Registros DNS para {d.dominio}">
              {#each d.dns as r (r.tipo + r.nombre)}
                <div class="dns-row" role="row">
                  <span role="cell" class="t">{r.tipo}</span>
                  <span role="cell" class="n">{r.nombre}</span>
                  <button role="cell" type="button" class="v" onclick={() => copy(r.valor)} title="Copiar">
                    <span>{r.valor}</span>{#if copied === r.valor}<Check size={13} />{:else}<Copy size={13} />{/if}
                  </button>
                  <span role="cell" class="note">{r.nota}</span>
                </div>
              {/each}
            </div>
          {/if}
          {#if d.estado === 'pendiente_dns' || d.estado === 'solicitado'}
            <div class="acts">
              {#if d.estado === 'pendiente_dns'}
                <button type="button" class="btn-solid" onclick={() => act(d, 'verificar')} disabled={busy}>Ya los agregué, verificar</button>
              {/if}
              <button type="button" class="btn-outline" onclick={() => act(d, 'cancelar')} disabled={busy}>Cancelar</button>
            </div>
          {/if}
        </li>
      {/each}
    </ul>
  {/if}

  <div class="tabs" role="tablist">
    <button type="button" role="tab" aria-selected={tab === 'nuevo'} onclick={() => (tab = 'nuevo')}>Quiero uno nuevo</button>
    <button type="button" role="tab" aria-selected={tab === 'propio'} onclick={() => (tab = 'propio')}>Ya tengo uno</button>
  </div>

  {#if tab === 'nuevo'}
    <label class="search">
      <Search size={16} aria-hidden="true" />
      <span class="sr-only">Nombre para tu dominio</span>
      <input bind:value={query} oninput={onQuery} placeholder="Escribe el nombre, p. ej. {order.slug || 'mitienda'}" maxlength="63" autocomplete="off" />
    </label>
    <p class="hint" aria-live="polite">
      {#if searching}Buscando en el registro de dominios…{:else if searchError}<span class="err">{searchError}</span>{:else if results.length}Resultado en tiempo real. "Disponible" significa que nadie lo ha registrado.{:else}Sin acentos ni espacios; los quitamos por ti.{/if}
    </p>
    {#if results.length}
      <ul class="results">
        {#each results as r (r.dominio)}
          <li class:sel={chosen?.dominio === r.dominio}>
            <span class="st {r.estado}">
              {#if r.estado === 'disponible'}<Check size={14} />{:else if r.estado === 'ocupado'}<X size={14} />{:else}<CircleHelp size={14} />{/if}
            </span>
            <strong>{r.dominio}</strong>
            <span class="state">{r.estado === 'disponible' ? 'Disponible' : r.estado === 'ocupado' ? 'Ocupado' : 'Sin respuesta, intenta luego'}</span>
            <span class="price">{money(r.precio_cents / 100)}/año</span>
            <button type="button" class="pick" disabled={r.estado !== 'disponible'} onclick={() => (chosen = r)}>{chosen?.dominio === r.dominio ? 'Elegido' : 'Elegir'}</button>
          </li>
        {/each}
      </ul>
    {/if}
    {#if chosen}
      <form class="form" onsubmit={requestManaged}>
        <p class="small">Registramos <strong>{chosen.dominio}</strong> a nombre del titular, lo renovamos y configuramos el DNS y el certificado por ti.</p>
        <div class="fields">
          <label>Titular del dominio<input bind:value={holder} required minlength="2" maxlength="80" autocomplete="name" /></label>
          <label>Teléfono<input bind:value={phone} required inputmode="tel" autocomplete="tel" placeholder="55 1234 5678" /></label>
          <label>Años
            <select bind:value={years}>
              {#each [1, 2, 3] as y (y)}<option value={y}>{y} {y === 1 ? 'año' : 'años'} · {money((chosen.precio_cents * y) / 100)}</option>{/each}
            </select>
          </label>
        </div>
        <button class="btn-solid" type="submit" disabled={busy}>{busy ? 'Enviando…' : `Solicitar ${chosen.dominio}`}</button>
      </form>
    {/if}
  {:else}
    <form class="form" onsubmit={addOwn}>
      <label>Tu dominio<input bind:value={own} required placeholder="mitienda.com.mx" autocomplete="off" /></label>
      <p class="small">Te damos los registros DNS para apuntarlo a tu sitio y comprobar que es tuyo. Sin costo.</p>
      <button class="btn-solid" type="submit" disabled={busy}>{busy ? 'Guardando…' : 'Conectar mi dominio'}</button>
    </form>
  {/if}
  {#if error}<p class="err" role="alert">{error}</p>{/if}
  {#if notice}<p class="ok" role="status">{notice}</p>{/if}
</section>

<style>
  .dom { margin-top: 24px; padding: 18px 20px; border: 1px dashed var(--line-2); border-radius: var(--r); background: var(--surface); }
  .dom-head { display: flex; gap: 12px; align-items: flex-start; }
  .dom-ico { display: grid; place-items: center; width: 38px; height: 38px; border-radius: 10px; background: var(--t-blue-bg); color: var(--t-blue); flex: none; }
  h3 { margin: 0 0 4px; font-size: 17px; }
  .dom-head p { margin: 0; font-size: 13.5px; color: var(--ink-2); line-height: 1.5; }
  .dom-head a { color: var(--accent); }
  .small { font-size: 13px; color: var(--ink-2); margin: 6px 0; line-height: 1.45; }
  .hint { font-size: 12.5px; color: var(--ink-3); margin: 6px 0 0; min-height: 18px; }
  .err { color: #b91c1c; font-size: 13px; font-weight: 600; }
  .ok { color: var(--t-green); font-size: 13px; font-weight: 600; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }

  .list { list-style: none; padding: 0; margin: 14px 0 0; display: grid; gap: 10px; }
  .list > li { padding: 12px 14px; border: 1px solid var(--line); border-radius: 10px; }
  .row { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
  .mode { font-size: 12px; color: var(--ink-3); margin-left: auto; }
  .pill { font-size: 11.5px; font-weight: 700; padding: 2px 9px; border-radius: 999px; background: var(--t-amber-bg); color: var(--t-amber); }
  .pill.activo { background: var(--t-green-bg); color: var(--t-green); }
  .pill.rechazado { background: #fef2f2; color: #b91c1c; }
  .go { display: inline-flex; align-items: center; gap: 4px; margin-top: 6px; font-size: 13px; font-weight: 700; color: var(--accent); }
  .dns { display: grid; gap: 6px; margin-top: 6px; }
  .dns-row { display: grid; grid-template-columns: 56px minmax(0, 1.2fr) minmax(0, 1.4fr); gap: 4px 10px; align-items: center; font-size: 12.5px; padding: 8px 10px; background: var(--hover); border-radius: 8px; }
  .dns-row .t { font-weight: 800; }
  .dns-row .n { font-family: var(--font-mono, monospace); overflow-wrap: anywhere; }
  .dns-row .v { display: inline-flex; align-items: center; gap: 6px; justify-content: space-between; font: inherit; font-family: var(--font-mono, monospace); background: var(--surface); border: 1px solid var(--line-2); border-radius: 6px; padding: 4px 8px; cursor: pointer; color: var(--ink); min-width: 0; }
  .dns-row .v span { overflow-wrap: anywhere; text-align: left; }
  .dns-row .note { grid-column: 2 / -1; color: var(--ink-3); font-size: 12px; }
  .acts { display: flex; gap: 8px; margin-top: 10px; flex-wrap: wrap; }
  .acts :global(button) { font-size: 13px; padding: 8px 12px; }

  .tabs { display: inline-flex; gap: 4px; margin: 16px 0 10px; padding: 3px; border-radius: 10px; background: var(--hover); }
  .tabs button { font: inherit; font-size: 13px; font-weight: 700; border: 0; background: none; padding: 7px 12px; border-radius: 8px; color: var(--ink-2); cursor: pointer; }
  .tabs button[aria-selected='true'] { background: var(--surface); color: var(--ink); box-shadow: 0 1px 2px rgba(15, 23, 42, 0.12); }
  .search { display: flex; align-items: center; gap: 8px; padding: 0 12px; border: 1px solid var(--line-2); border-radius: 10px; background: var(--surface); }
  .search input { flex: 1; border: 0; outline: 0; font: inherit; font-size: 15px; padding: 11px 0; background: none; color: var(--ink); min-width: 0; }
  .search:focus-within { outline: 2px solid var(--accent); outline-offset: 1px; }
  .results { list-style: none; padding: 0; margin: 10px 0 0; display: grid; gap: 6px; }
  .results li { display: grid; grid-template-columns: 22px minmax(0, 1fr) auto auto auto; align-items: center; gap: 10px; padding: 9px 12px; border: 1px solid var(--line); border-radius: 10px; font-size: 14px; }
  .results li.sel { border-color: var(--ink); }
  .results strong { overflow-wrap: anywhere; }
  .st { display: grid; place-items: center; width: 22px; height: 22px; border-radius: 50%; }
  .st.disponible { background: var(--t-green-bg); color: var(--t-green); }
  .st.ocupado { background: #fef2f2; color: #b91c1c; }
  .st.desconocido { background: var(--hover); color: var(--ink-3); }
  .state { font-size: 12.5px; color: var(--ink-2); }
  .price { font-family: var(--font-mono, monospace); font-size: 13px; }
  .pick { font: inherit; font-size: 12.5px; font-weight: 700; padding: 6px 12px; border-radius: 8px; border: 1px solid var(--ink); background: var(--surface); color: var(--ink); cursor: pointer; }
  .pick:disabled { opacity: 0.35; cursor: not-allowed; border-color: var(--line-2); }
  .form { display: grid; gap: 8px; margin-top: 12px; }
  .fields { display: grid; gap: 10px; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); }
  .form label { display: grid; gap: 4px; font-size: 12px; font-weight: 800; text-transform: uppercase; letter-spacing: 0.04em; color: var(--ink-2); }
  .form input, .form select { font: inherit; font-size: 14px; text-transform: none; letter-spacing: 0; font-weight: 400; padding: 10px 11px; border: 1px solid var(--line-2); border-radius: 10px; background: var(--surface); color: var(--ink); }
  .form :global(.btn-solid) { justify-self: start; }
  @media (max-width: 560px) {
    .results li { grid-template-columns: 22px minmax(0, 1fr) auto; }
    .results .state { display: none; }
    .results .pick { grid-column: 2 / -1; justify-self: start; }
    .dns-row { grid-template-columns: 48px minmax(0, 1fr); }
    .dns-row .v { grid-column: 1 / -1; }
    .dns-row .note { grid-column: 1 / -1; }
  }
</style>
