import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/app.dart';
import 'package:trading_app_021/providers/market_providers.dart';
import 'package:trading_app_021/providers/storage_providers.dart';

import '../helpers/in_memory_store.dart';

void main() {
  testWidgets('one feed starts with the app, survives tabs and is disposed', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(InMemoryStore()),
        ],
        child: const TradingApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TradingApp)),
    );
    final service = container.read(marketDataServiceProvider);
    expect(service.isRunning, isTrue);

    var ticks = 0;
    service.ticks.listen((_) => ticks++);

    for (final tab in ['Watchlist', 'Orders', 'Holdings', 'Market']) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(container.read(marketDataServiceProvider), same(service));
      expect(service.isRunning, isTrue);
    }

    ticks = 0;
    await tester.pump(const Duration(seconds: 2));
    expect(ticks, 10);

    await tester.pumpWidget(const SizedBox());
    expect(service.isDisposed, isTrue);
  });
}
