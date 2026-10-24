import '../media/photo_picker.dart';
import '../models/ad.dart';
import '../models/offer.dart';
import '../models/product.dart';
import '../repositories/catalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;

import 'supabase_support.dart';

Metal metalOf(Object? sql) => parseEnum(Metal.values, sql as String);

Product productFromRow(Row row) {
  final variants = [
    for (final v in (row['variants'] as List).cast<Row>())
      Variant(id: v['id'] as String, metal: metalOf(v['metal']), size: v['size_label'] as String?, stock: v['stock'] as int, hasPhoto: v['photo_path'] != null, photoPath: v['photo_path'] as String?),
  ]..sort((a, b) {
    final byMetal = a.metal.index.compareTo(b.metal.index);
    return byMetal != 0 ? byMetal : (a.size ?? '').compareTo(b.size ?? '');
  });
  final seconds = row['video_seconds'] as int?;
  return Product(
    id: row['id'] as String,
    name: row['name'] as String,
    category: parseEnum(ProductCategory.values, row['category'] as String),
    price: asInt(row['price_dh']),
    bestSeller: row['best_seller'] as bool,
    description: (row['description'] as String?) ?? '',
    altNames: asStrings(row['alt_names']),
    points: asStrings(row['selling_points']),
    video: seconds == null ? null : Duration(seconds: seconds),
    metals: ({for (final v in variants) v.metal}.toList()..sort((a, b) => a.index.compareTo(b.index))),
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
    category: parseEnum(ProductCategory.values, row['category'] as String),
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
  // An ad may point to no jewel in the database; the app's model always has one.
  productId: (row['product_id'] as String?) ?? '',
  metal: row['metal'] == null ? Metal.gold : metalOf(row['metal']),
);

class SupabaseCatalogRepository implements CatalogRepository {
  SupabaseCatalogRepository(this._scope, this._now, {PhotoPicker? picker}) : _picker = picker ?? ImagePickerPhotoPicker();

  final ShopScope _scope;
  final DateTime Function() _now;
  final PhotoPicker _picker;

  @override
  Stream<List<Product>> watchProducts() => watchQuery(_scope, ['products', 'variants'], () async {
    final rows = await _scope.client
        .from('products')
        .select('*, variants(id, metal, size_label, stock, photo_path)')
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
    final rows = await _scope.client.from('ads').select().order('launched_on', ascending: false).order('id', ascending: true);
    return [for (final row in rows) adFromRow(row)];
  });

  @override
  Future<void> saveProduct(Product product) async {
    await _scope.client.from('products').update({
    'name': product.name,
    'category': _sql(product.category.name),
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
  Future<void> addPhoto(String productId, String variantId) async {
    final photo = await _picker.pick();
    if (photo == null) return;
    // `<shop>/<jewel>/<variant>.<ext>`: the first folder is the shop, which the storage rules check.
    final path = '${_scope.shopId}/$productId/$variantId.${photo.extension}';
    await _scope.client.storage.from('product-media').uploadBinary(path, photo.bytes, fileOptions: FileOptions(contentType: photo.mimeType, upsert: true));
    await _scope.client.from('variants').update({'photo_path': path}).eq('id', variantId);
  }

  @override
  Future<void> addVariant(String productId, Metal metal) async {
    final product = await _scope.client.from('products').select('category').eq('id', productId).single();
    final size = switch (product['category'] as String) {
      'ring' => '54',
      'necklace' => '45 cm',
      _ => null,
    };
    await _scope.client.from('variants').insert({'shop_id': _scope.shopId, 'product_id': productId, 'metal': metal.name, 'size_label': size});
  }

  @override
  Future<Product> createProduct({required String name, required List<String> points}) async {
    final created = await _scope.client
        .from('products')
        .insert({'shop_id': _scope.shopId, 'name': name, 'category': 'ring', 'price_dh': 99, 'description': '', 'selling_points': points})
        .select('id')
        .single();
    final id = created['id'] as String;
    await _scope.client.from('variants').insert({'shop_id': _scope.shopId, 'product_id': id, 'metal': 'gold'});
    final row = await _scope.client.from('products').select('*, variants(id, metal, size_label, stock, photo_path)').eq('id', id).single();
    return productFromRow(row);
  }

  @override
  Future<void> setOfferActive(String offerId, bool active) async {
    await _scope.client.from('offers').update({'active': active}).eq('id', offerId);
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
          'category': 'jewelry_set',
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
