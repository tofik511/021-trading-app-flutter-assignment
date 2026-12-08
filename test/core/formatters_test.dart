import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/utils/formatters.dart';
import 'package:trading_app_021/core/utils/money.dart';

void main() {
  String inr(int paise, {bool showPlus = false}) =>
      formatInr(Money.fromPaise(paise), showPlus: showPlus);

  test('formatInr uses Indian digit grouping', () {
    expect(inr(0), '₹0.00');
    expect(inr(5), '₹0.05');
    expect(inr(99900), '₹999.00');
    expect(inr(125075), '₹1,250.75');
    expect(inr(10000000), '₹1,00,000.00');
    expect(inr(123456705), '₹12,34,567.05');
    expect(inr(1000000000), '₹1,00,00,000.00');
  });

  test('formatInr signs gains and losses', () {
    expect(inr(-5), '-₹0.05');
    expect(inr(125075, showPlus: true), '+₹1,250.75');
    expect(inr(0, showPlus: true), '₹0.00');
  });

  test('formatPercent renders basis points', () {
    expect(formatPercent(125), '+1.25%');
    expect(formatPercent(-5), '-0.05%');
    expect(formatPercent(0), '0.00%');
    expect(formatPercent(10000), '+100.00%');
  });
}
