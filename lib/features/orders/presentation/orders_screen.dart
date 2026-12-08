import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';

/// Phase 1 shell; the feature itself is built in a later phase.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('screen-orders'),
      appBar: AppBar(title: const Text('Orders')),
      body: const EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'No orders yet',
        message: 'Order placement is not available yet.',
      ),
    );
  }
}
