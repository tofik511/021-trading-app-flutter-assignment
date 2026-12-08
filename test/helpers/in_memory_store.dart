import 'dart:convert';

import 'package:trading_app_021/data/datasources/key_value_store.dart';
import 'package:trading_app_021/data/repositories/watchlist_repository.dart';

class InMemoryStore implements KeyValueStore {
  InMemoryStore([Map<String, String>? initial]) : values = {...?initial};

  /// A store already holding watchlists named after the keys of [lists].
  factory InMemoryStore.withWatchlists(Map<String, List<String>> lists) {
    final time = DateTime(2026).toIso8601String();
    return InMemoryStore({
      WatchlistRepository.storageKey: jsonEncode({
        'version': 1,
        'selectedId': lists.keys.firstOrNull,
        'watchlists': [
          for (final MapEntry(:key, :value) in lists.entries)
            {
              'id': key,
              'name': key,
              'symbols': value,
              'createdAt': time,
              'updatedAt': time,
            },
        ],
      }),
    });
  }

  final Map<String, String> values;
  int writes = 0;
  bool failWrites = false;

  /// Delays used by successive writes, to test write ordering.
  final List<Duration> delays = [];

  @override
  bool get isAvailable => true;

  @override
  String? getString(String key) => values[key];

  @override
  Future<void> setString(String key, String value) async {
    if (delays.isNotEmpty) await Future<void>.delayed(delays.removeAt(0));
    if (failWrites) throw StateError('disk full');
    writes++;
    values[key] = value;
  }
}
