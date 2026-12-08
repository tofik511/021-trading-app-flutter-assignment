import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/detail_line.dart';
import '../../../../providers/trading_account_providers.dart';

/// Available cash and the cost of current holdings.
class WalletSummaryCard extends ConsumerWidget {
  const WalletSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            DetailLine(
              label: 'Available cash',
              value: formatInr(ref.watch(walletBalanceProvider)),
              valueKey: const Key('wallet-balance'),
              emphasised: true,
            ),
            DetailLine(
              label: 'Invested (at cost)',
              value: formatInr(ref.watch(investedAmountProvider)),
              valueKey: const Key('wallet-invested'),
            ),
          ],
        ),
      ),
    );
  }
}
