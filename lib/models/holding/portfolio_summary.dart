import 'package:flutter/foundation.dart';

import '../../core/utils/financial_math.dart';
import '../../core/utils/money.dart';
import 'holding_valuation.dart';

/// Totals over every holding.
@immutable
class PortfolioSummary {
  const PortfolioSummary({
    required this.invested,
    required this.marketValue,
    required this.stockCount,
  });

  factory PortfolioSummary.of(Iterable<HoldingValuation> valuations) {
    var invested = Money.zero;
    var marketValue = Money.zero;
    var count = 0;
    for (final valuation in valuations) {
      invested += valuation.invested;
      marketValue += valuation.marketValue;
      count++;
    }
    return PortfolioSummary(
      invested: invested,
      marketValue: marketValue,
      stockCount: count,
    );
  }

  final Money invested;
  final Money marketValue;
  final int stockCount;

  Money get profitAndLoss => marketValue - invested;

  /// Calculated from the totals, never by averaging each stock's percentage.
  /// Zero when nothing is invested.
  int get profitAndLossBasisPoints =>
      changeInBasisPoints(change: profitAndLoss, base: invested);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PortfolioSummary &&
          other.invested == invested &&
          other.marketValue == marketValue &&
          other.stockCount == stockCount;

  @override
  int get hashCode => Object.hash(invested, marketValue, stockCount);
}
