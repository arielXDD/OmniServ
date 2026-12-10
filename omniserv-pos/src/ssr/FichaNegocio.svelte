<script module lang="ts">
  export type Bloque = { id: string; type: string; data: Record<string, any> };
  export type Ficha = {
    slug: string;
    apiBase: string; // https://api.ejemplo.com/api/v1
    posUrl: string; // URL de la PWA del punto de venta
    publicado: string; // fecha ISO de publicación
    page: { theme?: { accent?: string; paper?: string; ink?: string }; blocks: Bloque[] };
  };
</script>

<script lang="ts">
  // Ficha pública del negocio (PWA.6, C5). El servidor (server/ssr.mjs) la renderiza con
  // Svelte SSR a partir del sitio publicado del negocio, así llega como HTML completo (se ve
  // y se indexa sin JavaScript). En el navegador, entry-client.ts la hidrata con los mismos
  // datos y se vuelven interactivos "Compartir", el horario y el formulario de contacto.
  //
  // Nada de este componente toca `window` o `navigator` fuera de los manejadores de eventos:
  // así corre igual en el servidor.
  let { ficha }: { ficha: Ficha } = $props();

  const bloques = $derived(ficha.page?.blocks ?? []);
  const de = (tipo: string) => bloques.find((b) => b.type === tipo)?.data;
  const portada = $derived(de('hero') ?? {});
  const visita = $derived(de('visit'));
  const textos = $derived(bloques.filter((b) => b.type === 'text').map((b) => b.data));
  // Servicios y productos: listas de precios, tarjetas y columnas, en el orden del sitio.
  const ofertas = $derived(
    bloques
      .filter((b) => b.type === 'menu' || b.type === 'cards' || b.type === 'features')
      .map((b) => ({
        titulo: String(b.data.title ?? ''),
        items: ((b.data.items ?? []) as Record<string, string>[]).map((i) => ({
          nombre: i.name ?? i.title ?? '',
          nota: i.note ?? i.text ?? '',
          precio: i.price ?? '',
        })),
      })),
  );
  const nombre = $derived(
    ficha.slug
      .split('-')
      .filter(Boolean)
      .map((p) => p[0].toUpperCase() + p.slice(1))
      .join(' '),
  );
  const acento = $derived(ficha.page?.theme?.accent || '#0f172a');
  const apiOrigen = $derived(ficha.apiBase.replace(/\/api\/v1\/?$/, ''));
  const imagen = $derived.by(() => {
    const src = String(portada.image ?? '');
    if (!src) return '';
    return src.startsWith('/') ? apiOrigen + src : src;
  });
  const fecha = $derived(
    ficha.publicado ? new Date(ficha.publicado).toLocaleDateString('es-MX', { day: 'numeric', month: 'long', year: 'numeric' }) : '',
  );

  // ── Interactivo (después de hidratar) ──
  let verHorario = $state(false);
  let compartido = $state('');
  let form = $state({ name: '', contact: '', message: '' });
  let enviando = $state(false);
  let resultado = $state<{ ok: boolean; texto: string } | null>(null);

  async function compartir() {
    const url = location.href;
    try {
      if (navigator.share) await navigator.share({ title: nombre, text: String(portada.title ?? nombre), url });
      else {
        await navigator.clipboard.writeText(url);
        compartido = 'Enlace copiado';
      }
    } catch {
      compartido = '';
    }
  }

  async function enviar(e: Event) {
    e.preventDefault();
    enviando = true;
    resultado = null;
    try {
      const res = await fetch(`${ficha.apiBase}/public/sites/${ficha.slug}/requests`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ kind: 'contacto', ...form, payload: { origen: 'ficha' } }),
      });
      if (!res.ok) {
        const j = (await res.json().catch(() => ({}))) as { message?: string };
        throw new Error(j.message || 'No se pudo enviar');
      }
      resultado = { ok: true, texto: 'Listo: el negocio recibió tu mensaje.' };
      form = { name: '', contact: '', message: '' };
    } catch (err) {
      resultado = { ok: false, texto: err instanceof Error ? err.message : 'No se pudo enviar' };
    } finally {
      enviando = false;
    }
  }
</script>

<article class="ficha" style="--acento: {acento}">
  <header class="portada">
    <div>
      {#if portada.eyebrow}<p class="ante">{portada.eyebrow}</p>{/if}
      <h1>{nombre}</h1>
      {#if portada.title}<p class="lema">{portada.title}</p>{/if}
      {#if portada.text}<p class="texto">{portada.text}</p>{/if}
      <div class="acciones">
        <button type="button" class="btn" onclick={compartir}>Compartir</button>
        <a class="btn claro" href="#contacto">Contactar</a>
      </div>
      {#if compartido}<p class="nota" role="status">{compartido}</p>{/if}
    </div>
    {#if imagen}<img src={imagen} alt="" loading="eager" />{/if}
  </header>

  {#each textos as t}
    <section class="bloque">
      {#if t.title}<h2>{t.title}</h2>{/if}
      {#if t.body}<p>{t.body}</p>{/if}
    </section>
  {/each}

  {#each ofertas as o}
    {#if o.items.length}
      <section class="bloque">
        {#if o.titulo}<h2>{o.titulo}</h2>{/if}
        <ul class="lista">
          {#each o.items as i}
            <li>
              <div>
                <strong>{i.nombre}</strong>
                {#if i.nota}<span>{i.nota}</span>{/if}
              </div>
              {#if i.precio}<em>{i.precio}</em>{/if}
            </li>
          {/each}
        </ul>
      </section>
    {/if}
  {/each}

  {#if visita}
    <section class="bloque">
      <h2>Dónde estamos</h2>
      {#if visita.place}<p><strong>{visita.place}</strong></p>{/if}
      {#if visita.detail}<p>{visita.detail}</p>{/if}
      {#if (visita.items ?? []).length}
        <button type="button" class="btn claro" aria-expanded={verHorario} onclick={() => (verHorario = !verHorario)}>
          {verHorario ? 'Ocultar horario' : 'Ver horario'}
        </button>
        {#if verHorario}
          <ul class="lista">
            {#each visita.items as h}<li><span>{h.day}</span><em>{h.hours}</em></li>{/each}
          </ul>
        {/if}
      {/if}
    </section>
  {/if}

  <section class="bloque" id="contacto">
    <h2>Escríbenos</h2>
    <form onsubmit={enviar}>
      <input bind:value={form.name} placeholder="Tu nombre" required minlength="2" maxlength="80" />
      <input bind:value={form.contact} placeholder="Teléfono o correo" required minlength="3" maxlength="120" />
      <textarea bind:value={form.message} placeholder="¿En qué te ayudamos?" rows="3" maxlength="2000"></textarea>
      <button type="submit" class="btn" disabled={enviando}>{enviando ? 'Enviando…' : 'Enviar'}</button>
      {#if resultado}<p class="nota" class:error={!resultado.ok} role="status">{resultado.texto}</p>{/if}
    </form>
  </section>

  <footer>
    <span>Publicado {fecha}</span>
    <a href={ficha.posUrl}>¿Eres el dueño? Abre tu punto de venta</a>
  </footer>
</article>

<style>
  .ficha {
    max-width: 860px;
    margin: 0 auto;
    padding: 24px 16px 48px;
    color: #0f172a;
    font-family: 'Plus Jakarta Sans', system-ui, sans-serif;
  }
  .portada { display: grid; gap: 20px; align-items: center; padding: 24px 0; }
  @media (min-width: 720px) { .portada { grid-template-columns: 1.2fr 1fr; } }
  .portada img { width: 100%; border-radius: 18px; aspect-ratio: 4 / 3; object-fit: cover; }
  .ante { margin: 0; color: var(--acento); font-weight: 700; font-size: 0.85rem; text-transform: uppercase; letter-spacing: 0.05em; }
  h1 { margin: 6px 0; font-size: clamp(1.9rem, 5vw, 2.8rem); line-height: 1.1; }
  .lema { margin: 0 0 8px; font-size: 1.15rem; font-weight: 600; }
  .texto { margin: 0; color: #475569; line-height: 1.6; }
  .acciones { display: flex; gap: 10px; margin-top: 18px; flex-wrap: wrap; }
  .btn {
    display: inline-block;
    padding: 10px 18px;
    border-radius: 999px;
    border: 1px solid var(--acento);
    background: var(--acento);
    color: #fff;
    font: inherit;
    font-weight: 700;
    text-decoration: none;
    cursor: pointer;
  }
  .btn.claro { background: transparent; color: var(--acento); }
  .btn:disabled { opacity: 0.6; }
  .bloque { padding: 22px 0; border-top: 1px solid #e2e8f0; }
  h2 { margin: 0 0 12px; font-size: 1.3rem; }
  .bloque p { line-height: 1.6; color: #334155; }
  .lista { list-style: none; margin: 12px 0 0; padding: 0; display: grid; gap: 10px; }
  .lista li { display: flex; justify-content: space-between; gap: 16px; padding: 10px 0; border-bottom: 1px dashed #e2e8f0; }
  .lista li div { display: grid; }
  .lista span { color: #64748b; font-size: 0.9rem; }
  .lista em { font-style: normal; font-weight: 700; white-space: nowrap; }
  form { display: grid; gap: 10px; max-width: 480px; }
  input, textarea { padding: 10px 12px; border: 1px solid #cbd5e1; border-radius: 10px; font: inherit; }
  .nota { margin: 8px 0 0; color: #065f46; font-size: 0.9rem; }
  .nota.error { color: #b91c1c; }
  footer { display: flex; justify-content: space-between; gap: 12px; flex-wrap: wrap; padding-top: 22px; border-top: 1px solid #e2e8f0; color: #64748b; font-size: 0.85rem; }
  footer a { color: var(--acento); font-weight: 600; }
</style>
