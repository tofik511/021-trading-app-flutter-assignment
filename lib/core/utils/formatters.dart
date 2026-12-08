import 'money.dart';

/// Formats [amount] with Indian digit grouping, e.g. `₹12,34,567.05`.
///
/// Negative amounts get a leading `-`. Set [showPlus] to prefix gains with `+`.
String formatInr(Money amount, {bool showPlus = false}) {
  final magnitude = amount.paise.abs();
  final rupees = _groupIndian((magnitude ~/ 100).toString());
  final paise = (magnitude % 100).toString().padLeft(2, '0');
  return '${_sign(amount.paise, showPlus)}₹$rupees.$paise';
}

/// Formats basis points as a signed percentage, e.g. `+1.25%`.
String formatPercent(int basisPoints) {
  final magnitude = basisPoints.abs();
  final fraction = (magnitude % 100).toString().padLeft(2, '0');
  return '${_sign(basisPoints, true)}${magnitude ~/ 100}.$fraction%';
}

String _sign(int value, bool showPlus) {
  if (value < 0) return '-';
  return showPlus && value > 0 ? '+' : '';
}

/// Groups the last three digits, then every two: 1234567 -> 12,34,567.
String _groupIndian(String digits) {
  if (digits.length <= 3) return digits;
  var head = digits.substring(0, digits.length - 3);
  final groups = <String>[digits.substring(digits.length - 3)];
  while (head.length > 2) {
    groups.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  groups.insert(0, head);
  return groups.join(',');
}

/// Formats a local date and time, e.g. `08 Dec 2026, 17:34:05`.
String formatDateTime(DateTime time) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(time.day)} ${months[time.month - 1]} ${time.year}, '
      '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
}
