import 'package:intl/intl.dart';

final _mxn = NumberFormat.currency(locale: 'es_MX', symbol: '\$');
final _hm = DateFormat('HH:mm');
final _dateShort = DateFormat('dd MMM', 'es_MX');

String money(double v) => _mxn.format(v);

String dateYmd(DateTime dt) {
  return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}

String timeHm(String iso) {
  try {
    return _hm.format(DateTime.parse(iso).toLocal());
  } catch (_) {
    return iso;
  }
}

String dateShort(String iso) {
  try {
    return _dateShort.format(DateTime.parse(iso).toLocal());
  } catch (_) {
    return iso;
  }
}

String payLabel(String method) {
  switch (method) {
    case 'cash': return 'Efectivo';
    case 'card': return 'Tarjeta';
    case 'transfer': return 'Transfer';
    default: return method;
  }
}

String apptStatusLabel(String status) {
  switch (status) {
    // La API guarda las citas nuevas como 'scheduled'; 'pending' queda por compatibilidad.
    case 'scheduled':
    case 'pending': return 'Pendiente';
    case 'confirmed': return 'Confirmada';
    case 'in_progress': return 'En atención';
    case 'completed': return 'Completada';
    case 'cancelled': return 'Cancelada';
    case 'no_show': return 'No vino';
    default: return status;
  }
}

String generateUuid() {
  final now = DateTime.now().microsecondsSinceEpoch;
  final r = (now * 6364136223846793005) & 0x7FFFFFFFFFFFFFFF;
  final hex = r.toRadixString(16).padLeft(16, '0') + (now).toRadixString(16).padLeft(16, '0');
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-4${hex.substring(13, 16)}-a${hex.substring(17, 20)}-${hex.substring(20, 32)}';
}

