import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/stock_master.dart';
import '../../../../core/routing/trade_navigation.dart';
import '../../../../core/theme/price_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/price_flash.dart';
import '../../../../models/holding/holding_valuation.dart';
import '../../../../models/order/trade_order.dart';
import '../../../../providers/market_providers.dart';
import '../../../../providers/trading_account_providers.dart';

/// One live holding. It watches only its own holding and its own price.
///
/// Tapping it, or either button, opens the shared Buy/Sell ticket.
class HoldingRow extends ConsumerWidget {
  const HoldingRow({super.key, required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final holding = ref.watch(holdingProvider(symbol));
    // Just sold: the list is about to drop this row.
    if (holding == null) return const SizedBox.shrink();

    final price = ref.watch(stockPriceProvider(symbol));
    final valuation = HoldingValuation(
      holding: holding,
      lastPrice: price.currentPrice,
    );
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final pnlColor = colorForChange(valuation.profitAndLoss.paise);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: PriceFlash(
        price: price,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => openTradeTicket(context, symbol),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              symbol,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              StockMaster.find(symbol)?.companyName ?? symbol,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: muted,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _Figure(
                              formatInr(
                                valuation.profitAndLoss,
                                showPlus: true,
                              ),
                              valueKey: Key('pnl-$symbol'),
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: pnlColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            _Figure(
                              formatPercent(
                                valuation.profitAndLossBasisPoints,
                              ),
                              valueKey: Key('pnl-percent-$symbol'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: pnlColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      _Metric(
                        label: 'Qty',
                        value: '${holding.quantity}',
                        valueKey: Key('qty-$symbol'),
                      ),
                      _Metric(
                        label: 'Avg price',
                        value: formatInr(holding.averagePrice),
                        valueKey: Key('avg-$symbol'),
                      ),
                      _Metric(
                        label: 'LTP',
                        value: formatInr(valuation.lastPrice),
                        valueKey: Key('ltp-$symbol'),
                      ),
                      _Metric(
                        label: 'Value',
                        value: formatInr(valuation.marketValue),
                        valueKey: Key('value-$symbol'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: AppSpacing.sm,
                    children: [
                      TextButton(
                        key: Key('sell-$symbol'),
                        onPressed: () => openTradeTicket(
                          context,
                          symbol,
                          side: OrderSide.sell,
                        ),
                        child: const Text('Sell'),
                      ),
                      TextButton(
                        key: Key('buy-$symbol'),
                        onPressed: () => openTradeTicket(context, symbol),
                        child: const Text('Buy more'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A number that shrinks rather than overflows. Digits have equal width.
class _Figure extends StatelessWidget {
  const _Figure(this.text, {required this.valueKey, this.style});

  final String text;
  final Key valueKey;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        key: valueKey,
        style: (style ?? const TextStyle()).copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            _Figure(
              value,
              valueKey: valueKey,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
