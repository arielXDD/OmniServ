<script lang="ts">
  // Escanear un código de barras o QR con la cámara (PWA.5, C11).
  // Usa getUserMedia (pide permiso de cámara) y BarcodeDetector (Chrome/Edge en Android y
  // escritorio). Si el permiso se niega, no hay cámara o el navegador no lee códigos, se
  // ofrece la alternativa: escribir o pegar el código (también sirve un lector USB, que
  // "teclea" el código).
  import { onDestroy, onMount } from 'svelte';
  import { Camera, Keyboard, X } from 'lucide-svelte';

  let { onCodigo, onCerrar }: { onCodigo: (codigo: string) => void; onCerrar: () => void } = $props();

  type Detector = { detect: (src: CanvasImageSource) => Promise<{ rawValue: string }[]> };
  type DetectorCtor = new (opts?: { formats?: string[] }) => Detector;

  let video = $state<HTMLVideoElement | null>(null);
  let estado = $state<'pidiendo' | 'leyendo' | 'escrito'>('pidiendo');
  let motivo = $state('');
  let escrito = $state('');
  let flujo: MediaStream | null = null;
  let timer: ReturnType<typeof setInterval> | null = null;

  function alternativa(texto: string) {
    motivo = texto;
    estado = 'escrito';
    detener();
  }

  function detener() {
    if (timer) clearInterval(timer);
    timer = null;
    flujo?.getTracks().forEach((t) => t.stop());
    flujo = null;
  }

  function entregar(codigo: string) {
    const c = codigo.trim();
    if (!c) return;
    navigator.vibrate?.(60);
    detener();
    onCodigo(c);
  }

  onMount(async () => {
    const Ctor = (window as unknown as { BarcodeDetector?: DetectorCtor }).BarcodeDetector;
    if (!navigator.mediaDevices?.getUserMedia) {
      alternativa('Este navegador no permite usar la cámara (o la página no está en HTTPS).');
      return;
    }
    // Si ya se negó antes, no se vuelve a preguntar: directo a la alternativa.
    try {
      const p = await navigator.permissions?.query({ name: 'camera' as PermissionName });
      if (p?.state === 'denied') {
        alternativa('El permiso de la cámara está negado para este sitio.');
        return;
      }
    } catch {
      /* Firefox/Safari no consultan "camera": se pregunta al abrirla */
    }
    try {
      flujo = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' }, audio: false });
    } catch (err) {
      const nombre = err instanceof DOMException ? err.name : '';
      alternativa(
        nombre === 'NotAllowedError'
          ? 'No diste permiso para usar la cámara.'
          : nombre === 'NotFoundError'
            ? 'Este equipo no tiene cámara.'
            : 'No se pudo abrir la cámara.',
      );
      return;
    }
    if (!Ctor) {
      alternativa('La cámara abrió, pero este navegador no sabe leer códigos. Escríbelo o usa un lector USB.');
      return;
    }
    estado = 'leyendo';
    if (video) {
      video.srcObject = flujo;
      await video.play().catch(() => {});
    }
    const detector = new Ctor({ formats: ['ean_13', 'ean_8', 'code_128', 'code_39', 'upc_a', 'upc_e', 'qr_code'] });
    timer = setInterval(async () => {
      if (!video || video.readyState < 2) return;
      try {
        const hallados = await detector.detect(video);
        if (hallados[0]?.rawValue) entregar(hallados[0].rawValue);
      } catch {
        /* cuadro sin código */
      }
    }, 250);
  });

  onDestroy(detener);
</script>

<div class="fondo" role="presentation" onclick={onCerrar}>
  <div class="hoja" role="dialog" aria-modal="true" aria-label="Escanear código" tabindex="-1" onclick={(e) => e.stopPropagation()} onkeydown={(e) => e.key === 'Escape' && onCerrar()}>
    <header>
      <h3>{estado === 'escrito' ? 'Escribe el código' : 'Escanear código'}</h3>
      <button type="button" class="cerrar" aria-label="Cerrar" onclick={onCerrar}><X size={18} /></button>
    </header>

    {#if estado !== 'escrito'}
      <div class="visor">
        <!-- svelte-ignore a11y_media_has_caption -->
        <video bind:this={video} playsinline muted></video>
        <span class="marco" aria-hidden="true"></span>
        {#if estado === 'pidiendo'}<p class="pide"><Camera size={16} /> Pidiendo permiso para usar la cámara…</p>{/if}
      </div>
      <button type="button" class="link" onclick={() => alternativa('')}><Keyboard size={15} /> Prefiero escribirlo</button>
    {:else}
      {#if motivo}<p class="motivo">{motivo}</p>{/if}
      <form onsubmit={(e) => { e.preventDefault(); entregar(escrito); }}>
        <!-- svelte-ignore a11y_autofocus -->
        <input bind:value={escrito} placeholder="Código o SKU del producto" autofocus inputmode="text" autocomplete="off" />
        <button type="submit" class="ok" disabled={!escrito.trim()}>Buscar</button>
      </form>
    {/if}
  </div>
</div>

<style>
  .fondo {
    position: fixed;
    inset: 0;
    z-index: 60;
    background: rgba(15, 23, 42, 0.55);
    display: grid;
    place-items: center;
    padding: 16px;
  }
  .hoja {
    width: min(420px, 100%);
    background: #fff;
    border-radius: 16px;
    padding: 16px;
    display: grid;
    gap: 12px;
  }
  header { display: flex; align-items: center; justify-content: space-between; }
  h3 { margin: 0; font-size: 1.05rem; }
  .cerrar { border: 0; background: transparent; cursor: pointer; color: #475569; }
  .visor { position: relative; border-radius: 12px; overflow: hidden; background: #0f172a; aspect-ratio: 4 / 3; }
  video { width: 100%; height: 100%; object-fit: cover; display: block; }
  .marco {
    position: absolute;
    inset: 22% 12%;
    border: 2px solid rgba(255, 255, 255, 0.85);
    border-radius: 10px;
  }
  .pide {
    position: absolute;
    inset: auto 0 12px;
    margin: 0;
    text-align: center;
    color: #e2e8f0;
    font-size: 0.85rem;
    display: flex;
    gap: 6px;
    justify-content: center;
    align-items: center;
  }
  .link {
    justify-self: start;
    border: 0;
    background: transparent;
    color: #0f172a;
    font: inherit;
    font-weight: 600;
    display: inline-flex;
    gap: 6px;
    align-items: center;
    cursor: pointer;
  }
  .motivo { margin: 0; color: #92400e; background: #fef3c7; padding: 10px 12px; border-radius: 10px; font-size: 0.88rem; }
  form { display: flex; gap: 8px; }
  input { flex: 1; padding: 10px 12px; border: 1px solid #cbd5e1; border-radius: 10px; font: inherit; }
  .ok { border: 0; border-radius: 10px; padding: 10px 14px; background: #0f172a; color: #fff; font: inherit; font-weight: 700; cursor: pointer; }
  .ok:disabled { opacity: 0.5; cursor: default; }
</style>
