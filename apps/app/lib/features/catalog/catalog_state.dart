import '../../core/value_controller.dart';
import '../../data/models/product.dart';

/// Filters of the catalog (`CF`): everything, what needs attention, then the types of jewel.
enum CatalogFilter {
  all,
  outOfStock,
  missingPhoto,
  rings,
  necklaces,
  bracelets,
  earrings,
  sets;

  bool matches(Product product) => switch (this) {
    all => true,
    outOfStock => product.outOfStockCount > 0,
    missingPhoto => product.missingPhotoCount > 0,
    rings => product.category == ProductCategory.ring,
    necklaces => product.category == ProductCategory.necklace,
    bracelets => product.category == ProductCategory.bracelet || product.category == ProductCategory.bangle,
    earrings => product.category == ProductCategory.earrings,
    sets => product.category == ProductCategory.jewelrySet,
  };
}

final catalogFilterProvider = valueProvider(CatalogFilter.all);
