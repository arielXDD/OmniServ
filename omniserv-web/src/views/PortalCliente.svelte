<script lang="ts">
  import { ArrowLeft, X, Download, ChevronRight, Search } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  // Plantilla "Portal del cliente": compras, monedero de puntos, facturas CFDI y datos fiscales.
  // Cliente y movimientos de ejemplo; el RFC es el genérico del SAT para público en general.
  interface Props { tenantName?: string; onBack?: () => void; onClosePortal?: () => void }
  let { tenantName = 'Ferretería La Paloma', onBack, onClosePortal }: Props = $props();
  const handleExit = () => (onBack ? onBack() : onClosePortal?.());

  const featureCatalog = [
    { id: 'metricas', label: 'Resumen de la cuenta' },
    { id: 'facturacion', label: 'Pestaña de facturas CFDI' },
    { id: 'puntos', label: 'Pestaña de monedero y puntos' },
    { id: 'perfil', label: 'Pestaña de datos fiscales' },
  ];
  const storageKey = 'omniserv.plantilla.portal-cliente';
  const defaultLook: Look = {
    font: 'sans', palette: 'omniserv', ink: '#18181b', paper: '#f4f4f1', accent: '#18181b',
    radius: 10, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: tenantName, tagline: 'Tu cuenta',
    logo: '', cover: '',
    features: { metricas: true, facturacion: true, puntos: true, perfil: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  const client = {
    name: 'Mariana Ortiz', since: 'marzo de 2024', email: 'mariana@cliente.example',
    rfc: 'XAXX010101000', regime: '616 · Sin obligaciones fiscales', use: 'G03 · Gastos en general', zip: 'Narvarte, CDMX',
    points: 3450, pointValue: 0.1,
  };
  type Ticket = { id: string; date: string; branch: string; pay: string; total: number; invoice: string | null; points: number; items: { name: string; qty: number; price: number }[] };
  const tickets: Ticket[] = [
    { id: 'T-0984', date: '18 nov 2026', branch: 'Centro', pay: 'Tarjeta ···· 4920', total: 1478, invoice: '9F8B2C4E', points: 74, items: [{ name: 'Juego de llaves combinadas, 12 piezas', qty: 1, price: 640 }, { name: 'Pinza de electricista 8"', qty: 2, price: 189 }, { name: 'Lámpara LED de techo 18 W', qty: 1, price: 249 }, { name: 'Manguera flexible 40 cm', qty: 3, price: 68 }] },
    { id: 'T-0912', date: '2 nov 2026', branch: 'Norte', pay: 'Efectivo', total: 1290, invoice: '3A1C9D88', points: 64, items: [{ name: 'Juego de herramienta mixto, 48 piezas', qty: 1, price: 1290 }] },
    { id: 'T-0845', date: '20 oct 2026', branch: 'Tienda en línea', pay: 'Transferencia', total: 498, invoice: null, points: 25, items: [{ name: 'Lámpara LED de techo 18 W', qty: 2, price: 249 }] },
    { id: 'T-0730', date: '14 sep 2026', branch: 'Sur', pay: 'Tarjeta ···· 8114', total: 340, invoice: 'C78F90A1', points: 17, items: [{ name: 'Manguera flexible 40 cm', qty: 5, price: 68 }] },
  ];
  const moves = [
    { date: '18 nov', concept: 'Compra T-0984', pts: 74 },
    { date: '10 nov', concept: 'Canje en tienda en línea', pts: -500 },
    { date: '2 nov', concept: 'Compra T-0912', pts: 64 },
    { date: '1 ago', concept: 'Regalo de aniversario', pts: 1000 },
  ];
  const peso = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN' });

  type Tab = 'compras' | 'puntos' | 'facturas' | 'perfil';
  const tabs = $derived(([
    ['compras', 'Compras', true], ['puntos', 'Monedero', on('puntos')], ['facturas', 'Facturas', on('facturacion')], ['perfil', 'Datos fiscales', on('perfil')],
  ] as [Tab, string, boolean][]).filter((t) => t[2]));
  let tab = $state<Tab>('compras');
  let query = $state('');
  let detail = $state<Ticket | null>(null);
  let toast = $state('');
  let requested = $state<string[]>([]);

  const spent = tickets.reduce((s, t) => s + t.total, 0);
  const pending = $derived(tickets.filter((t) => !t.invoice && !requested.includes(t.id)).length);
  const shown = $derived(tickets.filter((t) => {
    const q = query.trim().toLowerCase();
    return !q || t.id.toLowerCase().includes(q) || t.items.some((i) => i.name.toLowerCase().includes(q));
  }));

  function say(msg: string) {
    toast = msg;
    setTimeout(() => (toast = ''), 2600);
  }
  function requestInvoice(id: string) {
    requested = [...requested, id];
    say(`Pedimos la factura de ${id}. Llega a ${client.email} en unos minutos.`);
  }
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Instrument+Sans:wght@400;500;600;700&display=swap" />
</svelte:head>

<div class="cuenta" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar portal del cliente" />

  {#if onBack || onClosePortal}
    <div class="demo">
      <button type="button" onclick={handleExit}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
      <span>Plantilla de ejemplo · Portal del cliente</span>
    </div>
  {/if}

  <header class="nav">
    <div class="wrap nav-row">
      <span class="brand">{#if look.logo}<img src={look.logo} alt="" class="brand-logo" />{/if}{look.businessName || tenantName}</span>
      <span class="who"><span class="avatar" aria-hidden="true">MO</span>{client.name}</span>
    </div>
  </header>

  <main class="wrap">
    <div class="head">
      <p class="eyebrow">{look.tagline} · cliente desde {client.since}</p>
      <h1>Hola, Mariana.</h1>
    </div>

    {#if on('metricas')}
      <dl class="stats">
        <div><dt>Puntos</dt><dd>{client.points.toLocaleString('es-MX')}<small>valen {peso(client.points * client.pointValue)}</small></dd></div>
        <div><dt>Compras este año</dt><dd>{tickets.length}<small>{peso(spent)}</small></dd></div>
        <div><dt>Facturas por pedir</dt><dd>{pending}<small>{pending ? 'Tienes 30 días para pedirlas' : 'Todo facturado'}</small></dd></div>
      </dl>
    {/if}

    <div class="layout">
      <nav class="side" aria-label="Secciones de la cuenta">
        {#each tabs as [id, label] (id)}
          <button type="button" aria-current={tab === id ? 'page' : undefined} onclick={() => (tab = id)}>{label}</button>
        {/each}
      </nav>

      <section class="panel" aria-live="polite">
        {#if tab === 'compras'}
          <div class="panel-head">
            <h2>Compras</h2>
            <label class="search"><Search size={16} aria-hidden="true" /><span class="sr-only">Buscar compra</span><input type="search" bind:value={query} placeholder="Folio o artículo" /></label>
          </div>
          <ul class="tickets">
            {#each shown as t (t.id)}
              <li>
                <button type="button" class="ticket" onclick={() => (detail = t)}>
                  <span class="t-date">{t.date}</span>
                  <span class="t-main"><strong>{t.items[0].name}{t.items.length > 1 ? ` y ${t.items.length - 1} más` : ''}</strong><small>{t.id} · {t.branch}</small></span>
                  <span class="t-total">{peso(t.total)}</span>
                  <ChevronRight size={18} aria-hidden="true" />
                </button>
              </li>
            {/each}
          </ul>
          {#if shown.length === 0}<p class="empty">Ninguna compra coincide.</p>{/if}
        {:else if tab === 'puntos'}
          <h2>Monedero</h2>
          <div class="wallet">
            <p class="w-points">{client.points.toLocaleString('es-MX')} <small>puntos</small></p>
            <p class="w-note">Cada 10 puntos valen $1 en cualquier sucursal o en la tienda en línea. Ganas 5 puntos por cada $100.</p>
          </div>
          <ul class="moves">
            {#each moves as m (m.concept)}
              <li><span class="m-date">{m.date}</span><span class="m-concept">{m.concept}</span><span class="m-pts" class:neg={m.pts < 0}>{m.pts > 0 ? '+' : ''}{m.pts.toLocaleString('es-MX')}</span></li>
            {/each}
          </ul>
        {:else if tab === 'facturas'}
          <h2>Facturas</h2>
          <ul class="invoices">
            {#each tickets as t (t.id)}
              <li>
                <span class="t-main"><strong>{t.id} · {peso(t.total)}</strong><small>{t.date} · {t.branch}</small></span>
                {#if t.invoice}
                  <span class="inv-actions">
                    <button type="button" class="chip" onclick={() => say(`Descargando PDF de ${t.id}`)}><Download size={14} aria-hidden="true" /> PDF</button>
                    <button type="button" class="chip" onclick={() => say(`Descargando XML de ${t.id}`)}><Download size={14} aria-hidden="true" /> XML</button>
                  </span>
                {:else if requested.includes(t.id)}
                  <span class="status">Solicitada</span>
                {:else}
                  <button type="button" class="btn" onclick={() => requestInvoice(t.id)}>Pedir factura</button>
                {/if}
              </li>
            {/each}
          </ul>
        {:else}
          <h2>Datos fiscales</h2>
          <dl class="fiscal">
            <div><dt>Nombre o razón social</dt><dd>{client.name}</dd></div>
            <div><dt>RFC</dt><dd class="mono">{client.rfc}</dd></div>
            <div><dt>Régimen fiscal</dt><dd>{client.regime}</dd></div>
            <div><dt>Uso del CFDI</dt><dd>{client.use}</dd></div>
            <div><dt>Domicilio fiscal</dt><dd>{client.zip}</dd></div>
            <div><dt>Correo para facturas</dt><dd>{client.email}</dd></div>
          </dl>
          <button type="button" class="btn ghost" onclick={() => say('Te enviamos un enlace para actualizar tus datos.')}>Actualizar datos</button>
        {/if}
      </section>
    </div>
  </main>

  <footer class="foot"><div class="wrap">{look.businessName || tenantName}</div></footer>

  {#if detail}
    <div class="overlay" role="presentation" onclick={() => (detail = null)}>
      <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_noninteractive_element_interactions -->
      <div class="dialog" role="dialog" aria-modal="true" aria-labelledby="tk-t" tabindex="-1" onclick={(e) => e.stopPropagation()}>
        <button type="button" class="close" onclick={() => (detail = null)} aria-label="Cerrar"><X size={20} /></button>
        <p class="eyebrow">{detail.date} · {detail.branch}</p>
        <h2 id="tk-t">Ticket {detail.id}</h2>
        <ul class="items">
          {#each detail.items as it (it.name)}<li><span>{it.qty} × {it.name}</span><span>{peso(it.qty * it.price)}</span></li>{/each}
        </ul>
        <p class="sumline"><span>Pagado con {detail.pay}</span><strong>{peso(detail.total)}</strong></p>
        <p class="earned">Ganaste {detail.points} puntos con esta compra.</p>
      </div>
    </div>
  {/if}
  {#if toast}<div class="toast" role="status">{toast}</div>{/if}
</div>

<style>
  .cuenta { --sans: 'Instrument Sans', system-ui, sans-serif; --soft: color-mix(in srgb, var(--ink) 5%, var(--paper)); min-height: 100vh; background: var(--paper); color: var(--ink); font-family: var(--sans); font-size: 16px; }
  .wrap { width: min(1120px, 100% - 64px); margin-inline: auto; }
  h1, h2 { margin: 0; font-weight: 600; letter-spacing: -0.03em; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; }
  :is(button, input):focus-visible { outline: 2px solid var(--ink); outline-offset: 3px; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover { background: #333; }

  .nav { border-bottom: 1px solid var(--line); background: var(--surface); }
  .nav-row { display: flex; align-items: center; justify-content: space-between; min-height: 64px; }
  .brand { display: inline-flex; align-items: center; gap: 10px; font-weight: 700; font-size: 1.1rem; letter-spacing: -0.02em; }
  .brand-logo { width: 30px; height: 30px; border-radius: 6px; object-fit: cover; }
  .who { display: inline-flex; align-items: center; gap: 10px; font-size: 0.92rem; color: var(--muted); }
  .avatar { display: grid; place-items: center; width: 34px; height: 34px; border-radius: 999px; background: #e3d9c9; color: #4a3a22; font-weight: 600; font-size: 0.8rem; }

  .head { padding: 48px 0 28px; animation: rise 600ms cubic-bezier(0.2, 0.7, 0.2, 1) both; }
  .eyebrow { margin: 0 0 10px; font-size: 0.9rem; color: var(--muted); }
  h1 { font-size: clamp(2.4rem, 5vw, 3.8rem); line-height: 1; }
  @keyframes rise { from { opacity: 0; transform: translateY(12px); } to { opacity: 1; transform: none; } }

  .stats { display: grid; grid-template-columns: repeat(3, 1fr); margin: 0 0 40px; background: var(--surface); border: 1px solid var(--line); border-radius: var(--radius); }
  .stats div { padding: 22px 24px; }
  .stats div + div { border-left: 1px solid var(--line); }
  .stats dt { font-size: 0.88rem; color: var(--muted); }
  .stats dd { display: flex; flex-direction: column; margin: 6px 0 0; font-size: 2.2rem; font-weight: 600; letter-spacing: -0.03em; font-variant-numeric: tabular-nums; }
  .stats small { font-size: 0.88rem; font-weight: 400; letter-spacing: 0; color: var(--muted); }

  .layout { display: grid; grid-template-columns: 220px minmax(0, 1fr); gap: 40px; align-items: start; padding-bottom: 88px; }
  .side { position: sticky; top: 24px; display: flex; flex-direction: column; gap: 2px; }
  .side button { min-height: 44px; padding: 0 14px; border: 0; border-radius: var(--radius); background: transparent; color: var(--muted); font: 500 0.98rem var(--sans); text-align: left; cursor: pointer; transition: background-color 150ms, color 150ms; }
  .side button:hover { color: var(--ink); background: var(--soft); }
  .side button[aria-current='page'] { background: var(--surface); color: var(--ink); box-shadow: inset 0 0 0 1px var(--line); }

  .panel { min-width: 0; padding: 28px; background: var(--surface); border: 1px solid var(--line); border-radius: var(--radius); }
  .panel h2 { font-size: 1.6rem; margin-bottom: 18px; }
  .panel-head { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 12px; margin-bottom: 10px; }
  .panel-head h2 { margin: 0; }
  .search { display: flex; align-items: center; gap: 8px; min-height: 44px; padding: 0 12px; border: 1px solid var(--line); border-radius: var(--radius); color: var(--muted); }
  .search:focus-within { border-color: var(--ink); }
  .search input { width: 180px; min-height: 40px; padding: 0; border: 0; outline: 0; box-shadow: none; background: transparent; font: inherit; font-size: 16px; color: var(--ink); }
  .empty { color: var(--muted); }

  .tickets, .invoices, .moves, .items { list-style: none; margin: 0; padding: 0; }
  .ticket { display: grid; grid-template-columns: 110px minmax(0, 1fr) auto 20px; align-items: center; gap: 16px; width: 100%; min-height: 72px; padding: 14px 8px; border: 0; border-bottom: 1px solid var(--line); background: transparent; color: var(--ink); font: inherit; text-align: left; cursor: pointer; transition: background-color 150ms; }
  .ticket:hover { background: var(--soft); }
  .t-date { font-size: 0.88rem; color: var(--muted); }
  .t-main { display: flex; flex-direction: column; gap: 2px; min-width: 0; }
  .t-main strong { font-weight: 600; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .t-main small { font-size: 0.85rem; color: var(--muted); }
  .t-total { font-weight: 600; font-variant-numeric: tabular-nums; }
  .ticket :global(svg) { color: var(--muted); transition: transform 180ms; }
  .ticket:hover :global(svg) { transform: translateX(3px); }

  .wallet { padding: 24px; border-radius: var(--radius); background: #1e3a2c; color: #eef4ee; }
  .w-points { margin: 0; font-size: 3rem; font-weight: 600; letter-spacing: -0.04em; font-variant-numeric: tabular-nums; }
  .w-points small { font-size: 1rem; font-weight: 500; letter-spacing: 0; opacity: 0.8; }
  .w-note { margin: 8px 0 0; max-width: 40ch; line-height: 1.5; opacity: 0.85; }
  .moves { margin-top: 18px; }
  .moves li { display: grid; grid-template-columns: 70px 1fr auto; gap: 12px; padding: 14px 4px; border-bottom: 1px solid var(--line); }
  .m-date { color: var(--muted); font-size: 0.9rem; }
  .m-pts { font-weight: 600; color: #1e6b3e; font-variant-numeric: tabular-nums; }
  .m-pts.neg { color: var(--muted); }

  .invoices li { display: flex; justify-content: space-between; align-items: center; gap: 16px; padding: 14px 4px; border-bottom: 1px solid var(--line); }
  .inv-actions { display: flex; gap: 6px; }
  .chip { display: inline-flex; align-items: center; gap: 6px; min-height: 40px; padding: 0 12px; border: 1px solid var(--line); border-radius: 999px; background: transparent; color: var(--ink); font: 500 0.88rem var(--sans); cursor: pointer; transition: border-color 150ms; }
  .chip:hover { border-color: var(--ink); }
  .status { font-size: 0.88rem; color: #7a5300; background: #fdf1c9; padding: 6px 12px; border-radius: 999px; }

  .fiscal { margin: 0 0 20px; }
  .fiscal div { display: grid; grid-template-columns: 220px 1fr; gap: 16px; padding: 14px 0; border-bottom: 1px solid var(--line); }
  .fiscal dt { color: var(--muted); }
  .fiscal dd { margin: 0; font-weight: 500; }
  .mono { font-family: ui-monospace, monospace; }

  .btn { display: inline-flex; align-items: center; justify-content: center; min-height: 44px; padding: 0 18px; border: 1px solid var(--btn-bg); border-radius: 999px; background: var(--btn-bg); color: var(--btn-fg); font: 600 0.92rem var(--sans); cursor: pointer; transition: opacity 150ms, transform 120ms; }
  .btn:hover { opacity: 0.86; }
  .btn:active { transform: translateY(1px); }
  .btn.ghost { background: transparent; color: var(--ink); border-color: var(--line); }

  .foot { padding: 28px 0; border-top: 1px solid var(--line); font-size: 0.85rem; color: var(--muted); }

  .overlay { position: fixed; inset: 0; z-index: 60; display: grid; place-items: center; padding: 20px; background: rgba(15, 15, 17, 0.45); }
  .dialog { position: relative; width: min(480px, 100%); max-height: calc(100vh - 40px); overflow: auto; padding: 30px; background: var(--surface); border-radius: calc(var(--radius) + 6px); box-shadow: 0 30px 80px -30px rgba(0, 0, 0, 0.5); }
  .dialog h2 { font-size: 1.8rem; }
  .close { position: absolute; top: 14px; right: 14px; display: grid; place-items: center; width: 44px; height: 44px; border: 0; border-radius: 999px; background: transparent; color: var(--ink); cursor: pointer; }
  .close:hover { background: var(--soft); }
  .items { margin: 18px 0 0; border-top: 1px solid var(--ink); }
  .items li { display: flex; justify-content: space-between; gap: 16px; padding: 12px 0; border-bottom: 1px solid var(--line); font-size: 0.95rem; }
  .items li span:last-child { font-variant-numeric: tabular-nums; white-space: nowrap; }
  .sumline { display: flex; justify-content: space-between; align-items: baseline; margin: 16px 0 0; color: var(--muted); }
  .sumline strong { color: var(--ink); font-size: 1.5rem; letter-spacing: -0.02em; }
  .earned { margin: 10px 0 0; color: #1e6b3e; font-size: 0.92rem; }
  .toast { position: fixed; left: 50%; bottom: 24px; z-index: 70; transform: translateX(-50%); max-width: calc(100% - 32px); padding: 12px 18px; border-radius: 999px; background: var(--ink); color: var(--paper); font-size: 0.92rem; }

  @media (max-width: 860px) {
    .wrap { width: calc(100% - 40px); }
    .layout { grid-template-columns: minmax(0, 1fr); gap: 16px; }
    .side { position: static; flex-direction: row; overflow-x: auto; }
    .side button { white-space: nowrap; }
  }
  @media (max-width: 560px) {
    .wrap { width: calc(100% - 32px); }
    .demo span, .who { display: none; }
    .stats { grid-template-columns: 1fr; }
    .stats div + div { border-left: 0; border-top: 1px solid var(--line); }
    .panel { padding: 18px; }
    .ticket { grid-template-columns: minmax(0, 1fr) auto; }
    .t-date, .ticket :global(svg) { display: none; }
    .invoices li { flex-direction: column; align-items: flex-start; }
    .fiscal div { grid-template-columns: 1fr; gap: 2px; }
    .search, .search input { width: 100%; }
  }
  @media (prefers-reduced-motion: reduce) {
    .head { animation: none; }
    .ticket, .side button, .btn, .chip { transition: none; }
  }
</style>
