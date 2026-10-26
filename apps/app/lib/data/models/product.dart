/// A category of the shop's products (« Parfums femme », « Petit électroménager »…). One that holds products is deactivated, not deleted.
class Category {
  const Category({required this.id, required this.name, this.description = '', this.active = true, required this.sortOrder});

  final String id;
  final String name;
  final String description;
  final bool active;
  final int sortOrder;

  Category copyWith({String? name, String? description, bool? active, int? sortOrder}) =>
      Category(id: id, name: name ?? this.name, description: description ?? this.description, active: active ?? this.active, sortOrder: sortOrder ?? this.sortOrder);
}

/// One sellable combination of a product: the values of its options (colour, size…), its stock and its photo.
class Variant {
  const Variant({required this.id, this.options = const [], required this.stock, required this.hasPhoto, this.photoPath});

  final String id;

  /// Values of the product's options, in order (`['Doré', '54']`); empty for a product without option.
  final List<String> options;
  final int stock;

  /// Without a real photo, the AI cannot send this variant to a customer.
  final bool hasPhoto;

  /// Where the real photo is stored (bucket `product-media`); null in the demo and when there is none.
  final String? photoPath;

  bool get outOfStock => stock == 0;

  /// The options joined for people (`Doré · 54`); empty for a product without option.
  String get label => options.join(' · ');

  Variant copyWith({int? stock, bool? hasPhoto}) =>
      Variant(id: id, options: options, stock: stock ?? this.stock, hasPhoto: hasPhoto ?? this.hasPhoto, photoPath: photoPath);
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.categoryId,
    this.categoryName = '',
    this.optionNames = const [],
    required this.price,
    this.bestSeller = false,
    required this.description,
    required this.altNames,
    required this.points,
    this.video,
    required this.variants,
  });

  final String id;
  final String name;
  final String categoryId;

  /// Name of its category, for lists (the repository reads it with the product).
  final String categoryName;

  /// Names of the options of its variants (`['Finition', 'Taille']`); empty when it has a single variant.
  final List<String> optionNames;

  /// Price in dirhams.
  final int price;
  final bool bestSeller;
  final String description;

  /// Other names customers use (darija, Arabic, French), matched by the AI.
  final List<String> altNames;

  /// Selling points shown on the product sheet.
  final List<String> points;

  /// Length of the product video; null when there is none yet.
  final Duration? video;
  final List<Variant> variants;

  int get totalStock => variants.fold(0, (sum, v) => sum + v.stock);
  int get outOfStockCount => variants.where((v) => v.outOfStock).length;
  int get missingPhotoCount => variants.where((v) => !v.hasPhoto).length;

  Product copyWith({
    String? name,
    String? categoryId,
    String? categoryName,
    List<String>? optionNames,
    int? price,
    String? description,
    List<String>? altNames,
    List<Variant>? variants,
  }) => Product(
    id: id,
    name: name ?? this.name,
    categoryId: categoryId ?? this.categoryId,
    categoryName: categoryName ?? this.categoryName,
    optionNames: optionNames ?? this.optionNames,
    price: price ?? this.price,
    bestSeller: bestSeller,
    description: description ?? this.description,
    altNames: altNames ?? this.altNames,
    points: points,
    video: video,
    variants: variants ?? this.variants,
  );
}
