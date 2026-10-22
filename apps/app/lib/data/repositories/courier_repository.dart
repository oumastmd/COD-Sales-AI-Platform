import '../models/courier.dart';

abstract interface class CourierRepository {
  Stream<List<Courier>> watchCouriers();
  Future<void> setActive(String courierId, bool active);

  /// [phone] without the +212 prefix.
  Future<void> addCourier({required String name, required String phone});
}
