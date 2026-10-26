import '../models/ad.dart';
import '../models/conversation.dart';
import '../models/escalation.dart';
import '../models/message.dart';
import '../models/order.dart';
import 'mock_store.dart';
import 'seed/seed_time.dart';

/// What the real server will do during the guided demo: Rania writes from the « Bague Soleil » ad, the AI answers,
/// asks the seller, then creates order #1049. Mock only — nothing here exists in the production repositories.
///
/// Every event is stamped with the app clock; the demo moves the clock forward between events.
class MockDemoServer {
  MockDemoServer(this._db);

  final MockStore _db;

  static const customerId = 'k1';
  static const conversationId = 'c0';
  static const questionId = 'e0';
  static const orderId = 1049;
  static const adId = 'ad2';

  /// The customer's first question, asked in darija and written in Latin letters.
  static const question = 'Wach t9dr tktbli smiya dyal khti f carte ? Hdiya hadi.';

  /// The seller's suggested answer, in French, and what the AI sends in its place.
  static const suggestedAnswer = 'Oui, on ajoute une petite carte avec le prénom, c’est offert.';

  /// Rania writes for the first time: the conversation is created and goes first in the list.
  void customerArrives() {
    if (_db.conversation(conversationId) != null) return;
    final conversation = Conversation(
      id: conversationId,
      customerId: customerId,
      mode: ConversationMode.ai,
      unread: 1,
      adId: adId,
      language: ConversationLanguage.darijaLatin,
      freeUntil: date(28, 10),
      messages: [
        SystemMessage(id: _db.messageIds.next(), at: _db.now, event: SystemEvent.adArrival, adId: adId, network: AdNetwork.instagram),
        TextMessage(
          id: _db.messageIds.next(),
          sender: MessageSender.customer,
          at: _db.now,
          text: 'Salam, bghit nchouf had l’bague',
          translation: 'Bonjour, je voudrais voir cette bague',
        ),
      ],
      lastActivityAt: _db.now,
    );
    _db.conversations.update((list) => List.unmodifiable([conversation, ...list]));
  }

  /// A message of the customer; it counts as unread unless the seller is looking at the conversation.
  void customerWrites(String text, {String? translation, bool viewing = false}) => _add(
    TextMessage(id: _db.messageIds.next(), sender: MessageSender.customer, at: _db.now, text: text, translation: translation),
    unread: !viewing,
  );

  /// A voice note of the customer; returns its id so the transcription can be opened.
  String customerSendsVoice({required Duration duration, required String transcript, required String translation, bool viewing = false}) {
    final id = _db.messageIds.next();
    _add(VoiceMessage(id: id, at: _db.now, duration: duration, transcript: transcript, translation: translation), unread: !viewing);
    return id;
  }

  void aiWrites(String text, {List<String> why = const []}) => _add(
    TextMessage(id: _db.messageIds.next(), sender: MessageSender.ai, at: _db.now, text: text, why: why, status: DeliveryStatus.read),
  );

  /// The AI sends the real photo of a variant; returns the message id (to open « Pourquoi cette réponse »).
  String aiSendsPhoto({required String productId, required String variantLabel, required String caption, List<String> why = const []}) {
    final id = _db.messageIds.next();
    _add(ImageMessage(id: id, at: _db.now, productId: productId, variantLabel: variantLabel, caption: caption, why: why));
    return id;
  }

  void aiSendsRecap({
    required List<RecapLine> lines,
    required String total,
    required String address,
    required String question,
    List<String> why = const [],
  }) => _add(
    RecapMessage(id: _db.messageIds.next(), at: _db.now, lines: lines, total: total, address: address, question: question, why: why),
  );

  /// The AI does not know the answer: it tells the customer, writes the line « Question envoyée » and waits for the seller.
  void askSeller() {
    _add(SystemMessage(id: _db.messageIds.next(), at: _db.now, event: SystemEvent.escalated, reason: EscalationReason.unknown));
    _db.updateConversation(conversationId, (c) => c.copyWith(mode: ConversationMode.waiting));
    if (_db.escalations.value.any((e) => e.id == questionId)) return;
    final escalation = Escalation(
      id: questionId,
      conversationId: conversationId,
      reason: EscalationReason.unknown,
      at: _db.now,
      question: question,
      translation: 'Pouvez-vous écrire le prénom de ma sœur sur une carte ? C’est un cadeau.',
      questionFr: 'Vous pouvez ajouter une carte avec un prénom ?',
      summary: 'Rania veut offrir la Bague Soleil or rose à sa sœur. Elle demande une carte avec le prénom.',
      questionAr: 'هل يمكنكم إضافة بطاقة عليها اسم؟',
      summaryAr: 'رانية تريد إهداء Bague Soleil بلون الذهب الوردي لأختها. تطلب بطاقة عليها الاسم.',
      suggestions: const [Suggestion(text: suggestedAnswer, adapted: 'Ah, nzidou lik carte sghira fiha smiya, b blash.')],
      scope: AnswerScope.general,
    );
    _db.escalations.update((list) => List.unmodifiable([escalation, ...list]));
  }

  /// Rania confirmed the summary: the AI creates order #1049, « À valider ».
  void createOrder() {
    if (_db.order(orderId) != null) return;
    final now = _db.now;
    final order = Order(
      id: orderId,
      customerId: customerId,
      items: const [OrderItem(productId: 'p1', variantLabel: 'Or rose · 54')],
      status: OrderStatus.toValidate,
      createdAt: now,
      adId: adId,
      address: 'Hay Dakhla, rue 12, n° 8',
      fee: 19,
      total: 148,
      aiCost: 0.29,
      events: [OrderEvent(actor: OrderActor.ai, kind: OrderEventKind.created, at: now)],
    );
    _db.orders.update((list) => List.unmodifiable([order, ...list]));
    _db.updateConversation(conversationId, (c) => c.copyWith(orderId: orderId));
    _add(
      SystemMessage(
        id: _db.messageIds.next(),
        at: now,
        event: SystemEvent.orderCreated,
        orderId: orderId,
        orderStatus: OrderStatus.toValidate,
      ),
    );
  }

  void _add(Message message, {bool unread = false}) {
    _db.appendMessage(conversationId, message);
    if (unread) _db.updateConversation(conversationId, (c) => c.copyWith(unread: c.unread + 1));
  }
}
