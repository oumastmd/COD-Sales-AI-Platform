import '../models/ad.dart';
import '../models/offer.dart';
import '../models/product.dart';

/// Jewels and their variants, packs, offers and the ads that point to them.
abstract interface class CatalogRepository {
  Stream<List<Product>> watchProducts();
  Stream<List<Pack>> watchPacks();
  Stream<List<Offer>> watchOffers();
  Stream<List<Ad>> watchAds();

  /// Saves the editable fields of [product] (name, price, description, category, other names).
  Future<void> saveProduct(Product product);

  /// Adds [delta] to the stock of a variant, never below 0.
  Future<void> adjustStock(String productId, String variantId, int delta);
  Future<void> addPhoto(String productId, String variantId);

  /// Adds a variant in [metal] with no stock and no photo.
  Future<void> addVariant(String productId, Metal metal);

  /// Creates an empty jewel (one variant, no photo) at the top of the catalog.
  Future<Product> createProduct({required String name, required List<String> points});
  Future<void> setOfferActive(String offerId, bool active);
  Future<void> createOffer({required OfferKind kind, required String name, required DateTime from, required DateTime to});

  /// Creates a pack of [productIds] sold at [price].
  Future<void> createPack({required String name, required List<String> productIds, required int price});
}
