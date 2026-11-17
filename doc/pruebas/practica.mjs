// Datos de práctica + pruebas de todo el sistema OmniServ contra la API local.
// Uso: node practica.mjs <dir_salida> <sa_email> <sa_pass_file>
import { writeFileSync, readFileSync } from 'node:fs';
import { createHash, randomUUID, randomBytes } from 'node:crypto';

const [OUT, saEmail, saPassFile] = process.argv.slice(2);
const saPass = readFileSync(saPassFile, 'utf8').trim();
const API = 'http://localhost:8080/api/v1';
const results = [];
let n = 0;
function rec(modulo, caso, esperado, obtenido, ok) {
  n++;
  const r = { id: `P${String(n).padStart(2, '0')}`, modulo, caso, esperado, obtenido: String(obtenido), ok: !!ok };
  results.push(r);
  console.log(`${r.ok ? 'OK   ' : 'FALLA'} ${r.id} [${modulo}] ${caso} -> ${r.obtenido}`);
  return ok;
}
async function call(path, { method = 'GET', token, body, cookie } = {}) {
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers.Authorization = `Bearer ${token}`;
  if (cookie) headers.Cookie = cookie;
  const t0 = performance.now();
  const res = await fetch(API + path, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
  const ms = Math.round(performance.now() - t0);
  let data = null; try { data = await res.json(); } catch {}
  return { status: res.status, data, ms, setCookie: res.headers.get('set-cookie') };
}
const sha = (s) => createHash('sha256').update(s).digest('hex');
const isoLocal = (dayOffset, hhmm) => {
  const [h, m] = hhmm.split(':').map(Number);
  const d = new Date();
  d.setDate(d.getDate() + dayOffset);
  const p = (x) => String(x).padStart(2, '0');
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}T${p(h)}:${p(m)}:00-06:00`;
};

// ─── 1. Alta del negocio por el cotizador ───────────────────────────────────
const ownerEmail = `duena.ensayo.${Date.now()}@ejemplo.com`;
const plan = { billing: 'monthly', scale_tier: 'estandar', users: 3, branches: 1, service_ids: ['caja', 'agenda', 'clientes', 'inventario', 'reportes'], vertical_id: '' };
const co = await call('/billing/checkout', { method: 'POST', body: { email: ownerEmail, owner_name: 'Rosa Ensayo', business_name: 'Barbería El Ensayo', billing: plan.billing, scale_tier: plan.scale_tier, users: plan.users, branches: plan.branches, service_ids: plan.service_ids, vertical_id: plan.vertical_id } });
rec('Cobro y alta', 'Crear pedido desde el cotizador', 'pedido con monto calculado por el servidor', `HTTP ${co.status}, $${(co.data?.amount_cents ?? 0) / 100}`, [200, 201].includes(co.status) && co.data?.amount_cents > 0);
const ap = await call('/billing/dev/approve', { method: 'POST', body: { order_id: co.data.order_id, claim_token: co.data.claim_token } });
rec('Cobro y alta', 'Confirmar pago (modo desarrollo)', 'negocio, dueña y código de activación creados', `HTTP ${ap.status}`, ap.status === 200);
const rev = await call(`/billing/orders/${co.data.order_id}?claim=${encodeURIComponent(co.data.claim_token)}`);
const ownerPass = rev.data?.credentials?.password, actCode = rev.data?.credentials?.activation_code;
rec('Cobro y alta', 'Mostrar accesos una sola vez', 'contraseña y código visibles', ownerPass && actCode ? 'entregados' : 'faltan', !!ownerPass && !!actCode);
const rev2 = await call(`/billing/orders/${co.data.order_id}?claim=${encodeURIComponent(co.data.claim_token)}`);
rec('Seguridad', 'Volver a pedir los accesos', 'ya no se muestran', rev2.data?.credentials ? 'se mostraron otra vez' : 'no se muestran', !rev2.data?.credentials);

// ─── 2. Acceso ──────────────────────────────────────────────────────────────
const bad = await call('/auth/login', { method: 'POST', body: { email: ownerEmail, password: 'incorrecta-123', audience: 'web' } });
rec('Acceso', 'Contraseña incorrecta', '401', `HTTP ${bad.status}`, bad.status === 401);
const lo = await call('/auth/login', { method: 'POST', body: { email: ownerEmail, password: ownerPass, audience: 'web' } });
const T = lo.data?.access_token, ownerId = lo.data?.user?.id;
rec('Acceso', 'Login de la dueña', 'sesión con módulos del plan', `HTTP ${lo.status}, módulos ${JSON.stringify(lo.data?.user?.modules)}`, lo.status === 200 && ['pos', 'agenda', 'crm', 'inventory'].every((m) => lo.data.user.modules.includes(m)));

// ─── 3. Personal ────────────────────────────────────────────────────────────
const staffPass = () => 'Prac-' + randomBytes(9).toString('base64url') + '9!';
const cajeroPass = staffPass();
const cajero = await call('/users', { method: 'POST', token: T, body: { email: `luis.cajero.${Date.now()}@ejemplo.com`, password: cajeroPass, full_name: 'Luis Cajero (práctica)', role: 'cajero' } });
rec('Personal', 'Alta de cajero', '201', `HTTP ${cajero.status}`, [200, 201].includes(cajero.status));
const barbero = await call('/users', { method: 'POST', token: T, body: { email: `carlos.barbero.${Date.now()}@ejemplo.com`, password: staffPass(), full_name: 'Carlos Barbero (práctica)', role: 'tecnico' } });
rec('Personal', 'Alta de barbero (técnico)', '201', `HTTP ${barbero.status}`, [200, 201].includes(barbero.status));
const staff = (await call('/users', { token: T })).data || [];
const barberoId = staff.find((u) => u.full_name.startsWith('Carlos'))?.id;
const cajeroUser = staff.find((u) => u.full_name.startsWith('Luis'));

// ─── 4. Catálogo ────────────────────────────────────────────────────────────
const items = {};
const catalogo = [
  ['corte', { name: 'Corte clásico', type: 'service', sku: 'SRV-CORTE', base_price: 180, tax_rate_pct: 16 }],
  ['barba', { name: 'Arreglo de barba', type: 'service', sku: 'SRV-BARBA', base_price: 120, tax_rate_pct: 16 }],
  ['combo', { name: 'Corte + barba', type: 'service', sku: 'SRV-COMBO', base_price: 260, tax_rate_pct: 16 }],
  ['tinte', { name: 'Tinte de cabello', type: 'service', sku: 'SRV-TINTE', base_price: 350, tax_rate_pct: 16 }],
  ['cera', { name: 'Cera para peinar 100 g', type: 'product', sku: 'PRD-CERA', base_price: 150, tax_rate_pct: 16, track_inventory: true, min_stock: 5, initial_qty: 20 }],
  ['shampoo', { name: 'Shampoo anticaspa 400 ml', type: 'product', sku: 'PRD-SHAMPOO', base_price: 190, tax_rate_pct: 16, track_inventory: true, min_stock: 5, initial_qty: 3 }],
];
let catOk = 0;
for (const [k, body] of catalogo) {
  const r = await call('/catalog/items', { method: 'POST', token: T, body });
  if ([200, 201].includes(r.status)) catOk++;
}
const cat = (await call('/sync/catalog', { token: T })).data?.items || [];
for (const [k, body] of catalogo) items[k] = cat.find((i) => i.sku === body.sku)?.id;
rec('Catálogo', 'Alta de 4 servicios y 2 productos', '6 artículos en el catálogo', `${catOk} creados, ${Object.values(items).filter(Boolean).length} en catálogo`, catOk === 6 && Object.values(items).every(Boolean));
const catCaj = await call('/auth/login', { method: 'POST', body: { email: cajeroUser?.email || '', password: cajeroPass, audience: 'web' } });
const TC = catCaj.data?.access_token;
const catDeny = await call('/catalog/items', { method: 'POST', token: TC, body: { name: 'Intento cajero', type: 'service', sku: 'X', base_price: 1, tax_rate_pct: 16 } });
rec('Seguridad', 'Cajero intenta dar de alta un artículo', '403', `HTTP ${catDeny.status}`, catDeny.status === 403);

// ─── 5. Clientes ────────────────────────────────────────────────────────────
const nombres = ['Ana Prueba', 'Bruno Ficticio', 'Carla Ejemplo', 'Diego Muestra', 'Elena Ensayo'];
const clientes = [];
for (let i = 0; i < nombres.length; i++) {
  const r = await call('/customers', { method: 'POST', token: T, body: { full_name: nombres[i], phone: `55-0000-00${10 + i}`, email: `cliente${i + 1}@ejemplo.com`, notes: 'Dato de práctica' } });
  if (r.data?.id) clientes.push(r.data.id);
}
const custList = (await call('/customers', { token: T })).data || [];
if (clientes.length < 5) for (const c of custList) if (!clientes.includes(c.id)) clientes.push(c.id);
rec('Clientes', 'Alta de 5 clientes', '5 clientes', `${custList.length} clientes`, custList.length === 5);

// ─── 6. Inventario y compras ────────────────────────────────────────────────
const sup = await call('/inventory/suppliers', { method: 'POST', token: T, body: { name: 'Distribuidora Ficticia S.A.', contact_name: 'Marta Proveedora', email: 'ventas@ejemplo.com', phone: '55-0000-0099' } });
const supId = sup.data?.id || (await call('/inventory/suppliers', { token: T })).data?.[0]?.id;
rec('Inventario', 'Alta de proveedor', '201', `HTTP ${sup.status}`, [200, 201].includes(sup.status));
const po = await call('/inventory/purchase-orders', { method: 'POST', token: T, body: { supplier_id: supId, items: [{ item_id: items.shampoo, quantity: 12, unit_cost: 95 }] } });
const poId = po.data?.id || (await call('/inventory/purchase-orders', { token: T })).data?.[0]?.id;
rec('Inventario', 'Orden de compra de 12 shampoos', '201', `HTTP ${po.status}`, [200, 201].includes(po.status));
const stockOf = async (k) => ((await call('/inventory', { token: T })).data || []).find((r) => r.item_id === items[k])?.quantity;
const s0 = await stockOf('shampoo');
const rcv = await call(`/inventory/purchase-orders/${poId}/status`, { method: 'PATCH', token: T, body: { status: 'received' } });
const s1 = await stockOf('shampoo');
rec('Inventario', 'Recibir la orden suma existencias', `${s0} + 12 = ${Number(s0) + 12}`, `HTTP ${rcv.status}, existencia ${s1}`, rcv.status === 200 && Number(s1) === Number(s0) + 12);
const adj = await call('/inventory/adjust', { method: 'POST', token: T, body: { item_id: items.cera, delta: -2, note: 'Conteo físico: 2 piezas dañadas' } });
rec('Inventario', 'Ajuste por conteo (-2 ceras)', 'existencia 18', `HTTP ${adj.status}, existencia ${await stockOf('cera')}`, adj.status === 200 && Number(await stockOf('cera')) === 18);

// ─── 7. Agenda ──────────────────────────────────────────────────────────────
const citas = [
  ['10:00', items.corte, 0, 'completed'], ['11:00', items.combo, 1, 'completed'], ['12:30', items.barba, 2, 'confirmed'],
  ['16:00', items.tinte, 3, 'cancelled'], ['17:30', items.corte, 4, 'no_show'], ['18:30', items.barba, 0, 'scheduled'],
];
let citasOk = 0;
const citaIds = [];
for (const [h, item, ci, st] of citas) {
  const r = await call('/appointments', { method: 'POST', token: T, body: { customer_id: clientes[ci], staff_id: barberoId, scheduled_start: isoLocal(0, h), notes: 'Cita de práctica', item_ids: [item] } });
  const id = r.data?.appointment_id || r.data?.id;
  if (id) { citasOk++; citaIds.push(id); }
  if (id && st !== 'scheduled') await call(`/appointments/${id}/status`, { method: 'PATCH', token: T, body: { status: st, cancellation_reason: st === 'cancelled' ? 'El cliente reprogramó' : '' } });
}
const agenda = (await call('/appointments', { token: T })).data || [];
const porEstado = agenda.reduce((a, c) => ((a[c.status] = (a[c.status] || 0) + 1), a), {});
rec('Agenda', 'Alta de 6 citas y cambio de estado', '2 completadas, 1 confirmada, 1 cancelada, 1 no asistió, 1 programada', JSON.stringify(porEstado), citasOk === 6 && porEstado.completed === 2 && porEstado.no_show === 1);
const badSt = await call(`/appointments/${citaIds[5]}/status`, { method: 'PATCH', token: T, body: { status: 'borrada' } });
rec('Agenda', 'Estado de cita inválido', '400', `HTTP ${badSt.status}${badSt.status >= 400 ? ', ' + (badSt.data?.message || '') : ''}`, badSt.status === 400);

// ─── 8. Caja (POS) ──────────────────────────────────────────────────────────
const sh = await call('/pos/shifts/open', { method: 'POST', token: T, body: { opening_amount: 500 } });
const shiftId = sh.data?.shift_id || sh.data?.id || (await call('/pos/shifts/current', { token: T })).data?.id;
rec('Caja', 'Abrir turno con fondo de $500', '201', `HTTP ${sh.status}`, [200, 201].includes(sh.status) && !!shiftId);
const sale = (its, pays, extra = {}) => call('/pos/sales', { method: 'POST', token: T, body: { event_id: randomUUID(), shift_id: shiftId, items: its, payments: pays, ...extra } });
const ventas = [
  [[{ item_id: items.corte, quantity: 1 }], [{ method: 'cash', amount: 208.8 }]],
  [[{ item_id: items.combo, quantity: 1 }, { item_id: items.cera, quantity: 1 }], [{ method: 'card', amount: 475.6 }]],
  [[{ item_id: items.barba, quantity: 1 }], [{ method: 'transfer', amount: 139.2 }]],
  [[{ item_id: items.corte, quantity: 1, discount_pct: 10 }], [{ method: 'cash', amount: 187.92 }]],
  [[{ item_id: items.shampoo, quantity: 2 }], [{ method: 'cash', amount: 440.8 }]],
];
const saleIds = [];
for (const [its, pays] of ventas) {
  const r = await sale(its, pays);
  if (r.data?.sale_id) saleIds.push(r.data.sale_id);
}
rec('Caja', 'Registrar 5 ventas (efectivo, tarjeta, transferencia, con descuento)', '5 ventas con ticket', `${saleIds.length} registradas`, saleIds.length === 5);
const desc = await sale([{ item_id: items.corte, quantity: 1, discount_pct: 50 }], [{ method: 'cash', amount: 104.4 }]);
rec('Caja', 'Descuento de 50% (tope del negocio 10%)', 'rechazada (422)', `HTTP ${desc.status}`, desc.status === 422);
const neg = await sale([{ item_id: items.corte, quantity: -1 }], [{ method: 'cash', amount: 100 }]);
rec('Caja', 'Cantidad negativa', 'rechazada', `HTTP ${neg.status}`, neg.status >= 400 && neg.status < 500);
const ceraAntes = Number(await stockOf('cera'));
const sobre = await sale([{ item_id: items.cera, quantity: ceraAntes + 5 }], [{ method: 'card', amount: 174 * (ceraAntes + 5) }]);
const ceraDespues = Number(await stockOf('cera'));
rec('Inventario', `Vender ${ceraAntes + 5} ceras con ${ceraAntes} en existencia`, 'rechazar la venta o dejar la existencia en negativo/avisar', `HTTP ${sobre.status}, existencia ${ceraAntes} → ${ceraDespues}`, !(sobre.status === 201 && ceraDespues === ceraAntes));
if (sobre.data?.sale_id) saleIds.push(sobre.data.sale_id);
const vCaj = await call(`/pos/sales/${saleIds[0]}/void`, { method: 'POST', token: TC, body: { reason: 'Prueba de permiso de cajero' } });
rec('Seguridad', 'Cajero intenta anular una venta', '403', `HTTP ${vCaj.status}`, vCaj.status === 403);
const shAntes = Number(await stockOf('shampoo'));
const v = await call(`/pos/sales/${saleIds[4]}/void`, { method: 'POST', token: T, body: { reason: 'Cliente devolvió los shampoos' } });
const shDespues = Number(await stockOf('shampoo'));
rec('Caja', 'Anular venta con motivo', '200', `HTTP ${v.status}`, v.status === 200);
rec('Inventario', 'Anular venta de 2 shampoos devuelve existencias', `${shAntes} → ${shAntes + 2}`, `${shAntes} → ${shDespues}`, shDespues === shAntes + 2);
const vCorto = await call(`/pos/sales/${saleIds[2]}/void`, { method: 'POST', token: T, body: { reason: 'x' } });
rec('Caja', 'Anular con motivo de 1 letra (regla: mínimo 10)', 'rechazada (400)', `HTTP ${vCorto.status}`, vCorto.status === 400);

// ─── 9. Teléfono: activación, PIN y ventas sin red ──────────────────────────
const red = await call('/activation/redeem', { method: 'POST', body: { code: actCode, device_info: { name: 'Teléfono de práctica', model: 'Simulado', os: 'android', app_version: '1.0.0' } } });
const TD = red.data?.access_token, deviceId = red.data?.device_id;
rec('App móvil', 'Activar teléfono con el código del plan', 'sesión de dispositivo + licencia', `HTTP ${red.status}, módulos ${JSON.stringify(red.data?.modules)}`, [200, 201].includes(red.status) && !!red.data?.license);
const red2 = await call('/activation/redeem', { method: 'POST', body: { code: 'OMNI-AAAA-BBBB-CCCC', device_info: { name: 'x' } } });
rec('Seguridad', 'Código de activación inventado', 'rechazado', `HTTP ${red2.status}`, red2.status >= 400);
const pin = await call(`/users/${ownerId}/pin`, { method: 'PUT', token: T, body: { pin: '4826' } });
const pinC = await call(`/users/${cajeroUser?.id}/pin`, { method: 'PUT', token: T, body: { pin: '7391' } });
rec('App móvil', 'Definir PIN de la dueña y del cajero para el teléfono', '200 y 200', `HTTP ${pin.status} y ${pinC.status}`, pin.status === 200 && pinC.status === 200);
const pull = await call('/device/sync/pull', { token: TD });
rec('App móvil', 'Descargar catálogo y empleados al teléfono', 'datos del negocio', `HTTP ${pull.status}`, pull.status === 200);
const ev = (payload, mins) => { const raw = JSON.stringify(payload); return { event_id: randomUUID(), event_type: 'sale.create', payload, payload_hash: sha(raw), client_time: new Date(Date.now() - mins * 60000).toISOString(), actor_id: ownerId }; };
const off1 = ev({ shift_id: shiftId, items: [{ item_id: items.corte, quantity: 1 }], payments: [{ method: 'cash', amount: 208.8 }], notes: 'Venta sin red (práctica)' }, 12);
const off2 = ev({ shift_id: shiftId, items: [{ item_id: items.barba, quantity: 1 }], payments: [{ method: 'cash', amount: 139.2 }], notes: 'Venta sin red (práctica)' }, 8);
const tamper = ev({ shift_id: shiftId, items: [{ item_id: items.tinte, quantity: 1 }], payments: [{ method: 'cash', amount: 406 }] }, 5);
tamper.payload.items[0].quantity = 10; // se altera después de calcular el hash
const b1 = await call('/device/sync/batch', { method: 'POST', token: TD, body: { events: [off1, off2, tamper] } });

rec('Sin internet', 'Sincronizar 2 ventas hechas sin red + 1 alterada', '2 aplicadas, 1 rechazada', `aplicadas ${b1.data?.applied}, rechazadas ${b1.data?.rejected}`, b1.data?.applied === 2 && b1.data?.rejected === 1);
const offCount = async () => ((await call('/pos/sales', { token: T })).data || []).filter((x) => x.origin === 'offline').length;
const antes = await offCount();
const b2 = await call('/device/sync/batch', { method: 'POST', token: TD, body: { events: [off1] } });
const despues = await offCount();
rec('Sin internet', 'Reenviar la misma venta (red intermitente) no la duplica', `ventas sin red: ${antes} → ${antes}`, `ventas sin red: ${antes} → ${despues}`, despues === antes && antes === 2);
rec('Sin internet', 'La respuesta distingue un reenvío de una venta nueva', 'duplicado reportado como duplicado', `la respuesta dice aplicadas ${b2.data?.applied}`, b2.data?.applied === 0);

// ─── 10. Reportes ───────────────────────────────────────────────────────────
const ov = await call('/reports/overview', { token: T });
rec('Reportes', 'Resumen del día', 'ventas y tickets del día', `HTTP ${ov.status}, ${JSON.stringify(ov.data?.today ?? ov.data?.sales_today ?? Object.keys(ov.data || {}).slice(0, 5))}`, ov.status === 200);

// ─── 11. Aislamiento entre negocios ─────────────────────────────────────────
const demo = await call('/auth/login', { method: 'POST', body: { email: 'admin@demo.com', password: 'OmniServ2026!', audience: 'web' } });
const hist = await call(`/customers/${clientes[0]}/history`, { token: demo.data?.access_token });
const demoCust = ((await call('/customers', { token: demo.data?.access_token })).data || []).some((c) => c.full_name === 'Ana Prueba');
const vacio = !hist.data || ((hist.data.sales || []).length === 0 && (hist.data.appointments || []).length === 0);
rec('Seguridad', 'Otro negocio (demo) consulta un cliente de El Ensayo', 'no recibe ningún dato', `HTTP ${hist.status}, historial vacío: ${vacio}, aparece en su lista: ${demoCust}`, vacio && !demoCust);

// ─── 12. Cierre de turno y panel de la plataforma ───────────────────────────
const cl = await call(`/pos/shifts/${shiftId}/close`, { method: 'POST', token: T, body: { closing_amount: 900, notes: 'Cierre de práctica' } });
rec('Caja', 'Cerrar turno con arqueo', '200', `HTTP ${cl.status}, ${JSON.stringify(cl.data?.difference ?? cl.data?.expected_cash ?? '')}`, cl.status === 200);
const sa = await call('/auth/platform/login', { method: 'POST', body: { email: saEmail, password: saPass } });
const list = await call('/platform/subscriptions', { token: sa.data?.access_token });
const row = (list.data || []).find((s) => s.owner_email === ownerEmail);
rec('Plataforma', 'El superadmin ve el negocio con su plan', 'Estándar mensual, 3 usuarios, 5 servicios', row ? `${row.contents?.scale_tier}, ${row.contents?.billing}, ${row.active_users}/${row.contents?.users} usuarios, ${row.contents?.service_ids.length} servicios, ${row.active_devices} disp.` : 'no aparece', row && row.contents?.service_ids.length === 5 && row.active_devices === 1);

writeFileSync(`${OUT}/resultados.json`, JSON.stringify({ results, tenant: row?.id, ownerEmail, saleIds, citaIds, plan }, null, 2));
writeFileSync(`${OUT}/.owner`, JSON.stringify({ email: ownerEmail, password: ownerPass, cajero: cajeroUser?.email, cajeroPass }));
console.log(`\n${results.filter((r) => r.ok).length}/${results.length} OK`);
