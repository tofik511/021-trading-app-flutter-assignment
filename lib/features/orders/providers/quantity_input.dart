import '../../../core/constants/order_rules.dart';

/// The result of reading the quantity field.
class QuantityInput {
  const QuantityInput._({this.quantity, this.error});

  factory QuantityInput.parse(String text) {
    final value = text.trim();
    if (value.isEmpty) {
      return const QuantityInput._(error: 'Enter a quantity.');
    }
    if (value.startsWith('-')) {
      return const QuantityInput._(error: _notPositive);
    }
    if (!_digits.hasMatch(value)) {
      return const QuantityInput._(error: 'Use whole numbers only.');
    }
    // tryParse is null only when the digits exceed the integer range.
    final quantity = int.tryParse(value);
    if (quantity == null || quantity > OrderRules.maxQuantity) {
      return const QuantityInput._(
        error: 'Maximum ${OrderRules.maxQuantity} shares per order.',
      );
    }
    if (quantity == 0) return const QuantityInput._(error: _notPositive);
    return QuantityInput._(quantity: quantity);
  }

  static const String _notPositive = 'Quantity must be greater than zero.';
  static final RegExp _digits = RegExp(r'^[0-9]+$');

  /// Set when the text is a valid quantity.
  final int? quantity;

  /// Set when it is not.
  final String? error;
}
