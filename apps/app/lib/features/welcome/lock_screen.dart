import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/app_state.dart';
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
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/labels/time_labels.dart';

// The lock screen is a picture of a phone's: dark navy whatever the theme (`background: #071226`).
const _bg = Color(0xFF071226);
const _fg = Color(0xFFF2EEE8);

/// « Écran verrouillé »: what a phone shows while the app is closed: the time, the notifications still waiting (the first
/// two questions of the AI, the first order to validate) and, during quiet hours, that they are kept until the morning.
class LockScreen extends ConsumerWidget {
  const LockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(clockProvider);
    final night = ref.watch(simulatedNightProvider);
    final quiet = ref.watch(quietHoursActiveProvider);
    final endHour = ref.watch(settingsProvider).value?.quietEndHour ?? 8;
    final customers = ref.watch(customersByIdProvider);
    final conversations = ref.watch(conversationsByIdProvider);
    // A kind of notification the seller turned off in the settings is not shown.
    final settings = ref.watch(settingsProvider).value;
    final questions = [...(settings?.notifyQuestions == false ? const <Escalation>[] : ref.watch(escalationsProvider).value ?? const <Escalation>[])].take(2);
    final orders = [for (final o in settings?.notifyOrders == false ? const <Order>[] : ref.watch(ordersProvider).value ?? const <Order>[]) if (o.status == OrderStatus.toValidate) o].take(1);

    // At night the picture shows Thursday 01:12, as the rest of the app does.
    final moment = night ? DateTime.utc(referenceNow.year, referenceNow.month, referenceNow.day + 1, 1, 12) : now;

    final notices = [
      for (final q in questions)
        _Notice(
          title: l.notifsQuestionTitle,
          body: l.notifsQuestionBody(customers[conversations[q.conversationId]?.customerId]?.shortName ?? l.homeSandboxWho, q.questionIn(formatLanguage)),
          time: timeAgo(l, q.at, now),
          cta: l.pushCtaAnswer,
          open: (router) => router.push('${AppScreen.questions.location()}?id=${q.id}'),
        ),
      for (final o in orders)
        _Notice(
          title: l.notifsOrderTitle,
          body: l.notifsOrderBody(o.id, customers[o.customerId]?.shortName ?? '', dh(o.total)),
          time: timeAgo(l, o.createdAt, now),
          cta: l.pushCtaValidate,
          open: (router) => router.push('${AppScreen.validation.location()}?order=${o.id}'),
        ),
    ];

    Future<void> openOnHome(void Function(GoRouter router) then) async {
      final router = GoRouter.of(context);
      router.go(AppScreen.home.location());
      // Let the new stack settle before pushing on it, so the back arrow returns to the home screen.
      await Future<void>.delayed(Duration.zero);
      then(router);
    }

    return ColoredBox(
      color: _bg,
      child: Material(
        type: MaterialType.transparency,
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: _fg),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(CodSpace.space4, 64, CodSpace.space4, CodSpace.space6),
                child: Column(
                  spacing: CodSpace.space1,
                  children: [
                    const CodIcon(CodIcons.lock, color: _fg),
                    Text(
                      hhmm(moment),
                      style: CodText.body.copyWith(color: _fg, fontSize: 72, height: 80 / 72, fontWeight: FontWeight.w500, fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                    Text(DateFormat.MMMMEEEEd(textLocale).format(moment), style: CodText.subheading.copyWith(color: _fg, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: CodSpace.space2),
                      children: [
                        if (quiet)
                          Padding(
                            padding: const EdgeInsets.only(bottom: CodSpace.space2),
                            child: Opacity(
                              opacity: 0.85,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                spacing: CodSpace.space2,
                                children: [
                                  const CodIcon(CodIcons.moon, size: CodSize.iconSm, color: _fg),
                                  Flexible(child: Text(l.lockQuiet('${pad2(endHour)}:00'), style: CodText.caption.copyWith(color: _fg))),
                                ],
                              ),
                            ),
                          ),
                        for (final notice in notices)
                          Padding(
                            padding: const EdgeInsets.only(bottom: CodSpace.space2),
                            child: _NoticeCard(notice: notice, appName: l.appTitle.toUpperCase(), onOpen: () => openOnHome(notice.open)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(CodSpace.space6, CodSpace.space4, CodSpace.space6, 36),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: CodPressable(
                    onTap: () => context.openTab(AppScreen.home),
                    semanticLabel: l.enterApp,
                    borderRadius: BorderRadius.circular(CodProto.buttonLgRadius),
                    builder: (context, state) => Container(
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: state.hovered ? _fg.withValues(alpha: 0.92) : _fg, borderRadius: BorderRadius.circular(CodProto.buttonLgRadius)),
                      child: Text(l.enterApp, style: CodText.bodyLg.copyWith(color: _bg, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Notice {
  const _Notice({required this.title, required this.body, required this.time, required this.cta, required this.open});

  final String title;
  final String body;
  final String time;
  final String cta;
  final void Function(GoRouter router) open;
}

/// One notification of the picture (`lockn`): it slides in, and opening it leads to the question or the order.
class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice, required this.appName, required this.onOpen});

  final _Notice notice;
  final String appName;
  final VoidCallback onOpen;

  static const _icon =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect width="32" height="32" rx="8" fill="#f3f7ff"/>'
      '<path d="M10.5 15.5a5.5 5.5 0 1 0 11 0a5.5 5.5 0 1 0-11 0" fill="none" stroke="#1a2f56" stroke-width="2.2"/>'
      '<path d="M13.6 6.5h4.8l1.6 2.2-4 3.2-4-3.2z" fill="#c6952c"/></svg>';

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: CodMotion.of(context, const Duration(milliseconds: 420)),
      curve: CodMotion.easeEnter,
      builder: (context, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, -16 * (1 - t)), child: child)),
      child: CodPressable(
        onTap: onOpen,
        isButton: true,
        semanticLabel: '${notice.title}. ${notice.body}',
        borderRadius: radius,
        builder: (context, state) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: CodSpace.space3),
          decoration: BoxDecoration(color: _fg.withValues(alpha: state.hovered ? 0.2 : 0.14), borderRadius: radius),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CodSpace.space3,
            children: [
              SvgPicture.string(_icon, width: 36, height: 36),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Opacity(
                      opacity: 0.8,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        spacing: CodSpace.space2,
                        children: [
                          Text(appName, style: CodText.caption.copyWith(color: _fg)),
                          Text(notice.time, style: CodText.caption.copyWith(color: _fg)),
                        ],
                      ),
                    ),
                    Text(notice.title, style: CodText.label.copyWith(color: _fg)),
                    Text(notice.body, style: CodText.bodySm.copyWith(color: _fg)),
                    Padding(
                      padding: const EdgeInsets.only(top: CodSpace.space1),
                      child: Text(notice.cta, style: CodText.caption.copyWith(color: _fg, decoration: TextDecoration.underline, decorationColor: _fg)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
