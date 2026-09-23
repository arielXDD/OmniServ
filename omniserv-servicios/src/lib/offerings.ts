/** Catálogo de la cotización. La pantalla solo suma estas cifras. */

export const BASE_MONTHLY_CENTS = 499_00;
export const PACKAGE_RATE = 0.1;
export const ANNUAL_RATE = 0.15;
export const TAX_RATE = 0.16;

export type Side = 'negocio' | 'consumidor';
export type OfferingStatus = 'listo' | 'parcial' | 'nuevo';
export type Billing = 'monthly' | 'annual';

export type Offering = {
  id: string;
  name: string;
  side: Side;
  monthlyCents: number;
  summary: string;
  includes: string;
  requires: string[];
  status: OfferingStatus;
};

export type Vertical = {
  id: string;
  name: string;
  blurb: string;
  serviceIds: string[];
};

export type QuoteLine = {
  id: string;
  name: string;
  listCents: number;
  inPackage: boolean;
};

export type Quote = {
  billing: Billing;
  baseCents: number;
  lines: QuoteLine[];
  packageDiscountCents: number;
  monthlySubtotalCents: number;
  monthlyTaxCents: number;
  monthlyTotalCents: number;
  annualSubtotalCents: number;
  annualDiscountCents: number;
  annualAfterDiscountCents: number;
  annualTaxCents: number;
  annualTotalCents: number;
  dueCents: number;
};

const mostrador = ['caja', 'inventario', 'reportes'] as const;

export const offerings: Offering[] = [
  {
    id: 'caja',
    name: 'Caja y mostrador',
    side: 'negocio',
    monthlyCents: 349_00,
    summary: 'Turnos, cobro y tickets en el mostrador.',
    includes: 'Efectivo, tarjeta y transferencia. El servidor recalcula el total.',
    requires: [],
    status: 'listo',
  },
  {
    id: 'inventario',
    name: 'Inventario físico',
    side: 'negocio',
    monthlyCents: 299_00,
    summary: 'Existencias y stock crítico de la mercancía.',
    includes: 'El stock baja al vender.',
    requires: [],
    status: 'listo',
  },
  {
    id: 'compras',
    name: 'Compras y proveedores',
    side: 'negocio',
    monthlyCents: 199_00,
    summary: 'Proveedores y órdenes que entran al inventario.',
    includes: 'Recepción de compra y reabastecimiento.',
    requires: [],
    status: 'listo',
  },
  {
    id: 'agenda',
    name: 'Agenda',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Citas con personal, hora y estado.',
    includes: 'Pendiente, confirmada, completada o cancelada.',
    requires: [],
    status: 'listo',
  },
  {
    id: 'clientes',
    name: 'Clientes',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Fichas de quien compra en el negocio.',
    includes: 'Historial de ventas y citas.',
    requires: [],
    status: 'listo',
  },
  {
    id: 'reportes',
    name: 'Reportes',
    side: 'negocio',
    monthlyCents: 99_00,
    summary: 'Resumen del día, del mes y de los tickets.',
    includes: 'Alertas de la operación.',
    requires: [],
    status: 'listo',
  },
  {
    id: 'sucursales',
    name: 'Sucursales y almacenes',
    side: 'negocio',
    monthlyCents: 249_00,
    summary: 'Stock separado por sucursal o almacén.',
    includes: 'Cada lugar guarda sus existencias.',
    requires: [],
    status: 'nuevo',
  },
  {
    id: 'conteos',
    name: 'Conteos físicos',
    side: 'negocio',
    monthlyCents: 199_00,
    summary: 'Conteo en anaquel contra lo que dice el sistema.',
    includes: 'Diferencias y ajuste con motivo.',
    requires: [],
    status: 'nuevo',
  },
  {
    id: 'codigos',
    name: 'Códigos y etiquetas',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Código de barras y etiqueta del artículo.',
    includes: 'El catálogo ya guarda el código. Falta usarlo en la operación.',
    requires: [],
    status: 'parcial',
  },
  {
    id: 'lotes',
    name: 'Lotes y caducidad',
    side: 'negocio',
    monthlyCents: 199_00,
    summary: 'Lote y fecha de caducidad por entrada.',
    includes: 'Sale primero lo que vence antes.',
    requires: [],
    status: 'nuevo',
  },
  {
    id: 'variantes',
    name: 'Variantes',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Talla, color u otra presentación del mismo artículo.',
    includes: 'Cada variante tiene su propio stock.',
    requires: [],
    status: 'nuevo',
  },
  {
    id: 'listas',
    name: 'Listas de precio',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Precio de menudeo y de mayoreo.',
    includes: 'El precio cambia según el tipo de cliente.',
    requires: [],
    status: 'nuevo',
  },
  {
    id: 'traspasos',
    name: 'Traspasos',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Mover mercancía de un almacén a otro.',
    includes: 'Sale de un lugar y se recibe en el otro.',
    requires: ['sucursales'],
    status: 'nuevo',
  },
  {
    id: 'reorden',
    name: 'Alertas de reorden',
    side: 'negocio',
    monthlyCents: 99_00,
    summary: 'Aviso cuando el stock baja del mínimo.',
    includes: 'El semáforo ya existe. La sugerencia de compra es nueva.',
    requires: [],
    status: 'parcial',
  },
  {
    id: 'escaparate',
    name: 'Escaparate',
    side: 'consumidor',
    monthlyCents: 349_00,
    summary: 'Catálogo público con precio y existencia.',
    includes: 'Lo ve quien compra, sin entrar a la caja.',
    requires: ['inventario'],
    status: 'nuevo',
  },
  {
    id: 'recoger',
    name: 'Pedido para recoger',
    side: 'consumidor',
    monthlyCents: 199_00,
    summary: 'El consumidor encarga y pasa a la tienda.',
    includes: 'El pedido queda pendiente hasta que se cobra en caja.',
    requires: ['escaparate'],
    status: 'nuevo',
  },
  {
    id: 'apartar',
    name: 'Apartar producto',
    side: 'consumidor',
    monthlyCents: 149_00,
    summary: 'Reserva un artículo durante un plazo.',
    includes: 'Descuenta lo disponible para que la caja no lo venda dos veces.',
    requires: ['escaparate'],
    status: 'nuevo',
  },
  {
    id: 'cuenta',
    name: 'Cuenta del consumidor',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Historial de quien compra y opción de repetir el pedido.',
    includes: 'Entra con su propia cuenta, aparte del personal.',
    requires: ['escaparate'],
    status: 'nuevo',
  },
  {
    id: 'avisos',
    name: 'Avisos',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Aviso de pedido listo o de artículo de vuelta.',
    includes: 'Se entera sin tener que llamar a la tienda.',
    requires: ['escaparate'],
    status: 'nuevo',
  },
  {
    id: 'favoritos',
    name: 'Favoritos',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Guarda artículos para comprar después.',
    includes: 'Quedan en su cuenta, con el precio y la existencia del momento.',
    requires: ['cuenta'],
    status: 'nuevo',
  },
  {
    id: 'devoluciones',
    name: 'Devoluciones y cambios',
    side: 'consumidor',
    monthlyCents: 149_00,
    summary: 'Pide un cambio o una devolución desde su cuenta.',
    includes: 'El negocio ve la solicitud y decide si el stock regresa.',
    requires: ['cuenta'],
    status: 'nuevo',
  },
  {
    id: 'donde',
    name: 'Dónde hay stock',
    side: 'consumidor',
    monthlyCents: 149_00,
    summary: 'Muestra en qué sucursal está el artículo.',
    includes: 'Consulta existencia por lugar, sin ver la caja.',
    requires: ['escaparate', 'sucursales'],
    status: 'nuevo',
  },
  {
    id: 'seguimiento',
    name: 'Seguimiento del pedido',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Ve en qué va su encargo para recoger.',
    includes: 'Recibido, preparando y listo para pasar.',
    requires: ['recoger'],
    status: 'nuevo',
  },
  {
    id: 'puntos',
    name: 'Puntos de compra',
    side: 'consumidor',
    monthlyCents: 149_00,
    summary: 'Suma puntos en cada compra y los consulta en su cuenta.',
    includes: 'El saldo vive en su cuenta, no en un papel.',
    requires: ['cuenta'],
    status: 'nuevo',
  },
  {
    id: 'resenas',
    name: 'Reseñas',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Opina sobre un artículo que ya vio en el escaparate.',
    includes: 'La opinión queda junto al producto.',
    requires: ['escaparate'],
    status: 'nuevo',
  },
  {
    id: 'cotizar',
    name: 'Cotizar desde casa',
    side: 'consumidor',
    monthlyCents: 149_00,
    summary: 'Arma una lista y pide el total antes de ir a la tienda.',
    includes: 'La cotización llega al negocio. No descuenta stock.',
    requires: ['escaparate'],
    status: 'nuevo',
  },
  {
    id: 'factura',
    name: 'Factura de tu compra',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Pide el comprobante de una compra desde su cuenta.',
    includes: 'El negocio recibe los datos. Este paso no timbra.',
    requires: ['cuenta'],
    status: 'nuevo',
  },
];

export const CUSTOM_PLAN_ID = 'personalizado';

export const verticals: Vertical[] = [
  {
    id: 'mostrador',
    name: 'Mostrador',
    blurb: 'Venta en el local, con stock y el resumen del día.',
    serviceIds: [...mostrador],
  },
  {
    id: 'ferreteria',
    name: 'Ferretería',
    blurb: 'Mostrador, compras, etiquetas y pedido para recoger.',
    serviceIds: [...mostrador, 'compras', 'codigos', 'escaparate', 'recoger'],
  },
  {
    id: 'refaccionaria',
    name: 'Refaccionaria',
    blurb: 'Mismo paquete de ferretería, para refacciones y autopartes.',
    serviceIds: [...mostrador, 'compras', 'codigos', 'escaparate', 'recoger'],
  },
  {
    id: 'abarrotes',
    name: 'Abarrotes',
    blurb: 'Mostrador, compras, lotes, conteos y reorden.',
    serviceIds: [...mostrador, 'compras', 'lotes', 'conteos', 'reorden'],
  },
  {
    id: 'farmacia',
    name: 'Farmacia',
    blurb: 'Mismo paquete de abarrotes, con caducidad y conteo.',
    serviceIds: [...mostrador, 'compras', 'lotes', 'conteos', 'reorden'],
  },
  {
    id: 'boutique',
    name: 'Boutique',
    blurb: 'Mostrador, variantes, listas de precio y escaparate.',
    serviceIds: [...mostrador, 'variantes', 'listas', 'escaparate'],
  },
  {
    id: 'taller',
    name: 'Taller con refacciones',
    blurb: 'Mostrador, agenda, clientes, compras y etiquetas.',
    serviceIds: [...mostrador, 'agenda', 'clientes', 'compras', 'codigos'],
  },
];

const byId = new Map(offerings.map((item) => [item.id, item]));

export function offeringById(id: string): Offering {
  const item = byId.get(id);
  if (!item) throw new Error(`Servicio desconocido: ${id}`);
  return item;
}

export function verticalById(id: string): Vertical | undefined {
  return verticals.find((item) => item.id === id);
}

export function requirementNames(id: string): string[] {
  return offeringById(id).requires.map((req) => offeringById(req).name);
}

function requirementsOf(id: string): string[] {
  const seen = new Set<string>();
  const walk = (current: string) => {
    for (const req of offeringById(current).requires) {
      if (seen.has(req)) continue;
      seen.add(req);
      walk(req);
    }
  };
  walk(id);
  return [...seen];
}

function dependentsOf(root: string, selected: ReadonlySet<string>): Set<string> {
  const remove = new Set<string>([root]);
  let changed = true;
  while (changed) {
    changed = false;
    for (const id of selected) {
      if (remove.has(id)) continue;
      if (offeringById(id).requires.some((req) => remove.has(req))) {
        remove.add(id);
        changed = true;
      }
    }
  }
  return remove;
}

export function toggleService(selected: readonly string[], id: string): string[] {
  offeringById(id);
  const set = new Set(selected);
  if (set.has(id)) {
    const remove = dependentsOf(id, set);
    return offerings.map((item) => item.id).filter((itemId) => set.has(itemId) && !remove.has(itemId));
  }
  for (const req of requirementsOf(id)) set.add(req);
  set.add(id);
  return offerings.map((item) => item.id).filter((itemId) => set.has(itemId));
}

export function selectionForVertical(verticalId: string): string[] {
  const vertical = verticalById(verticalId);
  if (!vertical) throw new Error(`Giro desconocido: ${verticalId}`);
  const set = new Set<string>();
  for (const id of vertical.serviceIds) {
    for (const req of requirementsOf(id)) set.add(req);
    set.add(id);
  }
  return offerings.map((item) => item.id).filter((id) => set.has(id));
}

export type Template = {
  id: string;
  name: string;
  side: Side;
  summary: string;
  requires: string[];
};

export type CustomPlan = {
  name: string;
  summary: string;
};

const consumerTemplates: Template[] = [
  { id: 'vitrina', name: 'Vitrina pública', side: 'consumidor', summary: 'Catálogo con precio y existencia.', requires: ['escaparate'] },
  { id: 'encargo', name: 'Encargo para recoger', side: 'consumidor', summary: 'El consumidor aparta el pedido y pasa a la tienda.', requires: ['recoger'] },
  { id: 'apartados', name: 'Apartados', side: 'consumidor', summary: 'Reserva un artículo por un plazo.', requires: ['apartar'] },
  { id: 'tu-cuenta', name: 'Tu cuenta', side: 'consumidor', summary: 'Historial y repetir un pedido.', requires: ['cuenta'] },
  { id: 'avisos-cliente', name: 'Avisos al consumidor', side: 'consumidor', summary: 'Aviso de pedido listo o de artículo de vuelta.', requires: ['avisos'] },
  { id: 'favoritos-cliente', name: 'Lista de favoritos', side: 'consumidor', summary: 'Artículos guardados en su cuenta.', requires: ['favoritos'] },
  { id: 'devoluciones-cliente', name: 'Mesa de cambios', side: 'consumidor', summary: 'Solicitud de cambio o devolución.', requires: ['devoluciones'] },
  { id: 'stock-sucursal', name: 'Stock por sucursal', side: 'consumidor', summary: 'En qué lugar hay piezas.', requires: ['donde'] },
  { id: 'seguimiento-cliente', name: 'Rastreo del encargo', side: 'consumidor', summary: 'Estados hasta que el pedido está listo.', requires: ['seguimiento'] },
  { id: 'puntos-cliente', name: 'Saldo de puntos', side: 'consumidor', summary: 'Consulta de puntos de compra.', requires: ['puntos'] },
  { id: 'resenas-cliente', name: 'Opiniones', side: 'consumidor', summary: 'Reseñas junto al artículo.', requires: ['resenas'] },
  { id: 'cotizador', name: 'Cotizador', side: 'consumidor', summary: 'Lista con total, antes de ir a la tienda.', requires: ['cotizar'] },
  { id: 'factura-cliente', name: 'Solicitud de factura', side: 'consumidor', summary: 'Pide el comprobante de una compra.', requires: ['factura'] },
  { id: 'club', name: 'Club de la tienda', side: 'consumidor', summary: 'Cuenta, puntos y favoritos juntos.', requires: ['cuenta', 'puntos', 'favoritos'] },
  { id: 'recoger-aviso', name: 'Recoger con aviso', side: 'consumidor', summary: 'Encargo para recoger y aviso cuando está listo.', requires: ['recoger', 'avisos'] },
];

export const templates: Template[] = [
  ...verticals.map((item) => ({
    id: item.id,
    name: item.name,
    side: 'negocio' as const,
    summary: item.blurb,
    requires: [...item.serviceIds],
  })),
  ...consumerTemplates,
];

export function templatesForPayment(paidIds: readonly string[], custom: CustomPlan | null): Template[] {
  const paid = new Set(paidIds);
  const unlocked = templates.filter((item) => item.requires.every((id) => paid.has(id)));
  const name = custom?.name.trim() ?? '';
  if (!name) return unlocked;
  return [
    {
      id: CUSTOM_PLAN_ID,
      name,
      side: 'negocio',
      summary: custom?.summary.trim() || 'Plan armado a mano con los servicios de este pago.',
      requires: [],
    },
    ...unlocked,
  ];
}

export type PayInput = {
  holder: string;
  number: string;
  exp: string;
  cvv: string;
};

export type PayResult = { ok: true } | { ok: false; message: string };

export const HOLDER_MAX = 40;
export const CARD_DIGITS = 16;
export const CVV_DIGITS = 3;

export const TEST_PAYMENT: PayInput = {
  holder: 'Cliente Prueba',
  number: '4242 4242 4242 4242',
  exp: '12/30',
  cvv: '123',
};

export function clampHolder(value: string): string {
  return value.replace(/[^\p{L}\s.'’-]/gu, '').slice(0, HOLDER_MAX);
}

export function clampCard(value: string): string {
  const digits = value.replace(/\D/g, '').slice(0, CARD_DIGITS);
  return digits.replace(/(\d{4})(?=\d)/g, '$1 ');
}

export function clampExp(value: string): string {
  let digits = value.replace(/\D/g, '').slice(0, 4);
  if (digits.length === 1 && Number(digits) > 1) digits = `0${digits}`;
  if (digits.length >= 2) {
    let month = Number(digits.slice(0, 2));
    if (month < 1) month = 1;
    if (month > 12) month = 12;
    digits = String(month).padStart(2, '0') + digits.slice(2, 4);
  }
  if (digits.length <= 2) return digits;
  return `${digits.slice(0, 2)}/${digits.slice(2)}`;
}

export function clampCvv(value: string): string {
  return value.replace(/\D/g, '').slice(0, CVV_DIGITS);
}

export function paymentWithinLimits(input: PayInput): boolean {
  const holder = input.holder.trim();
  const digits = input.number.replace(/\s+/g, '');
  const exp = input.exp.trim();
  const cvv = input.cvv.trim();
  return holder.length >= 3
    && holder.length <= HOLDER_MAX
    && digits.length === CARD_DIGITS
    && /^(0[1-9]|1[0-2])\/\d{2}$/.test(exp)
    && cvv.length === CVV_DIGITS;
}

export function simulatePayment(input: PayInput): PayResult {
  const holder = clampHolder(input.holder).trim();
  const digits = input.number.replace(/\D/g, '');
  const exp = input.exp.trim();
  const cvv = input.cvv.trim();
  if (input.holder.trim().length > HOLDER_MAX) return { ok: false, message: 'El titular admite hasta 40 caracteres.' };
  if (holder.length < 3) return { ok: false, message: 'Escribe el nombre del titular.' };
  if (digits.length > CARD_DIGITS) return { ok: false, message: 'La tarjeta de prueba admite 16 dígitos.' };
  if (digits.length !== CARD_DIGITS) return { ok: false, message: 'La tarjeta de prueba lleva 16 dígitos.' };
  if (exp.length > 5) return { ok: false, message: 'La vigencia admite 5 caracteres, en MM/AA.' };
  if (!/^(0[1-9]|1[0-2])\/\d{2}$/.test(exp)) return { ok: false, message: 'La vigencia va en MM/AA.' };
  if (cvv.length > CVV_DIGITS) return { ok: false, message: 'El código de prueba admite 3 dígitos.' };
  if (!/^\d{3}$/.test(cvv)) return { ok: false, message: 'El código de prueba lleva 3 dígitos.' };
  if (digits === '4000000000000002') return { ok: false, message: 'La simulación rechazó esta tarjeta de prueba.' };
  if (digits !== '4242424242424242') {
    return { ok: false, message: 'Para aprobar la simulación usa 4242 4242 4242 4242.' };
  }
  return { ok: true };
}

function taxOf(cents: number): number {
  return Math.round(cents * TAX_RATE);
}

export function buildQuote(selected: readonly string[], verticalId: string | null, billing: Billing): Quote {
  const packageIds = new Set(verticalId ? verticalById(verticalId)?.serviceIds ?? [] : []);
  const chosen = new Set(selected);
  const lines: QuoteLine[] = [];
  let packageList = 0;
  for (const item of offerings) {
    if (!chosen.has(item.id)) continue;
    const inPackage = packageIds.has(item.id);
    lines.push({ id: item.id, name: item.name, listCents: item.monthlyCents, inPackage });
    if (inPackage) packageList += item.monthlyCents;
  }
  const packageDiscountCents = Math.round(packageList * PACKAGE_RATE);
  const servicesList = lines.reduce((sum, line) => sum + line.listCents, 0);
  const monthlySubtotalCents = BASE_MONTHLY_CENTS + servicesList - packageDiscountCents;
  const monthlyTaxCents = taxOf(monthlySubtotalCents);
  const monthlyTotalCents = monthlySubtotalCents + monthlyTaxCents;
  const annualSubtotalCents = monthlySubtotalCents * 12;
  const annualAfterDiscountCents = Math.round(annualSubtotalCents * (1 - ANNUAL_RATE));
  const annualDiscountCents = annualSubtotalCents - annualAfterDiscountCents;
  const annualTaxCents = taxOf(annualAfterDiscountCents);
  const annualTotalCents = annualAfterDiscountCents + annualTaxCents;
  return {
    billing,
    baseCents: BASE_MONTHLY_CENTS,
    lines,
    packageDiscountCents,
    monthlySubtotalCents,
    monthlyTaxCents,
    monthlyTotalCents,
    annualSubtotalCents,
    annualDiscountCents,
    annualAfterDiscountCents,
    annualTaxCents,
    annualTotalCents,
    dueCents: billing === 'annual' ? annualTotalCents : monthlyTotalCents,
  };
}
