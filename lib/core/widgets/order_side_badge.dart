import 'package:flutter/material.dart';

import '../../models/order/trade_order.dart';
import '../constants/app_spacing.dart';
import '../theme/app_colors.dart';

Color colorForSide(OrderSide side) =>
    side == OrderSide.buy ? AppColors.gain : AppColors.loss;

/// A small BUY or SELL tag.
class OrderSideBadge extends StatelessWidget {
  const OrderSideBadge({super.key, required this.side});

  final OrderSide side;

  @override
  Widget build(BuildContext context) {
    final color = colorForSide(side);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppSpacing.xs),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          side.code,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}
