import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:trading_app_021/app.dart';
import 'package:trading_app_021/data/datasources/key_value_store.dart';
import 'package:trading_app_021/data/services/order_executor.dart';
import 'package:trading_app_021/models/order/trade_order.dart';
import 'package:trading_app_021/models/wallet/trading_account.dart';
import 'package:trading_app_021/providers/market_providers.dart';
import 'package:trading_app_021/providers/storage_providers.dart';
import 'package:trading_app_021/providers/trading_account_providers.dart';

import '../helpers/market_test_harness.dart';

/// End-to-end journeys through the real UI and the real SharedPreferences
/// store (with an in-memory backend), at controlled prices.
void main() {
  late ControlledMarket market;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  /// Opens storage again and builds a new app, like a restart.
  Future<void> launch(WidgetTester tester) async {
    useScreenSize(tester, const Size(500, 1200));
    market = ControlledMarket();
    addTearDown(market.service.dispose);
    final store = await SharedPreferencesStore.open();
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          marketDataServiceProvider.overrideWithValue(market.service),
          keyValueStoreProvider.overrideWithValue(store),
        ],
        child: const TradingApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  TradingAccount accountOf(WidgetTester tester) => ProviderScope.containerOf(
        tester.element(find.byType(TradingApp)),
      ).read(tradingAccountProvider).account;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Opens the RELIANCE ticket from Market and fills it in.
  Future<void> fillTicket(
    WidgetTester tester,
    OrderSide side,
    String quantity,
  ) async {
    await tap(tester, rowOf('RELIANCE'));
    await tap(tester, find.byKey(Key('side-${side.name}')));
    await tester.enterText(find.byKey(const Key('quantity-field')), quantity);
    await tester.pumpAndSettle();
  }

  Future<void> trade(WidgetTester tester, OrderSide side, int quantity) async {
    await fillTicket(tester, side, '$quantity');
    await tap(tester, find.byKey(const Key('submit-order')));
    expect(find.byKey(const Key('screen-confirmation')), findsOneWidget);
    await tap(tester, find.text('Back to Market'));
  }

  testWidgets('buy, buy again, partial sell, full sell and restarts', (
    tester,
  ) async {
    // A: a new account.
    await launch(tester);
    expect(accountOf(tester).balance.paise, 10000000);
    await launch(tester);
    expect(accountOf(tester).balance.paise, 10000000);

    // B: buy 10 at ₹1,425.50.
    await trade(tester, OrderSide.buy, 10);
    var account = accountOf(tester);
    expect(account.balance.paise, 10000000 - 1425500);
    expect(account.quantityOf('RELIANCE'), 10);
    expect(account.holdings['RELIANCE']!.averagePrice.paise, 142550);
    expect(account.orders.single.side, OrderSide.buy);
    expect(account.orders.single.status, OrderStatus.completed);

    // C: buy 10 more at ₹1,430.00. Average ₹1,427.75.
    await market.tick(tester, 'RELIANCE', 450);
    await trade(tester, OrderSide.buy, 10);
    account = accountOf(tester);
    expect(account.balance.paise, 10000000 - 1425500 - 1430000);
    expect(account.quantityOf('RELIANCE'), 20);
    expect(account.holdings['RELIANCE']!.averagePrice.paise, 142775);

    // D: sell 5 at ₹1,432.00. The average does not change.
    await market.tick(tester, 'RELIANCE', 200);
    await trade(tester, OrderSide.sell, 5);
    account = accountOf(tester);
    expect(account.balance.paise, 7144500 + 5 * 143200);
    expect(account.quantityOf('RELIANCE'), 15);
    expect(account.holdings['RELIANCE']!.averagePrice.paise, 142775);
    expect(account.orders.first.side, OrderSide.sell);

    // I: restart. The new feed is back at its initial price, but history keeps
    // the executed prices.
    await launch(tester);
    account = accountOf(tester);
    expect(account.balance.paise, 7860500);
    expect(account.quantityOf('RELIANCE'), 15);
    expect(account.holdings['RELIANCE']!.averagePrice.paise, 142775);
    expect(
      account.orders.map((o) => o.executionPrice.paise),
      [143200, 143000, 142550],
    );

    // E: sell the other 15 at ₹1,425.50.
    await trade(tester, OrderSide.sell, 15);
    account = accountOf(tester);
    expect(account.balance.paise, 7860500 + 15 * 142550);
    expect(account.holdings, isEmpty);
    expect(account.orders, hasLength(4));

    await launch(tester);
    account = accountOf(tester);
    expect(account.balance.paise, 9998750);
    expect(account.holdings, isEmpty);
    expect(account.orders, hasLength(4));
  });

  testWidgets('rejected orders change nothing, even after a restart', (
    tester,
  ) async {
    await launch(tester);
    await trade(tester, OrderSide.buy, 2);
    final balance = accountOf(tester).balance;

    // F, G and H: each is refused with a message and a disabled button.
    final attempts = [
      (OrderSide.buy, '1000', OrderError.insufficientFunds.message),
      (OrderSide.sell, '3', OrderError.insufficientHoldings.message),
      (OrderSide.buy, '0', 'Quantity must be greater than zero.'),
      (OrderSide.buy, '-1', 'Quantity must be greater than zero.'),
      (OrderSide.buy, '2.5', 'Use whole numbers only.'),
      (OrderSide.buy, 'ten', 'Use whole numbers only.'),
    ];
    for (final (side, quantity, message) in attempts) {
      await fillTicket(tester, side, quantity);
      expect(find.text(message), findsOneWidget, reason: quantity);
      await tap(tester, find.byKey(const Key('submit-order')));
      expect(find.byKey(const Key('screen-ticket')), findsOneWidget);
      await tap(tester, find.byType(BackButton));
    }

    // H: an empty field cannot be submitted either.
    await fillTicket(tester, OrderSide.buy, '');
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('submit-order')))
          .enabled,
      isFalse,
    );
    await tap(tester, find.byType(BackButton));

    await launch(tester);
    final account = accountOf(tester);
    expect(account.balance, balance);
    expect(account.quantityOf('RELIANCE'), 2);
    expect(account.orders, hasLength(1));
  });
}
