<script lang="ts">
  import { RefreshCw, PackagePlus, CheckCircle, XCircle, Send } from 'lucide-svelte';
  import type { InventoryRow, Supplier, PurchaseOrder } from '../lib/types';
  import { money, timeHm } from '../lib/format';

  let { inventory, suppliers, purchaseOrders = [], onSupplier, onItem, onAdjust, onSync, onCreatePO, onPOStatus }: {
    inventory: InventoryRow[];
    suppliers: Supplier[];
    purchaseOrders?: PurchaseOrder[];
    onSupplier: (p: Record<string, string>) => void;
    onItem: (p: { name: string; type: string; base_price: number; track_inventory: boolean; min_stock: number; initial_qty: number }) => void;
    onAdjust: (itemId: string, delta: number) => void;
    onSync: () => void;
    onCreatePO: (supplierId: string, items: { item_id: string; quantity: number; unit_cost: number }[]) => Promise<void>;
    onPOStatus: (poId: string, status: string) => Promise<void>;
  } = $props();

  let name = $state('');
  let contact_name = $state('');
  let email = $state('');
  let phone = $state('');
  let address = $state('');

  let itemName = $state('');
  let itemType = $state('product');
  let itemPrice = $state('0');
  let minStock = $state('5');
  let initialQty = $state('10');

  // Estado formulario Orden de Compra
  let poSupplierId = $state('');
  let poItemId = $state('');
  let poQty = $state('10');
  let poCost = $state('50');

  function submitSup(e: Event) {
    e.preventDefault();
    onSupplier({ name, contact_name, email, phone, address });
    name = ''; contact_name = ''; email = ''; phone = ''; address = '';
  }

  function submitItem(e: Event) {
    e.preventDefault();
    onItem({
      name: itemName,
      type: itemType,
      base_price: Number(itemPrice),
      track_inventory: itemType === 'product',
      min_stock: Number(minStock),
      initial_qty: Number(initialQty),
    });
    itemName = '';
  }

  async function submitPO(e: Event) {
    e.preventDefault();
    if (!poSupplierId || !poItemId) return;
    await onCreatePO(poSupplierId, [
      { item_id: poItemId, quantity: Number(poQty) || 1, unit_cost: Number(poCost) || 0 },
    ]);
    poQty = '10';
  }
</script>

<div class="page">
  <div class="page-head">
    <div>
      <h2>Inventario, catálogo y compras</h2>
      <p class="muted">Stock del tenant y órdenes de compra con ingreso directo a inventario.</p>
    </div>
    <button class="btn-outline" onclick={onSync}><RefreshCw size={14} /> Sincronizar</button>
  </div>

  <table class="ui-table">
    <thead><tr><th>Producto</th><th>SKU</th><th>Cantidad</th><th>Mínimo</th><th>Ajuste</th></tr></thead>
    <tbody>
      {#each inventory as i}
        <tr>
          <td>{i.name}</td>
          <td class="muted">{i.sku || '—'}</td>
          <td class:low={i.quantity <= i.min_stock}>{i.quantity}</td>
          <td>{i.min_stock}</td>
          <td>
            <button class="btn-outline" onclick={() => onAdjust(i.item_id, 1)}>+1</button>
            <button class="btn-outline" onclick={() => onAdjust(i.item_id, -1)}>-1</button>
          </td>
        </tr>
      {/each}
    </tbody>
  </table>
  {#if !inventory.length}<p class="empty-state">Sin renglones de stock.</p>{/if}

  <!-- Sección de Órdenes de Compra -->
  <div style="margin-top: 32px;">
    <div class="row-head">
      <h3>Órdenes de Compra (Reabastecimiento)</h3>
    </div>
    <table class="ui-table">
      <thead><tr><th>OC #</th><th>Proveedor</th><th>Total</th><th>Ítems</th><th>Estado</th><th>Acciones</th></tr></thead>
      <tbody>
        {#each purchaseOrders as po}
          <tr>
            <td style="font-family: var(--font-mono); font-weight: 700;">#{po.id.slice(0, 8)}</td>
            <td>{po.supplier_name || 'Proveedor'}</td>
            <td class="money">{money(po.total_amount)}</td>
            <td>{po.item_count} ítem{po.item_count === 1 ? '' : 's'}</td>
            <td>
              <span class="status-pill" class:active-pill={po.status === 'received'} class:pending-pill={po.status === 'draft' || po.status === 'sent'} class:cancel-pill={po.status === 'cancelled'}>
                {po.status === 'draft' ? 'Borrador' : po.status === 'sent' ? 'Enviada' : po.status === 'received' ? 'Recibida' : 'Cancelada'}
              </span>
            </td>
            <td style="display: flex; gap: 6px;">
              {#if po.status === 'draft'}
                <button class="btn-outline" onclick={() => onPOStatus(po.id, 'sent')}><Send size={12} /> Enviar</button>
              {/if}
              {#if po.status === 'draft' || po.status === 'sent'}
                <button class="btn-solid" style="padding: 4px 10px; font-size: 12px;" onclick={() => onPOStatus(po.id, 'received')}><CheckCircle size={12} /> Recibir (+Stock)</button>
                <button class="btn-outline" onclick={() => onPOStatus(po.id, 'cancelled')}><XCircle size={12} /> Cancelar</button>
              {/if}
            </td>
          </tr>
        {/each}
      </tbody>
    </table>
    {#if !purchaseOrders.length}<p class="empty-state">No hay órdenes de compra registradas.</p>{/if}
  </div>

  <div class="split" style="margin-top: 28px;">
    <!-- Crear Orden de Compra -->
    <form onsubmit={submitPO}>
      <h3>Nueva Orden de Compra</h3>
      <label for="po-sup" class="lbl-sm">Proveedor</label>
      <select id="po-sup" bind:value={poSupplierId} required>
        <option value="">Selecciona proveedor</option>
        {#each suppliers as s}
          <option value={s.id}>{s.name}</option>
        {/each}
      </select>

      <label for="po-it" class="lbl-sm">Ítem a comprar</label>
      <select id="po-it" bind:value={poItemId} required>
        <option value="">Selecciona ítem del inventario</option>
        {#each inventory as it}
          <option value={it.item_id}>{it.name} (Stock actual: {it.quantity})</option>
        {/each}
      </select>

      <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 10px;">
        <div>
          <label for="po-q" class="lbl-sm">Cantidad</label>
          <input id="po-q" bind:value={poQty} type="number" min="1" required />
        </div>
        <div>
          <label for="po-c" class="lbl-sm">Costo Unitario ($)</label>
          <input id="po-c" bind:value={poCost} inputmode="decimal" required />
        </div>
      </div>

      <button class="btn-solid" type="submit"><PackagePlus size={16} /> Generar Orden de Compra</button>
    </form>

    <!-- Nuevo Ítem de Catálogo -->
    <form onsubmit={submitItem}>
      <h3>Nuevo ítem de catálogo</h3>
      <input bind:value={itemName} required placeholder="Nombre" />
      <select bind:value={itemType}>
        <option value="product">Producto</option>
        <option value="service">Servicio</option>
      </select>
      <input bind:value={itemPrice} inputmode="decimal" placeholder="Precio venta" />
      {#if itemType === 'product'}
        <input bind:value={initialQty} placeholder="Stock inicial" />
        <input bind:value={minStock} placeholder="Mínimo" />
      {/if}
      <button class="btn-solid" type="submit">Guardar ítem</button>
    </form>
  </div>

  <div class="split" style="margin-top: 24px;">
    <!-- Alta Proveedor -->
    <form onsubmit={submitSup}>
      <h3>Nuevo Proveedor</h3>
      <input bind:value={name} required placeholder="Empresa" />
      <input bind:value={contact_name} placeholder="Contacto" />
      <input bind:value={email} placeholder="Correo" />
      <input bind:value={phone} placeholder="Teléfono" />
      <input bind:value={address} placeholder="Dirección" />
      <button class="btn-solid" type="submit">Guardar proveedor</button>
    </form>

    <!-- Directorio de Proveedores -->
    <div>
      <h3>Directorio de Proveedores</h3>
      {#each suppliers as s}
        <div class="sup">
          <strong>{s.name}</strong>
          <span class="muted">{s.contact_name} · {s.phone || s.email}</span>
        </div>
      {/each}
      {#if !suppliers.length}<p class="empty-state">Sin proveedores.</p>{/if}
    </div>
  </div>
</div>

<style>
  h2 { font-size: 20px; font-weight: 800; }
  h3 { font-size: 16px; font-weight: 700; margin: 16px 0 10px; }
  .lbl-sm { font-size: 11px; font-weight: 700; text-transform: uppercase; color: var(--text-secondary); margin-top: 4px; }
  .low { color: var(--accent-rose); font-weight: 700; }
  .split { display: grid; grid-template-columns: 1fr 1fr; gap: 32px; }
  form { display: flex; flex-direction: column; gap: 8px; }
  .sup { padding: 10px 0; border-bottom: 1px solid var(--divider-line); display: flex; flex-direction: column; gap: 2px; }
  .row-head { display: flex; justify-content: space-between; align-items: center; }
  .active-pill { background: #dcfce7; color: #166534; font-weight: 700; padding: 3px 8px; border-radius: 2px; font-size: 12px; }
  .pending-pill { background: #fef9c3; color: #854d0e; font-weight: 700; padding: 3px 8px; border-radius: 2px; font-size: 12px; }
  .cancel-pill { background: #fee2e2; color: #991b1b; font-weight: 700; padding: 3px 8px; border-radius: 2px; font-size: 12px; }
</style>

