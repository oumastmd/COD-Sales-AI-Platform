import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/bidi.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../data/models/customer.dart';
import '../../data/models/escalation.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_auto_text.dart';
import '../../ui/components/cod_avatar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_icon_avatar.dart';
import '../../ui/components/cod_pill.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/labels/time_labels.dart';
import '../../ui/style/status_style.dart';
import 'human_actions.dart';

/// A conversation waiting for the seller (`card` of `HU.items`): what it is, who wrote, what the AI already said, and
/// the three ways out.
class HumanCard extends ConsumerWidget {
  const HumanCard({super.key, required this.request, required this.customer});

  final HumanRequest request;
  final Customer? customer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final now = ref.watch(clockProvider);
    final kind = humanKindStyle(c, request.kind);
    final tabular = CodText.caption.copyWith(color: c.textMuted, fontFeatures: const [FontFeature.tabularFigures()]);

    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space3,
        children: [
          Row(
            spacing: CodSpace.space2,
            children: [
              CodPill(label: request.kind.label(l), fg: kind.tone.fg, bg: kind.tone.bg, icon: kind.icon),
              // A complaint or a question may come before any order (the number is then 0).
              if (request.orderId > 0) CodTag(label: '#${request.orderId}'),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(timeAgo(l, request.since, now), maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.caption.copyWith(color: c.textMuted)),
                ),
              ),
            ],
          ),
          if (customer != null)
            Row(
              spacing: CodSpace.space3,
              children: [
                CodAvatar(initials: customer!.initials, tone: avatarTone(customer!.avatarHue)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(customer!.name, style: CodText.label.copyWith(color: c.text)),
                      Text(context.ltr('${customer!.city} · ${customer!.phone}'), style: tabular),
                    ],
                  ),
                ),
              ],
            ),
          Text(request.summaryIn(formatLanguage), style: CodText.body.copyWith(color: c.text)),
          if (request.aiSaid.trim().isNotEmpty)
            Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: CodSpace.space2),
            decoration: BoxDecoration(color: c.aiSoft, borderRadius: BorderRadius.circular(CodSpace.radiusMd + 2)),
            child: Row(
              spacing: CodSpace.space2,
              children: [
                CodIconAvatar(icon: CodIcons.ai, fg: c.onAi, bg: c.ai, size: 20, iconSize: 12),
                Expanded(child: CodAutoText(l.humanAiSaid(request.aiSaid), style: CodText.bodySm.copyWith(color: c.text))),
              ],
            ),
          ),
          Wrap(
            spacing: CodSpace.space2,
            runSpacing: CodSpace.space2,
            children: [
              CodButton(label: l.convTakeOver, icon: CodIcons.hand, size: CodButtonSize.small, onPressed: () => takeRequest(context, ref, request)),
              if (request.orderId > 0)
                CodButton(
                label: l.humanSeeOrder,
                variant: CodButtonVariant.outline,
                size: CodButtonSize.small,
                onPressed: () => context.openScreen(AppScreen.order, request.orderId),
              ),
              CodButton(
                label: l.humanMarkDone,
                icon: CodIcons.check,
                variant: CodButtonVariant.ghost,
                size: CodButtonSize.small,
                onPressed: () => markRequestHandled(context, ref, request),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
