import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/routing/trade_navigation.dart';
import '../../../../core/widgets/stock_price_row.dart';
import '../../../../models/watchlist/watchlist.dart';
import '../../providers/watchlist_controller.dart';
import 'watchlist_feedback.dart';

/// Reorderable live rows. This widget rebuilds when the watchlist changes, not
/// on price ticks; each [StockPriceRow] subscribes to its own symbol.
class WatchlistStockList extends ConsumerWidget {
  const WatchlistStockList({super.key, required this.watchlist});

  final Watchlist watchlist;

  void _remove(BuildContext context, WidgetRef ref, String symbol) {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(watchlistControllerProvider.notifier);
    final index = watchlist.symbols.indexOf(symbol);
    final removal = controller.removeStock(watchlist.id, symbol);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed $symbol'),
          persist: false,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => reportWatchlistError(
              messenger,
              controller.addStock(watchlist.id, symbol, at: index),
            ),
          ),
        ),
      );
    reportWatchlistError(messenger, removal);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ReorderableListView.builder(
      // A new list state per watchlist, so scroll position is not shared.
      key: ValueKey<String>('stocks-${watchlist.id}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      buildDefaultDragHandles: false,
      itemCount: watchlist.symbols.length,
      proxyDecorator: (child, index, animation) =>
          Material(type: MaterialType.transparency, child: child),
      onReorderItem: (from, to) => reportWatchlistError(
        ScaffoldMessenger.of(context),
        ref
            .read(watchlistControllerProvider.notifier)
            .moveStock(watchlist.id, from, to),
      ),
      itemBuilder: (context, index) {
        final symbol = watchlist.symbols[index];
        return Padding(
          key: ValueKey<String>(symbol),
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: StockPriceRow(
            symbol: symbol,
            onTap: () => openTradeTicket(context, symbol),
            leading: ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.only(
                  right: AppSpacing.sm,
                  top: AppSpacing.sm,
                  bottom: AppSpacing.sm,
                ),
                child: Icon(Icons.drag_handle, semanticLabel: 'Drag to reorder'),
              ),
            ),
            trailing: IconButton(
              tooltip: 'Remove $symbol',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => _remove(context, ref, symbol),
            ),
          ),
        );
      },
    );
  }
}
