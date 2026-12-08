import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/data/datasources/key_value_store.dart';
import 'package:trading_app_021/data/repositories/trading_account_repository.dart';
import 'package:trading_app_021/data/services/order_executor.dart';
import 'package:trading_app_021/models/order/trade_order.dart';
import 'package:trading_app_021/models/wallet/trading_account.dart';
import 'package:trading_app_021/providers/market_providers.dart';
import 'package:trading_app_021/providers/storage_providers.dart';
import 'package:trading_app_021/providers/trading_account_providers.dart';

import '../helpers/in_memory_store.dart';
import '../helpers/market_test_harness.dart';

/// Keeps the first value written but reports failure, as a cache can when the
/// disk write fails.
class _CacheThenFailStore extends InMemoryStore {
  bool failNext = false;

  @override
  Future<void> setString(String key, String value) async {
    await super.setString(key, value);
    if (failNext) {
      failNext = false;
      throw StateError('disk full');
    }
  }
}

void main() {
  const reliance = 142550;
  const start = 10000000;

  late InMemoryStore store;
  late ControlledMarket market;
  late DateTime now;

  setUp(() {
    store = InMemoryStore();
    market = ControlledMarket();
    addTearDown(market.service.dispose);
    now = DateTime(2026, 12, 8, 10);
  });

  /// Each call is like a fresh app launch over the same storage.
  ProviderContainer launch([KeyValueStore? other]) {
    final container = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(other ?? store),
        marketDataServiceProvider.overrideWithValue(market.service),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  TradingAccount accountOf(ProviderContainer c) =>
      c.read(tradingAccountProvider).account;

  Future<OrderResult> place(
    ProviderContainer c,
    OrderSide side,
    int quantity, [
    String symbol = 'RELIANCE',
  ]) =>
      c
          .read(tradingAccountProvider.notifier)
          .placeOrder(symbol: symbol, side: side, quantity: quantity);

  void move(int delta) {
    market.simulator.deltaInPaise = delta;
    market.service.emitTick('RELIANCE');
  }

  test('a new account starts with one lakh rupees', () {
    final app = launch();

    expect(accountOf(app).balance.paise, start);
    expect(accountOf(app).holdings, isEmpty);
    expect(accountOf(app).orders, isEmpty);
    expect(app.read(tradingAccountProvider).notice, isNull);
  });

  test('balance, holdings and history survive a restart', () async {
    final first = launch();
    await place(first, OrderSide.buy, 10);
    now = now.add(const Duration(minutes: 1));
    move(100);
    await place(first, OrderSide.sell, 4);

    final restarted = accountOf(launch());

    expect(
      restarted.balance.paise,
      start - 10 * reliance + 4 * (reliance + 100),
    );
    expect(restarted.quantityOf('RELIANCE'), 6);
    expect(restarted.invested.paise, 6 * reliance);
    expect(
      restarted.orders.map((o) => o.side),
      [OrderSide.sell, OrderSide.buy],
    );
    expect(restarted.orders.first.executedAt, now);
    expect(restarted.orders.first.executionPrice.paise, reliance + 100);
    expect(store.values.keys, [TradingAccountRepository.storageKey]);
  });

  test('execution uses the price at submission, not an earlier one', () async {
    final app = launch();
    final seen = app.read(marketRepositoryProvider).latest('RELIANCE');
    move(500);

    final result = await place(app, OrderSide.buy, 2) as OrderAccepted;

    expect(seen.currentPriceInPaise, reliance);
    expect(result.order.executionPrice.paise, reliance + 500);
    expect(result.order.total.paise, 2 * (reliance + 500));
  });

  test('recorded prices do not change when the market moves', () async {
    final app = launch();
    await place(app, OrderSide.buy, 1);

    move(500);

    expect(accountOf(app).orders.single.executionPrice.paise, reliance);
  });

  test('rejected orders change and save nothing', () async {
    final app = launch();

    final results = [
      await place(app, OrderSide.buy, 1000),
      await place(app, OrderSide.sell, 1),
      await place(app, OrderSide.buy, 0),
      await place(app, OrderSide.buy, 1, 'UNKNOWN'),
    ];

    expect(
      results.map((r) => (r as OrderRejected).error),
      [
        OrderError.insufficientFunds,
        OrderError.insufficientHoldings,
        OrderError.invalidQuantity,
        OrderError.unknownStock,
      ],
    );
    expect(accountOf(app).balance.paise, start);
    expect(accountOf(app).orders, isEmpty);
    expect(store.writes, 0);
  });

  test('a failed save leaves the account as it was', () async {
    final app = launch();
    await place(app, OrderSide.buy, 1);
    final before = accountOf(app);
    store.failWrites = true;

    final result = await place(app, OrderSide.buy, 1);

    expect((result as OrderRejected).error, OrderError.saveFailed);
    expect(accountOf(app), same(before));
    expect(accountOf(launch()).orders, hasLength(1));
  });

  test('a save that half succeeds is rolled back', () async {
    final flaky = _CacheThenFailStore();
    final app = launch(flaky);
    flaky.failNext = true;

    final result = await place(app, OrderSide.buy, 1);

    expect((result as OrderRejected).error, OrderError.saveFailed);
    final restarted = accountOf(launch(flaky));
    expect(restarted.balance.paise, start);
    expect(restarted.orders, isEmpty);
    expect(restarted.holdings, isEmpty);
  });

  test('a second order is refused while one is being saved', () async {
    store.delays.add(const Duration(milliseconds: 20));
    final app = launch();

    final first = place(app, OrderSide.buy, 1);
    final second = place(app, OrderSide.buy, 1);

    expect(
      (await second as OrderRejected).error,
      OrderError.alreadyProcessing,
    );
    expect(await first, isA<OrderAccepted>());
    expect(accountOf(app).orders, hasLength(1));
  });

  test('orders placed in the same instant get different ids', () async {
    final app = launch();

    await place(app, OrderSide.buy, 1);
    await place(app, OrderSide.buy, 1);

    expect(accountOf(app).orders.map((o) => o.id).toSet(), hasLength(2));
  });

  test('unreadable data is reported and backed up before replacing', () async {
    store = InMemoryStore({TradingAccountRepository.storageKey: '{broken'});
    final app = launch();

    expect(accountOf(app).balance.paise, start);
    expect(app.read(tradingAccountProvider).notice, isNotNull);
    expect(store.writes, 0);

    await place(app, OrderSide.buy, 1);

    expect(store.values[TradingAccountRepository.backupKey], '{broken');
    expect(accountOf(launch()).orders, hasLength(1));
  });

  test('one bad history entry does not lose the wallet or holdings', () {
    store = InMemoryStore({
      TradingAccountRepository.storageKey:
          '{"version":1,"balancePaise":5000,'
              '"holdings":[{"symbol":"TCS","quantity":2,"investedPaise":900}],'
              '"orders":[{"id":"bad"}]}',
    });
    final app = launch();

    expect(accountOf(app).balance.paise, 5000);
    expect(accountOf(app).quantityOf('TCS'), 2);
    expect(accountOf(app).orders, isEmpty);
    expect(app.read(tradingAccountProvider).notice, isNotNull);
  });

  test('unavailable storage refuses orders', () async {
    final app = launch(const UnavailableStore());

    final result = await place(app, OrderSide.buy, 1);

    expect((result as OrderRejected).error, OrderError.saveFailed);
    expect(accountOf(app).balance.paise, start);
    expect(app.read(tradingAccountProvider).notice, isNotNull);
  });
}
