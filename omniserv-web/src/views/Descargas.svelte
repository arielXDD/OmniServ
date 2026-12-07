<script lang="ts">
  // D.8: página pública de descargas y primeros pasos (/primeros-pasos). No hay app general
  // (D.25): cada plantilla tiene la suya para Windows y Android; el panel y punto de venta
  // también se abre en el navegador e instala como app (PWA).
  import { ArrowLeft, Monitor, Smartphone, Globe, Download } from 'lucide-svelte';
  import { posUrl, androidUrlFor, nombreApp, windowsUrlFor, type AppPlantilla } from '../lib/descargas';
  import { initialTheme } from '../lib/theme';

  const theme = initialTheme();
  $effect(() => { document.title = 'Descargas y primeros pasos · OmniServ'; });

  // Plantilla de la galería que representa a cada app (para el enlace de Android).
  const apps: { id: AppPlantilla; plantilla: string; para: string }[] = [
    { id: 'mostrador', plantilla: 'pos-mostrador', para: 'Tiendas, abarrotes, farmacia, ferretería, refaccionaria, boutique y talleres.' },
    { id: 'restaurante', plantilla: 'pos-restaurante', para: 'Restaurantes, cafeterías y bares: mesas, comandas y cuenta dividida.' },
    { id: 'salon', plantilla: 'agenda-salon', para: 'Salones, barberías y estéticas: agenda por persona y cobro.' },
    { id: 'inventario', plantilla: 'inventario-movil', para: 'Almacén e inventario: existencias, compras y conteos.' },
  ];

  const pasos: { titulo: string; texto: string }[] = [
    { titulo: 'Arma tu plan y paga', texto: 'En "Arma tu plan" elige tu giro o los servicios que necesitas. Tu correo queda como la llave de tu negocio: con él entras desde cualquier lado, sin volver a pagar.' },
    { titulo: 'Entra a tu negocio', texto: 'Ábrelo en el navegador ("Entrar a mi negocio") o instala la app de tu plantilla para Windows. Escribe tu correo, toca "Enviarme un código" y escribe los 6 dígitos. No necesitas contraseña; si quieres una, ponla en Ajustes → Mi contraseña. En una caja compartida usa el código de activación (OMNI-…) que te dimos al pagar: activas esa computadora una vez y luego cada quien entra con su PIN.' },
    { titulo: 'Vincula esta computadora', texto: 'En Ajustes toca "Vincular esta terminal en un paso" y vuelve a entrar. Así las ventas que hagas sin internet se envían solas al volver la conexión.' },
    { titulo: 'Da de alta tus productos', texto: 'En Inventario escribe nombre, precio y existencias. Aparecen al momento en Cobrar.' },
    { titulo: 'Abre el turno y cobra', texto: 'Abre el turno con el fondo de caja, toca los productos y cobra en efectivo, tarjeta o transferencia. El ticket se imprime o se copia.' },
    { titulo: 'Publica tu sitio (si tu plan lo incluye)', texto: 'En "Sitio web" abre el editor, cambia textos e imágenes y toca "Publicar". Tus clientes lo ven en la dirección que te muestra.' },
  ];
</script>

<div class="desc os-theme" data-theme={theme}>
  <header class="top">
    <div class="wrap top-row">
      <a class="brand" href="/"><img class="mark" src="/logo_sinfondo-96.png" width="30" height="30" alt="" />OmniServ</a>
      <a class="back" href="/"><ArrowLeft size={16} aria-hidden="true" /> Volver al inicio</a>
    </div>
  </header>

  <main class="wrap body">
    <h1>Descargas y primeros pasos</h1>
    <p class="lede">Cada plantilla tiene su propia app. Instala la de tu negocio o úsalo desde el navegador: es el mismo negocio, con los mismos datos.</p>

    <section class="nav-web">
      <div class="ico"><Globe size={20} /></div>
      <div class="txt">
        <h2>En el navegador</h2>
        <p>Funciona en cualquier computadora, tablet o celular sin descargar nada. En Chrome o Edge, el botón "Instalar" de la barra de direcciones lo deja como app; en iPhone, Compartir → "Agregar a inicio". Si ya entraste una vez, abre y cobra aunque no haya internet.</p>
      </div>
      {#if posUrl}<a class="btn solid" href={posUrl}>Entrar a mi negocio</a>{/if}
    </section>

    <h2 class="sec">Apps por plantilla</h2>
    <div class="apps">
      {#each apps as a (a.id)}
        {@const win = windowsUrlFor(a.id)}
        {@const apk = androidUrlFor(a.plantilla)}
        <article class="app">
          <h3>{nombreApp[a.id]}</h3>
          <p>{a.para}</p>
          <div class="acts">
            {#if win}
              <a class="btn solid" href={win} download><Monitor size={15} /> Windows (.exe)</a>
            {:else}
              <span class="pend"><Monitor size={15} /> Windows: en preparación</span>
            {/if}
            {#if apk}
              <a class="btn ghost" href={apk} download><Smartphone size={15} /> Android (.apk)</a>
            {:else}
              <span class="pend"><Smartphone size={15} /> Android: en preparación</span>
            {/if}
          </div>
        </article>
      {/each}
    </div>
    <p class="nota"><Download size={14} /> Las apps piden el correo de tu plan (con un código o tu contraseña): sin un plan contratado no muestran datos. En Android, permite "instalar apps desconocidas" al abrir la APK. En Windows, si aparece "Windows protegió tu PC", toca "Más información" → "Ejecutar de todas formas".</p>

    <h2 class="sec" id="pasos">Primeros pasos</h2>
    <ol class="pasos">
      {#each pasos as p, i (p.titulo)}
        <li><span class="num">{i + 1}</span><div><strong>{p.titulo}</strong><p>{p.texto}</p></div></li>
      {/each}
    </ol>
    <p class="cta"><a class="btn solid" href="/?plan">Arma tu plan</a> <a class="btn ghost" href="/?cuenta">Mi cuenta</a></p>
  </main>

  <footer class="foot"><div class="wrap">© {new Date().getFullYear()} OmniServ · <a href="/terminos">Términos</a> · <a href="/privacidad">Privacidad</a></div></footer>
</div>

<style>
  .desc { min-height: 100vh; display: flex; flex-direction: column; background: var(--ground); color: var(--ink); }
  .wrap { width: min(880px, 100% - 48px); margin-inline: auto; }
  .top { position: sticky; top: 0; z-index: 10; background: var(--ground); border-bottom: 1px solid var(--line); }
  .top-row { display: flex; align-items: center; justify-content: space-between; gap: 16px; min-height: 64px; }
  .brand { display: inline-flex; align-items: center; gap: 10px; font-weight: 700; color: var(--ink); text-decoration: none; }
  .mark { display: block; }
  .desc[data-theme='dark'] .mark { filter: invert(1); }
  .back { display: inline-flex; align-items: center; gap: 6px; min-height: 44px; font-size: 0.92rem; font-weight: 600; color: var(--ink-2); text-decoration: none; }
  .back:hover { color: var(--ink); }

  .body { flex: 1; padding: 36px 0 72px; }
  h1 { margin: 0; font-size: clamp(2rem, 5vw, 2.6rem); line-height: 1.1; letter-spacing: -0.03em; font-weight: 750; }
  .lede { margin: 14px 0 28px; font-size: 1.08rem; line-height: 1.6; color: var(--ink-2); max-width: 64ch; }
  h2 { margin: 0 0 6px; font-size: 1.15rem; font-weight: 680; }
  h2.sec { margin: 40px 0 14px; }
  h3 { margin: 0 0 6px; font-size: 1.05rem; font-weight: 680; }
  p { margin: 0; font-size: 0.96rem; line-height: 1.6; color: var(--ink-2); }

  .nav-web { display: grid; grid-template-columns: auto 1fr auto; gap: 16px; align-items: center; padding: 20px; border: 1px solid var(--line); border-radius: 12px; background: var(--surface, transparent); }
  .ico { width: 40px; height: 40px; border-radius: 10px; display: grid; place-items: center; background: var(--accent); color: #fff; }

  .apps { display: grid; grid-template-columns: repeat(auto-fill, minmax(380px, 1fr)); gap: 14px; }
  .app { padding: 18px; border: 1px solid var(--line); border-radius: 12px; display: flex; flex-direction: column; gap: 4px; }
  .acts { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 12px; }
  .pend { display: inline-flex; align-items: center; gap: 6px; font-size: 0.85rem; color: var(--ink-3); padding: 8px 2px; }
  .nota { display: flex; gap: 8px; align-items: baseline; margin-top: 14px; font-size: 0.88rem; color: var(--ink-3); }

  .btn { display: inline-flex; align-items: center; justify-content: center; gap: 7px; min-height: 40px; padding: 0 16px; border-radius: 999px; font-size: 0.92rem; font-weight: 650; text-decoration: none; white-space: nowrap; }
  .btn.solid { background: var(--ink); color: var(--ground); }
  .btn.ghost { border: 1px solid var(--line-2, var(--line)); color: var(--ink); }
  .btn:hover { opacity: 0.88; }

  .pasos { list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 14px; }
  .pasos li { display: flex; gap: 14px; align-items: flex-start; }
  .num { flex: none; width: 30px; height: 30px; border-radius: 50%; display: grid; place-items: center; font-weight: 750; font-size: 0.9rem; border: 1px solid var(--line-2, var(--line)); }
  .pasos strong { display: block; margin: 4px 0 2px; }
  .cta { display: flex; gap: 10px; flex-wrap: wrap; margin-top: 28px; }

  .foot { padding: 24px 0; border-top: 1px solid var(--line); font-size: 0.88rem; color: var(--ink-3); }
  .foot a { color: inherit; }
  a:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; border-radius: 4px; }

  @media (max-width: 639px) {
    .wrap { width: calc(100% - 32px); }
    .apps { grid-template-columns: 1fr; }
    .nav-web { grid-template-columns: 1fr; }
  }
</style>
