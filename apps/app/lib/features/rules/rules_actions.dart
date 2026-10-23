import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/knowledge.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_toast.dart';

/// Applies [edit] to the rules as they are now and keeps the result: the AI follows it at once.
void editRules(WidgetRef ref, ShopRules Function(ShopRules rules) edit) {
  final rules = ref.read(rulesProvider).value;
  if (rules != null) ref.read(knowledgeRepositoryProvider).saveRules(edit(rules));
}

/// « Enregistrer »: everything is kept as it is typed, so this only confirms.
void confirmRules(BuildContext context, WidgetRef ref) =>
    ref.read(codToastProvider.notifier).show(CodToastData(AppLocalizations.of(context).toastRulesSaved));

/// Stops the AI from saying [phrase] (`addBanned`); an empty text adds nothing. Returns whether it was added.
bool addBannedPhrase(BuildContext context, WidgetRef ref, String phrase) {
  final text = phrase.trim();
  if (text.isEmpty) return false;
  editRules(ref, (rules) => rules.copyWith(banned: [...rules.banned, text]));
  ref.read(codToastProvider.notifier).show(CodToastData(AppLocalizations.of(context).toastBannedAdded));
  return true;
}

/// Lets the AI say [phrase] again (`remove` of a chip); every copy of it goes.
void removeBannedPhrase(BuildContext context, WidgetRef ref, String phrase) {
  editRules(ref, (rules) => rules.copyWith(banned: [...rules.banned.where((b) => b != phrase)]));
  ref.read(codToastProvider.notifier).show(CodToastData(AppLocalizations.of(context).toastBannedRemoved(phrase)));
}
