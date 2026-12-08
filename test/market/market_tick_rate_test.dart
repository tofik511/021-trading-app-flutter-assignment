import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/market_config.dart';
import 'package:trading_app_021/core/constants/stock_master.dart';
import 'package:trading_app_021/data/services/mock_market_data_service.dart';

/// Uses real timers, unlike the other feed tests. Measures the service alone,
/// not a rendering app on a device.
void main() {
  test('stress mode sustains the required rate on a real clock', () async {
    final service = MockMarketDataService(mode: MarketFeedMode.stress);
    addTearDown(service.dispose);
    final counts = <String, int>{
      for (final stock in StockMaster.all) stock.symbol: 0,
    };
    service.ticks.listen((p) => counts[p.symbol] = counts[p.symbol]! + 1);

    final stopwatch = Stopwatch()..start();
    service.start();
    await Future<void>.delayed(const Duration(seconds: 3));
    service.stop();
    stopwatch.stop();

    final seconds = stopwatch.elapsedMilliseconds / 1000;
    final overall = counts.values.reduce((a, b) => a + b) / seconds;
    final slowest = counts.values.reduce((a, b) => a < b ? a : b) / seconds;
    debugPrint(
      'STRESS RATE: ${overall.toStringAsFixed(1)} ticks/s overall, '
      'slowest stock ${slowest.toStringAsFixed(1)} ticks/s',
    );

    expect(overall, greaterThanOrEqualTo(50));
    expect(slowest, greaterThanOrEqualTo(5));
  });
}
