import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/musika_theme.dart';
import 'core/widgets/splash_screen.dart';

class MusikaApp extends ConsumerWidget {
  /// Shows the animated intro while the app boots.
  final bool showSplash;

  const MusikaApp({super.key, this.showSplash = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Musika — Find your mix',
      debugShowCheckedModeBanner: false,
      theme: musikaTheme(),
      routerConfig: router,
      builder: (context, child) {
        final content = child ?? const SizedBox.shrink();
        if (!showSplash) return content;
        return SplashOverlay(child: content);
      },
    );
  }
}
