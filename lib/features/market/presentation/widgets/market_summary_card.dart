import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/market_config.dart';
import '../../../../core/constants/stock_master.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../providers/market_providers.dart';
import '../../providers/market_overview_providers.dart';

/// Short text for the feed settings, e.g. `Normal feed · 10 ticks/s`.
String describeFeed(MarketFeedMode mode) {
  final rate = mode.ticksPerSecond(StockMaster.all.length);
  final text = rate == rate.roundToDouble()
      ? rate.toStringAsFixed(0)
      : rate.toStringAsFixed(1);
  final name = mode == MarketFeedMode.stress ? 'Stress' : 'Normal';
  return '$name feed · $text ticks/s';
}

class MarketSummaryCard extends StatelessWidget {
  const MarketSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Market Overview', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text('${StockMaster.all.length} stocks tracked', style: muted),
            Consumer(
              builder: (context, ref, _) => Text(
                describeFeed(ref.watch(marketFeedModeProvider)),
                style: muted,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const _Breadth(),
          ],
        ),
      ),
    );
  }
}

/// Overall movement against previous close.
class _Breadth extends ConsumerWidget {
  const _Breadth();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final breadth = ref.watch(marketBreadthProvider);
    final (:advancing, :declining, :unchanged) = breadth;
    final (headline, color) = advancing > declining
        ? ('Mostly advancing', AppColors.gain)
        : declining > advancing
            ? ('Mostly declining', AppColors.loss)
            : ('Mixed market', AppColors.textSecondary);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(headline, style: textTheme.labelLarge?.copyWith(color: color)),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.xs),
          child: SizedBox(
            height: 6,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (count, barColor) in [
                  (advancing, AppColors.gain),
                  (unchanged, AppColors.border),
                  (declining, AppColors.loss),
                ])
                  if (count > 0)
                    Expanded(flex: count, child: ColoredBox(color: barColor)),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '$advancing up · $declining down · $unchanged flat',
          style: textTheme.bodySmall,
        ),
      ],
    );
  }
}
