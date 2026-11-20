<script lang="ts">
  import { ArrowLeft, Plus, Trash2, Check, Printer } from 'lucide-svelte';
  import StudioPanel from '../lib/StudioPanel.svelte';
  import { loadLook, saveLook, lookStyle, lookData, type Look } from '../lib/studioLook';

  // Plantilla "Recepción de vehículos": hoja de orden de servicio para el mostrador del taller.
  // Cliente, vehículo y precios son de ejemplo.
  interface Props { tenantName?: string; onBack?: () => void; onClosePortal?: () => void }
  let { tenantName = 'Taller Robles', onBack, onClosePortal }: Props = $props();
  const handleExit = () => (onBack ? onBack() : onClosePortal?.());

  const featureCatalog = [
    { id: 'diagnostico', label: 'Motivo de ingreso' },
    { id: 'inventario', label: 'Inventario de recepción' },
    { id: 'danos', label: 'Daños de carrocería' },
    { id: 'cotizacion', label: 'Cotización de refacciones' },
  ];
  const storageKey = 'omniserv.plantilla.recepcion-taller';
  const defaultLook: Look = {
    font: 'sans', palette: 'omniserv', ink: '#16191c', paper: '#eef0ef', accent: '#16191c',
    radius: 8, mode: 'lista', theme: 'claro', density: 'comodo', buttons: 'relleno', shadow: 'plano',
    businessName: tenantName, tagline: 'Mecánica general y frenos',
    logo: '', cover: '',
    features: { diagnostico: true, inventario: true, danos: true, cotizacion: true },
  };
  let look = $state<Look>(loadLook(storageKey, defaultLook));
  $effect(() => saveLook(storageKey, look));
  const on = (id: string) => look.features[id] !== false;
  function resetLook() { localStorage.removeItem(storageKey); look = { ...defaultLook }; }

  const folio = 'OS-1482';
  const technicians = [
    { id: 't1', name: 'Carlos Mendoza', area: 'Diagnóstico y motor' },
    { id: 't2', name: 'Fernando Ruiz', area: 'Frenos y suspensión' },
    { id: 't3', name: 'Javier Ortiz', area: 'Eléctrico' },
  ];
  let tech = $state('t2');
  let client = $state('Roberto Estrada');
  let phone = $state('');
  let make = $state('Nissan Sentra');
  let year = $state('2022');
  let plate = $state('ABC-458-D');
  let km = $state(48500);
  let fuel = $state(50);
  let reason = $state('Ruido metálico en las llantas delanteras al frenar. Servicio de 50,000 km.');

  let checklist = $state([
    { id: 'llanta', label: 'Llanta de refacción', on: true },
    { id: 'gato', label: 'Gato y llave de cruz', on: true },
    { id: 'tapetes', label: 'Tapetes (4)', on: true },
    { id: 'extintor', label: 'Extintor', on: false },
    { id: 'tarjeta', label: 'Tarjeta de circulación', on: true },
    { id: 'antena', label: 'Antena', on: true },
  ]);

  // Daños por zona del diagrama del auto (vista superior).
  type Zone = 'frente' | 'cofre' | 'toldo' | 'cajuela' | 'trasera' | 'izq' | 'der';
  const zoneNames: Record<Zone, string> = { frente: 'Defensa delantera', cofre: 'Cofre', toldo: 'Toldo', cajuela: 'Cajuela', trasera: 'Defensa trasera', izq: 'Costado izquierdo', der: 'Costado derecho' };
  let damages = $state<{ zone: Zone; kind: string }[]>([
    { zone: 'frente', kind: 'Rayón leve' },
    { zone: 'der', kind: 'Golpe de estacionamiento' },
  ]);
  let zone = $state<Zone>('cofre');
  let kind = $state('Rayón');
  const hasDamage = (z: Zone) => damages.some((d) => d.zone === z);
  function addDamage() {
    if (!kind.trim()) return;
    damages = [...damages, { zone, kind: kind.trim() }];
    kind = '';
  }

  type Line = { desc: string; kind: 'refaccion' | 'mano'; qty: number; price: number };
  let lines = $state<Line[]>([
    { desc: 'Balatas cerámicas delanteras', kind: 'refaccion', qty: 1, price: 1280 },
    { desc: 'Rectificado de discos (par)', kind: 'mano', qty: 1, price: 650 },
    { desc: 'Aceite sintético 5W-30, 4 L', kind: 'refaccion', qty: 1, price: 820 },
    { desc: 'Servicio de 50,000 km', kind: 'mano', qty: 1, price: 1450 },
  ]);
  let newDesc = $state('');
  let newKind = $state<'refaccion' | 'mano'>('refaccion');
  let newPrice = $state<number | null>(null);
  function addLine() {
    if (!newDesc.trim() || !newPrice || newPrice <= 0) return;
    lines = [...lines, { desc: newDesc.trim(), kind: newKind, qty: 1, price: newPrice }];
    newDesc = '';
    newPrice = null;
  }
  const subtotal = $derived(lines.reduce((s, l) => s + l.qty * l.price, 0));
  const peso = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN' });
  let saved = $state(false);
</script>

<svelte:head>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Figtree:wght@400;500;600;700&display=swap" />
</svelte:head>

<div class="robles" style={lookStyle(look)} {...lookData(look)}>
  <StudioPanel bind:look {featureCatalog} onReset={resetLook} title="Personalizar recepción de taller" />

  {#if onBack || onClosePortal}
    <div class="demo">
      <button type="button" onclick={handleExit}><ArrowLeft size={15} aria-hidden="true" /> Plantillas</button>
      <span>Plantilla de ejemplo · Recepción de vehículos</span>
    </div>
  {/if}

  <header class="bar">
    <div class="wrap bar-row">
      <span class="brand">{#if look.logo}<img src={look.logo} alt="" class="brand-logo" />{/if}{look.businessName || tenantName}<small>{look.tagline}</small></span>
      <span class="folio">Orden <strong>{folio}</strong></span>
    </div>
  </header>

  <main class="wrap layout">
    <div class="sheet">
      <section class="block" aria-labelledby="b1">
        <h2 id="b1">Cliente y vehículo</h2>
        <div class="grid">
          <label class="field"><span>Cliente</span><input bind:value={client} autocomplete="off" /></label>
          <label class="field"><span>WhatsApp</span><input type="tel" bind:value={phone} placeholder="10 dígitos" /></label>
          <label class="field"><span>Vehículo</span><input bind:value={make} /></label>
          <label class="field small"><span>Año</span><input bind:value={year} inputmode="numeric" maxlength="4" /></label>
          <label class="field small"><span>Placas</span><input class="mono" bind:value={plate} /></label>
          <label class="field small"><span>Kilometraje</span><input type="number" bind:value={km} min="0" /></label>
        </div>
        <div class="fuel">
          <label for="fuel">Combustible</label>
          <input id="fuel" type="range" min="0" max="100" step="25" bind:value={fuel} />
          <output for="fuel">{fuel === 0 ? 'Reserva' : fuel === 100 ? 'Lleno' : `${fuel / 25}/4`}</output>
        </div>
      </section>

      {#if on('diagnostico')}
        <section class="block" aria-labelledby="b2">
          <h2 id="b2">Motivo de ingreso</h2>
          <label class="field full"><span class="sr-only">Motivo de ingreso</span><textarea rows="3" bind:value={reason}></textarea></label>
        </section>
      {/if}

      {#if on('inventario')}
        <section class="block" aria-labelledby="b3">
          <h2 id="b3">Inventario al recibir</h2>
          <div class="checks">
            {#each checklist as c (c.id)}
              <label class="check" class:on={c.on}><input type="checkbox" bind:checked={c.on} /><span class="box" aria-hidden="true">{#if c.on}<Check size={14} />{/if}</span>{c.label}</label>
            {/each}
          </div>
        </section>
      {/if}

      {#if on('danos')}
        <section class="block" aria-labelledby="b4">
          <h2 id="b4">Daños de carrocería</h2>
          <div class="damage">
            <svg class="car" viewBox="0 0 200 360" role="group" aria-label="Zonas del vehículo; toca una para marcar daño">
              <rect x="40" y="20" width="120" height="320" rx="46" class="body" />
              {#each [['frente', 'M52 30 Q100 6 148 30 L148 46 L52 46 Z'], ['cofre', 'M52 50 H148 V120 H52 Z'], ['toldo', 'M58 132 H142 V236 H58 Z'], ['cajuela', 'M52 248 H148 V306 H52 Z'], ['trasera', 'M52 312 H148 L148 326 Q100 350 52 326 Z'], ['izq', 'M30 70 H46 V290 H30 Z'], ['der', 'M154 70 H170 V290 H154 Z']] as [z, d] (z)}
                <path {d} class="zone" class:hit={hasDamage(z as Zone)} class:sel={zone === z} role="button" tabindex="0" aria-label={zoneNames[z as Zone]}
                  onclick={() => (zone = z as Zone)} onkeydown={(e) => (e.key === 'Enter' || e.key === ' ') && (zone = z as Zone)} />
              {/each}
            </svg>
            <div class="damage-side">
              <p class="zone-now">Zona: <strong>{zoneNames[zone]}</strong></p>
              <div class="add-row">
                <label class="field"><span class="sr-only">Tipo de daño</span><input bind:value={kind} placeholder="Rayón, golpe, estrellado…" onkeydown={(e) => e.key === 'Enter' && (e.preventDefault(), addDamage())} /></label>
                <button type="button" class="btn" onclick={addDamage}><Plus size={16} aria-hidden="true" /> Marcar</button>
              </div>
              <ul class="damages">
                {#each damages as d, i (i)}
                  <li><span><strong>{zoneNames[d.zone]}</strong> · {d.kind}</span><button type="button" class="icon" onclick={() => (damages = damages.filter((_, j) => j !== i))} aria-label="Quitar daño en {zoneNames[d.zone]}"><Trash2 size={15} /></button></li>
                {/each}
              </ul>
            </div>
          </div>
        </section>
      {/if}
    </div>

    <aside class="side">
      {#if on('cotizacion')}
        <section class="quote" aria-labelledby="q-t">
          <h2 id="q-t">Cotización</h2>
          <ul class="lines">
            {#each lines as l, i (i)}
              <li>
                <span class="l-desc">{l.desc}<small>{l.kind === 'mano' ? 'Mano de obra' : 'Refacción'}</small></span>
                <span class="l-price">{peso(l.qty * l.price)}</span>
                <button type="button" class="icon" onclick={() => (lines = lines.filter((_, j) => j !== i))} aria-label="Quitar {l.desc}"><Trash2 size={15} /></button>
              </li>
            {/each}
          </ul>
          <div class="add-line">
            <input bind:value={newDesc} placeholder="Concepto" aria-label="Concepto" />
            <select bind:value={newKind} aria-label="Tipo"><option value="refaccion">Refacción</option><option value="mano">Mano de obra</option></select>
            <input type="number" bind:value={newPrice} min="0" placeholder="Precio" aria-label="Precio" />
            <button type="button" class="btn ghost" onclick={addLine}><Plus size={16} aria-hidden="true" /> Agregar</button>
          </div>
          <dl class="totals">
            <div><dt>Subtotal</dt><dd>{peso(subtotal)}</dd></div>
            <div><dt>IVA</dt><dd>{peso(subtotal * 0.16)}</dd></div>
            <div class="grand"><dt>Total</dt><dd>{peso(subtotal * 1.16)}</dd></div>
          </dl>
        </section>
      {/if}
      <section class="assign" aria-labelledby="a-t">
        <h2 id="a-t">Técnico</h2>
        {#each technicians as t (t.id)}
          <label class="tech" class:on={tech === t.id}><input type="radio" name="tec" value={t.id} bind:group={tech} /><strong>{t.name}</strong><small>{t.area}</small></label>
        {/each}
      </section>
      {#if saved}
        <p class="saved" role="status"><Check size={18} aria-hidden="true" /> Orden {folio} guardada. Le mandamos la cotización a {client}.</p>
        <button type="button" class="btn lg block ghost" onclick={() => window.print()}><Printer size={18} aria-hidden="true" /> Imprimir hoja</button>
      {:else}
        <button type="button" class="btn lg block" onclick={() => (saved = true)}>Guardar orden</button>
      {/if}
    </aside>
  </main>
</div>

<style>
  .robles { --sans: 'Figtree', system-ui, sans-serif; --soft: color-mix(in srgb, var(--ink) 5%, var(--paper)); --teal: #0f6b66; min-height: 100vh; background: var(--paper); color: var(--ink); font-family: var(--sans); font-size: 16px; }
  .wrap { width: min(1240px, 100% - 48px); margin-inline: auto; }
  h2 { margin: 0 0 16px; font-size: 1.15rem; font-weight: 700; letter-spacing: -0.01em; }
  .sr-only { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; }
  .mono { font-family: var(--font-mono, ui-monospace, monospace); letter-spacing: 0.04em; }
  :is(button, input, select, textarea, [tabindex]):focus-visible { outline: 2px solid var(--teal); outline-offset: 2px; }

  .demo { display: flex; align-items: center; gap: 16px; padding: 6px 16px; background: #111; color: #c9c9c9; font: 500 13px/1 system-ui, sans-serif; }
  .demo button { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; padding: 0 10px; border: 0; border-radius: 6px; background: #262626; color: #fff; font: inherit; cursor: pointer; }
  .demo button:hover { background: #333; }

  .bar { background: var(--ink); color: var(--paper); }
  .bar-row { display: flex; align-items: center; justify-content: space-between; min-height: 60px; }
  .brand { display: inline-flex; align-items: baseline; gap: 12px; font-weight: 700; font-size: 1.15rem; }
  .brand small { font-weight: 400; font-size: 0.85rem; opacity: 0.6; }
  .brand-logo { width: 28px; height: 28px; border-radius: 6px; object-fit: cover; align-self: center; }
  .folio { font-size: 0.9rem; opacity: 0.8; }
  .folio strong { font-family: var(--font-mono, ui-monospace, monospace); opacity: 1; }

  .layout { display: grid; grid-template-columns: minmax(0, 1fr) 400px; gap: 24px; align-items: start; padding: 28px 0 72px; }
  .sheet { display: grid; gap: 16px; min-width: 0; }
  .block, .quote, .assign { padding: 24px; background: var(--surface); border: 1px solid var(--line); border-radius: var(--radius); }
  .grid { display: grid; grid-template-columns: 2fr 2fr 2fr 1fr 1.4fr 1.4fr; gap: 12px; }
  .grid .field:nth-child(-n + 3) { grid-column: span 2; }
  .field { display: flex; flex-direction: column; gap: 6px; min-width: 0; }
  .field > span:not(.sr-only) { font-size: 0.82rem; font-weight: 600; color: var(--muted); }
  input:not([type='checkbox'], [type='radio'], [type='range']), select, textarea { width: 100%; min-height: 46px; padding: 10px 12px; border: 1px solid var(--line); border-radius: calc(var(--radius) - 2px); box-shadow: none; background: var(--paper); font: inherit; font-size: 16px; color: var(--ink); }
  :is(input, select, textarea):focus { border-color: var(--ink); box-shadow: none; }
  textarea { resize: vertical; line-height: 1.5; }
  .fuel { display: grid; grid-template-columns: auto 1fr 70px; align-items: center; gap: 16px; margin-top: 16px; padding-top: 16px; border-top: 1px dashed var(--line); }
  .fuel label { font-size: 0.82rem; font-weight: 600; color: var(--muted); }
  .fuel input { min-height: 44px; padding: 0; border: 0; background: none; accent-color: var(--teal); }
  .fuel output { font-weight: 700; text-align: right; font-variant-numeric: tabular-nums; }

  .checks { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; }
  .check { display: flex; align-items: center; gap: 10px; min-height: 48px; padding: 0 12px; border: 1px solid var(--line); border-radius: calc(var(--radius) - 2px); cursor: pointer; transition: border-color 150ms, background-color 150ms; }
  .check:hover { border-color: var(--ink); }
  .check input { position: absolute; opacity: 0; pointer-events: none; }
  .check:has(input:focus-visible) { outline: 2px solid var(--teal); outline-offset: 2px; }
  .box { display: grid; place-items: center; width: 22px; height: 22px; border: 1.5px solid var(--line); border-radius: 6px; color: #fff; flex: none; }
  .check.on { background: color-mix(in srgb, var(--teal) 8%, var(--surface)); border-color: color-mix(in srgb, var(--teal) 40%, var(--line)); }
  .check.on .box { background: var(--teal); border-color: var(--teal); }

  .damage { display: grid; grid-template-columns: 180px 1fr; gap: 24px; align-items: start; }
  .car { width: 100%; height: auto; }
  .body { fill: var(--soft); stroke: var(--ink); stroke-width: 2; }
  .zone { fill: transparent; stroke: color-mix(in srgb, var(--ink) 35%, transparent); stroke-width: 1.5; stroke-dasharray: 4 3; cursor: pointer; transition: fill 160ms; }
  .zone:hover { fill: color-mix(in srgb, var(--teal) 15%, transparent); }
  .zone.hit { fill: color-mix(in srgb, #d9480f 30%, transparent); stroke: #d9480f; stroke-dasharray: none; }
  .zone.sel { stroke: var(--teal); stroke-width: 3; stroke-dasharray: none; }
  .zone-now { margin: 0 0 12px; color: var(--muted); }
  .zone-now strong { color: var(--ink); }
  .add-row { display: flex; gap: 8px; }
  .add-row .field { flex: 1; }
  .damages { list-style: none; margin: 16px 0 0; padding: 0; border-top: 1px solid var(--line); }
  .damages li { display: flex; justify-content: space-between; align-items: center; gap: 12px; min-height: 52px; border-bottom: 1px solid var(--line); }

  .side { position: sticky; top: 16px; display: grid; gap: 16px; }
  .lines { list-style: none; margin: 0; padding: 0; border-top: 1px solid var(--ink); }
  .lines li { display: grid; grid-template-columns: 1fr auto 40px; align-items: center; gap: 8px; padding: 10px 0; border-bottom: 1px solid var(--line); }
  .l-desc { display: flex; flex-direction: column; font-weight: 500; line-height: 1.3; }
  .l-desc small { font-size: 0.8rem; font-weight: 400; color: var(--muted); }
  .l-price { font-variant-numeric: tabular-nums; font-weight: 600; }
  .add-line { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; margin-top: 14px; }
  .add-line input:first-child { grid-column: 1 / -1; }
  .add-line .btn { grid-column: 1 / -1; }
  .totals { margin: 16px 0 0; }
  .totals div { display: flex; justify-content: space-between; padding: 5px 0; color: var(--muted); font-variant-numeric: tabular-nums; }
  .totals dd { margin: 0; }
  .totals .grand { margin-top: 6px; padding-top: 12px; border-top: 1px solid var(--ink); color: var(--ink); font-weight: 700; font-size: 1.25rem; }
  .tech { display: flex; flex-direction: column; gap: 1px; padding: 12px 14px; border: 1px solid var(--line); border-radius: calc(var(--radius) - 2px); cursor: pointer; transition: border-color 150ms; }
  .tech + .tech { margin-top: 8px; }
  .tech:hover { border-color: var(--ink); }
  .tech.on { border-color: var(--ink); box-shadow: inset 0 0 0 1px var(--ink); }
  .tech input { position: absolute; opacity: 0; pointer-events: none; }
  .tech:has(input:focus-visible) { outline: 2px solid var(--teal); outline-offset: 2px; }
  .tech small { color: var(--muted); font-size: 0.85rem; }
  .saved { display: flex; gap: 10px; align-items: flex-start; margin: 0; padding: 14px 16px; border-radius: var(--radius); background: #e2efe9; color: #1d4d3a; line-height: 1.45; }

  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 46px; padding: 0 16px; border: 1px solid var(--btn-bg); border-radius: calc(var(--radius) - 2px); background: var(--btn-bg); color: var(--btn-fg); font: 600 0.95rem var(--sans); cursor: pointer; white-space: nowrap; transition: opacity 150ms, transform 120ms; }
  .btn:hover { opacity: 0.86; }
  .btn:active { transform: translateY(1px); }
  .btn.lg { min-height: 54px; font-size: 1rem; }
  .btn.block { width: 100%; }
  .btn.ghost { background: transparent; color: var(--ink); border-color: var(--line); }
  .btn.ghost:hover { border-color: var(--ink); opacity: 1; }
  .icon { display: grid; place-items: center; width: 40px; height: 40px; border: 0; border-radius: 8px; background: transparent; color: var(--muted); cursor: pointer; }
  .icon:hover { color: #b42318; background: var(--soft); }

  @media (max-width: 1000px) {
    .layout { grid-template-columns: minmax(0, 1fr); }
    .side { position: static; }
  }
  @media (max-width: 640px) {
    .wrap { width: calc(100% - 24px); }
    .demo span, .brand small { display: none; }
    .block, .quote, .assign { padding: 18px; }
    .grid { grid-template-columns: 1fr 1fr; }
    .grid .field:nth-child(-n + 3) { grid-column: 1 / -1; }
    .grid .field:nth-child(6) { grid-column: 1 / -1; }
    .checks { grid-template-columns: 1fr 1fr; }
    .damage { grid-template-columns: 120px 1fr; gap: 16px; }
    .add-row { flex-direction: column; }
  }
  @media print { .demo, .bar, .side .btn { display: none; } }
  @media (prefers-reduced-motion: reduce) { .check, .zone, .tech, .btn { transition: none; } }
</style>
