import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/price_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/stock/stock.dart';
import '../../../../providers/market_providers.dart';

/// A selectable stock with its live price. Only the price text rebuilds on a
/// tick.
class StockPickerTile extends StatelessWidget {
  const StockPickerTile({
    super.key,
    required this.stock,
    required this.selected,
    required this.alreadyAdded,
    required this.onChanged,
  });

  final Stock stock;
  final bool selected;
  final bool alreadyAdded;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!selected),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stock.symbol, style: theme.textTheme.titleSmall),
                    Text(stock.companyName, style: muted),
                    if (alreadyAdded)
                      Text(
                        'Added',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(width: 104, child: _LivePrice(symbol: stock.symbol)),
              Checkbox(
                value: selected,
                onChanged: (value) => onChanged(value ?? false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LivePrice extends ConsumerWidget {
  const _LivePrice({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final price = ref.watch(stockPriceProvider(symbol));
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formatInr(price.currentPrice),
            style: textTheme.bodyMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formatPercent(price.changeBasisPoints),
            style: textTheme.bodySmall?.copyWith(
              color: colorForChange(price.changeInPaise),
            ),
          ),
        ),
      ],
    );
  }
}
