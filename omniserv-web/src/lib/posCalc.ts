// Cálculos de dinero de las plantillas de negocio (punto de venta, restaurante, inventario, salón).
// Todo va en centavos enteros para que las sumas cuadren al centavo. Los precios ya incluyen IVA,
// como se cobra en mostrador en México.

export const IVA = 0.16;

export type Line = { priceCents: number; qty: number; discountPct?: number };

/** Importe de una línea con su descuento, redondeado al centavo. */
export function lineCents(l: Line): number {
  const pct = Math.min(Math.max(l.discountPct ?? 0, 0), 100);
  return Math.round(l.priceCents * l.qty * (1 - pct / 100));
}

export type Totals = { gross: number; discount: number; total: number; base: number; iva: number };

/** Totales de una cuenta: descuento por línea y luego el general; desglosa el IVA incluido. */
export function totals(lines: readonly Line[], globalPct = 0): Totals {
  const gross = lines.reduce((s, l) => s + Math.round(l.priceCents * l.qty), 0);
  const afterLines = lines.reduce((s, l) => s + lineCents(l), 0);
  const pct = Math.min(Math.max(globalPct, 0), 100);
  const total = Math.round(afterLines * (1 - pct / 100));
  const base = Math.round(total / (1 + IVA));
  return { gross, discount: gross - total, total, base, iva: total - base };
}

/** Cambio a entregar; negativo si falta dinero. */
export function change(totalCents: number, paidCents: number): number {
  return paidCents - totalCents;
}

/** Billetes sugeridos para pagar en efectivo: el exacto y los siguientes billetes redondos. */
export function quickCash(totalCents: number): number[] {
  const out = new Set<number>([totalCents]);
  for (const bill of [2000, 5000, 10000, 20000, 50000, 100000]) {
    const up = Math.ceil(totalCents / bill) * bill;
    if (up > totalCents) out.add(up);
    if (out.size >= 4) break;
  }
  return [...out].sort((a, b) => a - b);
}

/** Divide una cuenta en partes iguales; los centavos sobrantes van en las primeras partes. */
export function splitEven(totalCents: number, parts: number): number[] {
  const n = Math.max(1, Math.floor(parts));
  const each = Math.floor(totalCents / n);
  const rest = totalCents - each * n;
  return Array.from({ length: n }, (_, i) => each + (i < rest ? 1 : 0));
}

/** Propina sobre el total, redondeada al centavo. */
export function tip(totalCents: number, pct: number): number {
  return Math.round(totalCents * Math.max(pct, 0) / 100);
}

/** Costo promedio ponderado al recibir mercancía. */
export function weightedCost(stockQty: number, costCents: number, inQty: number, inCostCents: number): number {
  const qty = Math.max(stockQty, 0) + inQty;
  if (qty <= 0) return inCostCents;
  return Math.round((Math.max(stockQty, 0) * costCents + inQty * inCostCents) / qty);
}

/** Margen sobre el precio de venta (con IVA incluido en el precio, el costo es sin IVA). */
export function marginPct(priceCents: number, costCents: number): number {
  const base = priceCents / (1 + IVA);
  return base > 0 ? Math.round(((base - costCents) / base) * 1000) / 10 : 0;
}

/** Suma de un conteo de cajón por denominación (en centavos). */
export function countCents(counts: Record<number, number>): number {
  return Object.entries(counts).reduce((s, [den, n]) => s + Number(den) * (n || 0), 0);
}

/** Comisión sobre un importe. */
export function commission(amountCents: number, pct: number): number {
  return Math.round(amountCents * pct / 100);
}

/** Pesos a centavos desde lo que escribe el cajero ("125.5", "1,200"). */
export function toCents(text: string | number): number {
  const n = typeof text === 'number' ? text : Number(String(text).replace(/[,\s$]/g, ''));
  return Number.isFinite(n) && n > 0 ? Math.round(n * 100) : 0;
}
