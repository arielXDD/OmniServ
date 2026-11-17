// Genera PRUEBA_MAGO_DE_OZ_Y_SISTEMA_OMNISERV.docx. Uso: node gen_word.js <dir_wizard> <salida.docx> <flutter_resumen>
const fs = require('fs');
const path = require('path');
const {
  Document, Packer, Paragraph, TextRun, ImageRun, Table, TableRow, TableCell, WidthType, ShadingType,
  AlignmentType, HeadingLevel, LevelFormat, PageBreak, BorderStyle, Footer, PageNumber, TableOfContents,
} = require('docx');

const [W, OUT, FLUTTER] = process.argv.slice(2);
const res = JSON.parse(fs.readFileSync(path.join(W, 'resultados.json'), 'utf8')).results;
const woz = JSON.parse(fs.readFileSync(path.join(W, 'woz.json'), 'utf8'));
const FONT = 'Times New Roman';
const CONTENT = 9360; // ancho útil en DXA (Carta, márgenes de 1")

const p = (text, opts = {}) => new Paragraph({ spacing: { after: 120 }, ...opts, children: [].concat(text).map((t) => (typeof t === 'string' ? new TextRun(t) : t)) });
const b = (t) => new TextRun({ text: t, bold: true });
const h1 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun(t)] });
const h2 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_2, children: [new TextRun(t)] });
const bullet = (t) => new Paragraph({ numbering: { reference: 'vinetas', level: 0 }, spacing: { after: 60 }, children: [].concat(t).map((x) => (typeof x === 'string' ? new TextRun(x) : x)) });
const num = (t, ref = 'pasos') => new Paragraph({ numbering: { reference: ref, level: 0 }, spacing: { after: 60 }, children: [].concat(t).map((x) => (typeof x === 'string' ? new TextRun(x) : x)) });

function pngSize(file) {
  const buf = fs.readFileSync(file);
  return { w: buf.readUInt32BE(16), h: buf.readUInt32BE(20), buf };
}
let fig = 0;
function figura(file, caption, maxW = 620, maxH = 760) {
  const { w, h, buf } = pngSize(path.join(W, file));
  let width = Math.min(maxW, w), height = Math.round((h * width) / w);
  if (height > maxH) { height = maxH; width = Math.round((w * height) / h); }
  fig++;
  return [
    new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 120, after: 60 }, keepNext: true,
      children: [new ImageRun({ type: 'png', data: buf, transformation: { width, height }, altText: { title: caption, description: caption, name: file } })] }),
    new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 240 }, children: [new TextRun({ text: `Figura ${fig}. ${caption}`, italics: true, size: 20 })] }),
  ];
}

const border = { style: BorderStyle.SINGLE, size: 4, color: '999999' };
const borders = { top: border, bottom: border, left: border, right: border };
function tabla(headers, rows, widths, opts = {}) {
  const total = widths.reduce((a, x) => a + x, 0);
  const cell = (text, w, head, fill) => new TableCell({
    borders, width: { size: w, type: WidthType.DXA },
    shading: head ? { fill: 'D9D9D9', type: ShadingType.CLEAR, color: 'auto' } : fill ? { fill, type: ShadingType.CLEAR, color: 'auto' } : undefined,
    margins: { top: 60, bottom: 60, left: 100, right: 100 },
    children: [new Paragraph({ children: [new TextRun({ text: String(text), bold: head, size: opts.size || 20 })] })],
  });
  return new Table({
    width: { size: total, type: WidthType.DXA }, columnWidths: widths,
    rows: [
      new TableRow({ tableHeader: true, children: headers.map((t, i) => cell(t, widths[i], true)) }),
      ...rows.map((r) => new TableRow({ children: r.map((t, i) => cell(t, widths[i], false, opts.fill ? opts.fill(r) : undefined)) })),
    ],
  });
}
const espacio = () => new Paragraph({ spacing: { after: 120 }, children: [] });

// ─── Datos derivados ────────────────────────────────────────────────────────
const okN = res.filter((r) => r.ok).length;
const modulos = [...new Set(res.map((r) => r.modulo))].map((m) => {
  const xs = res.filter((r) => r.modulo === m);
  return [m, xs.length, xs.filter((r) => r.ok).length, xs.filter((r) => !r.ok).length];
});
const wozReg = woz.filter((r) => r.registrada).length;
const tiempos = woz.filter((r) => r.segundos != null).map((r) => r.segundos);

const hallazgos = [
  ['H1', 'Alta', 'Recibir una orden de compra siempre falla (error 500) y no suma existencias.', 'inventory.go:363 guarda el movimiento con tipo "purchase_receive" y la tabla solo acepta "purchase"; el error se ignora con "_, _ =" y aborta la transacción.', 'Usar "purchase" y no ignorar errores dentro de la transacción.', 'P14'],
  ['H2', 'Alta', 'Anular una venta no devuelve las existencias del producto.', 'pos.go (handleVoidSale) solo cambia el estado de la venta.', 'Al anular, sumar de vuelta las cantidades y registrar el movimiento.', 'P25'],
  ['H3', 'Media', 'Se puede vender más de lo que hay: la venta pasa y la existencia no cambia ni se avisa.', 'pos.go:402 descuenta solo si quantity >= cantidad; si no, no hace nada.', 'Rechazar la venta o permitir negativo con alerta, según la regla del negocio.', 'P22'],
  ['H4', 'Media', 'Las reglas de validación declaradas no se ejecutan (ej. motivo de anulación de 1 letra aceptado).', 'Hay 28 etiquetas validate:"..." pero Echo no tiene validador registrado.', 'Registrar un validador o validar a mano en cada handler.', 'P26'],
  ['H5', 'Media', 'Un estado de cita inválido responde 404 con el mensaje interno de PostgreSQL.', 'appointments.go:215 devuelve err.Error() al cliente.', 'Validar el estado (400) y no exponer errores internos (tarea F2.7).', 'P17'],
  ['H6', 'Media', 'Los números de ticket son una sola secuencia para todos los negocios.', 'migración 004: ticket_number_seq global; un negocio nuevo empezó en el ticket #42.', 'Secuencia por negocio (contador en la tabla del negocio).', 'Fig. reportes'],
  ['H7', 'Baja', 'Al reenviar una venta sin red, la respuesta la cuenta como "aplicada" aunque no se duplica.', 'sync/device.go suma los duplicados en Applied.', 'Reportar duplicados aparte, como /sync/batch.', 'P33'],
  ['H8', 'Baja', 'Las ventas descuentan existencias pero no dejan movimiento (no hay historial de salidas).', 'pos.go no inserta en inventory_movements.', 'Registrar un movimiento "sale" por línea.', 'Fig. BD inventario'],
];

// ─── Documento ──────────────────────────────────────────────────────────────
const hoy = '17 de noviembre de 2026';
const children = [
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 2400, after: 240 }, children: [new TextRun({ text: 'OmniServ', bold: true, size: 56 })] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 240 }, children: [new TextRun({ text: 'Prueba de Mago de Oz y pruebas del sistema con datos de práctica', size: 36 })] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 960 }, children: [new TextRun({ text: 'Ensayo del PMV: reservas, agenda, caja, inventario, app móvil y panel de la plataforma', italics: true, size: 26 })] }),
  new Paragraph({ alignment: AlignmentType.CENTER, children: [new TextRun({ text: 'Equipo: Ariel Guevara · José Manuel Villa · Julián David Sierra', size: 24 })] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 120 }, children: [new TextRun({ text: hoy, size: 24 })] }),
  new Paragraph({ children: [new PageBreak()] }),

  new Paragraph({ spacing: { after: 200 }, children: [new TextRun({ text: 'Contenido', bold: true, size: 28 })] }),
  new TableOfContents('Contenido', { hyperlink: true, headingStyleRange: '1-2' }),
  new Paragraph({ children: [new PageBreak()] }),

  h1('1. Resumen'),
  p(['Se hizo un ', b('ensayo completo'), ' del PMV con una barbería ficticia, "Barbería El Ensayo", y datos de práctica: compra del plan, personal, catálogo, clientes, citas, ventas, inventario, un teléfono activado con ventas sin internet y el panel de la plataforma.']),
  tabla(['Prueba', 'Resultado'], [
    ['Mago de Oz (reservas públicas)', `${wozReg} de ${woz.length} reservas quedaron en la agenda real; 1 necesitó llamar al cliente (servicio sin equivalente).`],
    ['Pruebas de todo el sistema', `${okN} de ${res.length} casos pasaron; ${res.length - okN} fallas son errores reales del sistema.`],
    ['Hallazgos', `${hallazgos.length} errores documentados (2 altos, 4 medios, 2 bajos) más 4 aprendizajes del Mago de Oz.`],
    ['App móvil (pruebas automáticas)', FLUTTER],
  ], [3000, 6360]),
  espacio(),
  p(['Importante: el Mago de Oz de este documento es un ', b('ensayo interno'), ': el equipo hizo de cliente y de mago para validar el protocolo y la herramienta. La prueba con clientes reales se corre en el piloto (sección 2.7).']),

  h1('2. Prueba de Mago de Oz'),
  h2('2.1 Qué es y por qué se aplica aquí'),
  p('En una prueba de Mago de Oz el cliente usa lo que parece un sistema automático, pero detrás una persona hace el trabajo a mano. Sirve para medir si la función tiene demanda antes de programarla.'),
  p(['En OmniServ, la función candidata es la ', b('reserva pública de citas'), ' (tarea M5 del plan, aún no construida). La página "Portal de Reservas & Citas" ya existe y le dice al cliente que su cita quedó confirmada con folio y que se le envió WhatsApp y correo, pero no manda nada a ningún servidor. El "mago" es el equipo: recibe la reserva y la registra a mano en la agenda real de la barbería.']),
  tabla(['Lo que ve el cliente', 'Lo que pasa detrás (el mago)'], [
    ['Elige servicio, especialista, día y hora en la página pública.', 'Nada todavía: la página no envía datos.'],
    ['Escribe nombre, teléfono y notas, y confirma.', 'El mago recibe la reserva (en el piloto: un formulario o WhatsApp del equipo).'],
    ['Ve "¡Listo, te esperamos pronto!" con un folio AG-XXXXXX.', 'El mago aplica el protocolo y registra la cita en la Agenda del panel.'],
    ['Lee que se le envió confirmación por WhatsApp y correo.', 'El mago envía ese WhatsApp a mano.'],
    ['Llega a su cita.', 'El negocio la ve en su agenda, la completa y la cobra en Caja.'],
  ], [4680, 4680]),
  h2('2.2 Protocolo del mago'),
  num('Leer la reserva: folio, servicio, especialista, fecha, hora, nombre y teléfono.'),
  num('Traducir el servicio al catálogo real: "Corte de Cabello & Styling Pro" → Corte clásico; "Barba de Precisión" → Arreglo de barba; "Combo Completo" → Corte + barba. Si no hay equivalente, no registrar y llamar al cliente.'),
  num('Asignar profesional: si el especialista elegido no existe en el negocio, asignar al barbero disponible y avisar.'),
  num('Revisar empalmes en la agenda: si el horario está ocupado, mover al siguiente hueco libre y avisar.'),
  num('Registrar la cita en Agenda con la nota "Reserva web <folio> · <nombre> · <teléfono>" y, si el cliente ya existe, seleccionarlo.'),
  num('Enviar el WhatsApp de confirmación al cliente y anotar la hora.'),
  h2('2.3 Ensayo con datos de práctica'),
  p(`Se hicieron 5 reservas para mañana (18 nov 2026) desde la página pública en un teléfono simulado, con casos difíciles a propósito. El mago las registró en la agenda real de la barbería siguiendo el protocolo.`),
  tabla(['#', 'Cliente', 'Pidió', 'Folio', 'Qué hizo el mago', 'Hora final', 'Seg.'],
    woz.map((r) => [r.n, r.cliente, `${r.servicio} · ${r.especialista} · ${r.hora}`, r.folio, r.decision, r.hora_final, r.segundos == null ? '—' : r.segundos]),
    [400, 1300, 2500, 1100, 2660, 800, 600], { size: 18 }),
  espacio(),
  p(`Tiempo de registro en la agenda: entre ${Math.min(...tiempos)} y ${Math.max(...tiempos)} segundos por reserva. Ese tiempo es solo la operación en el panel, hecha por un script; con una persona real hay que sumar lo que tarda en enterarse y en escribir, y eso se mide en el piloto.`),
  h2('2.4 Capturas del Mago de Oz'),
  ...figura('woz_01_cliente_formulario_col.png', 'El cliente llena la reserva en la página pública (vista de teléfono, de arriba abajo en 3 columnas): servicio, especialista, fecha y hora, y sus datos.'),
  ...figura('woz_02_cliente_confirmacion.png', 'El cliente recibe un folio y el mensaje de que se le envió WhatsApp y correo.', 300, 700),
  ...figura('woz_10_agenda_antes.png', 'Agenda de la barbería antes de las reservas (solo citas del día).'),
  ...figura('woz_11_mago_registra.png', 'El mago registra la reserva 1 en la Agenda real con la nota del folio.'),
  ...figura('woz_12_agenda_despues.png', 'Agenda después: las 4 reservas registradas para el 18 de noviembre.', 620, 900),
  h2('2.5 Aprendizajes del ensayo'),
  bullet([b('La página pública promete más de lo que hace: '), 'dice que envió WhatsApp y correo. Mientras no exista M5, el mago debe enviar ese mensaje siempre, o hay que cambiar el texto.']),
  bullet([b('El catálogo de la página no es el del negocio: '), '1 de 5 reservas ("Tratamiento capilar") no tenía equivalente. La página debe leer los servicios reales del negocio.']),
  bullet([b('Los especialistas son de ejemplo: '), '"Valeria Ramos" no existe en la barbería. La página debe mostrar el personal real.']),
  bullet([b('Los empalmes se detectan: '), 'la reserva 5 pidió la misma hora que la 1. El mago la movió, y el sistema también lo impide: registrar dos citas del mismo profesional a la misma hora devuelve 409.']),
  h2('2.6 Requisito para correrlo con clientes reales'),
  p('La página pública no envía la reserva a nadie. Para el piloto se necesita un canal hacia el mago: lo más simple es que al confirmar abra un WhatsApp al número del equipo con el resumen de la reserva, o un formulario. No requiere programar el backend de M5.'),
  h2('2.7 Qué se medirá en el piloto'),
  tabla(['Métrica', 'Cómo se obtiene', 'Meta'], [
    ['Reservas recibidas por semana', 'Mensajes del canal + notas "Reserva web" en appointments', 'Al menos 5 por negocio'],
    ['% registradas sin llamar al cliente', 'Registradas ÷ recibidas', '≥ 80%'],
    ['Tiempo hasta la confirmación', 'Hora del mensaje → hora del WhatsApp del mago', '≤ 15 minutos en horario'],
    ['Asistencia', 'appointments.status completed vs no_show', '≥ 80% asisten'],
    ['Cobro de la cita', 'appointments.sale_id ligado a una venta', 'La mayoría se cobra en Caja'],
  ], [3000, 4160, 2200]),

  h1('3. Datos de práctica'),
  p('Todos los datos son ficticios (correos @ejemplo.com, teléfonos 55-0000-00XX) y viven solo en la base local de desarrollo.'),
  tabla(['Elemento', 'Datos cargados'], [
    ['Negocio', 'Barbería El Ensayo, dado de alta desde el cotizador: plan Estándar mensual, 3 usuarios, 1 sucursal, servicios Caja, Agenda, Clientes, Inventario y Reportes.'],
    ['Personal', 'Rosa Ensayo (dueña), Luis Cajero (cajero), Carlos Barbero (técnico).'],
    ['Catálogo', 'Corte clásico $180, Arreglo de barba $120, Corte + barba $260, Tinte $350, Cera para peinar $150 (20 pzas.), Shampoo anticaspa $190 (3 pzas.).'],
    ['Clientes', 'Ana Prueba, Bruno Ficticio, Carla Ejemplo, Diego Muestra, Elena Ensayo.'],
    ['Inventario', 'Proveedor "Distribuidora Ficticia S.A.", una orden de compra de 12 shampoos y un ajuste por conteo de -2 ceras.'],
    ['Agenda', '6 citas del día (2 completadas, 1 confirmada, 1 cancelada, 1 no asistió, 1 programada) y 4 reservas del Mago de Oz.'],
    ['Caja', 'Turno con fondo de $500, 6 ventas en línea (efectivo, tarjeta, transferencia, con descuento), 2 anuladas, cierre con arqueo.'],
    ['Teléfono', '1 teléfono activado con el código del plan, PIN para la dueña y el cajero, 2 ventas hechas sin internet y sincronizadas.'],
  ], [1900, 7460]),

  h1('4. Pruebas de todo el sistema'),
  h2('4.1 Método'),
  p('Un script recorrió el sistema como lo haría el negocio, llamando a la API real (Go + PostgreSQL + Redis) en el entorno local. Cada caso compara lo esperado con lo obtenido. Las pantallas se capturaron con Chrome sin interfaz sobre el panel web real.'),
  tabla(['Módulo', 'Casos', 'Pasaron', 'Fallaron'], modulos, [3960, 1800, 1800, 1800]),
  espacio(),
  h2('4.2 Casos de prueba'),
  tabla(['ID', 'Módulo', 'Caso', 'Esperado', 'Obtenido', 'Resultado'],
    res.map((r) => [r.id, r.modulo, r.caso, r.esperado, r.obtenido.length > 90 ? r.obtenido.slice(0, 90) + '…' : r.obtenido, r.ok ? 'Pasó' : 'Falló']),
    [560, 1100, 2300, 1900, 2600, 900], { size: 16, fill: (r) => (r[5] === 'Falló' ? 'FDE2E2' : undefined) }),
  espacio(),
  p('Los casos de seguridad incluyen: accesos que solo se muestran una vez, contraseña incorrecta, permisos del cajero, código de activación inventado, venta sin red alterada (se rechaza por el hash) y aislamiento entre negocios (el negocio demo no ve ningún dato de la barbería).'),
  h2('4.3 Capturas del sistema'),
  ...figura('sis_01_hoy.png', 'Panel "Hoy" de la barbería: turno, cobrado del día, siguiente cita y últimos tickets.'),
  ...figura('sis_02_cobrar.png', 'Caja: ticket con Corte + barba y una cera; el servidor recalcula precio e IVA.'),
  ...figura('sis_04_clientes.png', 'Clientes de práctica.'),
  ...figura('sis_05_inventario.png', 'Inventario: el shampoo en rojo (bajo el mínimo) y la orden de compra que no se pudo recibir (H1).'),
  ...figura('sis_06_reportes.png', 'Reportes: ventas del día, anuladas, la venta de 22 ceras (H3) y los tickets desde el #42 (H6).', 620, 900),
  ...figura('sis_07_ajustes.png', 'Ajustes: personal y teléfono activado.', 620, 900),
  ...figura('sis_08_plataforma.png', 'Panel de la plataforma: el superadmin ve la barbería con su plan.'),
  ...figura('sis_09_plataforma_detalle.png', 'Detalle del negocio en la plataforma: plan, usuarios y compra.', 620, 900),
  h2('4.4 Capturas de los datos en la base'),
  ...figura('bd_01_ventas.png', 'Ventas: 6 en línea y 2 "offline" sincronizadas desde el teléfono; 2 anuladas.'),
  ...figura('bd_02_citas.png', 'Citas del día y reservas del Mago de Oz.'),
  ...figura('bd_03_inventario.png', 'Existencias: la cera tiene 1 movimiento (el ajuste); las ventas no dejan movimiento (H8).'),
  ...figura('bd_04_sincronizacion.png', 'Eventos del teléfono: las 2 ventas sin red aplicadas; la alterada no se guardó.'),
  ...figura('bd_05_auditoria.png', 'Bitácora de auditoría del negocio.'),
  ...figura('bd_06_compra_y_dispositivo.png', 'Pedido del plan dado de alta y teléfono activo.'),
  h2('4.5 App móvil'),
  p(['Pruebas automáticas de la app Flutter (', b('flutter test'), '): ', FLUTTER, '. La app no se probó en un teléfono físico; el teléfono de este ensayo se simuló llamando a los mismos endpoints que usa la app (activación, descarga y sincronización).']),

  h1('5. Hallazgos'),
  p('Errores reales encontrados con los datos de práctica, ordenados por gravedad. Ninguno se corrigió en este ensayo: quedan como tareas en PROCESO_DE_RECONSTRUCCION.md.'),
  tabla(['#', 'Gravedad', 'Qué pasa', 'Causa', 'Corrección propuesta', 'Caso'],
    hallazgos, [480, 900, 2300, 2500, 2400, 780], { size: 16 }),

  h1('6. Conclusiones'),
  bullet([b('El flujo principal del PMV funciona de punta a punta: '), 'alta por cotizador, caja, agenda, teléfono con ventas sin red, reportes y panel de la plataforma.']),
  bullet([b('La seguridad resistió todos los casos probados: '), 'permisos por rol, aislamiento entre negocios, códigos inválidos, datos alterados y límites de intentos (el ensayo incluso los disparó).']),
  bullet([b('Inventario es el módulo más débil: '), '4 de los 8 hallazgos son suyos (H1, H2, H3, H8). Conviene corregirlos antes del piloto si se va a vender producto.']),
  bullet([b('El Mago de Oz es viable para el piloto '), 'con un solo cambio: que la página pública envíe la reserva al equipo, y que muestre los servicios y el personal reales.']),
  p([b('Siguientes pasos: '), 'corregir H1 y H2, conectar el canal de reservas al mago, y correr el Mago de Oz con los 2 negocios piloto durante las 2 semanas del plan del PMV.']),
];

const doc = new Document({
  creator: 'Equipo OmniServ',
  title: 'OmniServ — Prueba de Mago de Oz y pruebas del sistema',
  styles: {
    default: { document: { run: { font: FONT, size: 24 } } },
    paragraphStyles: [
      { id: 'Heading1', name: 'Heading 1', basedOn: 'Normal', next: 'Normal', quickFormat: true, run: { font: FONT, size: 32, bold: true }, paragraph: { spacing: { before: 360, after: 160 }, keepNext: true, outlineLevel: 0 } },
      { id: 'Heading2', name: 'Heading 2', basedOn: 'Normal', next: 'Normal', quickFormat: true, run: { font: FONT, size: 26, bold: true }, paragraph: { spacing: { before: 240, after: 120 }, keepNext: true, outlineLevel: 1 } },
    ],
  },
  numbering: { config: [
    { reference: 'vinetas', levels: [{ level: 0, format: LevelFormat.BULLET, text: '•', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 720, hanging: 360 } } } }] },
    { reference: 'pasos', levels: [{ level: 0, format: LevelFormat.DECIMAL, text: '%1.', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 720, hanging: 360 } } } }] },
  ] },
  features: { updateFields: true },
  sections: [{
    properties: { page: { size: { width: 12240, height: 15840 }, margin: { top: 1440, right: 1440, bottom: 1440, left: 1440 } } },
    footers: { default: new Footer({ children: [new Paragraph({ alignment: AlignmentType.CENTER, children: [new TextRun({ children: ['Página ', PageNumber.CURRENT], size: 18 })] })] }) },
    children,
  }],
});
Packer.toBuffer(doc).then((buf) => { fs.writeFileSync(OUT, buf); console.log('escrito', OUT, buf.length); });
