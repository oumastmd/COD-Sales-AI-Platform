
/// The 12 order statuses, in the order of the prototype (`ST_ORDER`).
enum OrderStatus {
  newOrder(rail: 0),
  toValidate(rail: 1),
  confirmed(rail: 2),
  preparing(rail: 3),
  shipped(rail: 4),
  delivered(rail: 5),
  paid(rail: 6),
  unreachable(rail: 4),
  postponed(rail: 4),
  cancelled(rail: 1),
  returned(rail: 4),
  duplicate(rail: 0);

  const OrderStatus({required this.rail});

  /// Number of filled segments of the 6-segment progress rail on order cards (`RAILN`).
  final int rail;

  /// The normal path, from validation to payment (`PATH`).
  static const path = [toValidate, confirmed, preparing, shipped, delivered, paid];

  /// Position on [path], or -1 for an exception (unreachable, postponed…).
  int get pathIndex => path.indexOf(this);

  /// The next status on the normal path, if any (`NEXT`).
  OrderStatus? get next => switch (this) {
    newOrder => toValidate,
    toValidate => confirmed,
    confirmed => preparing,
    preparing => shipped,
    shipped => delivered,
    delivered => paid,
    _ => null,
  };
}

class OrderItem {
  const OrderItem({required this.productId, this.variantLabel = '', this.quantity = 1});

  final String productId;

  /// Label of the variant when it was ordered (`Doré · 54`); empty for a product without option.
  final String variantLabel;
  final int quantity;
}

/// Who did something in the order history.
enum OrderActor { ai, seller, courier, customer }

enum OrderEventKind {
  /// The AI created the order after the customer confirmed.
  created,

  /// The seller validated it; the confirmation was sent.
  validated,

  /// A courier was assigned and preparation started ([OrderEvent.courierId]).
  courierAssignedPreparing,

  /// The courier picked up the parcel ([OrderEvent.courierId]).
  pickedUp,
  delivered,

  /// Cash collected ([OrderEvent.amount]).
  paymentCollected,

  /// Free text from the courier or the seller ([OrderEvent.note]).
  note,

  /// The pre-validation check flagged a likely duplicate ([OrderEvent.note]).
  duplicateCheck,

  /// Status changed by hand ([OrderEvent.status]).
  statusChanged,

  /// Courier assigned by hand ([OrderEvent.courierId]).
  courierAssigned,

  /// Order entered by hand (phone or shop sale).
  createdManually,
}

/// One line of the order history. Its text is built from [kind] in the UI (ARB files).
class OrderEvent {
  const OrderEvent({required this.actor, required this.kind, required this.at, this.courierId, this.amount, this.status, this.note});

  final OrderActor actor;
  final OrderEventKind kind;
  final DateTime at;
  final String? courierId;
  final int? amount;
  final OrderStatus? status;
  final String? note;
}

class Order {
  const Order({
    required this.id,
    required this.customerId,
    required this.items,
    required this.status,
    required this.createdAt,
    this.adId,
    this.courierId,
    this.note = '',
    this.address,
    required this.fee,
    required this.total,
    required this.aiCost,
    required this.events,
  });

  final int id;
  final String customerId;
  final List<OrderItem> items;
  final OrderStatus status;
  final DateTime createdAt;

  /// The ad the customer came from; its conversation was free.
  final String? adId;
  final String? courierId;

  /// Why the order is off the normal path (courier remark, cancellation reason…).
  final String note;

  /// Street address given in the conversation; null when the order only has the one in the recap.
  final String? address;

  /// Delivery fee in dirhams (0 when offered).
  final int fee;

  /// Items plus delivery, in dirhams.
  final int total;

  /// What the conversation cost (AI and WhatsApp), in dirhams.
  final double aiCost;
  final List<OrderEvent> events;

  int get quantity => items.fold(0, (sum, item) => sum + item.quantity);

  Order copyWith({OrderStatus? status, String? courierId, List<OrderEvent>? events}) => Order(
    id: id,
    customerId: customerId,
    items: items,
    status: status ?? this.status,
    createdAt: createdAt,
    adId: adId,
    courierId: courierId ?? this.courierId,
    note: note,
    address: address,
    fee: fee,
    total: total,
    aiCost: aiCost,
    events: events ?? this.events,
  );
}

/// The status changes the server accepts (the state machine of the API, `order-state-machine.ts`). In live mode the status sheet
/// offers only these: any other would come back as a refusal.
const Map<OrderStatus, List<OrderStatus>> orderTransitions = {
  OrderStatus.newOrder: [OrderStatus.toValidate, OrderStatus.cancelled, OrderStatus.duplicate],
  OrderStatus.toValidate: [OrderStatus.confirmed, OrderStatus.cancelled, OrderStatus.duplicate],
  OrderStatus.confirmed: [OrderStatus.preparing, OrderStatus.postponed, OrderStatus.cancelled],
  OrderStatus.preparing: [OrderStatus.shipped, OrderStatus.postponed, OrderStatus.cancelled],
  OrderStatus.shipped: [OrderStatus.delivered, OrderStatus.unreachable, OrderStatus.postponed, OrderStatus.returned],
  OrderStatus.delivered: [OrderStatus.paid, OrderStatus.returned],
  OrderStatus.paid: [],
  OrderStatus.unreachable: [OrderStatus.shipped, OrderStatus.postponed, OrderStatus.cancelled, OrderStatus.returned],
  OrderStatus.postponed: [OrderStatus.confirmed, OrderStatus.preparing, OrderStatus.shipped, OrderStatus.cancelled],
  OrderStatus.cancelled: [OrderStatus.toValidate],
  OrderStatus.returned: [],
  OrderStatus.duplicate: [OrderStatus.newOrder, OrderStatus.cancelled],
};
