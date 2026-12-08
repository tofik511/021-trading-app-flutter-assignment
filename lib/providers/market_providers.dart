import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/market_config.dart';
import '../data/repositories/market_repository.dart';
import '../data/services/market_feed_logger.dart';
import '../data/services/mock_market_data_service.dart';
import '../models/market/stock_price.dart';

/// The one market feed for the whole app. It is not auto-disposed, so it lives
/// as long as the ProviderScope, across all navigation.
final marketDataServiceProvider = Provider<MockMarketDataService>((ref) {
  final service = MockMarketDataService(mode: MarketConfig.initialMode);
  ref.onDispose(service.dispose);

  if (kDebugMode && MarketConfig.logTickRate) {
    final logger = MarketFeedLogger(service);
    ref.onDispose(logger.dispose);
  }

  service.start();
  return service;
});

final marketRepositoryProvider = Provider<MarketRepository>(
  (ref) => MarketRepository(ref.watch(marketDataServiceProvider)),
);

/// Live price of one stock, e.g. `ref.watch(stockPriceProvider('TCS'))`.
///
/// Only watchers of that symbol are notified. Auto-disposed, so a symbol no
/// longer shown anywhere keeps no subscription.
final stockPriceProvider = NotifierProvider.autoDispose
    .family<StockPriceNotifier, StockPrice, String>(StockPriceNotifier.new);

class StockPriceNotifier extends Notifier<StockPrice> {
  StockPriceNotifier(this.symbol);

  final String symbol;

  @override
  StockPrice build() {
    final repository = ref.watch(marketRepositoryProvider);
    final subscription = repository.watch(symbol).listen(
          (price) => state = price,
          // Keep the last good price. The service logs the failure.
          onError: (Object _) {},
        );
    ref.onDispose(() => unawaited(subscription.cancel()));
    return repository.latest(symbol);
  }
}

/// The feed mode, observable by the UI. Changing it keeps the same service.
final marketFeedModeProvider =
    NotifierProvider<MarketFeedModeNotifier, MarketFeedMode>(
  MarketFeedModeNotifier.new,
);

class MarketFeedModeNotifier extends Notifier<MarketFeedMode> {
  @override
  MarketFeedMode build() => ref.watch(marketDataServiceProvider).mode;

  void select(MarketFeedMode mode) {
    ref.read(marketDataServiceProvider).setMode(mode);
    state = mode;
  }
}
