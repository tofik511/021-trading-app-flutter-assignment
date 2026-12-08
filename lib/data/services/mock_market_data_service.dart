import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/market_config.dart';
import '../../core/constants/stock_master.dart';
import '../../models/market/stock_price.dart';
import '../../models/stock/stock.dart';
import 'price_simulator.dart';

/// The single source of market prices.
///
/// One timer drives every stock in turn, so ticks are spread evenly instead of
/// arriving in bursts of ten.
class MockMarketDataService {
  MockMarketDataService({
    List<Stock> stocks = StockMaster.all,
    this._mode = MarketFeedMode.normal,
    PriceSimulator? simulator,
    DateTime Function() clock = DateTime.now,
  })  : _simulator = simulator ?? PriceSimulator(),
        _clock = clock,
        _symbols = List.unmodifiable(stocks.map((stock) => stock.symbol)) {
    final startedAt = clock();
    for (final stock in stocks) {
      _latest[stock.symbol] = StockPrice(
        symbol: stock.symbol,
        previousPriceInPaise: stock.initialPrice.paise,
        currentPriceInPaise: stock.initialPrice.paise,
        previousCloseInPaise: stock.previousClose.paise,
        updatedAt: startedAt,
      );
    }
  }

  final PriceSimulator _simulator;
  final DateTime Function() _clock;
  final List<String> _symbols;
  final Map<String, StockPrice> _latest = {};
  final StreamController<StockPrice> _controller =
      StreamController<StockPrice>.broadcast();

  MarketFeedMode _mode;
  Timer? _timer;
  int _nextIndex = 0;

  /// One event per stock tick. Broadcast: listening never starts another feed.
  Stream<StockPrice> get ticks => _controller.stream;

  MarketFeedMode get mode => _mode;
  bool get isRunning => _timer != null;
  bool get isDisposed => _controller.isClosed;

  /// Lets tests detect leaked subscriptions.
  @visibleForTesting
  bool get hasListeners => _controller.hasListener;

  StockPrice latest(String symbol) {
    final price = _latest[symbol];
    if (price == null) {
      throw ArgumentError.value(symbol, 'symbol', 'unknown stock');
    }
    return price;
  }

  /// Starts the feed. Calling it again while running does nothing.
  void start() {
    if (isDisposed) throw StateError('The market feed has been disposed.');
    if (isRunning || _symbols.isEmpty) return;
    final period = Duration(
      microseconds: _mode.intervalPerStock.inMicroseconds ~/ _symbols.length,
    );
    _timer = Timer.periodic(period, (_) => _tickNext());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Changes tick frequency without resetting prices.
  void setMode(MarketFeedMode mode) {
    if (mode == _mode) return;
    _mode = mode;
    if (isRunning) {
      stop();
      start();
    }
  }

  /// Applies one tick to [symbol] immediately.
  void emitTick(String symbol) {
    if (isDisposed) return;
    final current = latest(symbol);
    final next = current.tick(
      _simulator.nextPriceInPaise(
        currentInPaise: current.currentPriceInPaise,
        previousCloseInPaise: current.previousCloseInPaise,
      ),
      _clock(),
    );
    // Update the cache first, so latest() is never behind the stream.
    _latest[symbol] = next;
    _controller.add(next);
  }

  void dispose() {
    stop();
    if (!isDisposed) unawaited(_controller.close());
  }

  void _tickNext() {
    final symbol = _symbols[_nextIndex];
    _nextIndex = (_nextIndex + 1) % _symbols.length;
    try {
      emitTick(symbol);
    } catch (error, stackTrace) {
      // Logged once here, where the failing stock is known. Also forwarded to
      // subscribers; one bad tick must not stop the feed.
      debugPrint('Market feed: tick failed for $symbol: $error');
      _controller.addError(error, stackTrace);
    }
  }
}
