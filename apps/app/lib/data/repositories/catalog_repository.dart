import '../models/ad.dart';
import '../models/offer.dart';
import '../models/product.dart';

/// A category cannot be deleted while products belong to it: move them, or deactivate the category.
class CategoryNotEmptyException implements Exception {
  const CategoryNotEmptyException();
}

/// An offer cannot be switched on before it holds what the server needs to compute with it (a special price needs its jewel and
/// its price).
class OfferIncompleteException implements Exception {
  const OfferIncompleteException();
}

/// Two categories of a shop cannot have the same name.
class CategoryNameTakenException implements Exception {
  const CategoryNameTakenException();
}

/// Limits of the database columns, kept by the forms.
const categoryNameMax = 60;
const productNameMax = 120;
const optionNameMax = 30;
const optionValueMax = 40;

/// Products and their variants, categories, packs, offers and the ads that point to them.
abstract interface class CatalogRepository {
  /// All categories (active or not), in the seller's order.
  Stream<List<Category>> watchCategories();
  Stream<List<Product>> watchProducts();
  Stream<List<Pack>> watchPacks();
  Stream<List<Offer>> watchOffers();
  Stream<List<Ad>> watchAds();

  Future<Category> createCategory({required String name, String description = ''});

  /// Saves the name, description and switch of [category].
  Future<void> saveCategory(Category category);

  /// Puts the categories in the order of [ids].
  Future<void> reorderCategories(List<String> ids);

  /// Deletes an empty category; throws [CategoryNotEmptyException] when products still use it.
  Future<void> deleteCategory(String id);

  /// Saves the editable fields of [product] (name, price, description, category, other names, names of its options).
  Future<void> saveProduct(Product product);

  /// Adds [delta] to the stock of a variant, never below 0.
  Future<void> adjustStock(String productId, String variantId, int delta);
  /// Asks for a photo and attaches it to a variant. False when the seller cancelled: nothing was added.
  Future<bool> addPhoto(String productId, String variantId);

  /// Adds a variant with these option values (one per option of the product), no stock and no photo.
  Future<void> addVariant(String productId, List<String> options);

  /// Creates a product in [categoryId] with one variant per combination of [optionValues] (none: a single variant).
  /// [optionNames] and [optionValues] have the same length, at most 2. Stock starts at 0 unless [stocks] gives it for a
  /// combination (keyed by the label, `Noir · M`).
  Future<Product> createProduct({
    required String name,
    required String categoryId,
    required int price,
    String description = '',
    List<String> points = const [],
    List<String> optionNames = const [],
    List<List<String>> optionValues = const [],
    Map<String, int> stocks = const {},
  });
  Future<void> setOfferActive(String offerId, bool active);
  Future<void> createOffer({required OfferKind kind, required String name, required DateTime from, required DateTime to});

  /// Creates a pack of [productIds] sold at [price].
  Future<void> createPack({required String name, required List<String> productIds, required int price});
}

/// Every combination of the values of the options: `[[Noir, Blanc], [M, L]]` → Noir·M, Noir·L, Blanc·M, Blanc·L.
List<List<String>> optionCombinations(List<List<String>> optionValues) {
  var combos = <List<String>>[<String>[]];
  for (final values in optionValues) {
    combos = [
      for (final combo in combos)
        for (final value in values) [...combo, value],
    ];
  }
  return combos;
}
