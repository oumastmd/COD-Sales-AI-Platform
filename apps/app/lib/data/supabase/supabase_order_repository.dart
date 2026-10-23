import '../api/api_client.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';
import 'supabase_catalog_repository.dart';
import 'supabase_support.dart';

OrderStatus orderStatusOf(Object? sql) => parseEnum(OrderStatus.values, sql as String, special: {'new': OrderStatus.newOrder});

OrderEvent orderEventFromRow(Row row) => OrderEvent(
  // The database also knows `system` (automatic actions); the app shows them as the AI's.
  actor: switch (row['actor'] as String) {
    'system' => OrderActor.ai,
    final other => parseEnum(OrderActor.values, other),
  },
  kind: parseEnum(OrderEventKind.values, row['kind'] as String),
  at: asTime(row['created_at']),
  courierId: row['courier_id'] as String?,
  amount: asIntOrNull(row['amount_dh']),
  status: row['to_status'] == null ? null : orderStatusOf(row['to_status']),
  note: row['note'] as String?,
);

Order orderFromRow(Row row) {
  final items = [...(row['order_items'] as List).cast<Row>()]..sort((a, b) => (a['position'] as int).compareTo(b['position'] as int));
  final events = [...(row['order_events'] as List).cast<Row>()]
    ..sort((a, b) {
      final byTime = asTime(a['created_at']).compareTo(asTime(b['created_at']));
      return byTime != 0 ? byTime : (a['seq'] as int).compareTo(b['seq'] as int);
    });
  return Order(
    id: row['number'] as int,
    customerId: row['customer_id'] as String,
    items: [
      for (final i in items)
        OrderItem(
          // A pack line has no single jewel.
          productId: (i['product_id'] as String?) ?? '',
          metal: metalOf(i['metal'] ?? 'gold'),
          size: i['size_label'] as String?,
          quantity: i['quantity'] as int,
        ),
    ],
    status: orderStatusOf(row['status']),
    createdAt: asTime(row['created_at']),
    adId: row['ad_id'] as String?,
    courierId: row['courier_id'] as String?,
    note: (row['note'] as String?) ?? '',
    address: row['address'] as String?,
    fee: asInt(row['delivery_fee_dh']),
    total: asInt(row['total_dh']),
    aiCost: asDouble(row['cost_dh']),
    events: [for (final e in events) orderEventFromRow(e)],
  );
}

class SupabaseOrderRepository implements OrderRepository {
  SupabaseOrderRepository(this._scope, this._api);

  final ShopScope _scope;
  final ApiClient _api;

  static const _columns =
      'number, customer_id, status, created_at, ad_id, courier_id, note, address, delivery_fee_dh, total_dh, cost_dh, '
      'order_items(position, product_id, metal, size_label, quantity), order_events(actor, kind, created_at, seq, courier_id, amount_dh, to_status, note)';

  /// The 500 newest orders with their lines and history.
  @override
  Stream<List<Order>> watchOrders() => watchQuery(_scope, ['orders', 'order_items', 'order_events'], () async {
    final rows = await _scope.client
        .from('orders')
        .select(_columns)
        .eq('is_sandbox', false)
        .order('created_at', ascending: false)
        .order('number', ascending: false)
        .limit(500);
    return [for (final row in rows) orderFromRow(row)];
  });

  @override
  Future<void> validate(int orderId) async {
    await _api.post('/orders/${await _uuidOf(orderId)}/validate');
  }

  @override
  Future<void> undoValidation(int orderId) async {
    await _api.post('/orders/${await _uuidOf(orderId)}/undo-validation');
  }

  @override
  Future<void> setStatus(int orderId, OrderStatus status) async {
    await _api.post('/orders/${await _uuidOf(orderId)}/status', body: {'to': _sql(status)});
  }

  @override
  Future<void> assignCourier(int orderId, String courierId) async {
    await _api.post('/orders/${await _uuidOf(orderId)}/courier', body: {'courierId': courierId});
  }

  @override
  Future<Order> createManualOrder(ManualOrder order) async {
    final created = await _api.post(
      '/orders',
      body: {
        'shopId': _scope.shopId,
        'customerName': order.customerName,
        'phone': order.phone,
        'city': order.city,
        'productId': order.productId,
        'metal': order.metal.name,
      },
    );
    final number = (created! as Map<String, dynamic>)['number'] as int;
    final row = await _scope.client.from('orders').select(_columns).eq('number', number).eq('is_sandbox', false).single();
    return orderFromRow(row);
  }

  /// The screens know an order by its number (`#1048`); the API by its uuid.
  Future<String> _uuidOf(int number) async {
    final row = await _scope.client.from('orders').select('id').eq('number', number).eq('is_sandbox', false).maybeSingle();
    if (row == null) throw const ApiException(ApiErrorKind.rejected, status: 404, code: 'order_not_found');
    return row['id'] as String;
  }

  /// `toValidate` → `to_validate`; the database calls a new order `new`.
  static String _sql(OrderStatus status) =>
      status == OrderStatus.newOrder ? 'new' : status.name.replaceAllMapped(RegExp(r'[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
}
