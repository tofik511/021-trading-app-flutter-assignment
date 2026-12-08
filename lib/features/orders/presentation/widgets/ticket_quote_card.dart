import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/price_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/money.dart';
import '../../../../models/stock/stock.dart';
import '../../../../providers/market_providers.dart';

/// Stock identity and live LTP.
class TicketQuoteCard extends ConsumerWidget {
  const TicketQuoteCard({super.key, required this.stock});

  final Stock stock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final price = ref.watch(stockPriceProvider(stock.symbol));
    final change = formatInr(
      Money.fromPaise(price.changeInPaise),
      showPlus: true,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              stock.symbol,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              stock.companyName,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('LTP', style: theme.textTheme.labelSmall),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatInr(price.currentPrice),
                key: const Key('ticket-ltp'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Text(
              '$change (${formatPercent(price.changeBasisPoints)})',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorForChange(price.changeInPaise),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
