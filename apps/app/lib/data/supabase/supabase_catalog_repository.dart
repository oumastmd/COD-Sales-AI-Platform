import '../media/photo_picker.dart';
import '../models/ad.dart';
import '../models/offer.dart';
import '../models/product.dart';
import '../repositories/catalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions, PostgrestException;

import 'supabase_support.dart';

Category categoryFromRow(Row row) => Category(
  id: row['id'] as String,
  name: row['name'] as String,
  description: (row['description'] as String?) ?? '',
  active: row['active'] as bool,
  sortOrder: row['sort_order'] as int,
);

const _productColumns = '*, category:categories(name), variants(id, option1, option2, stock, photo_path, sort_order)';

Product productFromRow(Row row) {
  // In the order the seller made them, like the demo.
  final rows = (row['variants'] as List).cast<Row>().toList()..sort((a, b) => (a['sort_order'] as num).compareTo(b['sort_order'] as num));
  final variants = [
    for (final v in rows)
      Variant(
        id: v['id'] as String,
        options: [v['option1'], v['option2']].whereType<String>().toList(),
        stock: v['stock'] as int,
        hasPhoto: v['photo_path'] != null,
        photoPath: v['photo_path'] as String?,
      ),
  ];
  final seconds = row['video_seconds'] as int?;
  return Product(
    id: row['id'] as String,
    name: row['name'] as String,
    categoryId: row['category_id'] as String,
    categoryName: ((row['category'] as Row?)?['name'] as String?) ?? '',
    optionNames: [row['option1_name'], row['option2_name']].whereType<String>().toList(),
    price: asInt(row['price_dh']),
    bestSeller: row['best_seller'] as bool,
    description: (row['description'] as String?) ?? '',
    altNames: asStrings(row['alt_names']),
    points: asStrings(row['selling_points']),
    video: seconds == null ? null : Duration(seconds: seconds),
    variants: variants,
  );
}

Pack packFromRow(Row row, DateTime now) {
  final items = (row['pack_items'] as List).cast<Row>();
  final separate = items.fold<num>(0, (sum, i) => sum + (i['quantity'] as int) * (i['product'] as Row)['price_dh']);
  return Pack(
    name: row['name'] as String,
    composition: row['composition'] as String,
    price: asInt(row['price_dh']),
    separatePrice: separate.round(),
    soldThisMonth: row['sold_this_month'] as int?,
    masculineName: row['masculine_name'] as bool,
    isNew: isRecent(asTime(row['created_at']), now),
  );
}

Offer offerFromRow(Row row) => Offer(
  id: row['id'] as String,
  name: row['name'] as String,
  from: asDate(row['starts_on']),
  to: asDate(row['ends_on']),
  active: row['active'] as bool,
  kind: parseEnum(OfferKind.values, row['kind'] as String),
);

Ad adFromRow(Row row) => Ad(
  id: row['id'] as String,
  name: row['name'] as String,
  network: parseEnum(AdNetwork.values, row['network'] as String),
  format: parseEnum(AdFormat.values, row['format'] as String),
  date: asDate(row['launched_on']),
  // An ad may point to no product in the database; the app's model always has one.
  productId: (row['product_id'] as String?) ?? '',
  variantLabel: variantLabelOf(row['variant'] as Row?),
);

class SupabaseCatalogRepository implements CatalogRepository {
  SupabaseCatalogRepository(this._scope, this._now, {PhotoPicker? picker}) : _picker = picker ?? ImagePickerPhotoPicker();

  final ShopScope _scope;
  final DateTime Function() _now;
  final PhotoPicker _picker;

  @override
  Stream<List<Category>> watchCategories() => watchQuery(_scope, ['categories'], () async {
    final rows = await _scope.client.from('categories').select().order('sort_order', ascending: true).order('created_at', ascending: true).order('id', ascending: true);
    return [for (final row in rows) categoryFromRow(row)];
  });

  @override
  Stream<List<Product>> watchProducts() => watchQuery(_scope, ['products', 'variants', 'categories'], () async {
    final rows = await _scope.client
        .from('products')
        .select(_productColumns)
        .eq('active', true)
        .order('sort_order', ascending: true)
        .order('created_at', ascending: false)
        .order('id', ascending: true);
    return [for (final row in rows) productFromRow(row)];
  });

  @override
  Stream<List<Pack>> watchPacks() => watchQuery(_scope, ['packs', 'pack_items', 'products'], () async {
    final rows = await _scope.client
        .from('packs')
        .select('*, pack_items(quantity, product:products(price_dh))')
        .eq('active', true)
        .order('sort_order', ascending: true)
        .order('created_at', ascending: false)
        .order('id', ascending: true);
    final now = _now();
    return [for (final row in rows) packFromRow(row, now)];
  });

  @override
  Stream<List<Offer>> watchOffers() => watchQuery(_scope, ['offers'], () async {
    final rows = await _scope.client.from('offers').select().order('created_at', ascending: false).order('id', ascending: true);
    return [for (final row in rows) offerFromRow(row)];
  });

  @override
  Stream<List<Ad>> watchAds() => watchQuery(_scope, ['ads'], () async {
    final rows = await _scope.client.from('ads').select('*, variant:variants(option1, option2)').order('launched_on', ascending: false).order('id', ascending: true);
    return [for (final row in rows) adFromRow(row)];
  });

  @override
  Future<Category> createCategory({required String name, String description = ''}) async {
    final row = await _nameTaken(() => _scope.client.from('categories').insert({'shop_id': _scope.shopId, 'name': name.trim(), 'description': description.trim()}).select().single());
    return categoryFromRow(row);
  }

  @override
  Future<void> saveCategory(Category category) async {
    await _nameTaken(() => _scope.client.from('categories').update({'name': category.name.trim(), 'description': category.description.trim(), 'active': category.active}).eq('id', category.id));
  }

  /// `unique (shop_id, name)` refused the write.
  static Future<T> _nameTaken<T>(Future<T> Function() write) async {
    try {
      return await write();
    } on PostgrestException catch (error) {
      if (error.code == '23505') throw const CategoryNameTakenException();
      rethrow;
    }
  }

  @override
  Future<void> reorderCategories(List<String> ids) async {
    for (final (i, id) in ids.indexed) {
      await _scope.client.from('categories').update({'sort_order': i + 1}).eq('id', id);
    }
  }

  @override
  Future<void> deleteCategory(String id) async {
    final used = await _scope.client.from('products').select('id').eq('category_id', id).limit(1);
    if (used.isNotEmpty) throw const CategoryNotEmptyException();
    await _scope.client.from('categories').delete().eq('id', id);
  }

  @override
  Future<void> saveProduct(Product product) async {
    await _scope.client.from('products').update({
      'name': product.name,
      'category_id': product.categoryId,
      'option1_name': product.optionNames.elementAtOrNull(0),
      'option2_name': product.optionNames.elementAtOrNull(1),
      'price_dh': product.price,
      'description': product.description,
      'alt_names': product.altNames,
    }).eq('id', product.id);
  }

  // A relative change, so it cannot undo what the API just took off the stock when an order was validated.
  @override
  Future<void> adjustStock(String productId, String variantId, int delta) async {
    await _scope.client.rpc('adjust_stock', params: {'p_variant': variantId, 'p_delta': delta});
  }

  @override
  Future<bool> addPhoto(String productId, String variantId) async {
    final photo = await _picker.pick();
    if (photo == null) return false;
    // `<shop>/<jewel>/<variant>.<ext>`: the first folder is the shop, which the storage rules check.
    final path = '${_scope.shopId}/$productId/$variantId.${photo.extension}';
    await _scope.client.storage.from('product-media').uploadBinary(path, photo.bytes, fileOptions: FileOptions(contentType: photo.mimeType, upsert: true));
    await _scope.client.from('variants').update({'photo_path': path}).eq('id', variantId);
    return true;
  }

  @override
  Future<void> addVariant(String productId, List<String> options) async {
    await _scope.client.from('variants').insert({
      'shop_id': _scope.shopId,
      'product_id': productId,
      'option1': options.elementAtOrNull(0),
      'option2': options.elementAtOrNull(1),
    });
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
    final created = await _scope.client
        .from('products')
        .insert({
          'shop_id': _scope.shopId,
          'name': name.trim(),
          'category_id': categoryId,
          'option1_name': optionNames.elementAtOrNull(0),
          'option2_name': optionNames.elementAtOrNull(1),
          'price_dh': price,
          'description': description.trim(),
          'selling_points': points,
        })
        .select('id')
        .single();
    final id = created['id'] as String;
    try {
      final inserted = await _scope.client
          .from('variants')
          .insert([
            for (final options in optionCombinations(optionValues))
              {'shop_id': _scope.shopId, 'product_id': id, 'option1': options.elementAtOrNull(0), 'option2': options.elementAtOrNull(1)},
          ])
          .select('id, option1, option2');
      // The starting stock goes through the same relative change as the steppers.
      for (final v in inserted) {
        final want = stocks[[v['option1'], v['option2']].whereType<String>().join(' · ')] ?? 0;
        if (want > 0) await _scope.client.rpc('adjust_stock', params: {'p_variant': v['id'], 'p_delta': want});
      }
    } on Object {
      // A product without its variants could not be sold: take it back.
      await _scope.client.from('products').delete().eq('id', id);
      rethrow;
    }
    final row = await _scope.client.from('products').select(_productColumns).eq('id', id).single();
    return productFromRow(row);
  }

  @override
  Future<void> setOfferActive(String offerId, bool active) async {
    try {
      await _scope.client.from('offers').update({'active': active}).eq('id', offerId);
    } on PostgrestException catch (error) {
      // `offers_complete_when_active`: what the offer needs is not there yet.
      if (error.code == '23514') throw const OfferIncompleteException();
      rethrow;
    }
  }

  /// An offer is only active when it carries what the server needs to compute with it: the quantity, the discount of the
  /// second piece (half price), the jewel and its price (a special price, which the seller sets afterwards, so it starts off).
  @override
  Future<void> createOffer({required OfferKind kind, required String name, required DateTime from, required DateTime to}) async {
    await _scope.client.from('offers').insert({
        'shop_id': _scope.shopId,
        'name': name,
        'kind': _sql(kind.name),
        'starts_on': _day(from),
        'ends_on': _day(to),
        'active': kind != OfferKind.specialPrice,
        if (kind != OfferKind.specialPrice) 'min_quantity': 2,
        if (kind == OfferKind.secondHalfPrice) 'discount_percent': 50,
      });
  }

  @override
  Future<void> createPack({required String name, required List<String> productIds, required int price}) async {
    final jewels = await _scope.client.from('products').select('id, name').inFilter('id', productIds.toSet().toList());
    final names = {for (final row in jewels) row['id'] as String: row['name'] as String};
    final created = await _scope.client
        .from('packs')
        .insert({
          'shop_id': _scope.shopId,
          'name': name.trim(),
          'composition': [for (final id in productIds) ?names[id]].join(' + '),
          'price_dh': price,
          'masculine_name': false,
        })
        .select('id')
        .single();
    final packId = created['id'] as String;
    final quantities = <String, int>{};
    for (final id in productIds) {
      if (names.containsKey(id)) quantities[id] = (quantities[id] ?? 0) + 1;
    }
    try {
      await _scope.client.from('pack_items').insert([
        for (final entry in quantities.entries) {'shop_id': _scope.shopId, 'pack_id': packId, 'product_id': entry.key, 'quantity': entry.value},
      ]);
    } on Object {
      // A pack without its jewels would sell for nothing: take it back.
      await _scope.client.from('packs').delete().eq('id', packId);
      rethrow;
    }
  }

  static String _day(DateTime t) => t.toIso8601String().substring(0, 10);

  /// `jewelrySet` → `jewelry_set`, `freeShipping` → `free_shipping`.
  static String _sql(String camel) => camel.replaceAllMapped(RegExp(r'[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
}
