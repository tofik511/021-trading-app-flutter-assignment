import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

bool _pushing = false;

/// Pushes [location], ignoring further requests until the next frame, so two
/// quick taps cannot stack the same screen. Once that frame is drawn, the new
/// route blocks taps on the one below.
void pushOnce(BuildContext context, String location) {
  if (_pushing) return;
  _pushing = true;
  WidgetsBinding.instance.addPostFrameCallback((_) => _pushing = false);
  context.push(location);
}
