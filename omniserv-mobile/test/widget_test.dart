import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:omniserv_mobile/shared/appearance.dart';
import 'package:omniserv_mobile/main.dart';
import 'package:omniserv_mobile/modules/owner/app_state.dart';

void main() {
  // El manual de usuario ya visto: estas pruebas van directo a la activación.
  setUp(() => SharedPreferences.setMockInitialValues({'manual_seen_v1': true}));

  testWidgets('la primera vez se abre el manual y al terminarlo sigue la activación', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => AppState()), ChangeNotifierProvider(create: (_) => Appearance())],
        child: const OmniServApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bienvenido a OmniServ'), findsOneWidget);
    await tester.tap(find.text('Saltar'));
    await tester.pumpAndSettle();
    expect(find.text('Activa este teléfono'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getBool('manual_seen_v1'), isTrue);
  });

  testWidgets('la app vacía abre en la pantalla de activación', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => AppState()), ChangeNotifierProvider(create: (_) => Appearance())],
        child: const OmniServApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Activa este teléfono'), findsOneWidget);
    expect(find.byKey(const Key('code_field')), findsOneWidget);
    expect(find.text('Soy dueño: entrar con correo'), findsOneWidget);
  });

  testWidgets('el código se formatea al escribir y se valida antes de enviarlo', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => AppState()), ChangeNotifierProvider(create: (_) => Appearance())],
        child: const OmniServApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('code_field')), 'omni7kq4xm2p');
    await tester.pump();
    expect(find.text('OMNI-7KQ4-XM2P'), findsOneWidget);

    // Incompleto: se rechaza sin llamar al servidor.
    await tester.tap(find.byKey(const Key('activate_button')));
    await tester.pump();
    expect(find.byKey(const Key('activation_error')), findsOneWidget);
    expect(find.textContaining('OMNI-XXXX-XXXX-XXXX'), findsWidgets);
  });
}
