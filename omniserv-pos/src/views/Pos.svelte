<script lang="ts">
  import { Plus, Minus, Trash2, Banknote, CreditCard, ScanLine } from 'lucide-svelte';
  import EscanerCodigo from '../lib/EscanerCodigo.svelte';
  import type { CatalogItem, CartLine, Shift, Customer, PaymentAccount } from '../lib/types';
  import { money } from '../lib/format';
  import QrTransferencia from '../lib/QrTransferencia.svelte';

  let { catalog, cart, shift, customers, accounts = [], pendingOutboxCount = 0, onAdd, onQty, onDiscount, onRemove, onDrawer, onPay, onOpenShift, onCloseShift, onSyncOutbox }: {
    catalog: CatalogItem[];
    cart: CartLine[];
    shift: Shift | null;
    customers: Customer[];
    accounts?: PaymentAccount[];
    pendingOutboxCount?: number;
    onAdd: (i: CatalogItem) => void;
    onQty: (id: string, d: number) => void;
    onDiscount: (id: string, pct: number) => void;
    onRemove: (id: string) => void;
    onDrawer: () => void;
    onPay: (m: 'cash' | 'card' | 'transfer', customerId: string) => void;
    onOpenShift: () => void;
    onCloseShift: () => void;
    onSyncOutbox?: () => void;
  } = $props();

  let customerId = $state('');
  let xferOpen = $state(false);
  let xferIdx = $state(0);
  const xferAcc = $derived(accounts[Math.min(xferIdx, accounts.length - 1)]);

  let q = $state('');
  let escaner = $state(false);
  let avisoCodigo = $state('');

  // PWA.5 (C11): el código leído (cámara o escrito) agrega el producto con ese SKU; si no
  // existe, queda como búsqueda para elegirlo a mano.
  function alLeerCodigo(codigo: string) {
    escaner = false;
    const c = codigo.trim().toLowerCase();
    const item = catalog.find((i) => i.is_active && (i.sku || '').toLowerCase() === c);
    if (item && shift) {
      onAdd(item);
      avisoCodigo = `Agregado: ${item.name}`;
    } else {
      q = codigo;
      avisoCodigo = item ? 'Abre el turno para cobrar.' : `No hay producto con el código ${codigo}.`;
    }
    setTimeout(() => (avisoCodigo = ''), 3000);
  }
  const items = $derived(
    catalog.filter(
      (i) =>
        i.is_active &&
        (!q || i.name.toLowerCase().includes(q.toLowerCase()) || (i.sku || '').toLowerCase() === q.trim().toLowerCase()),
    ),
  );

  function lineTotal(c: CartLine): number {
    return c.item.base_price * (1 - c.discountPct / 100) * (1 + (c.item.tax_rate_pct || 16) / 100) * c.quantity;
  }
  const total = $derived(cart.reduce((s, c) => s + lineTotal(c), 0));
</script>

<div class="pos" class:locked={!shift}>
  {#if !shift}
    <div class="lock">
      <div class="lock-card">
        <div class="lock-icon">
          <Banknote size={26} />
        </div>
        <p class="kicker">Caja Cerrada</p>
        <h2>Abre el turno para cobrar</h2>
        <p>Sin turno activo no es posible registrar ventas. El fondo inicial quedará auditado en el sistema.</p>
        <button class="pay-btn dark" onclick={onOpenShift}>Abrir turno</button>
      </div>
    </div>
  {/if}

  <div class="floor">
    <div class="toolbar">
      <input bind:value={q} placeholder="Buscar servicio o producto" aria-label="Buscar catálogo" />
      <button class="close-shift escanear" type="button" onclick={() => (escaner = true)} title="Escanear código con la cámara">
        <ScanLine size={16} /> Escanear
      </button>
      {#if pendingOutboxCount > 0}
        <button class="outbox-badge" type="button" onclick={onSyncOutbox} title="Sincronizar eventos pendientes con el servidor">
          🔄 Sync ({pendingOutboxCount} pendientes)
        </button>
      {/if}
      {#if shift}
        <button class="close-shift" type="button" onclick={onDrawer}>Cajón</button>
        <button class="close-shift" type="button" onclick={onCloseShift}>Cerrar turno</button>
      {/if}
    </div>
    {#if avisoCodigo}<p class="aviso-codigo" role="status">{avisoCodigo}</p>{/if}
    {#if escaner}<EscanerCodigo onCodigo={alLeerCodigo} onCerrar={() => (escaner = false)} />{/if}
    {#if !items.length}
      <p class="empty-state">Nada en catálogo para mostrar.</p>
    {:else}
      <div class="grid">
        {#each items as item}
          <button class="tile" onclick={() => onAdd(item)} disabled={!shift}>
            <span class="kind">{item.type === 'service' ? 'SERVICIO' : 'PRODUCTO'}</span>
            <span class="name">{item.name}</span>
            <span class="price">{money(item.base_price)}</span>
          </button>
        {/each}
      </div>
    {/if}
  </div>

  <aside class="ticket">
    <div class="ticket-head">
      <span>TICKET</span>
      <span>{cart.length} línea{cart.length === 1 ? '' : 's'}</span>
    </div>
    <div class="lines">
      {#if !cart.length}
        <p class="hint">Toca un ítem para agregarlo.</p>
      {:else}
        {#each cart as c}
          <div class="line">
            <div class="nm">
              <strong>{c.item.name}</strong>
              <span>{money(c.item.base_price)} c/u
                {#if c.discountPct > 0} · -{c.discountPct}%{/if}
              </span>
              <label class="disc">
                Desc.%
                <input
                  type="number"
                  min="0"
                  max="100"
                  step="1"
                  value={c.discountPct}
                  oninput={(e) => onDiscount(c.item.id, Number((e.currentTarget as HTMLInputElement).value) || 0)}
                />
              </label>
            </div>
            <div class="qty">
              <button type="button" onclick={() => onQty(c.item.id, -1)} aria-label="Quitar uno"><Minus size={18} /></button>
              <span>{c.quantity}</span>
              <button type="button" onclick={() => onQty(c.item.id, 1)} aria-label="Agregar uno"><Plus size={18} /></button>
            </div>
            <span class="lt">{money(lineTotal(c))}</span>
            <button class="rm" type="button" onclick={() => onRemove(c.item.id)} aria-label="Quitar"><Trash2 size={18} /></button>
          </div>
        {/each}
      {/if}
    </div>
    <div class="pay">
      <div class="tot">
        <span>A cobrar</span>
        <strong>{money(total)}</strong>
      </div>
      <label class="cust" for="pos-cust">Cliente</label>
      <select id="pos-cust" bind:value={customerId}>
        <option value="">Mostrador</option>
        {#each customers as c}
          <option value={c.id}>{c.full_name}</option>
        {/each}
      </select>
      <p class="fine">El servidor recalcula precio e IVA. Este total es una vista previa.</p>
      <button class="pay-btn cash" disabled={!shift || !cart.length} onclick={() => onPay('cash', customerId)}>
        <Banknote size={22} /> Efectivo
      </button>
      <button class="pay-btn dark" disabled={!shift || !cart.length} onclick={() => onPay('card', customerId)}>
        <CreditCard size={22} /> Tarjeta
      </button>
      <button class="pay-btn xfer" disabled={!shift || !cart.length} onclick={() => (xferOpen = true)}>
        Transferencia
      </button>
    </div>
  </aside>
</div>

{#if xferOpen}
  <div class="xfer-back" role="presentation" onclick={() => (xferOpen = false)}>
    <div class="xfer-card" role="dialog" aria-modal="true" aria-labelledby="xfer-t" tabindex="-1" onclick={(e) => e.stopPropagation()} onkeydown={(e) => e.key === 'Escape' && (xferOpen = false)}>
      <h3 id="xfer-t">Cobro por transferencia</h3>
      <p class="xfer-total">{money(total)}</p>
      <p class="fine">Pide al cliente que escanee el código o copie la CLABE y confirma cuando veas el depósito.</p>
      {#if accounts.length > 1}
        <div class="xfer-pick" role="group" aria-label="Cuenta para recibir">
          {#each accounts as a, i}
            <button class="pick" class:on={i === xferIdx} aria-pressed={i === xferIdx} onclick={() => (xferIdx = i)}>
              {a.name || 'Cuenta'} ···{a.clabe.slice(-4)}
            </button>
          {/each}
        </div>
      {/if}
      <QrTransferencia clabe={xferAcc?.clabe ?? ''} name={xferAcc?.name ?? ''} />
      <div class="xfer-actions">
        <button class="pay-btn cancel" onclick={() => (xferOpen = false)}>Cancelar</button>
        <button class="pay-btn xfer" onclick={() => { xferOpen = false; onPay('transfer', customerId); }}>Ya recibí la transferencia</button>
      </div>
    </div>
  </div>
{/if}

<style>
  .escanear { display: inline-flex; align-items: center; gap: 6px; }
  .aviso-codigo { margin: 0 0 8px; padding: 8px 12px; border-radius: 10px; background: #ecfdf5; color: #065f46; font-size: 0.88rem; }
  .xfer-back { position: fixed; inset: 0; background: rgba(20, 18, 14, 0.55); display: grid; place-items: center; z-index: 50; padding: 16px; }
  .xfer-card { background: #fff; border-radius: 12px; padding: 24px; width: min(420px, 100%); display: flex; flex-direction: column; gap: 12px; text-align: center; }
  .xfer-card h3 { margin: 0; }
  .xfer-total { font-size: 28px; font-weight: 800; margin: 0; }
  .xfer-pick { display: flex; flex-wrap: wrap; gap: 6px; justify-content: center; }
  .pick { font: inherit; font-size: 13px; padding: 6px 10px; border: 1px solid #cbd5e1; background: #fff; border-radius: 999px; cursor: pointer; }
  .pick.on { background: #0f172a; color: #fff; border-color: #0f172a; }
  .pay-btn.cancel { background: #fff; color: #0f172a; border: 1px solid #0f172a; }
  .xfer-actions { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
  .pos { display: flex; height: 100%; position: relative; background: #f4f1ea; }
  .floor { flex: 1; padding: 16px 18px; overflow-y: auto; }
  .toolbar { display: flex; gap: 10px; margin-bottom: 14px; }
  .toolbar input {
    flex: 1;
    font-size: 16px;
    padding: 14px 16px;
    border: 2px solid #0f172a;
    box-shadow: none;
    background: #fff;
  }
  .close-shift {
    border: 2px solid #0f172a;
    padding: 0 14px;
    font-weight: 800;
    background: #fff;
    font-size: 13px;
  }
  .outbox-badge {
    border: 2px solid #d97706;
    background: #fef3c7;
    color: #92400e;
    padding: 0 14px;
    font-weight: 800;
    font-size: 13px;
    border-radius: 2px;
    cursor: pointer;
    animation: pulse 2s infinite;
  }
  @keyframes pulse {
    0%, 100% { opacity: 1; }
    50% { opacity: 0.7; }
  }
  .cust { font-size: 11px; font-weight: 800; letter-spacing: 0.08em; text-transform: uppercase; font-family: var(--font-sans); }
  .pay select { font-size: 15px; padding: 10px; border: 2px solid #0f172a; box-shadow: none; }
  .pay-btn.xfer { background: #5b21b6; }
  .grid {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(168px, 1fr));
    gap: 10px;
  }
  .tile {
    min-height: 118px;
    padding: 14px;
    background: #fff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    text-align: left;
    gap: 8px;
  }
  .tile:hover:not(:disabled) { background: #0f172a; color: #fff; }
  .tile:disabled { opacity: 0.45; }
  .kind { font-size: 10px; font-weight: 800; letter-spacing: 0.12em; color: inherit; opacity: 0.55; }
  .name { font-size: 16px; font-weight: 800; line-height: 1.2; flex: 1; }
  .price { font-family: var(--font-mono); font-size: 18px; font-weight: 800; }
  .ticket {
    width: min(420px, 42vw);
    background: #fffdf7;
    border-left: 2px solid #0f172a;
    display: flex;
    flex-direction: column;
    font-family: var(--font-mono);
  }
  .ticket-head {
    display: flex;
    justify-content: space-between;
    padding: 14px 16px;
    font-size: 12px;
    font-weight: 800;
    letter-spacing: 0.14em;
    border-bottom: 2px dashed #0f172a;
  }
  .lines { flex: 1; overflow-y: auto; padding: 8px 12px; }
  .hint { padding: 24px 8px; color: #64748b; font-size: 14px; font-family: var(--font-sans); }
  .line {
    display: grid;
    grid-template-columns: 1fr auto auto auto;
    gap: 8px;
    align-items: center;
    padding: 12px 0;
    border-bottom: 1px dashed #64748b;
  }
  .nm { display: flex; flex-direction: column; font-family: var(--font-sans); }
  .nm strong { font-size: 15px; }
  .nm span { font-size: 12px; color: #64748b; }
  .disc { display: flex; align-items: center; gap: 6px; font-size: 11px; margin-top: 4px; color: #475569; }
  .disc input { width: 56px; padding: 4px 6px; border: 1px solid #64748b; font-size: 13px; box-shadow: none; }
  .qty { display: flex; align-items: center; gap: 4px; }
  .qty button {
    width: 40px;
    height: 40px;
    border: 2px solid #0f172a;
    background: #fff;
    display: flex;
    align-items: center;
    justify-content: center;
  }
  .qty span { width: 28px; text-align: center; font-size: 18px; font-weight: 800; }
  .lt { font-size: 15px; font-weight: 800; }
  .rm { color: #be123c; padding: 8px; }
  .pay {
    padding: 16px;
    border-top: 2px solid #0f172a;
    display: flex;
    flex-direction: column;
    gap: 8px;
  }
  .tot { display: flex; justify-content: space-between; align-items: baseline; }
  .tot span { font-size: 12px; letter-spacing: 0.1em; text-transform: uppercase; }
  .tot strong { font-size: 34px; font-weight: 800; letter-spacing: -1px; }
  .fine { font-family: var(--font-sans); font-size: 11px; color: #64748b; }
  .pay-btn {
    width: 100%;
    height: 56px;
    font-size: 18px;
    font-weight: 800;
    font-family: var(--font-sans);
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 10px;
    border-radius: 2px;
    color: #fff;
  }
  .pay-btn.cash { background: #047857; }
  .pay-btn.dark { background: #0f172a; }
  .pay-btn:disabled { opacity: 0.35; }
  .lock {
    position: absolute;
    inset: 0;
    background: rgba(244, 241, 234, 0.94);
    backdrop-filter: blur(4px);
    z-index: 10;
    display: flex;
    align-items: center;
    justify-content: center;
    padding: 24px;
  }
  .lock-card {
    background: #fff;
    border: 2px solid #0f172a;
    box-shadow: 6px 6px 0px #0f172a;
    padding: 36px 40px;
    max-width: 460px;
    width: 100%;
    text-align: center;
    display: flex;
    flex-direction: column;
    align-items: center;
  }
  .lock-icon {
    width: 52px;
    height: 52px;
    border-radius: 50%;
    background: #f1f5f9;
    border: 2px solid #0f172a;
    display: flex;
    align-items: center;
    justify-content: center;
    margin-bottom: 16px;
    color: #0f172a;
  }
  .lock .kicker {
    font-size: 11px;
    font-weight: 800;
    letter-spacing: 0.14em;
    text-transform: uppercase;
    color: #64748b;
  }
  .lock h2 {
    font-size: 26px;
    font-weight: 800;
    margin: 8px 0 10px;
    color: #0f172a;
    letter-spacing: -0.5px;
  }
  .lock p {
    color: #64748b;
    margin-bottom: 24px;
    font-size: 15px;
    line-height: 1.4;
  }
  .lock .pay-btn {
    width: 100%;
    max-width: 240px;
    height: 48px;
    font-size: 16px;
  }
  /* Celular: productos arriba y ticket abajo, cada uno con su propio desplazamiento. */
  @media (max-width: 760px) {
    .pos { flex-direction: column; }
    .floor { padding: 12px; }
    .toolbar { flex-wrap: wrap; }
    .toolbar input { flex-basis: 100%; }
    .ticket { width: 100%; max-height: 58%; border-left: none; border-top: 2px solid #0f172a; }
  }
</style>

