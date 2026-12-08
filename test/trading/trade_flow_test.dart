import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/app.dart';
import 'package:trading_app_021/core/routing/app_router.dart';
import 'package:trading_app_021/core/routing/app_routes.dart';
import 'package:trading_app_021/data/services/order_executor.dart';
import 'package:trading_app_021/models/order/trade_order.dart';
import 'package:trading_app_021/models/wallet/trading_account.dart';
import 'package:trading_app_021/providers/market_providers.dart';
import 'package:trading_app_021/providers/storage_providers.dart';
import 'package:trading_app_021/providers/trading_account_providers.dart';

import '../helpers/in_memory_store.dart';
import '../helpers/market_test_harness.dart';

void main() {
  late ControlledMarket market;
  late InMemoryStore store;

  Future<void> startApp(WidgetTester tester, [InMemoryStore? saved]) async {
    useScreenSize(tester, const Size(500, 1200));
    market = ControlledMarket();
    addTearDown(market.service.dispose);
    store = saved ?? InMemoryStore();
    await tester.pumpWidget(
      ProviderScope(
        // A new key makes a second call behave like an app restart.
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

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(TradingApp)));

  TradingAccount accountOf(WidgetTester tester) =>
      containerOf(tester).read(tradingAccountProvider).account;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openTicket(WidgetTester tester, [String symbol = 'RELIANCE']) =>
      tap(tester, rowOf(symbol));

  Future<void> enterQuantity(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('quantity-field')), text);
    await tester.pumpAndSettle();
  }

  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  bool canSubmit(WidgetTester tester) => tester
      .widget<FilledButton>(find.byKey(const Key('submit-order')))
      .enabled;

  final submit = find.byKey(const Key('submit-order'));
  final confirmation = find.byKey(const Key('screen-confirmation'));

  testWidgets('a market row opens a buy ticket for that stock', (tester) async {
    await startApp(tester);

    await openTicket(tester, 'INFY');

    expect(find.text('Buy INFY'), findsWidgets);
    expect(find.text('Infosys'), findsOneWidget);
    expect(textOf(tester, 'ticket-ltp'), '₹1,548.75');
    expect(textOf(tester, 'ticket-available'), '₹1,00,000.00');
    expect(textOf(tester, 'estimated-value'), '—');
    expect(canSubmit(tester), isFalse);
  });

  testWidgets('Sell can be selected, or requested by the route', (tester) async {
    await startApp(tester);
    await openTicket(tester);

    await tap(tester, find.byKey(const Key('side-sell')));
    expect(find.text('Sell RELIANCE'), findsWidgets);
    expect(textOf(tester, 'ticket-available'), '0 shares');

    containerOf(tester)
        .read(appRouterProvider)
        .push(AppRoutes.tradeFor('TCS', side: OrderSide.sell));
    await tester.pumpAndSettle();
    expect(find.text('Sell TCS'), findsWidgets);
  });

  testWidgets('invalid quantities show an inline reason', (tester) async {
    await startApp(tester);
    await openTicket(tester);

    const cases = {
      '1.5': 'Use whole numbers only.',
      '0': 'Quantity must be greater than zero.',
      '-2': 'Quantity must be greater than zero.',
    };
    for (final MapEntry(:key, :value) in cases.entries) {
      await enterQuantity(tester, key);
      expect(find.text(value), findsOneWidget, reason: key);
      expect(canSubmit(tester), isFalse, reason: key);
    }
    await enterQuantity(tester, '');
    expect(find.text('Enter a quantity.'), findsOneWidget);
  });

  testWidgets('the estimate follows quantity and live price', (tester) async {
    await startApp(tester);
    await openTicket(tester);

    await enterQuantity(tester, '10');
    expect(textOf(tester, 'estimated-value'), '₹14,255.00');

    await market.tick(tester, 'RELIANCE', 100);
    expect(textOf(tester, 'ticket-ltp'), '₹1,426.50');
    expect(textOf(tester, 'estimated-value'), '₹14,265.00');

    await enterQuantity(tester, '2');
    expect(textOf(tester, 'estimated-value'), '₹2,853.00');
  });

  testWidgets('insufficient balance and holdings are shown inline', (
    tester,
  ) async {
    await startApp(tester);
    await openTicket(tester);

    await enterQuantity(tester, '100');
    expect(
      textOf(tester, 'order-error'),
      OrderError.insufficientFunds.message,
    );
    expect(canSubmit(tester), isFalse);

    await tap(tester, find.byKey(const Key('side-sell')));
    expect(
      textOf(tester, 'order-error'),
      OrderError.insufficientHoldings.message,
    );
    expect(canSubmit(tester), isFalse);
  });

  testWidgets('a buy shows confirmation and appears in Orders', (tester) async {
    await startApp(tester);
    await openTicket(tester);
    await enterQuantity(tester, '10');

    await tap(tester, submit);

    expect(confirmation, findsOneWidget);
    expect(find.text('Buy order completed'), findsOneWidget);
    expect(find.text('Reliance Industries'), findsOneWidget);
    expect(find.text('₹1,425.50'), findsOneWidget);
    expect(find.text('₹14,255.00'), findsOneWidget);
    expect(find.text('₹85,745.00'), findsOneWidget);
    expect(find.text(accountOf(tester).orders.single.id), findsOneWidget);

    await tap(tester, find.text('View Orders'));

    expect(find.byKey(const Key('screen-orders')), findsOneWidget);
    expect(textOf(tester, 'wallet-balance'), '₹85,745.00');
    expect(textOf(tester, 'wallet-invested'), '₹14,255.00');
    expect(find.text('10 × ₹1,425.50'), findsOneWidget);
    expect(find.text('COMPLETED'), findsOneWidget);
  });

  testWidgets('executes at the newer price while the ticket shows the old one', (
    tester,
  ) async {
    await startApp(tester);
    await openTicket(tester);
    await enterQuantity(tester, '10');
    expect(textOf(tester, 'ticket-ltp'), '₹1,425.50');
    expect(textOf(tester, 'estimated-value'), '₹14,255.00');

    // The price moves, but no frame is drawn before the tap.
    market.simulator.deltaInPaise = 500;
    market.service.emitTick('RELIANCE');
    expect(textOf(tester, 'ticket-ltp'), '₹1,425.50');
    await tap(tester, submit);

    final account = accountOf(tester);
    expect(account.orders.single.executionPrice.paise, 143050);
    expect(account.orders.single.total.paise, 1430500);
    expect(account.balance.paise, 10000000 - 1430500);
    expect(account.holdings['RELIANCE']!.invested.paise, 1430500);
    expect(find.text('₹1,430.50'), findsOneWidget);
    expect(find.text('₹14,305.00'), findsOneWidget);
  });

  testWidgets('a price rise just before submit can make a buy unaffordable', (
    tester,
  ) async {
    await startApp(tester);
    await openTicket(tester);
    await enterQuantity(tester, '70'); // ₹99,785.00, within the balance
    expect(canSubmit(tester), isTrue);

    market.simulator.deltaInPaise = 5000;
    market.service.emitTick('RELIANCE');
    await tap(tester, submit);

    expect(confirmation, findsNothing);
    expect(
      textOf(tester, 'order-error'),
      OrderError.insufficientFunds.message,
    );
    expect(accountOf(tester).balance.paise, 10000000);
    expect(accountOf(tester).holdings, isEmpty);
    expect(accountOf(tester).orders, isEmpty);
    expect(store.writes, 0);
  });

  testWidgets('two taps before a redraw place one order', (tester) async {
    await startApp(tester);
    await openTicket(tester);
    await enterQuantity(tester, '1');
    store.delays.add(const Duration(milliseconds: 200));

    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(accountOf(tester).orders, hasLength(1));
    expect(store.writes, 1);
  });

  testWidgets('Orders stays usable on a short landscape screen', (tester) async {
    await startApp(tester, InMemoryStore({'trading_account.v1': '{broken'}));
    await tap(tester, find.widgetWithText(NavigationDestination, 'Orders'));
    useScreenSize(tester, const Size(568, 320));
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('No orders yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping twice while saving places one order', (tester) async {
    await startApp(tester);
    await openTicket(tester);
    await enterQuantity(tester, '1');
    store.delays.add(const Duration(milliseconds: 200));

    await tester.tap(submit);
    await tester.pump();
    expect(canSubmit(tester), isFalse);
    expect(confirmation, findsNothing);
    await tester.tap(submit, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(confirmation, findsOneWidget);
    expect(accountOf(tester).orders, hasLength(1));
  });

  testWidgets('a failed save shows an error and no confirmation', (
    tester,
  ) async {
    await startApp(tester);
    await openTicket(tester);
    await enterQuantity(tester, '1');
    store.failWrites = true;

    await tap(tester, submit);

    expect(confirmation, findsNothing);
    expect(textOf(tester, 'order-error'), OrderError.saveFailed.message);
    expect(accountOf(tester).orders, isEmpty);
    expect(canSubmit(tester), isTrue);
  });

  testWidgets('Orders shows an empty state before any trade', (tester) async {
    await startApp(tester);

    await tap(tester, find.widgetWithText(NavigationDestination, 'Orders'));

    expect(find.text('No orders yet'), findsOneWidget);
    expect(textOf(tester, 'wallet-balance'), '₹1,00,000.00');
  });

  testWidgets('saved history is shown after restart, newest first', (
    tester,
  ) async {
    await startApp(tester);
    final controller =
        containerOf(tester).read(tradingAccountProvider.notifier);
    await controller.placeOrder(
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: 2,
    );
    await controller.placeOrder(
      symbol: 'TCS',
      side: OrderSide.sell,
      quantity: 1,
    );

    await startApp(tester, store);
    await tap(tester, find.widgetWithText(NavigationDestination, 'Orders'));

    expect(find.text('1 × ₹3,120.00'), findsOneWidget);
    expect(find.text('2 × ₹3,120.00'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('SELL')).dy,
      lessThan(tester.getTopLeft(find.text('BUY')).dy),
    );
  });

  testWidgets('the ticket fits a small phone with large text', (tester) async {
    await startApp(tester);
    await openTicket(tester);
    useScreenSize(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await enterQuantity(tester, '100');

    expect(tester.takeException(), isNull);
  });
}
