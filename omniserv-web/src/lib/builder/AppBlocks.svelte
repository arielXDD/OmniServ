<script lang="ts">
  import { num, peso, csv, type Block } from './model';
  import { getSiteSlug } from './context';
  import { sendRequest, type RequestKind } from './api';

  // Lógica de los bloques funcionales del editor: tienda, reservas, existencias, cotizador y pedido en mesa.
  // En el sitio publicado (hay slug) cada confirmación se manda al negocio como solicitud;
  // en el editor y la galería solo se muestra una confirmación de ejemplo.
  let { block, editing = false }: { block: Block; editing?: boolean } = $props();
  const d = $derived(block.data);
  const slug = getSiteSlug();
  let sendingReq = $state(false);
  // Manda la solicitud al negocio (sitio publicado) o devuelve un folio de ejemplo.
  async function deliver(kind: RequestKind, name: string, contact: string, message: string, payload: Record<string, unknown>, demo: string): Promise<string> {
    if (!slug) return demo;
    sendingReq = true;
    try { return (await sendRequest(slug, { kind, name, contact, message, payload })).folio; }
    finally { sendingReq = false; }
  }
  const items = $derived((d.items ?? []) as Record<string, string>[]);

  // ── Tienda ────────────────────────────────────────────────────────────────
  let cart = $state<Record<number, number>>({});
  let checkout = $state(false);
  let buyer = $state('');
  let phone = $state('');
  let done = $state('');
  let err = $state('');
  const cartCount = $derived(Object.values(cart).reduce((s, n) => s + n, 0));
  const cartTotal = $derived(Object.entries(cart).reduce((s, [i, n]) => s + num(items[+i]?.price) * n, 0));
  const addTo = (i: number) => { cart = { ...cart, [i]: (cart[i] ?? 0) + 1 }; done = ''; };
  const step = (i: number, k: number) => { const n = (cart[i] ?? 0) + k; const c = { ...cart }; if (n <= 0) delete c[i]; else c[i] = n; cart = c; };
  async function confirmShop(e: SubmitEvent) {
    e.preventDefault();
    err = buyer.trim().length < 2 || phone.replace(/\D/g, '').length < 10 ? 'Escribe tu nombre y un teléfono de 10 dígitos.' : '';
    if (err || sendingReq) return;
    const lines = Object.entries(cart).map(([i, n]) => ({ producto: items[+i]?.name, cantidad: n, precio: items[+i]?.price }));
    try {
      const folio = await deliver(d.mode === 'apartado' ? 'apartado' : 'pedido', buyer.trim(), phone.trim(), '', { lineas: lines, total: cartTotal }, String(4800 + cartCount * 7));
      done = `${d.mode === 'apartado' ? 'Código' : 'Folio'} ${folio}`;
      cart = {}; checkout = false;
    } catch (x) { err = (x as Error).message; }
  }

  // ── Reservas ──────────────────────────────────────────────────────────────
  let svc = $state(0);
  let who = $state(0);
  let day = $state(0);
  let time = $state('');
  let bName = $state('');
  let bPhone = $state('');
  let booked = $state('');
  let bErr = $state('');
  const days = Array.from({ length: 10 }, (_, i) => { const x = new Date(); x.setDate(x.getDate() + i); return x; });
  const isClosed = (x: Date) => d.closed !== '-1' && x.getDay() === Number(d.closed);
  const busy = (dIdx: number, t: string) => (dIdx * 7 + csv(d.times).indexOf(t) * 3) % 5 === 0;
  async function book(e: SubmitEvent) {
    e.preventDefault();
    bErr = !time ? 'Elige una hora.' : bName.trim().length < 2 || bPhone.replace(/\D/g, '').length < 10 ? 'Escribe tu nombre y WhatsApp de 10 dígitos.' : '';
    if (bErr || sendingReq) return;
    const when = `${days[day].toLocaleDateString('es-MX', { weekday: 'long', day: 'numeric', month: 'long' })} a las ${time}`;
    try {
      await deliver('reserva', bName.trim(), bPhone.trim(), '', { servicio: items[svc]?.name, con: csv(d.staff)[who] ?? '', fecha: days[day].toISOString().slice(0, 10), hora: time }, '');
      booked = when;
    } catch (x) { bErr = (x as Error).message; }
  }

  // ── Existencias ───────────────────────────────────────────────────────────
  let q = $state('');
  let branch = $state(-1);
  const branches = $derived(csv(d.branches));
  const stockOf = (it: Record<string, string>) => csv(it.stock).map(Number);
  const here = (it: Record<string, string>) => (branch < 0 ? stockOf(it).reduce((s, n) => s + (n || 0), 0) : stockOf(it)[branch] ?? 0);
  const found = $derived(items.filter((it) => !q.trim() || `${it.name} ${it.code}`.toLowerCase().includes(q.trim().toLowerCase())));

  // ── Cotizador por volumen ─────────────────────────────────────────────────
  let boxes = $state<Record<number, number>>({});
  let rfc = $state('');
  let mail = $state('');
  let quoted = $state('');
  let qErr = $state('');
  const tiersOf = (it: Record<string, string>) => csv(it.tiers).map((t) => { const [a, b] = t.split(':'); return { min: num(a), price: num(b) }; }).filter((t) => t.min > 0);
  const unit = (it: Record<string, string>, qty: number) => { const ts = tiersOf(it); return [...ts].reverse().find((t) => qty >= t.min)?.price ?? ts[0]?.price ?? 0; };
  const qtyOf = (i: number) => (boxes[i] ?? 0) * Math.max(1, num(items[i]?.pack));
  const quoteTotal = $derived(items.reduce((s, it, i) => s + unit(it, qtyOf(i)) * qtyOf(i), 0));
  function sendQuote(e: SubmitEvent) {
    e.preventDefault();
    qErr = !quoteTotal ? 'Agrega al menos una caja.' : !/^[A-ZÑ&]{3,4}\d{6}[A-Z\d]{3}$/i.test(rfc.trim()) ? 'Escribe un RFC válido.' : !/^\S+@\S+\.\S+$/.test(mail.trim()) ? 'Escribe un correo válido.' : '';
    if (qErr || sendingReq) return;
    const lines = items.map((it, i) => ({ sku: it.sku, producto: it.name, piezas: qtyOf(i), unitario: unit(it, qtyOf(i)) })).filter((l) => l.piezas > 0);
    deliver('cotizacion', rfc.trim().toUpperCase(), mail.trim(), '', { lineas: lines, subtotal: quoteTotal }, String(2400 + Object.values(boxes).reduce((s, n) => s + n, 0)))
      .then((folio) => (quoted = `COT-${folio}`))
      .catch((x) => (qErr = (x as Error).message));
  }

  // ── Pedido en mesa ────────────────────────────────────────────────────────
  let order = $state<Record<number, number>>({});
  let sentKitchen = $state('');
  const cats = $derived([...new Set(items.map((it) => it.cat || 'Otros'))]);
  const orderCount = $derived(Object.values(order).reduce((s, n) => s + n, 0));
  const orderTotal = $derived(Object.entries(order).reduce((s, [i, n]) => s + num(items[+i]?.price) * n, 0));
  const addDish = (i: number) => { order = { ...order, [i]: (order[i] ?? 0) + 1 }; sentKitchen = ''; };
  let orderErr = $state('');
  async function sendOrder() {
    orderErr = '';
    const lines = Object.entries(order).map(([i, n]) => ({ platillo: items[+i]?.name, cantidad: n }));
    try {
      const folio = await deliver('pedido', d.table || 'Mesa', 'En el local', '', { mesa: d.table, lineas: lines, total: orderTotal }, '');
      sentKitchen = `${d.table}: pagas al final con tu mesero.${folio ? ` Folio ${folio}.` : ''}`;
      order = {};
    } catch (x) { orderErr = (x as Error).message; }
  }
</script>

<div class="app" class:editing>
  {#if block.type === 'shop'}
    {#if done}<p class="ok" role="status"><strong>{done}.</strong> {d.done}</p>{/if}
    <ul class="shop">
      {#each items as it, i (i)}
        <li>
          {#if it.image}<figure class="ph"><img src={it.image} alt="" loading="lazy" /></figure>
          {:else}<div class="ph label"><span>{it.name}</span></div>{/if}
          <div class="row"><span class="nm">{it.name}{#if it.note}<small>{it.note}</small>{/if}</span><span class="pr">{it.price}</span></div>
          {#if cart[i]}
            <div class="stepper"><button type="button" onclick={() => step(i, -1)} aria-label="Quitar uno">−</button><output>{cart[i]}</output><button type="button" onclick={() => step(i, 1)} aria-label="Sumar uno">+</button></div>
          {:else}
            <button type="button" class="btn ghost" onclick={() => addTo(i)}>{d.mode === 'apartado' ? 'Apartar' : 'Agregar'}</button>
          {/if}
        </li>
      {/each}
    </ul>
    {#if cartCount}
      <div class="bar">
        <span>{cartCount} {cartCount === 1 ? 'artículo' : 'artículos'} · <strong>{peso(cartTotal)}</strong></span>
        <button type="button" class="btn" onclick={() => (checkout = !checkout)}>{checkout ? 'Seguir viendo' : d.mode === 'apartado' ? 'Apartar' : 'Pagar'}</button>
      </div>
      {#if checkout}
        <form class="form" onsubmit={confirmShop} novalidate>
          <label><span>Nombre</span><input bind:value={buyer} autocomplete="name" /></label>
          <label><span>Teléfono</span><input type="tel" bind:value={phone} autocomplete="tel" /></label>
          {#if err}<p class="err full">{err}</p>{/if}
          <button class="btn full" type="submit">{d.mode === 'apartado' ? 'Confirmar apartado' : 'Confirmar pedido'} · {peso(cartTotal)}</button>
        </form>
      {/if}
    {/if}

  {:else if block.type === 'booking'}
    {#if booked}
      <div class="ok big" role="status"><strong>Cita apartada.</strong> {items[svc]?.name} el {booked}. Te confirmamos por WhatsApp.<button type="button" class="link" onclick={() => { booked = ''; time = ''; }}>Apartar otra</button></div>
    {:else}
      <form class="book" onsubmit={book} novalidate>
        <div class="chips col">
          {#each items as it, i (i)}
            <button type="button" class="opt" aria-pressed={svc === i} onclick={() => (svc = i)}><span>{it.name}<small>{it.minutes}</small></span><b>{it.price}</b></button>
          {/each}
        </div>
        {#if csv(d.staff).length}
          <div class="chips">{#each csv(d.staff) as s, i (i)}<button type="button" class="pill" aria-pressed={who === i} onclick={() => (who = i)}>{s}</button>{/each}</div>
        {/if}
        <div class="days">
          {#each days as x, i (i)}
            <button type="button" class="dbtn" aria-pressed={day === i} disabled={isClosed(x)} onclick={() => { day = i; if (busy(i, time)) time = ''; }}>
              <small>{i === 0 ? 'Hoy' : x.toLocaleDateString('es-MX', { weekday: 'short' }).replace('.', '')}</small><b>{x.getDate()}</b>
            </button>
          {/each}
        </div>
        <div class="times">{#each csv(d.times) as t (t)}<button type="button" class="tbtn" aria-pressed={time === t} disabled={busy(day, t)} onclick={() => (time = t)}>{t}</button>{/each}</div>
        <div class="form">
          <label><span>Nombre</span><input bind:value={bName} autocomplete="name" /></label>
          <label><span>WhatsApp</span><input type="tel" bind:value={bPhone} autocomplete="tel" /></label>
          {#if bErr}<p class="err full">{bErr}</p>{/if}
          <button class="btn full" type="submit">Apartar · {items[svc]?.price ?? ''}</button>
        </div>
      </form>
    {/if}

  {:else if block.type === 'stock'}
    <div class="stock-tools">
      <input class="search" type="search" bind:value={q} placeholder="Busca por nombre o código" aria-label="Buscar artículo" />
      <div class="chips">
        <button type="button" class="pill" aria-pressed={branch < 0} onclick={() => (branch = -1)}>Todas</button>
        {#each branches as b, i (i)}<button type="button" class="pill" aria-pressed={branch === i} onclick={() => (branch = i)}>{b}</button>{/each}
      </div>
    </div>
    <ul class="stock">
      {#each found as it, i (i)}
        {@const n = here(it)}
        <li>
          {#if it.image}<figure class="thumb"><img src={it.image} alt="" loading="lazy" /></figure>{:else}<span class="thumb blank"></span>{/if}
          <span class="nm">{it.name}<small>{it.code}{it.place ? ` · ${it.place}` : ''}</small><b class="pr">{it.price}</b></span>
          <span class="lvl" class:out={n === 0} class:few={n > 0 && n <= 5}>{n === 0 ? 'Agotado' : n <= 5 ? `Quedan ${n}` : `${n} piezas`}</span>
          <span class="per">{#each branches as b, j (j)}<span class:mine={branch === j}><small>{b}</small>{stockOf(it)[j] ?? 0}</span>{/each}</span>
        </li>
      {/each}
    </ul>
    {#if !found.length}<p class="muted">No encontramos ese artículo.</p>{/if}

  {:else if block.type === 'wholesale'}
    {#if quoted}
      <p class="ok big" role="status"><strong>Cotización {quoted} enviada.</strong> {d.done}</p>
    {:else}
      <ul class="whole">
        {#each items as it, i (i)}
          {@const qty = qtyOf(i)}
          <li>
            {#if it.image}<figure class="thumb"><img src={it.image} alt="" loading="lazy" /></figure>{:else}<span class="thumb blank"></span>{/if}
            <span class="nm">{it.name}<small>{it.sku} · caja con {it.pack}</small></span>
            <table class="tiers"><tbody>{#each tiersOf(it) as t (t.min)}<tr class:on={qty >= t.min && unit(it, qty) === t.price}><td>desde {t.min}</td><td>{peso(t.price)}</td></tr>{/each}</tbody></table>
            <div class="stepper"><button type="button" onclick={() => (boxes = { ...boxes, [i]: Math.max(0, (boxes[i] ?? 0) - 1) })} aria-label="Quitar una caja">−</button><output>{boxes[i] ?? 0}</output><button type="button" onclick={() => (boxes = { ...boxes, [i]: (boxes[i] ?? 0) + 1 })} aria-label="Agregar una caja">+</button></div>
          </li>
        {/each}
      </ul>
      <form class="form" onsubmit={sendQuote} novalidate>
        <p class="sum full"><span>Subtotal sin IVA</span><strong>{peso(quoteTotal)}</strong></p>
        <label><span>RFC</span><input bind:value={rfc} maxlength="13" /></label>
        <label><span>Correo</span><input type="email" bind:value={mail} autocomplete="email" /></label>
        {#if qErr}<p class="err full">{qErr}</p>{/if}
        <button class="btn full" type="submit">Pedir cotización</button>
      </form>
    {/if}

  {:else if block.type === 'order'}
    <p class="table-tag">{d.table}</p>
    {#each cats as c (c)}
      <h3 class="cat">{c}</h3>
      <ul class="dishes">
        {#each items as it, i (i)}
          {#if (it.cat || 'Otros') === c}
            <li>
              <span class="nm">{it.name}{#if it.note}<small>{it.note}</small>{/if}<b class="pr">{it.price}</b></span>
              {#if it.image}<figure class="thumb"><img src={it.image} alt="" loading="lazy" /></figure>{/if}
              <button type="button" class="add" onclick={() => addDish(i)} aria-label="Agregar {it.name}">{order[i] ? order[i] : '+'}</button>
            </li>
          {/if}
        {/each}
      </ul>
    {/each}
    {#if sentKitchen}<p class="ok" role="status"><strong>Pedido en cocina.</strong> {sentKitchen}</p>{/if}
    {#if orderErr}<p class="err" role="alert">{orderErr}</p>{/if}
    {#if orderCount}
      <div class="bar">
        <span>{orderCount} platillos · <strong>{peso(orderTotal)}</strong></span>
        <button type="button" class="btn" disabled={sendingReq} onclick={sendOrder}>{sendingReq ? 'Enviando…' : 'Mandar a cocina'}</button>
      </div>
    {/if}
  {/if}
</div>

<style>
  .app { --ln: color-mix(in srgb, currentColor 16%, transparent); --sf: color-mix(in srgb, currentColor 5%, transparent); text-align: left; }
  ul { list-style: none; margin: 0; padding: 0; }
  small { display: block; font-size: 0.85rem; opacity: 0.65; font-weight: 400; }
  .btn { display: inline-flex; align-items: center; justify-content: center; min-height: 46px; padding: 0 20px; border: 0; border-radius: var(--btn-radius); background: var(--ink); color: var(--paper); font: 600 0.95rem var(--bfont); cursor: pointer; transition: background-color 150ms, transform 120ms; }
  .btn:hover { background: var(--accent); }
  .btn:active { transform: translateY(1px); }
  .btn.ghost { background: transparent; color: inherit; box-shadow: inset 0 0 0 1px var(--ln); }
  .btn.ghost:hover { box-shadow: inset 0 0 0 1px currentColor; background: transparent; }
  .link { margin-left: 8px; border: 0; background: none; color: inherit; font: inherit; font-weight: 600; text-decoration: underline; cursor: pointer; }
  .ok { margin: 0 0 18px; padding: 14px 16px; border-radius: var(--radius); background: color-mix(in srgb, #2f7d4f 14%, transparent); line-height: 1.5; }
  .ok.big { font-size: 1.05rem; }
  .err { margin: 0; color: #c0392b; font-size: 0.9rem; }
  .muted { opacity: 0.65; }
  .stepper { display: inline-flex; align-items: center; border-radius: 999px; box-shadow: inset 0 0 0 1px var(--ln); }
  .stepper button { width: 42px; height: 42px; border: 0; background: transparent; color: inherit; font-size: 1.2rem; cursor: pointer; }
  .stepper output { min-width: 26px; text-align: center; font-weight: 600; font-variant-numeric: tabular-nums; }
  .bar { position: sticky; bottom: 12px; z-index: 2; display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 12px; margin-top: 20px; padding: 12px 12px 12px 18px; border-radius: calc(var(--radius) + 6px); background: var(--paper); box-shadow: 0 0 0 1px var(--ln), 0 14px 30px -18px rgba(0, 0, 0, 0.45); }
  .form { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; margin-top: 16px; }
  .form label { display: flex; flex-direction: column; gap: 6px; font-size: 0.88rem; font-weight: 600; }
  .form .full { grid-column: 1 / -1; }
  .form input, .search { width: 100%; min-height: 48px; padding: 0 12px; border: 1px solid var(--ln); border-radius: var(--radius); background: color-mix(in srgb, #fff 55%, transparent); color: inherit; font: inherit; font-size: 16px; box-shadow: none; }
  .sum { display: flex; justify-content: space-between; align-items: baseline; margin: 0; padding: 12px 0; border-top: 1px solid currentColor; }
  .sum strong { font-family: var(--hfont); font-size: 1.5rem; }

  .shop { display: grid; grid-template-columns: repeat(auto-fill, minmax(220px, 1fr)); gap: 24px; }
  .shop li { display: flex; flex-direction: column; gap: 10px; }
  .ph { margin: 0; aspect-ratio: 4 / 5; overflow: hidden; border-radius: var(--radius); background: var(--sf); }
  .ph img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 500ms ease; }
  li:hover .ph img { transform: scale(1.025); }
  .ph.label { display: flex; align-items: flex-end; padding: 22px; background: color-mix(in srgb, var(--accent) 16%, var(--paper)); }
  .ph.label span { font-family: var(--hfont); font-size: 1.6rem; line-height: 1.05; }
  .row { display: flex; justify-content: space-between; gap: 12px; }
  .nm { font-weight: 600; }
  .pr { font-family: var(--hfont); font-size: 1.15rem; font-weight: 500; white-space: nowrap; }

  .book { display: grid; gap: 16px; }
  .chips { display: flex; flex-wrap: wrap; gap: 8px; }
  .chips.col { display: grid; gap: 8px; }
  .opt { display: flex; justify-content: space-between; align-items: center; gap: 16px; padding: 14px 16px; border: 0; border-radius: var(--radius); background: transparent; box-shadow: inset 0 0 0 1px var(--ln); color: inherit; font: inherit; text-align: left; cursor: pointer; }
  .opt[aria-pressed='true'], .pill[aria-pressed='true'] { box-shadow: inset 0 0 0 2px currentColor; }
  .opt b { font-family: var(--hfont); font-weight: 500; font-size: 1.15rem; }
  .pill { min-height: 40px; padding: 0 16px; border: 0; border-radius: 999px; background: transparent; box-shadow: inset 0 0 0 1px var(--ln); color: inherit; font: 500 0.92rem var(--bfont); cursor: pointer; }
  .days { display: grid; grid-auto-flow: column; grid-auto-columns: minmax(58px, 1fr); gap: 6px; overflow-x: auto; padding-bottom: 4px; }
  .dbtn, .tbtn { border: 0; border-radius: var(--radius); background: transparent; box-shadow: inset 0 0 0 1px var(--ln); color: inherit; font: inherit; cursor: pointer; }
  .dbtn { display: flex; flex-direction: column; align-items: center; min-height: 62px; padding: 6px; }
  .dbtn small { text-transform: capitalize; }
  .dbtn b { font-family: var(--hfont); font-size: 1.3rem; font-weight: 500; }
  .times { display: grid; grid-template-columns: repeat(auto-fill, minmax(84px, 1fr)); gap: 6px; }
  .tbtn { min-height: 44px; font-variant-numeric: tabular-nums; font-weight: 500; }
  .dbtn[aria-pressed='true'], .tbtn[aria-pressed='true'] { background: var(--ink); color: var(--paper); box-shadow: none; }
  .dbtn:disabled, .tbtn:disabled { opacity: 0.35; text-decoration: line-through; cursor: not-allowed; }

  .stock-tools { display: grid; gap: 12px; margin-bottom: 16px; }
  .search { min-height: 60px; font-size: 1.1rem; border-width: 2px; border-color: currentColor; }
  .stock li, .whole li { display: grid; grid-template-columns: 76px minmax(0, 1fr) auto; align-items: center; gap: 16px; padding: 16px 0; border-bottom: 1px solid var(--ln); }
  .thumb { margin: 0; width: 76px; height: 76px; overflow: hidden; border-radius: var(--radius); background: var(--sf); }
  .thumb img { display: block; width: 100%; height: 100%; object-fit: cover; }
  .thumb.blank { display: block; }
  .nm .pr { display: block; margin-top: 4px; }
  .lvl { padding: 6px 12px; border-radius: 999px; font-size: 0.85rem; font-weight: 600; background: color-mix(in srgb, #2f7d4f 15%, transparent); white-space: nowrap; }
  .lvl.few { background: color-mix(in srgb, #d4a017 22%, transparent); }
  .lvl.out { background: color-mix(in srgb, #c0392b 16%, transparent); }
  .per { grid-column: 2 / -1; display: flex; gap: 6px; }
  .per > span { flex: 1; padding: 6px 10px; border-radius: 8px; box-shadow: inset 0 0 0 1px var(--ln); font-weight: 600; font-variant-numeric: tabular-nums; }
  .per > span.mine { background: color-mix(in srgb, var(--accent) 18%, transparent); }
  .whole li { grid-template-columns: 76px minmax(0, 1fr) auto auto; }
  .tiers { border-collapse: collapse; font-size: 0.88rem; font-variant-numeric: tabular-nums; }
  .tiers td { padding: 3px 10px; }
  .tiers tr.on { background: color-mix(in srgb, var(--accent) 18%, transparent); font-weight: 600; }

  .table-tag { display: inline-block; margin: 0 0 8px; padding: 4px 12px; border-radius: 999px; box-shadow: inset 0 0 0 1px currentColor; font-size: 0.85rem; font-weight: 600; }
  .cat { margin: 24px 0 6px; padding-bottom: 8px; border-bottom: 1px solid currentColor; font-family: var(--hfont); font-size: 1.4rem; font-weight: 500; }
  .dishes li { position: relative; display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 14px; align-items: center; padding: 14px 52px 14px 0; border-bottom: 1px solid var(--ln); }
  .dishes .thumb { width: 92px; height: 92px; }
  .add { position: absolute; right: 0; top: 50%; transform: translateY(-50%); width: 40px; height: 40px; border: 0; border-radius: 999px; background: var(--ink); color: var(--paper); font: 600 1rem var(--bfont); cursor: pointer; }

  @container page (max-width: 720px) {
    .form { grid-template-columns: 1fr; }
    .whole li { grid-template-columns: 64px minmax(0, 1fr); }
    .whole .tiers, .whole .stepper { grid-column: 2; justify-self: start; }
    .stock li { grid-template-columns: 64px minmax(0, 1fr); }
    .lvl { grid-column: 2; justify-self: start; }
    .thumb { width: 64px; height: 64px; }
  }
</style>
