import '../api/api_client.dart';
import '../models/escalation.dart';
import '../repositories/escalation_repository.dart';
import 'supabase_support.dart';

/// Splits the blocked reply around the banned phrase, whatever its capitals in the draft.
BlockedDraft? blockedDraftOf(String? draft, String? phrase) {
  if (draft == null || phrase == null || phrase.isEmpty) return null;
  final at = draft.toLowerCase().indexOf(phrase.toLowerCase());
  // Not a phrase of the reply: the check refused it for another reason (language, script, amount…).
  if (at < 0) return BlockedDraft(draft, '', '', reason: phrase);
  return BlockedDraft(draft.substring(0, at), draft.substring(at, at + phrase.length), draft.substring(at + phrase.length));
}

Escalation escalationFromRow(Row row) => Escalation(
  id: row['id'] as String,
  conversationId: (row['from_sandbox'] as bool) ? Escalation.sandboxConversationId : row['conversation_id'] as String,
  reason: parseEnum(EscalationReason.values, row['reason'] as String),
  at: asTime(row['created_at']),
  question: row['question'] as String,
  translation: row['question_translation_fr'] as String?,
  questionFr: (row['question_fr'] as String?) ?? row['question'] as String,
  summary: (row['summary'] as String?) ?? '',
  questionAr: row['question_ar'] as String?,
  summaryAr: row['summary_ar'] as String?,
  suggestions: [
    for (final s in ((row['suggestions'] as List?) ?? const []).cast<Row>()) Suggestion(text: s['text'] as String, adapted: s['adapted'] as String),
  ],
  scope: parseEnum(AnswerScope.values, row['proposed_scope'] as String),
  city: row['city_name'] as String?,
  blockedDraft: blockedDraftOf(row['blocked_draft'] as String?, row['blocked_phrase'] as String?),
);

HumanRequest humanRequestFromRow(Row row) => HumanRequest(
  id: row['id'] as String,
  conversationId: row['conversation_id'] as String,
  kind: parseEnum(HumanRequestKind.values, row['kind'] as String, special: {'return': HumanRequestKind.productReturn}),
  orderId: (row['order'] as Row?)?['number'] as int? ?? 0,
  since: asTime(row['created_at']),
  summary: (row['summary'] as String?) ?? '',
  summaryAr: row['summary_ar'] as String?,
  aiSaid: (row['ai_said'] as String?) ?? '',
);

class SupabaseEscalationRepository implements EscalationRepository {
  SupabaseEscalationRepository(this._scope, this._api);

  final ShopScope _scope;
  final ApiClient _api;

  @override
  Stream<List<Escalation>> watchEscalations() => watchQuery(_scope, ['escalations'], () async {
    final rows = await _scope.client.from('escalations').select().eq('status', 'open').order('created_at', ascending: true).order('id', ascending: true);
    return [for (final row in rows) escalationFromRow(row)];
  });

  @override
  Stream<List<HumanRequest>> watchHumanRequests() => watchQuery(_scope, ['human_requests'], () async {
    final rows = await _scope.client
        .from('human_requests')
        .select('id, conversation_id, kind, created_at, summary, summary_ar, ai_said, order:orders(number)')
        .eq('status', 'open')
        .order('created_at', ascending: false)
        .order('id', ascending: true);
    return [for (final row in rows) humanRequestFromRow(row)];
  });

  @override
  Future<void> addEscalation(Escalation escalation) => throw UnimplementedError('The sandbox raises its questions through the API (M5c step 5)');

  @override
  Future<AnswerOutcome> answer(EscalationAnswer answer) async {
    final city = answer.cityToAdd;
    final result = await _api.post(
      '/escalations/${answer.escalationId}/answer',
      body: {
        'text': answer.text,
        'scope': answer.scope.name,
        if (city != null) 'city': {'name': city.name, 'altNames': city.altNames, 'feeDh': city.fee, 'deliveryHours': city.deliveryHours},
      },
    );
    final outcome = result! as Map<String, dynamic>;
    return AnswerOutcome(learnedId: outcome['learnedId'] as String?, addedCity: outcome['addedCity'] as String?);
  }

  @override
  Future<void> markHandled(String requestId) async {
    await _api.post('/human-requests/$requestId/handled');
  }
}
