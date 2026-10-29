import '../../core/formats.dart';
import '../models/activity.dart';
import '../models/city.dart';
import '../models/courier.dart';
import '../models/customer.dart';
import '../models/knowledge.dart';
import '../models/settings.dart';
import '../models/stats.dart';
import '../repositories/activity_repository.dart';
import '../repositories/city_repository.dart';
import '../repositories/courier_repository.dart';
import '../repositories/customer_repository.dart';
import '../repositories/knowledge_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/stats_repository.dart';
import 'mock_store.dart';

class MockCustomerRepository implements CustomerRepository {
  MockCustomerRepository(this._db);

  final MockStore _db;

  @override
  Stream<List<Customer>> watchCustomers() => _db.customers.watch();
}

class MockCityRepository implements CityRepository {
  MockCityRepository(this._db);

  final MockStore _db;

  @override
  Stream<List<City>> watchCities() => _db.cities.watch();

  @override
  Future<void> addCity(City city) async {
    if (_db.cities.value.any((c) => c.name.toLowerCase() == city.name.trim().toLowerCase())) throw const CityNameTakenException();
    final added = City(name: city.name.trim(), altNames: city.altNames, fee: city.fee, deliveryHours: city.deliveryHours, isNew: true);
    _db.cities.update((list) => List.unmodifiable([...list, added]));
  }

  @override
  Future<void> setServed(String cityName, bool served) async =>
      _db.updateList(_db.cities, (c) => c.name == cityName, (c) => c.copyWith(served: served));

  @override
  Future<void> setFee(String cityName, int fee) async => _db.updateList(_db.cities, (c) => c.name == cityName, (c) => c.copyWith(fee: fee));

  @override
  Future<void> addAltName(String cityName, String altName) async =>
      _db.updateList(_db.cities, (c) => c.name == cityName, (c) => c.copyWith(altNames: [...c.altNames, altName]));
}

class MockCourierRepository implements CourierRepository {
  MockCourierRepository(this._db);

  final MockStore _db;

  @override
  Stream<List<Courier>> watchCouriers() => _db.couriers.watch();

  @override
  Future<void> setActive(String courierId, bool active) async =>
      _db.updateList(_db.couriers, (c) => c.id == courierId, (c) => c.copyWith(active: active));

  @override
  Future<void> addCourier({required String name, required String phone, required List<String> cities}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final courier = Courier(id: _db.nextId('cr'), name: trimmed, contact: trimmed, phone: formatPhone(moroccanMobile(phone) ?? ''), cities: cities);
    _db.couriers.update((list) => List.unmodifiable([...list, courier]));
  }
}

class MockKnowledgeRepository implements KnowledgeRepository {
  MockKnowledgeRepository(this._db);

  final MockStore _db;

  @override
  Stream<List<LearnedAnswer>> watchLearned() => _db.learned.watch();

  @override
  Future<void> updateAnswer(String learnedId, String answer) async =>
      _db.updateList(_db.learned, (l) => l.id == learnedId, (l) => l.copyWith(answer: answer));

  @override
  Future<LearnedAnswer?> deleteAnswer(String learnedId) async {
    final matches = _db.learned.value.where((l) => l.id == learnedId);
    if (matches.isEmpty) return null;
    _db.learned.update((list) => List.unmodifiable(list.where((l) => l.id != learnedId)));
    return matches.first;
  }

  @override
  Future<void> restoreAnswer(LearnedAnswer answer) async => _db.learned.update((list) => List.unmodifiable([answer, ...list]));

  @override
  Stream<ShopRules> watchRules() => _db.rules.watch();

  @override
  Future<void> saveRules(ShopRules rules) async => _db.rules.value = rules;

  @override
  Future<void> updateRules(ShopRules Function(ShopRules rules) change) async => _db.rules.value = change(_db.rules.value);
}

class MockSettingsRepository implements SettingsRepository {
  MockSettingsRepository(this._db);

  final MockStore _db;

  @override
  Stream<AiSettings> watchSettings() => _db.settings.watch();

  @override
  Future<void> saveSettings(AiSettings settings) async {
    _db.settings.value = settings;
    // The cost screens read the budget from the figures of the shop.
    _db.shopStats.value = _db.shopStats.value.withBudget(settings.monthlyBudget, settings.budgetAlertPercent);
  }

  @override
  Future<void> updateSettings(AiSettings Function(AiSettings settings) change) => saveSettings(change(_db.settings.value));
}

class MockStatsRepository implements StatsRepository {
  MockStatsRepository(this._db);

  final MockStore _db;

  @override
  Stream<CostLedger> watchCosts() => _db.costs.watch();

  @override
  Stream<ShopStats> watchShopStats() => _db.shopStats.watch();
}

class MockActivityRepository implements ActivityRepository {
  MockActivityRepository(this._db);

  final MockStore _db;

  @override
  Stream<List<Activity>> watchActivity() => _db.activity.watch();
}
