import 'package:flutter_test/flutter_test.dart';
import 'package:omniserv_mobile/main.dart';

void main() {
  testWidgets('login shell', (tester) async {
    await tester.pumpWidget(const OmniServApp());
    expect(find.text('OmniServ'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}
