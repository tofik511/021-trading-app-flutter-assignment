import 'package:flutter/widgets.dart';

import '../../models/order/trade_order.dart';
import 'app_routes.dart';
import 'push_once.dart';

/// The single entry point to the Buy/Sell ticket for a preselected stock.
void openTradeTicket(
  BuildContext context,
  String symbol, {
  OrderSide side = OrderSide.buy,
}) {
  pushOnce(context, AppRoutes.tradeFor(symbol, side: side));
}
