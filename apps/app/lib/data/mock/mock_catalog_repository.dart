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
  Stream<List<Category>> watchCategories() => _db.categories.watch();

  @override
  Future<Category> createCategory({required String name, String description = ''}) async {
    final list = _db.categories.value;
    if (list.any((c) => c.name == name.trim())) throw const CategoryNameTakenException();
    final category = Category(id: _db.nextId('cat'), name: name.trim(), description: description.trim(), sortOrder: list.fold(0, (max, c) => c.sortOrder > max ? c.sortOrder : max) + 1);
    _db.categories.update((list) => List.unmodifiable([...list, category]));
    return category;
  }

  @override
  Future<void> saveCategory(Category category) async {
    if (_db.categories.value.any((c) => c.id != category.id && c.name == category.name.trim())) throw const CategoryNameTakenException();
    _db.updateList(_db.categories, (c) => c.id == category.id, (c) => c.copyWith(name: category.name.trim(), description: category.description.trim(), active: category.active));
    // The products carry the name of their category for the lists.
    _db.products.update((list) => List.unmodifiable([for (final p in list) p.categoryId == category.id ? p.copyWith(categoryName: category.name.trim()) : p]));
  }

  @override
  Future<void> reorderCategories(List<String> ids) async {
    final byId = {for (final c in _db.categories.value) c.id: c};
    _db.categories.update((_) => List.unmodifiable([for (final (i, id) in ids.indexed) if (byId[id] != null) byId[id]!.copyWith(sortOrder: i + 1)]));
  }

  @override
  Future<void> deleteCategory(String id) async {
    if (_db.products.value.any((p) => p.categoryId == id)) throw const CategoryNotEmptyException();
    _db.categories.update((list) => List.unmodifiable(list.where((c) => c.id != id)));
  }

  @override
  Future<void> saveProduct(Product product) async {
    final name = _db.categories.value.where((c) => c.id == product.categoryId).map((c) => c.name).firstOrNull;
    _update(
      product.id,
      (p) => p.copyWith(
        name: product.name,
        categoryId: product.categoryId,
        categoryName: name ?? p.categoryName,
        optionNames: product.optionNames,
        price: product.price,
        description: product.description,
        altNames: product.altNames,
      ),
    );
  }

  @override
  Future<void> adjustStock(String productId, String variantId, int delta) async =>
      _updateVariant(productId, variantId, (v) => v.copyWith(stock: v.stock + delta < 0 ? 0 : v.stock + delta));

  @override
  Future<bool> addPhoto(String productId, String variantId) async {
    _updateVariant(productId, variantId, (v) => v.copyWith(hasPhoto: true));
    return true;
  }

  @override
  Future<void> addVariant(String productId, List<String> options) async {
    final suffix = _db.nextId('v');
    _update(productId, (p) => p.copyWith(variants: [...p.variants, Variant(id: '$productId-$suffix', options: options, stock: 0, hasPhoto: false)]));
  }

  @override
  Future<Product> createProduct({
    required String name,
    required String categoryId,
    required int price,
    String description = '',
    List<String> points = const [],
    List<String> optionNames = const [],
    List<List<String>> optionValues = const [],
    Map<String, int> stocks = const {},
  }) async {
    final id = _db.nextId('p');
    final category = _db.categories.value.where((c) => c.id == categoryId).firstOrNull;
    final product = Product(
      id: id,
      name: name.trim(),
      categoryId: categoryId,
      categoryName: category?.name ?? '',
      optionNames: optionNames,
      price: price,
      description: description.trim(),
      altNames: const [],
      points: points,
      variants: [
        for (final options in optionCombinations(optionValues))
          Variant(id: '$id-${_db.nextId('v')}', options: options, stock: stocks[options.join(' · ')] ?? 0, hasPhoto: false),
      ],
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
      isNew: true,
    );
    _db.packs.update((list) => List.unmodifiable([pack, ...list]));
  }

  void _update(String productId, Product Function(Product product) change) =>
      _db.updateList(_db.products, (p) => p.id == productId, change);

  void _updateVariant(String productId, String variantId, Variant Function(Variant variant) change) =>
      _update(productId, (p) => p.copyWith(variants: [for (final v in p.variants) v.id == variantId ? change(v) : v]));
}
