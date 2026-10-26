import '../screens.dart';
import 'nav_badges.dart';

/// Badge of a sidebar or « Plus » entry: count and whether it is urgent (red) or neutral (`bcls`).
(int, bool) entryBadge(AppScreen screen, NavBadges b) => switch (screen) {
  AppScreen.home => (b.home, false),
  AppScreen.questions => (b.questions, true),
  AppScreen.conversations => (b.unreadConversations, false),
  AppScreen.human => (b.humanRequests, true),
  AppScreen.validation => (b.toValidate, true),
  AppScreen.products => (b.catalogAlerts, false),
  AppScreen.learned => (b.learned, false),
  _ => (0, false),
};

/// Badge of a tab of the mobile bar (always red).
int tabBadge(AppScreen tab, NavBadges b) => switch (tab) {
  AppScreen.home => b.home,
  AppScreen.conversations => b.unreadConversations,
  AppScreen.orders => b.toValidate,
  AppScreen.products => b.catalogAlerts,
  _ => 0,
};
