import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/order_side_badge.dart';
import '../../../../models/order/trade_order.dart';

/// One history entry. Its prices are the recorded ones and never change.
class OrderTile extends StatelessWidget {
  const OrderTile({super.key, required this.order});

  final TradeOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Row(
              children: [
                OrderSideBadge(side: order.side),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    order.symbol,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatInr(order.total),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${order.quantity} × ${formatInr(order.executionPrice)}',
                    style: muted,
                  ),
                ),
                Text(order.status.code, style: muted),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(formatDateTime(order.executedAt), style: muted),
            ),
          ],
        ),
      ),
    );
  }
}
