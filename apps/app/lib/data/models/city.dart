class City {
  const City({
    required this.name,
    required this.altNames,
    required this.fee,
    required this.deliveryHours,
    this.served = true,
    this.isNew = false,
  });

  final String name;

  /// Spellings customers use (`casa`, `dar lbida`, `الدار البيضاء`…).
  final List<String> altNames;

  /// Delivery fee in dirhams.
  final int fee;
  final int deliveryHours;
  final bool served;
  final bool isNew;

  City copyWith({int? fee, bool? served, List<String>? altNames}) =>
      City(name: name, altNames: altNames ?? this.altNames, fee: fee ?? this.fee, deliveryHours: deliveryHours, served: served ?? this.served, isNew: isNew);
}
