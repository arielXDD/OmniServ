import 'package:flutter_test/flutter_test.dart';
import 'package:omniserv_mobile/modules/activation/activation_code.dart';

void main() {
  group('normalizeActivationCode', () {
    test('acepta el formato que escribe una persona', () {
      for (final input in [
        'OMNI-7KQ4-XM2P-9RTA',
        'omni 7kq4 xm2p 9rta',
        ' 7KQ4-XM2P-9RTA ',
        'OMNI_7KQ4_XM2P_9RTA',
      ]) {
        expect(normalizeActivationCode(input), '7KQ4XM2P9RTA', reason: input);
      }
    });

    test('rechaza claves viejas y símbolos ambiguos', () {
      for (final input in ['', 'OMNI-INV-2026', 'OMNI-7KQ4-XM2P-9RT0', 'OMNI-7KQ4-XM2P-9RTI', 'OMNI-7KQ4-XM2P-9RTAA']) {
        expect(normalizeActivationCode(input), isNull, reason: input);
      }
    });
  });

  test('formatWhileTyping agrega prefijo y guiones y descarta símbolos inválidos', () {
    expect(formatWhileTyping('omni7kq4xm2p9rta'), 'OMNI-7KQ4-XM2P-9RTA');
    expect(formatWhileTyping('7kq'), 'OMNI-7KQ');
    expect(formatWhileTyping('7KQ4-XM2P-9RTA-EXTRA'), 'OMNI-7KQ4-XM2P-9RTA');
    expect(formatWhileTyping('0O1I'), '');
    expect(formatWhileTyping(''), '');
    // Escribir el código completo, letra por letra, no duplica el prefijo.
    var campo = '';
    for (final ch in 'OMNI-27WC-PYWJ-GZQG'.split('')) {
      campo = formatWhileTyping(campo + ch);
    }
    expect(campo, 'OMNI-27WC-PYWJ-GZQG');
    expect(formatWhileTyping('OMNI-OMNI-27WC-PYWJ-GZQG'), 'OMNI-27WC-PYWJ-GZQG');
    expect(formatWhileTyping('OM'), 'OM');
    expect(formatWhileTyping('MN27'), 'OMNI-MN27');
  });

  test('codeFromScan entiende el código solo o un enlace', () {
    expect(codeFromScan('OMNI-7KQ4-XM2P-9RTA'), 'OMNI-7KQ4-XM2P-9RTA');
    expect(codeFromScan('omniserv://activar?code=OMNI-7KQ4-XM2P-9RTA'), 'OMNI-7KQ4-XM2P-9RTA');
    expect(codeFromScan('https://app.omniserv.mx/activar?code=omni7kq4xm2p9rta'), 'OMNI-7KQ4-XM2P-9RTA');
    expect(codeFromScan('https://ejemplo.com/otra-cosa'), isNull);
    expect(codeFromScan('OMNI-INV-2026'), isNull);
  });
}
