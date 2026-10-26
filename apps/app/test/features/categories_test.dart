import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/models/product.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/products/products_state.dart';
import 'package:cod_sales_app/ui/components/cod_chip.dart';
import 'package:cod_sales_app/ui/components/cod_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

Finder sheetFields() => find.descendant(of: find.byType(CodSheet), matching: find.byType(EditableText));

Future<List<Category>> categoriesOf(WidgetTester tester, ProviderContainer container) => latest(tester, container, categoriesProvider);

void main() {
  group('categories', () {
    testWidgets('each category with its number of products', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/categories');
      expect(find.text('Catégories'), findsWidgets);
      for (final name in ['Bagues', 'Colliers', 'Bracelets', 'Boucles d’oreilles', 'Parures', 'Joncs']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      expect(find.text('2 produits'), findsNWidgets(2)); // Bagues, Parures
      expect(find.text('1 produit'), findsNWidgets(4));
      expect(find.text('L’IA présente d’abord vos catégories, puis les produits de celle qui intéresse la cliente.'), findsOneWidget);
    });

    testWidgets('« Ajouter » makes a category, which is last in the list', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/categories');
      await tester.tap(find.text('Ajouter'));
      await settle(tester);
      // An empty name is refused.
      await tester.tap(find.text('Créer la catégorie'));
      await settle(tester);
      expect(find.text('Donnez un nom à la catégorie.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);

      await tester.enterText(sheetFields().at(0), 'Parfums femme');
      await tester.enterText(sheetFields().at(1), 'Eaux de parfum');
      await tester.tap(find.text('Créer la catégorie'));
      await settle(tester);
      final categories = await categoriesOf(tester, container);
      expect(categories.length, 7);
      expect([categories.last.name, categories.last.description, categories.last.active], ['Parfums femme', 'Eaux de parfum', true]);
      expect(find.text(fr('Catégorie « Parfums femme » créée.')), findsOneWidget);
      expect(find.text('aucun produit · Eaux de parfum'), findsOneWidget);
    });

    testWidgets('a name already used is refused with a message, the sheet stays open', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/categories');
      await tester.tap(find.text('Ajouter'));
      await settle(tester);
      await tester.enterText(sheetFields().at(0), 'Bagues');
      await tester.tap(find.text('Créer la catégorie'));
      await settle(tester);
      expect(find.text('Une catégorie porte déjà ce nom.'), findsOneWidget);
      expect(find.byType(CodSheet), findsOneWidget);
      expect((await categoriesOf(tester, container)).length, 6);
    });

    testWidgets('a category can be renamed, and its products follow', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/categories');
      await tester.tap(find.bySemanticsLabel('Modifier la catégorie').first);
      await settle(tester);
      await tester.enterText(sheetFields().at(0), 'Bagues fantaisie');
      await tester.tap(find.text('Enregistrer'));
      await settle(tester);
      expect((await categoriesOf(tester, container)).first.name, 'Bagues fantaisie');
      final products = await latest(tester, container, productsProvider);
      expect(products.where((p) => p.categoryId == 'ring').map((p) => p.categoryName).toSet(), {'Bagues fantaisie'});
    });

    testWidgets('the switch deactivates a category: its products leave the strip', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/categories');
      await tester.tap(find.bySemanticsLabel(fr('Joncs : active')));
      await settle(tester);
      expect((await categoriesOf(tester, container)).firstWhere((c) => c.id == 'bangle').active, isFalse);
      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text(fr('« Joncs » est désactivée : l’IA ne vend plus ses produits.')), findsOneWidget);
      await goTo(tester, container, '/produits');
      // The strip lists the active categories only.
      expect(find.widgetWithText(CodChip, 'Joncs'), findsNothing);
      semantics.dispose();
    });

    testWidgets('a category with products cannot be deleted; an empty one can', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/categories');
      await tester.tap(find.bySemanticsLabel('Modifier la catégorie').first);
      await settle(tester);
      await tester.tap(find.text('Supprimer la catégorie'));
      await settle(tester);
      expect(find.text('Déplacez ou désactivez d’abord ses produits.'), findsOneWidget);
      expect((await categoriesOf(tester, container)).length, 6);
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);

      final empty = await container.read(catalogRepositoryProvider).createCategory(name: 'Vide');
      await settle(tester);
      expect((await categoriesOf(tester, container)).last.id, empty.id);
      await tester.tap(find.bySemanticsLabel('Modifier la catégorie').last);
      await settle(tester);
      await tester.tap(find.text('Supprimer la catégorie'));
      await settle(tester);
      expect((await categoriesOf(tester, container)).length, 6);
      expect(find.text(fr('Catégorie « Vide » supprimée.')), findsOneWidget);
    });

    testWidgets('touching a category opens the products filtered on it', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/categories');
      await tester.tap(find.text('Colliers'));
      await settle(tester);
      expect(routeLocation(tester), '/produits');
      expect(container.read(productsCategoryProvider), 'necklace');
      expect(find.text('Collier Étoile'), findsOneWidget);
      expect(find.text('Bague Soleil'), findsNothing);
    });

    testWidgets('the order is the seller\'s: reordering moves a category', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/categories');
      final repository = container.read(catalogRepositoryProvider);
      final ids = [for (final c in await categoriesOf(tester, container)) c.id];
      await repository.reorderCategories([ids.last, ...ids.take(ids.length - 1)]);
      await settle(tester);
      final after = await categoriesOf(tester, container);
      expect(after.first.id, ids.last);
      expect(after.map((c) => c.sortOrder), [1, 2, 3, 4, 5, 6]);
      expect(tester.getTopLeft(find.text('Joncs')).dy, lessThan(tester.getTopLeft(find.text('Bagues')).dy));
    });

    testWidgets('empty and error states', (tester) async {
      final container = await pumpCodApp(tester);
      final store = container.read(mockStoreProvider);
      store.products.update((_) => const []);
      store.categories.update((_) => const []);
      await goTo(tester, container, '/categories');
      expect(find.text('Aucune catégorie.'), findsOneWidget);
      expect(find.text('Créez-en une pour ranger vos produits.'), findsOneWidget);
    });
  });
}
