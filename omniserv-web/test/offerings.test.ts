import assert from 'node:assert/strict';
import test from 'node:test';
import {
  buildQuote,
  clampCard,
  clampCvv,
  clampExp,
  clampHolder,
  paymentWithinLimits,
  selectionForVertical,
  simulatePayment,
  templatesForPayment,
  toggleService,
} from '../src/lib/offerings.ts';

function ids(list: readonly string[]): string[] {
  return [...list].sort();
}

test('marcar el escaparate enciende el inventario', () => {
  assert.deepEqual(ids(toggleService([], 'escaparate')), ids(['inventario', 'escaparate']));
});

test('marcar apartar enciende escaparate e inventario', () => {
  assert.deepEqual(
    ids(toggleService([], 'apartar')),
    ids(['inventario', 'escaparate', 'apartar']),
  );
});

test('quitar el inventario apaga lo que lo necesita', () => {
  const withStore = toggleService([], 'escaparate');
  assert.deepEqual(toggleService(withStore, 'inventario'), []);
});

test('quitar un pedido no apaga el escaparate', () => {
  const selected = toggleService(toggleService([], 'recoger'), 'apartar');
  const next = toggleService(selected, 'recoger');
  assert.deepEqual(ids(next), ids(['inventario', 'escaparate', 'apartar']));
});

test('el paquete de mostrador descuenta 10 % solo sobre sus servicios', () => {
  const selected = selectionForVertical('mostrador');
  const quote = buildQuote(selected, 'mostrador', 'monthly');
  assert.equal(quote.packageDiscountCents, 74_70);
  assert.equal(quote.monthlySubtotalCents, 672_30);
  assert.equal(quote.monthlyTaxCents, 107_57);
  assert.equal(quote.monthlyTotalCents, 779_87);
  assert.equal(quote.dueCents, quote.monthlyTotalCents);
});

test('un extra fuera del paquete se cobra a precio de lista', () => {
  const selected = toggleService(selectionForVertical('ferreteria'), 'sucursales');
  const quote = buildQuote(selected, 'ferreteria', 'monthly');
  const extra = quote.lines.find((line) => line.id === 'sucursales');
  assert.equal(extra?.inPackage, false);
  assert.equal(extra?.listCents, 249_00);
  assert.equal(quote.packageDiscountCents, 164_30);
  assert.equal(quote.monthlySubtotalCents, 1_727_70);
  assert.equal(quote.monthlyTaxCents, 276_43);
  assert.equal(quote.monthlyTotalCents, 2_004_13);
});

test('sin giro no hay descuento de paquete', () => {
  const quote = buildQuote(['caja', 'inventario', 'reportes'], null, 'monthly');
  assert.equal(quote.packageDiscountCents, 0);
  assert.equal(quote.lines.every((line) => !line.inPackage), true);
});

test('el anual descuenta 15 % sobre doce meses y luego cobra IVA', () => {
  const quote = buildQuote(['caja'], null, 'annual');
  assert.equal(quote.annualSubtotalCents, 349_00 * 12);
  assert.equal(quote.annualDiscountCents, 628_20);
  assert.equal(quote.annualAfterDiscountCents, 3_559_80);
  assert.equal(quote.annualTaxCents, 569_57);
  assert.equal(quote.annualTotalCents, 4_129_37);
  assert.equal(quote.dueCents, quote.annualTotalCents);
});

test('traspasos enciende sucursales', () => {
  assert.deepEqual(ids(toggleService([], 'traspasos')), ids(['sucursales', 'traspasos']));
});

test('dónde hay stock enciende sucursales, escaparate e inventario', () => {
  assert.deepEqual(
    ids(toggleService([], 'donde')),
    ids(['sucursales', 'inventario', 'escaparate', 'donde']),
  );
});

test('el plan personalizado no hereda el descuento del giro', () => {
  const selected = selectionForVertical('ferreteria');
  const quote = buildQuote(selected, 'personalizado', 'monthly');
  assert.equal(quote.packageDiscountCents, 0);
});

test('las plantillas disponibles son las que cubre el pago', () => {
  const paid = selectionForVertical('ferreteria');
  const names = templatesForPayment(paid, null).map((item) => item.id).sort();
  assert.deepEqual(names, ['editor-sitio', 'ferreteria', 'inventario-movil', 'menu-qr', 'mostrador', 'pos-restaurante', 'refaccionaria', 'sitio-panaderia', 'tienda-ecommerce'].sort());
});

test('el plan personalizado entra como plantilla propia', () => {
  const list = templatesForPayment(['caja'], { name: 'Mi bodega', summary: 'Refacciones' });
  assert.equal(list[0]?.id, 'personalizado');
  assert.equal(list[0]?.name, 'Mi bodega');
  assert.equal(list.some((item) => item.id === 'mostrador'), false);
});

test('los campos de pago cortan lo que pasa del límite', () => {
  assert.equal(clampCard('42424242424242429999'), '4242 4242 4242 4242');
  assert.equal(clampCard('4242 abcd 4242'), '4242 4242');
  assert.equal(clampCvv('12345'), '123');
  assert.equal(clampCvv('12a'), '12');
  assert.equal(clampExp('12301'), '12/30');
  assert.equal(clampExp('13/99'), '12/99');
  assert.equal(clampHolder(`${'A'.repeat(50)}1`), 'A'.repeat(40));
  assert.equal(paymentWithinLimits({
    holder: 'A'.repeat(41),
    number: '42424242424242429',
    exp: '12/301',
    cvv: '1234',
  }), false);
  const over = simulatePayment({
    holder: 'A'.repeat(41),
    number: '42424242424242429',
    exp: '12/30',
    cvv: '123',
  });
  assert.equal(over.ok, false);
});

test('la simulación aprueba solo la tarjeta de prueba', () => {
  const approved = simulatePayment({
    holder: 'Ada Lopez',
    number: '4242 4242 4242 4242',
    exp: '12/30',
    cvv: '123',
  });
  assert.equal(approved.ok, true);
  const denied = simulatePayment({
    holder: 'Ada Lopez',
    number: '4000 0000 0000 0002',
    exp: '12/30',
    cvv: '123',
  });
  assert.equal(denied.ok, false);
  const unknown = simulatePayment({
    holder: 'Ada Lopez',
    number: '4111111111111111',
    exp: '12/30',
    cvv: '123',
  });
  assert.equal(unknown.ok, false);
});
