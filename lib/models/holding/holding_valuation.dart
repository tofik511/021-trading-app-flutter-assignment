import 'package:flutter/foundation.dart';

import '../../core/utils/financial_math.dart';
import '../../core/utils/money.dart';
import 'holding.dart';

/// A holding priced at one moment. Computed on demand and never saved.
///
/// Money is exact integer paise. The invested value is the holding's exact
/// total cost, not quantity × the rounded average price, so it can differ from
/// that product by a few paise and always matches the wallet.
@immutable
class HoldingValuation {
  const HoldingValuation({required this.holding, required this.lastPrice});

  final Holding holding;
  final Money lastPrice;

  String get symbol => holding.symbol;
  Money get invested => holding.invested;
  Money get marketValue => lastPrice * holding.quantity;

  /// Unrealized profit (positive) or loss (negative).
  Money get profitAndLoss => marketValue - invested;

  /// [profitAndLoss] against [invested] in basis points (1% = 100), rounded
  /// with halves away from zero. Zero when nothing was invested.
  int get profitAndLossBasisPoints =>
      changeInBasisPoints(change: profitAndLoss, base: invested);
}
