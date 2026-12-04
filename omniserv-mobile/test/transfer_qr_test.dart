import 'package:flutter_test/flutter_test.dart';
import 'package:omniserv_mobile/modules/payments/transfer_qr.dart';

void main() {
  test('el QR lleva la CLABE y el titular solo si existe', () {
    expect(const PaymentInfo('002180000000000001', 'Ana López').qrText, 'CLABE: 002180000000000001\nTitular: Ana López');
    expect(const PaymentInfo('002180000000000001', '  ').qrText, 'CLABE: 002180000000000001');
  });

  test('se lee y escribe en el formato de la API', () {
    final a = PaymentInfo.fromJson({'clabe': '123456789012345678', 'name': 'Caja 2'});
    expect(a.toJson(), {'clabe': '123456789012345678', 'name': 'Caja 2'});
  });
}
