abstract final class AppRoutes {
  static const String market = '/market';
  static const String watchlist = '/watchlist';
  static const String orders = '/orders';
  static const String holdings = '/holdings';

  /// Full-screen stock picker, outside the tab shell.
  static const String stockPicker = '/watchlist-picker/:id';

  static String stockPickerFor(String watchlistId) =>
      '/watchlist-picker/${Uri.encodeComponent(watchlistId)}';
}
