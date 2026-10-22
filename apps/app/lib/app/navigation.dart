import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../data/models/activity.dart';
import '../theme/cod_tokens.dart';
import 'screens.dart';

extension AppNavigation on BuildContext {
  /// A tab or sidebar entry: starts a new history (`tab()` in the prototype).
  void openTab(AppScreen screen) => go(screen.location());

  /// `back()` of the prototype: the screen before this one, or home when there is none.
  void goBack() {
    final router = GoRouter.of(this);
    router.canPop() ? router.pop() : go(AppScreen.home.location());
  }

  /// A screen opened from another (`go()` in the prototype): the back arrow returns here.
  void openScreen(AppScreen screen, [Object? id]) => push(screen.location(id));
}

/// The screen on top, including the ones pushed with [AppNavigation.openScreen].
AppScreen currentScreen(GoRouter router) => AppScreen.values.asNameMap()[router.state.topRoute?.name] ?? AppScreen.home;

/// Opens what a line of activity, a notification or a toast action points to (`follow()` in the prototype).
void followTarget(BuildContext context, NavTarget target) => switch (target) {
  ConversationTarget(:final conversationId) => context.openConversation(conversationId),
  EscalationTarget(:final escalationId) => context.openQuestion(escalationId),
  OrderTarget(:final orderId) => context.openScreen(AppScreen.order, orderId),
};

extension QuestionNavigation on BuildContext {
  /// Opens « Questions de l’IA » on the question [id] (`openEsc`), or on the first one.
  void openQuestion([String? id]) => push(id == null ? AppScreen.questions.location() : '${AppScreen.questions.location()}?id=$id');
}

extension ConversationNavigation on BuildContext {
  /// Opens a conversation (`openConv`): replaces the one shown when already in the conversations area
  /// (desktop list, or another conversation), otherwise pushes it so the back arrow returns.
  void openConversation(String id) {
    final screen = currentScreen(GoRouter.of(this));
    final replace = screen == AppScreen.conversation || (isDesktop && screen == AppScreen.conversations);
    final path = AppScreen.conversation.location(id);
    replace ? go(path) : push(path);
  }
}
