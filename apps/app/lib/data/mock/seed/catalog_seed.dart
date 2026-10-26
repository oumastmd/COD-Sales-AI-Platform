// Ported from PRODUCTS0 and buildProducts(), ADS, and the packs and offers of initState()
// in prototype/canvas/Main.dc.html.
import '../../models/ad.dart';
import '../../models/offer.dart';
import '../../models/product.dart';
import 'finish.dart';
import 'seed_time.dart';

/// The demo shop sells jewels: its categories and options are data. A category's id is the key the demo data export uses.
const _categoryNames = {
  'ring': 'Bagues',
  'necklace': 'Colliers',
  'bracelet': 'Bracelets',
  'earrings': 'Boucles d’oreilles',
  'jewelrySet': 'Parures',
  'bangle': 'Joncs',
};

List<Category> seedCategories() => [
  for (final (i, MapEntry(key: id, value: name)) in _categoryNames.entries.indexed) Category(id: id, name: name, sortOrder: i + 1),
];


/// The 8 jewels; variants are built per metal and size, like buildProducts().
List<Product> seedProducts() => [
  _product(
    id: 'p1',
    name: 'Bague Soleil',
    category: 'ring',
    price: 129,
    bestSeller: true,
    description: 'Anneau fin surmonté d’un soleil ciselé. Se porte seul ou avec d’autres bagues.',
    altNames: ['khatem chams', 'bague soleil', 'خاتم الشمس', 'ring'],
    points: ['Acier inoxydable plaqué', 'Motif soleil ciselé', 'Tailles 52 à 58'],
    videoSeconds: 14,
    sizes: ['52', '54', '56', '58'],
    stock: {
      Finish.gold: [4, 6, 5, 2],
      Finish.silver: [3, 4, 4, 1],
      Finish.rose: [2, 3, 3, 0],
    },
  ),
  _product(
    id: 'p2',
    name: 'Collier Étoile',
    category: 'necklace',
    price: 159,
    description: 'Chaîne fine et pendentif étoile.',
    altNames: ['sansla', 'collier', '3e9d', 'سلسلة'],
    points: ['Pendentif étoile', 'Fermoir mousqueton'],
    videoSeconds: 11,
    sizes: ['40 cm', '45 cm', '50 cm'],
    stock: {
      Finish.gold: [5, 8, 3],
      Finish.silver: [2, 4, 2],
    },
  ),
  _product(
    id: 'p3',
    name: 'Bracelet Chaîne Fine',
    category: 'bracelet',
    price: 99,
    description: 'Chaîne fine ajustable, très légère.',
    altNames: ['dmalij', 'bracelet', 'دمليج'],
    points: ['Ajustable', 'Très léger'],
    videoSeconds: 9,
    stock: {
      Finish.gold: [12],
      Finish.silver: [7],
      Finish.rose: [0],
    },
  ),
  _product(
    id: 'p4',
    name: 'Boucles d’oreilles Perle',
    category: 'earrings',
    price: 119,
    description: 'Petites créoles avec perle nacrée.',
    altNames: ['7l9at', 'boucles', 'حلقات'],
    points: ['Perle nacrée', 'Fermoir sûr'],
    videoSeconds: 10,
    stock: {
      Finish.gold: [9],
      Finish.silver: [5],
    },
    missingPhotos: [Finish.silver],
  ),
  _product(
    id: 'p5',
    name: 'Parure Lune',
    category: 'jewelrySet',
    price: 199,
    description: 'Collier croissant de lune et boucles assorties.',
    altNames: ['parure', 'tqm', 'طقم'],
    points: ['Collier + boucles', 'Écrin offert'],
    videoSeconds: 16,
    stock: {
      Finish.gold: [6],
      Finish.silver: [3],
    },
  ),
  _product(
    id: 'p6',
    name: 'Jonc Torsadé',
    category: 'bangle',
    price: 139,
    description: 'Bracelet rigide torsadé.',
    altNames: ['jonc', 'dmalij m9ad'],
    points: ['Rigide', 'Torsade fine'],
    videoSeconds: 8,
    stock: {
      Finish.gold: [4],
      Finish.rose: [2],
    },
  ),
  _product(
    id: 'p7',
    name: 'Bague Fine Duo',
    category: 'ring',
    price: 79,
    description: 'Deux anneaux fins à porter ensemble.',
    altNames: ['duo', '2 bagues', 'khwatem'],
    points: ['Lot de 2', 'Empilable'],
    videoSeconds: 7,
    sizes: ['52', '54', '56', '58'],
    stock: {
      Finish.gold: [3, 5, 4, 2],
      Finish.silver: [2, 3, 3, 1],
    },
  ),
  _product(
    id: 'p8',
    name: 'Parure Reine',
    category: 'jewelrySet',
    price: 249,
    description: 'Collier, bracelet et boucles assortis pour les grandes occasions.',
    altNames: ['parure 3', 'tqm kamel'],
    points: ['3 pièces', 'Écrin offert'],
    videoSeconds: 18,
    stock: {
      Finish.gold: [2],
    },
  ),
];

Product _product({
  required String id,
  required String name,
  required String category,
  required int price,
  bool bestSeller = false,
  required String description,
  required List<String> altNames,
  required List<String> points,
  required int videoSeconds,
  List<String?> sizes = const [null],
  required Map<Finish, List<int>> stock,
  List<Finish> missingPhotos = const [],
}) => Product(
  id: id,
  name: name,
  categoryId: category,
  categoryName: _categoryNames[category]!,
  optionNames: sizes.first == null ? const ['Finition'] : const ['Finition', 'Taille'],
  price: price,
  bestSeller: bestSeller,
  description: description,
  altNames: altNames,
  points: points,
  video: Duration(seconds: videoSeconds),
  variants: [
    for (final MapEntry(key: metal, value: counts) in stock.entries)
      for (final (i, size) in sizes.indexed)
        Variant(
          id: '$id-${metal.name}-${size ?? 'u'}',
          options: [metal.label, ?size],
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
    variantLabel: Finish.gold.label,
  ),
  Ad(
    id: 'ad2',
    name: 'Bague Soleil',
    network: AdNetwork.facebook,
    format: AdFormat.reel,
    date: date(15, 10),
    productId: 'p1',
    variantLabel: variantLabelOf(Finish.rose, '52'),
  ),
  Ad(
    id: 'ad3',
    name: 'Collier Étoile',
    network: AdNetwork.instagram,
    format: AdFormat.post,
    date: date(12, 10),
    productId: 'p2',
    variantLabel: variantLabelOf(Finish.gold, '40 cm'),
  ),
];

List<Pack> seedPacks() => const [
  Pack(
    name: 'Parure Lune',
    composition: 'Collier Étoile lune + Boucles Perle',
    price: 199,
    separatePrice: 278,
    soldThisMonth: 14,
  ),
  Pack(
    name: 'Parure Reine',
    composition: 'Collier + Bracelet Chaîne Fine + Boucles',
    price: 249,
    separatePrice: 377,
    soldThisMonth: 5,
  ),
  Pack(
    name: 'Duo Soleil',
    composition: '2 Bagues Soleil (tailles au choix)',
    price: 219,
    separatePrice: 258,
    soldThisMonth: 8,
    masculineName: true,
  ),
];

List<Offer> seedOffers() => [
  Offer(id: 'o1', name: '2 pièces = livraison gratuite', from: date(1, 10), to: date(31, 10), active: true, kind: OfferKind.freeShipping),
  Offer(id: 'o2', name: 'La 2e pièce à −50 %', from: date(1, 11), to: date(15, 11), active: true, kind: OfferKind.secondHalfPrice),
  Offer(id: 'o3', name: 'Parure Lune à 179 DH', from: date(20, 9), to: date(30, 9), active: false, kind: OfferKind.specialPrice),
];
