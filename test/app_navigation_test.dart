import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/app.dart';

void main() {
  testWidgets('starts on Market and switches between all four tabs', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: TradingApp()));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const Key('screen-market')), findsOneWidget);

    const tabs = {
      'Watchlist': 'screen-watchlist',
      'Orders': 'screen-orders',
      'Holdings': 'screen-holdings',
      'Market': 'screen-market',
    };
    for (final entry in tabs.entries) {
      await tester.tap(find.widgetWithText(NavigationDestination, entry.key));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(Key(entry.value)), findsOneWidget);
    }
  });
}
