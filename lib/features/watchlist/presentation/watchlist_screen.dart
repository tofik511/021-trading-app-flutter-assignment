import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/routing/push_once.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/watchlist/watchlist.dart';
import '../providers/watchlist_controller.dart';
import 'widgets/watchlist_dialogs.dart';
import 'widgets/watchlist_feedback.dart';
import 'widgets/watchlist_selector.dart';
import 'widgets/watchlist_stock_list.dart';

enum _MenuAction { rename, delete }

class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key});

  static const double _maxContentWidth = 720;

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(watchlistControllerProvider.notifier);
    final name = await showWatchlistNameDialog(
      context,
      title: 'New watchlist',
      actionLabel: 'Create',
      validate: controller.validateName,
    );
    if (name == null) return;
    await reportWatchlistError(messenger, controller.create(name));
  }

  Future<void> _manage(
    BuildContext context,
    WidgetRef ref,
    Watchlist watchlist,
    _MenuAction action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(watchlistControllerProvider.notifier);
    switch (action) {
      case _MenuAction.rename:
        final name = await showWatchlistNameDialog(
          context,
          title: 'Rename watchlist',
          actionLabel: 'Rename',
          initialName: watchlist.name,
          validate: (value) =>
              controller.validateName(value, excludingId: watchlist.id),
        );
        if (name == null) return;
        await reportWatchlistError(
          messenger,
          controller.rename(watchlist.id, name),
        );
      case _MenuAction.delete:
        if (!await confirmDeleteWatchlist(context, watchlist.name)) return;
        await reportWatchlistError(messenger, controller.delete(watchlist.id));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(watchlistControllerProvider);
    final selected = state.selected;
    final notice = state.notice;

    return Scaffold(
      key: const Key('screen-watchlist'),
      appBar: AppBar(
        title: const Text('Watchlists'),
        actions: [
          IconButton(
            tooltip: 'Create watchlist',
            icon: const Icon(Icons.add),
            onPressed: () => _create(context, ref),
          ),
          if (selected != null)
            PopupMenuButton<_MenuAction>(
              tooltip: 'Manage watchlist',
              onSelected: (action) => _manage(context, ref, selected, action),
              itemBuilder: (_) => const [
                PopupMenuItem(value: _MenuAction.rename, child: Text('Rename')),
                PopupMenuItem(value: _MenuAction.delete, child: Text('Delete')),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (notice != null)
                  _Notice(
                    message: notice,
                    onDismiss: ref
                        .read(watchlistControllerProvider.notifier)
                        .dismissNotice,
                  ),
                if (selected == null)
                  Expanded(
                    child: EmptyState(
                      icon: Icons.bookmark_border,
                      title: 'No watchlists yet',
                      message: 'Create a watchlist to start tracking stocks.',
                      action: FilledButton(
                        onPressed: () => _create(context, ref),
                        child: const Text('Create watchlist'),
                      ),
                    ),
                  )
                else ...[
                  WatchlistSelector(
                    watchlists: state.watchlists,
                    selectedId: state.selectedId,
                    onSelected: (id) => reportWatchlistError(
                      ScaffoldMessenger.of(context),
                      ref.read(watchlistControllerProvider.notifier).select(id),
                    ),
                  ),
                  _Header(watchlist: selected),
                  Expanded(
                    child: selected.symbols.isEmpty
                        ? EmptyState(
                            icon: Icons.playlist_add,
                            title: 'No stocks in this watchlist yet.',
                            message: 'Add stocks to start tracking live market '
                                'prices.',
                            action: _AddStocksButton(watchlistId: selected.id),
                          )
                        : WatchlistStockList(watchlist: selected),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Selected watchlist name and stock count.
class _Header extends StatelessWidget {
  const _Header({required this.watchlist});

  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = watchlist.symbols.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  watchlist.name,
                  key: const Key('selected-watchlist-name'),
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  count == 1 ? '1 stock' : '$count stocks',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          // The empty state has its own button.
          if (count > 0) _AddStocksButton(watchlistId: watchlist.id),
        ],
      ),
    );
  }
}

class _AddStocksButton extends StatelessWidget {
  const _AddStocksButton({required this.watchlistId});

  final String watchlistId;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      onPressed: () =>
          pushOnce(context, AppRoutes.stockPickerFor(watchlistId)),
      icon: const Icon(Icons.add),
      label: const Text('Add stocks'),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Card(
        child: ListTile(
          leading: const Icon(Icons.warning_amber),
          title: Text(message),
          trailing: IconButton(
            tooltip: 'Dismiss',
            icon: const Icon(Icons.close),
            onPressed: onDismiss,
          ),
        ),
      ),
    );
  }
}
