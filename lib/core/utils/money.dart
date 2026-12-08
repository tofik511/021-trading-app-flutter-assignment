import 'package:flutter/foundation.dart';

/// An INR amount held as a whole number of paise.
///
/// No operation here accepts or returns a double, so floating point error
/// cannot enter monetary calculations.
@immutable
final class Money implements Comparable<Money> {
  const Money.fromPaise(this.paise);

  static const Money zero = Money.fromPaise(0);

  final int paise;

  bool get isZero => paise == 0;
  bool get isPositive => paise > 0;
  bool get isNegative => paise < 0;

  Money operator +(Money other) => Money.fromPaise(paise + other.paise);
  Money operator -(Money other) => Money.fromPaise(paise - other.paise);
  Money operator -() => Money.fromPaise(-paise);

  /// Multiplies by a whole share quantity.
  Money operator *(int quantity) => Money.fromPaise(paise * quantity);

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => 'Money($paise paise)';
}
