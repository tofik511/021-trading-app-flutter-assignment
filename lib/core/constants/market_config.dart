/// How often the mock feed ticks each stock.
enum MarketFeedMode {
  /// One tick every two seconds per stock (5 per second overall), slow enough
  /// to read.
  normal(Duration(seconds: 2)),

  /// 6.25 ticks per second per stock (62.5 overall), leaving headroom above
  /// the required 5 and 50.
  stress(Duration(milliseconds: 160));

  const MarketFeedMode(this.intervalPerStock);

  final Duration intervalPerStock;

  /// Nominal feed rate across [stockCount] stocks (not a measurement).
  double ticksPerSecond(int stockCount) =>
      stockCount *
      Duration.microsecondsPerSecond /
      intervalPerStock.inMicroseconds;
}

/// Central settings for the mock market feed.
abstract final class MarketConfig {
  static const String _mode = String.fromEnvironment('MARKET_MODE');

  /// Set with `--dart-define=MARKET_MODE=stress`.
  static const MarketFeedMode initialMode =
      _mode == 'stress' ? MarketFeedMode.stress : MarketFeedMode.normal;

  /// Set with `--dart-define=MARKET_LOG=true` (debug builds only).
  static const bool logTickRate = bool.fromEnvironment('MARKET_LOG');

  /// Smallest price movement, matching a 5 paise exchange tick size.
  static const int priceStepPaise = 5;

  /// Largest move in one tick: 5 basis points (0.05%).
  static const int maxMoveBasisPoints = 5;

  /// Prices stay within 10% of the previous close.
  static const int priceBandBasisPoints = 1000;
}
