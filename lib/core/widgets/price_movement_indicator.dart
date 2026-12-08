import 'package:flutter/material.dart';

import '../../models/market/stock_price.dart';
import '../theme/price_colors.dart';

/// Arrow showing the direction of the latest tick.
class PriceMovementIndicator extends StatelessWidget {
  const PriceMovementIndicator({super.key, required this.direction});

  final PriceDirection direction;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (direction) {
      PriceDirection.up => (Icons.arrow_drop_up, 'Price up'),
      PriceDirection.down => (Icons.arrow_drop_down, 'Price down'),
      PriceDirection.unchanged => (Icons.remove, 'Price unchanged'),
    };
    return SizedBox.square(
      dimension: 20,
      child: Icon(
        icon,
        size: direction == PriceDirection.unchanged ? 12 : 20,
        color: colorForDirection(direction),
        semanticLabel: label,
      ),
    );
  }
}
