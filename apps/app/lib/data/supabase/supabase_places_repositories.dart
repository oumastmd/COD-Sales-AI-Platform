import '../../core/formats.dart';
import '../models/city.dart';
import '../models/courier.dart';
import '../repositories/city_repository.dart';
import '../repositories/courier_repository.dart';
import 'supabase_support.dart';

City cityFromRow(Row row, DateTime now) => City(
  name: row['name'] as String,
  altNames: asStrings(row['alt_names']),
  fee: asInt(row['fee_dh']),
  deliveryHours: row['delivery_hours'] as int,
  served: row['served'] as bool,
  isNew: isRecent(asTime(row['created_at']), now),
);

Courier courierFromRow(Row row) => Courier(
  id: row['id'] as String,
  name: row['name'] as String,
  contact: (row['contact_name'] as String?) ?? '',
  phone: formatPhone(row['phone'] as String),
  cities: asStrings(row['served_cities']),
  active: row['active'] as bool,
);

class SupabaseCityRepository implements CityRepository {
  SupabaseCityRepository(this._scope, this._now);

  final ShopScope _scope;
  final DateTime Function() _now;

  @override
  Stream<List<City>> watchCities() => watchQuery(_scope, ['cities'], () async {
    final rows = await _scope.client.from('cities').select().order('sort_order', ascending: true).order('created_at', ascending: true).order('id', ascending: true);
    final now = _now();
    return [for (final row in rows) cityFromRow(row, now)];
  });

  @override
  Future<void> addCity(City city) => throw UnimplementedError('M5c step 3');

  @override
  Future<void> setServed(String cityName, bool served) => throw UnimplementedError('M5c step 3');

  @override
  Future<void> setFee(String cityName, int fee) => throw UnimplementedError('M5c step 3');
}

class SupabaseCourierRepository implements CourierRepository {
  SupabaseCourierRepository(this._scope);

  final ShopScope _scope;

  @override
  Stream<List<Courier>> watchCouriers() => watchQuery(_scope, ['couriers'], () async {
    final rows = await _scope.client.from('couriers').select().order('sort_order', ascending: true).order('created_at', ascending: true).order('id', ascending: true);
    return [for (final row in rows) courierFromRow(row)];
  });

  @override
  Future<void> setActive(String courierId, bool active) => throw UnimplementedError('M5c step 3');

  @override
  Future<void> addCourier({required String name, required String phone}) => throw UnimplementedError('M5c step 3');
}
