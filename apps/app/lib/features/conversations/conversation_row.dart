import 'package:flutter/material.dart';

import '../../core/bidi.dart';
import '../../data/models/ad.dart';
import '../../data/models/conversation.dart';
import '../../data/models/customer.dart';
import '../../data/models/order.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_auto_text.dart';
import '../../ui/components/cod_avatar.dart';
import '../../ui/components/cod_badge.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_pill.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/labels/time_labels.dart';
import '../../ui/style/status_style.dart';
import 'conversation_style.dart';

/// A conversation in the list (`crow`): customer, last words, who answers, ad and order.
class ConversationRow extends StatelessWidget {
  const ConversationRow({
    super.key,
    required this.conversation,
    required this.customer,
    required this.ad,
    required this.order,
    required this.now,
    required this.aiPaused,
    required this.selected,
    required this.onTap,
  });

  final Conversation conversation;
  final Customer customer;
  final Ad? ad;
  final Order? order;
  final DateTime now;
  final bool aiPaused;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final mode = conversationModeStyle(c, l, conversation.mode, paused: aiPaused);
    final unread = conversation.unread;
    final time = clockOrDay(l, conversation.lastActivityAt, now);
    final preview = conversationPreview(l, conversation);
    final orderLabel = order == null ? null : l.convOrderTag(order!.id, order!.status.label(l));
    return CodPressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: '${customer.name}, ${customer.city}. $preview. ${mode.label}${unread > 0 ? ', $unread' : ''}',
      scaleOnPress: false,
      builder: (context, state) => ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: CodSpace.space3),
          decoration: BoxDecoration(
            color: selected ? c.brandPrimarySoft : (state.hovered ? c.surfaceHover : null),
            border: Border(bottom: BorderSide(color: c.border)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CodAvatar(initials: customer.initials, tone: avatarTone(customer.avatarHue), whatsapp: true),
              const SizedBox(width: CodSpace.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              text: customer.shortName,
                              children: [
                                TextSpan(
                                  text: ' · ${customer.city}',
                                  style: CodText.label.copyWith(color: c.textMuted, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: CodText.label.copyWith(color: c.text),
                          ),
                        ),
                        const SizedBox(width: CodSpace.space2),
                        Text(
                          context.ltr(time),
                          style: CodText.caption.copyWith(color: c.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ],
                    ),
                    const SizedBox(height: CodSpace.space1),
                    Row(
                      children: [
                        Expanded(
                          child: CodAutoText(
                            preview,
                            maxLines: 1,
                            style: CodText.bodySm.copyWith(color: unread > 0 ? c.text : c.textMuted),
                          ),
                        ),
                        if (unread > 0) ...[
                          const SizedBox(width: CodSpace.space2),
                          CodBadge(count: unread, variant: CodBadgeVariant.brand),
                        ],
                      ],
                    ),
                    const SizedBox(height: CodSpace.space1),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        CodPill(
                          label: mode.label,
                          icon: mode.icon,
                          fg: mode.tone.fg,
                          bg: mode.tone.bg,
                          height: CodProto.tagH,
                          iconSize: 12,
                        ),
                        if (ad != null) CodTag(label: ad!.name, tone: CodTagTone.whatsapp, icon: CodIcons.megaphone),
                        if (orderLabel != null) CodTag(label: orderLabel),
                      ],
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
