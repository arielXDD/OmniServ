<script lang="ts">
  // Esqueleto de la galería mientras se descarga su código. Va en el paquete
  // principal, así que es solo marcado y CSS. Usa el mismo tema que la galería.
  function theme(): 'light' | 'dark' {
    try {
      const saved = localStorage.getItem('omniserv-galeria-tema');
      if (saved === 'light' || saved === 'dark') return saved;
    } catch { /* sin almacenamiento */ }
    return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
  }
  const t = theme();
  const cards = Array.from({ length: 8 });
  const tiles = Array.from({ length: 12 });
</script>

<div class="sk-page" data-theme={t} role="status" aria-label="Cargando plantillas">
  <header class="sk-nav">
    <div class="sk-wrap sk-row">
      <span class="sk b" style="width:30px;height:30px;border-radius:9px"></span>
      <span class="sk" style="width:120px"></span>
      <span class="sk hide-md" style="width:70px;margin-left:24px"></span>
      <span class="sk hide-md" style="width:110px"></span>
      <span class="sk hide-md" style="width:110px"></span>
      <span class="sk b" style="width:40px;height:40px;border-radius:999px;margin-left:auto"></span>
      <span class="sk b" style="width:118px;height:40px;border-radius:10px"></span>
    </div>
  </header>

  <section class="sk-hero">
    <div class="sk-tiles" aria-hidden="true">
      {#each tiles as _, i (i)}<span class="sk b tile"></span>{/each}
    </div>
    <div class="sk-wrap sk-copy">
      <span class="sk" style="width:180px;height:12px"></span>
      <span class="sk h" style="width:min(520px, 100%)"></span>
      <span class="sk h" style="width:min(460px, 90%)"></span>
      <span class="sk h" style="width:min(380px, 75%)"></span>
      <span class="sk" style="width:min(520px, 100%);margin-top:14px"></span>
      <span class="sk" style="width:min(440px, 85%)"></span>
      <div class="sk-btns">
        <span class="sk b" style="width:170px;height:48px;border-radius:10px"></span>
        <span class="sk b" style="width:150px;height:48px;border-radius:10px"></span>
      </div>
    </div>
  </section>

  <section class="sk-wrap sk-cat">
    <span class="sk" style="width:280px;height:28px"></span>
    <div class="sk-grid">
      {#each cards as _, i (i)}
        <div class="sk-card">
          <span class="sk b" style="width:34px;height:34px;border-radius:10px"></span>
          <span class="sk" style="width:70%;height:16px"></span>
          <span class="sk" style="width:100%"></span>
          <span class="sk" style="width:85%"></span>
        </div>
      {/each}
    </div>
  </section>
</div>

<style>
  .sk-page {
    --g: #0a0c10; --s: #12161c; --sk: #1a1f27; --shine: rgba(255, 255, 255, 0.06); --line: rgba(255, 255, 255, 0.08);
    min-height: 100vh; background: var(--g); overflow: hidden;
  }
  .sk-page[data-theme='light'] { --g: #f6f6f3; --s: #ffffff; --sk: #e1e4e9; --shine: rgba(255, 255, 255, 0.75); --line: #dde3ea; }
  .sk-wrap { width: min(1200px, 100% - 48px); margin-inline: auto; }

  /* Bloque gris con un brillo que lo recorre (solo transform: barato). */
  .sk { position: relative; display: block; height: 12px; border-radius: 6px; background: var(--sk); overflow: hidden; }
  .sk.b { display: block; }
  .sk.h { height: clamp(30px, 4vw, 52px); border-radius: 10px; }
  .sk::after {
    content: ''; position: absolute; inset: 0; transform: translateX(-100%);
    background: linear-gradient(90deg, transparent, var(--shine), transparent);
    animation: shine 1.4s ease-in-out infinite;
  }
  @keyframes shine { to { transform: translateX(100%); } }

  .sk-nav { border-bottom: 1px solid var(--line); }
  .sk-row { display: flex; align-items: center; gap: 12px; min-height: 64px; }

  .sk-hero { position: relative; min-height: calc(100svh - 64px); display: grid; align-items: center; }
  .sk-copy { position: relative; z-index: 1; display: grid; gap: 12px; justify-items: start; }
  .sk-btns { display: flex; gap: 12px; margin-top: 18px; }
  .sk-tiles {
    position: absolute; top: 6%; right: 4%; width: 46%; display: grid; grid-template-columns: repeat(3, 1fr); gap: 16px;
    transform: rotate(8deg); opacity: 0.55;
  }
  .sk-tiles .tile { height: 96px; border-radius: 14px; background: var(--s); border: 1px solid var(--line); }

  .sk-cat { display: grid; gap: 26px; padding: 64px 0; border-top: 1px solid var(--line); }
  .sk-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(min(280px, 100%), 1fr)); gap: 16px; }
  .sk-card { display: grid; gap: 12px; padding: 20px; border-radius: 14px; background: var(--s); border: 1px solid var(--line); }

  @media (max-width: 1023px) {
    .hide-md { display: none; }
    .sk-tiles { width: 80%; right: -10%; opacity: 0.3; }
  }
  @media (max-width: 639px) {
    .sk-wrap { width: calc(100% - 32px); }
    .sk-hero { align-items: end; padding-bottom: 48px; }
    .sk-btns { flex-direction: column; width: 100%; }
    .sk-btns .sk { width: 100% !important; }
  }
  @media (prefers-reduced-motion: reduce) { .sk::after { animation: none; } }
</style>
