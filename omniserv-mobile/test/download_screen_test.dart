import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omniserv_mobile/modules/device/device_home_screen.dart';
import 'package:omniserv_mobile/modules/activation/download_screen.dart';
import 'package:omniserv_mobile/core/license/license.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';

Widget _wrap(Widget child) => ChangeNotifierProvider(
      create: (_) => AppState(),
      child: MaterialApp(home: child),
    );

void main() {
  testWidgets('descarga: un paso falla, se reintenta desde ahí y termina', (tester) async {
    var catalogCalls = 0;
    var configCalls = 0;
    var finished = false;
    final steps = [
      DownloadStep('config', 'Configuración', () async {
        configCalls++;
        return true;
      }),
      DownloadStep('agenda', 'Horarios', () async => false), // no incluido en la licencia
      DownloadStep('catalog', 'Catálogo', () async {
        catalogCalls++;
        if (catalogCalls == 1) throw Exception('sin red');
        return true;
      }),
    ];
    await tester.pumpWidget(_wrap(DownloadScreen(stepsOverride: steps, onFinished: () => finished = true)));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('retry_button')), findsOneWidget);
    expect(find.text('No incluido en tu licencia'), findsOneWidget);
    expect(finished, isFalse);

    await tester.tap(find.byKey(const Key('retry_button')));
    await tester.pumpAndSettle();
    expect(finished, isTrue);
    expect(configCalls, 1, reason: 'el reintento no repite los pasos ya completados');
    expect(catalogCalls, 2);
  });

  testWidgets('inicio con licencia válida muestra solo sus módulos', (tester) async {
    await tester.pumpWidget(_wrap(const DeviceHomeScreen(
      license: VerifiedLicense(status: LicenseStatus.active, modules: ['inventory'], tenantName: 'Demo'),
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('module_inventory')), findsOneWidget);
    expect(find.byKey(const Key('module_pos')), findsNothing);
    expect(find.byKey(const Key('license_invalid')), findsNothing);
  });

  testWidgets('licencia vencida: aviso de solo lectura', (tester) async {
    await tester.pumpWidget(_wrap(const DeviceHomeScreen(
      license: VerifiedLicense(status: LicenseStatus.readOnly, modules: ['pos'], reason: 'sin sincronizar'),
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('license_readonly')), findsOneWidget);
    expect(find.text('Solo lectura hasta sincronizar'), findsOneWidget);
  });

  testWidgets('licencia inválida: ningún módulo', (tester) async {
    await tester.pumpWidget(_wrap(DeviceHomeScreen(
      license: VerifiedLicense.invalid('La firma de la licencia no es válida.'),
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('license_invalid')), findsOneWidget);
    expect(find.byKey(const Key('module_pos')), findsNothing);
    expect(find.text('No hay módulos habilitados en la licencia de este teléfono.'), findsOneWidget);
  });
}
