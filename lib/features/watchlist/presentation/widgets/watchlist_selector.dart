import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../models/watchlist/watchlist.dart';

/// Horizontally scrolling chips, one per watchlist, with stock counts.
class WatchlistSelector extends StatelessWidget {
  const WatchlistSelector({
    super.key,
    required this.watchlists,
    required this.selectedId,
    required this.onSelected,
  });

  final List<Watchlist> watchlists;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          for (final watchlist in watchlists)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: ChoiceChip(
                key: ValueKey<String>('chip-${watchlist.id}'),
                label: Text('${watchlist.name} (${watchlist.symbols.length})'),
                selected: watchlist.id == selectedId,
                onSelected: (_) => onSelected(watchlist.id),
              ),
            ),
        ],
      ),
    );
  }
}
