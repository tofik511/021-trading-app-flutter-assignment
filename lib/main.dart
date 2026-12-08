import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/datasources/key_value_store.dart';
import 'providers/storage_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  KeyValueStore store;
  try {
    store = await SharedPreferencesStore.open();
  } catch (error) {
    debugPrint('Could not open local storage: $error');
    store = const UnavailableStore();
  }

  runApp(
    ProviderScope(
      overrides: [keyValueStoreProvider.overrideWithValue(store)],
      child: const TradingApp(),
    ),
  );
}
