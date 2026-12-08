import 'dart:convert';

import '../../models/watchlist/watchlist.dart';
import '../datasources/key_value_store.dart';

/// What was found in storage.
class StoredWatchlists {
  const StoredWatchlists({
    this.watchlists,
    this.selectedId,
    this.wasDamaged = false,
  });

  /// Null when nothing usable is stored (such as on first launch). An empty
  /// list means the user deleted every watchlist.
  final List<Watchlist>? watchlists;
  final String? selectedId;

  /// Some or all of the stored data could not be read.
  final bool wasDamaged;
}

/// Reads and writes all watchlists as one JSON document, so a save is never
/// half applied.
class WatchlistRepository {
  WatchlistRepository(this._store);

  static const String storageKey = 'watchlists.v1';

  /// Holds a copy of damaged data before it is overwritten.
  static const String backupKey = 'watchlists.v1.backup';

  final KeyValueStore _store;
  String? _damagedData;

  bool get canSave => _store.isAvailable;

  StoredWatchlists load() {
    String? raw;
    try {
      raw = _store.getString(storageKey);
      if (raw == null) return const StoredWatchlists();

      final Object? document = jsonDecode(raw);
      if (document
          case {'version': 1, 'watchlists': final List<Object?> items}) {
        final byId = <String, Watchlist>{};
        var damaged = false;
        for (final item in items) {
          final watchlist = Watchlist.tryFromJson(item);
          final storedCount = switch (item) {
            {'symbols': final List<Object?> symbols} => symbols.length,
            _ => 0,
          };
          if (watchlist == null ||
              byId.containsKey(watchlist.id) ||
              watchlist.symbols.length != storedCount) {
            damaged = true;
          }
          if (watchlist != null) {
            byId.putIfAbsent(watchlist.id, () => watchlist);
          }
        }
        if (damaged) _damagedData = raw;

        return StoredWatchlists(
          // If every entry was unreadable, treat it as nothing stored.
          watchlists:
              byId.isEmpty && items.isNotEmpty ? null : byId.values.toList(),
          selectedId: switch (document) {
            {'selectedId': final String id} => id,
            _ => null,
          },
          wasDamaged: damaged,
        );
      }
    } catch (_) {
      // Invalid JSON or a value of the wrong type.
    }
    _damagedData = raw;
    return const StoredWatchlists(wasDamaged: true);
  }

  Future<void> save(List<Watchlist> watchlists, String? selectedId) async {
    // Encoded before any await, so it reflects the state at the time of call.
    final document = jsonEncode({
      'version': 1,
      'selectedId': selectedId,
      'watchlists': [for (final watchlist in watchlists) watchlist.toJson()],
    });
    final damaged = _damagedData;
    if (damaged != null) {
      await _store.setString(backupKey, damaged);
      _damagedData = null;
    }
    await _store.setString(storageKey, document);
  }
}
