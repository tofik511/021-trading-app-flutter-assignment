import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/holdings/presentation/holdings_screen.dart';
import '../../features/market/presentation/market_screen.dart';
import '../../features/orders/presentation/order_confirmation_screen.dart';
import '../../features/orders/presentation/orders_screen.dart';
import '../../features/orders/presentation/trade_ticket_screen.dart';
import '../../features/watchlist/presentation/stock_picker_screen.dart';
import '../../features/watchlist/presentation/watchlist_screen.dart';
import '../../models/order/trade_order.dart';
import 'app_routes.dart';
import 'app_shell.dart';

/// A provider rather than a global, so every ProviderScope (including each
/// test) gets a fresh navigation state.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.market,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          _branch(AppRoutes.market, const MarketScreen()),
          _branch(AppRoutes.watchlist, const WatchlistScreen()),
          _branch(AppRoutes.orders, const OrdersScreen()),
          _branch(AppRoutes.holdings, const HoldingsScreen()),
        ],
      ),
      GoRoute(
        path: AppRoutes.stockPicker,
        builder: (context, state) =>
            StockPickerScreen(watchlistId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.trade,
        builder: (context, state) => TradeTicketScreen(
          symbol: state.pathParameters['symbol']!,
          // Anything other than an explicit "sell" opens as a buy.
          initialSide: state.uri.queryParameters['side'] == OrderSide.sell.name
              ? OrderSide.sell
              : OrderSide.buy,
        ),
      ),
      GoRoute(
        path: AppRoutes.orderConfirmation,
        builder: (context, state) =>
            OrderConfirmationScreen(orderId: state.pathParameters['id']!),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branch(String path, Widget screen) {
  return StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (context, state) => screen)],
  );
}
