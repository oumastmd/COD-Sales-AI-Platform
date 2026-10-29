import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'send_failure.dart';
import '../../core/bidi.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../data/models/ad.dart';
import '../../data/models/conversation.dart';
import '../../data/models/message.dart';
import '../../data/models/product.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_auto_text.dart';
import '../../ui/components/cod_choices.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_message_bubble.dart';
import '../../ui/components/cod_order_recap.dart';
import '../../ui/components/cod_photo.dart';
import '../../ui/components/cod_typing_dots.dart';
import '../../ui/components/cod_stored_image.dart';
import '../../ui/components/cod_voice_player.dart';
import '../../ui/labels/event_labels.dart';
import '../../ui/labels/time_labels.dart';
import '../../ui/new_components/why_trail.dart';
import 'conversations_state.dart';

/// The messages of a conversation, oldest first, each as the prototype draws it.
class ConversationThread extends ConsumerWidget {
  const ConversationThread({super.key, required this.conversation});

  final Conversation conversation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ads = ref.watch(adsByIdProvider);
    final products = ref.watch(productsByIdProvider);
    final now = ref.watch(clockProvider);
    final ui = ref.watch(messageUiProvider);
    final typing = ref.watch(typingConversationProvider) == conversation.id;
    final desktop = context.isDesktop;
    return Padding(
      // `.thread`: 16 px above and below on a wide window; 12 above and 16 below on a phone.
      padding: EdgeInsets.fromLTRB(
        desktop ? CodSpace.space8 : CodSpace.space4,
        desktop ? CodSpace.space4 : CodSpace.space3,
        desktop ? CodSpace.space8 : CodSpace.space4,
        CodSpace.space4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 10 px between two items (`gap` of `.thread`), none after the last one.
          for (final (i, m) in conversation.messages.indexed) ...[
            if (i > 0) const SizedBox(height: 10),
            _MessageView(key: ValueKey(m.id), message: m, conversation: conversation, l: l, ads: ads, products: products, now: now, ui: ui),
          ],
          if (typing) ...[
            const SizedBox(height: 10),
            CodMessageBubble(
              side: CodMessageSide.ai,
              who: l.convAiTyping,
              child: CodTypingDots(semanticLabel: l.convAiTyping),
            ),
          ],
        ],
      ),
    );
  }
}

class _MessageView extends ConsumerWidget {
  const _MessageView({
    super.key,
    required this.message,
    required this.conversation,
    required this.l,
    required this.ads,
    required this.products,
    required this.now,
    required this.ui,
  });

  final Message message;
  final Conversation conversation;
  final AppLocalizations l;
  final Map<String, Ad> ads;
  final Map<String, Product> products;
  final DateTime now;
  final MessageUiState ui;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final m = message;
    if (m is SystemMessage) {
      return CodSystemEvent(
        text: systemMessageText(l, m, ads),
        icon: CodIcon(_systemIcon(m.event), size: 12, color: c.textMuted),
      );
    }

    final notifier = ref.read(messageUiProvider.notifier);
    final side = switch (m.sender) {
      MessageSender.customer => CodMessageSide.incoming,
      MessageSender.ai => CodMessageSide.ai,
      _ => CodMessageSide.seller,
    };
    final text = m is TextMessage ? m : null;
    final who = switch (m.sender) {
      MessageSender.ai => text?.template ?? false ? l.whoAiTemplate : l.whoAi,
      MessageSender.seller => text?.relayed ?? false ? l.whoSellerRelayed : l.whoSeller,
      _ => null,
    };
    final reasons = switch (m) {
      TextMessage() => m.why,
      ImageMessage() => m.why,
      RecapMessage() => m.why,
      ChoicesMessage() => m.why,
      _ => const <String>[],
    };
    final status = switch (m) {
      TextMessage() => m.status,
      ImageMessage() => m.status,
      RecapMessage() => m.status,
      ChoicesMessage() => m.status,
      _ => null,
    };
    final free = m.sender != MessageSender.customer && conversation.freeUntil != null;

    return CodMessageBubble(
      side: side,
      who: who,
      meta: _Meta(
        free: free,
        template: text?.template ?? false,
        time: clockOrDay(l, m.at, now),
        status: m.sender == MessageSender.ai || m.sender == MessageSender.seller ? status : null,
        failure: m is TextMessage && m.status == DeliveryStatus.failed ? sendFailureReason(l, m.sendError) : null,
      ),
      below: reasons.isEmpty
          ? null
          : WhyTrail(reasons: reasons, open: ui.reasonsOpen.contains(m.id), onToggle: () => notifier.update((s) => s.toggleReasons(m.id))),
      child: switch (m) {
        TextMessage() => _TextBody(text: m.text, tapped: m.tapped != null),
        VoiceMessage() => CodVoicePlayer(
          durationLabel: mmss(m.duration),
          seed: int.tryParse(m.id.replaceAll(RegExp(r'\D'), '')) ?? 3,
          playing: ui.playing == m.id,
          onTogglePlay: () => notifier.update((s) => s.togglePlaying(m.id)),
          transcript: m.transcript,
          transcriptOpen: ui.transcriptsOpen.contains(m.id),
          onToggleTranscript: () => notifier.update((s) => s.toggleTranscript(m.id)),
        ),
        ImageMessage() => _PhotoBody(message: m, product: products[m.productId]),
        RecapMessage() => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            CodOrderRecap(
              lines: [for (final line in m.lines) (label: line.label, amount: line.amount)],
              total: m.total,
              address: m.address,
              question: m.question,
            ),
            if (m.choices.isNotEmpty) CodChoices(text: '', choices: [for (final choice in m.choices) (title: choice.title, description: null)]),
          ],
        ),
        ChoicesMessage() => CodChoices(
          text: m.text,
          choices: [for (final choice in m.choices) (title: choice.title, description: choice.description)],
          listButton: m.list ? m.listButton ?? l.choicesList : null,
        ),
        SystemMessage() => const SizedBox.shrink(),
      },
    );
  }

  static CodIcons _systemIcon(SystemEvent event) => switch (event) {
    SystemEvent.adArrival => CodIcons.megaphone,
    SystemEvent.escalated => CodIcons.bell,
    SystemEvent.awaitingPhone || SystemEvent.incompleteDetails || SystemEvent.orderCreated => CodIcons.bag,
    SystemEvent.takenOver || SystemEvent.handedBack => CodIcons.hand,
    SystemEvent.replyBlocked => CodIcons.shield,
    SystemEvent.routedToHuman => CodIcons.inbox,
  };
}

class _TextBody extends StatelessWidget {
  const _TextBody({required this.text, this.tapped = false});

  final String text;

  /// The customer tapped a button or a row of a menu: the text is its title.
  final bool tapped;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CodAutoText(text, expand: false, style: CodText.bodyLg.copyWith(color: c.text)),
        if (tapped)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: CodSpace.space1),
            child: Text(AppLocalizations.of(context).choiceTapped, style: CodText.caption.copyWith(color: c.textMuted)),
          ),
      ],
    );
  }
}

class _PhotoBody extends StatelessWidget {
  const _PhotoBody({required this.message, required this.product});

  final ImageMessage message;
  final Product? product;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.mediaPath case final path?)
          // The real photo that was sent (live mode); the drawing stands in while it loads.
          ClipRRect(
            borderRadius: BorderRadius.circular(CodSpace.radiusMd),
            child: CodStoredImage(bucket: 'chat-media', path: path, width: 210, height: 168, semanticLabel: message.caption, fallback: _drawing(c, l)),
          )
        else
          _drawing(c, l),
        const SizedBox(height: 6),
        Text(message.caption, style: CodText.caption.copyWith(color: c.text)),
      ],
    );
  }

  Widget _drawing(CodColors c, AppLocalizations l) => CodPhoto(
    width: 210,
    height: 168,
    artSize: 110,
    background: c.surface,
    semanticLabel: message.caption,
    corner: CodTag(label: l.photoReal),
  );
}

/// Delivery line under a bubble: free window, template, time and ticks.
class _Meta extends StatelessWidget {
  const _Meta({required this.free, required this.template, required this.time, required this.status, this.failure});

  final bool free;
  final bool template;
  final String time;
  final DeliveryStatus? status;

  /// Why the message did not leave, when it failed.
  final String? failure;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    // `.meta` lines are 22 px high (line-height 22 on a 12 px text).
    final style = CodText.caption.copyWith(color: c.textMuted, fontWeight: FontWeight.w400, height: 22 / 12);
    Widget dot() => Text('·', style: style);
    final read = status == DeliveryStatus.read;
    return Wrap(
      spacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (free) ...[
          Text(
            l.metaFree,
            style: style.copyWith(color: c.whatsappInk, fontWeight: FontWeight.w600),
          ),
          dot(),
        ],
        if (template) ...[Text(l.metaTemplate, style: style), dot()],
        Text(context.ltr(time), style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
        if (status != null) ...[
          CodIcon(
            status == DeliveryStatus.sent ? CodIcons.check : CodIcons.checkDouble,
            size: CodSize.iconSm,
            color: read ? c.info : c.textMuted,
          ),
          Text(switch (status!) {
            DeliveryStatus.read => l.deliveryRead,
            DeliveryStatus.delivered => l.deliveryDelivered,
            DeliveryStatus.failed => l.deliveryFailed,
            DeliveryStatus.sent => l.deliverySent,
          }, style: style),
        ],
        if (failure != null) Text(failure!, style: style.copyWith(color: c.danger)),
      ],
    );
  }
}
