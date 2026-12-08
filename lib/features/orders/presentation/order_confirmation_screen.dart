import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/detail_line.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/order_side_badge.dart';
import '../../../models/order/trade_order.dart';
import '../../../providers/trading_account_providers.dart';

/// Shows a saved order. It can only display orders that are in history.
class OrderConfirmationScreen extends ConsumerWidget {
  const OrderConfirmationScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(
      tradingAccountProvider.select((s) => s.account.orderById(orderId)),
    );

    return Scaffold(
      key: const Key('screen-confirmation'),
      appBar: AppBar(title: const Text('Order confirmation')),
      body: SafeArea(
        child: order == null
            ? EmptyState(
                icon: Icons.error_outline,
                title: 'Order not found',
                message: 'There is no record of this order.',
                action: FilledButton(
                  onPressed: () => context.go(AppRoutes.market),
                  child: const Text('Back to Market'),
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: _Receipt(order: order),
                ),
              ),
      ),
    );
  }
}

class _Receipt extends StatelessWidget {
  const _Receipt({required this.order});

  final TradeOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.check_circle, size: 64, color: AppColors.gain),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${order.side.label} order completed',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      OrderSideBadge(side: order.side),
                      const SizedBox(width: AppSpacing.sm),
                      Text(order.symbol, style: theme.textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(order.companyName, style: theme.textTheme.bodyMedium),
                  const Divider(height: AppSpacing.xl),
                  DetailLine(label: 'Quantity', value: '${order.quantity}'),
                  DetailLine(
                    label: 'Execution price',
                    value: formatInr(order.executionPrice),
                  ),
                  DetailLine(
                    label: 'Order value',
                    value: formatInr(order.total),
                    emphasised: true,
                  ),
                  DetailLine(
                    label: 'Wallet balance',
                    value: formatInr(order.balanceAfter),
                  ),
                  DetailLine(label: 'Order ID', value: order.id),
                  DetailLine(
                    label: 'Executed',
                    value: formatDateTime(order.executedAt),
                  ),
                  DetailLine(label: 'Status', value: order.status.code),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () => context.go(AppRoutes.orders),
            child: const Text('View Orders'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: () => context.go(AppRoutes.holdings),
            child: const Text('View Holdings'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: () => context.go(AppRoutes.market),
            child: const Text('Back to Market'),
          ),
        ],
      ),
    );
  }
}
