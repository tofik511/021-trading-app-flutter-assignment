import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/market_config.dart';
import '../../../../providers/market_providers.dart';
import 'market_summary_card.dart';

Future<void> showFeedSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (_) => const _FeedSettingsSheet(),
  );
}

/// Debug control for switching the shared feed between its two modes.
class _FeedSettingsSheet extends ConsumerWidget {
  const _FeedSettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(marketFeedModeProvider);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Market feed',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            SegmentedButton<MarketFeedMode>(
              segments: const [
                ButtonSegment(
                  value: MarketFeedMode.normal,
                  label: Text('Normal'),
                ),
                ButtonSegment(
                  value: MarketFeedMode.stress,
                  label: Text('Stress'),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (selection) => ref
                  .read(marketFeedModeProvider.notifier)
                  .select(selection.single),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(describeFeed(mode), key: const Key('sheet-feed-rate')),
          ],
        ),
      ),
    );
  }
}
