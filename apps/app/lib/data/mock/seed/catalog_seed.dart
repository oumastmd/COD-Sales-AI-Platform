// Ported from PRODUCTS0 and buildProducts(), ADS, and the packs and offers of initState()
// in prototype/canvas/Main.dc.html.
import '../../models/ad.dart';
import '../../models/offer.dart';
import '../../models/product.dart';
import 'seed_time.dart';

/// The 8 jewels; variants are built per metal and size, like buildProducts().
List<Product> seedProducts() => [
  _product(
    id: 'p1',
    name: 'Bague Soleil',
    category: ProductCategory.ring,
    price: 129,
    bestSeller: true,
    description: 'Anneau fin surmonté d’un soleil ciselé. Se porte seul ou avec d’autres bagues.',
    altNames: ['khatem chams', 'bague soleil', 'خاتم الشمس', 'ring'],
    points: ['Acier inoxydable plaqué', 'Motif soleil ciselé', 'Tailles 52 à 58'],
    videoSeconds: 14,
    sizes: ['52', '54', '56', '58'],
    stock: {
      Metal.gold: [4, 6, 5, 2],
      Metal.silver: [3, 4, 4, 1],
      Metal.rose: [2, 3, 3, 0],
    },
  ),
  _product(
    id: 'p2',
    name: 'Collier Étoile',
    category: ProductCategory.necklace,
    price: 159,
    description: 'Chaîne fine et pendentif étoile.',
    altNames: ['sansla', 'collier', '3e9d', 'سلسلة'],
    points: ['Pendentif étoile', 'Fermoir mousqueton'],
    videoSeconds: 11,
    sizes: ['40 cm', '45 cm', '50 cm'],
    stock: {
      Metal.gold: [5, 8, 3],
      Metal.silver: [2, 4, 2],
    },
  ),
  _product(
    id: 'p3',
    name: 'Bracelet Chaîne Fine',
    category: ProductCategory.bracelet,
    price: 99,
    description: 'Chaîne fine ajustable, très légère.',
    altNames: ['dmalij', 'bracelet', 'دمليج'],
    points: ['Ajustable', 'Très léger'],
    videoSeconds: 9,
    stock: {
      Metal.gold: [12],
      Metal.silver: [7],
      Metal.rose: [0],
    },
  ),
  _product(
    id: 'p4',
    name: 'Boucles d’oreilles Perle',
    category: ProductCategory.earrings,
    price: 119,
    description: 'Petites créoles avec perle nacrée.',
    altNames: ['7l9at', 'boucles', 'حلقات'],
    points: ['Perle nacrée', 'Fermoir sûr'],
    videoSeconds: 10,
    stock: {
      Metal.gold: [9],
      Metal.silver: [5],
    },
    missingPhotos: [Metal.silver],
  ),
  _product(
    id: 'p5',
    name: 'Parure Lune',
    category: ProductCategory.jewelrySet,
    price: 199,
    description: 'Collier croissant de lune et boucles assorties.',
    altNames: ['parure', 'tqm', 'طقم'],
    points: ['Collier + boucles', 'Écrin offert'],
    videoSeconds: 16,
    stock: {
      Metal.gold: [6],
      Metal.silver: [3],
    },
  ),
  _product(
    id: 'p6',
    name: 'Jonc Torsadé',
    category: ProductCategory.bangle,
    price: 139,
    description: 'Bracelet rigide torsadé.',
    altNames: ['jonc', 'dmalij m9ad'],
    points: ['Rigide', 'Torsade fine'],
    videoSeconds: 8,
    stock: {
      Metal.gold: [4],
      Metal.rose: [2],
    },
  ),
  _product(
    id: 'p7',
    name: 'Bague Fine Duo',
    category: ProductCategory.ring,
    price: 79,
    description: 'Deux anneaux fins à porter ensemble.',
    altNames: ['duo', '2 bagues', 'khwatem'],
    points: ['Lot de 2', 'Empilable'],
    videoSeconds: 7,
    sizes: ['52', '54', '56', '58'],
    stock: {
      Metal.gold: [3, 5, 4, 2],
      Metal.silver: [2, 3, 3, 1],
    },
  ),
  _product(
    id: 'p8',
    name: 'Parure Reine',
    category: ProductCategory.jewelrySet,
    price: 249,
    description: 'Collier, bracelet et boucles assortis pour les grandes occasions.',
    altNames: ['parure 3', 'tqm kamel'],
    points: ['3 pièces', 'Écrin offert'],
    videoSeconds: 18,
    stock: {
      Metal.gold: [2],
    },
  ),
];

Product _product({
  required String id,
  required String name,
  required ProductCategory category,
  required int price,
  bool bestSeller = false,
  required String description,
  required List<String> altNames,
  required List<String> points,
  required int videoSeconds,
  List<String?> sizes = const [null],
  required Map<Metal, List<int>> stock,
  List<Metal> missingPhotos = const [],
}) => Product(
  id: id,
  name: name,
  category: category,
  price: price,
  bestSeller: bestSeller,
  description: description,
  altNames: altNames,
  points: points,
  video: Duration(seconds: videoSeconds),
  metals: stock.keys.toList(),
  variants: [
    for (final MapEntry(key: metal, value: counts) in stock.entries)
      for (final (i, size) in sizes.indexed)
        Variant(
          id: '$id-${metal.name}-${size ?? 'u'}',
          metal: metal,
          size: size,
          stock: counts[i],
          hasPhoto: !missingPhotos.contains(metal),
        ),
  ],
);

List<Ad> seedAds() => [
  Ad(
    id: 'ad1',
    name: 'Parure Lune',
    network: AdNetwork.instagram,
    format: AdFormat.story,
    date: date(18, 10),
    productId: 'p5',
    metal: Metal.gold,
  ),
  Ad(
    id: 'ad2',
    name: 'Bague Soleil',
    network: AdNetwork.facebook,
    format: AdFormat.reel,
    date: date(15, 10),
    productId: 'p1',
    metal: Metal.rose,
  ),
  Ad(
    id: 'ad3',
    name: 'Collier Étoile',
    network: AdNetwork.instagram,
    format: AdFormat.post,
    date: date(12, 10),
    productId: 'p2',
    metal: Metal.gold,
  ),
];

List<Pack> seedPacks() => const [
  Pack(
    name: 'Parure Lune',
    composition: 'Collier Étoile lune + Boucles Perle',
    price: 199,
    separatePrice: 278,
    soldThisMonth: 14,
    category: ProductCategory.jewelrySet,
  ),
  Pack(
    name: 'Parure Reine',
    composition: 'Collier + Bracelet Chaîne Fine + Boucles',
    price: 249,
    separatePrice: 377,
    soldThisMonth: 5,
    category: ProductCategory.jewelrySet,
  ),
  Pack(
    name: 'Duo Soleil',
    composition: '2 Bagues Soleil (tailles au choix)',
    price: 219,
    separatePrice: 258,
    soldThisMonth: 8,
    masculineName: true,
    category: ProductCategory.ring,
  ),
];

List<Offer> seedOffers() => [
  Offer(id: 'o1', name: '2 pièces = livraison gratuite', from: date(1, 10), to: date(31, 10), active: true, kind: OfferKind.freeShipping),
  Offer(id: 'o2', name: 'La 2e pièce à −50 %', from: date(1, 11), to: date(15, 11), active: true, kind: OfferKind.secondHalfPrice),
  Offer(id: 'o3', name: 'Parure Lune à 179 DH', from: date(20, 9), to: date(30, 9), active: false, kind: OfferKind.specialPrice),
];
