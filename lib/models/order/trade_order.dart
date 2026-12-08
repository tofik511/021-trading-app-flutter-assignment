import 'package:flutter/foundation.dart';

import '../../core/utils/money.dart';

enum OrderSide {
  buy('BUY', 'Buy'),
  sell('SELL', 'Sell');

  const OrderSide(this.code, this.label);

  final String code;
  final String label;
}

/// Orders are simulated market orders, so a recorded one is always completed.
/// Rejected orders are never recorded.
enum OrderStatus {
  completed('COMPLETED');

  const OrderStatus(this.code);

  final String code;
}

/// An executed order. Its prices are fixed at the moment of execution.
@immutable
class TradeOrder {
  const TradeOrder({
    required this.id,
    required this.symbol,
    required this.companyName,
    required this.side,
    required this.quantity,
    required this.executionPrice,
    required this.total,
    required this.balanceAfter,
    required this.executedAt,
    this.status = OrderStatus.completed,
  });

  final String id;
  final String symbol;
  final String companyName;
  final OrderSide side;
  final int quantity;
  final Money executionPrice;
  final Money total;

  /// Wallet balance immediately after this order.
  final Money balanceAfter;
  final DateTime executedAt;
  final OrderStatus status;

  Map<String, Object> toJson() => {
        'id': id,
        'symbol': symbol,
        'companyName': companyName,
        'side': side.name,
        'quantity': quantity,
        'pricePaise': executionPrice.paise,
        'totalPaise': total.paise,
        'balanceAfterPaise': balanceAfter.paise,
        'executedAt': executedAt.toUtc().toIso8601String(),
        'status': status.name,
      };

  /// Null if [json] is not a complete, consistent order.
  static TradeOrder? tryFromJson(Object? json) {
    if (json
        case {
          'id': final String id,
          'symbol': final String symbol,
          'companyName': final String companyName,
          'side': final String sideName,
          'quantity': final int quantity,
          'pricePaise': final int price,
          'totalPaise': final int total,
          'balanceAfterPaise': final int balanceAfter,
          'executedAt': final String executedAt,
          'status': final String statusName,
        }) {
      final side = OrderSide.values.asNameMap()[sideName];
      final status = OrderStatus.values.asNameMap()[statusName];
      final time = DateTime.tryParse(executedAt);
      if (id.isEmpty ||
          side == null ||
          status == null ||
          time == null ||
          quantity <= 0 ||
          price <= 0 ||
          total != price * quantity ||
          balanceAfter < 0) {
        return null;
      }
      return TradeOrder(
        id: id,
        symbol: symbol,
        companyName: companyName,
        side: side,
        quantity: quantity,
        executionPrice: Money.fromPaise(price),
        total: Money.fromPaise(total),
        balanceAfter: Money.fromPaise(balanceAfter),
        executedAt: time.toLocal(),
        status: status,
      );
    }
    return null;
  }
}
