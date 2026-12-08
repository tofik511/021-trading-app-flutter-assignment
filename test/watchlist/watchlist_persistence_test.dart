import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:trading_app_021/data/datasources/key_value_store.dart';
import 'package:trading_app_021/data/repositories/watchlist_repository.dart';
import 'package:trading_app_021/models/watchlist/watchlist.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('round trips through SharedPreferences', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final watchlist = Watchlist(
      id: 'wl-1',
      name: 'Tech',
      symbols: const ['INFY', 'TCS'],
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026, 2),
    );

    final before = WatchlistRepository(await SharedPreferencesStore.open());
    expect(before.load().watchlists, isNull);
    await before.save([watchlist], 'wl-1');

    // A new store reads from the backend again, as after a restart.
    final after = WatchlistRepository(await SharedPreferencesStore.open());
    final stored = after.load();

    expect(stored.watchlists, [watchlist]);
    expect(stored.selectedId, 'wl-1');
    expect(stored.wasDamaged, isFalse);
  });
}
