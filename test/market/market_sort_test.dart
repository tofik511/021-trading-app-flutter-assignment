import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/stock_master.dart';
import 'package:trading_app_021/features/market/providers/market_sort.dart';

import '../helpers/market_test_harness.dart';

void main() {
  const byPrice = [
    'LT',
    'TCS',
    'BHARTIARTL',
    'INFY',
    'RELIANCE',
    'ICICIBANK',
    'AXISBANK',
    'HDFCBANK',
    'SBIN',
    'ITC',
  ];
  final master = [for (final stock in StockMaster.all) stock.symbol];

  test('sortSymbols orders by each option', () {
    final market = ControlledMarket();
    addTearDown(market.service.dispose);
    final prices = [for (final s in master) market.service.latest(s)];

    expect(sortSymbols(prices, MarketSort.master), master);
    expect(sortSymbols(prices, MarketSort.symbol), [...master]..sort());
    expect(sortSymbols(prices, MarketSort.highestPrice), byPrice);
    const gainers = [
      'INFY',
      'BHARTIARTL',
      'LT',
      'SBIN',
      'HDFCBANK',
      'RELIANCE',
      'AXISBANK',
      'ITC',
      'ICICIBANK',
      'TCS',
    ];
    expect(sortSymbols(prices, MarketSort.topGainers), gainers);
    expect(
      sortSymbols(prices, MarketSort.topLosers),
      gainers.reversed.toList(),
    );
  });

  /// Symbols as they appear on screen, top to bottom.
  List<String> shownOrder(WidgetTester tester) {
    double top(String symbol) => tester.getTopLeft(rowOf(symbol)).dy;
    return [...master]..sort((a, b) => top(a).compareTo(top(b)));
  }

  Future<void> choose(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(ChoiceChip, label));
    await tester.pumpAndSettle();
  }

  testWidgets('chips reorder the list, starting in master order', (
    tester,
  ) async {
    useScreenSize(tester, const Size(800, 1600));
    final market = ControlledMarket();
    addTearDown(market.service.dispose);
    await tester.pumpWidget(marketApp(market.service));
    expect(shownOrder(tester), master);

    await choose(tester, 'Price');
    expect(shownOrder(tester), byPrice);

    await choose(tester, 'Symbol');
    expect(shownOrder(tester), [...master]..sort());

    await choose(tester, 'Default');
    expect(shownOrder(tester), master);
  });

  testWidgets('live reordering is throttled and keeps row identity', (
    tester,
  ) async {
    useScreenSize(tester, const Size(800, 1600));
    final market = ControlledMarket();
    addTearDown(market.service.dispose);
    await tester.pumpWidget(marketApp(market.service));
    await choose(tester, 'Price');
    final itcElement = tester.element(rowOf('ITC'));

    // ITC jumps above everything.
    await market.tick(tester, 'ITC', 400000);
    expect(shownOrder(tester).first, 'ITC');
    expect(tester.element(rowOf('ITC')), same(itcElement));

    // Within the same second the order is held, though the price updates.
    market.now = market.now.add(const Duration(milliseconds: 500));
    await market.tick(tester, 'ITC', -400000);
    expect(shownOrder(tester).first, 'ITC');
    expect(inRow('ITC', find.text('₹405.85')), findsOneWidget);

    market.now = market.now.add(const Duration(milliseconds: 600));
    await market.tick(tester, 'LT', 0);
    expect(shownOrder(tester), byPrice);
    expect(tester.element(rowOf('ITC')), same(itcElement));
  });
}
