import 'product.dart';

enum OfferKind { freeShipping, secondHalfPrice, specialPrice }

/// A time-limited offer the AI can propose (« 2 pièces = livraison gratuite »…).
class Offer {
  const Offer({required this.id, required this.name, required this.from, required this.to, required this.active, required this.kind});

  final String id;
  final String name;

  /// First and last day, inclusive.
  final DateTime from;
  final DateTime to;
  final bool active;
  final OfferKind kind;

  bool isPast(DateTime now) => _day(to).isBefore(_day(now));
  bool isScheduled(DateTime now) => _day(from).isAfter(_day(now));

  Offer copyWith({bool? active}) => Offer(id: id, name: name, from: from, to: to, active: active ?? this.active, kind: kind);

  static DateTime _day(DateTime t) => DateTime.utc(t.year, t.month, t.day);
}

/// A bundle of jewels sold together at a lower price (« Parure Lune »…).
class Pack {
  const Pack({
    required this.name,
    required this.composition,
    required this.price,
    required this.separatePrice,
    this.soldThisMonth,
    this.masculineName = false,
    required this.category,
    this.isNew = false,
  });

  final String name;

  /// What is inside, as shown under the name.
  final String composition;
  final int price;

  /// Sum of the prices of the jewels bought separately.
  final int separatePrice;

  /// Null for a pack created today.
  final int? soldThisMonth;

  /// For the agreement of « vendus » / « vendues ».
  final bool masculineName;

  /// Category whose drawing illustrates the pack.
  final ProductCategory category;
  final bool isNew;
}
