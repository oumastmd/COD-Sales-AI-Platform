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
  const BlockedDraft(this.before, this.word, this.after, {this.reason});

  /// Why the check refused the reply when it is not a banned phrase (« langue différente de la cliente »); null for a phrase.
  final String? reason;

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
    this.questionAr,
    this.summaryAr,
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

  /// The question and its summary in Arabic, written by the server for a seller who uses the app in Arabic (null until translated).
  final String? questionAr;
  final String? summaryAr;
  final List<Suggestion> suggestions;

  /// The scope proposed by default.
  final AnswerScope scope;

  /// The unknown city, for [EscalationReason.city].
  final String? city;
  final BlockedDraft? blockedDraft;

  static const sandboxConversationId = 'sandbox';

  /// The question and the summary in the seller's language: the Arabic ones when she uses the app in Arabic and they exist.
  String questionIn(String language) => language == 'ar' ? questionAr ?? questionFr : questionFr;
  String summaryIn(String language) => language == 'ar' ? summaryAr ?? summary : summary;

  /// What the customer receives for the seller's [text]: the AI's adaptation when it is one of the suggestions,
  /// otherwise the text itself (the real AI adapts it to the customer's language).
  String adaptedReply(String text) {
    for (final suggestion in suggestions) {
      if (suggestion.text == text) return suggestion.adapted;
    }
    return text;
  }

  bool isSuggestion(String text) => suggestions.any((s) => s.text == text);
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
    this.summaryAr,
    required this.aiSaid,
    this.done = false,
  });

  final String id;
  final String conversationId;
  final HumanRequestKind kind;
  final int orderId;
  final DateTime since;
  final String summary;

  /// The summary in Arabic, written by the server (null until translated).
  final String? summaryAr;
  String summaryIn(String language) => language == 'ar' ? summaryAr ?? summary : summary;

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
    summaryAr: summaryAr,
    aiSaid: aiSaid,
    done: done ?? this.done,
  );
}
