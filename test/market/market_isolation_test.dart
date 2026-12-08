import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/stock_master.dart';
import 'package:trading_app_021/data/services/mock_market_data_service.dart';
import 'package:trading_app_021/providers/market_providers.dart';

import '../helpers/fake_price_simulator.dart';

void main() {
  late MockMarketDataService service;
  late ProviderContainer container;

  setUp(() {
    service = MockMarketDataService(simulator: FakePriceSimulator());
    container = ProviderContainer(
      overrides: [marketDataServiceProvider.overrideWithValue(service)],
    );
  });

  tearDown(() {
    container.dispose();
    service.dispose();
  });

  test('a tick notifies only its own provider, for all ten stocks', () async {
    final notifications = <String, int>{};
    for (final stock in StockMaster.all) {
      notifications[stock.symbol] = 0;
      container.listen(stockPriceProvider(stock.symbol), (_, _) {
        notifications[stock.symbol] = notifications[stock.symbol]! + 1;
      });
    }

    for (final stock in StockMaster.all) {
      notifications.updateAll((_, _) => 0);

      service.emitTick(stock.symbol);
      await Future<void>.delayed(Duration.zero);

      expect(notifications, {
        for (final other in StockMaster.all)
          other.symbol: other.symbol == stock.symbol ? 1 : 0,
      });
    }
  });

  test('closing the last watcher leaves no feed subscription', () async {
    expect(service.hasListeners, isFalse);

    final first = container.listen(stockPriceProvider('LT'), (_, _) {});
    final second = container.listen(stockPriceProvider('LT'), (_, _) {});
    expect(service.hasListeners, isTrue);

    first.close();
    await container.pump();
    expect(service.hasListeners, isTrue);

    second.close();
    await container.pump();
    expect(service.hasListeners, isFalse);
  });

  test('a provider created after ticks starts at the latest price', () {
    service
      ..emitTick('AXISBANK')
      ..emitTick('AXISBANK');

    expect(
      container.read(stockPriceProvider('AXISBANK')),
      same(service.latest('AXISBANK')),
    );
  });
}
