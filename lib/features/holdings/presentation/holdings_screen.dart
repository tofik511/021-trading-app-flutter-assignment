import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';

/// Phase 1 shell; the feature itself is built in a later phase.
class HoldingsScreen extends StatelessWidget {
  const HoldingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('screen-holdings'),
      appBar: AppBar(title: const Text('Holdings')),
      body: const EmptyState(
        icon: Icons.pie_chart_outline,
        title: 'No holdings yet',
        message: 'Stocks you buy will appear here.',
      ),
    );
  }
}
