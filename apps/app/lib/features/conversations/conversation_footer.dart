import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../data/models/conversation.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_pulse.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';
import '../questions/question_selection.dart';

/// Bottom of a conversation: what the seller can do depends on who is answering.
class ConversationFooter extends ConsumerWidget {
  const ConversationFooter({super.key, required this.conversation, required this.customerFirstName});

  final Conversation conversation;
  final String customerFirstName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final paused = ref.watch(settingsProvider).value?.paused ?? false;
    final quiet = ref.watch(quietHoursActiveProvider);
    final repository = ref.read(conversationRepositoryProvider);
    final toast = ref.read(codToastProvider.notifier);

    Future<void> toggleHand() async {
      final toSeller = conversation.mode != ConversationMode.seller;
      toSeller ? await repository.takeOver(conversation.id) : await repository.handBack(conversation.id);
      toast.show(CodToastData(toSeller ? l.toastTakenOver : l.toastHandedBack));
    }

    final body = switch (conversation.mode) {
      ConversationMode.seller => _SellerFooter(conversationId: conversation.id, firstName: customerFirstName, onGiveBack: toggleHand),
      ConversationMode.ai => Row(
        children: [
          CodPulse(paused: paused),
          const SizedBox(width: CodSpace.space3),
          Expanded(
            child: Text(paused ? l.convAiPausedShop : l.convAiReplying, style: CodText.bodySm.copyWith(color: c.text)),
          ),
          const SizedBox(width: CodSpace.space3),
          CodButton(label: l.convTakeOver, icon: CodIcons.hand, variant: CodButtonVariant.outline, onPressed: toggleHand),
        ],
      ),
      ConversationMode.waiting => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (quiet) ...[
            Row(
              children: [
                CodIcon(CodIcons.moon, size: CodSize.iconSm, color: c.textMuted),
                const SizedBox(width: CodSpace.space2),
                Expanded(
                  child: Text(l.convQuietNote, style: CodText.bodySm.copyWith(color: c.textMuted)),
                ),
              ],
            ),
            const SizedBox(height: CodSpace.space2),
          ],
          Row(
            children: [
              Expanded(
                child: Text(l.convWaiting, style: CodText.bodySm.copyWith(color: c.text)),
              ),
              const SizedBox(width: CodSpace.space3),
              CodButton(
                label: l.homeAnswer,
                icon: CodIcons.send,
                onPressed: () {
                  ref.read(selectedQuestionConversationProvider.notifier).set(conversation.id);
                  context.openScreen(AppScreen.questions);
                },
              ),
            ],
          ),
        ],
      ),
      ConversationMode.toHandle => Row(
        children: [
          CodIcon(CodIcons.inbox, color: c.danger),
          const SizedBox(width: CodSpace.space3),
          Expanded(
            child: Text(l.convToHandle, style: CodText.bodySm.copyWith(color: c.text)),
          ),
          const SizedBox(width: CodSpace.space3),
          CodButton(label: l.convTakeOver, onPressed: toggleHand),
        ],
      ),
    };
    final desktop = context.isDesktop;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: desktop ? CodSpace.space8 : CodSpace.space4,
        vertical: desktop ? 14 : CodSpace.space3,
      ).copyWith(bottom: desktop ? 14 : CodSpace.space4),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: body,
    );
  }
}

/// The seller is answering: a message field with a send button, and the way back to the AI.
class _SellerFooter extends ConsumerStatefulWidget {
  const _SellerFooter({required this.conversationId, required this.firstName, required this.onGiveBack});

  final String conversationId;
  final String firstName;
  final VoidCallback onGiveBack;

  @override
  ConsumerState<_SellerFooter> createState() => _SellerFooterState();
}

class _SellerFooterState extends ConsumerState<_SellerFooter> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    final value = _text.text;
    if (value.trim().isEmpty) return;
    ref.read(conversationRepositoryProvider).sendMessage(widget.conversationId, value);
    _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: CodTextField(
                controller: _text,
                semanticLabel: l.convComposeLabel,
                placeholder: l.convComposePlaceholder(widget.firstName),
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: CodSpace.space2),
            CodPressable(
              onTap: _send,
              borderRadius: BorderRadius.circular(CodSpace.radiusFull),
              semanticLabel: l.convSend,
              builder: (context, state) => ExcludeSemantics(
                child: Container(
                  width: CodProto.inputH,
                  height: CodProto.inputH,
                  decoration: BoxDecoration(color: c.brandPrimary, shape: BoxShape.circle),
                  child: Center(child: CodIcon(CodIcons.send, color: c.onBrandPrimary)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: CodSpace.space2),
        Row(
          children: [
            CodIcon(CodIcons.hand, size: CodSize.iconSm, color: c.textMuted),
            const SizedBox(width: CodSpace.space2),
            Expanded(
              child: Text(l.convSellerReplying, style: CodText.caption.copyWith(color: c.textMuted)),
            ),
            CodButton(label: l.convGiveBack, size: CodButtonSize.small, variant: CodButtonVariant.ghost, onPressed: widget.onGiveBack),
          ],
        ),
      ],
    );
  }
}
