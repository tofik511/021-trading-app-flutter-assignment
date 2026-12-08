import '../../core/constants/order_rules.dart';
import '../../core/utils/money.dart';
import '../../models/holding/holding.dart';
import '../../models/order/trade_order.dart';
import '../../models/stock/stock.dart';
import '../../models/wallet/trading_account.dart';

enum OrderError {
  invalidQuantity('Enter a whole number of shares greater than zero.'),
  unknownStock('This stock is not available.'),
  insufficientFunds('Not enough balance for this order.'),
  insufficientHoldings("You don't hold enough shares to sell."),
  alreadyProcessing('An order is already being processed.'),
  saveFailed('The order could not be saved, so it was not placed.');

  const OrderError(this.message);

  final String message;
}

sealed class OrderResult {
  const OrderResult();
}

final class OrderAccepted extends OrderResult {
  const OrderAccepted(this.account, this.order);

  /// The account after the order.
  final TradingAccount account;
  final TradeOrder order;
}

final class OrderRejected extends OrderResult {
  const OrderRejected(this.error);

  final OrderError error;
}

/// Applies a market order to an account. Pure: it reads no price, clock or
/// storage, and never changes [account]. Everything is checked before the new
/// account is built. No fees or taxes are applied.
OrderResult executeOrder({
  required TradingAccount account,
  required Stock stock,
  required OrderSide side,
  required int quantity,
  required Money price,
  required String orderId,
  required DateTime executedAt,
}) {
  if (quantity <= 0 || quantity > OrderRules.maxQuantity) {
    return const OrderRejected(OrderError.invalidQuantity);
  }
  final total = price * quantity;
  final held = account.holdings[stock.symbol];
  final holdings = {...account.holdings};
  final Money balance;

  switch (side) {
    case OrderSide.buy:
      if (total > account.balance) {
        return const OrderRejected(OrderError.insufficientFunds);
      }
      balance = account.balance - total;
      holdings[stock.symbol] = held?.buy(quantity, price) ??
          Holding(symbol: stock.symbol, quantity: quantity, invested: total);
    case OrderSide.sell:
      if (held == null || quantity > held.quantity) {
        return const OrderRejected(OrderError.insufficientHoldings);
      }
      balance = account.balance + total;
      final remaining = held.sell(quantity);
      if (remaining == null) {
        holdings.remove(stock.symbol);
      } else {
        holdings[stock.symbol] = remaining;
      }
  }

  final order = TradeOrder(
    id: orderId,
    symbol: stock.symbol,
    companyName: stock.companyName,
    side: side,
    quantity: quantity,
    executionPrice: price,
    total: total,
    balanceAfter: balance,
    executedAt: executedAt,
  );
  return OrderAccepted(
    TradingAccount(
      balance: balance,
      holdings: holdings,
      orders: [order, ...account.orders],
    ),
    order,
  );
}
