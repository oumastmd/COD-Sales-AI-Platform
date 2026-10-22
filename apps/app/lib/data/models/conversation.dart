import 'message.dart';

/// Who answers the customer right now.
enum ConversationMode {
  /// The AI answers on its own.
  ai,

  /// The seller took over; the AI is silent for this customer.
  seller,

  /// The AI asked the seller a question and waits.
  waiting,

  /// Sent to « À traiter par un humain » (complaint, exchange, return).
  toHandle,
}

enum ConversationLanguage { darijaLatin, darijaArabic, french }

class Conversation {
  const Conversation({
    required this.id,
    required this.customerId,
    required this.mode,
    this.unread = 0,
    this.adId,
    required this.language,
    this.orderId,
    this.cost = 0,
    this.freeUntil,
    required this.messages,
    required this.lastActivityAt,
  });

  final String id;
  final String customerId;
  final ConversationMode mode;
  final int unread;

  /// The ad the customer came from.
  final String? adId;
  final ConversationLanguage language;
  final int? orderId;

  /// What the conversation cost so far, in dirhams (0 inside the free window).
  final double cost;

  /// Last day of the free WhatsApp window opened by the ad, if any.
  final DateTime? freeUntil;
  final List<Message> messages;

  /// Time shown in the list, which is sorted on it. Like `t` in the prototype, only messages
  /// written in the conversation move it; the order confirmation and relayed answers do not.
  final DateTime lastActivityAt;

  Conversation copyWith({ConversationMode? mode, int? unread, int? orderId, List<Message>? messages, DateTime? lastActivityAt}) =>
      Conversation(
        id: id,
        customerId: customerId,
        mode: mode ?? this.mode,
        unread: unread ?? this.unread,
        adId: adId,
        language: language,
        orderId: orderId ?? this.orderId,
        cost: cost,
        freeUntil: freeUntil,
        messages: messages ?? this.messages,
        lastActivityAt: lastActivityAt ?? this.lastActivityAt,
      );
}
