<script lang="ts">
  import { embedUrl, appBlockTypes, type Block } from './model';
  import AppBlocks from './AppBlocks.svelte';
  import { getSiteSlug } from './context';
  import { sendRequest, type RequestKind } from './api';

  // Pinta un bloque. Con `editing`, los textos se editan sobre la página (al salir del campo se guardan).
  let { block, editing = false, onText }: {
    block: Block;
    editing?: boolean;
    onText?: (path: (string | number)[], value: string) => void;
  } = $props();

  const d = $derived(block.data);
  let sent = $state('');
  let fName = $state('');
  let fContact = $state('');
  let fMsg = $state('');
  let fErr = $state('');
  let sending = $state(false);
  const slug = getSiteSlug();
  async function submitForm(e: SubmitEvent) {
    e.preventDefault();
    if (editing) return;
    fErr = fName.trim().length < 2 || fContact.trim().length < 3 ? 'Escribe tu nombre y un teléfono o correo.' : '';
    if (fErr) return;
    if (!slug) { sent = d.done; return; }
    sending = true;
    try {
      const r = await sendRequest(slug, { kind: (d.kind || 'contacto') as RequestKind, name: fName.trim(), contact: fContact.trim(), message: fMsg.trim() });
      sent = `${d.done} Folio ${r.folio}.`;
      fName = ''; fContact = ''; fMsg = '';
    } catch (err) {
      fErr = (err as Error).message;
    } finally {
      sending = false;
    }
  }

  function edit(node: HTMLElement, path: (string | number)[]) {
    let p = path;
    const sync = (on: boolean) => {
      if (on) node.setAttribute('contenteditable', 'plaintext-only');
      else node.removeAttribute('contenteditable');
      node.spellcheck = on;
    };
    sync(editing);
    const save = () => onText?.(p, node.innerText.trim());
    const key = (e: KeyboardEvent) => {
      if (e.key === 'Escape') node.blur();
      // Enter guarda en textos de una línea; Shift+Enter hace salto en párrafos.
      if (e.key === 'Enter' && !e.shiftKey && node.dataset.multi !== '1') { e.preventDefault(); node.blur(); }
    };
    node.addEventListener('blur', save);
    node.addEventListener('keydown', key);
    return {
      update(next: (string | number)[]) { p = next; sync(editing); },
      destroy() { node.removeEventListener('blur', save); node.removeEventListener('keydown', key); },
    };
  }
  const go = (e: MouseEvent) => { if (editing) e.preventDefault(); };
</script>

<section
  class="blk t-{block.type} bg-{block.style.bg} sp-{block.style.space}"
  class:center={block.style.align === 'center'}
  class:hide-phone={block.style.hidePhone}
  class:hide-desktop={block.style.hideDesktop}
  id={block.type === 'form' ? 'contacto' : undefined}
>
  <div class="in">
    {#if block.type === 'hero'}
      <div class="hero l-{d.layout}" class:noimg={!d.image || d.layout === 'none'}>
        <div class="hero-copy">
          {#if d.eyebrow || editing}<p class="eyebrow" use:edit={['eyebrow']}>{d.eyebrow}</p>{/if}
          <h1 use:edit={['title']} data-multi="1">{d.title}</h1>
          {#if d.text || editing}<p class="lede" use:edit={['text']} data-multi="1">{d.text}</p>{/if}
          {#if d.button}<a class="btn" href={d.link || '#'} onclick={go}><span use:edit={['button']}>{d.button}</span></a>{/if}
        </div>
        {#if d.image && d.layout !== 'none'}<figure class="hero-img"><img src={d.image} alt="" /></figure>{/if}
      </div>
    {:else if block.type === 'text'}
      <div class="text">
        {#if d.title || editing}<h2 use:edit={['title']}>{d.title}</h2>{/if}
        <p class="body" use:edit={['body']} data-multi="1">{d.body}</p>
      </div>
    {:else if block.type === 'image'}
      {#if d.src}<figure class="pic" style="aspect-ratio: {d.ratio}"><img src={d.src} alt={d.alt} /></figure>
      {:else}<div class="empty-pic" style="aspect-ratio: {d.ratio}">Elige una imagen en el panel de la derecha</div>{/if}
    {:else if block.type === 'gallery'}
      {#if d.title || editing}<h2 use:edit={['title']}>{d.title}</h2>{/if}
      <div class="gal" style="--cols: {d.cols}">
        {#each d.items as it, i (i)}<figure class="pic"><img src={it.src} alt={it.alt} loading="lazy" /></figure>{/each}
      </div>
    {:else if block.type === 'features'}
      {#if d.title || editing}<h2 use:edit={['title']}>{d.title}</h2>{/if}
      <div class="feat" style="--n: {Math.min(4, Math.max(1, d.items.length))}">
        {#each d.items as it, i (i)}
          <div class="f"><h3 use:edit={['items', i, 'title']}>{it.title}</h3><p use:edit={['items', i, 'text']} data-multi="1">{it.text}</p></div>
        {/each}
      </div>
    {:else if block.type === 'menu'}
      {#if d.title || editing}<h2 use:edit={['title']}>{d.title}</h2>{/if}
      <ul class="menu">
        {#each d.items as it, i (i)}
          <li>
            <span class="m-name" use:edit={['items', i, 'name']}>{it.name}</span>
            <span class="m-dots" aria-hidden="true"></span>
            <span class="m-price" use:edit={['items', i, 'price']}>{it.price}</span>
            {#if it.note || editing}<span class="m-note" use:edit={['items', i, 'note']}>{it.note}</span>{/if}
          </li>
        {/each}
      </ul>
    {:else if block.type === 'cards'}
      {#if d.title || editing}<h2 use:edit={['title']}>{d.title}</h2>{/if}
      <div class="cards">
        {#each d.items as it, i (i)}
          <article class="card">
            {#if it.image}<figure class="pic"><img src={it.image} alt="" loading="lazy" /></figure>{/if}
            <div class="card-body">
              <h3 use:edit={['items', i, 'title']}>{it.title}</h3>
              {#if it.text || editing}<p use:edit={['items', i, 'text']} data-multi="1">{it.text}</p>{/if}
              {#if it.price || editing}<span class="price" use:edit={['items', i, 'price']}>{it.price}</span>{/if}
            </div>
          </article>
        {/each}
      </div>
    {:else if block.type === 'stats'}
      <dl class="stats">
        {#each d.items as it, i (i)}<div><dt use:edit={['items', i, 'label']}>{it.label}</dt><dd use:edit={['items', i, 'value']}>{it.value}</dd></div>{/each}
      </dl>
    {:else if block.type === 'cta'}
      <div class="cta">
        <div><h2 use:edit={['title']}>{d.title}</h2>{#if d.text || editing}<p use:edit={['text']} data-multi="1">{d.text}</p>{/if}</div>
        {#if d.button}<a class="btn" href={d.link || '#'} onclick={go}><span use:edit={['button']}>{d.button}</span></a>{/if}
      </div>
    {:else if block.type === 'visit'}
      <div class="visit">
        <div>
          <h2 class="big" use:edit={['place']}>{d.place}</h2>
          {#if d.detail || editing}<p class="lede" use:edit={['detail']} data-multi="1">{d.detail}</p>{/if}
          {#if d.button}<a class="link" href="https://www.google.com/maps/search/?api=1&query={encodeURIComponent(d.place)}" target="_blank" rel="noopener" onclick={go}><span use:edit={['button']}>{d.button}</span> →</a>{/if}
        </div>
        <dl class="hours">{#each d.items as it, i (i)}<div><dt use:edit={['items', i, 'day']}>{it.day}</dt><dd use:edit={['items', i, 'hours']}>{it.hours}</dd></div>{/each}</dl>
      </div>
    {:else if block.type === 'faq'}
      {#if d.title || editing}<h2 use:edit={['title']}>{d.title}</h2>{/if}
      <div class="faq">
        {#each d.items as it, i (i)}
          <details open={editing}><summary><span use:edit={['items', i, 'q']}>{it.q}</span></summary><p use:edit={['items', i, 'a']} data-multi="1">{it.a}</p></details>
        {/each}
      </div>
    {:else if block.type === 'form'}
      <div class="form-wrap">
        <div><h2 use:edit={['title']}>{d.title}</h2>{#if d.text || editing}<p class="lede" use:edit={['text']} data-multi="1">{d.text}</p>{/if}</div>
        <form class="form" onsubmit={submitForm} novalidate>
          <label><span>Nombre</span><input autocomplete="name" bind:value={fName} maxlength="80" disabled={editing} /></label>
          <label><span>Teléfono o correo</span><input bind:value={fContact} maxlength="120" disabled={editing} /></label>
          <label class="full"><span>Mensaje</span><textarea rows="3" bind:value={fMsg} maxlength="2000" disabled={editing}></textarea></label>
          {#if fErr}<p class="err full" role="alert">{fErr}</p>{/if}
          <button class="btn full" type="submit" disabled={sending}><span use:edit={['button']}>{sending ? 'Enviando…' : d.button}</span></button>
          {#if sent}<p class="ok full" role="status">{sent}</p>{/if}
        </form>
      </div>
    {:else if block.type === 'quote'}
      <figure class="quote">
        <blockquote use:edit={['text']} data-multi="1">{d.text}</blockquote>
        <figcaption use:edit={['who']}>{d.who}</figcaption>
      </figure>
    {:else if block.type === 'video'}
      {#if d.title || editing}<h2 use:edit={['title']}>{d.title}</h2>{/if}
      {#if embedUrl(d.url)}
        <div class="video"><iframe src={embedUrl(d.url)} title={d.title || 'Video'} loading="lazy" allow="encrypted-media; picture-in-picture" allowfullscreen></iframe></div>
      {:else}<div class="empty-pic" style="aspect-ratio: 16/9">Pega un enlace de YouTube o Vimeo en el panel de la derecha</div>{/if}
    {:else if appBlockTypes.includes(block.type)}
      {#if d.title || editing}<h2 use:edit={['title']}>{d.title}</h2>{/if}
      <AppBlocks {block} {editing} />
    {:else if block.type === 'spacer'}
      <hr class:line={d.line === 'line'} />
    {/if}
  </div>
</section>

<style>
  .blk { --pad: 72px; padding: var(--pad) 0; background: var(--paper); color: var(--ink); }
  .sp-s { --pad: 32px; }
  .sp-l { --pad: 112px; }
  .bg-soft { background: color-mix(in srgb, var(--ink) 5%, var(--paper)); }
  .bg-ink { background: var(--ink); color: var(--paper); }
  .bg-accent { background: var(--accent); color: #fff; }
  .in { width: min(var(--maxw), 100% - 48px); margin-inline: auto; }
  .center { text-align: center; }
  .center .in > :is(h2, .lede) { margin-inline: auto; }
  h1, h2, h3 { margin: 0; font-family: var(--hfont); font-weight: var(--hweight, 500); letter-spacing: -0.02em; text-wrap: balance; }
  h1 { font-size: clamp(2.4rem, 6cqi, 4.4rem); line-height: 1.02; }
  h2 { font-size: clamp(1.8rem, 3.6cqi, 2.8rem); line-height: 1.08; margin-bottom: 28px; }
  h3 { font-size: 1.25rem; line-height: 1.2; }
  p { margin: 0; }
  .eyebrow { margin-bottom: 16px; font-size: 0.9rem; font-weight: 600; color: var(--accent); }
  .bg-ink .eyebrow, .bg-accent .eyebrow { color: inherit; opacity: 0.8; }
  .lede { margin-top: 18px; max-width: 34rem; font-size: 1.08rem; line-height: 1.6; opacity: 0.78; }
  .btn {
    display: inline-flex; align-items: center; justify-content: center; min-height: 50px; margin-top: 28px; padding: 0 26px;
    border: 0; border-radius: var(--btn-radius); background: var(--ink); color: var(--paper); font: 600 1rem var(--bfont); text-decoration: none; cursor: pointer;
    transition: background-color 160ms, transform 120ms;
  }
  .btn:hover { background: var(--accent); }
  .btn:active { transform: translateY(1px); }
  .bg-ink .btn { background: var(--paper); color: var(--ink); }
  .bg-ink .btn:hover { background: var(--accent); color: #fff; }
  .bg-accent .btn { background: #fff; color: var(--accent); }
  .link { display: inline-block; margin-top: 20px; color: inherit; font-weight: 600; text-underline-offset: 4px; }
  .pic { margin: 0; overflow: hidden; border-radius: var(--radius); background: color-mix(in srgb, var(--ink) 8%, var(--paper)); }
  .pic img, .hero-img img { display: block; width: 100%; height: 100%; object-fit: cover; transition: transform 600ms cubic-bezier(0.2, 0.7, 0.2, 1); }
  .pic:hover img { transform: scale(1.025); }
  .empty-pic { display: grid; place-items: center; padding: 20px; border: 1.5px dashed color-mix(in srgb, var(--ink) 30%, transparent); border-radius: var(--radius); font-size: 0.95rem; opacity: 0.7; text-align: center; }

  .hero { display: grid; grid-template-columns: 5fr 6fr; gap: 56px; align-items: center; }
  .hero.l-left .hero-img { order: -1; }
  .hero.l-below, .hero.noimg { grid-template-columns: 1fr; }
  .hero.l-below .hero-img { aspect-ratio: 21 / 9; }
  .hero-img { margin: 0; aspect-ratio: 4 / 3; overflow: hidden; border-radius: var(--radius); }
  .center .hero-copy { display: flex; flex-direction: column; align-items: center; }

  .text .body { max-width: 42rem; font-size: 1.1rem; line-height: 1.7; white-space: pre-line; opacity: 0.85; }
  .center .text .body { margin-inline: auto; }
  .gal { display: grid; grid-template-columns: repeat(var(--cols), 1fr); gap: 12px; }
  .gal .pic { aspect-ratio: 4 / 3; }
  .feat { display: grid; grid-template-columns: repeat(var(--n), 1fr); gap: 32px; }
  .f { padding-top: 18px; border-top: 1px solid currentColor; border-color: color-mix(in srgb, currentColor 25%, transparent); }
  .f p { margin-top: 8px; line-height: 1.55; opacity: 0.75; }
  .menu { list-style: none; margin: 0; padding: 0; border-top: 1px solid currentColor; }
  .menu li { display: grid; grid-template-columns: auto 1fr auto; align-items: baseline; gap: 4px 12px; padding: 18px 0; border-bottom: 1px solid color-mix(in srgb, currentColor 18%, transparent); text-align: left; }
  .m-name { font-size: 1.12rem; font-weight: 500; }
  .m-dots { border-bottom: 1px dotted currentColor; opacity: 0.35; transform: translateY(-4px); }
  .m-price { font-family: var(--hfont); font-size: 1.2rem; font-variant-numeric: tabular-nums; }
  .m-note { grid-column: 1 / -1; font-size: 0.92rem; opacity: 0.65; }
  .cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); gap: 24px; text-align: left; }
  .card .pic { aspect-ratio: 4 / 5; }
  .card-body { padding-top: 14px; }
  .card-body p { margin-top: 6px; line-height: 1.5; opacity: 0.72; }
  .price { display: inline-block; margin-top: 8px; font-family: var(--hfont); font-size: 1.2rem; }
  .stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); margin: 0; border-top: 1px solid color-mix(in srgb, currentColor 25%, transparent); }
  .stats div { padding: 18px 20px 0 0; }
  .stats dt { font-size: 0.9rem; opacity: 0.7; }
  .stats dd { margin: 4px 0 0; font-family: var(--hfont); font-size: 2.2rem; }
  .cta { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 24px; }
  .center .cta { flex-direction: column; justify-content: center; }
  .cta h2 { margin: 0; }
  .cta p { margin-top: 10px; opacity: 0.8; }
  .cta .btn { margin-top: 0; }
  .visit { display: grid; grid-template-columns: 1fr 1fr; gap: 56px; align-items: end; text-align: left; }
  .big { font-size: clamp(2.4rem, 6cqi, 4.6rem); line-height: 0.98; margin: 0; }
  .hours { margin: 0; }
  .hours div { display: flex; justify-content: space-between; gap: 16px; padding: 12px 0; border-bottom: 1px solid color-mix(in srgb, currentColor 18%, transparent); }
  .hours dd { margin: 0; font-weight: 600; }
  .faq { max-width: 46rem; text-align: left; }
  .center .faq { margin-inline: auto; }
  details { border-bottom: 1px solid color-mix(in srgb, currentColor 18%, transparent); }
  summary { padding: 18px 0; font-size: 1.1rem; font-weight: 600; cursor: pointer; list-style: none; }
  summary::after { content: '+'; float: right; opacity: 0.6; }
  details[open] summary::after { content: '−'; }
  details p { padding-bottom: 18px; line-height: 1.6; opacity: 0.78; white-space: pre-line; }
  .form-wrap { display: grid; grid-template-columns: 5fr 6fr; gap: 48px; text-align: left; }
  .form { display: grid; grid-template-columns: 1fr 1fr; gap: 14px; }
  .form label { display: flex; flex-direction: column; gap: 6px; font-size: 0.9rem; font-weight: 600; }
  .form .full { grid-column: 1 / -1; }
  .form input, .form textarea { width: 100%; min-height: 48px; padding: 10px 12px; border: 1px solid color-mix(in srgb, currentColor 22%, transparent); border-radius: var(--radius); background: color-mix(in srgb, #fff 60%, transparent); color: inherit; font: inherit; font-size: 16px; box-shadow: none; }
  .bg-ink .form :is(input, textarea) { background: color-mix(in srgb, #fff 8%, transparent); }
  .form .btn { margin-top: 4px; }
  .err { color: #c0392b; font-size: 0.9rem; }
  .ok { padding: 12px 14px; border-radius: var(--radius); background: color-mix(in srgb, #2f7d4f 15%, transparent); }
  .quote { max-width: 46rem; margin: 0; }
  .center .quote { margin-inline: auto; }
  blockquote { margin: 0; font-family: var(--hfont); font-size: clamp(1.6rem, 3.4cqi, 2.4rem); line-height: 1.25; white-space: pre-line; }
  blockquote::before { content: '“'; }
  blockquote::after { content: '”'; }
  figcaption { margin-top: 16px; font-size: 0.95rem; opacity: 0.7; }
  .video { aspect-ratio: 16 / 9; overflow: hidden; border-radius: var(--radius); background: #000; }
  .video iframe { width: 100%; height: 100%; border: 0; }
  hr { margin: 0; border: 0; height: 0; }
  hr.line { border-top: 1px solid color-mix(in srgb, currentColor 22%, transparent); }
  .t-spacer { --pad: 24px; }

  /* Edición sobre la página: un contorno discreto donde se puede escribir. */
  .blk :global([contenteditable]) { outline: 1px dashed transparent; outline-offset: 4px; border-radius: 3px; cursor: text; transition: outline-color 150ms; }
  .blk :global([contenteditable]:hover) { outline-color: color-mix(in srgb, currentColor 40%, transparent); }
  .blk :global([contenteditable]:focus) { outline: 2px solid var(--accent); }

  @container page (max-width: 720px) {
    .blk { --pad: 48px; }
    .sp-l { --pad: 64px; }
    .in { width: calc(100% - 32px); }
    .hero, .visit, .form-wrap { grid-template-columns: 1fr; gap: 28px; }
    .hero.l-left .hero-img { order: 0; }
    .gal { grid-template-columns: repeat(2, 1fr); }
    .feat { grid-template-columns: 1fr; gap: 20px; }
    .form { grid-template-columns: 1fr; }
    .hide-phone { display: none; }
  }
  @container page (min-width: 721px) { .hide-desktop { display: none; } }
  @media (prefers-reduced-motion: reduce) { .pic img, .btn { transition: none; } .pic:hover img { transform: none; } }
</style>
