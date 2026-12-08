import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app_021/features/holdings/providers/holdings_sort.dart';
import 'package:trading_app_021/models/holding/holding_valuation.dart';

import 'portfolio_calculations_test.dart' show valuation;

void main() {
  final valuations = <HoldingValuation>[
    valuation(10, 1400000, 142550), // +25500, value 1425500
    valuation(2, 640000, 312000, 'TCS'), // -16000, value 624000
    valuation(4, 600000, 154875, 'INFY'), // +19500, value 619500
  ];

  const expected = {
    HoldingsSort.highestProfit: ['RELIANCE', 'INFY', 'TCS'],
    HoldingsSort.lowestProfit: ['TCS', 'INFY', 'RELIANCE'],
    HoldingsSort.symbol: ['INFY', 'RELIANCE', 'TCS'],
    HoldingsSort.highestValue: ['RELIANCE', 'TCS', 'INFY'],
    HoldingsSort.lowestValue: ['INFY', 'TCS', 'RELIANCE'],
  };

  for (final MapEntry(key: sort, value: order) in expected.entries) {
    test('sorts by ${sort.label}', () {
      expect(sortHoldings(valuations, sort), order);
    });
  }

  test('ties are broken by symbol, whatever the input order', () {
    final tied = [
      valuation(1, 100, 100, 'TCS'),
      valuation(1, 100, 100, 'ITC'),
      valuation(1, 100, 100, 'LT'),
    ];

    for (final sort in HoldingsSort.values) {
      expect(sortHoldings(tied, sort), ['ITC', 'LT', 'TCS'], reason: sort.name);
      expect(
        sortHoldings(tied.reversed, sort),
        ['ITC', 'LT', 'TCS'],
        reason: sort.name,
      );
    }
  });

  test('does not change the input list', () {
    final before = [for (final v in valuations) v.symbol];

    sortHoldings(valuations, HoldingsSort.symbol);

    expect([for (final v in valuations) v.symbol], before);
  });
}
