import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../data/models/escalation.dart';
import '../../data/models/order.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_icon_avatar.dart';
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_states.dart';
import '../../ui/labels/time_labels.dart';
import '../costs/costs_state.dart';

/// One notification of the centre: what it says, when, and where it leads.
class _Notice {
  const _Notice({required this.icon, required this.fg, required this.bg, required this.title, required this.body, required this.time, required this.onOpen});

  final CodIcons icon;
  final Color fg;
  final Color bg;
  final String title;
  final String body;
  final String time;
  final VoidCallback onOpen;
}

/// « Notifications »: every alert still waiting for the seller (the AI's questions, the orders to validate) and the budget,
/// each opening the screen where it is handled.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final now = ref.watch(clockProvider);
    final customers = ref.watch(customersByIdProvider);
    final conversations = ref.watch(conversationsByIdProvider);
    // A kind of notification the seller turned off in the settings is not shown (their badges and screens stay).
    final settings = ref.watch(settingsProvider).value;
    final questions = settings?.notifyQuestions == false ? const <Escalation>[] : ref.watch(escalationsProvider).value ?? const <Escalation>[];
    final orders = [for (final o in settings?.notifyOrders == false ? const <Order>[] : ref.watch(ordersProvider).value ?? const <Order>[]) if (o.status == OrderStatus.toValidate) o];
    final ledger = ref.watch(costsProvider).value;
    final stats = ref.watch(shopStatsProvider).value;

    final notices = [
      for (final question in questions)
        _Notice(
          icon: CodIcons.bell,
          fg: c.warning,
          bg: c.warningSoft,
          title: l.notifsQuestionTitle,
          body: l.notifsQuestionBody(
            customers[conversations[question.conversationId]?.customerId]?.shortName ?? l.homeSandboxWho,
            question.questionIn(formatLanguage),
          ),
          time: timeAgo(l, question.at, now),
          onOpen: () => context.openQuestion(question.id),
        ),
      for (final order in orders)
        _Notice(
          icon: CodIcons.clock,
          fg: c.statusToValidate,
          bg: c.statusToValidateSoft,
          title: l.notifsOrderTitle,
          body: l.notifsOrderBody(order.id, customers[order.customerId]?.shortName ?? '', dh(order.total)),
          time: timeAgo(l, order.createdAt, now),
          onOpen: () => context.push('${AppScreen.validation.location()}?order=${order.id}'),
        ),
      if (ledger != null && stats != null && ledger.monthTotal > 0 && settings?.notifyBudget != false)
        _Notice(
          icon: CodIcons.coin,
          fg: c.ai,
          bg: c.aiSoft,
          title: l.notifsBudgetTitle,
          body: l.notifsBudgetBody('${CostsSummary.of(ledger, stats).percent}', '${stats.budgetAlertPercent}'),
          time: l.notifsBudgetTime,
          onOpen: () => context.openScreen(AppScreen.costs),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navNotifications,
          actions: [
            CodButton(label: l.notifsLock, variant: CodButtonVariant.ghost, size: CodButtonSize.small, onPressed: () => context.go(AppScreen.lock.location())),
          ],
        ),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: context.isDesktop ? 880 : double.infinity),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (notices.isEmpty)
                    CodEmptyState(icon: CodIcons.bell, title: l.notifsEmptyTitle, message: l.notifsEmptyHint)
                  else
                    CodList(children: [for (final notice in notices) _NoticeRow(notice: notice)]),
                  const SizedBox(height: CodSpace.space3),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: CodButton(label: l.notifsChoose, variant: CodButtonVariant.ghost, onPressed: () => context.openScreen(AppScreen.settings)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.notice});

  final _Notice notice;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return CodPressable(
      onTap: notice.onOpen,
      builder: (context, state) => CodRowBox(
        color: state.hovered ? c.surfaceHover : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CodSpace.space3,
          children: [
            CodIconAvatar(icon: notice.icon, fg: notice.fg, bg: notice.bg, size: 36),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(notice.title, style: CodText.label.copyWith(color: c.text)),
                  Text(notice.body, style: CodText.bodySm.copyWith(color: c.textMuted)),
                ],
              ),
            ),
            Text(notice.time, style: CodText.caption.copyWith(color: c.textMuted)),
          ],
        ),
      ),
    );
  }
}
