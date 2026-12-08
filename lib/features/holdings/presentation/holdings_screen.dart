import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../providers/trading_account_providers.dart';
import '../providers/holdings_providers.dart';
import 'widgets/holding_row.dart';
import 'widgets/holdings_sort_menu.dart';
import 'widgets/portfolio_summary_card.dart';

/// The screen watches no prices itself; the summary and each row subscribe to
/// what they need.
class HoldingsScreen extends ConsumerWidget {
  const HoldingsScreen({super.key});

  static const double _maxContentWidth = 720;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEmpty = ref.watch(holdingsProvider.select((h) => h.isEmpty));
    final notice = ref.watch(tradingAccountProvider.select((s) => s.notice));

    return Scaffold(
      key: const Key('screen-holdings'),
      appBar: AppBar(title: const Text('Holdings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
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
                if (isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.pie_chart_outline,
                      title: 'No stocks held',
                      message: 'Stocks you buy will appear here with their '
                          'live value and profit or loss.',
                      action: FilledButton(
                        key: const Key('go-to-market'),
                        onPressed: () => context.go(AppRoutes.market),
                        child: const Text('Explore Market'),
                      ),
                    ),
                  )
                else ...const [
                  SliverPadding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    sliver: SliverToBoxAdapter(child: PortfolioSummaryCard()),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    sliver: SliverToBoxAdapter(child: HoldingsSortMenu()),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    sliver: _HoldingList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rebuilds only when the display order changes, not on price ticks.
class _HoldingList extends ConsumerWidget {
  const _HoldingList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbols = ref.watch(holdingsOrderProvider);
    return SliverList.builder(
      itemCount: symbols.length,
      // Lets a row keep its state and subscription when it changes position.
      findChildIndexCallback: (key) {
        if (key is! ValueKey<String>) return null;
        final index = symbols.indexOf(key.value);
        return index < 0 ? null : index;
      },
      itemBuilder: (context, index) => Padding(
        key: ValueKey<String>(symbols[index]),
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: HoldingRow(symbol: symbols[index]),
      ),
    );
  }
}
