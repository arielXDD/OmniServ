<script lang="ts">
  import QRCode from 'qrcode';
  import { Copy, Check, Pencil, Plus, Trash2 } from 'lucide-svelte';
  import { cuentas, guardar, validar, clabeLegible, textoQr, EJEMPLO, MAX_CUENTAS, type Cuenta } from './cuentas.svelte';

  // Cobro por transferencia en las apps por plantilla (D.22): QR con la CLABE y el titular,
  // elegir entre varias cuentas, copiar la CLABE y agregar, editar o quitar cuentas.
  // `editando` es bindable para que la app oculte su botón de cobrar mientras se editan.
  let { editando = $bindable(false) }: { editando?: boolean } = $props();

  let idx = $state(0);
  const sel = $derived(Math.max(0, Math.min(idx, cuentas.lista.length - 1)));
  const actual = $derived(cuentas.lista[sel] as Cuenta | undefined);
  const esEjemplo = $derived(actual?.clabe === EJEMPLO.clabe && actual?.titular === EJEMPLO.titular);

  let svg = $state('');
  $effect(() => {
    const c = actual;
    if (!c) { svg = ''; return; }
    QRCode.toString(textoQr(c), { type: 'svg', margin: 1, errorCorrectionLevel: 'M' })
      .then((s) => { if (c === actual) svg = s; })
      .catch(() => (svg = ''));
  });

  let copiada = $state(false);
  async function copiar() {
    if (!actual) return;
    try {
      await navigator.clipboard.writeText(actual.clabe);
    } catch {
      // Sin portapapeles moderno (WebView o http): copia con un campo temporal.
      const t = Object.assign(document.createElement('textarea'), { value: actual.clabe });
      document.body.append(t); t.select(); document.execCommand('copy'); t.remove();
    }
    copiada = true;
    setTimeout(() => (copiada = false), 1800);
  }

  // Edición sobre una copia: nada cambia hasta "Guardar cuentas".
  let borrador = $state<Cuenta[]>([]);
  let error = $state('');
  function editar() {
    borrador = cuentas.lista.length ? cuentas.lista.map((c) => ({ ...c })) : [{ clabe: '', titular: '' }];
    error = '';
    editando = true;
  }
  function soloNumeros(i: number, input: HTMLInputElement) {
    const limpio = input.value.replace(/\D/g, '').slice(0, 18);
    borrador[i].clabe = limpio;
    // Si el estado no cambió (p. ej. se tecleó una letra), Svelte no repinta: se corrige aquí.
    input.value = limpio;
  }
  function guardarCuentas() {
    const r = validar(borrador);
    if ('error' in r) { error = r.error; return; }
    guardar(r.ok);
    idx = 0;
    editando = false;
  }
</script>

<div class="xfer">
  {#if editando}
    <p class="lbl">Cuentas para recibir transferencias</p>
    {#each borrador as c, i (i)}
      <div class="cuenta card">
        <strong>Cuenta {i + 1}</strong>
        <label class="field">CLABE interbancaria (18 números)
          <input value={c.clabe} oninput={(e) => soloNumeros(i, e.currentTarget)} inputmode="numeric" autocomplete="off" placeholder="000000000000000000" />
        </label>
        <small class="cont num">{c.clabe.length}/18</small>
        <label class="field">Nombre del titular (opcional)
          <input bind:value={c.titular} maxlength="80" autocomplete="off" />
        </label>
        <button type="button" class="quitar" onclick={() => (borrador = borrador.filter((_, j) => j !== i))}><Trash2 size={16} /> Quitar cuenta {i + 1}</button>
      </div>
    {/each}
    {#if borrador.length < MAX_CUENTAS}
      <button type="button" class="btn wide" onclick={() => (borrador = [...borrador, { clabe: '', titular: '' }])}><Plus size={18} /> Agregar cuenta</button>
    {/if}
    {#if error}<p class="warn" role="alert">{error}</p>{/if}
    <div class="acciones">
      <button type="button" class="btn" onclick={() => (editando = false)}>Cancelar</button>
      <button type="button" class="btn dark" onclick={guardarCuentas}>Guardar cuentas</button>
    </div>
  {:else if actual}
    {#if cuentas.lista.length > 1}
      <div class="carousel elegir" role="group" aria-label="Cuenta para recibir">
        {#each cuentas.lista as c, i (i)}
          <button type="button" class="chip" class:on={i === sel} aria-pressed={i === sel} onclick={() => (idx = i)}>
            {c.titular.trim() || 'Cuenta'} ···{c.clabe.slice(-4)}
          </button>
        {/each}
      </div>
    {/if}
    <p class="muted ayuda">Pide al cliente que escanee el código o copie la CLABE.</p>
    <div class="qr" role="img" aria-label="Código QR con la CLABE {actual.clabe}">{@html svg}</div>
    <dl>
      <dt>CLABE</dt>
      <dd class="clabe num">{clabeLegible(actual.clabe)}</dd>
      {#if actual.titular.trim()}<dt>Titular</dt><dd class="titular">{actual.titular}</dd>{/if}
    </dl>
    {#if esEjemplo}<p class="warn">Cuenta de ejemplo: toca «Editar cuentas» y pon la tuya.</p>{/if}
    <div class="acciones">
      <button type="button" class="btn" onclick={copiar}>{#if copiada}<Check size={18} /> Copiada{:else}<Copy size={18} /> Copiar CLABE{/if}</button>
      <button type="button" class="btn" onclick={editar}><Pencil size={18} /> Editar cuentas</button>
    </div>
  {:else}
    <p class="muted vacio">Aún no hay cuentas para recibir transferencias.</p>
    <button type="button" class="btn wide" onclick={editar}><Plus size={18} /> Agregar cuenta</button>
  {/if}
</div>

<style>
  .xfer { display: flex; flex-direction: column; gap: 10px; margin: 6px 0 12px; }
  .lbl { margin: 4px 0 0; font-size: 0.85rem; font-weight: 700; color: var(--muted); }
  .ayuda { margin: 0; text-align: center; font-size: 0.92rem; }
  .elegir { padding-bottom: 2px; }
  .qr { align-self: center; width: min(240px, 70vw); aspect-ratio: 1; padding: 10px; background: #fff; border: 1px solid var(--line); border-radius: 14px; }
  .qr :global(svg) { display: block; width: 100%; height: 100%; }
  dl { margin: 0; display: grid; gap: 2px; text-align: center; }
  dt { font-size: 0.78rem; color: var(--muted); margin-top: 4px; }
  dd { margin: 0; }
  .clabe { font-family: 'JetBrains Mono', ui-monospace, monospace; font-weight: 600; font-size: 1.1rem; letter-spacing: 0.02em; }
  .titular { font-weight: 700; }
  .acciones { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
  .warn { margin: 0; padding: 10px 12px; border-radius: 12px; font-size: 0.88rem; background: color-mix(in srgb, #e8590c 10%, var(--surface)); color: #a23d00; }
  .vacio { margin: 6px 0 0; text-align: center; }
  .cuenta { display: flex; flex-direction: column; padding: 14px 14px 10px; gap: 2px; }
  .cuenta strong { margin-bottom: 8px; }
  .cuenta .field { margin-bottom: 2px; }
  .cont { align-self: flex-end; font-size: 0.75rem; color: var(--muted); margin-bottom: 8px; }
  .quitar { align-self: flex-end; display: inline-flex; align-items: center; gap: 6px; margin-top: 6px; padding: 8px 4px; border: 0; background: none; color: #c0392b; font-weight: 600; cursor: pointer; }
</style>
