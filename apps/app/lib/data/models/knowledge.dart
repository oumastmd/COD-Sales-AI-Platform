/// An answer the seller asked the AI to remember for all customers.
class LearnedAnswer {
  const LearnedAnswer({
    required this.id,
    required this.question,
    required this.answer,
    this.sourceCustomer,
    required this.date,
    this.uses = 0,
    this.isNew = false,
  });

  final String id;
  final String question;
  final String answer;

  /// Short name of the customer the answer was first written for; null for a sandbox test.
  final String? sourceCustomer;
  final DateTime date;

  /// How many times the AI reused it.
  final int uses;
  final bool isNew;

  LearnedAnswer copyWith({String? answer}) => LearnedAnswer(
    id: id,
    question: question,
    answer: answer ?? this.answer,
    sourceCustomer: sourceCustomer,
    date: date,
    uses: uses,
    isNew: isNew,
  );
}

/// What the AI may say about the jewels, and what it must never say.
class ShopRules {
  const ShopRules({required this.quality, required this.banned, required this.returnPolicy});

  /// The « Informations produits et garanties » sheet, the only source for material and durability answers.
  final String quality;

  /// Phrases the pre-send check blocks.
  final List<String> banned;

  /// Exchange and return policy.
  final String returnPolicy;

  ShopRules copyWith({String? quality, List<String>? banned, String? returnPolicy}) =>
      ShopRules(quality: quality ?? this.quality, banned: banned ?? this.banned, returnPolicy: returnPolicy ?? this.returnPolicy);
}
