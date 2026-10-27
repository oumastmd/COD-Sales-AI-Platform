import '../../core/formats.dart';
import '../models/activity.dart';
import '../models/customer.dart';
import '../models/message.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';
import 'mock_store.dart';

/// Cost of the WhatsApp confirmation template, in dirhams.
const _confirmationCost = 0.21;

class MockOrderRepository implements OrderRepository {
  MockOrderRepository(this._db);

  final MockStore _db;
  ({int orderId, String? conversationId, String? messageId})? _lastValidation;

  @override
  Stream<List<Order>> watchOrders() => _db.orders.watch();

  @override
  Future<void> validate(int orderId) async {
    final order = _db.order(orderId);
    if (order == null) return;
    final now = _db.now;
    _db.updateOrder(
      orderId,
      (o) => o.copyWith(
        status: OrderStatus.confirmed,
        events: [
          ...o.events,
          OrderEvent(actor: OrderActor.seller, kind: OrderEventKind.validated, at: now),
        ],
      ),
    );
    final conversation = _db.conversationOf(order.customerId);
    String? messageId;
    if (conversation != null) {
      messageId = _db.messageIds.next();
      _db.appendMessage(
        conversation.id,
        TextMessage(
          id: messageId,
          sender: MessageSender.ai,
          at: now,
          // What the customer receives: darija in Arabic letters, whatever the language of the seller's app (as the server writes it).
          text: 'الطلب ديالكم #$orderId تأكد. المجموع: ${fmtNum(order.total)} درهم. الموزع غادي يتصل بيكم قبل ما يدوز. شكرا !',
          status: DeliveryStatus.delivered,
          template: true,
          why: const ['template_approved', 'sent_after_validation'],
        ),
        bump: false,
      );
    }
    _lastValidation = (orderId: orderId, conversationId: conversation?.id, messageId: messageId);
    _db.addActivity(
      Activity(kind: ActivityKind.sellerValidated, at: now, orderId: orderId, customerId: order.customerId, target: OrderTarget(orderId)),
    );
    _db.addCost(_confirmationCost);
  }

  @override
  Future<void> undoValidation(int orderId) async {
    final last = _lastValidation;
    if (last == null || last.orderId != orderId) return;
    _lastValidation = null;
    _db.updateOrder(orderId, (o) => o.copyWith(status: OrderStatus.toValidate, events: o.events.sublist(0, o.events.length - 1)));
    if (last.conversationId case final conversationId?) {
      _db.updateConversation(conversationId, (c) => c.copyWith(messages: [...c.messages.where((m) => m.id != last.messageId)]));
    }
    _db.activity.update((list) => List.unmodifiable(list.where((a) => !(a.kind == ActivityKind.sellerValidated && a.orderId == orderId))));
    // Like the prototype, the cost of the confirmation stays counted (MIGRATION_NOTES.md).
  }

  @override
  Future<void> setStatus(int orderId, OrderStatus status) async {
    final order = _db.order(orderId);
    if (order == null || order.status == status) return;
    final now = _db.now;
    final events = [...order.events];
    var courierId = order.courierId;
    if ((status == OrderStatus.preparing || status == OrderStatus.shipped) && courierId == null) {
      courierId = _courierFor(_db.customer(order.customerId));
      events.add(OrderEvent(actor: OrderActor.seller, kind: OrderEventKind.courierAssigned, at: now, courierId: courierId));
    }
    const byCourier = [OrderStatus.delivered, OrderStatus.paid, OrderStatus.unreachable, OrderStatus.returned];
    events.add(
      OrderEvent(
        actor: byCourier.contains(status) ? OrderActor.courier : OrderActor.seller,
        kind: OrderEventKind.statusChanged,
        at: now,
        status: status,
      ),
    );
    _db.updateOrder(orderId, (o) => o.copyWith(status: status, courierId: courierId, events: events));
  }

  @override
  Future<void> assignCourier(int orderId, String courierId) async {
    final event = OrderEvent(actor: OrderActor.seller, kind: OrderEventKind.courierAssigned, at: _db.now, courierId: courierId);
    _db.updateOrder(orderId, (o) => o.copyWith(courierId: courierId, events: [...o.events, event]));
  }

  @override
  Future<Order> createManualOrder(ManualOrder draft) async {
    final now = _db.now;
    final customer = Customer(
      id: _db.nextId('km'),
      name: draft.customerName.trim(),
      city: draft.city,
      phone: draft.phone,
      avatarHue: _manualCustomerHue,
    );
    _db.customers.update((list) => List.unmodifiable([...list, customer]));
    final products = _db.products.value;
    final product = products.firstWhere((p) => p.variants.any((v) => v.id == draft.variantId), orElse: () => products.first);
    final variant = product.variants.where((v) => v.id == draft.variantId).firstOrNull ?? product.variants.first;
    final cities = _db.cities.value.where((c) => c.name == draft.city);
    final fee = cities.isEmpty ? 0 : cities.first.fee;
    final id = _db.orders.value.fold(0, (max, o) => o.id > max ? o.id : max) + 1;
    final order = Order(
      id: id,
      customerId: customer.id,
      items: [OrderItem(productId: product.id, variantLabel: variant.label)],
      status: OrderStatus.confirmed,
      createdAt: now,
      fee: fee,
      total: product.price + fee,
      aiCost: 0,
      events: [OrderEvent(actor: OrderActor.seller, kind: OrderEventKind.createdManually, at: now)],
    );
    _db.orders.update((list) => List.unmodifiable([order, ...list]));
    return order;
  }

  /// The first courier serving the customer's city, else the last one (Rapide Souss for the Souss, Colis Atlas elsewhere).
  String _courierFor(Customer? customer) {
    final couriers = _db.couriers.value;
    for (final courier in couriers) {
      if (courier.cities.contains(customer?.city)) return courier.id;
    }
    return couriers.last.id;
  }
}

/// Colour of customers created by hand (the « Payée » hue, as in the prototype).
const _manualCustomerHue = 2;
