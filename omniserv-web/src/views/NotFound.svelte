<script lang="ts">
  let { onHome }: { onHome: () => void } = $props();
</script>

<div class="miss">
  <header class="head">
    <div class="brand">
      <div class="logo"><img src="/logo_sinfondo-96.png" width="42" height="42" alt="" class="logo-img" /></div>
      <div>
        <h1>OmniServ</h1>
        <p>Plantillas y planes</p>
      </div>
    </div>
  </header>

  <section class="card">
    <div class="card-top">
      <span class="badge">404</span>
      <div>
        <h2>Esta página no existe</h2>
        <p>La dirección no corresponde a ninguna sección. El plan, la caja y las plantillas siguen en el inicio.</p>
      </div>
    </div>
    <button type="button" class="btn-solid" onclick={onHome}>Volver al inicio</button>
  </section>
</div>

<style>
  .miss {
    min-height: 100vh;
    background: #f8fafc;
    color: #0f172a;
    font-family: var(--font-sans, 'Plus Jakarta Sans', sans-serif);
    padding: 28px 20px 48px;
  }
  .head {
    max-width: 720px;
    margin: 0 auto 22px;
    padding-bottom: 18px;
    border-bottom: 2px solid #0f172a;
  }
  .brand { display: flex; align-items: center; gap: 14px; min-width: 0; }
  .logo {
    width: 42px;
    height: 42px;
    background: #0f172a;
    border-radius: 8px;
    border: 2px solid #0f172a;
    box-shadow: 2px 2px 0 #0f172a;
    display: flex;
    align-items: center;
    justify-content: center;
    flex: none;
    padding: 6px;
  }
  .logo-img { width: 100%; height: 100%; object-fit: contain; filter: brightness(0) invert(1); }
  h1 { margin: 0; font-size: 22px; font-weight: 800; letter-spacing: -0.4px; }
  .brand p { margin: 2px 0 0; color: #64748b; font-size: 13px; }
  .card {
    max-width: 720px;
    margin: 0 auto;
    background: #fff;
    border: 2px solid #0f172a;
    border-radius: 4px;
    box-shadow: 4px 4px 0 #0f172a;
    padding: 22px;
    display: flex;
    flex-direction: column;
    gap: 18px;
  }
  .card-top { display: flex; align-items: flex-start; gap: 14px; }
  .badge {
    flex: none;
    min-width: 52px;
    height: 36px;
    display: grid;
    place-items: center;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 4px;
    font-family: var(--font-mono, ui-monospace, monospace);
    font-size: 14px;
    font-weight: 700;
  }
  h2 { margin: 0 0 6px; font-size: 20px; font-weight: 800; letter-spacing: -0.3px; }
  .card p { margin: 0; color: #64748b; font-size: 14px; line-height: 1.45; }
  .btn-solid {
    align-self: flex-start;
    min-height: 44px;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    padding: 10px 16px;
    font: inherit;
    font-weight: 800;
    font-size: 14px;
    box-shadow: 3px 3px 0 #0f172a;
    cursor: pointer;
  }
  .btn-solid:hover { transform: translate(-1px, -1px); box-shadow: 4px 4px 0 #0f172a; }
  .btn-solid:focus-visible { outline: 2px solid #0284c7; outline-offset: 3px; }
  @media (max-width: 640px) {
    .miss { padding: 18px 14px 32px; }
    .card-top { flex-direction: column; }
    .btn-solid { align-self: stretch; text-align: center; }
  }
</style>
