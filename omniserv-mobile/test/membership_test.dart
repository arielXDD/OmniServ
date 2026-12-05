import 'package:flutter_test/flutter_test.dart';
import 'package:omniserv_mobile/core/membership.dart';
import 'package:omniserv_mobile/core/plantilla.dart';

void main() {
  group('Membership (D.15)', () {
    test('lee la respuesta de GET /tenant/membership', () {
      final m = Membership.fromJson({
        'modules': ['pos', 'crm'],
        'features': [
          {'id': 'pos', 'name': 'Cobrar y caja', 'description': 'x', 'monthly_cents': 34900, 'active': true},
          {'id': 'agenda', 'name': 'Agenda y citas', 'description': 'y', 'monthly_cents': 14900, 'active': false, 'request_id': 'r1'},
          {'id': 'crm', 'name': 'Clientes', 'description': 'z', 'monthly_cents': 14900, 'active': true},
          {'id': 'inventory', 'name': 'Inventario', 'description': 'w', 'monthly_cents': 29900, 'active': false},
        ],
        'active_monthly_cents': 49800,
        'tax_rate': 0.16,
        'can_manage': true,
        'dev_payment': true,
      });
      expect(m.has('pos'), isTrue);
      expect(m.has('agenda'), isFalse);
      expect(m.active.map((f) => f.id), ['pos', 'crm']);
      expect(m.available.map((f) => f.id), ['agenda', 'inventory']);
      expect(m.available.first.pending, isTrue);
      expect(m.available.last.pending, isFalse);
      expect(m.canManage, isTrue);
      expect(m.devPayment, isTrue);
      expect(m.activeMonthlyCents, 49800);
    });

    test('sin conexión usa las funciones de la plantilla y no deja comprar', () {
      final m = Membership.fallback(['agenda', 'pos']);
      expect(m.modules, ['pos', 'agenda']);
      expect(m.activeMonthlyCents, 34900 + 14900);
      expect(m.canManage, isFalse);
      expect(m.available.map((f) => f.id), ['crm', 'inventory']);
    });

    test('precios del catálogo iguales a los de la API y el cotizador', () {
      final precios = {for (final f in featureCatalog) f.id: f.monthlyCents};
      expect(precios, {'pos': 34900, 'agenda': 14900, 'crm': 14900, 'inventory': 29900});
    });

    test('formato de precio', () {
      expect(centsLabel(14900), r'$149.00');
      expect(centsLabel(123456789), r'$1,234,567.89');
      expect(centsLabel(5), r'$0.05');
    });
  });

  group('Plantillas (D.14)', () {
    test('cada plantilla trae funciones válidas', () {
      final validas = featureCatalog.map((f) => f.id).toSet();
      for (final p in plantillas.values) {
        expect(p.baseModules, isNotEmpty, reason: p.id);
        expect(validas.containsAll(p.baseModules), isTrue, reason: p.id);
      }
    });

    test('sin --dart-define se compila la general', () {
      expect(plantillaActual.id, 'general');
      expect(plantillaActual.appName, 'OmniServ');
    });
  });
}
