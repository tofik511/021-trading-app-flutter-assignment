import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/market_config.dart';
import 'package:trading_app_021/data/services/market_feed_logger.dart';
import 'package:trading_app_021/data/services/mock_market_data_service.dart';

void main() {
  testWidgets('logs the tick rate and releases its timer', (tester) async {
    final lines = <String?>[];
    final originalDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) => lines.add(message);

    final service = MockMarketDataService(mode: MarketFeedMode.stress);
    final logger = MarketFeedLogger(service);
    service.start();
    await tester.pump(const Duration(seconds: 1));

    logger.dispose();
    service.dispose();
    // Must be restored inside the test body.
    debugPrint = originalDebugPrint;

    expect(lines, ['[market] stress: 62 ticks/s across 10 stocks']);
    // testWidgets fails if the logger leaves its timer pending.
  });
}
