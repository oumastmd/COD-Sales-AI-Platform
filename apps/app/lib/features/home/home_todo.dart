import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_icon_avatar.dart';
import '../../ui/components/cod_pill.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/labels/time_labels.dart';
import '../../ui/style/status_style.dart';
import 'home_state.dart';

/// « À faire maintenant » (`ActionQueue`): questions, orders to validate, requests for a human,
/// and a preview of the oldest question.
class HomeTodoSection extends ConsumerWidget {
  const HomeTodoSection({super.key, required this.home});

  final HomeState home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final now = ref.watch(clockProvider);
    final todo = home.toDo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodSectionHeader(
          title: l.homeTodoTitle,
          trailing: Text(todo == 0 ? l.homeTodoNothing : l.homeTodoCount(todo), style: CodText.caption.copyWith(color: c.textMuted)),
        ),
        if (todo == 0)
          const _AllClear()
        else ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Tile(
                    icon: CodIcons.bell,
                    fg: c.warning,
                    bg: c.warningSoft,
                    count: home.questions.length,
                    label: l.navQuestions,
                    sub: home.firstQuestion == null ? l.homeNoQuestion : l.homeOldestQuestionSub(timeAgo(l, home.firstQuestion!.at, now)),
                    onTap: () => context.openScreen(AppScreen.questions),
                  ),
                ),
                const SizedBox(width: CodSpace.space3),
                Expanded(
                  child: _Tile(
                    icon: CodIcons.clock,
                    fg: c.statusToValidate,
                    bg: c.statusToValidateSoft,
                    count: home.toValidate.length,
                    label: l.homeToValidateTitle,
                    sub: home.oldestToValidate == null
                        ? l.homeAllValidated
                        : l.homeToValidateSub(dh(home.toValidateTotal), timeAgo(l, home.oldestToValidate!.createdAt, now)),
                    onTap: () => context.openScreen(AppScreen.validation),
                  ),
                ),
              ],
            ),
          ),
          if (home.openRequests.isNotEmpty) ...[const SizedBox(height: CodSpace.space3), _HumanRow(home: home)],
          if (home.firstQuestion != null) ...[const SizedBox(height: CodSpace.space3), _NextQuestion(home: home)],
        ],
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.fg,
    required this.bg,
    required this.count,
    required this.label,
    required this.sub,
    required this.onTap,
  });

  final CodIcons icon;
  final Color fg;
  final Color bg;
  final int count;
  final String label;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return CodCard(
      onTap: onTap,
      semanticLabel: '$count $label. $sub',
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: 14),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CodIconAvatar(icon: icon, fg: fg, bg: bg),
                const Spacer(),
                CodIcon(CodIcons.chevronRight, size: CodSize.iconSm, color: c.textMuted),
              ],
            ),
            const SizedBox(height: CodSpace.space1),
            Text('$count', style: CodText.kpi.copyWith(color: c.text)),
            const SizedBox(height: CodSpace.space1),
            Text(label, style: CodText.label.copyWith(color: c.text)),
            const SizedBox(height: CodSpace.space1),
            Text(sub, style: CodText.caption.copyWith(color: c.textMuted)),
          ],
        ),
      ),
    );
  }
}

class _HumanRow extends StatelessWidget {
  const _HumanRow({required this.home});

  final HomeState home;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final kinds = home.openRequests.map((h) => h.kind.label(l).toLowerCase()).join(', ');
    return CodCard(
      onTap: () => context.openScreen(AppScreen.human),
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: CodSpace.space3),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: CodProto.listItemMinH - 2 * CodSpace.space3),
        child: Row(
          children: [
            CodIconAvatar(icon: CodIcons.inbox, fg: c.danger, bg: c.dangerSoft),
            const SizedBox(width: CodSpace.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.homeHumanTitle(home.openRequests.length), style: CodText.label.copyWith(color: c.text)),
                  Text(kinds, style: CodText.caption.copyWith(color: c.textMuted)),
                ],
              ),
            ),
            const SizedBox(width: CodSpace.space3),
            CodIcon(CodIcons.chevronRight, size: CodSize.iconSm, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Preview of the first question of the queue, with the answer button.
class _NextQuestion extends ConsumerWidget {
  const _NextQuestion({required this.home});

  final HomeState home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final question = home.firstQuestion!;
    final customer = home.oldestQuestionCustomer;
    final style = escalationReasonStyle(c, question.reason);
    final who = customer == null ? l.homeSandboxWho : '${customer.shortName} · ${customer.city}';
    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: CodOverline(l.homeOldestQuestionTitle)),
              Text(timeAgo(l, question.at, ref.watch(clockProvider)), style: CodText.caption.copyWith(color: c.textMuted)),
            ],
          ),
          const SizedBox(height: CodSpace.space3),
          Row(
            children: [
              CodPill(label: question.reason.label(l), icon: style.icon, fg: style.tone.fg, bg: style.tone.bg),
              const SizedBox(width: CodSpace.space2),
              Expanded(
                child: Text(
                  who,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CodText.bodySm.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: CodSpace.space3),
          Text(
            '«$nbsp${question.question}$nbsp»',
            style: CodText.subheading.copyWith(color: c.text, fontWeight: FontWeight.w500, height: 22 / 16),
          ),
          const SizedBox(height: CodSpace.space3),
          CodButton(label: l.homeAnswer, icon: CodIcons.send, block: true, onPressed: () => context.openScreen(AppScreen.questions)),
        ],
      ),
    );
  }
}

/// « Tout est à jour. » with the ring-bubble drawing (inline in the prototype).
class _AllClear extends StatelessWidget {
  const _AllClear();

  static String _hex(Color color) => '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 90" fill="none" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M18 18a10 10 0 0 1 10-10h64a10 10 0 0 1 10 10v36a10 10 0 0 1-10 10H50l-16 14V64h-6a10 10 0 0 1-10-10z" stroke="${_hex(c.borderStrong)}" stroke-width="2"/>'
        '<path d="M48 39a12 12 0 1 0 24 0a12 12 0 1 0-24 0" stroke="${_hex(c.ai)}" stroke-width="2.5"/>'
        '<path d="M55 20h10l3 4-8 6-8-6z" stroke="${_hex(c.accent)}" stroke-width="2" fill="${_hex(c.accentSoft)}"/>'
        '</svg>';
    return CodCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          ExcludeSemantics(child: SvgPicture.string(svg, width: 120, height: 90)),
          const SizedBox(height: 10),
          Text(
            l.homeAllClearTitle,
            textAlign: TextAlign.center,
            style: CodText.titleSm.copyWith(color: c.text),
          ),
          const SizedBox(height: 10),
          Text(
            l.homeAllClearText,
            textAlign: TextAlign.center,
            style: CodText.bodySm.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}
