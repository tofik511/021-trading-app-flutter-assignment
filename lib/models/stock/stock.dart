import 'package:flutter/foundation.dart';

import '../../core/utils/money.dart';

/// Static reference data for a tradable stock. Live prices are not stored here.
@immutable
class Stock {
  const Stock({
    required this.symbol,
    required this.companyName,
    required this.initialPrice,
    required this.previousClose,
  });

  final String symbol;
  final String companyName;
  final Money initialPrice;
  final Money previousClose;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Stock &&
          other.symbol == symbol &&
          other.companyName == companyName &&
          other.initialPrice == initialPrice &&
          other.previousClose == previousClose;

  @override
  int get hashCode =>
      Object.hash(symbol, companyName, initialPrice, previousClose);

  @override
  String toString() => 'Stock($symbol)';
}
