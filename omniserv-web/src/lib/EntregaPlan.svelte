<script lang="ts">
  // Lo que se entrega con un plan pagado: instalables y plantillas que cubren sus servicios.
  // Se usa al terminar el pago (Contratar) y en "Mi cuenta" por cada negocio.
  import { Monitor, Smartphone, Download, ExternalLink } from 'lucide-svelte';
  import { posUrl, posUrlCon, androidUrlFor, appDePlantilla, appDelPlan, nombreApp, windowsUrlFor, windowsPorPlantilla, type AppPlantilla } from './descargas';
  import { CUSTOM_PLAN_ID, templatesForPayment, verticals, type CustomPlan, type Template } from './offerings';

  // `verticalId`: el giro elegido al contratar ('' si el plan se armó a mano).
  // `email`: el del dueño, para abrir el punto de venta con el correo ya escrito (D.35).
  let { serviceIds, custom = null, verticalId = '', email = '' }: { serviceIds: readonly string[]; custom?: CustomPlan | null; verticalId?: string; email?: string } = $props();

  const hasCaja = $derived(serviceIds.includes('caja'));
  const hasInventario = $derived(serviceIds.includes('inventario'));
  const unlocked = $derived(templatesForPayment(serviceIds, custom));
  const negocio = $derived(unlocked.filter((t) => t.side === 'negocio'));
  const consumidor = $derived(unlocked.filter((t) => t.side === 'consumidor'));
  const isVertical = (id: string) => verticals.some((v) => v.id === id);
  // La app de Android de la primera plantilla del plan que tenga app propia (D.14); si no, la general.
  const androidUrl = $derived(androidUrlFor(negocio.find((t) => appDePlantilla(t.id))?.id));
  // En Windows no hay app general (D.25): el giro elegido o, en un plan armado a mano, la plantilla
  // más cercana a sus servicios.
  // Restaurante no tiene un servicio propio, así que el cliente puede cambiarla.
  const sugerida = $derived(appDelPlan([verticalId], serviceIds));
  let elegida = $state<AppPlantilla | null>(null);
  const app = $derived(elegida ?? sugerida);
  const windowsUrl = $derived(windowsUrlFor(app));
  const apps = Object.keys(nombreApp) as AppPlantilla[];

  // Los giros no tienen demo propia: se abren en el punto de venta del negocio.
  function hrefOf(t: Template): string {
    if (t.id === CUSTOM_PLAN_ID) return '';
    return isVertical(t.id) ? posUrl : `/?t=${t.id}`;
  }
</script>

{#snippet card(t: Template)}
  {@const href = hrefOf(t)}
  {#if href}
    <a class="tpl" {href} target="_blank" rel="noopener">
      <strong>{t.name}</strong>
      <span>{t.summary}</span>
      <em>{isVertical(t.id) ? 'Abrir en mi negocio' : 'Ver plantilla'} <ExternalLink size={12} /></em>
    </a>
  {:else}
    <article class="tpl"><strong>{t.name}</strong><span>{t.summary}</span></article>
  {/if}
{/snippet}

<section class="entrega">
  <h2>Instala y empieza</h2>
  <p class="muted">Entra con tu correo{email ? ` (${email})` : ''}: te mandamos un código de 6 dígitos y no necesitas contraseña. Es el mismo acceso en el navegador, en Windows y en Android. Para una caja compartida, activa la computadora con el código de activación y entra con un PIN de 4 dígitos. <a href="/primeros-pasos#pasos" target="_blank" rel="noopener">Primeros pasos</a></p>
  <div class="installs">
    <article class="install">
      <Monitor size={20} />
      <strong>Panel y punto de venta en el navegador</strong>
      <span>Funciona en cualquier PC o tablet sin descargar nada. En Chrome o Edge, el botón "Instalar" de la barra de direcciones lo deja como app.</span>
      {#if posUrl}
        <a class="btn-solid go" href={posUrlCon(email)} target="_blank" rel="noopener">Entrar a mi negocio <ExternalLink size={14} /></a>
      {:else}
        <span class="soon">El enlace llega en el correo de bienvenida.</span>
      {/if}
    </article>
    <article class="install">
      <Smartphone size={20} />
      <strong>App para Android</strong>
      <span>Para {hasInventario ? 'conteos, recepciones y escaneo de códigos' : 'cobrar y consultar desde el celular'}. Instálala, toca "Mi negocio" y entra con tu correo y tu contraseña (la pones en el punto de venta: Ajustes → Mi contraseña) o con un código de activación de Ajustes.</span>
      {#if androidUrl}
        <a class="btn-solid go" href={androidUrl} download>Descargar para Android <Download size={14} /></a>
      {:else}
        <span class="soon">En preparación: te avisaremos por correo cuando esté en Google Play.</span>
      {/if}
    </article>
    {#if hasCaja || windowsPorPlantilla}
      <article class="install">
        <Download size={20} />
        <strong>{nombreApp[app]} para Windows</strong>
        <span>La app de tu plantilla para la computadora: sigue vendiendo sin internet e imprime tickets. Sincroniza al volver la conexión.</span>
        {#if !verticalId && windowsUrl}
          <label class="cual">Plantilla de tu app
            <select value={app} onchange={(e) => (elegida = e.currentTarget.value as AppPlantilla)}>
              {#each apps as a (a)}<option value={a}>{nombreApp[a].replace('OmniServ ', '')}{a === sugerida ? ' (recomendada)' : ''}</option>{/each}
            </select>
          </label>
        {/if}
        {#if windowsUrl}
          <a class="btn-solid go" href={windowsUrl} rel="noopener">Descargar instalador (.exe) <Download size={14} /></a>
        {:else}
          <span class="soon">En preparación. Mientras tanto, usa el punto de venta en el navegador.</span>
        {/if}
      </article>
    {/if}
  </div>

  <h2>Plantillas de este plan</h2>
  <p class="muted">Entran las plantillas cuyos servicios cubre el plan. Ábrelas para ver cómo funcionan.</p>
  <h3>Para tu negocio</h3>
  {#if negocio.length === 0}
    <p class="empty">Este plan no cubre una plantilla de giro.</p>
  {:else}
    <div class="tpls">{#each negocio as t (t.id)}{@render card(t)}{/each}</div>
  {/if}
  <h3>Para tus clientes</h3>
  {#if serviceIds.includes('escaparate')}
    <p class="muted">Tu sitio y tu tienda en línea se editan y se publican en <a href={posUrl} target="_blank" rel="noopener">tu negocio</a>, sección "Sitio web". Estas plantillas muestran cómo se ven.</p>
  {/if}
  {#if consumidor.length === 0}
    <p class="empty">Este plan no cubre una plantilla de consumidor.</p>
  {:else}
    <div class="tpls">{#each consumidor as t (t.id)}{@render card(t)}{/each}</div>
  {/if}
</section>

<style>
  .entrega h2 { margin: 28px 0 4px; font-size: 22px; }
  .entrega h3 { font-size: 14px; font-weight: 800; margin: 20px 0 10px; text-transform: uppercase; letter-spacing: 0.05em; color: var(--ink-2); }
  .muted { color: var(--ink-3); font-size: 14px; margin: 0; }
  .installs { display: grid; gap: 10px; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); margin-top: 12px; }
  .install { display: flex; flex-direction: column; gap: 6px; padding: 16px; border: 1px solid var(--line-2); border-radius: var(--r); background: var(--surface); }
  .install > span { font-size: 13px; color: var(--ink-2); line-height: 1.4; }
  .go { margin-top: auto; display: inline-flex; align-items: center; justify-content: center; gap: 6px; text-decoration: none; font-size: 14px; padding: 10px 14px; }
  .cual { display: flex; flex-direction: column; gap: 4px; margin-top: 4px; font-size: 12px; font-weight: 700; color: var(--ink-2); }
  .cual select { font: inherit; font-size: 14px; font-weight: 600; padding: 8px 10px; border: 1px solid var(--line-2); border-radius: 8px; background: var(--surface); color: var(--ink); }
  .soon { margin-top: auto; font-size: 12px !important; font-weight: 600; padding: 8px 10px; border: 1px dashed var(--line-2); border-radius: 8px; }
  .tpls { display: grid; gap: 10px; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); }
  .tpl {
    display: flex; flex-direction: column; gap: 4px; text-align: left; text-decoration: none;
    background: var(--surface); color: var(--ink); padding: 12px; border-radius: var(--r-sm);
    border: 2px solid var(--border-strong, var(--ink)); box-shadow: 3px 3px 0 var(--shadow-hard, var(--ink));
    transition: transform 0.15s ease, box-shadow 0.15s ease;
  }
  a.tpl:hover { transform: translateY(-1px); box-shadow: 4px 4px 0 var(--shadow-hard, var(--ink)); }
  .tpl strong { font-size: 13.5px; font-weight: 800; }
  .tpl span { font-size: 13px; color: var(--ink-2); line-height: 1.4; }
  .tpl em { margin-top: auto; padding-top: 6px; font-style: normal; font-size: 12px; font-weight: 700; display: inline-flex; align-items: center; gap: 4px; }
  .empty { font-size: 13.5px; color: var(--ink-3); padding: 12px; border: 1px dashed var(--line-2); border-radius: 6px; margin: 0; }
</style>
