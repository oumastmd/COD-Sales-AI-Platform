class Customer {
  const Customer({required this.id, required this.name, required this.city, required this.phone, required this.avatarHue});

  final String id;
  final String name;
  final String city;
  final String phone;

  /// Index of the avatar colour (0 to 6), stable for a customer.
  final int avatarHue;

  List<String> get _parts => name.trim().split(RegExp(r'\s+'));
  String get firstName => _parts.first;

  /// `Khadija E.`
  String get shortName => _parts.length > 1 ? '${_parts.first} ${_parts.last[0]}.' : _parts.first;

  /// `KE`
  String get initials => (_parts.first[0] + (_parts.length > 1 ? _parts.last[0] : '')).toUpperCase();
}
