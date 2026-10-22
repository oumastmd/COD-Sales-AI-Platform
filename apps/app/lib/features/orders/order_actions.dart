import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/courier.dart';
import '../../data/models/order.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_toast.dart';
import '../../ui/labels/enum_labels.dart';
import 'order_status_sheet.dart';
import 'orders_state.dart';

/// Moves an order to [status] (`setStatus`): the history gets a line, its card is highlighted, a toast says where it went.
/// Nothing happens when the order already has that status.
Future<void> changeOrderStatus(BuildContext context, WidgetRef ref, int orderId, OrderStatus status) async {
  final l = AppLocalizations.of(context);
  final order = (ref.read(ordersProvider).value ?? const <Order>[]).where((o) => o.id == orderId).firstOrNull;
  if (order == null || order.status == status) return;
  await ref.read(orderRepositoryProvider).setStatus(orderId, status);
  ref.read(highlightedOrderProvider.notifier).set(orderId);
  ref.read(codToastProvider.notifier).show(CodToastData(l.toastOrderStatus(orderId, status.label(l))));
}

/// « Changer le statut »: the sheet listing the 12 statuses, then the change.
Future<void> askOrderStatus(BuildContext context, WidgetRef ref, Order order) async {
  final l = AppLocalizations.of(context);
  final status = await showCodSheet<OrderStatus>(
    context,
    title: l.orderStatusSheetTitle,
    builder: (_) => OrderStatusSheet(current: order.status),
  );
  if (status == null || !context.mounted) return;
  await changeOrderStatus(context, ref, order.id, status);
}

/// A card dropped on a board column: « Exceptions » asks the status, the other columns set theirs.
/// An order dropped on the column it is already in stays as it is.
Future<void> dropOnColumn(BuildContext context, WidgetRef ref, BoardColumn column, int orderId) async {
  final order = (ref.read(ordersProvider).value ?? const <Order>[]).where((o) => o.id == orderId).firstOrNull;
  if (order == null) return;
  if (column.asksStatus) return askOrderStatus(context, ref, order);
  if (column.statuses.contains(order.status)) return;
  return changeOrderStatus(context, ref, orderId, column.statuses.first);
}

/// Picks the courier of an order (`assignCourier`): the history gets a line and a toast says who. Nothing happens
/// when the order already has that courier.
Future<void> assignCourierTo(BuildContext context, WidgetRef ref, Order order, Courier courier) async {
  if (order.courierId == courier.id) return;
  final l = AppLocalizations.of(context);
  await ref.read(orderRepositoryProvider).assignCourier(order.id, courier.id);
  ref.read(codToastProvider.notifier).show(CodToastData(l.toastCourierAssigned(courier.name)));
}
