// Ported from ORDERS0 and mkOrder() in prototype/canvas/Main.dc.html.
import '../../../core/clock.dart';
import '../../models/city.dart';
import '../../models/customer.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import 'finish.dart';
import 'seed_time.dart';

/// The 30 orders on the 12 statuses, newest first, with their history.
List<Order> seedOrders({required List<Customer> customers, required List<City> cities, required List<Product> products}) {
  final customerById = {for (final c in customers) c.id: c};
  final cityByName = {for (final c in cities) c.name: c};
  final productById = {for (final p in products) p.id: p};
  return [for (final row in _rows) _build(row, customerById, cityByName, productById)];
}

const _exceptions = [OrderStatus.unreachable, OrderStatus.postponed, OrderStatus.returned];

Order _build(_OrderRow r, Map<String, Customer> customers, Map<String, City> cities, Map<String, Product> products) {
  final items = [
    for (final (productId, finish, size, quantity) in r.items) OrderItem(productId: productId, variantLabel: variantLabelOf(finish, size), quantity: quantity),
  ];
  final quantity = items.fold(0, (sum, item) => sum + item.quantity);
  final fee = quantity >= 2 ? 0 : (cities[customers[r.customerId]!.city]?.fee ?? 25);
  final subtotal = items.fold(0, (sum, item) => sum + products[item.productId]!.price * item.quantity);
  final t0 = ago(r.ageMinutes);
  final latest = referenceNow.subtract(const Duration(minutes: 1));
  DateTime after(int minutes) {
    final t = t0.add(Duration(minutes: minutes));
    return t.isBefore(latest) ? t : latest;
  }

  final reached = r.status.pathIndex;
  final off = _exceptions.contains(r.status);
  final events = [
    OrderEvent(actor: OrderActor.ai, kind: OrderEventKind.created, at: t0),
    if (reached >= 1 || off) OrderEvent(actor: OrderActor.seller, kind: OrderEventKind.validated, at: after(6)),
    if (reached >= 2 || off)
      OrderEvent(actor: OrderActor.seller, kind: OrderEventKind.courierAssignedPreparing, at: after(840), courierId: r.courier),
    if (reached >= 3 || off) OrderEvent(actor: OrderActor.courier, kind: OrderEventKind.pickedUp, at: after(1080), courierId: r.courier),
    if (reached >= 4) OrderEvent(actor: OrderActor.courier, kind: OrderEventKind.delivered, at: after(2640)),
    if (reached >= 5) OrderEvent(actor: OrderActor.courier, kind: OrderEventKind.paymentCollected, at: after(4080), amount: subtotal + fee),
    if (off) OrderEvent(actor: OrderActor.courier, kind: OrderEventKind.note, at: after(2700), note: r.note),
    if (r.status == OrderStatus.cancelled) OrderEvent(actor: OrderActor.seller, kind: OrderEventKind.note, at: after(90), note: r.note),
    if (r.status == OrderStatus.duplicate) OrderEvent(actor: OrderActor.ai, kind: OrderEventKind.duplicateCheck, at: t0, note: r.note),
  ];
  return Order(
    id: r.id,
    customerId: r.customerId,
    items: items,
    status: r.status,
    createdAt: t0,
    adId: r.ad,
    courierId: r.courier,
    note: r.note ?? '',
    fee: fee,
    total: subtotal + fee,
    // Conversations from an ad are free on WhatsApp: only the AI is paid.
    aiCost: r.ad != null ? 0.28 + (r.id % 5) * 0.05 : 1.35 + (r.id % 6) * 0.11,
    events: events,
  );
}

class _OrderRow {
  const _OrderRow(this.id, this.customerId, this.items, this.status, this.ageMinutes, {this.ad, this.courier, this.note});

  final int id;
  final String customerId;
  final List<(String, Finish, String?, int)> items;
  final OrderStatus status;
  final int ageMinutes;
  final String? ad;
  final String? courier;
  final String? note;
}

const _rows = [
  _OrderRow(1048, 'k13', [('p4', Finish.gold, null, 1)], OrderStatus.newOrder, 6, ad: null, courier: null),
  _OrderRow(
    1047,
    'k13',
    [('p4', Finish.gold, null, 1)],
    OrderStatus.duplicate,
    9,
    ad: null,
    courier: null,
    note: 'Même numéro et même bijou que #1048',
  ),
  _OrderRow(1046, 'k14', [('p6', Finish.gold, null, 1)], OrderStatus.newOrder, 18, ad: null, courier: null),
  _OrderRow(1045, 'k2', [('p5', Finish.gold, null, 1)], OrderStatus.toValidate, 23, ad: 'ad1', courier: null),
  _OrderRow(1044, 'k9', [('p2', Finish.gold, '45 cm', 1)], OrderStatus.toValidate, 41, ad: 'ad3', courier: null),
  _OrderRow(1043, 'k12', [('p1', Finish.rose, '54', 1), ('p3', Finish.gold, null, 1)], OrderStatus.toValidate, 160, ad: 'ad2', courier: null),
  _OrderRow(1042, 'k15', [('p7', Finish.silver, '56', 1)], OrderStatus.confirmed, 180, ad: 'ad2', courier: null),
  _OrderRow(1041, 'k16', [('p2', Finish.silver, '40 cm', 1)], OrderStatus.confirmed, 240, ad: 'ad3', courier: null),
  _OrderRow(1040, 'k17', [('p8', Finish.gold, null, 1)], OrderStatus.confirmed, 300, ad: null, courier: null),
  _OrderRow(1039, 'k18', [('p1', Finish.gold, '52', 1)], OrderStatus.confirmed, 1590, ad: 'ad2', courier: null),
  _OrderRow(1038, 'k19', [('p3', Finish.silver, null, 1)], OrderStatus.preparing, 1740, ad: null, courier: 'cr2'),
  _OrderRow(1037, 'k20', [('p5', Finish.silver, null, 1)], OrderStatus.preparing, 1900, ad: 'ad1', courier: 'cr1'),
  _OrderRow(1036, 'k21', [('p4', Finish.gold, null, 1)], OrderStatus.preparing, 2050, ad: null, courier: 'cr2'),
  _OrderRow(1035, 'k22', [('p6', Finish.rose, null, 1)], OrderStatus.shipped, 2900, ad: null, courier: 'cr1'),
  _OrderRow(1034, 'k23', [('p2', Finish.gold, '50 cm', 1)], OrderStatus.shipped, 3000, ad: 'ad3', courier: 'cr2'),
  _OrderRow(
    1033,
    'k25',
    [('p1', Finish.gold, '56', 1)],
    OrderStatus.unreachable,
    3100,
    ad: 'ad2',
    courier: 'cr1',
    note: '2 appels du livreur sans réponse',
  ),
  _OrderRow(
    1032,
    'k14',
    [('p7', Finish.silver, '54', 1)],
    OrderStatus.unreachable,
    4300,
    ad: null,
    courier: 'cr2',
    note: '3 appels du livreur sans réponse',
  ),
  _OrderRow(1031, 'k24', [('p1', Finish.silver, '56', 1)], OrderStatus.shipped, 5800, ad: 'ad2', courier: 'cr2'),
  _OrderRow(
    1030,
    'k16',
    [('p1', Finish.rose, '52', 1)],
    OrderStatus.cancelled,
    5850,
    ad: null,
    courier: null,
    note: 'Annulée par la cliente avant expédition',
  ),
  _OrderRow(
    1029,
    'k17',
    [('p5', Finish.gold, null, 1)],
    OrderStatus.postponed,
    5900,
    ad: 'ad1',
    courier: 'cr2',
    note: 'Cliente absente jusqu’au 24/10',
  ),
  _OrderRow(1028, 'k11', [('p4', Finish.silver, null, 1)], OrderStatus.delivered, 5950, ad: null, courier: 'cr2'),
  _OrderRow(1027, 'k6', [('p3', Finish.gold, null, 1)], OrderStatus.delivered, 7300, ad: null, courier: 'cr2'),
  _OrderRow(1026, 'k7', [('p7', Finish.gold, '52', 1)], OrderStatus.delivered, 7400, ad: 'ad2', courier: 'cr1'),
  _OrderRow(1025, 'k5', [('p1', Finish.gold, '54', 1)], OrderStatus.paid, 8700, ad: 'ad2', courier: 'cr2'),
  _OrderRow(
    1024,
    'k19',
    [('p8', Finish.gold, null, 1)],
    OrderStatus.returned,
    8800,
    ad: null,
    courier: 'cr2',
    note: 'Refusée à la livraison',
  ),
  _OrderRow(1023, 'k9', [('p3', Finish.rose, null, 1)], OrderStatus.paid, 10100, ad: null, courier: 'cr2'),
  _OrderRow(1022, 'k25', [('p5', Finish.gold, null, 1)], OrderStatus.paid, 10200, ad: 'ad1', courier: 'cr1'),
  _OrderRow(1021, 'k24', [('p4', Finish.gold, null, 1), ('p1', Finish.gold, '56', 1)], OrderStatus.paid, 11600, ad: null, courier: 'cr2'),
  _OrderRow(1020, 'k2', [('p6', Finish.gold, null, 1)], OrderStatus.paid, 13000, ad: null, courier: 'cr1'),
  _OrderRow(1019, 'k21', [('p2', Finish.gold, '45 cm', 1)], OrderStatus.paid, 14400, ad: 'ad3', courier: 'cr2'),
];
