<script lang="ts">
  import { ArrowLeft } from 'lucide-svelte';
  import { initialTheme } from '../lib/theme';

  const theme = initialTheme();
  document.title = 'Página no encontrada · OmniServ';
</script>

<div class="miss os-theme" data-theme={theme}>
  <header class="top">
    <a class="brand" href="/"><img class="mark" src="/logo_sinfondo-96.png" width="30" height="30" alt="" />OmniServ</a>
  </header>

  <main class="center">
    <p class="code" aria-hidden="true">404</p>
    <h1>Esta página no existe</h1>
    <p class="lede">La dirección no corresponde a ninguna sección. Revisa el enlace o vuelve al inicio para ver las plantillas y armar tu plan.</p>
    <div class="actions">
      <a class="btn solid" href="/"><ArrowLeft size={17} aria-hidden="true" /> Volver al inicio</a>
      <a class="btn ghost" href="/?plan">Arma tu plan</a>
    </div>
  </main>
</div>

<style>
  .miss { min-height: 100vh; display: flex; flex-direction: column; }
  .top { width: min(1200px, 100% - 48px); margin-inline: auto; display: flex; align-items: center; min-height: 64px; }
  .brand { display: inline-flex; align-items: center; gap: 10px; font-weight: 700; color: var(--ink); text-decoration: none; }
  .mark { display: block; }
  .miss[data-theme='dark'] .mark { filter: invert(1); }

  .center { flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center; text-align: center; padding: 24px 24px 96px; }
  .code {
    margin: 0; font-size: clamp(5rem, 18vw, 9rem); line-height: 1; font-weight: 800; letter-spacing: -0.06em;
    color: transparent; -webkit-text-stroke: 1.5px var(--line-2);
  }
  h1 { margin: 12px 0 0; font-size: clamp(1.7rem, 4vw, 2.3rem); letter-spacing: -0.03em; font-weight: 750; }
  .lede { margin: 14px 0 0; max-width: 34rem; font-size: 1.02rem; line-height: 1.6; color: var(--ink-2); text-wrap: pretty; }
  .actions { display: flex; flex-wrap: wrap; justify-content: center; gap: 12px; margin-top: 32px; }
  .btn {
    display: inline-flex; align-items: center; justify-content: center; gap: 8px; min-height: 48px; padding: 0 22px;
    border-radius: var(--r-sm); font-weight: 600; text-decoration: none; transition: background-color 160ms, color 160ms;
  }
  .btn.solid { background: var(--solid-bg); color: var(--solid-ink); }
  .btn.solid:hover { background: var(--solid-hover); }
  .btn.ghost { color: var(--ink-2); }
  .btn.ghost:hover { color: var(--ink); background: var(--hover); }
  a:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }

  @media (max-width: 639px) {
    .top { width: calc(100% - 32px); }
    .actions { flex-direction: column; align-self: stretch; }
  }
</style>
