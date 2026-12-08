import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/datasources/key_value_store.dart';

/// Opened before the app starts and supplied with an override in `main`.
final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => throw UnimplementedError('keyValueStoreProvider is not overridden'),
);

/// The current time, replaceable in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
