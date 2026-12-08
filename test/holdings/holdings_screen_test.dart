import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/app.dart';
import 'package:trading_app_021/core/constants/market_config.dart';
import 'package:trading_app_021/core/constants/stock_master.dart';
import 'package:trading_app_021/core/utils/formatters.dart';
import 'package:trading_app_021/core/utils/money.dart';
import 'package:trading_app_021/data/repositories/trading_account_repository.dart';
import 'package:trading_app_021/data/services/mock_market_data_service.dart';
import 'package:trading_app_021/providers/market_providers.dart';
import 'package:trading_app_021/providers/storage_providers.dart';

import '../helpers/fake_price_simulator.dart';
import '../helpers/in_memory_store.dart';
import '../helpers/market_test_harness.dart';
import '../helpers/saved_account.dart';

void main() {
  late ControlledMarket market;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, String label) =>
      tap(tester, find.widgetWithText(NavigationDestination, label));

  Future<void> pumpApp(
    WidgetTester tester,
    InMemoryStore store,
    MockMarketDataService service,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        // A new key makes a second call behave like an app restart.
        key: UniqueKey(),
        overrides: [
          marketDataServiceProvider.overrideWithValue(service),
          keyValueStoreProvider.overrideWithValue(store),
        ],
        child: const TradingApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openTab(tester, 'Holdings');
  }

  /// Starts the app on the Holdings tab with a controlled market.
  Future<void> start(WidgetTester tester, InMemoryStore store) async {
    useScreenSize(tester, const Size(500, 1200));
    market = ControlledMarket();
    addTearDown(market.service.dispose);
    await pumpApp(tester, store, market.service);
  }

  Finder byKey(String key) => find.byKey(Key(key));

  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(byKey(key)).data!;

  /// The symbols of [sampleHoldings] from top to bottom.
  List<String> shownOrder(WidgetTester tester) {
    final top = {
      for (final symbol in sampleHoldings.keys)
        symbol: tester.getTopLeft(rowOf(symbol)).dy,
    };
    return top.keys.toList()..sort((a, b) => top[a]!.compareTo(top[b]!));
  }

  testWidgets('shows the totals and each holding', (tester) async {
    await start(tester, storeWithHoldings(sampleHoldings));

    expect(textOf(tester, 'portfolio-invested'), '₹26,400.00');
    expect(textOf(tester, 'portfolio-value'), '₹26,690.00');
    expect(textOf(tester, 'portfolio-pnl'), '+₹290.00');
    expect(textOf(tester, 'portfolio-pnl-percent'), '+1.10%');
    expect(textOf(tester, 'portfolio-count'), '3');

    expect(
      find.descendant(
        of: rowOf('RELIANCE'),
        matching: find.text('Reliance Industries'),
      ),
      findsOneWidget,
    );
    expect(textOf(tester, 'qty-RELIANCE'), '10');
    expect(textOf(tester, 'avg-RELIANCE'), '₹1,400.00');
    expect(textOf(tester, 'ltp-RELIANCE'), '₹1,425.50');
    expect(textOf(tester, 'value-RELIANCE'), '₹14,255.00');
    expect(textOf(tester, 'pnl-RELIANCE'), '+₹255.00');
    expect(textOf(tester, 'pnl-percent-RELIANCE'), '+1.82%');
    expect(textOf(tester, 'pnl-TCS'), '-₹160.00');
    expect(textOf(tester, 'pnl-percent-TCS'), '-2.50%');
  });

  testWidgets('a new price updates its row, the totals and the order', (
    tester,
  ) async {
    await start(tester, storeWithHoldings(sampleHoldings));
    expect(shownOrder(tester), ['RELIANCE', 'INFY', 'TCS']);

    await market.tick(tester, 'INFY', 10000);
    await tester.pumpAndSettle();

    expect(textOf(tester, 'ltp-INFY'), '₹1,648.75');
    expect(textOf(tester, 'value-INFY'), '₹6,595.00');
    expect(textOf(tester, 'pnl-INFY'), '+₹595.00');
    expect(textOf(tester, 'pnl-percent-INFY'), '+9.92%');
    expect(textOf(tester, 'portfolio-pnl'), '+₹690.00');
    expect(textOf(tester, 'portfolio-pnl-percent'), '+2.61%');
    expect(shownOrder(tester), ['INFY', 'RELIANCE', 'TCS']);
  });

  testWidgets('a tick rebuilds only its own row', (tester) async {
    await start(tester, storeWithHoldings(sampleHoldings));
    final untouched = tester.widget<Text>(byKey('ltp-RELIANCE'));

    // Too small a move to change the order.
    await market.tick(tester, 'INFY', 5);

    expect(textOf(tester, 'ltp-INFY'), '₹1,548.80');
    expect(tester.widget<Text>(byKey('ltp-RELIANCE')), same(untouched));
  });

  testWidgets('the sort menu reorders and is kept across tabs', (tester) async {
    await start(tester, storeWithHoldings(sampleHoldings));
    expect(textOf(tester, 'holdings-sort-label'), 'Sort: Highest P&L');

    Future<void> choose(String label) async {
      await tap(tester, byKey('holdings-sort'));
      await tap(tester, find.text(label));
    }

    await choose('Lowest P&L');
    expect(shownOrder(tester), ['TCS', 'INFY', 'RELIANCE']);
    await choose('Value: high to low');
    expect(shownOrder(tester), ['RELIANCE', 'TCS', 'INFY']);
    await choose('Value: low to high');
    expect(shownOrder(tester), ['INFY', 'TCS', 'RELIANCE']);
    await choose('Symbol A–Z');
    expect(shownOrder(tester), ['INFY', 'RELIANCE', 'TCS']);

    await openTab(tester, 'Market');
    await openTab(tester, 'Holdings');

    expect(textOf(tester, 'holdings-sort-label'), 'Sort: Symbol A–Z');
    expect(shownOrder(tester), ['INFY', 'RELIANCE', 'TCS']);
  });

  testWidgets('an empty portfolio leads to Market', (tester) async {
    await start(tester, InMemoryStore());

    expect(find.text('No stocks held'), findsOneWidget);
    expect(byKey('portfolio-pnl'), findsNothing);
    expect(byKey('holdings-sort'), findsNothing);

    await tap(tester, byKey('go-to-market'));

    expect(byKey('screen-market'), findsOneWidget);
  });

  testWidgets('a row and its buttons open the right ticket', (tester) async {
    await start(tester, storeWithHoldings(sampleHoldings));

    await tap(tester, rowOf('TCS'));
    expect(byKey('screen-ticket'), findsOneWidget);
    expect(find.text('Buy TCS'), findsWidgets);
    await tap(tester, find.byType(BackButton));

    await tap(tester, byKey('sell-TCS'));
    expect(find.text('Sell TCS'), findsWidgets);
    expect(textOf(tester, 'ticket-available'), '2 shares');
    await tap(tester, find.byType(BackButton));

    await tap(tester, byKey('buy-INFY'));
    expect(find.text('Buy INFY'), findsWidgets);
  });

  testWidgets('trades from Holdings update it and survive a restart', (
    tester,
  ) async {
    final store = storeWithHoldings(sampleHoldings);
    await start(tester, store);

    Future<void> submit(String button, String quantity) async {
      await tap(tester, byKey(button));
      await tester.enterText(byKey('quantity-field'), quantity);
      await tester.pumpAndSettle();
      await tap(tester, byKey('submit-order'));
      await tap(tester, find.text('View Holdings'));
    }

    await submit('buy-TCS', '1');
    expect(textOf(tester, 'qty-TCS'), '3');
    expect(textOf(tester, 'avg-TCS'), '₹3,173.33');

    await submit('sell-TCS', '1');
    expect(textOf(tester, 'qty-TCS'), '2');
    expect(textOf(tester, 'avg-TCS'), '₹3,173.33');

    await submit('sell-TCS', '2');
    expect(rowOf('TCS'), findsNothing);
    expect(textOf(tester, 'portfolio-count'), '2');

    // Only cost data is saved for a holding, never a live price.
    final saved = jsonDecode(
      store.values[TradingAccountRepository.storageKey]!,
    ) as Map<String, Object?>;
    for (final holding in saved['holdings']! as List<Object?>) {
      expect(
        (holding! as Map<String, Object?>).keys,
        unorderedEquals(['symbol', 'quantity', 'investedPaise']),
      );
    }

    await market.tick(tester, 'INFY', 10000);
    await start(tester, store);

    expect(rowOf('TCS'), findsNothing);
    expect(textOf(tester, 'avg-INFY'), '₹1,500.00');
    // The new feed's price, not the one seen before the restart.
    expect(textOf(tester, 'ltp-INFY'), '₹1,548.75');
  });

  testWidgets('stays correct with ten holdings in stress mode', (tester) async {
    useScreenSize(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var now = DateTime(2026);
    final service = MockMarketDataService(
      mode: MarketFeedMode.stress,
      simulator: FakePriceSimulator(),
      clock: () => now,
    );
    addTearDown(service.dispose);
    await pumpApp(
      tester,
      storeWithHoldings({
        for (final stock in StockMaster.all)
          stock.symbol: (1, stock.initialPrice.paise),
      }),
      service,
    );

    service.start();
    for (var i = 0; i < 150; i++) {
      now = now.add(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
    }
    service.stop();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(textOf(tester, 'portfolio-count'), '10');
    final value = StockMaster.all.fold<int>(
      0,
      (total, stock) =>
          total + service.latest(stock.symbol).currentPriceInPaise,
    );
    final cost = StockMaster.all.fold<int>(
      0,
      (total, stock) => total + stock.initialPrice.paise,
    );
    expect(value, greaterThan(cost));
    expect(
      textOf(tester, 'portfolio-pnl'),
      formatInr(Money.fromPaise(value - cost), showPlus: true),
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
