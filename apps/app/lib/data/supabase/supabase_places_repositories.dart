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
  Future<void> addCity(City city) => _scope.client.from('cities').insert({
    'shop_id': _scope.shopId,
    'name': city.name.trim(),
    'alt_names': city.altNames,
    'fee_dh': city.fee,
    'delivery_hours': city.deliveryHours,
    'served': true,
  });

  // The app knows a city by its name (unique, whatever the capitals).
  @override
  Future<void> setServed(String cityName, bool served) => _scope.client.from('cities').update({'served': served}).eq('name', cityName);

  @override
  Future<void> setFee(String cityName, int fee) => _scope.client.from('cities').update({'fee_dh': fee}).eq('name', cityName);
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
  Future<void> setActive(String courierId, bool active) => _scope.client.from('couriers').update({'active': active}).eq('id', courierId);

  @override
  Future<void> addCourier({required String name, required String phone}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    // New couriers start on Agadir, like in the demo; the seller edits the list later.
    await _scope.client.from('couriers').insert({
      'shop_id': _scope.shopId,
      'name': trimmed,
      'contact_name': trimmed,
      'phone': '+212${phone.replaceAll(RegExp(r'\D'), '')}',
      'served_cities': ['Agadir'],
    });
  }
}
