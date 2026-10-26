import '../../core/value_controller.dart';
import '../../data/models/product.dart';

/// What needs attention among the products (`CF` of the prototype): everything, the sold-out variants, the missing photos.
enum ProductStatusFilter {
  all,
  outOfStock,
  missingPhoto;

  bool matches(Product product) => switch (this) {
    all => true,
    outOfStock => product.outOfStockCount > 0,
    missingPhoto => product.missingPhotoCount > 0,
  };
}

/// The category chosen in the strip; null = « Tous ».
final productsCategoryProvider = valueProvider<String?>(null);
final productsStatusProvider = valueProvider(ProductStatusFilter.all);
final productsSearchProvider = valueProvider('');

/// The products that pass the three filters: category, status and name (or other name).
List<Product> filterProducts(List<Product> products, {String? categoryId, ProductStatusFilter status = ProductStatusFilter.all, String search = ''}) {
  final words = search.trim().toLowerCase();
  return [
    for (final product in products)
      if ((categoryId == null || product.categoryId == categoryId) &&
          status.matches(product) &&
          (words.isEmpty || product.name.toLowerCase().contains(words) || product.altNames.any((n) => n.toLowerCase().contains(words))))
        product,
  ];
}
