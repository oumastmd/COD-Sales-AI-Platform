import '../models/city.dart';

/// Two cities of a shop cannot have the same name, whatever the capitals.
class CityNameTakenException implements Exception {
  const CityNameTakenException();
}

/// « Villes et livraison »: the only source of delivery fees for the AI.
abstract interface class CityRepository {
  Stream<List<City>> watchCities();
  Future<void> addCity(City city);
  Future<void> setServed(String cityName, bool served);
  Future<void> setFee(String cityName, int fee);

  /// Another spelling customers use for the city (`casa` for Casablanca); the AI recognises it from then on.
  Future<void> addAltName(String cityName, String altName);
}
