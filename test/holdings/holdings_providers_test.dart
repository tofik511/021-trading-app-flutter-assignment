import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/features/holdings/providers/holdings_providers.dart';
import 'package:trading_app_021/models/order/trade_order.dart';
import 'package:trading_app_021/providers/market_providers.dart';
import 'package:trading_app_021/providers/storage_providers.dart';
import 'package:trading_app_021/providers/trading_account_providers.dart';

import '../helpers/in_memory_store.dart';
import '../helpers/market_test_harness.dart';
import '../helpers/saved_account.dart';

void main() {
  late ControlledMarket market;

  setUp(() {
    market = ControlledMarket();
    addTearDown(market.service.dispose);
  });

  ProviderContainer launch(InMemoryStore store) {
    final container = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(store),
        marketDataServiceProvider.overrideWithValue(market.service),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> tick(String symbol, int delta) async {
    market.simulator.deltaInPaise = delta;
    market.service.emitTick(symbol);
    await Future<void>.delayed(Duration.zero);
  }

  test('totals follow held stocks and ignore the others', () async {
    final app = launch(storeWithHoldings(sampleHoldings));
    var notifications = 0;
    app.listen(portfolioSummaryProvider, (_, _) => notifications++);
    expect(app.read(portfolioSummaryProvider).marketValue.paise, 2669000);

    await tick('ITC', 100);
    expect(notifications, 0);

    await tick('INFY', 10000);
    expect(notifications, 1);
    expect(app.read(portfolioSummaryProvider).marketValue.paise, 2709000);
    expect(app.read(portfolioSummaryProvider).profitAndLoss.paise, 69000);
  });

  test('the order follows prices, at most once per interval', () async {
    final app = launch(storeWithHoldings(sampleHoldings));
    app.listen(holdingsOrderProvider, (_, _) {});
    List<String> order() => app.read(holdingsOrderProvider);
    expect(order(), ['RELIANCE', 'INFY', 'TCS']);

    await tick('INFY', 10000);
    expect(order(), ['INFY', 'RELIANCE', 'TCS']);

    // Within the interval the order holds still.
    await tick('TCS', 100000);
    expect(order(), ['INFY', 'RELIANCE', 'TCS']);

    // The next tick of any stock applies the pending change.
    market.now = market.now.add(HoldingsOrderNotifier.resortInterval);
    await tick('ITC', 5);
    expect(order(), ['TCS', 'INFY', 'RELIANCE']);
  });

  test('buy, buy more, part sell, full sell and restart', () async {
    final store = InMemoryStore();
    final app = launch(store);
    Future<void> place(OrderSide side, int quantity) => app
        .read(tradingAccountProvider.notifier)
        .placeOrder(symbol: 'RELIANCE', side: side, quantity: quantity);

    await place(OrderSide.buy, 10);
    expect(app.read(holdingsProvider)['RELIANCE']!.quantity, 10);

    await tick('RELIANCE', 450);
    await place(OrderSide.buy, 10);
    expect(app.read(holdingsProvider)['RELIANCE']!.averagePrice.paise, 142775);

    await place(OrderSide.sell, 5);
    final restored = launch(store).read(holdingsProvider)['RELIANCE']!;
    expect(restored.quantity, 15);
    expect(restored.averagePrice.paise, 142775);

    await place(OrderSide.sell, 15);
    expect(app.read(holdingsProvider), isEmpty);
    expect(launch(store).read(holdingsProvider), isEmpty);
  });
}
