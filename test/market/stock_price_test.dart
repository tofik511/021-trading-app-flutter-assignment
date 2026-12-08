import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/models/market/stock_price.dart';

void main() {
  final start = StockPrice(
    symbol: 'TCS',
    previousPriceInPaise: 100000,
    currentPriceInPaise: 100000,
    previousCloseInPaise: 100000,
    updatedAt: DateTime(2026),
  );

  test('day change and percentage are measured from previous close', () {
    final up = start.tick(101250, DateTime(2026, 1, 2));

    expect(up.previousPriceInPaise, 100000);
    expect(up.currentPriceInPaise, 101250);
    expect(up.changeInPaise, 1250);
    expect(up.changeBasisPoints, 125);
    expect(up.changePercentage, 1.25);
    expect(up.updatedAt, DateTime(2026, 1, 2));
  });

  test('percentage is rounded to the nearest basis point', () {
    final price = StockPrice(
      symbol: 'TCS',
      previousPriceInPaise: 30000,
      currentPriceInPaise: 29900,
      previousCloseInPaise: 30000,
      updatedAt: DateTime(2026),
    );

    expect(price.changeInPaise, -100);
    expect(price.changeBasisPoints, -33);
  });

  test('direction compares with the previous tick, not previous close', () {
    expect(start.direction, PriceDirection.unchanged);

    final up = start.tick(101000, DateTime(2026));
    expect(up.direction, PriceDirection.up);

    final down = up.tick(100500, DateTime(2026));
    expect(down.direction, PriceDirection.down);
    expect(down.changeInPaise, 500, reason: 'still above previous close');

    expect(
      down.tick(100500, DateTime(2026)).direction,
      PriceDirection.unchanged,
    );
  });
}
