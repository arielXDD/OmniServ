<script lang="ts">
  import { ArrowLeft } from 'lucide-svelte';
  import { privacidad, terminos, cookies, ACTUALIZADO, type LegalDoc } from '../lib/legal';
  import { initialTheme } from '../lib/theme';

  type Page = 'privacidad' | 'terminos' | 'cookies';
  let { page }: { page: Page } = $props();

  const docs: Record<Page, LegalDoc> = { privacidad, terminos, cookies };
  const links: { id: Page; label: string }[] = [
    { id: 'terminos', label: 'Términos de uso' },
    { id: 'privacidad', label: 'Aviso de privacidad' },
    { id: 'cookies', label: 'Cookies' },
  ];
  const doc = $derived(docs[page]);
  const theme = initialTheme();

  $effect(() => { document.title = `${doc.title} · OmniServ`; });
</script>

<div class="legal os-theme" data-theme={theme}>
  <header class="top">
    <div class="wrap top-row">
      <a class="brand" href="/"><img class="mark" src="/logo_sinfondo-96.png" width="30" height="30" alt="" />OmniServ</a>
      <a class="back" href="/"><ArrowLeft size={16} aria-hidden="true" /> Volver al inicio</a>
    </div>
  </header>

  <main class="wrap body">
    <nav class="tabs" aria-label="Documentos legales">
      {#each links as l (l.id)}
        <a href="/{l.id}" aria-current={l.id === page ? 'page' : undefined}>{l.label}</a>
      {/each}
    </nav>

    <article>
      <h1>{doc.title}</h1>
      <p class="lede">{doc.lede}</p>
      <p class="date">Última actualización: {ACTUALIZADO}</p>

      {#each doc.sections as s, i (s.h)}
        <section>
          <h2><span aria-hidden="true">{i + 1}.</span> {s.h}</h2>
          {#each s.p ?? [] as para, j (j)}<p>{para}</p>{/each}
          {#if s.list}
            <ul>{#each s.list as item, j (j)}<li>{item}</li>{/each}</ul>
          {/if}
          {#each s.after ?? [] as para, j (j)}<p>{para}</p>{/each}
        </section>
      {/each}
    </article>
  </main>

  <footer class="foot">
    <div class="wrap">© {new Date().getFullYear()} OmniServ</div>
  </footer>
</div>

<style>
  .legal { min-height: 100vh; display: flex; flex-direction: column; }
  .wrap { width: min(760px, 100% - 48px); margin-inline: auto; }
  .top { position: sticky; top: 0; z-index: 10; background: var(--ground); border-bottom: 1px solid var(--line); }
  .top-row { display: flex; align-items: center; justify-content: space-between; gap: 16px; min-height: 64px; }
  .brand { display: inline-flex; align-items: center; gap: 10px; font-weight: 700; color: var(--ink); text-decoration: none; }
  .mark { display: block; }
  .legal[data-theme='dark'] .mark { filter: invert(1); }
  .back {
    display: inline-flex; align-items: center; gap: 6px; min-height: 44px; padding: 0 4px;
    font-size: 0.92rem; font-weight: 600; color: var(--ink-2); text-decoration: none;
  }
  .back:hover { color: var(--ink); }

  .body { flex: 1; padding: 32px 0 72px; }
  .tabs { display: flex; flex-wrap: wrap; gap: 4px 20px; margin-bottom: 36px; border-bottom: 1px solid var(--line); }
  .tabs a {
    display: inline-flex; align-items: center; min-height: 44px; margin-bottom: -1px;
    font-size: 0.92rem; font-weight: 500; color: var(--ink-3); text-decoration: none; border-bottom: 2px solid transparent;
  }
  .tabs a:hover { color: var(--ink); }
  .tabs a[aria-current='page'] { color: var(--ink); border-bottom-color: var(--accent); }

  h1 { margin: 0; font-size: clamp(2rem, 5vw, 2.6rem); line-height: 1.1; letter-spacing: -0.03em; font-weight: 750; }
  .lede { margin: 14px 0 0; font-size: 1.08rem; line-height: 1.6; color: var(--ink-2); text-wrap: pretty; }
  .date { margin: 10px 0 0; font-size: 0.88rem; color: var(--ink-3); }
  section { margin-top: 36px; }
  h2 { margin: 0 0 10px; font-size: 1.15rem; font-weight: 680; letter-spacing: -0.015em; }
  h2 span { color: var(--ink-3); font-variant-numeric: tabular-nums; }
  section p, li { font-size: 0.98rem; line-height: 1.7; color: var(--ink-2); }
  section p { margin: 0 0 10px; }
  ul { margin: 0 0 10px; padding-left: 1.2em; }
  li { margin-bottom: 6px; }
  li::marker { color: var(--ink-3); }

  .foot { padding: 24px 0; border-top: 1px solid var(--line); font-size: 0.88rem; color: var(--ink-3); }
  a:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; border-radius: 4px; }

  @media (max-width: 639px) {
    .wrap { width: calc(100% - 32px); }
    .body { padding-top: 20px; }
  }
</style>
