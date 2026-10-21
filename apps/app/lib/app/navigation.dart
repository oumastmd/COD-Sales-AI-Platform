import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'screens.dart';

extension AppNavigation on BuildContext {
  /// A tab or sidebar entry: starts a new history (`tab()` in the prototype).
  void openTab(AppScreen screen) => go(screen.location());

  /// A screen opened from another (`go()` in the prototype): the back arrow returns here.
  void openScreen(AppScreen screen, [Object? id]) => push(screen.location(id));
}

/// The screen on top, including the ones pushed with [AppNavigation.openScreen].
AppScreen currentScreen(GoRouter router) => AppScreen.values.asNameMap()[router.state.topRoute?.name] ?? AppScreen.home;
