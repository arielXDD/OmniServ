<script lang="ts">
  import { onMount } from 'svelte';
  import { ExternalLink, PenLine, Check, X, RotateCcw } from 'lucide-svelte';
  import { api, ApiError } from '../lib/api';

  // Sitio web del negocio: dirección pública, estado y las solicitudes que mandan los clientes
  // desde los formularios del sitio (contacto, pedido, apartado, cotización, reserva).
  let { webUrl }: { webUrl: string } = $props();

  type Req = { id: string; kind: string; name: string; contact: string; message: string; payload: Record<string, unknown>; status: string; created_at: string };
  let slug = $state('');
  let published = $state(false);
  let publishedAt = $state<string | null>(null);
  let reqs = $state<Req[]>([]);
  let filter = $state<'nueva' | 'todas'>('nueva');
  let loading = $state(true);
  let error = $state('');

  const kindLabel: Record<string, string> = { contacto: 'Contacto', pedido: 'Pedido', apartado: 'Apartado', cotizacion: 'Cotización', reserva: 'Reserva' };
  const shown = $derived(filter === 'nueva' ? reqs.filter((r) => r.status === 'nueva') : reqs);
  // Con la web en el mismo dominio (modo presentación, webUrl vacío) se muestra la dirección completa.
  const webBase = webUrl || location.origin;
  const siteUrl = $derived(slug ? `${webBase}/?sitio=${slug}` : '');
  const editorUrl = `${webBase}/?editor=blanco`;
  const when = (iso: string) => new Date(iso).toLocaleString('es-MX', { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' });
  const detail = (p: Record<string, unknown>) => {
    const parts: string[] = [];
    for (const [k, v] of Object.entries(p ?? {})) {
      if (Array.isArray(v)) parts.push(v.map((l) => Object.values(l as Record<string, unknown>).join(' · ')).join('; '));
      else if (v !== '' && v !== null && v !== undefined) parts.push(`${k}: ${v}`);
    }
    return parts.join(' — ');
  };

  async function load() {
    loading = true; error = '';
    try {
      const info = await api<{ slug: string; published: boolean; published_at: string | null }>('/site');
      slug = info.slug; published = info.published; publishedAt = info.published_at;
      reqs = await api<Req[]>('/site/requests');
    } catch (e) {
      error = e instanceof ApiError && e.status === 403 ? 'Tu plan no incluye el módulo Escaparate o tu usuario no es dueño ni administrador.' : (e as Error).message;
    } finally { loading = false; }
  }
  async function setStatus(r: Req, status: string) {
    const prev = r.status;
    r.status = status;
    try { await api(`/site/requests/${r.id}`, 'PATCH', { status }); }
    catch (e) { r.status = prev; error = (e as Error).message; }
  }
  onMount(load);
</script>

<section class="wrap">
  <div class="card head">
    <div>
      <h3>Tu sitio</h3>
      {#if loading}<p class="muted">Cargando…</p>
      {:else if slug}
        <p><span class="dot" class:on={published}></span>{published ? `Publicado${publishedAt ? ` el ${when(publishedAt)}` : ''}` : 'Sin publicar'}</p>
        {#if published}<a class="url" href={siteUrl} target="_blank" rel="noopener">{siteUrl} <ExternalLink size={14} /></a>{/if}
      {/if}
    </div>
    <a class="btn-solid" href={editorUrl} target="_blank" rel="noopener"><PenLine size={16} /> Abrir el editor</a>
  </div>

  <div class="card">
    <div class="row-head">
      <h3>Solicitudes de clientes</h3>
      <div class="seg" role="group" aria-label="Filtro">
        <button type="button" aria-pressed={filter === 'nueva'} onclick={() => (filter = 'nueva')}>Nuevas ({reqs.filter((r) => r.status === 'nueva').length})</button>
        <button type="button" aria-pressed={filter === 'todas'} onclick={() => (filter = 'todas')}>Todas ({reqs.length})</button>
      </div>
    </div>
    {#if error}<p class="err">{error}</p>{/if}
    {#if !loading && shown.length === 0}
      <p class="muted">{filter === 'nueva' ? 'No hay solicitudes nuevas.' : 'Aún no llegan solicitudes. Publica tu sitio para recibirlas.'}</p>
    {/if}
    <ul class="reqs">
      {#each shown as r (r.id)}
        <li class:done={r.status !== 'nueva'}>
          <div class="r-main">
            <span class="kind k-{r.kind}">{kindLabel[r.kind] ?? r.kind}</span>
            <strong>{r.name}</strong>
            <a href={r.contact.includes('@') ? `mailto:${r.contact}` : `tel:${r.contact.replace(/[^\d+]/g, '')}`}>{r.contact}</a>
            <span class="muted">{when(r.created_at)} · folio {r.id.slice(0, 6).toUpperCase()}</span>
            {#if r.message}<p class="msg">{r.message}</p>{/if}
            {#if detail(r.payload)}<p class="msg small">{detail(r.payload)}</p>{/if}
          </div>
          <div class="r-act">
            {#if r.status === 'nueva'}
              <button type="button" class="btn-outline" onclick={() => setStatus(r, 'atendida')}><Check size={15} /> Atendida</button>
              <button type="button" class="btn-outline" onclick={() => setStatus(r, 'descartada')} aria-label="Descartar"><X size={15} /></button>
            {:else}
              <span class="muted">{r.status === 'atendida' ? 'Atendida' : 'Descartada'}</span>
              <button type="button" class="btn-outline" onclick={() => setStatus(r, 'nueva')} aria-label="Marcar como nueva"><RotateCcw size={14} /></button>
            {/if}
          </div>
        </li>
      {/each}
    </ul>
  </div>
</section>

<style>
  .wrap { display: grid; gap: 16px; }
  .card { padding: 20px; background: #fff; border: 1px solid var(--divider-line, #e2e8f0); border-radius: 12px; }
  .head { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 16px; }
  h3 { margin: 0 0 6px; font-size: 16px; }
  p { margin: 0; }
  .muted { color: var(--text-secondary, #64748b); font-size: 13px; }
  .dot { display: inline-block; width: 8px; height: 8px; margin-right: 8px; border-radius: 99px; background: #cbd5e1; }
  .dot.on { background: #16a34a; }
  .url { display: inline-flex; align-items: center; gap: 4px; margin-top: 6px; color: #2563eb; font-size: 13px; word-break: break-all; }
  .btn-solid, .btn-outline { display: inline-flex; align-items: center; gap: 6px; min-height: 40px; padding: 0 14px; border-radius: 8px; font-weight: 600; font-size: 13px; text-decoration: none; cursor: pointer; }
  .btn-solid { background: #0f172a; color: #fff; border: 0; }
  .btn-outline { background: #fff; color: #0f172a; border: 1px solid #e2e8f0; }
  .btn-outline:hover { border-color: #94a3b8; }
  .row-head { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 12px; margin-bottom: 8px; }
  .seg { display: inline-flex; gap: 2px; padding: 3px; border-radius: 9px; background: #f1f5f9; }
  .seg button { min-height: 32px; padding: 0 12px; border: 0; border-radius: 7px; background: transparent; color: #475569; font-size: 12.5px; font-weight: 600; cursor: pointer; }
  .seg button[aria-pressed='true'] { background: #fff; color: #0f172a; box-shadow: 0 1px 2px rgba(0, 0, 0, 0.1); }
  .err { color: #b91c1c; font-size: 13px; margin: 6px 0; }
  .reqs { list-style: none; margin: 0; padding: 0; }
  .reqs li { display: flex; justify-content: space-between; gap: 16px; padding: 14px 0; border-top: 1px solid #f1f5f9; }
  .reqs li.done { opacity: 0.6; }
  .r-main { display: flex; flex-wrap: wrap; align-items: baseline; gap: 4px 10px; min-width: 0; }
  .r-main a { color: #2563eb; font-size: 13px; }
  .kind { padding: 2px 8px; border-radius: 99px; background: #f1f5f9; font-size: 11.5px; font-weight: 700; }
  .k-pedido, .k-apartado { background: #e0f2fe; color: #075985; }
  .k-cotizacion { background: #fef3c7; color: #92400e; }
  .k-reserva { background: #dcfce7; color: #166534; }
  .msg { flex-basis: 100%; font-size: 13.5px; color: #1e293b; }
  .msg.small { font-size: 12.5px; color: #475569; }
  .r-act { display: flex; align-items: center; gap: 6px; flex: none; }
</style>
