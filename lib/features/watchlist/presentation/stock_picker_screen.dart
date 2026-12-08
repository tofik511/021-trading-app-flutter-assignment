import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/stock_master.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../models/stock/stock.dart';
import '../providers/watchlist_controller.dart';
import 'widgets/stock_picker_tile.dart';
import 'widgets/watchlist_feedback.dart';

/// Picks which stocks a watchlist holds. Nothing changes until Save.
class StockPickerScreen extends ConsumerStatefulWidget {
  const StockPickerScreen({super.key, required this.watchlistId});

  final String watchlistId;

  @override
  ConsumerState<StockPickerScreen> createState() => _StockPickerScreenState();
}

class _StockPickerScreenState extends ConsumerState<StockPickerScreen> {
  static const double _maxContentWidth = 720;
  static const double _minHeightToLift = 360;

  final TextEditingController _search = TextEditingController();
  late final Set<String> _original;
  late final Set<String> _selected;
  String _query = '';

  @override
  void initState() {
    super.initState();
    final watchlist =
        ref.read(watchlistControllerProvider).byId(widget.watchlistId);
    _original = {...?watchlist?.symbols};
    _selected = {..._original};
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Stock> get _matches {
    final query = _query.trim().toLowerCase();
    return [
      for (final stock in StockMaster.all)
        if (stock.symbol.toLowerCase().contains(query) ||
            stock.companyName.toLowerCase().contains(query))
          stock,
    ];
  }

  bool get _hasChanges =>
      _selected.length != _original.length ||
      !_selected.containsAll(_original);

  void _toggle(String symbol, bool selected) {
    setState(() {
      selected ? _selected.add(symbol) : _selected.remove(symbol);
    });
  }

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final result = ref.read(watchlistControllerProvider.notifier).setStocks(
      widget.watchlistId,
      [
        for (final stock in StockMaster.all)
          if (_selected.contains(stock.symbol)) stock.symbol,
      ],
    );
    context.pop();
    await reportWatchlistError(messenger, result);
  }

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(
      watchlistControllerProvider.select(
        (state) => state.byId(widget.watchlistId)?.name,
      ),
    );
    if (name == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add stocks')),
        body: const EmptyState(
          icon: Icons.error_outline,
          title: 'Watchlist not found',
          message: 'Go back and choose another watchlist.',
        ),
      );
    }

    final matches = _matches;
    // Keeps Save above the keyboard, unless the screen is too short for both.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final visibleHeight = MediaQuery.sizeOf(context).height - keyboard;
    final lift = visibleHeight >= _minHeightToLift ? keyboard : 0.0;

    return Scaffold(
      appBar: AppBar(title: Text('Add to $name')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search symbol or company',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close),
                              onPressed: _clearSearch,
                            ),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                if (_original.length == StockMaster.all.length)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    child: Text(
                      'All stocks are already in this watchlist. Untick any you '
                      'want to remove.',
                    ),
                  ),
                Expanded(
                  child: matches.isEmpty
                      ? EmptyState(
                          icon: Icons.search_off,
                          title: 'No matching stocks',
                          message: 'Try a different symbol or company name.',
                          action: TextButton(
                            onPressed: _clearSearch,
                            child: const Text('Show all stocks'),
                          ),
                        )
                      : ListView.builder(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: matches.length,
                          itemBuilder: (context, index) {
                            final stock = matches[index];
                            return StockPickerTile(
                              key: ValueKey<String>('pick-${stock.symbol}'),
                              stock: stock,
                              selected: _selected.contains(stock.symbol),
                              alreadyAdded: _original.contains(stock.symbol),
                              onChanged: (value) => _toggle(stock.symbol, value),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(bottom: lift),
        child: SafeArea(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('picker-save'),
                    onPressed: _hasChanges ? _save : null,
                    child: Text('Save (${_selected.length} selected)'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
