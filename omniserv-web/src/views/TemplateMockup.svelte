<script lang="ts">
  interface Props {
    id: string;
    surface: 'phone' | 'web';
  }

  let { id, surface }: Props = $props();

  const urls: Record<string, string> = {
    'tablero-dueno': 'panel.omniserv.app/hoy',
    'pos-mostrador': 'pos.omniserv.app/caja-1',
    'pos-restaurante': 'pos.omniserv.app/salon',
    'inventario-admin': 'panel.omniserv.app/inventario',
    'agenda-salon': 'panel.omniserv.app/agenda',
    'compras-prov': 'panel.omniserv.app/compras',
    'personal-turnos': 'panel.omniserv.app/turnos',
    'listas-precio': 'panel.omniserv.app/precios',
    'conteo-escritorio': 'panel.omniserv.app/conteo',
    'tienda-ecommerce': 'tienda.omniserv.app',
    'portal-citas': 'citas.omniserv.app',
    'catalogo-b2b': 'mayoreo.omniserv.app',
    vitrina: 'stock.omniserv.app',
    'tu-cuenta': 'cuenta.omniserv.app',
    'taller-pos': 'taller.omniserv.app/ot-408',
    'editor-sitio': 'editor.omniserv.app',
    'sitio-panaderia': 'miga.omniserv.app',
    'sitio-floreria': 'tallo.omniserv.app',
    'sitio-forja': 'ceniza.omniserv.app',
    'sitio-dental': 'alba.omniserv.app',
    'sitio-estudio': 'pulso.omniserv.app',
    'sitio-reparacion': 'circuito.omniserv.app',
    'sitio-contable': 'cifra.omniserv.app',
    'sitio-hotel': 'casonaencino.omniserv.app',
  };
</script>

<div class="device-wrap" class:is-phone={surface === 'phone'} aria-hidden="true">
  {#if surface === 'phone'}
    <div class="phone">
      <span class="phone-notch"></span>
      <div class="phone-screen">
        <div class="phone-status">
          <span>9:41</span>
          <span class="st-icons"><i></i><i></i></span>
        </div>
        <div class="phone-body">
          <img src="/plantillas/{id}.webp" alt="" loading="lazy" decoding="async" />
        </div>
        <span class="phone-home"></span>
      </div>
    </div>
  {:else}
    <div class="laptop">
      <div class="laptop-lid">
        <span class="laptop-cam"></span>
        <div class="laptop-screen">
          <div class="win-bar">
            <span class="dots"><i></i><i></i><i></i></span>
            <span class="win-url">{urls[id] ?? 'app.omniserv.app'}</span>
          </div>
          <div class="laptop-body">
            <img src="/plantillas/{id}.webp" alt="" loading="lazy" decoding="async" />
          </div>
        </div>
      </div>
      <div class="laptop-base"><span class="laptop-lip"></span></div>
    </div>
  {/if}
</div>

<style>
  .device-wrap {
    width: 100%;
    height: 100%;
    display: grid;
    place-items: center;
    padding: 14px 12px 10px;
    contain: layout style;
    user-select: none;
  }

  /* ===== LAPTOP / COMPUTADORA ===== */
  .laptop {
    width: 100%;
    max-width: 300px;
    display: flex;
    flex-direction: column;
    align-items: center;
    transition: transform 280ms cubic-bezier(0.2, 0.7, 0.2, 1);
  }
  .laptop-lid {
    position: relative;
    width: 92%;
    aspect-ratio: 16 / 10.4;
    padding: 7px 7px 6px;
    border-radius: 10px 10px 3px 3px;
    background: linear-gradient(160deg, #272d38 0%, #141820 100%);
    border: 1px solid rgba(255, 255, 255, 0.14);
    box-shadow: 0 18px 34px -16px rgba(0, 0, 0, 0.55);
    display: flex;
    flex-direction: column;
  }
  .laptop-cam {
    position: absolute;
    top: 2.5px;
    left: 50%;
    width: 3px;
    height: 3px;
    border-radius: 50%;
    transform: translateX(-50%);
    background: rgba(255, 255, 255, 0.28);
  }
  .laptop-screen {
    flex: 1;
    min-height: 0;
    border-radius: 5px;
    overflow: hidden;
    background: #f8fafc;
    display: flex;
    flex-direction: column;
  }
  .win-bar {
    height: 15px;
    padding: 0 6px;
    background: #e2e8f0;
    border-bottom: 1px solid rgba(15, 23, 42, 0.08);
    display: flex;
    align-items: center;
    gap: 6px;
    flex-shrink: 0;
  }
  .dots { display: inline-flex; gap: 3px; }
  .dots i { width: 4px; height: 4px; border-radius: 50%; background: #94a3b8; display: block; }
  .dots i:nth-child(1) { background: #f87171; }
  .dots i:nth-child(2) { background: #fbbf24; }
  .dots i:nth-child(3) { background: #34d399; }
  .win-url {
    flex: 1;
    font-size: 6.5px;
    line-height: 1;
    color: #475569;
    background: rgba(255, 255, 255, 0.72);
    padding: 2px 6px;
    border-radius: 3px;
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }
  .laptop-body { flex: 1; min-height: 0; display: flex; }
  .laptop-base {
    position: relative;
    width: 100%;
    height: 8px;
    border-radius: 2px 2px 9px 9px;
    background: linear-gradient(180deg, #475569 0%, #262e3b 55%, #151922 100%);
    box-shadow: 0 8px 18px -6px rgba(0, 0, 0, 0.45);
  }
  .laptop-lip {
    position: absolute;
    top: 0;
    left: 50%;
    width: 34px;
    height: 3px;
    transform: translateX(-50%);
    border-radius: 0 0 4px 4px;
    background: rgba(15, 23, 42, 0.55);
  }

  /* ===== CELULAR / SMARTPHONE ===== */
  .phone {
    position: relative;
    width: 138px;
    height: 242px;
    padding: 5px;
    border-radius: 22px;
    background: linear-gradient(155deg, #2b3240 0%, #131720 100%);
    border: 1px solid rgba(255, 255, 255, 0.16);
    box-shadow: 0 20px 34px -16px rgba(0, 0, 0, 0.6);
    display: flex;
    transition: transform 280ms cubic-bezier(0.2, 0.7, 0.2, 1);
  }
  .phone-notch {
    position: absolute;
    top: 8px;
    left: 50%;
    z-index: 3;
    width: 28px;
    height: 6px;
    border-radius: 999px;
    transform: translateX(-50%);
    background: #0f131a;
  }
  .phone-screen {
    position: relative;
    flex: 1;
    min-height: 0;
    border-radius: 17px;
    overflow: hidden;
    background: #f8fafc;
    display: flex;
    flex-direction: column;
  }
  .phone-status {
    height: 14px;
    padding: 3px 8px 0;
    display: flex;
    align-items: center;
    justify-content: space-between;
    font-size: 6px;
    font-weight: 700;
    color: #334155;
    background: rgba(255, 255, 255, 0.9);
    flex-shrink: 0;
  }
  .st-icons { display: inline-flex; gap: 2px; align-items: center; }
  .st-icons i { width: 6px; height: 3.5px; border-radius: 1px; background: #334155; opacity: 0.65; display: block; }
  .phone-body { flex: 1; min-height: 0; display: flex; }
  .phone-home {
    position: absolute;
    bottom: 3px;
    left: 50%;
    width: 32px;
    height: 2.5px;
    border-radius: 999px;
    transform: translateX(-50%);
    background: rgba(15, 23, 42, 0.28);
    z-index: 2;
  }

  /* Captura real de la plantilla (scripts/capturar-plantillas.py), alineada arriba; lo que sobra se recorta. */
  .phone-body, .laptop-body { background: #ffffff; overflow: hidden; align-items: flex-start; }
  img { display: block; width: 100%; height: auto; }
</style>
