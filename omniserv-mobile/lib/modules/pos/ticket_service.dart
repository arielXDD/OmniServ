import 'dart:convert';
import 'dart:typed_data';
import 'package:omniserv_mobile/shared/utils/format.dart';

class TicketData {
  final String businessName;
  final String? fiscalId;
  final String ticketNumber;
  final DateTime date;
  final String cashierName;
  final String? customerName;
  final List<TicketItem> items;
  final double subtotal;
  final double discountTotal;
  final double taxTotal;
  final double total;
  final String payMethod;
  final String? notes;

  TicketData({
    this.businessName = 'OmniServ POS',
    this.fiscalId,
    required this.ticketNumber,
    required this.date,
    required this.cashierName,
    this.customerName,
    required this.items,
    required this.subtotal,
    this.discountTotal = 0.0,
    this.taxTotal = 0.0,
    required this.total,
    required this.payMethod,
    this.notes,
  });
}

class TicketItem {
  final String name;
  final int quantity;
  final double unitPrice;
  final double discountPct;
  final double lineTotal;

  TicketItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.discountPct = 0.0,
    required this.lineTotal,
  });
}

class TicketService {
  /// Genera un ticket en formato texto plano monoespaciado (32 columnas, estándar térmico 58mm).
  static String generatePlainText(TicketData data) {
    final sb = StringBuffer();
    const width = 32;

    String center(String text) {
      if (text.length >= width) return text.substring(0, width);
      final pad = (width - text.length) ~/ 2;
      return ' ' * pad + text;
    }

    String divider([String char = '-']) => char * width;

    String row(String left, String right) {
      final totalLen = left.length + right.length;
      if (totalLen >= width) {
        final maxLeft = width - right.length - 1;
        if (maxLeft > 0) {
          left = left.substring(0, maxLeft);
        }
      }
      final spaces = width - left.length - right.length;
      return left + (' ' * (spaces > 0 ? spaces : 1)) + right;
    }

    // Encabezado
    sb.writeln(center(data.businessName.toUpperCase()));
    if (data.fiscalId != null && data.fiscalId!.isNotEmpty) {
      sb.writeln(center('RFC: ${data.fiscalId}'));
    }
    sb.writeln(divider('='));

    // Metadatos
    sb.writeln(row('TICKET #', data.ticketNumber));
    sb.writeln(row('FECHA:', dateYmd(data.date)));
    sb.writeln(row('HORA:', timeHm(data.date.toIso8601String())));
    sb.writeln(row('LE ATENDIO:', data.cashierName));
    if (data.customerName != null && data.customerName!.isNotEmpty) {
      sb.writeln(row('CLIENTE:', data.customerName!));
    }
    sb.writeln(divider());

    // Detalle de productos
    sb.writeln(row('CANT DESCRIPCION', 'TOTAL'));
    sb.writeln(divider());
    for (final item in data.items) {
      final desc = '${item.quantity}x ${item.name}';
      sb.writeln(row(desc, money(item.lineTotal)));
      if (item.discountPct > 0) {
        sb.writeln(row('  (Desc ${item.discountPct.toStringAsFixed(0)}%)', '-${money(item.unitPrice * item.quantity * item.discountPct / 100)}'));
      }
    }
    sb.writeln(divider());

    // Totales
    sb.writeln(row('SUBTOTAL:', money(data.subtotal)));
    if (data.discountTotal > 0) {
      sb.writeln(row('DESCUENTOS:', '-${money(data.discountTotal)}'));
    }
    if (data.taxTotal > 0) {
      sb.writeln(row('IVA INCLUIDO:', money(data.taxTotal)));
    }
    sb.writeln(divider('='));
    sb.writeln(row('TOTAL A PAGAR:', money(data.total)));
    sb.writeln(divider('='));

    // Forma de pago
    sb.writeln(row('FORMA DE PAGO:', payLabel(data.payMethod).toUpperCase()));
    sb.writeln();

    // Pie
    sb.writeln(center('¡Gracias por su preferencia!'));
    sb.writeln(center('Conserve su comprobante'));
    sb.writeln(divider());
    sb.writeln(center('OmniServ Cloud POS'));

    return sb.toString();
  }

  /// Genera comandos binarios ESC/POS estándar para impresoras térmicas Bluetooth / USB.
  static Uint8List generateEscPosBytes(TicketData data) {
    final bytes = <int>[];

    // Inicializar impresora: ESC @
    bytes.addAll([0x1B, 0x40]);

    // Alineación central: ESC a 1
    bytes.addAll([0x1B, 0x61, 0x01]);

    // Negrita + Doble altura: ESC ! 0x20
    bytes.addAll([0x1B, 0x21, 0x20]);
    bytes.addAll(utf8.encode('${data.businessName}\n'));

    // Normal: ESC ! 0x00
    bytes.addAll([0x1B, 0x21, 0x00]);
    if (data.fiscalId != null && data.fiscalId!.isNotEmpty) {
      bytes.addAll(utf8.encode('RFC: ${data.fiscalId}\n'));
    }
    bytes.addAll(utf8.encode('================================\n'));

    // Alineación izquierda: ESC a 0
    bytes.addAll([0x1B, 0x61, 0x00]);
    bytes.addAll(utf8.encode('Ticket: #${data.ticketNumber}\n'));
    bytes.addAll(utf8.encode('Fecha:  ${dateYmd(data.date)} ${timeHm(data.date.toIso8601String())}\n'));
    bytes.addAll(utf8.encode('Cajero: ${data.cashierName}\n'));
    if (data.customerName != null && data.customerName!.isNotEmpty) {
      bytes.addAll(utf8.encode('Cliente:${data.customerName}\n'));
    }
    bytes.addAll(utf8.encode('--------------------------------\n'));

    for (final item in data.items) {
      final line = '${item.quantity}x ${item.name}';
      final price = money(item.lineTotal);
      final spaces = 32 - line.length - price.length;
      final formatted = line + (' ' * (spaces > 0 ? spaces : 1)) + price;
      bytes.addAll(utf8.encode('$formatted\n'));
    }

    bytes.addAll(utf8.encode('--------------------------------\n'));
    // Negrita para total
    bytes.addAll([0x1B, 0x45, 0x01]);
    final totalLine = 'TOTAL: ${money(data.total)}';
    bytes.addAll(utf8.encode('$totalLine\n'));
    bytes.addAll([0x1B, 0x45, 0x00]);
    bytes.addAll(utf8.encode('Pago: ${payLabel(data.payMethod)}\n'));
    bytes.addAll(utf8.encode('================================\n'));

    // Alineación central para despedida
    bytes.addAll([0x1B, 0x61, 0x01]);
    bytes.addAll(utf8.encode('¡Gracias por su compra!\n\n\n\n'));

    // Corte de papel: GS V 66 0
    bytes.addAll([0x1D, 0x56, 0x42, 0x00]);

    return Uint8List.fromList(bytes);
  }
}
