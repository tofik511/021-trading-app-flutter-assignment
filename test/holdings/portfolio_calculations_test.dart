import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/utils/money.dart';
import 'package:trading_app_021/models/holding/holding.dart';
import 'package:trading_app_021/models/holding/holding_valuation.dart';
import 'package:trading_app_021/models/holding/portfolio_summary.dart';

HoldingValuation valuation(
  int quantity,
  int investedPaise,
  int pricePaise, [
  String symbol = 'RELIANCE',
]) =>
    HoldingValuation(
      holding: Holding(
        symbol: symbol,
        quantity: quantity,
        invested: Money.fromPaise(investedPaise),
      ),
      lastPrice: Money.fromPaise(pricePaise),
    );

void main() {
  group('one holding', () {
    test('a gain', () {
      final v = valuation(10, 1400000, 142550);

      expect(v.invested.paise, 1400000);
      expect(v.marketValue.paise, 1425500);
      expect(v.profitAndLoss.paise, 25500);
      expect(v.profitAndLossBasisPoints, 182); // 1.8214%
    });

    test('a loss', () {
      final v = valuation(2, 640000, 312000);

      expect(v.marketValue.paise, 624000);
      expect(v.profitAndLoss.paise, -16000);
      expect(v.profitAndLossBasisPoints, -250);
    });

    test('no change', () {
      final v = valuation(3, 300000, 100000);

      expect(v.profitAndLoss, Money.zero);
      expect(v.profitAndLossBasisPoints, 0);
    });

    test('uses the exact cost, not quantity x rounded average', () {
      // 3 shares for ₹10.00: the average rounds to 333 paise.
      final v = valuation(3, 1000, 333);

      expect(v.holding.averagePrice.paise, 333);
      expect(v.invested.paise, 1000);
      expect(v.marketValue.paise, 999);
      expect(v.profitAndLoss.paise, -1);
      expect(v.profitAndLossBasisPoints, -10);
    });

    test('zero cost does not divide by zero', () {
      final v = valuation(1, 0, 100);

      expect(v.profitAndLoss.paise, 100);
      expect(v.profitAndLossBasisPoints, 0);
    });
  });

  group('portfolio totals', () {
    test('sums the holdings and takes the percentage from the totals', () {
      final summary = PortfolioSummary.of([
        valuation(10, 1400000, 142550),
        valuation(2, 640000, 312000, 'TCS'),
        valuation(4, 600000, 154875, 'INFY'),
      ]);

      expect(summary.invested.paise, 2640000);
      expect(summary.marketValue.paise, 2669000);
      expect(summary.profitAndLoss.paise, 29000);
      // 1.0985%. The average of the three percentages would be 0.86%.
      expect(summary.profitAndLossBasisPoints, 110);
      expect(summary.stockCount, 3);
    });

    test('an empty portfolio is all zeros', () {
      final summary = PortfolioSummary.of(const []);

      expect(summary.invested, Money.zero);
      expect(summary.marketValue, Money.zero);
      expect(summary.profitAndLoss, Money.zero);
      expect(summary.profitAndLossBasisPoints, 0);
      expect(summary.stockCount, 0);
    });

    test('zero invested value gives a zero percentage', () {
      final summary = PortfolioSummary.of([valuation(1, 0, 100)]);

      expect(summary.profitAndLoss.paise, 100);
      expect(summary.profitAndLossBasisPoints, 0);
    });
  });
}
