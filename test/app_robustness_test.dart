import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/app.dart';
import 'package:trading_app_021/providers/market_providers.dart';
import 'package:trading_app_021/providers/storage_providers.dart';

import 'helpers/in_memory_store.dart';
import 'helpers/market_test_harness.dart';

void main() {
  late ControlledMarket market;

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(500, 1200),
    InMemoryStore? store,
  }) async {
    useScreenSize(tester, size);
    market = ControlledMarket();
    addTearDown(market.service.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketDataServiceProvider.overrideWithValue(market.service),
          keyValueStoreProvider.overrideWithValue(store ?? InMemoryStore()),
        ],
        child: const TradingApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('the feed stops while hidden and resumes afterwards', (
    tester,
  ) async {
    await start(tester);
    market.service.start();

    Future<void> move(List<AppLifecycleState> states) async {
      for (final state in states) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
    }

    await move([AppLifecycleState.resumed, AppLifecycleState.inactive]);
    expect(market.service.isRunning, isTrue);

    await move([AppLifecycleState.hidden, AppLifecycleState.paused]);
    expect(market.service.isRunning, isFalse);

    await move([
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    expect(market.service.isRunning, isTrue);

    // Stopped here so that no timer is pending when the test ends.
    market.service.stop();
  });

  testWidgets('two quick taps open one ticket', (tester) async {
    await start(tester);

    await tester.tap(rowOf('TCS'));
    await tester.tap(rowOf('TCS'));
    await tester.pumpAndSettle();
    await tap(tester, find.byType(BackButton));

    expect(find.byKey(const Key('screen-ticket')), findsNothing);
    expect(find.byKey(const Key('screen-market')), findsOneWidget);

    // The guard resets, so the ticket can be opened again.
    await tap(tester, rowOf('TCS'));
    expect(find.byKey(const Key('screen-ticket')), findsOneWidget);
  });

  testWidgets('picker Save stays above the keyboard', (tester) async {
    await start(
      tester,
      size: const Size(400, 800),
      store: InMemoryStore.withWatchlists({'Tech': []}),
    );
    await tap(tester, find.widgetWithText(NavigationDestination, 'Watchlist'));
    await tap(tester, find.text('Add stocks'));

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    expect(
      tester.getBottomLeft(find.byKey(const Key('picker-save'))).dy,
      lessThanOrEqualTo(500),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('feed settings fit a short screen with large text', (
    tester,
  ) async {
    await start(tester, size: const Size(568, 320));
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tap(tester, find.byTooltip('Feed settings'));

    expect(find.byKey(const Key('sheet-feed-rate')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every tab fits common screen sizes', (tester) async {
    await start(tester);

    const sizes = [
      Size(320, 568), // small phone
      Size(390, 844), // standard phone
      Size(430, 932), // large phone
      Size(820, 1180), // tablet
    ];
    for (final size in sizes) {
      useScreenSize(tester, size);
      for (final tab in ['Watchlist', 'Orders', 'Holdings', 'Market']) {
        await tap(tester, find.widgetWithText(NavigationDestination, tab));
        expect(tester.takeException(), isNull, reason: '$tab at $size');
      }
    }
  });
}
