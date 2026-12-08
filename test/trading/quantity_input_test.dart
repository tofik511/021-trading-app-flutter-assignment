import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/features/orders/providers/quantity_input.dart';

void main() {
  test('accepts positive whole numbers', () {
    expect(QuantityInput.parse('1').quantity, 1);
    expect(QuantityInput.parse(' 250 ').quantity, 250);
    expect(QuantityInput.parse('250').error, isNull);
  });

  test('rejects everything else with a reason', () {
    const invalid = [
      '', '0', '000', '-5', '1.5', '2.0', '1,000', '1e3', '0x10', 'abc', //
      '1000001', '99999999999999999999',
    ];
    for (final text in invalid) {
      final input = QuantityInput.parse(text);
      expect(input.quantity, isNull, reason: text);
      expect(input.error, isNotNull, reason: text);
    }
  });
}
