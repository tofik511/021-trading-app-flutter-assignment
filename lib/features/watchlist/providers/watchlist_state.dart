import 'package:flutter/foundation.dart';

import '../../../models/watchlist/watchlist.dart';

/// Why a watchlist operation did not fully succeed.
enum WatchlistError {
  emptyName('Enter a name for the watchlist.'),
  nameTooLong('Use 30 characters or fewer.'),
  duplicateName('A watchlist with this name already exists.'),
  notFound('That watchlist no longer exists.'),
  invalidSymbol('That stock is not available.'),
  duplicateStock('That stock is already in this watchlist.'),
  stockNotFound('That stock is not in this watchlist.'),
  saveFailed("Couldn't save. This change will be lost when the app closes.");

  const WatchlistError(this.message);

  final String message;
}

@immutable
class WatchlistState {
  WatchlistState({
    required Iterable<Watchlist> watchlists,
    required this.selectedId,
    this.notice,
  }) : watchlists = List.unmodifiable(watchlists);

  final List<Watchlist> watchlists;

  /// Null only when there are no watchlists.
  final String? selectedId;

  /// A message about loading saved data, shown until dismissed.
  final String? notice;

  Watchlist? byId(String id) {
    for (final watchlist in watchlists) {
      if (watchlist.id == id) return watchlist;
    }
    return null;
  }

  Watchlist? get selected {
    final id = selectedId;
    return id == null ? null : byId(id);
  }
}
