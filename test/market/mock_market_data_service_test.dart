import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/market_config.dart';
import 'package:trading_app_021/core/constants/stock_master.dart';
import 'package:trading_app_021/data/services/mock_market_data_service.dart';
import 'package:trading_app_021/models/market/stock_price.dart';

// testWidgets is used for its fake clock: pump(duration) advances timers.
void main() {
  Map<String, int> countBySymbol(List<StockPrice> ticks) {
    final counts = <String, int>{};
    for (final tick in ticks) {
      counts[tick.symbol] = (counts[tick.symbol] ?? 0) + 1;
    }
    return counts;
  }

  test('initialises all ten stocks from the stock master', () {
    final service = MockMarketDataService();
    addTearDown(service.dispose);

    expect(StockMaster.all, hasLength(10));
    for (final stock in StockMaster.all) {
      final price = service.latest(stock.symbol);
      expect(price.currentPriceInPaise, stock.initialPrice.paise);
      expect(price.previousPriceInPaise, stock.initialPrice.paise);
      expect(price.previousCloseInPaise, stock.previousClose.paise);
      expect(price.direction, PriceDirection.unchanged);
    }
    expect(service.isRunning, isFalse);
    expect(() => service.latest('UNKNOWN'), throwsArgumentError);
  });

  testWidgets('normal mode ticks each stock once every two seconds, continuously', (
    tester,
  ) async {
    final service = MockMarketDataService();
    final ticks = <StockPrice>[];
    service.ticks.listen(ticks.add);
    service.start();

    await tester.pump(const Duration(seconds: 2));
    expect(ticks, hasLength(10));
    expect(countBySymbol(ticks).values, everyElement(1));

    await tester.pump(const Duration(seconds: 8));
    expect(ticks, hasLength(50));
    expect(countBySymbol(ticks).values, everyElement(5));
    for (final tick in ticks) {
      expect(tick.currentPriceInPaise % 5, 0);
    }

    service.dispose();
  });

  testWidgets('stress mode exceeds 5 per stock and 50 overall per second', (
    tester,
  ) async {
    final service = MockMarketDataService(mode: MarketFeedMode.stress);
    final ticks = <StockPrice>[];
    service.ticks.listen(ticks.add);
    service.start();

    await tester.pump(const Duration(seconds: 1));

    expect(ticks.length, greaterThanOrEqualTo(50));
    final counts = countBySymbol(ticks);
    expect(counts, hasLength(10));
    expect(counts.values, everyElement(greaterThanOrEqualTo(5)));

    service.dispose();
  });

  testWidgets('starting twice does not create a duplicate timer', (
    tester,
  ) async {
    final service = MockMarketDataService();
    final ticks = <StockPrice>[];
    service.ticks.listen(ticks.add);
    service
      ..start()
      ..start();

    await tester.pump(const Duration(seconds: 2));
    expect(ticks, hasLength(10));

    service.dispose();
  });

  testWidgets('changing mode keeps prices and replaces the timer', (
    tester,
  ) async {
    final service = MockMarketDataService();
    final ticks = <StockPrice>[];
    service.ticks.listen(ticks.add);
    service.start();
    await tester.pump(const Duration(seconds: 2));
    final before = service.latest('TCS');

    service.setMode(MarketFeedMode.stress);
    expect(service.latest('TCS'), before);

    ticks.clear();
    await tester.pump(const Duration(seconds: 1));
    expect(ticks, hasLength(62));

    service.dispose();
  });

  testWidgets('all subscribers receive the identical tick', (tester) async {
    final service = MockMarketDataService();
    final first = <StockPrice>[];
    final second = <StockPrice>[];
    service.ticks.listen(first.add);
    service.ticks.listen(second.add);
    service.start();

    await tester.pump(const Duration(seconds: 2));

    expect(first, hasLength(10));
    for (var i = 0; i < first.length; i++) {
      expect(identical(first[i], second[i]), isTrue);
    }
    expect(identical(first.last, service.latest(first.last.symbol)), isTrue);

    service.dispose();
  });

  testWidgets('dispose stops the timer and closes the stream', (tester) async {
    final service = MockMarketDataService();
    var done = false;
    service.ticks.listen((_) {}, onDone: () => done = true);
    service.start();

    service.dispose();
    await tester.pump(const Duration(seconds: 2));

    expect(done, isTrue);
    expect(service.isRunning, isFalse);
    expect(service.start, throwsStateError);
    // testWidgets also fails if any timer is left pending.
  });
}
