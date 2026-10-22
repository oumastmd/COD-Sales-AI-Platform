import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/conversation.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_toast.dart';

/// « Prendre la main » and « Rendre à l’IA » (`toggleHand`): the seller answers from now on, or the AI takes the
/// conversation back. A toast says which.
Future<void> toggleHand(BuildContext context, WidgetRef ref, Conversation conversation) async {
  final l = AppLocalizations.of(context);
  final repository = ref.read(conversationRepositoryProvider);
  final toast = ref.read(codToastProvider.notifier);
  final toSeller = conversation.mode != ConversationMode.seller;
  toSeller ? await repository.takeOver(conversation.id) : await repository.handBack(conversation.id);
  toast.show(CodToastData(toSeller ? l.toastTakenOver : l.toastHandedBack));
}
