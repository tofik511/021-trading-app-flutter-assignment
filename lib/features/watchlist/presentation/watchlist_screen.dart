import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';

/// Phase 1 shell; the feature itself is built in a later phase.
class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('screen-watchlist'),
      appBar: AppBar(title: const Text('Watchlist')),
      body: const EmptyState(
        icon: Icons.bookmark_border,
        title: 'No watchlists yet',
        message: 'Watchlist management is not available yet.',
      ),
    );
  }
}
