import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bidi.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../data/models/ad.dart';
import '../../data/models/conversation.dart';
import '../../data/models/customer.dart';
import '../../data/models/message.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_auto_text.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_message_bubble.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/labels/event_labels.dart';
import '../../ui/labels/time_labels.dart';
import '../../ui/style/status_style.dart';

/// Desktop only: the last messages of the conversation beside the order, with a link to open it.
class ValidationConversation extends ConsumerWidget {
  const ValidationConversation({super.key, required this.customer, required this.conversation, required this.onOpen});

  final Customer customer;
  final Conversation? conversation;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final ads = ref.watch(adsByIdProvider);
    final now = ref.watch(clockProvider);
    final conv = conversation;
    final ad = ads[conv?.adId];
    final language = conv?.language.label(l);
    final sub = conv == null
        ? l.validationConvNoWhatsapp
        : ad == null
        ? language!
        : l.validationConvFromAd(ad.name, language!);
    final tone = avatarColors(c, customer.avatarHue);
    final messages = conv == null ? const <Message>[] : conv.messages.reversed.take(9).toList().reversed.toList();
    return CodCard(
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: CodSpace.space3),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: tone.bg, shape: BoxShape.circle),
                    child: Center(
                      child: Text(customer.initials, style: CodText.label.copyWith(fontSize: 12, height: 1, color: tone.fg)),
                    ),
                  ),
                  const SizedBox(width: CodSpace.space2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.validationConvWith(customer.firstName), style: CodText.label.copyWith(color: c.text)),
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CodText.caption.copyWith(color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                  CodButton(label: l.validationOpen, size: CodButtonSize.small, variant: CodButtonVariant.ghost, onPressed: onOpen),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                reverse: true,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: CodSpace.space3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final m in messages) ...[_Line(message: m, ads: ads, now: now), const SizedBox(height: 10)],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.message, required this.ads, required this.now});

  final Message message;
  final Map<String, Ad> ads;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final m = message;
    final text = switch (m) {
      TextMessage() => m.text,
      VoiceMessage() => l.validationVoiceText(mmss(m.duration), m.transcript),
      ImageMessage() => l.validationPhotoText(m.caption),
      RecapMessage() => l.validationRecapText(m.total, m.address),
      ChoicesMessage() => m.text,
      SystemMessage() => systemMessageText(l, m, ads),
    };
    if (m is SystemMessage) return CodSystemEvent(text: text, icon: const SizedBox.shrink());
    final who = switch (m.sender) {
      MessageSender.customer => l.validationWhoCustomer,
      MessageSender.ai => l.validationWhoAi,
      _ => l.validationWhoSeller,
    };
    final side = switch (m.sender) {
      MessageSender.customer => CodMessageSide.incoming,
      MessageSender.ai => CodMessageSide.ai,
      _ => CodMessageSide.seller,
    };
    return CodMessageBubble(
      side: side,
      compact: true,
      meta: Text.rich(
        TextSpan(
          text: who,
          children: [
            TextSpan(
              text: context.ltr(clockOrDay(l, m.at, now)),
              style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
            ),
          ],
        ),
        style: CodText.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w400),
      ),
      child: CodAutoText(text, expand: false),
    );
  }
}
