import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/stock_master.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/order_side_badge.dart';
import '../../../data/services/order_executor.dart';
import '../../../models/order/trade_order.dart';
import '../../../models/stock/stock.dart';
import '../../../providers/trading_account_providers.dart';
import '../providers/quantity_input.dart';
import 'widgets/ticket_quote_card.dart';
import 'widgets/ticket_summary.dart';

/// Simulated market order ticket for one stock.
class TradeTicketScreen extends ConsumerStatefulWidget {
  const TradeTicketScreen({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
  });

  final String symbol;
  final OrderSide initialSide;

  @override
  ConsumerState<TradeTicketScreen> createState() => _TradeTicketScreenState();
}

class _TradeTicketScreenState extends ConsumerState<TradeTicketScreen> {
  final TextEditingController _quantity = TextEditingController();
  late OrderSide _side = widget.initialSide;
  bool _edited = false;
  bool _submitting = false;

  /// Why the last submission failed. Cleared as soon as the order changes.
  OrderError? _failure;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final quantity = QuantityInput.parse(_quantity.text).quantity;
    // The flag is set before any await, so a second tap cannot get through.
    if (_submitting || quantity == null) return;
    setState(() {
      _submitting = true;
      _failure = null;
    });
    FocusScope.of(context).unfocus();

    final result = await ref.read(tradingAccountProvider.notifier).placeOrder(
          symbol: widget.symbol,
          side: _side,
          quantity: quantity,
        );
    if (!mounted) return;

    switch (result) {
      case OrderAccepted(:final order):
        context.pushReplacement(AppRoutes.orderConfirmationFor(order.id));
      case OrderRejected(:final error):
        setState(() {
          _submitting = false;
          _failure = error;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = StockMaster.find(widget.symbol);
    if (stock == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order')),
        body: const EmptyState(
          icon: Icons.error_outline,
          title: 'Stock not found',
          message: 'This stock is not available for trading.',
        ),
      );
    }

    // Leaving mid-save would hide the outcome of the order.
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        key: const Key('screen-ticket'),
        appBar: AppBar(title: Text('${_side.label} ${stock.symbol}')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _buildForm(stock),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(Stock stock) {
    final input = QuantityInput.parse(_quantity.text);
    final notice = ref.watch(tradingAccountProvider.select((s) => s.notice));

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (notice != null) ...[
            Text(
              notice,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TicketQuoteCard(stock: stock),
          const SizedBox(height: AppSpacing.lg),
          SegmentedButton<OrderSide>(
            segments: [
              for (final side in OrderSide.values)
                ButtonSegment(
                  value: side,
                  label: Text(side.label, key: Key('side-${side.name}')),
                ),
            ],
            selected: {_side},
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor:
                  colorForSide(_side).withValues(alpha: 0.2),
              selectedForegroundColor: colorForSide(_side),
            ),
            onSelectionChanged: _submitting
                ? null
                : (selection) => setState(() {
                      _side = selection.first;
                      _failure = null;
                    }),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            key: const Key('quantity-field'),
            controller: _quantity,
            enabled: !_submitting,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Quantity',
              hintText: 'Number of shares',
              border: const OutlineInputBorder(),
              errorText: _edited ? input.error : null,
            ),
            onChanged: (_) => setState(() {
              _edited = true;
              _failure = null;
            }),
            onSubmitted: (_) => FocusScope.of(context).unfocus(),
          ),
          const SizedBox(height: AppSpacing.lg),
          TicketSummary(
            symbol: stock.symbol,
            side: _side,
            quantity: input.quantity,
            submitting: _submitting,
            failure: _failure,
            onSubmit: _submit,
          ),
        ],
      ),
    );
  }
}
