import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../data/models/activity.dart';
import 'screens.dart';

extension AppNavigation on BuildContext {
  /// A tab or sidebar entry: starts a new history (`tab()` in the prototype).
  void openTab(AppScreen screen) => go(screen.location());

  /// A screen opened from another (`go()` in the prototype): the back arrow returns here.
  void openScreen(AppScreen screen, [Object? id]) => push(screen.location(id));
}

/// The screen on top, including the ones pushed with [AppNavigation.openScreen].
AppScreen currentScreen(GoRouter router) => AppScreen.values.asNameMap()[router.state.topRoute?.name] ?? AppScreen.home;

/// Opens what a line of activity, a notification or a toast action points to (`follow()` in the prototype).
void followTarget(BuildContext context, NavTarget target) => switch (target) {
  ConversationTarget(:final conversationId) => context.openScreen(AppScreen.conversation, conversationId),
  EscalationTarget() => context.openScreen(AppScreen.questions),
  OrderTarget(:final orderId) => context.openScreen(AppScreen.order, orderId),
};
