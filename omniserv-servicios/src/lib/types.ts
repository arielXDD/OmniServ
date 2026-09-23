export interface CatalogItem {
  id: string;
  sku?: string;
  name: string;
  type: 'product' | 'service' | 'combo';
  base_price: number;
  tax_rate_pct: number;
  is_active: boolean;
}

export interface Staff {
  id: string;
  full_name: string;
  role: string;
}
