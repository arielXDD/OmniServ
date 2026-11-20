<script lang="ts">
  import BlockView from '../lib/builder/BlockView.svelte';
  import { fontsHref, themeStyle, type Page } from '../lib/builder/model';
  import { getPublicSite } from '../lib/builder/api';
  import { setSiteSlug } from '../lib/builder/context';

  // Sitio publicado de un negocio (?sitio=<slug>): lo que armó en el editor, con formularios que
  // mandan las solicitudes a su panel.
  let { slug }: { slug: string } = $props();
  // svelte-ignore state_referenced_locally
  setSiteSlug(slug);

  let page = $state<Page | null>(null);
  let error = $state('');
  // svelte-ignore state_referenced_locally
  getPublicSite(slug)
    .then((r) => {
      page = r.page;
      document.title = r.page.theme.name || 'Sitio';
      document.querySelector('meta[name="theme-color"]')?.setAttribute('content', r.page.theme.paper);
    })
    .catch((e) => (error = e.status === 404 ? 'Este sitio no existe o todavía no se publica.' : e.message));
</script>

<svelte:head><link rel="stylesheet" href={fontsHref} /></svelte:head>

{#if page}
  <div class="site" style={themeStyle(page.theme)}>
    {#each page.blocks as b (b.id)}<BlockView block={b} />{/each}
    <footer class="foot">{page.theme.name} · Hecho con <a href="/">OmniServ</a></footer>
  </div>
{:else if error}
  <main class="msg"><h1>Sitio no disponible</h1><p>{error}</p><a href="/">Ir a OmniServ</a></main>
{:else}
  <div class="loading" role="status" aria-label="Cargando sitio"></div>
{/if}

<style>
  .site { container: page / inline-size; min-height: 100vh; background: var(--paper); color: var(--ink); font-family: var(--bfont); }
  .foot { padding: 28px 24px; text-align: center; font-size: 13px; opacity: 0.65; border-top: 1px solid color-mix(in srgb, var(--ink) 12%, transparent); }
  .foot a { color: inherit; }
  .msg { display: grid; place-content: center; justify-items: center; gap: 10px; min-height: 100vh; padding: 24px; text-align: center; font-family: system-ui, sans-serif; color: #1b1b1b; }
  .msg h1 { margin: 0; font-size: 28px; }
  .msg p { margin: 0; color: #5d5f63; }
  .msg a { margin-top: 8px; color: #2563eb; }
  .loading { position: fixed; top: 0; left: 0; width: 40%; height: 3px; background: #4c8dff; animation: load 1s ease-in-out infinite; }
  @keyframes load { from { transform: translateX(-100%); } to { transform: translateX(250%); } }
  @media (prefers-reduced-motion: reduce) { .loading { animation: none; width: 100%; opacity: 0.5; } }
</style>
