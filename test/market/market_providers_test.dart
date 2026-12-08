import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/data/services/mock_market_data_service.dart';
import 'package:trading_app_021/providers/market_providers.dart';

import '../helpers/fake_price_simulator.dart';

/// Records which providers Riverpod has disposed.
final class _DisposeRecorder extends ProviderObserver {
  final List<Object> disposed = [];

  @override
  void didDisposeProvider(ProviderObserverContext context) =>
      disposed.add(context.provider);
}

void main() {
  MockMarketDataService createService() =>
      MockMarketDataService(simulator: FakePriceSimulator());

  /// Shows one symbol's price and records every build.
  Widget priceProbe(String id, String symbol, Map<String, List<int>> builds) {
    return Consumer(
      builder: (context, ref, _) {
        final price = ref.watch(stockPriceProvider(symbol));
        builds.putIfAbsent(id, () => []).add(price.currentPriceInPaise);
        return const SizedBox();
      },
    );
  }

  Future<void> settleTick(WidgetTester tester) async {
    await tester.pump(); // deliver the stream event
    await tester.pump(); // rebuild
  }

  testWidgets('only watchers of the ticked symbol rebuild', (tester) async {
    final service = createService();
    final builds = <String, List<int>>{};
    await tester.pumpWidget(
      ProviderScope(
        overrides: [marketDataServiceProvider.overrideWithValue(service)],
        child: Column(
          children: [
            priceProbe('reliance-a', 'RELIANCE', builds),
            priceProbe('reliance-b', 'RELIANCE', builds),
            priceProbe('tcs', 'TCS', builds),
          ],
        ),
      ),
    );

    service.emitTick('RELIANCE');
    await settleTick(tester);

    expect(builds['reliance-a'], [142550, 142555]);
    expect(builds['reliance-b'], builds['reliance-a']);
    expect(builds['tcs'], [312000]);

    service.dispose();
  });

  testWidgets('a hidden watcher shows the latest price when visible again', (
    tester,
  ) async {
    final service = createService();
    final builds = <String, List<int>>{};
    final visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);
    final probe = priceProbe('tcs', 'TCS', builds);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [marketDataServiceProvider.overrideWithValue(service)],
        child: ValueListenableBuilder<bool>(
          valueListenable: visible,
          // TickerMode is how hidden tabs are paused by Riverpod.
          builder: (context, enabled, child) =>
              TickerMode(enabled: enabled, child: child!),
          child: probe,
        ),
      ),
    );

    visible.value = false;
    await tester.pump();
    service
      ..emitTick('TCS')
      ..emitTick('TCS');
    await settleTick(tester);

    visible.value = true;
    await settleTick(tester);

    expect(builds['tcs']!.last, 312010);

    service.dispose();
  });

  test('each symbol has its own state, all from one service', () async {
    final service = createService();
    final container = ProviderContainer(
      overrides: [marketDataServiceProvider.overrideWithValue(service)],
    );
    addTearDown(service.dispose);
    addTearDown(container.dispose);

    container.listen(stockPriceProvider('INFY'), (_, _) {});
    container.listen(stockPriceProvider('SBIN'), (_, _) {});
    final sbinBefore = container.read(stockPriceProvider('SBIN'));

    service.emitTick('INFY');
    await Future<void>.delayed(Duration.zero);

    expect(
      container.read(stockPriceProvider('INFY')),
      same(service.latest('INFY')),
    );
    expect(container.read(stockPriceProvider('SBIN')), same(sbinBefore));
  });

  test('the service and repository are created only once', () {
    final container = ProviderContainer();

    final service = container.read(marketDataServiceProvider);

    expect(service.isRunning, isTrue);
    expect(container.read(marketDataServiceProvider), same(service));
    expect(
      container.read(marketRepositoryProvider),
      same(container.read(marketRepositoryProvider)),
    );

    container.dispose();
    expect(service.isDisposed, isTrue);
  });

  test('an unwatched symbol provider is disposed', () async {
    final service = createService();
    final recorder = _DisposeRecorder();
    final container = ProviderContainer(
      overrides: [marketDataServiceProvider.overrideWithValue(service)],
      observers: [recorder],
    );
    addTearDown(service.dispose);
    addTearDown(container.dispose);

    final subscription = container.listen(
      stockPriceProvider('ITC'),
      (_, _) {},
    );
    expect(recorder.disposed, isEmpty);

    subscription.close();
    await container.pump();

    expect(recorder.disposed, contains(stockPriceProvider('ITC')));
  });
}
