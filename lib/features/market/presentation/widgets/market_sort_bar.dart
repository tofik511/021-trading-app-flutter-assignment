import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../providers/market_overview_providers.dart';
import '../../providers/market_sort.dart';

class MarketSortBar extends ConsumerWidget {
  const MarketSortBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(marketSortProvider);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        for (final sort in MarketSort.values)
          ChoiceChip(
            label: Text(sort.label),
            selected: sort == selected,
            onSelected: (_) =>
                ref.read(marketSortProvider.notifier).select(sort),
          ),
      ],
    );
  }
}
