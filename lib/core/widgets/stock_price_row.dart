import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/market/stock_price.dart';
import '../../models/stock/stock.dart';
import '../../providers/market_providers.dart';
import '../constants/app_spacing.dart';
import '../constants/stock_master.dart';
import '../theme/price_colors.dart';
import '../utils/formatters.dart';
import '../utils/money.dart';
import 'price_flash.dart';
import 'price_movement_indicator.dart';

/// A live stock row. It watches only its own symbol's provider.
///
/// Give it `key: ValueKey(symbol)` when used in a list that can reorder.
class StockPriceRow extends ConsumerWidget {
  const StockPriceRow({
    super.key,
    required this.symbol,
    this.onTap,
    this.leading,
    this.trailing,
  });

  final String symbol;
  final VoidCallback? onTap;

  /// Optional controls inside the card, such as a drag handle or remove button.
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stock = StockMaster.find(symbol);
    // An unknown symbol (e.g. from bad stored data) has no price to watch.
    if (stock == null) {
      return Card(
        child: ListTile(
          title: Text(symbol),
          subtitle: const Text('Price unavailable'),
        ),
      );
    }

    final price = ref.watch(stockPriceProvider(symbol));

    return Card(
      clipBehavior: Clip.antiAlias,
      child: PriceFlash(
        price: price,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  ?leading,
                  Expanded(flex: 5, child: _StockName(stock: stock)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(flex: 6, child: _Quote(price: price)),
                  ?trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StockName extends StatelessWidget {
  const _StockName({required this.stock});

  final Stock stock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stock.symbol,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          stock.companyName,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _Quote extends StatelessWidget {
  const _Quote({required this.price});

  /// Digits of equal width stop numbers shifting as they change.
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  final StockPrice price;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final change = formatInr(
      Money.fromPaise(price.changeInPaise),
      showPlus: true,
    );
    final percent = formatPercent(price.changeBasisPoints);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PriceMovementIndicator(direction: price.direction),
              Text(
                formatInr(price.currentPrice),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: _tabular,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$change ($percent)',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorForChange(price.changeInPaise),
              fontFeatures: _tabular,
            ),
          ),
        ),
      ],
    );
  }
}
