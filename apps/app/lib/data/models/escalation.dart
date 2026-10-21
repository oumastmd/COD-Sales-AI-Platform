/// Why the AI asks the seller (« Questions de l’IA »).
enum EscalationReason { unknown, city, blocked, complaint }

/// Whether the seller's answer is remembered for all customers.
enum AnswerScope { general, particular }

class Suggestion {
  const Suggestion({required this.text, required this.adapted});

  /// The suggested answer, in French.
  final String text;

  /// The same answer as the AI would send it, in the customer's language.
  final String adapted;
}

/// The reply the pre-send check blocked, split around the banned phrase.
class BlockedDraft {
  const BlockedDraft(this.before, this.word, this.after);

  final String before;
  final String word;
  final String after;
}

class Escalation {
  const Escalation({
    required this.id,
    required this.conversationId,
    required this.reason,
    required this.at,
    required this.question,
    this.translation,
    required this.questionFr,
    required this.summary,
    required this.suggestions,
    required this.scope,
    this.city,
    this.blockedDraft,
  });

  final String id;

  /// [sandboxConversationId] when asked from the sandbox.
  final String conversationId;
  final EscalationReason reason;
  final DateTime at;

  /// The customer's words.
  final String question;
  final String? translation;

  /// The question in plain French, reused by notifications and « Ce que l’IA a appris ».
  final String questionFr;
  final String summary;
  final List<Suggestion> suggestions;

  /// The scope proposed by default.
  final AnswerScope scope;

  /// The unknown city, for [EscalationReason.city].
  final String? city;
  final BlockedDraft? blockedDraft;

  static const sandboxConversationId = 'sandbox';
}

enum HumanRequestKind { complaint, exchange, productReturn }

/// A conversation in « À traiter par un humain ».
class HumanRequest {
  const HumanRequest({
    required this.id,
    required this.conversationId,
    required this.kind,
    required this.orderId,
    required this.since,
    required this.summary,
    required this.aiSaid,
    this.done = false,
  });

  final String id;
  final String conversationId;
  final HumanRequestKind kind;
  final int orderId;
  final DateTime since;
  final String summary;

  /// What the AI already told the customer.
  final String aiSaid;
  final bool done;

  HumanRequest copyWith({bool? done}) => HumanRequest(
    id: id,
    conversationId: conversationId,
    kind: kind,
    orderId: orderId,
    since: since,
    summary: summary,
    aiSaid: aiSaid,
    done: done ?? this.done,
  );
}
