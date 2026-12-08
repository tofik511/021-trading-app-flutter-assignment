import 'dart:convert';

import '../../core/constants/stock_master.dart';
import '../../core/utils/money.dart';
import '../../models/holding/holding.dart';
import '../../models/order/trade_order.dart';
import '../../models/wallet/trading_account.dart';
import '../datasources/key_value_store.dart';

class StoredAccount {
  const StoredAccount({this.account, this.wasDamaged = false});

  /// Null when nothing usable is stored, such as on first launch.
  final TradingAccount? account;

  /// Some or all of the stored data could not be read.
  final bool wasDamaged;
}

/// Wallet, holdings and order history are written as one JSON document in one
/// write, so a trade is saved completely or not at all.
class TradingAccountRepository {
  TradingAccountRepository(this._store);

  static const String storageKey = 'trading_account.v1';

  /// Holds a copy of damaged data before it is overwritten.
  static const String backupKey = 'trading_account.v1.backup';

  final KeyValueStore _store;
  String? _damagedData;

  bool get canSave => _store.isAvailable;

  StoredAccount load() {
    String? raw;
    try {
      raw = _store.getString(storageKey);
      if (raw == null) return const StoredAccount();

      if (jsonDecode(raw)
          case {
            'version': 1,
            'balancePaise': final int balance,
            'holdings': final List<Object?> holdingItems,
            'orders': final List<Object?> orderItems,
          } when balance >= 0) {
        // Cash and holdings must be fully readable to be trusted.
        final holdings = <String, Holding>{};
        var holdingsValid = true;
        for (final item in holdingItems) {
          final holding = _holdingFromJson(item);
          if (holding == null || holdings.containsKey(holding.symbol)) {
            holdingsValid = false;
            break;
          }
          holdings[holding.symbol] = holding;
        }

        if (holdingsValid) {
          // A bad history entry is dropped without losing the rest.
          final orders = <TradeOrder>[
            for (final item in orderItems) ?TradeOrder.tryFromJson(item),
          ];
          final damaged = orders.length != orderItems.length;
          if (damaged) _damagedData = raw;
          return StoredAccount(
            account: TradingAccount(
              balance: Money.fromPaise(balance),
              holdings: holdings,
              orders: orders,
            ),
            wasDamaged: damaged,
          );
        }
      }
    } catch (_) {
      // Invalid JSON or a value of the wrong type.
    }
    _damagedData = raw;
    return const StoredAccount(wasDamaged: true);
  }

  /// Saves [next]. If that fails, tries to put [previous] back, because the
  /// preferences cache can hold a value that never reached the disk.
  Future<void> save(
    TradingAccount next, {
    required TradingAccount previous,
  }) async {
    final document = _encode(next);
    final damaged = _damagedData;
    if (damaged != null) {
      await _store.setString(backupKey, damaged);
      _damagedData = null;
    }
    try {
      await _store.setString(storageKey, document);
    } catch (_) {
      try {
        await _store.setString(storageKey, _encode(previous));
      } catch (_) {
        // Storage is not accepting writes; the original error is reported.
      }
      rethrow;
    }
  }

  static String _encode(TradingAccount account) => jsonEncode({
        'version': 1,
        'balancePaise': account.balance.paise,
        'holdings': [
          for (final holding in account.holdings.values)
            {
              'symbol': holding.symbol,
              'quantity': holding.quantity,
              'investedPaise': holding.invested.paise,
            },
        ],
        'orders': [for (final order in account.orders) order.toJson()],
      });

  static Holding? _holdingFromJson(Object? json) {
    if (json
        case {
          'symbol': final String symbol,
          'quantity': final int quantity,
          'investedPaise': final int invested,
        }
        when StockMaster.find(symbol) != null &&
            quantity > 0 &&
            invested >= 0) {
      return Holding(
        symbol: symbol,
        quantity: quantity,
        invested: Money.fromPaise(invested),
      );
    }
    return null;
  }
}
