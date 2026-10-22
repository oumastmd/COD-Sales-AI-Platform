import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/catalog/catalog_screen.dart';
import '../features/catalog/product_screen.dart';
import '../features/cities/cities_screen.dart';
import '../features/conversations/conversations_screen.dart';
import '../features/costs/costs_screen.dart';
import '../features/couriers/couriers_screen.dart';
import '../features/gallery/gallery_screen.dart';
import '../features/home/home_screen.dart';
import '../features/human/human_screen.dart';
import '../features/learned/learned_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/orders/order_detail_screen.dart';
import '../features/orders/orders_screen.dart';
import '../features/packs/packs_screen.dart';
import '../features/questions/questions_screen.dart';
import '../features/rules/rules_screen.dart';
import '../features/sandbox/sandbox_screen.dart';
import '../features/validation/validation_screen.dart';
import '../features/welcome/intro_screen.dart';
import '../features/welcome/lock_screen.dart';
import '../features/welcome/login_screen.dart';
import '../features/more/more_screen.dart';
import '../features/placeholder/placeholder_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/stats/stats_screen.dart';
import '../theme/cod_theme.dart';
import 'screens.dart';
import 'shell/app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Screens opened with push() also get their own address and browser history entry on the web.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  final router = GoRouter(
    initialLocation: AppScreen.home.path,
    routes: [
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          for (final screen in AppScreen.values.where((s) => !s.outsideShell))
            GoRoute(name: screen.name, path: screen.path, pageBuilder: (context, state) => _page(state, _screen(screen, state))),
        ],
      ),
      for (final screen in AppScreen.values.where((s) => s.outsideShell))
        GoRoute(
          name: screen.name,
          path: screen.path,
          pageBuilder: (context, state) => _page(state, _outsideScreen(screen)),
        ),
      GoRoute(path: '/galerie', builder: (context, state) => const GalleryScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

Widget _screen(AppScreen screen, GoRouterState state) => switch (screen) {
  AppScreen.home => const HomeScreen(),
  AppScreen.validation => ValidationScreen(orderId: int.tryParse(state.uri.queryParameters['order'] ?? '')),
  AppScreen.questions => QuestionsScreen(questionId: state.uri.queryParameters['id']),
  AppScreen.conversations => const ConversationsScreen(),
  AppScreen.conversation => ConversationsScreen(conversationId: state.pathParameters['id']),
  AppScreen.orders => const OrdersScreen(),
  AppScreen.order => OrderDetailScreen(orderId: int.tryParse(state.pathParameters['id'] ?? '')),
  AppScreen.catalog => const CatalogScreen(),
  AppScreen.packs => const PacksScreen(),
  AppScreen.cities => const CitiesScreen(),
  AppScreen.couriers => const CouriersScreen(),
  AppScreen.settings => const SettingsScreen(),
  AppScreen.rules => const RulesScreen(),
  AppScreen.learned => const LearnedScreen(),
  AppScreen.sandbox => const SandboxScreen(),
  AppScreen.costs => const CostsScreen(),
  AppScreen.stats => const StatsScreen(),
  AppScreen.notifications => const NotificationsScreen(),
  AppScreen.human => const HumanScreen(),
  AppScreen.product => ProductScreen(productId: state.pathParameters['id'] ?? ''),
  AppScreen.more => const MoreScreen(),
  _ => PlaceholderScreen(screen: screen),
};

Widget _outsideScreen(AppScreen screen) => switch (screen) {
  AppScreen.intro => const IntroScreen(),
  AppScreen.login => const LoginScreen(),
  AppScreen.lock => const LockScreen(),
  _ => OutsidePlaceholderScreen(screen: screen),
};

/// Screens come in like `.screen` of the prototype: fade and rise by 8 px, 220 ms; nothing when animations are reduced.
Page<void> _page(GoRouterState state, Widget child) => CustomTransitionPage<void>(
  key: state.pageKey,
  name: state.name,
  child: child,
  transitionDuration: CodMotion.durationBase,
  reverseTransitionDuration: Duration.zero,
  transitionsBuilder: (context, animation, secondaryAnimation, child) {
    if (MediaQuery.of(context).disableAnimations) return child;
    final t = CurvedAnimation(parent: animation, curve: CodMotion.easeEnter);
    return FadeTransition(
      opacity: t,
      child: AnimatedBuilder(
        animation: t,
        builder: (context, child) => Transform.translate(offset: Offset(0, 8 * (1 - t.value)), child: child),
        child: child,
      ),
    );
  },
);
