import '../models/activity.dart';
import '../models/city.dart';
import '../models/conversation.dart';
import '../models/escalation.dart';
import '../models/knowledge.dart';
import '../models/message.dart';
import '../repositories/escalation_repository.dart';
import 'mock_store.dart';

class MockEscalationRepository implements EscalationRepository {
  MockEscalationRepository(this._db);

  final MockStore _db;

  @override
  Stream<List<Escalation>> watchEscalations() => _db.escalations.watch();

  @override
  Stream<List<HumanRequest>> watchHumanRequests() => _db.humanRequests.watch();

  @override
  Future<AnswerOutcome> answer(EscalationAnswer answer) async {
    final matches = _db.escalations.value.where((e) => e.id == answer.escalationId);
    final text = answer.text.trim();
    if (matches.isEmpty || text.isEmpty) return const AnswerOutcome();
    final escalation = matches.first;
    final now = _db.now;
    final general = answer.scope == AnswerScope.general;
    final conversation = _db.conversation(escalation.conversationId);

    if (conversation != null) {
      _db.updateConversation(
        conversation.id,
        (c) =>
            c.copyWith(mode: escalation.reason == EscalationReason.complaint ? ConversationMode.toHandle : ConversationMode.ai, unread: 0),
      );
      _db.appendMessage(
        conversation.id,
        TextMessage(
          id: _db.messageIds.next(),
          sender: MessageSender.seller,
          at: now,
          text: escalation.adaptedReply(text),
          relayed: true,
          original: text,
          status: DeliveryStatus.delivered,
          why: [
            // A code line: its argument has no line break and no « | » (like the API's `why()`).
            'seller_reply_shown|${text.replaceAll(RegExp(r'[|\s]+'), ' ').trim()}',
            'adapted_to_language',
            general ? 'remembered_for_all' : 'particular_not_remembered',
          ],
        ),
        bump: false,
      );
    }
    _db.escalations.update((list) => List.unmodifiable(list.where((e) => e.id != escalation.id)));

    final customer = conversation == null ? null : _db.customer(conversation.customerId);
    String? learnedId;
    if (general) {
      learnedId = _db.nextId('L');
      final entry = LearnedAnswer(
        id: learnedId,
        question: escalation.questionFr,
        answer: text,
        sourceCustomer: customer?.shortName,
        date: now,
        isNew: true,
      );
      _db.learned.update((list) => List.unmodifiable([entry, ...list]));
    }

    String? addedCity;
    if (answer.cityToAdd case final city? when escalation.reason == EscalationReason.city) {
      addedCity = city.name;
      final added = City(name: city.name, altNames: city.altNames, fee: city.fee, deliveryHours: city.deliveryHours, isNew: true);
      _db.cities.update((list) => List.unmodifiable([...list, added]));
    }

    _db.addActivity(
      Activity(
        kind: ActivityKind.sellerAnswered,
        at: now,
        customerId: customer?.id,
        remembered: general,
        target: ConversationTarget(escalation.conversationId),
      ),
    );
    return AnswerOutcome(learnedId: learnedId, addedCity: addedCity);
  }

  @override
  Future<void> addEscalation(Escalation escalation) async =>
      _db.escalations.update((list) => List.unmodifiable([...list, escalation]));

  @override
  Future<void> markHandled(String requestId) async {
    final matches = _db.humanRequests.value.where((h) => h.id == requestId);
    if (matches.isEmpty) return;
    _db.updateList(_db.humanRequests, (h) => h.id == requestId, (h) => h.copyWith(done: true));
    _db.updateConversation(matches.first.conversationId, (c) => c.copyWith(mode: ConversationMode.ai));
  }
}
