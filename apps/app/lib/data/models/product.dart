/// Finish of a jewel. The labels (Doré, Argenté, Or rose) live in the ARB files.
enum Metal { gold, silver, rose }

/// Catalog category (`bague`, `collier`, `bracelet`, `boucles`, `parure`, `jonc` in the prototype).
enum ProductCategory { ring, necklace, bracelet, earrings, jewelrySet, bangle }

/// One sellable combination of a product: a finish and, for rings and necklaces, a size.
class Variant {
  const Variant({required this.id, required this.metal, this.size, required this.stock, required this.hasPhoto, this.photoPath});

  final String id;
  final Metal metal;

  /// `52`…`58` for rings, `40 cm`… for necklaces, null for one-size jewels.
  final String? size;
  final int stock;

  /// Without a real photo, the AI cannot send this variant to a customer.
  final bool hasPhoto;

  /// Where the real photo is stored (bucket `product-media`); null in the demo and when there is none.
  final String? photoPath;

  bool get outOfStock => stock == 0;

  Variant copyWith({int? stock, bool? hasPhoto}) =>
      Variant(id: id, metal: metal, size: size, stock: stock ?? this.stock, hasPhoto: hasPhoto ?? this.hasPhoto, photoPath: photoPath);
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    this.bestSeller = false,
    required this.description,
    required this.altNames,
    required this.points,
    this.video,
    required this.metals,
    required this.variants,
  });

  final String id;
  final String name;
  final ProductCategory category;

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
  final List<Metal> metals;
  final List<Variant> variants;

  int get totalStock => variants.fold(0, (sum, v) => sum + v.stock);
  int get outOfStockCount => variants.where((v) => v.outOfStock).length;
  int get missingPhotoCount => variants.where((v) => !v.hasPhoto).length;

  Product copyWith({
    String? name,
    ProductCategory? category,
    int? price,
    String? description,
    List<String>? altNames,
    List<Metal>? metals,
    List<Variant>? variants,
  }) => Product(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    price: price ?? this.price,
    bestSeller: bestSeller,
    description: description ?? this.description,
    altNames: altNames ?? this.altNames,
    points: points,
    video: video,
    metals: metals ?? this.metals,
    variants: variants ?? this.variants,
  );
}
