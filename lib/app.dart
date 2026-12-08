import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/market_providers.dart';

class TradingApp extends ConsumerStatefulWidget {
  const TradingApp({super.key});

  @override
  ConsumerState<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends ConsumerState<TradingApp> {
  late final AppLifecycleListener _lifecycle;

  /// Whether the feed was running when the app was hidden.
  bool _feedPaused = false;

  @override
  void initState() {
    super.initState();
    // No prices are generated while nobody can see them. They carry on from
    // where they were when the app returns.
    _lifecycle = AppLifecycleListener(onHide: _pauseFeed, onShow: _resumeFeed);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _pauseFeed() {
    final service = ref.read(marketDataServiceProvider);
    if (!service.isRunning) return;
    _feedPaused = true;
    service.stop();
  }

  void _resumeFeed() {
    if (!_feedPaused) return;
    _feedPaused = false;
    ref.read(marketDataServiceProvider).start();
  }

  @override
  Widget build(BuildContext context) {
    // Starts the market feed with the app. The service instance never changes,
    // so this does not cause rebuilds.
    ref.watch(marketDataServiceProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
