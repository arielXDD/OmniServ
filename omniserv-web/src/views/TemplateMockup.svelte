<script lang="ts">
  interface Props {
    id: string;
    surface: 'phone' | 'web';
  }

  let { id, surface }: Props = $props();

  const urls: Record<string, string> = {
    'tablero-dueno': 'panel.omniserv.app/hoy',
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
  };
</script>

{#snippet phoneContent()}
  {#if id === 'inventario-movil'}
    <div class="ui p-ui" style="--a:#0284c7; --bg:#f8fafc; --ink:#0f172a">
      <div class="p-bar dark">
        <span class="p-brand">La Esmeralda</span>
        <span class="p-pill">POS #1</span>
      </div>
      <div class="p-scan">
        <div class="barcode" aria-hidden="true"><i></i><i></i><i></i><i></i><i></i><i></i><i></i></div>
        <span>Escanear código</span>
      </div>
      <div class="p-kpis">
        <div><b>428</b><span>SKUs</span></div>
        <div><b class="warn">12</b><span>Bajos</span></div>
        <div><b>3</b><span>Mermas</span></div>
      </div>
      <div class="p-list">
        <div class="p-row"><span>Aceite 1L</span><b class="ok">+24</b></div>
        <div class="p-row"><span>Arrachera kg</span><b class="warn">-3</b></div>
        <div class="p-row"><span>Leche ent.</span><b>48 pz</b></div>
      </div>
    </div>
  {:else if id === 'cobro-piso'}
    <div class="ui p-ui" style="--a:#0284c7; --bg:#f8fafc; --ink:#0f172a">
      <div class="p-bar">
        <span class="p-brand">El Clavo · Caja 2</span>
        <span class="p-dot ok"></span>
      </div>
      <div class="p-hero-num">
        <span>Total a cobrar</span>
        <strong>$1,240</strong>
      </div>
      <div class="p-chips">
        <i class="on">Efectivo</i><i>Tarjeta</i><i>Fiado</i>
      </div>
      <div class="p-list">
        <div class="p-row"><span>Taladro 1/2"</span><b>$980</b></div>
        <div class="p-row"><span>Brocas x6</span><b>$260</b></div>
      </div>
      <div class="p-cta">Cobrar ticket</div>
    </div>
  {:else if id === 'agenda-staff'}
    <div class="ui p-ui" style="--a:#4f46e5; --bg:#eef2ff; --ink:#1e1b4b">
      <div class="p-bar">
        <span class="p-brand">Estudio Norte</span>
        <span class="p-pill">Hoy</span>
      </div>
      <div class="p-focus">
        <span class="p-sub">Siguiente · 11:30</span>
        <strong>Corte + Barba</strong>
        <span class="p-sub">Mateo R. · Silla 2</span>
      </div>
      <div class="p-chips">
        <i class="on">Llegó</i><i>Listo</i>
      </div>
      <div class="p-list">
        <div class="p-row"><span>12:30 · Tinte</span><b class="ok">Conf.</b></div>
        <div class="p-row"><span>13:30 · Libre</span><b class="muted">Hueco</b></div>
      </div>
    </div>
  {:else if id === 'ruta-reparto'}
    <div class="ui p-ui" style="--a:#059669; --bg:#f0fdf4; --ink:#064e3b">
      <div class="p-bar">
        <span class="p-brand">Ruta 7 · 08:30</span>
        <span class="p-pill">3/5</span>
      </div>
      <div class="p-prog"><span style="width:62%"></span></div>
      <div class="p-list">
        <div class="p-stop done"><b>#1 Col. Centro</b><span>Entregado</span></div>
        <div class="p-stop active"><b>#2 Av. Juárez 412</b><span>Tocar portón azul</span></div>
        <div class="p-stop"><b>#3 Mercado Norte</b><span>Pendiente</span></div>
      </div>
      <div class="p-cta">Marcar entregado</div>
    </div>
  {:else if id === 'cocina-mano'}
    <div class="ui p-ui" style="--a:#d97706; --bg:#fffbeb; --ink:#451a03">
      <div class="p-bar">
        <span class="p-brand">La Mesa · Cocina</span>
        <span class="p-pill">4</span>
      </div>
      <div class="p-ticket">
        <div class="p-th"><b>Mesa 4</b><span class="warn">11m</span></div>
        <div class="p-td">2× Arrachera · Sin cebolla</div>
        <div class="p-td">1× Agua horchata</div>
      </div>
      <div class="p-ticket ready">
        <div class="p-th"><b>Mesa 2</b><span class="ok">Listo</span></div>
        <div class="p-td">3× Tacos pastor</div>
      </div>
      <div class="p-cta">Pasar a listo</div>
    </div>
  {:else if id === 'corte-turno'}
    <div class="ui p-ui mono" style="--a:#0284c7; --bg:#f8fafc; --ink:#0f172a">
      <div class="p-bar">
        <span class="p-brand">Refacc. Vial</span>
        <span class="p-pill">Tarde</span>
      </div>
      <div class="p-list">
        <div class="p-row"><span>Esperado</span><b>$8,450</b></div>
        <div class="p-row"><span>Contado</span><b>$8,450</b></div>
      </div>
      <div class="p-diff ok">
        <span>Diferencia</span>
        <strong>$0.00</strong>
      </div>
      <div class="p-list">
        <div class="p-row"><span>Tarjetas</span><b>$3,120</b></div>
        <div class="p-row"><span>Firma</span><b>A. Ruiz</b></div>
      </div>
      <div class="p-cta">Cerrar turno</div>
    </div>
  {:else if id === 'menu-qr'}
    <div class="ui p-ui" style="--a:#ea580c; --bg:#fafaf9; --ink:#1c1917">
      <div class="p-bar dark">
        <span class="p-brand">Bistró Omni</span>
        <span class="p-pill">Mesa 6</span>
      </div>
      <div class="p-chips">
        <i class="on">Fuertes</i><i>Bebidas</i><i>Postre</i>
      </div>
      <div class="p-dish">
        <span class="dish-img warm"></span>
        <div class="dish-tx"><b>Rib Eye 350g</b><span>$340</span></div>
        <span class="dish-add">+</span>
      </div>
      <div class="p-dish">
        <span class="dish-img herb"></span>
        <div class="dish-tx"><b>Pasta Pesto</b><span>$195</span></div>
        <span class="dish-add">+</span>
      </div>
      <div class="p-cta">Ver orden · $535</div>
    </div>
  {:else}
    <!-- encargo -->
    <div class="ui p-ui" style="--a:#d97706; --bg:#fffbeb; --ink:#1c1917">
      <div class="p-bar">
        <span class="p-brand">Pick-up Express</span>
        <span class="p-pill">24h</span>
      </div>
      <div class="p-list">
        <div class="p-row"><span>Llave Stilson</span><b>$290</b></div>
        <div class="p-row"><span>Cinta 5m</span><b>$95</b></div>
      </div>
      <div class="p-qr-box">
        <div class="mini-qr" aria-hidden="true">
          <i></i><i></i><i></i><i></i>
          <i></i><i></i><i></i><i></i>
          <i></i><i></i><i></i><i></i>
        </div>
        <div class="qr-meta">
          <b>Folio #PK-19</b>
          <span>Recoge en caja</span>
        </div>
      </div>
      <div class="p-cta">Apartar ahora</div>
    </div>
  {/if}
{/snippet}

{#snippet webContent()}
  {#if id === 'tablero-dueno'}
    <div class="ui w-ui" style="--a:#0284c7; --bg:#f8fafc; --ink:#0f172a">
      <div class="w-side">
        <i class="on"></i><i></i><i></i><i></i>
      </div>
      <div class="w-main">
        <div class="w-head"><b>Umbral Retail · Hoy</b><span class="w-badge ok">+14%</span></div>
        <div class="w-kpis">
          <div><span>Ventas hoy</span><b>$18,920</b></div>
          <div><span>Tickets</span><b>42</b></div>
          <div><span>Stock bajo</span><b class="warn">4</b></div>
        </div>
        <div class="w-chart" aria-hidden="true">
          <i style="height:36%"></i><i style="height:54%"></i><i style="height:46%"></i>
          <i style="height:72%"></i><i style="height:64%"></i><i style="height:88%" class="hi"></i><i style="height:96%" class="hi"></i>
        </div>
      </div>
    </div>
  {:else if id === 'compras-prov'}
    <div class="ui w-ui col" style="--a:#4f46e5; --bg:#eef2ff; --ink:#1e1b4b">
      <div class="w-head"><b>Órdenes a proveedores</b><span class="w-btn">+ Nueva</span></div>
      <div class="w-table">
        <div class="w-tr th"><span>Proveedor</span><span>Estado</span><span>Total</span></div>
        <div class="w-tr"><span>Truper Centro</span><span class="w-badge">En camino</span><b>$14,200</b></div>
        <div class="w-tr"><span>Cables Norte</span><span class="w-badge ok">Recibido</span><b>$6,850</b></div>
        <div class="w-tr"><span>Aceros Sur</span><span class="w-badge warn">Hoy</span><b>$9,400</b></div>
      </div>
    </div>
  {:else if id === 'personal-turnos'}
    <div class="ui w-ui col" style="--a:#059669; --bg:#f0fdf4; --ink:#064e3b">
      <div class="w-head"><b>Rol semanal · Estudio Norte</b><span class="w-badge ok">6 activos</span></div>
      <div class="w-sched">
        <div class="w-srow th"><span></span><i>L</i><i>M</i><i>X</i><i>J</i><i>V</i></div>
        <div class="w-srow"><span>Ana</span><b class="am">AM</b><b class="am">AM</b><b class="pm">PM</b><b class="am">AM</b><b class="am">AM</b></div>
        <div class="w-srow"><span>Luis</span><b class="pm">PM</b><b class="pm">PM</b><b class="am">AM</b><b class="off">–</b><b class="pm">PM</b></div>
        <div class="w-srow"><span>Sofía</span><b class="am">AM</b><b class="off">–</b><b class="pm">PM</b><b class="pm">PM</b><b class="am">AM</b></div>
      </div>
    </div>
  {:else if id === 'listas-precio'}
    <div class="ui w-ui col mono" style="--a:#0284c7; --bg:#f8fafc; --ink:#0f172a">
      <div class="w-head"><b>Listas de precios</b><span class="w-badge">Margen %</span></div>
      <div class="w-table">
        <div class="w-tr th"><span>Artículo</span><span>Mostr.</span><span>Mayor.</span></div>
        <div class="w-tr"><span>Filtro aceite</span><b>$145</b><b class="ok">$112</b></div>
        <div class="w-tr"><span>Bujía iridio</span><b>$220</b><b class="ok">$175</b></div>
        <div class="w-tr"><span>Aceite 5W30</span><b>$310</b><b class="ok">$248</b></div>
      </div>
    </div>
  {:else if id === 'conteo-escritorio'}
    <div class="ui w-ui col" style="--a:#d97706; --bg:#fffbeb; --ink:#451a03">
      <div class="w-head"><b>Auditoría · Farmacia Loma</b><span class="w-badge warn">2 dif.</span></div>
      <div class="w-table">
        <div class="w-tr th"><span>Producto</span><span>Sist / Fís</span><span>Dif.</span></div>
        <div class="w-tr"><span>Paracetamol</span><span>40 / 38</span><b class="warn">-2</b></div>
        <div class="w-tr"><span>Vitamina C</span><span>25 / 25</span><b class="ok">0</b></div>
        <div class="w-tr"><span>Gel 500ml</span><span>18 / 17</span><b class="warn">-1</b></div>
      </div>
    </div>
  {:else if id === 'tienda-ecommerce'}
    <div class="ui w-ui col" style="--a:#0ea5e9; --bg:#f8fafc; --ink:#0f172a">
      <div class="w-head"><b>OmniServ Store</b><span class="w-btn">Carrito (2)</span></div>
      <div class="w-cards">
        <div class="w-prod"><i class="sw a"></i><b>Sudadera</b><span>$690</span></div>
        <div class="w-prod"><i class="sw b"></i><b>Gorra Pro</b><span>$320</span></div>
        <div class="w-prod"><i class="sw c"></i><b>Mochila</b><span>$890</span></div>
      </div>
    </div>
  {:else if id === 'portal-citas'}
    <div class="ui w-ui col" style="--a:#0ea5e9; --bg:#f8fafc; --ink:#0f172a">
      <div class="w-head"><b>Studio Barber & Spa</b><span class="w-badge">Paso 2/3</span></div>
      <div class="w-steps"><i class="on">1. Servicio</i><i class="on">2. Hora</i><i>3. Listo</i></div>
      <div class="w-slots">
        <span>10:00</span><span class="on">11:30</span><span>13:00</span><span>16:00</span>
      </div>
      <div class="w-foot-bar"><span>Corte clásico · 45 min</span><b>$220</b></div>
    </div>
  {:else if id === 'catalogo-b2b'}
    <div class="ui w-ui" style="--a:#7c3aed; --bg:#f8fafc; --ink:#1e1b2e">
      <div class="w-main">
        <div class="w-head"><b>OmniServ B2B</b><span class="w-badge">Volumen</span></div>
        <div class="w-table">
          <div class="w-tr th"><span>Escala</span><span>Desc.</span><span>Unit.</span></div>
          <div class="w-tr"><span>10–49 pz</span><span>-10%</span><b>$420</b></div>
          <div class="w-tr"><span>50+ pz</span><span class="ok">-22%</span><b>$365</b></div>
        </div>
      </div>
      <div class="w-quote">
        <span>Cotización</span>
        <b>$18,250</b>
        <span class="w-btn">PDF</span>
      </div>
    </div>
  {:else if id === 'vitrina'}
    <div class="ui w-ui col" style="--a:#0284c7; --bg:#f8fafc; --ink:#0f172a">
      <div class="w-head"><b>Consulta de Stock</b><span class="w-badge ok">En vivo</span></div>
      <div class="w-search"><span>Buscar por SKU o nombre…</span></div>
      <div class="w-table">
        <div class="w-tr"><span>Rotomartillo</span><span class="w-badge ok">14 · P3</span></div>
        <div class="w-tr"><span>Balatas Del.</span><span class="w-badge ok">6 · P1</span></div>
        <div class="w-tr"><span>Bomba 1HP</span><span class="w-badge warn">2 · P5</span></div>
      </div>
    </div>
  {:else if id === 'tu-cuenta'}
    <div class="ui w-ui col" style="--a:#6366f1; --bg:#f8fafc; --ink:#0f172a">
      <div class="w-head"><b>Mi Cuenta</b><span class="w-badge">1,250 pts</span></div>
      <div class="w-table">
        <div class="w-tr th"><span>Ticket</span><span>Fecha</span><span>CFDI</span></div>
        <div class="w-tr"><span>#TK-902</span><span>12 Nov</span><span class="w-badge ok">PDF/XML</span></div>
        <div class="w-tr"><span>#TK-874</span><span>04 Nov</span><span class="w-badge ok">PDF/XML</span></div>
      </div>
    </div>
  {:else}
    <!-- taller-pos -->
    <div class="ui w-ui" style="--a:#ea580c; --bg:#fafaf9; --ink:#1c1917">
      <div class="w-car" aria-hidden="true">
        <svg viewBox="0 0 64 100">
          <rect x="14" y="10" width="36" height="80" rx="14" fill="none" stroke="currentColor" stroke-width="2.5" opacity="0.45" />
          <rect x="20" y="24" width="24" height="16" rx="4" fill="currentColor" opacity="0.14" />
          <rect x="20" y="62" width="24" height="14" rx="4" fill="currentColor" opacity="0.14" />
          <circle cx="17" cy="28" r="4" fill="#ea580c" />
          <circle cx="47" cy="72" r="4" fill="#ea580c" />
        </svg>
      </div>
      <div class="w-main">
        <div class="w-head"><b>Orden #OT-408</b><span class="w-badge warn">Taller</span></div>
        <div class="w-table">
          <div class="w-tr"><span>Servicio 40k km</span><b>$1,850</b></div>
          <div class="w-tr"><span>Balatas del.</span><b>$940</b></div>
          <div class="w-tr"><span>Combustible</span><span class="w-badge ok">3/4</span></div>
        </div>
      </div>
    </div>
  {/if}
{/snippet}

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
          {@render phoneContent()}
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
            {@render webContent()}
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
    max-width: 278px;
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
    width: 112px;
    height: 196px;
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

  /* ===== INTERIORES MINIATURA (UI REAL) ===== */
  .ui {
    flex: 1;
    min-width: 0;
    min-height: 0;
    background: var(--bg);
    color: var(--ink);
    font-family: var(--font-sans, 'Plus Jakarta Sans', system-ui, sans-serif);
    overflow: hidden;
  }
  .ui.mono { font-family: var(--font-mono, 'JetBrains Mono', ui-monospace, monospace); }

  /* Interior de teléfono */
  .p-ui {
    display: flex;
    flex-direction: column;
    gap: 5px;
    padding: 5px 6px 8px;
  }
  .p-bar {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 4px;
    padding: 3px 5px;
    border-radius: 5px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
  }
  .p-bar.dark { background: #18181b; color: #ffffff; border-color: transparent; }
  .p-brand { font-size: 6.5px; font-weight: 800; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .p-pill {
    font-size: 5.5px;
    font-weight: 700;
    padding: 1px 4px;
    border-radius: 999px;
    background: var(--a);
    color: #ffffff;
    flex-shrink: 0;
  }
  .p-dot { width: 5px; height: 5px; border-radius: 50%; flex-shrink: 0; }
  .p-dot.ok { background: #10b981; }

  .p-scan {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 3px;
    padding: 6px 4px;
    border-radius: 6px;
    background: var(--a);
    color: #ffffff;
    font-size: 6px;
    font-weight: 700;
  }
  .barcode { display: flex; gap: 1.5px; height: 11px; align-items: stretch; }
  .barcode i { display: block; width: 1.5px; background: #ffffff; border-radius: 0.5px; }
  .barcode i:nth-child(even) { width: 2.5px; opacity: 0.85; }
  .barcode i:nth-child(3) { width: 1px; }

  .p-kpis { display: grid; grid-template-columns: repeat(3, 1fr); gap: 3px; }
  .p-kpis div {
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
    border-radius: 5px;
    padding: 3px 2px;
    text-align: center;
    display: flex;
    flex-direction: column;
  }
  .p-kpis b { font-size: 7.5px; line-height: 1.1; }
  .p-kpis span { font-size: 5px; color: #64748b; }

  .p-hero-num {
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
    border-radius: 6px;
    padding: 6px;
    text-align: center;
    display: flex;
    flex-direction: column;
  }
  .p-hero-num span { font-size: 5.5px; color: #64748b; }
  .p-hero-num strong { font-size: 14px; font-weight: 800; letter-spacing: -0.03em; color: var(--ink); line-height: 1.15; }

  .p-focus {
    background: var(--a);
    color: #ffffff;
    border-radius: 7px;
    padding: 6px;
    display: flex;
    flex-direction: column;
    gap: 1px;
  }
  .p-focus strong { font-size: 8px; }
  .p-focus .p-sub { font-size: 5.5px; opacity: 0.85; }

  .p-chips { display: flex; gap: 3px; }
  .p-chips i {
    flex: 1;
    font-style: normal;
    text-align: center;
    font-size: 5.5px;
    font-weight: 700;
    padding: 2.5px 2px;
    border-radius: 4px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.1);
    color: #475569;
  }
  .p-chips i.on { background: var(--a); color: #ffffff; border-color: transparent; }

  .p-prog { height: 4px; border-radius: 999px; background: rgba(5, 150, 105, 0.16); overflow: hidden; }
  .p-prog span { display: block; height: 100%; background: var(--a); border-radius: inherit; }

  .p-list { display: flex; flex-direction: column; gap: 3px; }
  .p-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 4px;
    padding: 3.5px 5px;
    border-radius: 5px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.07);
    font-size: 6px;
  }
  .p-row span { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .p-row b { font-size: 6px; font-weight: 800; flex-shrink: 0; }

  .p-stop {
    padding: 4px 5px;
    border-radius: 5px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
    border-left: 2.5px solid #cbd5e1;
    display: flex;
    flex-direction: column;
    font-size: 5.5px;
  }
  .p-stop.done { opacity: 0.65; border-left-color: #10b981; }
  .p-stop.active { border-left-color: var(--a); background: #ecfdf5; }
  .p-stop b { font-size: 6px; }
  .p-stop span { color: #64748b; }

  .p-ticket {
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.09);
    border-top: 2.5px solid var(--a);
    border-radius: 5px;
    padding: 4.5px 5px;
    display: flex;
    flex-direction: column;
    gap: 2px;
  }
  .p-ticket.ready { border-top-color: #10b981; }
  .p-th { display: flex; justify-content: space-between; font-size: 6.5px; }
  .p-td { font-size: 5.5px; color: #475569; }

  .p-diff {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 5px 6px;
    border-radius: 6px;
    background: #ecfdf5;
    border: 1px solid #a7f3d0;
    font-size: 6px;
    color: #065f46;
  }
  .p-diff strong { font-size: 8.5px; }

  .p-dish {
    display: flex;
    align-items: center;
    gap: 5px;
    padding: 4px;
    border-radius: 6px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
  }
  .dish-img { width: 20px; height: 20px; border-radius: 4px; flex-shrink: 0; }
  .dish-img.warm { background: linear-gradient(135deg, #fb923c, #9a3412); }
  .dish-img.herb { background: linear-gradient(135deg, #4ade80, #166534); }
  .dish-tx { flex: 1; min-width: 0; display: flex; flex-direction: column; }
  .dish-tx b { font-size: 6px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .dish-tx span { font-size: 5.5px; color: var(--a); font-weight: 700; }
  .dish-add {
    width: 13px;
    height: 13px;
    border-radius: 4px;
    background: var(--a);
    color: #ffffff;
    display: grid;
    place-items: center;
    font-size: 8px;
    font-weight: 800;
    flex-shrink: 0;
  }

  .p-qr-box {
    display: flex;
    align-items: center;
    gap: 6px;
    padding: 5px;
    border-radius: 6px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
  }
  .mini-qr {
    width: 24px;
    height: 24px;
    display: grid;
    grid-template-columns: repeat(4, 1fr);
    gap: 1.5px;
    padding: 2px;
    background: #ffffff;
    border: 1px solid #0f172a;
    border-radius: 3px;
    flex-shrink: 0;
  }
  .mini-qr i { display: block; background: #0f172a; border-radius: 0.5px; }
  .mini-qr i:nth-child(3n) { background: transparent; }
  .qr-meta { display: flex; flex-direction: column; }
  .qr-meta b { font-size: 6.5px; }
  .qr-meta span { font-size: 5px; color: #64748b; }

  .p-cta {
    margin-top: auto;
    padding: 4.5px;
    border-radius: 5px;
    background: var(--a);
    color: #ffffff;
    font-size: 6px;
    font-weight: 700;
    text-align: center;
  }

  /* Interior de computadora / web */
  .w-ui {
    display: flex;
    gap: 7px;
    padding: 8px;
  }
  .w-ui.col { flex-direction: column; gap: 6px; }
  .w-side {
    width: 22px;
    border-radius: 5px;
    background: #0f172a;
    padding: 6px 4px;
    display: flex;
    flex-direction: column;
    gap: 5px;
    flex-shrink: 0;
  }
  .w-side i { display: block; height: 8px; border-radius: 3px; background: rgba(255, 255, 255, 0.16); }
  .w-side i.on { background: var(--a); }
  .w-main { flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 6px; }

  .w-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 6px;
  }
  .w-head b { font-size: 8px; font-weight: 800; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .w-btn {
    padding: 2px 6px;
    border-radius: 4px;
    background: var(--a);
    color: #ffffff;
    font-size: 6px;
    font-weight: 700;
    flex-shrink: 0;
  }
  .w-badge {
    padding: 1.5px 5px;
    border-radius: 999px;
    background: rgba(2, 132, 199, 0.12);
    color: var(--a);
    font-size: 6px;
    font-weight: 700;
    flex-shrink: 0;
  }
  .w-badge.ok { background: #dcfce7; color: #15803d; }
  .w-badge.warn { background: #fef3c7; color: #b45309; }

  .w-kpis { display: grid; grid-template-columns: repeat(3, 1fr); gap: 5px; }
  .w-kpis div {
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
    border-radius: 5px;
    padding: 4px 5px;
    display: flex;
    flex-direction: column;
  }
  .w-kpis span { font-size: 5.5px; color: #64748b; }
  .w-kpis b { font-size: 8.5px; font-weight: 800; }

  .w-chart {
    flex: 1;
    min-height: 36px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
    border-radius: 5px;
    padding: 6px 8px 4px;
    display: flex;
    align-items: flex-end;
    gap: 6px;
  }
  .w-chart i { flex: 1; display: block; border-radius: 2px 2px 0 0; background: #cbd5e1; }
  .w-chart i.hi { background: var(--a); }

  .w-table {
    flex: 1;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
    border-radius: 5px;
    padding: 4px 6px;
    display: flex;
    flex-direction: column;
    justify-content: space-around;
  }
  .w-tr {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 6px;
    font-size: 6.5px;
    padding: 2px 0;
    border-bottom: 1px solid rgba(15, 23, 42, 0.05);
  }
  .w-tr:last-child { border-bottom: 0; }
  .w-tr.th { font-size: 5.5px; font-weight: 700; color: #64748b; text-transform: uppercase; }
  .w-tr b { font-size: 6.5px; font-weight: 800; }

  .w-sched {
    flex: 1;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
    border-radius: 5px;
    padding: 5px 6px;
    display: flex;
    flex-direction: column;
    justify-content: space-around;
  }
  .w-srow {
    display: grid;
    grid-template-columns: 32px repeat(5, 1fr);
    gap: 3px;
    align-items: center;
    font-size: 6px;
  }
  .w-srow.th { text-align: center; color: #64748b; font-weight: 700; }
  .w-srow i { font-style: normal; }
  .w-srow b {
    text-align: center;
    font-size: 5.5px;
    padding: 2px 0;
    border-radius: 3px;
    font-weight: 700;
  }
  .w-srow b.am { background: #dcfce7; color: #166534; }
  .w-srow b.pm { background: #dbeafe; color: #1d4ed8; }
  .w-srow b.off { background: #f1f5f9; color: #94a3b8; }

  .w-cards { flex: 1; display: grid; grid-template-columns: repeat(3, 1fr); gap: 6px; }
  .w-prod {
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
    border-radius: 5px;
    padding: 4px;
    display: flex;
    flex-direction: column;
    gap: 3px;
  }
  .w-prod .sw { display: block; flex: 1; min-height: 36px; border-radius: 3px; }
  .sw.a { background: linear-gradient(135deg, #38bdf8, #0369a1); }
  .sw.b { background: linear-gradient(135deg, #334155, #0f172a); }
  .sw.c { background: linear-gradient(135deg, #fbbf24, #b45309); }
  .w-prod b { font-size: 6.5px; }
  .w-prod span { font-size: 6px; color: var(--a); font-weight: 800; }

  .w-steps { display: flex; gap: 4px; }
  .w-steps i {
    flex: 1;
    font-style: normal;
    text-align: center;
    font-size: 5.5px;
    font-weight: 700;
    padding: 2.5px;
    border-radius: 4px;
    background: #e2e8f0;
    color: #475569;
  }
  .w-steps i.on { background: var(--a); color: #ffffff; }
  .w-slots { display: grid; grid-template-columns: repeat(4, 1fr); gap: 4px; }
  .w-slots span {
    text-align: center;
    font-size: 6.5px;
    font-weight: 700;
    padding: 6px 2px;
    border-radius: 5px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.1);
  }
  .w-slots span.on { background: #0f172a; color: #ffffff; border-color: #0f172a; }
  .w-foot-bar {
    margin-top: auto;
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 4px 6px;
    border-radius: 5px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
    font-size: 6.5px;
  }

  .w-quote {
    width: 58px;
    background: #1e1b2e;
    color: #ffffff;
    border-radius: 5px;
    padding: 6px 5px;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
    align-items: center;
    text-align: center;
    flex-shrink: 0;
  }
  .w-quote span { font-size: 5.5px; opacity: 0.75; }
  .w-quote b { font-size: 8px; }
  .w-quote .w-btn { width: 100%; opacity: 1; }

  .w-search {
    padding: 3.5px 6px;
    border-radius: 4px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.12);
    font-size: 6px;
    color: #94a3b8;
  }

  .w-car {
    width: 48px;
    background: #ffffff;
    border: 1px solid rgba(15, 23, 42, 0.08);
    border-radius: 5px;
    display: grid;
    place-items: center;
    padding: 4px;
    color: #1c1917;
    flex-shrink: 0;
  }
  .w-car svg { width: 100%; height: 100%; }

  .ok { color: #059669; }
  .warn { color: #d97706; }
  .muted { color: #94a3b8; }
</style>
