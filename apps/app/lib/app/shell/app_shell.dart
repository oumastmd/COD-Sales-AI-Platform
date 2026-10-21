import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/cod_tokens.dart';
import '../navigation.dart';
import '../screens.dart';
import 'global_banners.dart';
import 'side_nav.dart';
import 'tab_bar.dart';

/// The frame of the app (`shell`): sidebar on desktop, banners, the current screen,
/// and the bottom bar on the 5 main screens on mobile.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final router = GoRouter.of(context);
    return ColoredBox(
      color: c.bg,
      child: Material(
        type: MaterialType.transparency,
        child: ListenableBuilder(
          listenable: router.routerDelegate,
          builder: (context, _) {
            final screen = currentScreen(router);
            if (context.isDesktop) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SideNav(current: screen, rail: screen == AppScreen.orders),
                  Expanded(child: _Main(child: child)),
                ],
              );
            }
            return SafeArea(
              bottom: false,
              child: _Main(
                bottomBar: AppScreen.tabs.contains(screen) ? CodTabBar(current: screen) : null,
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Main extends StatelessWidget {
  const _Main({required this.child, this.bottomBar});

  final Widget child;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const GlobalBanners(),
      Expanded(child: ClipRect(child: child)),
      ?bottomBar,
    ],
  );
}
