import 'package:flutter/material.dart';

import '../../providers/watchlist_state.dart';

/// Shows the error from [operation], if any.
///
/// Take [messenger] from the context before any await.
Future<void> reportWatchlistError(
  ScaffoldMessengerState messenger,
  Future<WatchlistError?> operation,
) async {
  final error = await operation;
  if (error == null || !messenger.mounted) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(error.message)));
}
