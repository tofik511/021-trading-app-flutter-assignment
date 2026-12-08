import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/price_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/detail_line.dart';
import '../../providers/holdings_providers.dart';

/// Overall profit or loss and the totals behind it.
class PortfolioSummaryCard extends ConsumerWidget {
  const PortfolioSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final summary = ref.watch(portfolioSummaryProvider);
    final color = colorForChange(summary.profitAndLoss.paise);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Total unrealized P&L',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatInr(summary.profitAndLoss, showPlus: true),
                key: const Key('portfolio-pnl'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Text(
              formatPercent(summary.profitAndLossBasisPoints),
              key: const Key('portfolio-pnl-percent'),
              style: theme.textTheme.titleSmall?.copyWith(color: color),
            ),
            const Divider(height: AppSpacing.xl),
            DetailLine(
              label: 'Current value',
              value: formatInr(summary.marketValue),
              valueKey: const Key('portfolio-value'),
            ),
            DetailLine(
              label: 'Invested',
              value: formatInr(summary.invested),
              valueKey: const Key('portfolio-invested'),
            ),
            DetailLine(
              label: 'Stocks held',
              value: '${summary.stockCount}',
              valueKey: const Key('portfolio-count'),
            ),
          ],
        ),
      ),
    );
  }
}
