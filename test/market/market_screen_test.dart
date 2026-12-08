import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/app.dart';
import 'package:trading_app_021/core/constants/market_config.dart';
import 'package:trading_app_021/core/constants/stock_master.dart';
import 'package:trading_app_021/core/theme/app_colors.dart';
import 'package:trading_app_021/core/utils/formatters.dart';
import 'package:trading_app_021/core/widgets/price_flash.dart';
import 'package:trading_app_021/core/widgets/stock_price_row.dart';
import 'package:trading_app_021/data/services/mock_market_data_service.dart';
import 'package:trading_app_021/features/market/presentation/market_screen.dart';
import 'package:trading_app_021/providers/market_providers.dart';
import 'package:trading_app_021/providers/storage_providers.dart';

import '../helpers/in_memory_store.dart';
import '../helpers/market_test_harness.dart';

void main() {
  const tall = Size(800, 1600);

  Color flashColor(WidgetTester tester, String symbol) {
    final box = tester.widget<ColoredBox>(
      inRow(
        symbol,
        find.descendant(
          of: find.byType(PriceFlash),
          matching: find.byType(ColoredBox),
        ),
      ).first,
    );
    return box.color;
  }

  Color? arrowColor(WidgetTester tester, String symbol, IconData icon) =>
      tester.widget<Icon>(inRow(symbol, find.byIcon(icon))).color;

  testWidgets('shows all ten stocks with initial prices', (tester) async {
    useScreenSize(tester, tall);
    final market = ControlledMarket();
    addTearDown(market.service.dispose);
    await tester.pumpWidget(marketApp(market.service));

    expect(find.text('021 Trading'), findsOneWidget);
    expect(find.text('SIMULATED MARKET'), findsOneWidget);
    expect(find.text('10 stocks tracked'), findsOneWidget);
    expect(find.text('6 up · 4 down · 0 flat'), findsOneWidget);
    expect(find.byType(StockPriceRow), findsNWidgets(10));
    for (final stock in StockMaster.all) {
      expect(inRow(stock.symbol, find.text(stock.symbol)), findsWidgets);
      expect(
        inRow(stock.symbol, find.text(formatInr(stock.initialPrice))),
        findsOneWidget,
      );
    }
    expect(inRow('RELIANCE', find.text('Reliance Industries')), findsOneWidget);
    expect(inRow('RELIANCE', find.text('+₹7.20 (+0.51%)')), findsOneWidget);
  });

  testWidgets('an up tick updates the row and shows green', (tester) async {
    useScreenSize(tester, tall);
    final market = ControlledMarket();
    addTearDown(market.service.dispose);
    await tester.pumpWidget(marketApp(market.service));
    expect(flashColor(tester, 'RELIANCE').a, 0);

    await market.tick(tester, 'RELIANCE', 100);

    expect(inRow('RELIANCE', find.text('₹1,426.50')), findsOneWidget);
    expect(inRow('RELIANCE', find.text('+₹8.20 (+0.58%)')), findsOneWidget);
    expect(
      arrowColor(tester, 'RELIANCE', Icons.arrow_drop_up),
      AppColors.gain,
    );
    final flash = flashColor(tester, 'RELIANCE');
    expect(flash.a, greaterThan(0));
    expect(flash.withValues(alpha: 1), AppColors.gain);

    await tester.pumpAndSettle();
    expect(flashColor(tester, 'RELIANCE').a, 0);
  });

  testWidgets('a later down tick replaces the green flash with red', (
    tester,
  ) async {
    useScreenSize(tester, tall);
    final market = ControlledMarket();
    addTearDown(market.service.dispose);
    await tester.pumpWidget(marketApp(market.service));

    await market.tick(tester, 'TCS', 100);
    await tester.pump(const Duration(milliseconds: 50));
    await market.tick(tester, 'TCS', -200);

    expect(arrowColor(tester, 'TCS', Icons.arrow_drop_down), AppColors.loss);
    expect(flashColor(tester, 'TCS').withValues(alpha: 1), AppColors.loss);

    // A tick with no movement is neutral at once.
    await market.tick(tester, 'TCS', 0);
    expect(inRow('TCS', find.byIcon(Icons.remove)), findsOneWidget);
    expect(flashColor(tester, 'TCS').a, 0);
  });

  testWidgets('a tick rebuilds only its own row, not the screen', (
    tester,
  ) async {
    useScreenSize(tester, tall);
    final market = ControlledMarket();
    addTearDown(market.service.dispose);
    await tester.pumpWidget(marketApp(market.service));

    final rebuilt = <String>[];
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      final widget = element.widget;
      if (widget is StockPriceRow) rebuilt.add(widget.symbol);
      if (widget is MarketScreen) rebuilt.add('screen');
    };
    await market.tick(tester, 'INFY', 5);
    debugOnRebuildDirtyWidget = null;

    expect(rebuilt, ['INFY']);
  });

  testWidgets('feed settings switch the one shared service', (tester) async {
    useScreenSize(tester, tall);
    final market = ControlledMarket();
    addTearDown(market.service.dispose);
    await tester.pumpWidget(marketApp(market.service));
    expect(find.text('Normal feed · 10 ticks/s'), findsOneWidget);

    await tester.tap(find.byTooltip('Feed settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stress'));
    await tester.pumpAndSettle();

    expect(market.service.mode, MarketFeedMode.stress);
    expect(
      tester.widget<Text>(find.byKey(const Key('sheet-feed-rate'))).data,
      'Stress feed · 62.5 ticks/s',
    );
  });

  testWidgets('stays correct while the stress feed runs', (tester) async {
    useScreenSize(tester, tall);
    final service = MockMarketDataService(mode: MarketFeedMode.stress);
    var ticks = 0;
    service.ticks.listen((_) => ticks++);
    await tester.pumpWidget(marketApp(service));
    service.start();

    // Two seconds of 16 ms frames on the fake clock.
    for (var frame = 0; frame < 125; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    service.stop();
    await tester.pump();
    await tester.pump();

    expect(ticks, greaterThanOrEqualTo(100));
    expect(tester.takeException(), isNull);
    for (final stock in StockMaster.all) {
      final latest = service.latest(stock.symbol).currentPrice;
      expect(
        inRow(stock.symbol, find.text(formatInr(latest))),
        findsOneWidget,
        reason: stock.symbol,
      );
    }

    await tester.pumpWidget(const SizedBox());
    service.dispose();
  });

  testWidgets('shows the latest price after returning to the tab', (
    tester,
  ) async {
    useScreenSize(tester, tall);
    final market = ControlledMarket();
    addTearDown(market.service.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketDataServiceProvider.overrideWithValue(market.service),
          keyValueStoreProvider.overrideWithValue(InMemoryStore()),
        ],
        child: const TradingApp(),
      ),
    );

    Future<void> openTab(String label) async {
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await tester.pumpAndSettle();
    }

    await openTab('Watchlist');
    await market.tick(tester, 'SBIN', 500);
    await openTab('Market');

    expect(inRow('SBIN', find.text('₹957.30')), findsOneWidget);
  });

  testWidgets('fits a small phone with large text without overflow', (
    tester,
  ) async {
    useScreenSize(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final market = ControlledMarket();
    addTearDown(market.service.dispose);

    await tester.pumpWidget(marketApp(market.service));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(StockPriceRow), findsWidgets);
  });
}
