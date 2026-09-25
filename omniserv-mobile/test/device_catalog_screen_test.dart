import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omniserv_mobile/core/db/local_db.dart';
import 'package:omniserv_mobile/modules/inventory/device_catalog_screen.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late LocalDb db;
  setUp(() async {
    db = LocalDb(NativeDatabase.memory());
    await db.upsertCatalog([
      CatalogItemsCompanion.insert(id: 'a', name: 'Shampoo', basePrice: const Value(120), stock: const Value(2), minStock: const Value(5), barcode: const Value('750100')),
      CatalogItemsCompanion.insert(id: 'b', name: 'Tinte', basePrice: const Value(300.5), stock: const Value(40), minStock: const Value(5)),
    ]);
  });
  tearDown(() => db.close());

  testWidgets('inventario: existencias, aviso de stock bajo y filtro', (tester) async {
    await tester.pumpWidget(MaterialApp(home: DeviceCatalogScreen(db: db, mode: CatalogMode.inventory)));
    await settle(tester);
    expect(find.byKey(const Key('item_a')), findsOneWidget);
    expect(find.byKey(const Key('item_b')), findsOneWidget);
    expect(find.text('Stock bajo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('only_low')));
    await tester.pump();
    expect(find.byKey(const Key('item_b')), findsNothing);
    expect(find.byKey(const Key('item_a')), findsOneWidget);
  });

  testWidgets('punto de venta: precios y búsqueda por código de barras', (tester) async {
    await tester.pumpWidget(MaterialApp(home: DeviceCatalogScreen(db: db, mode: CatalogMode.pos)));
    await settle(tester);
    expect(find.text('\$300.50'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('catalog_search')), '750100');
    await settle(tester);
    expect(find.byKey(const Key('item_a')), findsOneWidget);
    expect(find.byKey(const Key('item_b')), findsNothing);
  });
}
