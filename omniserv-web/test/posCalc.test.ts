import assert from 'node:assert/strict';
import test from 'node:test';
import { change, commission, countCents, lineCents, marginPct, quickCash, splitEven, tip, toCents, totals, weightedCost } from '../src/lib/posCalc.ts';

test('totales con descuento por línea y general, IVA incluido cuadra al centavo', () => {
  const t = totals([{ priceCents: 3550, qty: 3 }, { priceCents: 12900, qty: 1, discountPct: 10 }], 5);
  // 10650 + 11610 = 22260; -5% = 21147
  assert.equal(t.gross, 23550);
  assert.equal(t.total, 21147);
  assert.equal(t.discount, 2403);
  assert.equal(t.base + t.iva, t.total);
  assert.equal(t.base, 18230);
});

test('descuento fuera de rango se acota', () => {
  assert.equal(lineCents({ priceCents: 1000, qty: 2, discountPct: 150 }), 0);
  assert.equal(lineCents({ priceCents: 1000, qty: 2, discountPct: -5 }), 2000);
});

test('cambio y billetes sugeridos', () => {
  assert.equal(change(21147, 50000), 28853);
  assert.ok(change(21147, 20000) < 0);
  assert.deepEqual(quickCash(21147), [21147, 22000, 25000, 30000]);
  assert.deepEqual(quickCash(50000), [50000, 60000, 100000]);
});

test('dividir cuenta reparte los centavos', () => {
  const parts = splitEven(10001, 3);
  assert.deepEqual(parts, [3334, 3334, 3333]);
  assert.equal(parts.reduce((a, b) => a + b, 0), 10001);
  assert.deepEqual(splitEven(500, 0), [500]);
});

test('propina, comisión, costo promedio, margen, conteo y captura', () => {
  assert.equal(tip(84750, 10), 8475);
  assert.equal(commission(65000, 35), 22750);
  assert.equal(weightedCost(10, 1000, 30, 1200), 1150);
  assert.equal(weightedCost(-2, 1000, 5, 1200), 1200);
  assert.equal(marginPct(11600, 6000), 40);
  assert.equal(countCents({ 50000: 2, 2000: 3, 100: 7 }), 106700);
  assert.equal(toCents('1,200.50'), 120050);
  assert.equal(toCents('abc'), 0);
  assert.equal(toCents('-5'), 0);
});
