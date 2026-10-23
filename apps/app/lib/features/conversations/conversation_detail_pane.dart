import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bidi.dart';
import '../../data/models/conversation.dart';
import '../../data/models/customer.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_avatar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_pill.dart';
import '../../ui/style/status_style.dart';
import 'conversation_context.dart';
import 'conversation_footer.dart';
import 'conversation_style.dart';
import 'conversation_thread.dart';

/// Right pane of « Conversations » (or the whole screen on mobile): header, messages from the newest up, footer.
class ConversationDetailPane extends ConsumerStatefulWidget {
  const ConversationDetailPane({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ConversationDetailPane> createState() => _ConversationDetailPaneState();
}

class _ConversationDetailPaneState extends ConsumerState<ConversationDetailPane> {
  @override
  void initState() {
    super.initState();
    _markRead();
  }

  @override
  void didUpdateWidget(ConversationDetailPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conversationId != widget.conversationId) _markRead();
  }

  /// Opening a conversation reads it.
  void _markRead() {
    final id = widget.conversationId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(conversationRepositoryProvider).markRead(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final conversation = ref.watch(conversationsByIdProvider)[widget.conversationId];
    final customer = ref.watch(customersByIdProvider)[conversation?.customerId];
    if (conversation == null || customer == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(conversation: conversation, customer: customer),
        Expanded(
          // Reversed: the list starts on the newest message and stays at the bottom when short.
          child: ListView(
            reverse: true,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ConversationContext(conversation: conversation),
                  ConversationThread(conversation: conversation),
                ],
              ),
            ],
          ),
        ),
        ConversationFooter(conversation: conversation, customerFirstName: customer.firstName),
      ],
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.conversation, required this.customer});

  final Conversation conversation;
  final Customer customer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final desktop = context.isDesktop;
    final paused = ref.watch(settingsProvider).value?.paused ?? false;
    final mode = conversationModeStyle(c, l, conversation.mode, paused: paused);
    final router = GoRouter.maybeOf(context);
    return Container(
      constraints: const BoxConstraints(minHeight: CodProto.appbarMinH),
      padding: desktop
          ? const EdgeInsetsDirectional.fromSTEB(CodSpace.space8, CodSpace.space6, CodSpace.space8, CodSpace.space3)
          : const EdgeInsetsDirectional.fromSTEB(CodSpace.space4, CodSpace.space3, CodSpace.space4, CodSpace.space2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          if (router != null && router.canPop()) ...[
            CodIconButton(icon: CodIcons.chevronLeft, semanticLabel: l.navBack, onPressed: () => context.pop()),
            const SizedBox(width: 10),
          ],
          CodAvatar(initials: customer.initials, tone: avatarTone(customer.avatarHue), whatsapp: true),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    customer.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CodText.label.copyWith(color: c.text),
                  ),
                ),
                Text(
                  context.ltr('${customer.city} · ${customer.phone}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CodText.caption.copyWith(color: c.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          CodPill(label: mode.label, icon: mode.icon, fg: mode.tone.fg, bg: mode.tone.bg, iconSize: 12),
        ],
      ),
    );
  }
}
