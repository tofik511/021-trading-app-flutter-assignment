import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/data/services/mock_market_data_service.dart';
import 'package:trading_app_021/models/market/stock_price.dart';
import 'package:trading_app_021/providers/market_providers.dart';

import '../helpers/fake_price_simulator.dart';

void main() {
  testWidgets('the feed reports a failed tick and then recovers', (
    tester,
  ) async {
    final simulator = FakePriceSimulator()..shouldFail = true;
    final service = MockMarketDataService(simulator: simulator);
    final errors = <Object>[];
    final ticks = <StockPrice>[];
    service.ticks.listen(ticks.add, onError: errors.add);
    final container = ProviderContainer(
      overrides: [marketDataServiceProvider.overrideWithValue(service)],
    );
    container.listen(stockPriceProvider('RELIANCE'), (_, _) {});
    final initial = service.latest('RELIANCE');
    service.start();

    await tester.pump(const Duration(seconds: 2));
    expect(errors, hasLength(10));
    expect(ticks, isEmpty);
    expect(service.isRunning, isTrue);
    expect(container.read(stockPriceProvider('RELIANCE')), same(initial));

    simulator.shouldFail = false;
    await tester.pump(const Duration(seconds: 2));
    expect(errors, hasLength(10));
    expect(ticks, hasLength(10));
    expect(
      container.read(stockPriceProvider('RELIANCE')).currentPriceInPaise,
      initial.currentPriceInPaise + 5,
    );

    container.dispose();
    service.dispose();
  });
}
