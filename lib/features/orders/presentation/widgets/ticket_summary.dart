import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/detail_line.dart';
import '../../../../core/widgets/order_side_badge.dart';
import '../../../../data/services/order_executor.dart';
import '../../../../models/order/trade_order.dart';
import '../../../../providers/market_providers.dart';
import '../../../../providers/trading_account_providers.dart';

/// Estimated value, what is available, any problem, and the submit button.
///
/// The estimate follows the live price. It is only a guide: the order executes
/// at the price read when it is submitted.
class TicketSummary extends ConsumerWidget {
  const TicketSummary({
    super.key,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.submitting,
    required this.failure,
    required this.onSubmit,
  });

  final String symbol;
  final OrderSide side;

  /// Null while the quantity field is not valid.
  final int? quantity;
  final bool submitting;
  final OrderError? failure;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final price = ref.watch(stockPriceProvider(symbol)).currentPrice;
    final balance = ref.watch(walletBalanceProvider);
    final held = ref.watch(heldQuantityProvider(symbol));

    final quantity = this.quantity;
    final estimate = quantity == null ? null : price * quantity;

    // While submitting, the account may change under this order; do not report
    // that as a problem with it.
    OrderError? problem;
    if (!submitting && quantity != null) {
      if (side == OrderSide.buy && estimate! > balance) {
        problem = OrderError.insufficientFunds;
      } else if (side == OrderSide.sell && quantity > held) {
        problem = OrderError.insufficientHoldings;
      }
    }
    final message = (problem ?? failure)?.message;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                DetailLine(
                  label: 'Estimated value',
                  value: estimate == null ? '—' : formatInr(estimate),
                  valueKey: const Key('estimated-value'),
                  emphasised: true,
                ),
                if (side == OrderSide.buy)
                  DetailLine(
                    label: 'Available balance',
                    value: formatInr(balance),
                    valueKey: const Key('ticket-available'),
                  )
                else
                  DetailLine(
                    label: 'Available to sell',
                    value: '$held shares',
                    valueKey: const Key('ticket-available'),
                  ),
              ],
            ),
          ),
        ),
        if (message != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Text(
              message,
              key: const Key('order-error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          key: const Key('submit-order'),
          style: FilledButton.styleFrom(
            backgroundColor: colorForSide(side),
            foregroundColor: Colors.black,
            minimumSize: const Size.fromHeight(52),
          ),
          onPressed:
              submitting || quantity == null || problem != null
                  ? null
                  : onSubmit,
          child: submitting
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text('${side.label} $symbol'),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Simulated market order. It executes at the latest price when you '
          'submit, which may differ from the estimate.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
