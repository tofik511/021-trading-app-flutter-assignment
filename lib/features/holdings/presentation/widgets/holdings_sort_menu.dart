import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../providers/holdings_providers.dart';
import '../../providers/holdings_sort.dart';

/// Shows the current sort and opens the list of choices.
class HoldingsSortMenu extends ConsumerWidget {
  const HoldingsSortMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(holdingsSortProvider);

    return Align(
      alignment: Alignment.centerRight,
      child: PopupMenuButton<HoldingsSort>(
        key: const Key('holdings-sort'),
        tooltip: 'Sort holdings',
        initialValue: selected,
        onSelected: (sort) =>
            ref.read(holdingsSortProvider.notifier).select(sort),
        itemBuilder: (context) => [
          for (final sort in HoldingsSort.values)
            CheckedPopupMenuItem<HoldingsSort>(
              value: sort,
              checked: sort == selected,
              child: Text(sort.label),
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.sort, size: 18),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  'Sort: ${selected.label}',
                  key: const Key('holdings-sort-label'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
