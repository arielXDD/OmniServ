<script lang="ts">
  import { RefreshCw } from 'lucide-svelte';
  import type { InventoryRow, Supplier } from '../lib/types';

  let { inventory, suppliers, onSupplier, onItem, onAdjust, onSync }: {
    inventory: InventoryRow[];
    suppliers: Supplier[];
    onSupplier: (p: Record<string, string>) => void;
    onItem: (p: { name: string; type: string; base_price: number; track_inventory: boolean; min_stock: number; initial_qty: number }) => void;
    onAdjust: (itemId: string, delta: number) => void;
    onSync: () => void;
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
</script>

<div class="page">
  <div class="page-head">
    <div>
      <h2>Inventario y catálogo</h2>
      <p class="muted">Stock del tenant. El cobro descuenta en servidor.</p>
    </div>
    <button class="btn-outline" onclick={onSync}><RefreshCw size={14} /> Sincronizar</button>
  </div>

  <table class="ui-table">
    <thead><tr><th>Producto</th><th>SKU</th><th>Cantidad</th><th>Mínimo</th><th></th></tr></thead>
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

  <div class="split">
    <form onsubmit={submitItem}>
      <h3>Nuevo ítem</h3>
      <input bind:value={itemName} required placeholder="Nombre" />
      <select bind:value={itemType}>
        <option value="product">Producto</option>
        <option value="service">Servicio</option>
      </select>
      <input bind:value={itemPrice} inputmode="decimal" placeholder="Precio" />
      {#if itemType === 'product'}
        <input bind:value={initialQty} placeholder="Stock inicial" />
        <input bind:value={minStock} placeholder="Mínimo" />
      {/if}
      <button class="btn-solid" type="submit">Guardar ítem</button>
    </form>
    <form onsubmit={submitSup}>
      <h3>Proveedor</h3>
      <input bind:value={name} required placeholder="Empresa" />
      <input bind:value={contact_name} placeholder="Contacto" />
      <input bind:value={email} placeholder="Correo" />
      <input bind:value={phone} placeholder="Teléfono" />
      <input bind:value={address} placeholder="Dirección" />
      <button class="btn-solid" type="submit">Guardar proveedor</button>
    </form>
  </div>
  <div>
    <h3>Directorio</h3>
    {#each suppliers as s}
      <div class="sup">
        <strong>{s.name}</strong>
        <span class="muted">{s.contact_name} · {s.phone || s.email}</span>
      </div>
    {/each}
    {#if !suppliers.length}<p class="empty-state">Sin proveedores.</p>{/if}
  </div>
</div>

<style>
  h2 { font-size: 20px; font-weight: 800; }
  h3 { font-size: 16px; font-weight: 700; margin: 16px 0 10px; }
  .low { color: var(--accent-rose); font-weight: 700; }
  .split { display: grid; grid-template-columns: 1fr 1fr; gap: 32px; margin-top: 24px; }
  form { display: flex; flex-direction: column; gap: 10px; }
  .sup { padding: 10px 0; border-bottom: 1px solid var(--divider-line); display: flex; flex-direction: column; gap: 2px; }
</style>
