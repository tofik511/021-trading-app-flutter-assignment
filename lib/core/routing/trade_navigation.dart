import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../models/order/trade_order.dart';
import 'app_routes.dart';

/// The single entry point to the Buy/Sell ticket for a preselected stock.
void openTradeTicket(
  BuildContext context,
  String symbol, {
  OrderSide side = OrderSide.buy,
}) {
  context.push(AppRoutes.tradeFor(symbol, side: side));
}
