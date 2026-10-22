import '../models/ad.dart';
import '../models/offer.dart';
import '../models/product.dart';
import '../repositories/catalog_repository.dart';
import 'mock_store.dart';

class MockCatalogRepository implements CatalogRepository {
  MockCatalogRepository(this._db);

  final MockStore _db;

  @override
  Stream<List<Product>> watchProducts() => _db.products.watch();

  @override
  Stream<List<Pack>> watchPacks() => _db.packs.watch();

  @override
  Stream<List<Offer>> watchOffers() => _db.offers.watch();

  @override
  Stream<List<Ad>> watchAds() => _db.ads.watch();

  @override
  Future<void> saveProduct(Product product) async => _update(
    product.id,
    (p) => p.copyWith(
      name: product.name,
      category: product.category,
      price: product.price,
      description: product.description,
      altNames: product.altNames,
    ),
  );

  @override
  Future<void> adjustStock(String productId, String variantId, int delta) async =>
      _updateVariant(productId, variantId, (v) => v.copyWith(stock: v.stock + delta < 0 ? 0 : v.stock + delta));

  @override
  Future<void> addPhoto(String productId, String variantId) async =>
      _updateVariant(productId, variantId, (v) => v.copyWith(hasPhoto: true));

  @override
  Future<void> addVariant(String productId, Metal metal) async {
    final suffix = _db.nextId('v');
    _update(productId, (p) {
      final size = switch (p.category) {
        ProductCategory.ring => '54',
        ProductCategory.necklace => '45 cm',
        _ => null,
      };
      return p.copyWith(
        metals: p.metals.contains(metal) ? p.metals : [...p.metals, metal],
        variants: [
          ...p.variants,
          Variant(id: '$productId-${metal.name}-$suffix', metal: metal, size: size, stock: 0, hasPhoto: false),
        ],
      );
    });
  }

  @override
  Future<Product> createProduct({required String name, required List<String> points}) async {
    final id = _db.nextId('p');
    final product = Product(
      id: id,
      name: name,
      category: ProductCategory.ring,
      price: 99,
      description: '',
      altNames: const [],
      points: points,
      metals: const [Metal.gold],
      variants: [Variant(id: '$id-gold-u', metal: Metal.gold, stock: 0, hasPhoto: false)],
    );
    _db.products.update((list) => List.unmodifiable([product, ...list]));
    return product;
  }

  @override
  Future<void> setOfferActive(String offerId, bool active) async =>
      _db.updateList(_db.offers, (o) => o.id == offerId, (o) => o.copyWith(active: active));

  @override
  Future<void> createOffer({required OfferKind kind, required String name, required DateTime from, required DateTime to}) async {
    final offer = Offer(id: _db.nextId('o'), name: name, from: from, to: to, active: true, kind: kind);
    _db.offers.update((list) => List.unmodifiable([offer, ...list]));
  }

  @override
  Future<void> createPack({required String name, required List<String> productIds, required int price}) async {
    final byId = {for (final p in _db.products.value) p.id: p};
    final items = [for (final id in productIds) ?byId[id]];
    final pack = Pack(
      name: name.trim(),
      composition: items.map((p) => p.name).join(' + '),
      price: price,
      separatePrice: items.fold(0, (sum, p) => sum + p.price),
      category: ProductCategory.jewelrySet,
      isNew: true,
    );
    _db.packs.update((list) => List.unmodifiable([pack, ...list]));
  }

  void _update(String productId, Product Function(Product product) change) =>
      _db.updateList(_db.products, (p) => p.id == productId, change);

  void _updateVariant(String productId, String variantId, Variant Function(Variant variant) change) =>
      _update(productId, (p) => p.copyWith(variants: [for (final v in p.variants) v.id == variantId ? change(v) : v]));
}
