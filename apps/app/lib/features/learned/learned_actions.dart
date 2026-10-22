import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/knowledge.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_toast.dart';
import 'learned_state.dart';

/// « Modifier »: the answer becomes a field in its card (`edit`); one at a time.
void startEditing(WidgetRef ref, LearnedAnswer answer) => ref.read(editingLearnedProvider.notifier).set(answer.id);

/// « Annuler »: the answer stays as it was.
void stopEditing(WidgetRef ref) => ref.read(editingLearnedProvider.notifier).set(null);

/// « Enregistrer »: the AI uses the corrected answer from now on.
Future<void> saveAnswer(BuildContext context, WidgetRef ref, LearnedAnswer answer, String text) async {
  final l = AppLocalizations.of(context);
  await ref.read(knowledgeRepositoryProvider).updateAnswer(answer.id, text);
  stopEditing(ref);
  ref.read(codToastProvider.notifier).show(CodToastData(l.toastLearnedFixed));
}

/// « Supprimer »: the AI stops using the answer; the seller has 5 seconds to bring it back.
Future<void> deleteAnswer(BuildContext context, WidgetRef ref, LearnedAnswer answer) async {
  final l = AppLocalizations.of(context);
  final knowledge = ref.read(knowledgeRepositoryProvider);
  final deleted = await knowledge.deleteAnswer(answer.id);
  if (ref.read(editingLearnedProvider) == answer.id) stopEditing(ref);
  ref.read(codToastProvider.notifier).show(
    CodToastData(
      l.toastLearnedDeleted,
      actionLabel: l.toastUndo,
      countdown: true,
      onAction: () {
        if (deleted != null) knowledge.restoreAnswer(deleted);
      },
    ),
  );
}
