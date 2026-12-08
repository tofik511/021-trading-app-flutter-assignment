import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/market/stock_price.dart';
import 'mock_market_data_service.dart';

/// Debug aid: prints the measured tick rate once per second.
class MarketFeedLogger {
  MarketFeedLogger(MockMarketDataService service) {
    _subscription = service.ticks.listen(
      (price) {
        _count++;
        _symbols.add(price.symbol);
      },
      onError: (Object error) => debugPrint('[market] feed error: $error'),
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      debugPrint(
        '[market] ${service.mode.name}: $_count ticks/s '
        'across ${_symbols.length} stocks',
      );
      _count = 0;
      _symbols.clear();
    });
  }

  late final StreamSubscription<StockPrice> _subscription;
  late final Timer _timer;
  final Set<String> _symbols = {};
  int _count = 0;

  void dispose() {
    _timer.cancel();
    unawaited(_subscription.cancel());
  }
}
