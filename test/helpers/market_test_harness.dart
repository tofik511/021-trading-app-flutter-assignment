import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/theme/app_theme.dart';
import 'package:trading_app_021/data/services/mock_market_data_service.dart';
import 'package:trading_app_021/features/market/presentation/market_screen.dart';
import 'package:trading_app_021/providers/market_providers.dart';

import 'fake_price_simulator.dart';

/// A market whose ticks and clock are controlled by the test. The feed timer is
/// not started.
class ControlledMarket {
  ControlledMarket() {
    service = MockMarketDataService(simulator: simulator, clock: () => now);
  }

  final FakePriceSimulator simulator = FakePriceSimulator();
  DateTime now = DateTime(2026);
  late final MockMarketDataService service;

  /// Applies one tick of [delta] paise to [symbol] and renders it.
  Future<void> tick(WidgetTester tester, String symbol, int delta) async {
    simulator.deltaInPaise = delta;
    service.emitTick(symbol);
    await tester.pump(); // deliver the stream event
    await tester.pump(); // rebuild
  }
}

void useScreenSize(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget marketApp(MockMarketDataService service) {
  return ProviderScope(
    overrides: [marketDataServiceProvider.overrideWithValue(service)],
    child: MaterialApp(theme: AppTheme.dark, home: const MarketScreen()),
  );
}

/// The list item for [symbol].
Finder rowOf(String symbol) => find.byKey(ValueKey<String>(symbol));

Finder inRow(String symbol, Finder matching) =>
    find.descendant(of: rowOf(symbol), matching: matching);
