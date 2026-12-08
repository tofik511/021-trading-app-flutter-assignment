import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/stock_master.dart';
import '../../../data/repositories/watchlist_repository.dart';
import '../../../models/watchlist/watchlist.dart';
import '../../../providers/storage_providers.dart';
import 'watchlist_state.dart';

final watchlistRepositoryProvider = Provider<WatchlistRepository>(
  (ref) => WatchlistRepository(ref.watch(keyValueStoreProvider)),
);

final watchlistControllerProvider =
    NotifierProvider<WatchlistController, WatchlistState>(
  WatchlistController.new,
);

/// All watchlist rules. State changes at once; saving follows in call order.
class WatchlistController extends Notifier<WatchlistState> {
  static const int maxNameLength = 30;
  static const String defaultId = 'default';
  static const String defaultName = 'My Watchlist';

  Future<void> _pendingSave = Future<void>.value();

  @override
  WatchlistState build() {
    final repository = ref.watch(watchlistRepositoryProvider);
    final stored = repository.load();
    final watchlists = stored.watchlists ?? [_defaultWatchlist()];

    String? selectedId = stored.selectedId;
    if (!watchlists.any((w) => w.id == selectedId)) {
      selectedId = watchlists.isEmpty ? null : watchlists.first.id;
    }

    String? notice;
    if (!repository.canSave) {
      notice = "Storage is unavailable, so changes won't be saved.";
    } else if (stored.wasDamaged) {
      notice = 'Some saved watchlist data could not be read.';
    }

    return WatchlistState(
      watchlists: watchlists,
      selectedId: selectedId,
      notice: notice,
    );
  }

  /// Checks a name. Names are unique, ignoring case and outer spaces.
  WatchlistError? validateName(String name, {String? excludingId}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return WatchlistError.emptyName;
    if (trimmed.length > maxNameLength) return WatchlistError.nameTooLong;
    final lower = trimmed.toLowerCase();
    final taken = state.watchlists.any(
      (w) => w.id != excludingId && w.name.toLowerCase() == lower,
    );
    return taken ? WatchlistError.duplicateName : null;
  }

  /// Creates an empty watchlist and selects it.
  Future<WatchlistError?> create(String name) async {
    final error = validateName(name);
    if (error != null) return error;
    final now = ref.read(clockProvider)();
    final watchlist = Watchlist(
      id: _newId(now),
      name: name.trim(),
      symbols: const [],
      createdAt: now,
      updatedAt: now,
    );
    return _commit([...state.watchlists, watchlist], watchlist.id);
  }

  Future<WatchlistError?> rename(String id, String name) async {
    final watchlist = state.byId(id);
    if (watchlist == null) return WatchlistError.notFound;
    final error = validateName(name, excludingId: id);
    if (error != null) return error;
    if (watchlist.name == name.trim()) return null;
    return _replace(watchlist.copyWith(name: name.trim()));
  }

  /// Deletes a watchlist. If it was selected, a neighbour is selected.
  Future<WatchlistError?> delete(String id) async {
    final index = state.watchlists.indexWhere((w) => w.id == id);
    if (index < 0) return WatchlistError.notFound;
    final remaining = [...state.watchlists]..removeAt(index);
    var selectedId = state.selectedId;
    if (selectedId == id) {
      selectedId = remaining.isEmpty
          ? null
          : remaining[index.clamp(0, remaining.length - 1)].id;
    }
    return _commit(remaining, selectedId);
  }

  Future<WatchlistError?> select(String id) async {
    if (state.byId(id) == null) return WatchlistError.notFound;
    if (state.selectedId == id) return null;
    return _commit(state.watchlists, id);
  }

  Future<WatchlistError?> addStock(String id, String symbol, {int? at}) async {
    final watchlist = state.byId(id);
    if (watchlist == null) return WatchlistError.notFound;
    if (StockMaster.find(symbol) == null) return WatchlistError.invalidSymbol;
    if (watchlist.symbols.contains(symbol)) {
      return WatchlistError.duplicateStock;
    }
    final symbols = [...watchlist.symbols];
    symbols.insert((at ?? symbols.length).clamp(0, symbols.length), symbol);
    return _replace(watchlist.copyWith(symbols: symbols));
  }

  Future<WatchlistError?> removeStock(String id, String symbol) async {
    final watchlist = state.byId(id);
    if (watchlist == null) return WatchlistError.notFound;
    if (!watchlist.symbols.contains(symbol)) {
      return WatchlistError.stockNotFound;
    }
    return _replace(
      watchlist.copyWith(
        symbols: watchlist.symbols.where((s) => s != symbol),
      ),
    );
  }

  /// Makes the list contain exactly [wanted]. Kept stocks stay in their order;
  /// new ones are appended.
  Future<WatchlistError?> setStocks(String id, Iterable<String> wanted) async {
    final watchlist = state.byId(id);
    if (watchlist == null) return WatchlistError.notFound;
    final target = <String>{...wanted};
    if (target.any((s) => StockMaster.find(s) == null)) {
      return WatchlistError.invalidSymbol;
    }
    final symbols = <String>{
      ...watchlist.symbols.where(target.contains),
      ...target,
    }.toList();
    final unchanged = symbols.length == watchlist.symbols.length &&
        symbols.every(watchlist.symbols.contains);
    if (unchanged) return null;
    return _replace(watchlist.copyWith(symbols: symbols));
  }

  /// Moves the stock at [from] so that it ends up at index [to].
  Future<WatchlistError?> moveStock(String id, int from, int to) async {
    final watchlist = state.byId(id);
    if (watchlist == null) return WatchlistError.notFound;
    final length = watchlist.symbols.length;
    if (from < 0 || from >= length || to < 0 || to >= length) {
      return WatchlistError.stockNotFound;
    }
    if (from == to) return null;
    final symbols = [...watchlist.symbols];
    symbols.insert(to, symbols.removeAt(from));
    return _replace(watchlist.copyWith(symbols: symbols));
  }

  void dismissNotice() {
    state = WatchlistState(
      watchlists: state.watchlists,
      selectedId: state.selectedId,
    );
  }

  Watchlist _defaultWatchlist() {
    final now = ref.read(clockProvider)();
    return Watchlist(
      id: defaultId,
      name: defaultName,
      symbols: const [],
      createdAt: now,
      updatedAt: now,
    );
  }

  String _newId(DateTime now) {
    final base = 'wl-${now.microsecondsSinceEpoch}';
    var id = base;
    for (var n = 2; state.byId(id) != null; n++) {
      id = '$base-$n';
    }
    return id;
  }

  Future<WatchlistError?> _replace(Watchlist changed) {
    final stamped = changed.copyWith(updatedAt: ref.read(clockProvider)());
    return _commit(
      [for (final w in state.watchlists) w.id == stamped.id ? stamped : w],
      state.selectedId,
    );
  }

  /// Applies the new state immediately, then saves. Saves are chained, so rapid
  /// changes are written in order and the newest one wins.
  Future<WatchlistError?> _commit(
    List<Watchlist> watchlists,
    String? selectedId,
  ) async {
    state = WatchlistState(
      watchlists: watchlists,
      selectedId: selectedId,
      notice: state.notice,
    );
    final repository = ref.read(watchlistRepositoryProvider);
    final save =
        _pendingSave.then((_) => repository.save(watchlists, selectedId));
    _pendingSave = save.catchError((Object _) {});
    try {
      await save;
      return null;
    } catch (_) {
      return WatchlistError.saveFailed;
    }
  }
}
