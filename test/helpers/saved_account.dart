import 'dart:convert';

import 'package:trading_app_021/data/repositories/trading_account_repository.dart';

import 'in_memory_store.dart';

/// A store already holding an account with ₹1,00,000 cash and [holdings], given
/// as symbol -> (quantity, total cost in paise).
InMemoryStore storeWithHoldings(Map<String, (int, int)> holdings) {
  return InMemoryStore({
    TradingAccountRepository.storageKey: jsonEncode({
      'version': 1,
      'balancePaise': 10000000,
      'holdings': [
        for (final MapEntry(:key, :value) in holdings.entries)
          {'symbol': key, 'quantity': value.$1, 'investedPaise': value.$2},
      ],
      'orders': <Object>[],
    }),
  });
}

/// At the feed's starting prices: RELIANCE +₹255.00, INFY +₹195.00 and
/// TCS -₹160.00.
const Map<String, (int, int)> sampleHoldings = {
  'RELIANCE': (10, 1400000),
  'TCS': (2, 640000),
  'INFY': (4, 600000),
};
