import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../providers/trading_account_providers.dart';
import '../../wallet/presentation/widgets/wallet_summary_card.dart';
import 'widgets/order_tile.dart';

/// Wallet summary and order history, newest first. Watches no market prices.
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(orderHistoryProvider);
    final notice = ref.watch(tradingAccountProvider.select((s) => s.notice));

    return Scaffold(
      key: const Key('screen-orders'),
      appBar: AppBar(title: const Text('Orders')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            // One scroll view, so the history is not squeezed by the wallet
            // card on a short screen.
            child: CustomScrollView(
              slivers: [
                if (notice != null)
                  SliverPadding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        notice,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                const SliverPadding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  sliver: SliverToBoxAdapter(child: WalletSummaryCard()),
                ),
                if (orders.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'No orders yet',
                      message: 'Tap a stock in Market to buy or sell it.',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    sliver: SliverList.builder(
                      itemCount: orders.length,
                      itemBuilder: (context, index) => Padding(
                        key: ValueKey<String>(orders[index].id),
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: OrderTile(order: orders[index]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
