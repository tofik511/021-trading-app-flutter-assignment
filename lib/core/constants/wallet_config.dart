import '../utils/money.dart';

abstract final class WalletConfig {
  /// ₹1,00,000. Used only when no account has been saved yet.
  static const Money startingBalance = Money.fromPaise(10000000);
}
