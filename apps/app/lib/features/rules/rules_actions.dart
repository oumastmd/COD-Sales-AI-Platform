import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/knowledge.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_toast.dart';

/// The write of an edit, ready to run later (when the seller pauses typing): it holds all it needs, so it can also run as the
/// screen closes. The edit is applied to the rules as the database holds them; two edits in a row are both kept.
void Function() rulesEdit(BuildContext context, WidgetRef ref, ShopRules Function(ShopRules rules) edit) {
  final toast = ref.read(codToastProvider.notifier);
  final failed = AppLocalizations.of(context).saveFailed;
  final repository = ref.read(knowledgeRepositoryProvider);
  return () => repository.updateRules(edit).catchError((Object _) => toast.show(CodToastData(failed)));
}

/// Keeps [edit] at once: the AI follows it from the next message.
void editRules(BuildContext context, WidgetRef ref, ShopRules Function(ShopRules rules) edit) => rulesEdit(context, ref, edit)();

/// « Enregistrer »: everything is kept as it is typed, so this only confirms.
void confirmRules(BuildContext context, WidgetRef ref) =>
    ref.read(codToastProvider.notifier).show(CodToastData(AppLocalizations.of(context).toastRulesSaved));

/// Stops the AI from saying [phrase] (`addBanned`); an empty text adds nothing. Returns whether it was added.
bool addBannedPhrase(BuildContext context, WidgetRef ref, String phrase) {
  final text = phrase.trim();
  if (text.isEmpty) return false;
  editRules(context, ref, (rules) => rules.copyWith(banned: [...rules.banned, text]));
  ref.read(codToastProvider.notifier).show(CodToastData(AppLocalizations.of(context).toastBannedAdded));
  return true;
}

/// Lets the AI say [phrase] again (`remove` of a chip); every copy of it goes.
void removeBannedPhrase(BuildContext context, WidgetRef ref, String phrase) {
  editRules(context, ref, (rules) => rules.copyWith(banned: [...rules.banned.where((b) => b != phrase)]));
  ref.read(codToastProvider.notifier).show(CodToastData(AppLocalizations.of(context).toastBannedRemoved(phrase)));
}
