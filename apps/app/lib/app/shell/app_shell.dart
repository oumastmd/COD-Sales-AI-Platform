import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../theme/cod_tokens.dart';
import '../app_state.dart';
import '../navigation.dart';
import '../screens.dart';
import 'global_banners.dart';
import 'side_nav.dart';
import 'tab_bar.dart';

/// The frame of the app (`shell`): sidebar on desktop, banners, the current screen,
/// and the bottom bar on the 5 main screens on mobile.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(demoBarVisibleProvider);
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
                  Expanded(child: _Main(bottomRoom: demo ? _demoBarRoomDesktop : 0, child: child)),
                ],
              );
            }
            return SafeArea(
              bottom: false,
              child: _Main(
                // The demo bar takes the place of the tab bar, and the screens leave room for it (`demo-on`).
                bottomBar: AppScreen.tabs.contains(screen) && !demo ? CodTabBar(current: screen) : null,
                bottomRoom: demo ? _demoBarRoom : 0,
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Space kept under the screens on mobile while the demo bar floats over them.
const double _demoBarRoom = 112;

/// The same on a wide window: the footer's padding is 110 px instead of 16.
const double _demoBarRoomDesktop = 94;

class _Main extends StatelessWidget {
  const _Main({required this.child, this.bottomBar, this.bottomRoom = 0});

  final Widget child;
  final Widget? bottomBar;
  final double bottomRoom;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const GlobalBanners(),
      Expanded(child: Padding(padding: EdgeInsets.only(bottom: bottomRoom), child: ClipRect(child: child))),
      ?bottomBar,
    ],
  );
}
