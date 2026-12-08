import '../../../models/holding/holding_valuation.dart';

enum HoldingsSort {
  highestProfit('Highest P&L'),
  lowestProfit('Lowest P&L'),
  symbol('Symbol A–Z'),
  highestValue('Value: high to low'),
  lowestValue('Value: low to high');

  const HoldingsSort(this.label);

  final String label;

  /// Whether the order can change when prices change.
  bool get dependsOnPrices => this != symbol;
}

/// Returns the symbols of [valuations] in [sort] order, leaving the input as it
/// is. "P&L" means the rupee amount. Ties are broken by symbol, A–Z.
List<String> sortHoldings(
  Iterable<HoldingValuation> valuations,
  HoldingsSort sort,
) {
  int compare(HoldingValuation a, HoldingValuation b) => switch (sort) {
        HoldingsSort.highestProfit =>
          b.profitAndLoss.compareTo(a.profitAndLoss),
        HoldingsSort.lowestProfit => a.profitAndLoss.compareTo(b.profitAndLoss),
        HoldingsSort.symbol => 0,
        HoldingsSort.highestValue => b.marketValue.compareTo(a.marketValue),
        HoldingsSort.lowestValue => a.marketValue.compareTo(b.marketValue),
      };

  final sorted = valuations.toList()
    ..sort((a, b) {
      final result = compare(a, b);
      return result != 0 ? result : a.symbol.compareTo(b.symbol);
    });
  return [for (final valuation in sorted) valuation.symbol];
}
