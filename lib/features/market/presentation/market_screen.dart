import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';

/// Phase 1 shell; the feature itself is built in a later phase.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('screen-market'),
      appBar: AppBar(title: const Text('Market')),
      body: const EmptyState(
        icon: Icons.show_chart,
        title: 'No live prices yet',
        message: 'The market feed is not connected yet.',
      ),
    );
  }
}
