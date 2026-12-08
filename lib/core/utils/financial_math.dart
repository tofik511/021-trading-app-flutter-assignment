import 'money.dart';

/// Integer division rounded to the nearest whole number, with exact halves
/// rounded away from zero (2.5 -> 3, -2.5 -> -3).
///
/// This is the single rounding rule used by the app.
int divideRounded(int numerator, int denominator) {
  if (denominator <= 0) {
    throw ArgumentError.value(denominator, 'denominator', 'must be positive');
  }
  final magnitude = numerator.abs();
  var quotient = magnitude ~/ denominator;
  if ((magnitude % denominator) * 2 >= denominator) quotient++;
  return numerator < 0 ? -quotient : quotient;
}

/// [change] as a share of [base] in basis points (1% = 100).
///
/// Returns 0 when [base] is not positive, such as an empty portfolio.
int changeInBasisPoints({required Money change, required Money base}) {
  if (!base.isPositive) return 0;
  return divideRounded(change.paise * 10000, base.paise);
}
