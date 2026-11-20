<script lang="ts">
  import { onMount } from 'svelte';
  import { initialTheme } from '../lib/theme';

  // Aviso informativo: el sitio solo guarda lo necesario (tema, pruebas de plantillas, avance del pago),
  // así que no hay nada que aceptar o rechazar; solo se avisa y se recuerda que ya se leyó.
  const KEY = 'omniserv-aviso-cookies';
  let open = $state(true);
  try { open = localStorage.getItem(KEY) !== '1'; } catch { /* sin almacenamiento: se muestra cada visita */ }
  let theme = $state(initialTheme());
  onMount(() => {
    const follow = (e: Event) => (theme = (e as CustomEvent<'light' | 'dark'>).detail);
    window.addEventListener('omniserv-tema', follow);
    return () => window.removeEventListener('omniserv-tema', follow);
  });

  function close() {
    open = false;
    try { localStorage.setItem(KEY, '1'); } catch { /* sin almacenamiento: dura la visita */ }
  }
</script>

{#if open}
  <div class="aviso os-theme" data-theme={theme} role="region" aria-label="Aviso de cookies">
    <p>No usamos cookies de rastreo. Tu navegador solo guarda tu tema, tus pruebas de plantillas y el avance del pago. <a href="/cookies">Más información</a></p>
    <button type="button" onclick={close}>Entendido</button>
  </div>
{/if}

<style>
  .aviso {
    position: fixed; z-index: 100; left: 16px; bottom: 16px; max-width: 420px;
    display: flex; flex-direction: column; gap: 12px; padding: 16px 18px;
    background: var(--surface); border: 1px solid var(--line-2); border-radius: var(--r); box-shadow: var(--soft-shadow), 0 16px 40px -20px rgba(0, 0, 0, 0.35);
  }
  p { margin: 0; font-size: 0.9rem; line-height: 1.5; color: var(--ink-2); }
  a { color: var(--accent); font-weight: 600; }
  button {
    align-self: flex-start; min-height: 40px; padding: 0 16px; border: 0; border-radius: var(--r-sm); cursor: pointer;
    background: var(--solid-bg); color: var(--solid-ink); font: inherit; font-weight: 600; font-size: 0.9rem;
  }
  button:hover { background: var(--solid-hover); }
  button:focus-visible, a:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
  /* En celular va a lo ancho, sobre la barra del carrito de "Arma tu plan" si la hay. */
  @media (max-width: 639px) {
    .aviso { left: 12px; right: 12px; bottom: 12px; max-width: none; }
    button { min-height: 44px; }
  }
</style>
