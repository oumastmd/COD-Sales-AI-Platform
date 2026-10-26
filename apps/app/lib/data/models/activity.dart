
/// Where tapping an activity line, a notification or a toast action leads.
sealed class NavTarget {
  const NavTarget();
}

class ConversationTarget extends NavTarget {
  const ConversationTarget(this.conversationId);

  final String conversationId;
}

class EscalationTarget extends NavTarget {
  const EscalationTarget(this.escalationId);

  final String escalationId;
}

class OrderTarget extends NavTarget {
  const OrderTarget(this.orderId);

  final int orderId;
}

enum ActivityKind {
  /// The AI created [Activity.orderId] and waits for the phone number.
  orderAwaitingPhone,

  /// The AI answered [Activity.customerId], then asked the seller.
  aiAsked,

  /// [Activity.customerId] confirmed [Activity.orderId] for [Activity.amount]; to validate.
  orderToValidate,

  /// The check blocked a reply with [Activity.word].
  replyBlocked,

  /// The AI sent the photo of [Activity.productId] ([Activity.variantLabel]).
  photoSent,

  /// The seller answered a question ([Activity.remembered] when kept for all customers).
  sellerAnswered,

  /// The seller validated [Activity.orderId].
  sellerValidated,
}

/// A line of « Ce qui s’est passé » on the home screen.
class Activity {
  const Activity({
    required this.kind,
    required this.at,
    required this.target,
    this.customerId,
    this.orderId,
    this.amount,
    this.word,
    this.productId,
    this.variantLabel = '',
    this.remembered = false,
  });

  final ActivityKind kind;
  final DateTime at;
  final NavTarget target;

  /// Null when the customer is a sandbox test.
  final String? customerId;
  final int? orderId;
  final int? amount;
  final String? word;
  final String? productId;
  final String variantLabel;
  final bool remembered;
}
