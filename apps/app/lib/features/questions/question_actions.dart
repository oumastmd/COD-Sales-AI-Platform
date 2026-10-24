import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../data/api/api_client.dart';
import '../../data/models/activity.dart';
import '../../data/models/city.dart';
import '../../data/models/escalation.dart';
import '../../data/providers.dart';
import '../../data/repositories/escalation_repository.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_toast.dart';
import '../learned/learned_state.dart';
import 'questions_state.dart';

/// True while an answer is on its way to the customer: the button shows it and ignores a second tap.
class SendingAnswer extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final sendingAnswerProvider = NotifierProvider<SendingAnswer, bool>(SendingAnswer.new);

/// Sends the answer to [question] (`sendEsc`): to the customer, remembered or not, with the city added if asked.
Future<void> sendAnswer(BuildContext context, WidgetRef ref, Escalation question) async {
  if (ref.read(sendingAnswerProvider)) return;
  final l = AppLocalizations.of(context);
  final toast = ref.read(codToastProvider.notifier);
  final state = ref.read(questionsControllerProvider);
  final text = state.draft.trim();
  if (text.isEmpty) {
    toast.show(CodToastData(l.questionNeedText));
    return;
  }
  final scope = state.scope ?? question.scope;
  final city = question.city;
  final addCity = question.reason == EscalationReason.city && state.cityAdd && city != null;
  final fee = int.tryParse(state.cityFee) ?? 25;
  final sending = ref.read(sendingAnswerProvider.notifier)..set(true);
  final AnswerOutcome outcome;
  try {
    outcome = await ref
        .read(escalationRepositoryProvider)
        .answer(
          EscalationAnswer(
            escalationId: question.id,
            text: text,
            scope: scope,
            cityToAdd: addCity
                ? City(name: city, altNames: [city.toLowerCase()], fee: fee == 0 ? 25 : fee, deliveryHours: parseDelayHours(state.cityDelay))
                : null,
          ),
        );
  } on ApiException catch (error) {
    // Already answered (another tap, or another device): not an error for the seller, the question just leaves the list.
    if (error.kind != ApiErrorKind.conflict) rethrow;
    toast.show(CodToastData(l.questionAlreadyAnswered));
    ref.invalidate(escalationsProvider);
    return;
  } finally {
    sending.set(false);
  }
  // The server has closed the question: leave the list at once instead of waiting for the realtime update.
  ref.invalidate(escalationsProvider);
  if (outcome.learnedId != null) ref.read(lastLearnedIdProvider.notifier).set(outcome.learnedId);
  final remaining = ref.read(escalationsProvider).value?.length ?? 0;
  ref.read(questionsControllerProvider.notifier).open(clampedIndex(state, remaining));

  final message = scope == AnswerScope.general ? l.questionSentGeneral : l.questionSentParticular;
  final extra = outcome.addedCity == null ? '' : ' ${l.questionCityAdded(outcome.addedCity!)}';
  final inConversation = question.conversationId != Escalation.sandboxConversationId;
  toast.show(
    CodToastData(
      '$message$extra',
      actionLabel: inConversation ? l.actionSee : null,
      onAction: inConversation && context.mounted ? () => followTarget(context, ConversationTarget(question.conversationId)) : null,
    ),
  );
}
