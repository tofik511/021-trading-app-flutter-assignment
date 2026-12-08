import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/core/constants/order_rules.dart';
import 'package:trading_app_021/core/constants/stock_master.dart';
import 'package:trading_app_021/core/utils/money.dart';
import 'package:trading_app_021/data/services/order_executor.dart';
import 'package:trading_app_021/models/order/trade_order.dart';
import 'package:trading_app_021/models/wallet/trading_account.dart';

void main() {
  final stock = StockMaster.find('ITC')!;
  var orderNumber = 0;

  TradingAccount trade(
    TradingAccount account,
    OrderSide side,
    int quantity,
    int pricePaise,
  ) {
    final result = executeOrder(
      account: account,
      stock: stock,
      side: side,
      quantity: quantity,
      price: Money.fromPaise(pricePaise),
      orderId: 'o${orderNumber++}',
      executedAt: DateTime(2026),
    );
    return (result as OrderAccepted).account;
  }

  test('the smallest price step with the largest quantity stays exact', () {
    const quantity = OrderRules.maxQuantity;
    var account = trade(TradingAccount.initial(), OrderSide.buy, quantity, 5);

    expect(account.balance.paise, 10000000 - 5 * quantity);
    expect(account.holdings['ITC']!.invested.paise, 5 * quantity);

    account = trade(account, OrderSide.sell, quantity, 5);
    expect(account.balance.paise, 10000000);
    expect(account.holdings, isEmpty);
  });

  test('a high price with the largest quantity does not lose precision', () {
    const quantity = OrderRules.maxQuantity;
    const price = 392405;
    final account = trade(
      TradingAccount(balance: const Money.fromPaise(price * quantity)),
      OrderSide.buy,
      quantity,
      price,
    );

    expect(account.balance, Money.zero);
    expect(account.holdings['ITC']!.averagePrice.paise, price);
  });

  test('repeated trades create and lose no money', () {
    var account = TradingAccount.initial();
    var cash = 10000000;
    for (var i = 0; i < 50; i++) {
      final buyAt = 40585 + i * 5;
      account = trade(account, OrderSide.buy, 3, buyAt);
      account = trade(account, OrderSide.sell, 2, buyAt + 35);
      cash += -3 * buyAt + 2 * (buyAt + 35);
      expect(account.balance.paise, cash);
      expect(account.quantityOf('ITC'), i + 1);
    }

    account = trade(account, OrderSide.sell, 50, 40000);

    expect(account.balance.paise, cash + 50 * 40000);
    expect(account.holdings, isEmpty);
    expect(account.orders, hasLength(101));
    // Recorded prices are those paid at the time.
    expect(account.orders.last.executionPrice.paise, 40585);
  });
}
