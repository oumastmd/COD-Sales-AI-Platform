// Ported from CITIES0 and COURIERS0 in prototype/canvas/Main.dc.html.
import '../../models/city.dart';
import '../../models/courier.dart';

/// The 6 served cities (Tiznit is asked for by a customer, not in the table).
List<City> seedCities() => const [
  City(name: 'Agadir', altNames: ['agadir', 'gadir', 'أكادير'], fee: 19, deliveryHours: 24),
  City(name: 'Casablanca', altNames: ['casa', 'dar lbida', 'الدار البيضاء'], fee: 35, deliveryHours: 48),
  City(name: 'Marrakech', altNames: ['mraksh', 'marrakch', 'مراكش'], fee: 30, deliveryHours: 48),
  City(name: 'Rabat', altNames: ['rbat', 'الرباط'], fee: 35, deliveryHours: 48),
  City(name: 'Tanger', altNames: ['tanja', 'tangier', 'طنجة'], fee: 40, deliveryHours: 72),
  City(name: 'Fès', altNames: ['fes', 'fas', 'فاس'], fee: 35, deliveryHours: 72),
];

List<Courier> seedCouriers() => const [
  Courier(id: 'cr1', name: 'Rapide Souss', contact: 'Youssef Amrani', phone: '+212 661 24 88 10', cities: ['Agadir', 'Inezgane', 'Tiznit']),
  Courier(
    id: 'cr2',
    name: 'Colis Atlas',
    contact: 'Hamid Bennani',
    phone: '+212 670 55 31 92',
    cities: ['Casablanca', 'Rabat', 'Marrakech', 'Tanger', 'Fès'],
  ),
];
