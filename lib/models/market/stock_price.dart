import 'package:flutter/foundation.dart';

import '../../core/utils/financial_math.dart';
import '../../core/utils/money.dart';

enum PriceDirection { up, down, unchanged }

/// Immutable snapshot of one stock's price.
///
/// Day change is measured against the previous close, as exchanges report it.
/// [direction] is measured against the previous tick, for movement highlights.
/// Derived values are getters so they can never disagree with the prices.
@immutable
class StockPrice {
  const StockPrice({
    required this.symbol,
    required this.previousPriceInPaise,
    required this.currentPriceInPaise,
    required this.previousCloseInPaise,
    required this.updatedAt,
  });

  final String symbol;
  final int previousPriceInPaise;
  final int currentPriceInPaise;
  final int previousCloseInPaise;
  final DateTime updatedAt;

  Money get currentPrice => Money.fromPaise(currentPriceInPaise);

  int get changeInPaise => currentPriceInPaise - previousCloseInPaise;

  /// Day change in basis points (1% = 100). Use this for formatting.
  int get changeBasisPoints => changeInBasisPoints(
        change: Money.fromPaise(changeInPaise),
        base: Money.fromPaise(previousCloseInPaise),
      );

  /// Day change in percent, for display only. Never use it in money math.
  double get changePercentage => changeBasisPoints / 100;

  PriceDirection get direction {
    if (currentPriceInPaise > previousPriceInPaise) return PriceDirection.up;
    if (currentPriceInPaise < previousPriceInPaise) return PriceDirection.down;
    return PriceDirection.unchanged;
  }

  /// The next snapshot after a tick.
  StockPrice tick(int priceInPaise, DateTime at) {
    return StockPrice(
      symbol: symbol,
      previousPriceInPaise: currentPriceInPaise,
      currentPriceInPaise: priceInPaise,
      previousCloseInPaise: previousCloseInPaise,
      updatedAt: at,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StockPrice &&
          other.symbol == symbol &&
          other.previousPriceInPaise == previousPriceInPaise &&
          other.currentPriceInPaise == currentPriceInPaise &&
          other.previousCloseInPaise == previousCloseInPaise &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
        symbol,
        previousPriceInPaise,
        currentPriceInPaise,
        previousCloseInPaise,
        updatedAt,
      );

  @override
  String toString() =>
      'StockPrice($symbol, $previousPriceInPaise -> $currentPriceInPaise)';
}
