import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/market_repository.dart';
import '../../../models/holding/holding.dart';
import '../../../models/holding/holding_valuation.dart';
import '../../../models/holding/portfolio_summary.dart';
import '../../../providers/market_providers.dart';
import '../../../providers/trading_account_providers.dart';
import 'holdings_sort.dart';

Iterable<HoldingValuation> _valuations(
  Map<String, Holding> holdings,
  MarketRepository repository,
) =>
    holdings.values.map(
      (holding) => HoldingValuation(
        holding: holding,
        lastPrice: repository.latest(holding.symbol).currentPrice,
      ),
    );

/// Totals at the latest prices. Notifies only when a total changes.
final portfolioSummaryProvider =
    NotifierProvider.autoDispose<PortfolioSummaryNotifier, PortfolioSummary>(
  PortfolioSummaryNotifier.new,
);

class PortfolioSummaryNotifier extends Notifier<PortfolioSummary> {
  @override
  PortfolioSummary build() {
    final repository = ref.watch(marketRepositoryProvider);
    final holdings = ref.watch(holdingsProvider);
    PortfolioSummary summarise() =>
        PortfolioSummary.of(_valuations(holdings, repository));

    final subscription = repository.ticks.listen(
      (tick) {
        // A stock that is not held cannot change a total.
        if (holdings.containsKey(tick.symbol)) state = summarise();
      },
      onError: (Object _) {},
    );
    ref.onDispose(() => unawaited(subscription.cancel()));
    return summarise();
  }
}

/// Not auto-disposed, so the choice lasts for the whole app session.
final holdingsSortProvider =
    NotifierProvider<HoldingsSortNotifier, HoldingsSort>(
  HoldingsSortNotifier.new,
);

class HoldingsSortNotifier extends Notifier<HoldingsSort> {
  @override
  HoldingsSort build() => HoldingsSort.highestProfit;

  void select(HoldingsSort sort) => state = sort;
}

/// Held symbols in display order. Notifies only when the order changes.
final holdingsOrderProvider =
    NotifierProvider.autoDispose<HoldingsOrderNotifier, List<String>>(
  HoldingsOrderNotifier.new,
);

class HoldingsOrderNotifier extends Notifier<List<String>> {
  /// Live sorts reorder at most this often, so rows stay readable and tappable.
  static const Duration resortInterval = Duration(seconds: 1);

  @override
  List<String> build() {
    final sort = ref.watch(holdingsSortProvider);
    final repository = ref.watch(marketRepositoryProvider);
    final holdings = ref.watch(holdingsProvider);
    List<String> order() =>
        sortHoldings(_valuations(holdings, repository), sort);

    if (sort.dependsOnPrices && holdings.length > 1) {
      DateTime? sortedAt;
      // Throttled using tick timestamps, so no timer is needed. Any stock's
      // tick may trigger it, so a change skipped by the throttle is picked up.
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
