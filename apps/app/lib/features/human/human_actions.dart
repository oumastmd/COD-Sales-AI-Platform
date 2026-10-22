import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../data/models/conversation.dart';
import '../../data/models/escalation.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_toast.dart';
import '../conversations/conversation_actions.dart';

/// « Prendre la main »: the seller answers this customer (unless already doing so) and the conversation opens.
Future<void> takeRequest(BuildContext context, WidgetRef ref, HumanRequest request) async {
  final conversation = ref.read(conversationsByIdProvider)[request.conversationId];
  if (conversation == null) return;
  if (conversation.mode != ConversationMode.seller) await toggleHand(context, ref, conversation);
  if (context.mounted) context.openConversation(conversation.id);
}

/// « Marquer comme traité »: the request leaves the queue and the AI takes the conversation back.
Future<void> markRequestHandled(BuildContext context, WidgetRef ref, HumanRequest request) async {
  final l = AppLocalizations.of(context);
  await ref.read(escalationRepositoryProvider).markHandled(request.id);
  ref.read(codToastProvider.notifier).show(
    CodToastData(switch (request.kind) {
      HumanRequestKind.complaint => l.toastHumanComplaintDone,
      HumanRequestKind.exchange => l.toastHumanExchangeDone,
      HumanRequestKind.productReturn => l.toastHumanReturnDone,
    }),
  );
}
