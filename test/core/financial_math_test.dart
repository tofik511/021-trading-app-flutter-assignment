import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/utils/financial_math.dart';
import 'package:trading_app_021/core/utils/money.dart';

void main() {
  group('Money', () {
    test('does exact integer arithmetic', () {
      const price = Money.fromPaise(125075);

      expect(price * 3, const Money.fromPaise(375225));
      expect(price + price, const Money.fromPaise(250150));
      expect(Money.zero - price, -price);
      expect(price > Money.zero, isTrue);
    });
  });

  group('divideRounded', () {
    test('rounds to nearest, halves away from zero', () {
      expect(divideRounded(7, 3), 2);
      expect(divideRounded(8, 3), 3);
      expect(divideRounded(5, 2), 3);
      expect(divideRounded(-5, 2), -3);
      expect(divideRounded(-7, 3), -2);
      expect(divideRounded(0, 5), 0);
    });

    test('rejects a non-positive denominator', () {
      expect(() => divideRounded(1, 0), throwsArgumentError);
      expect(() => divideRounded(1, -2), throwsArgumentError);
    });
  });

  group('changeInBasisPoints', () {
    test('calculates gains and losses', () {
      const base = Money.fromPaise(100000);

      expect(
        changeInBasisPoints(change: const Money.fromPaise(1250), base: base),
        125,
      );
      expect(
        changeInBasisPoints(change: const Money.fromPaise(-1250), base: base),
        -125,
      );
    });

    test('is zero when there is no base', () {
      expect(
        changeInBasisPoints(
          change: const Money.fromPaise(100),
          base: Money.zero,
        ),
        0,
      );
    });
  });
}
