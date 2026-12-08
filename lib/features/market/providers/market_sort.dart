import '../../../models/market/stock_price.dart';

enum MarketSort {
  master('Default'),
  symbol('Symbol'),
  highestPrice('Price'),
  topGainers('Top gainers'),
  topLosers('Top losers');

  const MarketSort(this.label);

  final String label;

  /// Whether the order can change when prices change.
  bool get dependsOnPrices => this != master && this != symbol;
}

/// Orders [prices], given in stock master order, and returns their symbols.
/// Ties keep stock master order.
List<String> sortSymbols(List<StockPrice> prices, MarketSort sort) {
  int compare(StockPrice a, StockPrice b) => switch (sort) {
        MarketSort.master => 0,
        MarketSort.symbol => a.symbol.compareTo(b.symbol),
        MarketSort.highestPrice =>
          b.currentPriceInPaise.compareTo(a.currentPriceInPaise),
        MarketSort.topGainers =>
          b.changeBasisPoints.compareTo(a.changeBasisPoints),
        MarketSort.topLosers =>
          a.changeBasisPoints.compareTo(b.changeBasisPoints),
      };

  final indexed = prices.indexed.toList()
    ..sort((a, b) {
      final result = compare(a.$2, b.$2);
      return result != 0 ? result : a.$1.compareTo(b.$1);
    });
  return [for (final entry in indexed) entry.$2.symbol];
}
