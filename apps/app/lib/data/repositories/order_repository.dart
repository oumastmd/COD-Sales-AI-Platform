import '../models/order.dart';

class ManualOrder {
  const ManualOrder({required this.customerName, required this.phone, required this.city, required this.variantId});

  final String customerName;

  /// Already normalized (`+212 661 23 45 67`).
  final String phone;
  final String city;
  /// The variant sold (a product without option has a single one).
  final String variantId;
}

abstract interface class OrderRepository {
  /// All orders, newest first.
  Stream<List<Order>> watchOrders();

  /// Validates an order: « Confirmée », the WhatsApp confirmation goes to the customer.
  Future<void> validate(int orderId);

  /// Cancels the last [validate] (5-second undo): the order waits again, the confirmation is withdrawn.
  Future<void> undoValidation(int orderId);

  /// Moves an order to [status]; assigns a courier first when it leaves for preparation or shipping.
  Future<void> setStatus(int orderId, OrderStatus status);
  Future<void> assignCourier(int orderId, String courierId);

  /// Order taken by phone or in the shop: created « Confirmée ».
  Future<Order> createManualOrder(ManualOrder order);
}
