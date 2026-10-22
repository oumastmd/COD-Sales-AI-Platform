class Courier {
  const Courier({
    required this.id,
    required this.name,
    required this.contact,
    required this.phone,
    required this.cities,
    this.active = true,
  });

  final String id;
  final String name;
  final String contact;
  final String phone;
  final List<String> cities;
  final bool active;

  Courier copyWith({bool? active}) =>
      Courier(id: id, name: name, contact: contact, phone: phone, cities: cities, active: active ?? this.active);
}
