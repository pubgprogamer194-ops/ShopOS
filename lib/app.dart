import 'package:flutter/material.dart';

import 'screens/lock_screen.dart';
import 'screens/login_screen.dart';
import 'scope.dart';
import 'shell.dart';
import 'store.dart';
import 'theme.dart';

class ShopOSApp extends StatelessWidget {
  const ShopOSApp({super.key, required this.workspace});

  final Workspace workspace;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: workspace,
      builder: (context, _) {
        return ShopScope(
          workspace: workspace,
          child: MaterialApp(
            title: 'ShopOS',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            scrollBehavior: const _ShopScrollBehavior(),
            builder: (context, child) {
              return Directionality(
                textDirection: workspace.urdu ? TextDirection.rtl : TextDirection.ltr,
                child: MediaQuery.withClampedTextScaling(
                  minScaleFactor: 0.9,
                  maxScaleFactor: 1.25,
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            home: const RootGate(),
          ),
        );
      },
    );
  }
}

class _ShopScrollBehavior extends MaterialScrollBehavior {
  const _ShopScrollBehavior();

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) {
    return child;
  }
}

class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final stage = !shop.hasAccount ? 'login' : (shop.locked ? 'lock' : 'shop');

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 0.985, end: 1.0).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey(stage),
        child: switch (stage) {
          'login' => const LoginScreen(),
          'lock' => const LockScreen(),
          _ => const ShopShell(),
        },
      ),
    );
  }
}

/// Shared page transition so every tab switch feels like the same physical
/// surface moving, not a browser navigating.
Route<T> shopRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, animation, secondary) => page,
    transitionsBuilder: (context, animation, secondary, child) {
      final curve = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curve,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.035), end: Offset.zero).animate(curve),
          child: child,
        ),
      );
    },
  );
}
