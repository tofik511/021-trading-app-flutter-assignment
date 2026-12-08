import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/data/datasources/key_value_store.dart';
import 'package:trading_app_021/data/repositories/watchlist_repository.dart';
import 'package:trading_app_021/features/watchlist/providers/watchlist_controller.dart';
import 'package:trading_app_021/features/watchlist/providers/watchlist_state.dart';
import 'package:trading_app_021/models/watchlist/watchlist.dart';
import 'package:trading_app_021/providers/storage_providers.dart';

import '../helpers/in_memory_store.dart';

void main() {
  late InMemoryStore store;
  late DateTime now;

  /// Each call is like a fresh app launch over the same storage.
  ProviderContainer launch([KeyValueStore? other]) {
    final container = ProviderContainer(
      overrides: [
        keyValueStoreProvider.overrideWithValue(other ?? store),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    store = InMemoryStore();
    now = DateTime(2026);
  });

  WatchlistState stateOf(ProviderContainer c) =>
      c.read(watchlistControllerProvider);
  WatchlistController controllerOf(ProviderContainer c) =>
      c.read(watchlistControllerProvider.notifier);
  Watchlist selectedOf(ProviderContainer c) => stateOf(c).selected!;

  test('first launch provides an empty default watchlist', () {
    final app = launch();

    expect(stateOf(app).watchlists, hasLength(1));
    expect(selectedOf(app).name, 'My Watchlist');
    expect(selectedOf(app).symbols, isEmpty);
    expect(stateOf(app).notice, isNull);
    expect(store.writes, 0);
  });

  test('creates, selects and renames with unique ids', () async {
    final app = launch();
    final controller = controllerOf(app);

    expect(await controller.create('  Banks '), isNull);
    final banks = selectedOf(app);
    expect(banks.name, 'Banks');
    expect(banks.createdAt, now);
    expect(await controller.create('Tech'), isNull);
    expect(
      stateOf(app).watchlists.map((w) => w.id).toSet(),
      hasLength(3),
      reason: 'ids stay unique even with an unchanged clock',
    );

    now = DateTime(2026, 2);
    expect(await controller.rename(banks.id, 'Lenders'), isNull);
    final renamed = stateOf(app).byId(banks.id)!;
    expect(renamed.name, 'Lenders');
    expect(renamed.createdAt, DateTime(2026));
    expect(renamed.updatedAt, DateTime(2026, 2));
  });

  test('rejects empty, blank, long and duplicate names', () async {
    final controller = controllerOf(launch());

    expect(await controller.create(''), WatchlistError.emptyName);
    expect(await controller.create('   '), WatchlistError.emptyName);
    expect(await controller.create('x' * 31), WatchlistError.nameTooLong);
    expect(
      await controller.create(' my watchlist '),
      WatchlistError.duplicateName,
    );
    expect(await controller.rename('default', ' '), WatchlistError.emptyName);
    expect(await controller.rename('default', 'MY WATCHLIST'), isNull);
    expect(await controller.rename('nope', 'A'), WatchlistError.notFound);
  });

  test('deleting the selected watchlist selects a neighbour', () async {
    final app = launch();
    final controller = controllerOf(app);
    await controller.create('A');
    await controller.create('B');
    final a = stateOf(app).watchlists[1];
    await controller.select(a.id);

    expect(await controller.delete(a.id), isNull);
    expect(selectedOf(app).name, 'B');

    await controller.delete(selectedOf(app).id);
    expect(selectedOf(app).name, 'My Watchlist');
    await controller.delete(selectedOf(app).id);
    expect(stateOf(app).watchlists, isEmpty);
    expect(stateOf(app).selectedId, isNull);

    // Deleting everything is remembered; the default does not come back.
    expect(stateOf(launch()).watchlists, isEmpty);
  });

  test('adds and removes stocks, preventing duplicates', () async {
    final app = launch();
    final controller = controllerOf(app);

    expect(await controller.addStock('default', 'TCS'), isNull);
    expect(await controller.addStock('default', 'INFY'), isNull);
    expect(
      await controller.addStock('default', 'TCS'),
      WatchlistError.duplicateStock,
    );
    expect(
      await controller.addStock('default', 'WIPRO'),
      WatchlistError.invalidSymbol,
    );
    expect(selectedOf(app).symbols, ['TCS', 'INFY']);

    expect(await controller.removeStock('default', 'TCS'), isNull);
    expect(
      await controller.removeStock('default', 'TCS'),
      WatchlistError.stockNotFound,
    );
    expect(selectedOf(app).symbols, ['INFY']);
  });

  test('setStocks keeps order, appends new and ignores repeats', () async {
    final app = launch();
    final controller = controllerOf(app);
    await controller.setStocks('default', ['SBIN', 'ITC', 'LT']);

    await controller.setStocks('default', ['TCS', 'LT', 'SBIN', 'TCS']);
    expect(selectedOf(app).symbols, ['SBIN', 'LT', 'TCS']);

    expect(
      await controller.setStocks('default', ['TCS', 'BAD']),
      WatchlistError.invalidSymbol,
    );
    final writes = store.writes;
    await controller.setStocks('default', ['TCS', 'LT', 'SBIN']);
    expect(store.writes, writes, reason: 'no change, no write');
  });

  test('reorders stocks and rejects bad positions', () async {
    final app = launch();
    final controller = controllerOf(app);
    await controller.setStocks('default', ['TCS', 'INFY', 'ITC']);

    expect(await controller.moveStock('default', 0, 2), isNull);
    expect(selectedOf(app).symbols, ['INFY', 'ITC', 'TCS']);
    expect(
      await controller.moveStock('default', 0, 3),
      WatchlistError.stockNotFound,
    );
  });

  test('restores names, order and selection after a restart', () async {
    final first = launch();
    final controller = controllerOf(first);
    await controller.create('Tech');
    final id = selectedOf(first).id;
    await controller.setStocks(id, ['TCS', 'INFY', 'ITC']);
    await controller.moveStock(id, 2, 0);
    await controller.rename(id, 'Favourites');
    await controller.removeStock(id, 'INFY');

    final second = launch();

    expect(stateOf(second).watchlists, stateOf(first).watchlists);
    expect(selectedOf(second).name, 'Favourites');
    expect(selectedOf(second).symbols, ['ITC', 'TCS']);
    expect(store.values.values.single, isNot(contains('Paise')));
  });

  test('rapid reorders are saved in order', () async {
    final app = launch();
    final controller = controllerOf(app);
    await controller.setStocks('default', ['TCS', 'INFY', 'ITC']);
    // The first write is slowest; it must not overwrite later ones.
    store.delays.addAll(const [
      Duration(milliseconds: 30),
      Duration(milliseconds: 10),
      Duration.zero,
    ]);

    await Future.wait([
      controller.moveStock('default', 0, 1),
      controller.moveStock('default', 0, 2),
      controller.moveStock('default', 0, 1),
    ]);

    expect(
      stateOf(launch()).selected!.symbols,
      selectedOf(app).symbols,
    );
  });

  test('reports a failed save and recovers on the next one', () async {
    final app = launch();
    final controller = controllerOf(app);
    store.failWrites = true;

    expect(
      await controller.addStock('default', 'TCS'),
      WatchlistError.saveFailed,
    );
    expect(selectedOf(app).symbols, ['TCS']);

    store.failWrites = false;
    expect(await controller.addStock('default', 'ITC'), isNull);
    expect(stateOf(launch()).selected!.symbols, ['TCS', 'ITC']);
  });

  test('unavailable storage warns and fails saves', () async {
    final app = launch(const UnavailableStore());

    expect(stateOf(app).notice, contains('unavailable'));
    expect(
      await controllerOf(app).create('A'),
      WatchlistError.saveFailed,
    );
  });

  test('corrupted data falls back safely and is backed up', () async {
    const key = WatchlistRepository.storageKey;
    for (final bad in ['not json', '[]', '{"version":9,"watchlists":[]}']) {
      store = InMemoryStore({key: bad});
      final app = launch();

      expect(selectedOf(app).name, 'My Watchlist', reason: bad);
      expect(stateOf(app).notice, isNotNull, reason: bad);
      expect(store.values[key], bad, reason: 'untouched until a change');

      await controllerOf(app).addStock('default', 'TCS');
      expect(store.values[WatchlistRepository.backupKey], bad);
    }
  });

  test('keeps valid entries and drops invalid symbols', () {
    store = InMemoryStore({
      WatchlistRepository.storageKey: '{"version":1,"selectedId":"gone",'
          '"watchlists":[42,{"id":"a","name":"A",'
          '"symbols":["TCS","BAD","TCS",7],'
          '"createdAt":"2026-01-01","updatedAt":"2026-01-01"}]}',
    });

    final app = launch();

    expect(stateOf(app).watchlists, hasLength(1));
    expect(selectedOf(app).symbols, ['TCS']);
    expect(stateOf(app).notice, isNotNull);
  });
}
