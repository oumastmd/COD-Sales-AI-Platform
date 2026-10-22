import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/value_controller.dart';
import '../../data/models/order.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/labels/time_labels.dart';

/// An order is stuck when it left the normal path, or waits too long (`stuck` of `decoOrder`).
bool isStuckOrder(Order order, DateTime now) {
  final minutes = now.difference(order.createdAt).inMinutes;
  return switch (order.status) {
    OrderStatus.unreachable || OrderStatus.postponed || OrderStatus.duplicate => true,
    OrderStatus.toValidate => minutes > 120,
    OrderStatus.shipped => minutes > 4000,
    _ => false,
  };
}

/// Why an order is stuck (`stuckLabel`): « En attente depuis 2 h 40 », « À vérifier »…
String stuckLabel(AppLocalizations l, Order order, DateTime now) => switch (order.status) {
  OrderStatus.toValidate => l.orderStuckWaiting(elapsedShort(l, order.createdAt, now)),
  OrderStatus.shipped => l.orderStuckShipped(elapsedShort(l, order.createdAt, now)),
  OrderStatus.duplicate => l.orderStuckCheck,
  _ => l.orderStuckBlocked,
};

/// A tab of the order list (`tabsDef`): « Bloquées », or one status.
@immutable
class OrderTab {
  const OrderTab.stuck() : status = null;
  const OrderTab.of(OrderStatus this.status);

  /// Null for « Bloquées ».
  final OrderStatus? status;

  /// « Bloquées » first, then the 12 statuses in the prototype's order (`ST_ORDER`).
  static final all = [const OrderTab.stuck(), for (final status in OrderStatus.values) OrderTab.of(status)];

  bool matches(Order order, DateTime now) => status == null ? isStuckOrder(order, now) : order.status == status;

  @override
  bool operator ==(Object other) => other is OrderTab && other.status == status;

  @override
  int get hashCode => status.hashCode;
}

/// The tab shown: « À valider » when the app opens (`ofilter`).
final orderTabProvider = valueProvider(const OrderTab.of(OrderStatus.toValidate));

/// The order whose card shows the highlight ring: the last one moved or created (`hl`).
final highlightedOrderProvider = valueProvider<int?>(null);

/// Orders newest first (`ageMin` ascending, ties in the order of the store): the order of the list and of the board columns.
final ordersByAgeProvider = Provider<List<Order>>((ref) {
  final now = ref.watch(clockProvider);
  final orders = ref.watch(ordersProvider).value ?? const <Order>[];
  final indexed = orders.indexed.toList()
    ..sort((a, b) {
      final byAge = now.difference(a.$2.createdAt).inMinutes.compareTo(now.difference(b.$2.createdAt).inMinutes);
      return byAge != 0 ? byAge : a.$1.compareTo(b.$1);
    });
  return [for (final (_, order) in indexed) order];
});

/// The 7 columns of the board (`GROUPS`): « Livrée · Payée » holds two statuses, « Exceptions » five.
enum BoardColumn {
  newOrders([OrderStatus.newOrder]),
  toValidate([OrderStatus.toValidate]),
  confirmed([OrderStatus.confirmed]),
  preparing([OrderStatus.preparing]),
  shipped([OrderStatus.shipped]),
  done([OrderStatus.delivered, OrderStatus.paid]),
  exceptions([OrderStatus.unreachable, OrderStatus.postponed, OrderStatus.cancelled, OrderStatus.returned, OrderStatus.duplicate]);

  const BoardColumn(this.statuses);

  final List<OrderStatus> statuses;

  /// The cards name their own status when the column holds several.
  bool get mixed => statuses.length > 1;

  /// Dropping an order here asks which status it takes; elsewhere it takes the first one of the column.
  bool get asksStatus => this == exceptions;
}
