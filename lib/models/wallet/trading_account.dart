import 'package:flutter/foundation.dart';

import '../../core/constants/wallet_config.dart';
import '../../core/utils/money.dart';
import '../holding/holding.dart';
import '../order/trade_order.dart';

/// One immutable snapshot of cash, holdings and order history. They change
/// together, so they can never disagree with each other.
@immutable
class TradingAccount {
  TradingAccount({
    required this.balance,
    Map<String, Holding> holdings = const {},
    List<TradeOrder> orders = const [],
  })  : holdings = Map.unmodifiable(holdings),
        orders = List.unmodifiable(orders);

  /// The account of a first-time user.
  factory TradingAccount.initial() =>
      TradingAccount(balance: WalletConfig.startingBalance);

  /// Available cash.
  final Money balance;

  /// Keyed by symbol. Only stocks with a quantity above zero appear.
  final Map<String, Holding> holdings;

  /// Newest first.
  final List<TradeOrder> orders;

  /// Total cost of everything currently held.
  Money get invested => holdings.values.fold(
        Money.zero,
        (total, holding) => total + holding.invested,
      );

  int quantityOf(String symbol) => holdings[symbol]?.quantity ?? 0;

  TradeOrder? orderById(String id) {
    for (final order in orders) {
      if (order.id == id) return order;
    }
    return null;
  }
}
