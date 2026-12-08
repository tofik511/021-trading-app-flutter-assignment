import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/app.dart';
import 'package:trading_app_021/core/widgets/stock_price_row.dart';
import 'package:trading_app_021/features/watchlist/presentation/watchlist_screen.dart';
import 'package:trading_app_021/features/watchlist/providers/watchlist_controller.dart';
import 'package:trading_app_021/providers/market_providers.dart';
import 'package:trading_app_021/providers/storage_providers.dart';

import '../helpers/in_memory_store.dart';
import '../helpers/market_test_harness.dart';

void main() {
  late ControlledMarket market;
  late InMemoryStore store;

  /// Starts the app on the Watchlist tab with [lists] already saved.
  Future<void> openWatchlists(
    WidgetTester tester, [
    Map<String, List<String>>? lists,
  ]) async {
    useScreenSize(tester, const Size(500, 1200));
    market = ControlledMarket();
    addTearDown(market.service.dispose);
    store = lists == null
        ? InMemoryStore()
        : InMemoryStore.withWatchlists(lists);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketDataServiceProvider.overrideWithValue(market.service),
          keyValueStoreProvider.overrideWithValue(store),
        ],
        child: const TradingApp(),
      ),
    );
    await tester.tap(find.widgetWithText(NavigationDestination, 'Watchlist'));
    await tester.pumpAndSettle();
  }

  List<String> savedSymbols(WidgetTester tester) => ProviderScope.containerOf(
        tester.element(find.byType(TradingApp)),
      ).read(watchlistControllerProvider).selected!.symbols;

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Visible watchlist symbols, top to bottom.
  List<String> shownOrder(WidgetTester tester) {
    final rows = tester.widgetList<StockPriceRow>(find.byType(StockPriceRow));
    final symbols = [for (final row in rows) row.symbol];
    double top(String s) => tester.getTopLeft(rowOf(s)).dy;
    return symbols..sort((a, b) => top(a).compareTo(top(b)));
  }

  testWidgets('shows the default watchlist empty state', (tester) async {
    await openWatchlists(tester);

    expect(find.text('Watchlists'), findsOneWidget);
    expect(find.text('My Watchlist (0)'), findsOneWidget);
    expect(find.text('No stocks in this watchlist yet.'), findsOneWidget);
    expect(find.text('Add stocks'), findsOneWidget);
  });

  testWidgets('renders rows and switches between watchlists', (tester) async {
    await openWatchlists(tester, {
      'Tech': ['TCS', 'INFY'],
      'Banks': ['SBIN'],
    });

    expect(shownOrder(tester), ['TCS', 'INFY']);
    expect(find.text('2 stocks'), findsOneWidget);
    expect(inRow('TCS', find.text('₹3,120.00')), findsOneWidget);
    expect(inRow('TCS', find.text('Tata Consultancy Services')), findsOneWidget);

    await tapAndSettle(tester, find.text('Banks (1)'));

    expect(shownOrder(tester), ['SBIN']);
    expect(find.text('1 stock'), findsOneWidget);
  });

  testWidgets('the picker adds several stocks and marks added ones', (
    tester,
  ) async {
    await openWatchlists(tester, {
      'Tech': ['TCS'],
    });
    await tapAndSettle(tester, find.text('Add stocks'));

    Finder pick(String s) => find.byKey(ValueKey<String>('pick-$s'));
    expect(find.byType(Checkbox), findsNWidgets(10));
    expect(
      find.descendant(of: pick('TCS'), matching: find.text('Added')),
      findsOneWidget,
    );
    final save = find.byKey(const Key('picker-save'));
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    await tapAndSettle(tester, pick('ITC'));
    await tapAndSettle(tester, pick('INFY'));
    await tapAndSettle(tester, save);

    expect(shownOrder(tester), ['TCS', 'INFY', 'ITC']);
    expect(find.text('Tech (3)'), findsOneWidget);
  });

  testWidgets('the picker searches symbol and company name', (tester) async {
    await openWatchlists(tester);
    await tapAndSettle(tester, find.text('Add stocks'));

    await tester.enterText(find.byType(TextField), 'consultancy');
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsOneWidget);
    expect(find.text('TCS'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'bank');
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsNWidgets(4));

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching stocks'), findsOneWidget);

    await tapAndSettle(tester, find.text('Show all stocks'));
    expect(find.byType(Checkbox), findsNWidgets(10));
  });

  testWidgets('the picker says when every stock is added', (tester) async {
    await openWatchlists(tester, {
      'All': [
        'RELIANCE',
        'TCS',
        'INFY',
        'HDFCBANK',
        'ICICIBANK',
        'SBIN',
        'ITC',
        'LT',
        'BHARTIARTL',
        'AXISBANK',
      ],
    });
    await tapAndSettle(tester, find.text('Add stocks'));

    expect(
      find.textContaining('All stocks are already in this watchlist'),
      findsOneWidget,
    );
  });

  testWidgets('dragging reorders, saves and keeps prices live', (tester) async {
    await openWatchlists(tester, {
      'Mine': ['RELIANCE', 'TCS', 'INFY'],
    });
    final handle = inRow('RELIANCE', find.byIcon(Icons.drag_handle));
    final start = tester.getCenter(handle);
    final end = Offset(start.dx, tester.getBottomLeft(rowOf('INFY')).dy + 20);

    final gesture = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 100));
    for (var step = 1; step <= 10; step++) {
      await gesture.moveTo(Offset.lerp(start, end, step / 10)!);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(shownOrder(tester), ['TCS', 'INFY', 'RELIANCE']);
    expect(savedSymbols(tester), ['TCS', 'INFY', 'RELIANCE']);
    expect(store.writes, 1);

    await market.tick(tester, 'RELIANCE', 100);
    expect(inRow('RELIANCE', find.text('₹1,426.50')), findsOneWidget);
    expect(inRow('TCS', find.text('₹3,120.00')), findsOneWidget);
  });

  testWidgets('a stock can be removed and restored', (tester) async {
    await openWatchlists(tester, {
      'Mine': ['TCS', 'INFY', 'ITC'],
    });

    await tapAndSettle(tester, find.byTooltip('Remove INFY'));
    expect(shownOrder(tester), ['TCS', 'ITC']);
    expect(find.text('Removed INFY'), findsOneWidget);

    await tapAndSettle(tester, find.text('Undo'));
    expect(shownOrder(tester), ['TCS', 'INFY', 'ITC']);
  });

  testWidgets('create, rename and delete with confirmation', (tester) async {
    await openWatchlists(tester);

    await tapAndSettle(tester, find.byTooltip('Create watchlist'));
    await tester.enterText(find.byType(TextField), '   ');
    await tapAndSettle(tester, find.text('Create'));
    expect(find.text('Enter a name for the watchlist.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Energy');
    await tapAndSettle(tester, find.text('Create'));
    expect(find.text('Energy (0)'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Manage watchlist'));
    await tapAndSettle(tester, find.text('Rename'));
    await tester.enterText(find.byType(TextField), 'Power');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Rename'));
    expect(find.text('Power (0)'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Manage watchlist'));
    await tapAndSettle(tester, find.text('Delete'));
    await tapAndSettle(tester, find.text('Cancel'));
    expect(find.text('Power (0)'), findsOneWidget);

    for (var i = 0; i < 2; i++) {
      await tapAndSettle(tester, find.byTooltip('Manage watchlist'));
      await tapAndSettle(tester, find.text('Delete'));
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Delete'));
    }
    expect(find.text('No watchlists yet'), findsOneWidget);
    expect(find.text('Create watchlist'), findsOneWidget);
  });

  testWidgets('the same stock has one price in every watchlist', (
    tester,
  ) async {
    await openWatchlists(tester, {
      'One': ['TCS'],
      'Two': ['INFY', 'TCS'],
    });

    await market.tick(tester, 'TCS', 500);
    expect(inRow('TCS', find.text('₹3,125.00')), findsOneWidget);

    await tapAndSettle(tester, find.text('Two (2)'));
    expect(inRow('TCS', find.text('₹3,125.00')), findsOneWidget);
  });

  testWidgets('a tick rebuilds one row and never writes storage', (
    tester,
  ) async {
    await openWatchlists(tester, {
      'Mine': ['TCS', 'INFY'],
    });

    final rebuilt = <String>[];
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      final widget = element.widget;
      if (widget is StockPriceRow) rebuilt.add(widget.symbol);
      if (widget is WatchlistScreen) rebuilt.add('screen');
    };
    await market.tick(tester, 'INFY', 5);
    debugOnRebuildDirtyWidget = null;

    // The hidden Market tab is paused, so only the visible row rebuilds.
    expect(rebuilt, ['INFY']);
    expect(store.writes, 0);
  });

  testWidgets('tapping a row opens the ticket for that stock', (tester) async {
    await openWatchlists(tester, {
      'Mine': ['LT'],
    });

    await tapAndSettle(tester, rowOf('LT'));

    expect(find.byKey(const Key('screen-ticket')), findsOneWidget);
    expect(find.text('Buy LT'), findsWidgets);
  });
}
