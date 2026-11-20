import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:omniserv_mobile/shared/appearance.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('letra grande y vibración se guardan y se vuelven a cargar', () async {
    SharedPreferences.setMockInitialValues({});
    final a = Appearance();
    await a.load();
    expect(a.bigText, isFalse);
    expect(a.haptics, isTrue);
    await a.setBigText(true);
    await a.setHaptics(false);
    final b = Appearance();
    await b.load();
    expect(b.bigText, isTrue);
    expect(b.haptics, isFalse);
  });

  test('la letra grande se suma a la escala del sistema', () {
    final a = Appearance()..bigText = true;
    expect(a.scaler(const TextScaler.linear(1.2)).scale(10), closeTo(10 * 1.2 * Appearance.bigTextFactor, 0.001));
    a.bigText = false;
    expect(a.scaler(const TextScaler.linear(1.2)).scale(10), closeTo(12, 0.001));
  });
}
