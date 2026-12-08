import 'package:flutter/material.dart';

import '../../models/market/stock_price.dart';
import '../theme/price_colors.dart';

/// Briefly tints the background behind [child] when [price] moves.
///
/// Only the tint is rebuilt on animation frames; [child] is not.
class PriceFlash extends StatefulWidget {
  const PriceFlash({super.key, required this.price, required this.child});

  static const Duration duration = Duration(milliseconds: 300);
  static const double peakOpacity = 0.18;

  final StockPrice price;
  final Widget child;

  @override
  State<PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<PriceFlash>
    with SingleTickerProviderStateMixin {
  // Starts completed, so a row does not flash when first shown.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: PriceFlash.duration,
    value: 1,
  );
  Color _color = Colors.transparent;

  @override
  void didUpdateWidget(PriceFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.price == oldWidget.price) return;

    if (widget.price.direction == PriceDirection.unchanged) {
      _controller.value = 1; // Back to neutral at once.
    } else {
      // Restarting from zero means the newest direction always wins.
      _color = colorForDirection(widget.price.direction);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => ColoredBox(
        color: _color.withValues(
          alpha: PriceFlash.peakOpacity * (1 - _controller.value),
        ),
        child: child,
      ),
    );
  }
}
