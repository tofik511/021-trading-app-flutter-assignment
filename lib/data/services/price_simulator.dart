import 'dart:math';

import '../../core/constants/market_config.dart';
import '../../core/utils/financial_math.dart';

/// Integer-only random walk: moves in whole price steps and stays inside a band
/// around the previous close.
class PriceSimulator {
  PriceSimulator({Random? random}) : _random = random ?? Random();

  final Random _random;

  int nextPriceInPaise({
    required int currentInPaise,
    required int previousCloseInPaise,
  }) {
    const step = MarketConfig.priceStepPaise;
    final maxMove = divideRounded(
      currentInPaise * MarketConfig.maxMoveBasisPoints,
      10000,
    );
    final maxSteps = max(1, maxMove ~/ step);
    final steps = _random.nextInt(maxSteps * 2 + 1) - maxSteps;

    return (currentInPaise + steps * step).clamp(
      lowerLimitInPaise(previousCloseInPaise),
      upperLimitInPaise(previousCloseInPaise),
    );
  }

  /// Lower band limit, rounded up to a whole price step.
  static int lowerLimitInPaise(int previousCloseInPaise) {
    const unit = MarketConfig.priceStepPaise * 10000;
    final scaled =
        previousCloseInPaise * (10000 - MarketConfig.priceBandBasisPoints);
    return ((scaled + unit - 1) ~/ unit) * MarketConfig.priceStepPaise;
  }

  /// Upper band limit, rounded down to a whole price step.
  static int upperLimitInPaise(int previousCloseInPaise) {
    const unit = MarketConfig.priceStepPaise * 10000;
    final scaled =
        previousCloseInPaise * (10000 + MarketConfig.priceBandBasisPoints);
    return (scaled ~/ unit) * MarketConfig.priceStepPaise;
  }
}
