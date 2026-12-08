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
            child: Column(
              children: [
                if (notice != null)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      notice,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: WalletSummaryCard(),
                ),
                Expanded(
                  child: orders.isEmpty
                      ? const EmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: 'No orders yet',
                          message: 'Tap a stock in Market to buy or sell it.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                          itemCount: orders.length,
                          itemBuilder: (context, index) => Padding(
                            key: ValueKey<String>(orders[index].id),
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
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
