import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/data/services/price_simulator.dart';

void main() {
  test('moves in small 5 paise steps, both up and down', () {
    final simulator = PriceSimulator(random: Random(7));
    const close = 100000;
    var price = close;
    var ups = 0;
    var downs = 0;

    for (var i = 0; i < 5000; i++) {
      final next = simulator.nextPriceInPaise(
        currentInPaise: price,
        previousCloseInPaise: close,
      );
      expect(next % 5, 0);
      // 0.05% of the highest possible price (110000).
      expect((next - price).abs(), lessThanOrEqualTo(55));
      expect(next, inInclusiveRange(90000, 110000));
      if (next > price) ups++;
      if (next < price) downs++;
      price = next;
    }

    expect(ups, greaterThan(0));
    expect(downs, greaterThan(0));
  });

  test('band limits are rounded inwards to a whole price step', () {
    expect(PriceSimulator.lowerLimitInPaise(94685), 85220);
    expect(PriceSimulator.upperLimitInPaise(94685), 104150);
  });
}
