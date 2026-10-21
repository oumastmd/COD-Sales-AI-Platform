import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/cod_tokens.dart';
import 'conversation_detail_pane.dart';
import 'conversation_list_pane.dart';
import 'conversations_state.dart';

/// « Conversations » and « Conversation »: on desktop the list and the open conversation side by side;
/// on mobile the list, and the conversation as its own screen.
class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key, this.conversationId});

  /// From the address `/conversations/:id`; none on `/conversations`.
  final String? conversationId;

  @override
  ConsumerState<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  @override
  void initState() {
    super.initState();
    _remember();
  }

  @override
  void didUpdateWidget(ConversationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _remember();
  }

  /// The conversation named by the address stays selected when the list comes back.
  void _remember() {
    final id = widget.conversationId;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(selectedConversationIdProvider) != id) ref.read(selectedConversationIdProvider.notifier).set(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.conversationId;
    final String selected = id ?? ref.watch(selectedConversationIdProvider);
    if (!context.isDesktop) {
      return id == null ? ConversationListPane(selectedId: selected) : ConversationDetailPane(conversationId: id);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 380,
          decoration: BoxDecoration(
            border: BorderDirectional(end: BorderSide(color: context.cod.border)),
          ),
          child: ConversationListPane(selectedId: selected),
        ),
        Expanded(child: ConversationDetailPane(conversationId: selected)),
      ],
    );
  }
}
