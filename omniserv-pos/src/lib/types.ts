export type Role = 'owner' | 'admin' | 'cajero' | 'tecnico' | 'solo_agenda';

export type Tab = 'inicio' | 'pos' | 'citas' | 'clientes' | 'inventario' | 'reportes' | 'config' | 'tienda' | 'sitio' | 'ayuda' | 'funciones';

export interface Staff {
  id: string;
  full_name: string;
  role: Role;
  email?: string;
  status?: string;
  /** Tiene PIN para entrar en los teléfonos activados (M2.4). */
  has_pin?: boolean;
}

export interface TenantSettings {
  id: string;
  name: string;
  slug: string;
  modules: string[];
  timezone: string;
  currency_code: string;
  max_discount_pct: number;
  require_shift_open: boolean;
  fiscal_rfc: string;
  fiscal_name: string;
  brand_name: string;
  payment_accounts: PaymentAccount[];
}

/** Cuenta para recibir transferencias: se muestra como QR de texto con la CLABE y el titular. */
export interface PaymentAccount {
  clabe: string;
  name: string;
}

export interface Device {
  id: string;
  name: string;
  type: string;
  status: string;
  pairing_code?: string | null;
  pairing_expires_at?: string | null;
  os_info?: string | null;
  app_version?: string | null;
  last_seen_at?: string | null;
  created_at?: string;
  revoked_at?: string | null;
  revoke_reason?: string | null;
  /** Si se activó con código de plantilla (M1): últimos 4 caracteres y plantilla. */
  activation_code_hint?: string | null;
  activation_template?: string | null;
  session_active?: boolean;
}

export interface User {
  id: string;
  tenant_id: string;
  full_name: string;
  role: Role;
  modules?: string[];
}

export interface LoginResponse {
  access_token: string;
  /** Solo para la audiencia `pos` (app de escritorio): la web usa la cookie HttpOnly. */
  refresh_token?: string;
  token_type: string;
  expires_in_seconds: number;
  user: User;
  /** El usuario tiene MFA: falta el código (paso 2 del login). */
  mfa_required?: boolean;
  /** El rol exige MFA y aún no está configurado: hay que darlo de alta. */
  mfa_setup_required?: boolean;
  mfa_token?: string;
}

/** Código de activación de la app móvil (M1.2). `code` solo llega al crearlo. */
export interface ActivationCode {
  id: string;
  code?: string;
  code_hint: string;
  template: string;
  modules: string[];
  max_devices: number;
  used_devices: number;
  expires_at: string;
  created_at: string;
  revoked_at?: string;
  status: 'active' | 'used' | 'expired' | 'revoked';
}

export interface MFASetup {
  secret: string;
  otpauth_url: string;
}

export interface CatalogItem {
  id: string;
  sku?: string;
  name: string;
  type: 'product' | 'service' | 'combo';
  base_price: number;
  tax_rate_pct: number;
  is_active: boolean;
}

export interface CartLine {
  item: CatalogItem;
  quantity: number;
  discountPct: number;
}

export interface Shift {
  id: string;
  opening_amount: number;
  opened_at: string;
  status: string;
}

export interface Appointment {
  id: string;
  customer_id: string | null;
  staff_id: string;
  staff_name: string;
  scheduled_start: string;
  scheduled_end: string;
  status: string;
  notes: string;
  items_count: number;
}

export interface Customer {
  id: string;
  full_name: string;
  phone: string;
  email: string;
  notes: string;
  created_at: string;
}

export interface CustomerHistory {
  sales: { id: string; total: number; status: string; created_at: string }[];
  appointments: { id: string; scheduled_start: string; status: string; notes: string }[];
}

export interface InventoryRow {
  item_id: string;
  name: string;
  sku: string;
  quantity: number;
  reserved: number;
  min_stock: number;
  updated_at: string;
}

export interface Supplier {
  id: string;
  name: string;
  contact_name: string;
  email: string;
  phone: string;
  status: string;
}

export interface PurchaseOrder {
  id: string;
  supplier_id: string;
  supplier_name: string;
  status: 'draft' | 'sent' | 'received' | 'cancelled';
  total_amount: number;
  item_count: number;
  created_at: string;
  updated_at: string;
}

export interface RecentSale {
  id: string;
  ticket_number: number;
  total: number;
  status: string;
  cashier_name: string;
  customer_name: string;
  item_summary: string;
  pay_method: string;
  created_at: string;
}

export interface Overview {
  today_sales_total: number;
  today_sales_count: number;
  yesterday_sales_total: number;
  yesterday_sales_count: number;
  month_sales_total: number;
  month_sales_count: number;
  today_appointments_count: number;
  low_stock_count: number;
  top_items: { item_name: string; quantity_sold: number; total_revenue: number }[];
  recent_sales: RecentSale[];
  daily_sales: { day: string; total: number }[];
  payment_mix: { method: string; amount: number }[];
  low_stock_items: { item_id: string; name: string; quantity: number; min_stock: number }[];
  shift: {
    open: boolean;
    opening_amount: number;
    cash_sales: number;
    day_sales: number;
    expected_amount: number;
    opened_at?: string;
  };
}

export interface TicketResponse {
  business_name: string;
  fiscal_id?: string;
  ticket_number: string;
  date: string;
  cashier_name: string;
  customer_name?: string;
  items: {
    name: string;
    quantity: number;
    unit_price: number;
    discount_pct: number;
    line_total: number;
  }[];
  subtotal: number;
  discount_amt: number;
  tax_amt: number;
  total: number;
  pay_method: string;
  plain_text: string;
  status: string;
}
