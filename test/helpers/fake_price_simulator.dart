import 'package:trading_app_021/data/services/price_simulator.dart';

/// Moves every price by [deltaInPaise], for predictable assertions.
class FakePriceSimulator extends PriceSimulator {
  int deltaInPaise = 5;

  /// When true, generating a price throws.
  bool shouldFail = false;

  @override
  int nextPriceInPaise({
    required int currentInPaise,
    required int previousCloseInPaise,
  }) {
    if (shouldFail) throw StateError('simulated tick failure');
    return currentInPaise + deltaInPaise;
  }
}
