<script lang="ts">
  // Splash propio (PWA.1, C6): mismo fondo que `background_color` del manifiesto (#faf9f6,
  // var(--bg-main)), así no hay salto de color entre el splash del sistema y la app.
  let { negocio = '' }: { negocio?: string } = $props();
  const icono = `${import.meta.env.BASE_URL}icons/icon-192.png`;
</script>

<div class="splash" role="status" aria-live="polite">
  <img src={icono} alt="" width="96" height="96" />
  <p class="nombre">{negocio || 'Mi negocio'}</p>
  <p class="sub">Punto de venta · OmniServ</p>
  <span class="barra" aria-hidden="true"><span></span></span>
  <span class="visually-hidden">Cargando…</span>
</div>

<style>
  .splash {
    position: fixed;
    inset: 0;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 6px;
    background: var(--bg-main, #faf9f6);
    z-index: 50;
  }
  img { border-radius: 22px; box-shadow: 0 10px 30px rgba(15, 23, 42, 0.15); margin-bottom: 12px; }
  .nombre { margin: 0; font-size: 1.25rem; font-weight: 800; color: #0f172a; }
  .sub { margin: 0; font-size: 0.9rem; color: #64748b; }
  .barra {
    margin-top: 18px;
    width: 120px;
    height: 4px;
    border-radius: 4px;
    background: #e2e8f0;
    overflow: hidden;
  }
  .barra span {
    display: block;
    width: 40%;
    height: 100%;
    background: #0f172a;
    border-radius: 4px;
    animation: ir 1.1s ease-in-out infinite;
  }
  @keyframes ir {
    from { transform: translateX(-100%); }
    to { transform: translateX(300%); }
  }
  @media (prefers-reduced-motion: reduce) {
    .barra span { animation: none; width: 100%; }
  }
  .visually-hidden {
    position: absolute;
    width: 1px;
    height: 1px;
    overflow: hidden;
    clip: rect(0 0 0 0);
  }
</style>
