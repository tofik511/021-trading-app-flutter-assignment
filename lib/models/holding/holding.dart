import 'package:flutter/foundation.dart';

import '../../core/utils/financial_math.dart';
import '../../core/utils/money.dart';

/// Shares owned of one stock.
///
/// The exact total cost ([invested]) is stored, not the average price. The
/// average is derived from it, so rounding never accumulates across trades.
@immutable
class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.invested,
  });

  final String symbol;
  final int quantity;
  final Money invested;

  /// Weighted average cost per share, rounded to the nearest paisa with halves
  /// away from zero. For display; never multiply it back into money.
  Money get averagePrice =>
      Money.fromPaise(divideRounded(invested.paise, quantity));

  Holding buy(int bought, Money price) => Holding(
        symbol: symbol,
        quantity: quantity + bought,
        invested: invested + price * bought,
      );

  /// The holding left after selling [sold] shares, or null if none remain.
  ///
  /// Selling never changes [averagePrice]. The remaining cost is the remaining
  /// share of [invested], rounded, then held to the nearest value that keeps
  /// the same rounded average (less than one paisa from the exact share). The
  /// rest is the cost removed, so no paisa is lost or created.
  Holding? sell(int sold) {
    if (sold <= 0 || sold > quantity) {
      throw RangeError.range(sold, 1, quantity, 'sold');
    }
    if (sold == quantity) return null;
    final left = quantity - sold;
    // Splitting into whole and remainder parts avoids computing
    // invested * sold, which could overflow for very large holdings.
    final removed = (invested.paise ~/ quantity) * sold +
        divideRounded((invested.paise % quantity) * sold, quantity);

    // The totals that round to exactly the current average over [left] shares.
    final average = averagePrice.paise;
    final lowest = average * left - left ~/ 2;
    final highest = average * left + (left - 1) ~/ 2;

    var remaining = invested.paise - removed;
    if (remaining < lowest) remaining = lowest;
    if (remaining > highest) remaining = highest;

    return Holding(
      symbol: symbol,
      quantity: left,
      invested: Money.fromPaise(remaining),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Holding &&
          other.symbol == symbol &&
          other.quantity == quantity &&
          other.invested == invested;

  @override
  int get hashCode => Object.hash(symbol, quantity, invested);

  @override
  String toString() => 'Holding($symbol x$quantity, ${invested.paise} paise)';
}
