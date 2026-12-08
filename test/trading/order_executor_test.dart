import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/stock_master.dart';
import 'package:trading_app_021/core/utils/money.dart';
import 'package:trading_app_021/data/services/order_executor.dart';
import 'package:trading_app_021/models/holding/holding.dart';
import 'package:trading_app_021/models/order/trade_order.dart';
import 'package:trading_app_021/models/wallet/trading_account.dart';

void main() {
  final tcs = StockMaster.find('TCS')!;

  TradingAccount funded([int paise = 10000000]) =>
      TradingAccount(balance: Money.fromPaise(paise));

  OrderResult run(
    TradingAccount account,
    OrderSide side,
    int quantity,
    int pricePaise, {
    String id = 'ORD-1',
  }) {
    return executeOrder(
      account: account,
      stock: tcs,
      side: side,
      quantity: quantity,
      price: Money.fromPaise(pricePaise),
      orderId: id,
      executedAt: DateTime(2026),
    );
  }

  OrderAccepted accept(
    TradingAccount account,
    OrderSide side,
    int quantity,
    int pricePaise, {
    String id = 'ORD-1',
  }) =>
      run(account, side, quantity, pricePaise, id: id) as OrderAccepted;

  OrderError errorOf(OrderResult result) => (result as OrderRejected).error;

  test('buy deducts the exact value and creates a holding and a record', () {
    final result = accept(funded(), OrderSide.buy, 10, 12550);

    expect(result.account.balance.paise, 10000000 - 125500);
    expect(
      result.account.holdings['TCS'],
      const Holding(
        symbol: 'TCS',
        quantity: 10,
        invested: Money.fromPaise(125500),
      ),
    );
    expect(result.order.side, OrderSide.buy);
    expect(result.order.executionPrice.paise, 12550);
    expect(result.order.total.paise, 125500);
    expect(result.order.balanceAfter, result.account.balance);
    expect(result.order.companyName, tcs.companyName);
    expect(result.order.status, OrderStatus.completed);
    expect(result.account.orders, [result.order]);
  });

  test('buying more updates quantity and the weighted average', () {
    final first = accept(funded(), OrderSide.buy, 10, 10000);
    final second =
        accept(first.account, OrderSide.buy, 10, 12000, id: 'ORD-2');

    final holding = second.account.holdings['TCS']!;
    expect(holding.quantity, 20);
    expect(holding.averagePrice.paise, 11000);
    expect(second.account.invested.paise, 220000);
    expect(second.account.orders.map((o) => o.id), ['ORD-2', 'ORD-1']);
  });

  test('the whole balance can be spent, but not one paisa more', () {
    expect(
      accept(funded(1000), OrderSide.buy, 10, 100).account.balance,
      Money.zero,
    );
    expect(
      errorOf(run(funded(999), OrderSide.buy, 10, 100)),
      OrderError.insufficientFunds,
    );
  });

  test('zero, negative and oversized quantities are rejected', () {
    for (final quantity in [0, -1, 1000001]) {
      expect(
        errorOf(run(funded(), OrderSide.buy, quantity, 100)),
        OrderError.invalidQuantity,
      );
    }
  });

  test('a rejected order leaves the account untouched', () {
    final account = accept(funded(2000), OrderSide.buy, 5, 100).account;

    run(account, OrderSide.buy, 100, 100);
    run(account, OrderSide.sell, 6, 100);

    expect(account.balance.paise, 1500);
    expect(account.quantityOf('TCS'), 5);
    expect(account.orders, hasLength(1));
  });

  test('partial sell credits proceeds and reduces the holding', () {
    final bought = accept(funded(), OrderSide.buy, 10, 10000).account;
    final sold = accept(bought, OrderSide.sell, 4, 12000, id: 'ORD-2');

    expect(sold.account.balance.paise, bought.balance.paise + 48000);
    expect(sold.account.quantityOf('TCS'), 6);
    expect(sold.account.invested.paise, 60000);
    expect(sold.account.holdings['TCS']!.averagePrice.paise, 10000);
    expect(sold.order.side, OrderSide.sell);
    expect(sold.account.orders.first, sold.order);
  });

  test('selling everything removes the holding', () {
    final bought = accept(funded(), OrderSide.buy, 3, 10000).account;
    final sold = accept(bought, OrderSide.sell, 3, 10000, id: 'ORD-2');

    expect(sold.account.holdings, isEmpty);
    expect(sold.account.balance.paise, 10000000);
  });

  test('selling more than held, or nothing held, is rejected', () {
    final bought = accept(funded(), OrderSide.buy, 3, 100).account;

    expect(
      errorOf(run(bought, OrderSide.sell, 4, 100)),
      OrderError.insufficientHoldings,
    );
    expect(
      errorOf(run(funded(), OrderSide.sell, 1, 100)),
      OrderError.insufficientHoldings,
    );
  });

  test('average price rounds to the nearest paisa, halves upwards', () {
    Holding holding(int quantity, int invested) => Holding(
          symbol: 'TCS',
          quantity: quantity,
          invested: Money.fromPaise(invested),
        );

    expect(holding(2, 201).averagePrice.paise, 101); // 100.5
    expect(holding(3, 301).averagePrice.paise, 100); // 100.33
    expect(holding(3, 302).averagePrice.paise, 101); // 100.67
  });

  test('a partial sell keeps the average, even on a rounding boundary', () {
    const holding = Holding(
      symbol: 'TCS',
      quantity: 3,
      invested: Money.fromPaise(100), // average 33.33 -> 33
    );

    final two = holding.sell(1)!;
    expect(two.invested.paise, 66);
    expect(two.averagePrice.paise, 33);
    final one = two.sell(1)!;
    expect(one.invested.paise, 33);
    expect(one.sell(1), isNull);

    const half = Holding(
      symbol: 'TCS',
      quantity: 2,
      invested: Money.fromPaise(201), // average 100.5 -> 101
    );
    expect(half.sell(1)!.averagePrice.paise, 101);
  });

  test('no partial sell changes the average or invents cost', () {
    for (var quantity = 2; quantity <= 25; quantity++) {
      for (var invested = 0; invested <= 300; invested++) {
        final holding = Holding(
          symbol: 'TCS',
          quantity: quantity,
          invested: Money.fromPaise(invested),
        );
        for (var sold = 1; sold < quantity; sold++) {
          final rest = holding.sell(sold)!;
          final reason = '$invested paise, $sold of $quantity';
          expect(rest.averagePrice, holding.averagePrice, reason: reason);
          expect(
            rest.invested.paise,
            inInclusiveRange(0, invested),
            reason: reason,
          );
          // Within one paisa of the exact share, compared without division.
          expect(
            (rest.invested.paise * quantity - invested * rest.quantity).abs(),
            lessThan(quantity),
            reason: reason,
          );
        }
      }
    }
  });

  test('large values stay exact', () {
    const rich = 1000000000000000;
    final result = accept(funded(rich), OrderSide.buy, 1000000, 392405);
    expect(result.order.total.paise, 392405000000);
    expect(result.account.balance.paise, rich - 392405000000);

    const holding = Holding(
      symbol: 'TCS',
      quantity: 3000000,
      invested: Money.fromPaise(900000000000001),
    );
    expect(holding.sell(1000000)!.invested.paise, 600000000000001);
  });
}
