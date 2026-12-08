import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/stock_master.dart';
import '../core/utils/money.dart';
import '../data/repositories/trading_account_repository.dart';
import '../data/services/order_executor.dart';
import '../models/holding/holding.dart';
import '../models/order/trade_order.dart';
import '../models/wallet/trading_account.dart';
import 'market_providers.dart';
import 'storage_providers.dart';

@immutable
class TradingAccountState {
  const TradingAccountState({required this.account, this.notice});

  final TradingAccount account;

  /// A storage problem the user should know about.
  final String? notice;
}

final tradingAccountRepositoryProvider = Provider<TradingAccountRepository>(
  (ref) => TradingAccountRepository(ref.watch(keyValueStoreProvider)),
);

/// The single authoritative wallet, holdings and order history.
final tradingAccountProvider =
    NotifierProvider<TradingAccountController, TradingAccountState>(
  TradingAccountController.new,
);

final walletBalanceProvider = Provider<Money>(
  (ref) => ref.watch(tradingAccountProvider.select((s) => s.account.balance)),
);

final investedAmountProvider = Provider<Money>(
  (ref) => ref.watch(tradingAccountProvider.select((s) => s.account.invested)),
);

/// Newest first.
final orderHistoryProvider = Provider<List<TradeOrder>>(
  (ref) => ref.watch(tradingAccountProvider.select((s) => s.account.orders)),
);

/// Everything currently owned, keyed by symbol. Changes only after a trade.
final holdingsProvider = Provider<Map<String, Holding>>(
  (ref) => ref.watch(tradingAccountProvider.select((s) => s.account.holdings)),
);

/// The holding of one symbol, or null if none is held.
final holdingProvider = Provider.autoDispose.family<Holding?, String>(
  (ref, symbol) => ref.watch(
    tradingAccountProvider.select((s) => s.account.holdings[symbol]),
  ),
);

/// Shares held of one symbol.
final heldQuantityProvider = Provider.autoDispose.family<int, String>(
  (ref, symbol) => ref.watch(
    tradingAccountProvider.select((s) => s.account.quantityOf(symbol)),
  ),
);

class TradingAccountController extends Notifier<TradingAccountState> {
  bool _isPlacing = false;

  @override
  TradingAccountState build() {
    final repository = ref.watch(tradingAccountRepositoryProvider);
    final stored = repository.load();

    String? notice;
    if (!repository.canSave) {
      notice = "Storage is unavailable, so orders can't be placed.";
    } else if (stored.wasDamaged) {
      notice = stored.account == null
          ? 'Saved account data could not be read. A new account was started.'
          : 'Some saved order history could not be read.';
    }

    return TradingAccountState(
      account: stored.account ?? TradingAccount.initial(),
      notice: notice,
    );
  }

  /// Places a market order at the price the market has at this moment.
  ///
  /// The new account becomes visible only after it has been saved. Only one
  /// order can be in progress at a time.
  Future<OrderResult> placeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) async {
    if (_isPlacing) {
      return const OrderRejected(OrderError.alreadyProcessing);
    }
    final stock = StockMaster.find(symbol);
    if (stock == null) return const OrderRejected(OrderError.unknownStock);

    // Read from the market service itself, never from anything on screen.
    final price = ref.read(marketRepositoryProvider).latest(symbol);
    final now = ref.read(clockProvider)();
    final previous = state.account;
    final result = executeOrder(
      account: previous,
      stock: stock,
      side: side,
      quantity: quantity,
      price: price.currentPrice,
      orderId: _newOrderId(now),
      executedAt: now,
    );
    if (result is! OrderAccepted) return result;

    _isPlacing = true;
    try {
      await ref
          .read(tradingAccountRepositoryProvider)
          .save(result.account, previous: previous);
      state = TradingAccountState(account: result.account);
      return result;
    } catch (error) {
      debugPrint('Could not save the order: $error');
      return const OrderRejected(OrderError.saveFailed);
    } finally {
      _isPlacing = false;
    }
  }

  String _newOrderId(DateTime now) {
    final base = 'ORD-${now.millisecondsSinceEpoch}';
    var id = base;
    for (var n = 2; state.account.orderById(id) != null; n++) {
      id = '$base-$n';
    }
    return id;
  }
}
