<script lang="ts">
  import QRCode from 'qrcode';

  // QR de texto plano con la CLABE y el titular, para cobrar por transferencia.
  // Se genera en el navegador: los datos no salen a ningún servicio externo.
  let { clabe, name, size = 200 }: { clabe: string; name: string; size?: number } = $props();

  let svg = $state('');
  const text = $derived(`CLABE: ${clabe}` + (name.trim() ? `\nTitular: ${name.trim()}` : ''));

  $effect(() => {
    const t = text;
    if (!clabe) {
      svg = '';
      return;
    }
    QRCode.toString(t, { type: 'svg', margin: 1, errorCorrectionLevel: 'M' })
      .then((s) => (svg = s))
      .catch(() => (svg = ''));
  });

  let copied = $state(false);
  async function copy() {
    try {
      await navigator.clipboard.writeText(clabe);
      copied = true;
      setTimeout(() => (copied = false), 1500);
    } catch {
      copied = false;
    }
  }
</script>

{#if clabe}
  <div class="qr-xfer">
    <div class="qr" style:width="{size}px" style:height="{size}px" role="img" aria-label="Código QR con la CLABE {clabe} a nombre de {name}">
      {@html svg}
    </div>
    <dl>
      <dt>CLABE</dt>
      <dd class="mono">{clabe.replace(/(\d{3})(\d{3})(\d{11})(\d)/, '$1 $2 $3 $4')}</dd>
      <dt>Titular</dt>
      <dd>{name || '—'}</dd>
    </dl>
    <button type="button" class="copy" onclick={copy}>{copied ? 'CLABE copiada' : 'Copiar CLABE'}</button>
  </div>
{:else}
  <p class="empty">Aún no hay cuentas. Agrégalas en Ajustes → Cobro por transferencia.</p>
{/if}

<style>
  .qr-xfer { display: flex; flex-direction: column; align-items: center; gap: 12px; text-align: center; }
  .qr { background: #fff; padding: 8px; border: 1px solid #e5e0d6; border-radius: 8px; }
  .qr :global(svg) { width: 100%; height: 100%; display: block; }
  dl { margin: 0; display: grid; grid-template-columns: auto auto; gap: 2px 10px; text-align: left; }
  dt { font-size: 12px; color: #6b6760; }
  dd { margin: 0; font-weight: 600; }
  .mono { font-family: ui-monospace, monospace; letter-spacing: 0.02em; }
  .copy { font: inherit; font-size: 13px; padding: 6px 12px; border: 1px solid #1a1a1a; background: transparent; border-radius: 6px; cursor: pointer; }
  .empty { color: #6b6760; font-size: 14px; }
</style>
