import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import 'home_activity.dart';
import 'home_header.dart';
import 'home_pulse_card.dart';
import 'home_state.dart';
import 'home_today.dart';
import 'home_todo.dart';

/// « Accueil »: what needs the seller now, what the AI just did, and today's figures
/// (a second column on desktop).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(homeStateProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeHeader(notificationCount: home?.notificationCount ?? 0),
        Expanded(
          child: CodBody(child: home == null ? const SizedBox.shrink() : _Content(home: home)),
        ),
      ],
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.home});

  final HomeState home;

  @override
  Widget build(BuildContext context) {
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomePulseCard(home: home),
        HomeTodoSection(home: home),
        HomeActivitySection(home: home),
      ],
    );
    final right = HomeTodaySection(home: home);
    if (!context.isDesktop) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [left, right]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: left),
        const SizedBox(width: 28),
        Expanded(flex: 2, child: right),
      ],
    );
  }
}
