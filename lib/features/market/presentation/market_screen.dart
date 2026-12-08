import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/routing/trade_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/stock_price_row.dart';
import '../providers/market_overview_providers.dart';
import 'widgets/feed_settings_sheet.dart';
import 'widgets/market_sort_bar.dart';
import 'widgets/market_summary_card.dart';

/// The screen watches no prices itself; each row and the summary subscribe to
/// what they need.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  static const double _maxContentWidth = 720;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('screen-market'),
      appBar: AppBar(
        title: const _Title(),
        actions: [
          IconButton(
            tooltip: 'Feed settings',
            icon: const Icon(Icons.tune),
            onPressed: () => showFeedSettingsSheet(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: const CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  sliver: SliverToBoxAdapter(child: MarketSummaryCard()),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  sliver: SliverToBoxAdapter(child: MarketSortBar()),
                ),
                SliverPadding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  sliver: _StockList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppConstants.shortName, style: textTheme.titleMedium),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.circle, size: 8, color: AppColors.accent),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                'SIMULATED MARKET',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Rebuilds only when the display order changes, not on price ticks.
class _StockList extends ConsumerWidget {
  const _StockList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symbols = ref.watch(marketOrderProvider);
    return SliverList.builder(
      itemCount: symbols.length,
      // Lets a row keep its state and subscription when it changes position.
      findChildIndexCallback: (key) {
        if (key is! ValueKey<String>) return null;
        final index = symbols.indexOf(key.value);
        return index < 0 ? null : index;
      },
      itemBuilder: (context, index) {
        final symbol = symbols[index];
        // The outer key identifies the list child; spacing stays inside it.
        return Padding(
          key: ValueKey<String>(symbol),
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: StockPriceRow(
            symbol: symbol,
            onTap: () => openTradeTicket(context, symbol),
          ),
        );
      },
    );
  }
}
