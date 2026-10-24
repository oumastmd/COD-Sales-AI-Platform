import '../models/courier.dart';

abstract interface class CourierRepository {
  Stream<List<Courier>> watchCouriers();
  Future<void> setActive(String courierId, bool active);

  /// [phone] without the +212 prefix.
  /// [cities] are the cities the courier delivers to (names of the shop's cities).
  Future<void> addCourier({required String name, required String phone, required List<String> cities});
}
