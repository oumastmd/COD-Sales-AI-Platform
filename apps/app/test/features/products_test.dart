import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/models/product.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/products/products_state.dart';
import 'package:cod_sales_app/ui/components/cod_chip.dart';
import 'package:cod_sales_app/ui/components/cod_list_state.dart';
import 'package:cod_sales_app/ui/components/cod_photo.dart';
import 'package:cod_sales_app/ui/components/cod_sheet.dart';
import 'package:cod_sales_app/ui/components/cod_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

Future<Product> productOf(WidgetTester tester, ProviderContainer container, String id) async =>
    (await latest(tester, container, productsProvider)).firstWhere((p) => p.id == id);

Future<void> waitForToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await settle(tester);
}

/// The text fields of the open sheet, in order.
Finder sheetFields() => find.descendant(of: find.byType(CodSheet), matching: find.byType(EditableText));

void main() {
  group('products', () {
    testWidgets('8 products with their price, category, stock and what needs attention', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits');
      for (final name in ['Bague Soleil', 'Collier Étoile', 'Bracelet Chaîne Fine', 'Boucles d’oreilles Perle']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      expect(find.text('Meilleure vente'), findsOneWidget);
      expect(find.text(fr('129 DH')), findsOneWidget);
      expect(find.text(fr('37 en stock · 12 variantes')), findsOneWidget);
      expect(find.text('1 en rupture'), findsWidgets);
      expect(find.text('Prêt pour l’IA'), findsWidgets);
      expect(find.text('Photo manquante'), findsOneWidget);
      expect(find.text('2 variantes en rupture · 1 photo manquante (l’IA ne peut pas l’envoyer)'), findsOneWidget);
      expect(find.text('3 packs · 2 offres actives'), findsOneWidget);
      expect(find.text('6 catégories'), findsOneWidget);
    });

    testWidgets('the old address of the catalogue leads to the products', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue');
      expect(routeLocation(tester), '/produits');
      await goTo(tester, container, '/catalogue/p4');
      expect(routeLocation(tester), '/produits/p4');
    });

    testWidgets('the category strip counts the products and shows the ones of a category', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits');
      final products = await latest(tester, container, productsProvider);
      final categories = {'ring': 2, 'necklace': 1, 'bracelet': 1, 'earrings': 1, 'jewelrySet': 2, 'bangle': 1};
      for (final MapEntry(:key, :value) in categories.entries) {
        expect(filterProducts(products, categoryId: key).length, value, reason: key);
      }

      await tapVisible(tester, find.text('Parures').first);
      expect(container.read(productsCategoryProvider), 'jewelrySet');
      expect(find.text('Parure Lune'), findsOneWidget);
      expect(find.text('Parure Reine'), findsOneWidget);
      expect(find.text('Bague Soleil'), findsNothing);

      await tapVisible(tester, find.text('Tous').first);
      expect(container.read(productsCategoryProvider), isNull);
      expect(find.text('Bague Soleil'), findsOneWidget);
    });

    testWidgets('the attention filters and the search narrow the grid', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits');
      final products = await latest(tester, container, productsProvider);
      expect(filterProducts(products, status: ProductStatusFilter.outOfStock).length, 2);
      expect(filterProducts(products, status: ProductStatusFilter.missingPhoto).length, 1);

      await tapVisible(tester, find.text('Photos manquantes'));
      expect(container.read(productsStatusProvider), ProductStatusFilter.missingPhoto);
      expect(find.text('Boucles d’oreilles Perle'), findsOneWidget);
      expect(find.text('Bague Soleil'), findsNothing);
      // The same chip again lifts the filter.
      await tapVisible(tester, find.text('Photos manquantes'));
      expect(container.read(productsStatusProvider), ProductStatusFilter.all);

      // By name, and by another name the customers use.
      await tester.enterText(find.byType(EditableText).first, 'khatem');
      await settle(tester);
      expect(find.text('Bague Soleil'), findsOneWidget);
      expect(find.text('Collier Étoile'), findsNothing);
      await tester.enterText(find.byType(EditableText).first, 'zzz');
      await settle(tester);
      expect(find.text('Aucun produit ne correspond.'), findsOneWidget);
    });

    testWidgets('coming back to the products, the search box shows the search that still filters', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits');
      await tester.enterText(find.byType(EditableText).first, 'khatem');
      await settle(tester);
      await goTo(tester, container, '/');
      await goTo(tester, container, '/produits');
      expect(tester.widget<EditableText>(find.byType(EditableText).first).controller.text, 'khatem');
      expect(find.text('Collier Étoile'), findsNothing);
    });

    testWidgets('a category turned off stays as the selected chip; a deleted one filters nothing', (tester) async {
      final container = await pumpCodApp(tester);
      final categories = await latest(tester, container, categoriesProvider);
      final rings = categories.firstWhere((c) => c.name == 'Bagues');
      await container.read(catalogRepositoryProvider).saveCategory(rings.copyWith(active: false));
      container.read(productsCategoryProvider.notifier).set(rings.id);
      await goTo(tester, container, '/produits');
      expect(find.widgetWithText(CodChip, 'Bagues'), findsOneWidget);
      expect(find.text('Collier Étoile'), findsNothing);
      container.read(productsCategoryProvider.notifier).set('gone');
      await settle(tester);
      expect(find.text('Collier Étoile'), findsOneWidget);
    });

    testWidgets('mobile: two columns, the filters scroll', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/produits');
      final first = tester.getTopLeft(find.text('Bague Soleil'));
      final second = tester.getTopLeft(find.text('Collier Étoile'));
      final third = tester.getTopLeft(find.text('Bracelet Chaîne Fine'));
      expect(first.dy, second.dy);
      expect(third.dy, greaterThan(first.dy));
      expect(second.dx, greaterThan(first.dx));
    });

    testWidgets('loading, empty and error states', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits');
      container.read(listDisplayProvider.notifier).set(ListDisplay.loading);
      await settle(tester);
      expect(find.byType(CodSkeleton), findsNWidgets(4));
      expect(find.text('Bague Soleil'), findsNothing);

      container.read(listDisplayProvider.notifier).set(ListDisplay.empty);
      await settle(tester);
      expect(find.text('Aucun produit ici.'), findsOneWidget);
      expect(find.text('Ajoutez votre premier produit avec une photo réelle par variante.'), findsOneWidget);

      container.read(listDisplayProvider.notifier).set(ListDisplay.error);
      await settle(tester);
      expect(find.text('Impossible de charger le catalogue.'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await settle(tester);
      expect(find.text('Bague Soleil'), findsOneWidget);
    });

    testWidgets('a shop with no category and no product starts by creating a category', (tester) async {
      final container = await pumpCodApp(tester);
      final store = container.read(mockStoreProvider);
      store.products.update((_) => const []);
      store.categories.update((_) => const []);
      await goTo(tester, container, '/produits');
      expect(find.text('Commencez par créer une catégorie'), findsOneWidget);
      await tester.tap(find.text('Créer une catégorie'));
      await settle(tester);
      expect(find.text('Nouvelle catégorie'), findsWidgets);
      await tester.enterText(sheetFields().first, 'Parfums femme');
      await tapVisible(tester, find.text('Créer la catégorie'));
      expect((await latest(tester, container, categoriesProvider)).map((c) => c.name), ['Parfums femme']);
      // With a category and still no product, the invitation is to add the first product.
      expect(find.text('Aucun produit ici.'), findsOneWidget);
    });

    testWidgets('« Packs et offres » and « Catégories » lead to their own pages', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits');
      await tester.tap(find.text('3 packs · 2 offres actives'));
      await settle(tester);
      expect(routeLocation(tester), '/packs');
      await goTo(tester, container, '/produits');
      await tester.tap(find.text('6 catégories'));
      await settle(tester);
      expect(routeLocation(tester), '/categories');
    });
  });

  group('adding a product', () {
    testWidgets('three steps: a product with two options of two values makes four variants', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits');
      await tester.tap(find.text('Ajouter'));
      await settle(tester);
      expect(find.text('Ajouter un produit'), findsWidgets);
      expect(find.text('Étape 1 sur 3'), findsOneWidget);

      // Step 1 refuses an empty name.
      await tapVisible(tester, find.text('Suivant'));
      expect(find.text('Donnez au moins un nom, une catégorie et un prix.'), findsOneWidget);
      await waitForToast(tester);

      await tester.enterText(sheetFields().at(0), 'T-shirt coton');
      await tester.enterText(sheetFields().at(1), '90');
      await tester.enterText(sheetFields().at(2), 'Coupe droite.');
      await tapVisible(tester, find.text('Suivant'));

      // Step 2: two options, two values each.
      expect(find.text('Étape 2 sur 3'), findsOneWidget);
      await tester.tap(find.text('Oui, 2 options'));
      await settle(tester);
      await tester.tap(find.text('Couleur').first);
      await settle(tester);
      Future<void> addValue(int field, String value) async {
        await tester.enterText(sheetFields().at(field), value);
        await settle(tester);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settle(tester);
      }

      await addValue(1, 'Noir');
      await addValue(1, 'Blanc');
      expect(find.text('Noir'), findsOneWidget);
      // The second option has no name yet: refused.
      await tapVisible(tester, find.text('Suivant'));
      expect(find.text('Donnez un nom et au moins une valeur à chaque option.'), findsOneWidget);
      await waitForToast(tester);
      await tester.enterText(sheetFields().at(2), 'Taille');
      await settle(tester);
      await addValue(3, 'M');
      await addValue(3, 'L');
      await tapVisible(tester, find.text('Suivant'));

      // Step 3: four combinations, each with a starting stock.
      expect(find.text('Étape 3 sur 3'), findsOneWidget);
      expect(find.text('4 variantes seront créées'), findsOneWidget);
      for (final label in ['Noir · M', 'Noir · L', 'Blanc · M', 'Blanc · L']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      await tester.enterText(sheetFields().first, '5');
      await tapVisible(tester, find.text('Créer le produit'));

      final products = await latest(tester, container, productsProvider);
      final created = products.first;
      expect([created.name, created.price, created.optionNames], ['T-shirt coton', 90, ['Couleur', 'Taille']]);
      expect(created.variants.map((v) => v.label), ['Noir · M', 'Noir · L', 'Blanc · M', 'Blanc · L']);
      expect(created.variants.map((v) => v.stock), [5, 0, 0, 0]);
      expect(created.variants.every((v) => !v.hasPhoto), isTrue);
      expect(routeLocation(tester), '/produits/${created.id}');
      expect(find.text('Produit créé. Ajoutez la photo réelle de chaque variante.'), findsOneWidget);
    });

    testWidgets('a product without option has one variant, and a new category can be made on the way', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits');
      await tester.tap(find.text('Ajouter'));
      await settle(tester);
      await tester.enterText(sheetFields().at(0), 'Bouilloire inox');
      await tester.enterText(sheetFields().at(1), '180');
      // « Nouvelle catégorie… » in the list of categories opens a name field.
      await tester.tap(find.byType(DropdownButton<String>));
      await settle(tester);
      await tester.tap(find.text('Nouvelle catégorie…').last);
      await settle(tester);
      await tester.enterText(find.descendant(of: find.byType(CodSheet), matching: find.byType(EditableText)).at(1), 'Petit électroménager');
      await tapVisible(tester, find.text('Suivant'));
      expect(find.text('Étape 2 sur 3'), findsOneWidget);
      await tapVisible(tester, find.text('Suivant'));
      expect(find.text('1 variante sera créée'), findsOneWidget);
      expect(find.text('Variante unique'), findsWidgets);
      await tapVisible(tester, find.text('Créer le produit'));

      final created = (await latest(tester, container, productsProvider)).first;
      expect([created.name, created.categoryName, created.optionNames], ['Bouilloire inox', 'Petit électroménager', <String>[]]);
      expect(created.variants.single.label, '');
      expect((await latest(tester, container, categoriesProvider)).map((c) => c.name), contains('Petit électroménager'));
    });
  });

  group('parcours 5: photo manquante', () {
    testWidgets('alert in the products → product → add the photo → the alert goes', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits');
      expect(find.textContaining('1 photo manquante'), findsOneWidget);

      await tapVisible(tester, find.text('Photos manquantes'));
      await tester.tap(find.text('Boucles d’oreilles Perle'));
      await settle(tester);
      expect(routeLocation(tester), '/produits/p4');
      expect(find.text('Photo manquante pour une variante. L’IA ne peut pas l’envoyer.'), findsOneWidget);
      expect(find.text('!'), findsOneWidget);

      await tapVisible(tester, find.text('Ajouter la photo'));
      expect(find.text('Photo ajoutée. L’IA peut maintenant l’envoyer.'), findsOneWidget);
      expect(find.text('Ajouter la photo'), findsNothing);
      expect(find.text('Photo manquante pour une variante. L’IA ne peut pas l’envoyer.'), findsNothing);
      expect((await productOf(tester, container, 'p4')).missingPhotoCount, 0);

      await waitForToast(tester);
      await goTo(tester, container, '/produits');
      expect(find.textContaining('photo manquante'), findsNothing);
      expect(find.text('2 variantes en rupture'), findsOneWidget);
    });
  });

  group('product page', () {
    testWidgets('desktop: picture and fields on the left, names, points and variants on the right', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits/p1');
      expect(find.text('Bague Soleil'), findsWidgets);
      expect(find.text('Doré · 52 · photo réelle'), findsOneWidget);
      expect(find.text('0:14'), findsOneWidget);
      expect(find.text('Une photo réelle par variante est obligatoire. La vidéo portée est envoyée si la cliente hésite.'), findsOneWidget);
      for (final name in ['khatem chams', 'bague soleil', 'خاتم الشمس', 'ring']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      expect(find.text('Acier inoxydable plaqué'), findsOneWidget);
      expect(find.text(fr('37 pièces · 12 variantes')), findsOneWidget);
      expect(find.text('Doré · 52'), findsOneWidget);
      expect(find.text('Stock faible'), findsWidgets);
      expect(find.text('Rupture · l’IA propose une autre variante'), findsOneWidget);
      // The two columns sit side by side.
      expect(tester.getTopLeft(find.text('Noms alternatifs')).dx, greaterThan(tester.getTopLeft(find.text('Nom')).dx + 400));
    });

    testWidgets('mobile: one column', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/produits/p1');
      expect(tester.getTopLeft(find.text('Nom')).dx, tester.getTopLeft(find.text('Catégorie')).dx);
      await tester.ensureVisible(find.text('Noms alternatifs'));
      await settle(tester);
      expect(tester.getTopLeft(find.text('Noms alternatifs')).dx, tester.getTopLeft(find.text('Variantes et stock')).dx);
    });

    testWidgets('editing saves at once: name, category, price, description, other names', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits/p1');

      await tester.enterText(find.byType(EditableText).first, 'Bague Aurore');
      await settle(tester);
      var product = await productOf(tester, container, 'p1');
      expect(product.name, 'Bague Aurore');

      await tapVisible(tester, find.text('Joncs'));
      product = await productOf(tester, container, 'p1');
      expect([product.categoryId, product.categoryName], ['bangle', 'Joncs']);

      await tester.enterText(find.byType(EditableText).at(1), '145');
      await settle(tester);
      expect((await productOf(tester, container, 'p1')).price, 145);
      // A cleared price is not saved (it would sell the product for nothing); the product keeps its last good price.
      await tester.enterText(find.byType(EditableText).at(1), '');
      await settle(tester);
      expect((await productOf(tester, container, 'p1')).price, 145);

      await tester.enterText(find.byType(EditableText).at(2), 'Anneau fin.');
      await settle(tester);
      expect((await productOf(tester, container, 'p1')).description, 'Anneau fin.');

      await tapVisible(tester, find.byType(EditableText).at(3));
      await tester.enterText(find.byType(EditableText).at(3), '  khatem dahab  ');
      await settle(tester);
      await tapVisible(tester, find.text('Ajouter').last);
      product = await productOf(tester, container, 'p1');
      expect(product.altNames.last, 'khatem dahab');
      expect(find.text('khatem dahab'), findsOneWidget);

      await tester.ensureVisible(find.bySemanticsLabel('Retirer ring'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Retirer ring'));
      await settle(tester);
      expect((await productOf(tester, container, 'p1')).altNames, ['khatem chams', 'bague soleil', 'خاتم الشمس', 'khatem dahab']);
      expect(find.text('ring'), findsNothing);

      await tester.tap(find.text('Enregistrer'));
      await settle(tester);
      expect(find.text('Produit enregistré. L’IA utilise déjà ces informations.'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('stock goes up and down, never below zero', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits/p1');
      final before = (await productOf(tester, container, 'p1')).variants.first.stock;
      await tester.tap(find.bySemanticsLabel('Ajouter une pièce').first);
      await settle(tester);
      expect((await productOf(tester, container, 'p1')).variants.first.stock, before + 1);

      for (var i = 0; i < before + 3; i++) {
        await tester.tap(find.bySemanticsLabel('Retirer une pièce').first);
        await tester.pump();
      }
      expect((await productOf(tester, container, 'p1')).variants.first.stock, 0);
      semantics.dispose();
    });

    testWidgets('a new variant takes one value per option: toast, no photo yet', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits/p1');
      // An empty field is refused.
      await tapVisible(tester, find.text('Ajouter la variante'));
      expect((await productOf(tester, container, 'p1')).variants.length, 12);
      await waitForToast(tester);

      final fields = find.byType(EditableText);
      await tester.enterText(fields.at(fields.evaluate().length - 2), 'Platine');
      await tester.enterText(fields.at(fields.evaluate().length - 1), '60');
      await tapVisible(tester, find.text('Ajouter la variante'));
      expect(find.text('Variante Platine · 60 ajoutée. Photo réelle obligatoire avant la mise en ligne.'), findsOneWidget);
      final product = await productOf(tester, container, 'p1');
      expect(product.variants.length, 13);
      expect(product.variants.firstWhere((v) => v.label == 'Platine · 60').hasPhoto, isFalse);
    });

    testWidgets('a product without option shows no form for a new variant', (tester) async {
      final container = await pumpCodApp(tester);
      await container.read(catalogRepositoryProvider).createProduct(name: 'Bouilloire', categoryId: 'ring', price: 180);
      final created = (await latest(tester, container, productsProvider)).first;
      await goTo(tester, container, '/produits/${created.id}');
      expect(find.text('Ajouter la variante'), findsNothing);
      // Its only variant is shown under the product's name.
      expect(find.text('Bouilloire'), findsWidgets);
    });

    testWidgets('picking a variant shows its picture', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/produits/p1');
      expect(find.text('Doré · 52 · photo réelle'), findsOneWidget);
      // The big picture comes first, then one thumbnail per variant (12) and the video.
      await tester.tap(find.byType(CodProductArt).at(2));
      await settle(tester);
      expect(find.text('Doré · 52 · photo réelle'), findsNothing);
    });
  });
}
