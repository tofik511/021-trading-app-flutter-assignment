import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';

/// Placeholder; the holdings list is built in a later phase.
class HoldingsScreen extends StatelessWidget {
  const HoldingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('screen-holdings'),
      appBar: AppBar(title: const Text('Holdings')),
      body: const EmptyState(
        icon: Icons.pie_chart_outline,
        title: 'Holdings view not built yet',
        message: 'Shares you buy are saved. The Sell ticket shows how many you hold.',
      ),
    );
  }
}
