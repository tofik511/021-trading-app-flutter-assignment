import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/stock_master.dart';
import '../../../data/repositories/market_repository.dart';
import '../../../models/market/stock_price.dart';
import '../../../providers/market_providers.dart';
import 'market_sort.dart';

List<StockPrice> _latestPrices(MarketRepository repository) =>
    [for (final stock in StockMaster.all) repository.latest(stock.symbol)];

final marketSortProvider =
    NotifierProvider<MarketSortNotifier, MarketSort>(MarketSortNotifier.new);

class MarketSortNotifier extends Notifier<MarketSort> {
  @override
  MarketSort build() => MarketSort.master;

  void select(MarketSort sort) => state = sort;
}

/// Symbols in display order. Notifies only when the order itself changes.
final marketOrderProvider =
    NotifierProvider.autoDispose<MarketOrderNotifier, List<String>>(
  MarketOrderNotifier.new,
);

class MarketOrderNotifier extends Notifier<List<String>> {
  /// Live price sorts reorder at most this often, so rows stay readable.
  static const Duration resortInterval = Duration(seconds: 1);

  @override
  List<String> build() {
    final sort = ref.watch(marketSortProvider);
    final repository = ref.watch(marketRepositoryProvider);
    List<String> order() => sortSymbols(_latestPrices(repository), sort);

    // Fixed orders never listen to ticks.
    if (sort.dependsOnPrices) {
      DateTime? sortedAt;
      // Throttled using tick timestamps, so no extra timer is needed.
      final subscription = repository.ticks.listen(
        (tick) {
          final last = sortedAt;
          if (last != null &&
              tick.updatedAt.difference(last) < resortInterval) {
            return;
          }
          sortedAt = tick.updatedAt;
          state = order();
        },
        onError: (Object _) {},
      );
      ref.onDispose(() => unawaited(subscription.cancel()));
    }
    return order();
  }

  @override
  bool updateShouldNotify(List<String> previous, List<String> next) =>
      !listEquals(previous, next);
}

/// How many stocks are above, below or at their previous close.
typedef MarketBreadth = ({int advancing, int declining, int unchanged});

/// Records compare by value, so watchers are notified only when counts change.
final marketBreadthProvider =
    NotifierProvider.autoDispose<MarketBreadthNotifier, MarketBreadth>(
  MarketBreadthNotifier.new,
);

class MarketBreadthNotifier extends Notifier<MarketBreadth> {
  @override
  MarketBreadth build() {
    final repository = ref.watch(marketRepositoryProvider);
    final subscription = repository.ticks.listen(
      (_) => state = _count(repository),
      onError: (Object _) {},
    );
    ref.onDispose(() => unawaited(subscription.cancel()));
    return _count(repository);
  }

  MarketBreadth _count(MarketRepository repository) {
    var advancing = 0;
    var declining = 0;
    var unchanged = 0;
    for (final price in _latestPrices(repository)) {
      if (price.changeInPaise > 0) {
        advancing++;
      } else if (price.changeInPaise < 0) {
        declining++;
      } else {
        unchanged++;
      }
    }
    return (
      advancing: advancing,
      declining: declining,
      unchanged: unchanged,
    );
  }
}
