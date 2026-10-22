import '../../core/value_controller.dart';
import '../../data/models/order.dart';

/// The file the seller exports (`exportFmt`).
enum ExportFormat {
  csv('csv'),
  excel('xlsx');

  const ExportFormat(this.extension);

  final String extension;
}

final exportFormatProvider = valueProvider<ExportFormat>(ExportFormat.csv);

/// The orders confirmed and ready to leave (`conf`), in the order of the list.
List<Order> confirmedOrders(List<Order> orders) => [for (final o in orders) if (o.status == OrderStatus.confirmed) o];

/// The parcels a courier carries now: orders being prepared or on their way (`load`).
int parcelsInProgress(List<Order> orders, String courierId) =>
    orders.where((o) => o.courierId == courierId && (o.status == OrderStatus.preparing || o.status == OrderStatus.shipped)).length;
