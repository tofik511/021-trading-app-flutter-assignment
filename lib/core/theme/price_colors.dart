import 'package:flutter/material.dart';

import '../../models/market/stock_price.dart';
import 'app_colors.dart';

/// Green for a positive amount, red for negative, muted for zero.
Color colorForChange(int change) {
  if (change > 0) return AppColors.gain;
  if (change < 0) return AppColors.loss;
  return AppColors.textSecondary;
}

Color colorForDirection(PriceDirection direction) => switch (direction) {
      PriceDirection.up => AppColors.gain,
      PriceDirection.down => AppColors.loss,
      PriceDirection.unchanged => AppColors.textSecondary,
    };
