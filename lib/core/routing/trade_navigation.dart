import 'package:flutter/material.dart';

/// The single entry point to the Buy/Sell ticket for a preselected stock.
///
/// The ticket does not exist yet, so this says so. When it does, only this
/// function changes to open its route.
void openTradeTicket(BuildContext context, String symbol) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text('Trading $symbol is not available yet.')),
    );
}
