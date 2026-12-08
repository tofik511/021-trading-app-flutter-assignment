import '../../models/order/trade_order.dart';

abstract final class AppRoutes {
  static const String market = '/market';
  static const String watchlist = '/watchlist';
  static const String orders = '/orders';
  static const String holdings = '/holdings';

  /// Full-screen stock picker, outside the tab shell.
  static const String stockPicker = '/watchlist-picker/:id';

  static String stockPickerFor(String watchlistId) =>
      '/watchlist-picker/${Uri.encodeComponent(watchlistId)}';

  /// Full-screen Buy/Sell ticket.
  static const String trade = '/trade/:symbol';

  static String tradeFor(String symbol, {OrderSide side = OrderSide.buy}) =>
      '/trade/${Uri.encodeComponent(symbol)}?side=${side.name}';

  static const String orderConfirmation = '/order-confirmation/:id';

  static String orderConfirmationFor(String orderId) =>
      '/order-confirmation/${Uri.encodeComponent(orderId)}';
}
