import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/stock_master.dart';

void main() {
  test('contains exactly the ten assignment stocks, in order', () {
    expect(StockMaster.all.map((stock) => stock.symbol), [
      'RELIANCE',
      'TCS',
      'INFY',
      'HDFCBANK',
      'ICICIBANK',
      'SBIN',
      'ITC',
      'LT',
      'BHARTIARTL',
      'AXISBANK',
    ]);
  });

  test('every price is positive and a multiple of 5 paise', () {
    for (final stock in StockMaster.all) {
      for (final price in [stock.initialPrice, stock.previousClose]) {
        expect(price.isPositive, isTrue, reason: stock.symbol);
        expect(price.paise % 5, 0, reason: stock.symbol);
      }
    }
  });

  test('find returns null for an unknown symbol', () {
    expect(StockMaster.find('TCS')?.companyName, 'Tata Consultancy Services');
    expect(StockMaster.find('UNKNOWN'), isNull);
  });
}
