import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/models/product.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/catalog/catalog_state.dart';
import 'package:cod_sales_app/ui/components/cod_list_state.dart';
import 'package:cod_sales_app/ui/components/cod_photo.dart';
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

void main() {
  group('catalog', () {
    testWidgets('8 jewels with their price, stock and what needs attention', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue');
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
      expect(find.text('2 parures · 2 offres actives'), findsOneWidget);
    });

    testWidgets('the filters count the jewels and show the ones that match', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue');
      final counts = {
        CatalogFilter.all: 8,
        CatalogFilter.outOfStock: 2,
        CatalogFilter.missingPhoto: 1,
        CatalogFilter.rings: 2,
        CatalogFilter.necklaces: 1,
        CatalogFilter.bracelets: 2,
        CatalogFilter.earrings: 1,
        CatalogFilter.sets: 2,
      };
      final products = await latest(tester, container, productsProvider);
      for (final MapEntry(:key, :value) in counts.entries) {
        expect(products.where(key.matches).length, value, reason: '$key');
      }

      await tapVisible(tester, find.text('Photos manquantes'));
      expect(container.read(catalogFilterProvider), CatalogFilter.missingPhoto);
      expect(find.text('Boucles d’oreilles Perle'), findsOneWidget);
      expect(find.text('Bague Soleil'), findsNothing);
    });

    testWidgets('mobile: two columns, the filters scroll', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/catalogue');
      final first = tester.getTopLeft(find.text('Bague Soleil'));
      final second = tester.getTopLeft(find.text('Collier Étoile'));
      final third = tester.getTopLeft(find.text('Bracelet Chaîne Fine'));
      expect(first.dy, second.dy);
      expect(third.dy, greaterThan(first.dy));
      expect(second.dx, greaterThan(first.dx));
    });

    testWidgets('loading, empty and error states', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue');
      container.read(listDisplayProvider.notifier).set(ListDisplay.loading);
      await settle(tester);
      expect(find.byType(CodSkeleton), findsNWidgets(4));
      expect(find.text('Bague Soleil'), findsNothing);

      container.read(listDisplayProvider.notifier).set(ListDisplay.empty);
      await settle(tester);
      expect(find.text('Aucun bijou ici.'), findsOneWidget);
      expect(find.text('Ajoutez votre premier bijou avec une photo réelle par variante.'), findsOneWidget);

      container.read(listDisplayProvider.notifier).set(ListDisplay.error);
      await settle(tester);
      expect(find.text('Impossible de charger le catalogue.'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await settle(tester);
      expect(find.text('Bague Soleil'), findsOneWidget);
    });

    testWidgets('« Packs et offres » leads to the packs', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue');
      await tester.tap(find.text('2 parures · 2 offres actives'));
      await settle(tester);
      expect(routeLocation(tester), '/packs');
    });

    testWidgets('« Ajouter » creates a jewel at the top and opens it', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue');
      await tester.tap(find.text('Ajouter'));
      await settle(tester);
      final products = await latest(tester, container, productsProvider);
      expect(products.length, 9);
      expect(products.first.name, 'Nouveau bijou');
      expect(products.first.points, ['Acier inoxydable plaqué']);
      expect(products.first.variants.single.hasPhoto, isFalse);
      expect(routeLocation(tester), '/catalogue/${products.first.id}');
      expect(find.text('Bijou créé. Ajoutez la photo réelle de chaque variante.'), findsOneWidget);
      expect(find.text('Nouveau bijou'), findsWidgets);
    });
  });

  group('parcours 5: photo manquante', () {
    testWidgets('alert in the catalog → jewel → add the photo → the alert goes', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue');
      expect(find.textContaining('1 photo manquante'), findsOneWidget);

      await tapVisible(tester, find.text('Photos manquantes'));
      await tester.tap(find.text('Boucles d’oreilles Perle'));
      await settle(tester);
      expect(routeLocation(tester), '/catalogue/p4');
      expect(find.text('Photo manquante pour une variante. L’IA ne peut pas l’envoyer.'), findsOneWidget);
      expect(find.text('!'), findsOneWidget);

      await tapVisible(tester, find.text('Ajouter la photo'));
      expect(find.text('Photo ajoutée. L’IA peut maintenant l’envoyer.'), findsOneWidget);
      expect(find.text('Ajouter la photo'), findsNothing);
      expect(find.text('Photo manquante pour une variante. L’IA ne peut pas l’envoyer.'), findsNothing);
      expect((await productOf(tester, container, 'p4')).missingPhotoCount, 0);

      await waitForToast(tester);
      await goTo(tester, container, '/catalogue');
      expect(find.textContaining('photo manquante'), findsNothing);
      expect(find.text('2 variantes en rupture'), findsOneWidget);
    });
  });

  group('jewel page', () {
    testWidgets('desktop: picture and fields on the left, names, points and variants on the right', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue/p1');
      expect(find.text('Bague Soleil'), findsWidgets);
      expect(find.text('Doré · photo réelle'), findsOneWidget);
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
      await goTo(tester, container, '/catalogue/p1');
      expect(tester.getTopLeft(find.text('Nom')).dx, tester.getTopLeft(find.text('Type de bijou')).dx);
      await tester.ensureVisible(find.text('Noms alternatifs'));
      await settle(tester);
      expect(tester.getTopLeft(find.text('Noms alternatifs')).dx, tester.getTopLeft(find.text('Variantes et stock')).dx);
    });

    testWidgets('editing saves at once: name, type, price, description, other names', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue/p1');

      await tester.enterText(find.byType(EditableText).first, 'Bague Aurore');
      await settle(tester);
      var product = await productOf(tester, container, 'p1');
      expect(product.name, 'Bague Aurore');

      await tester.tap(find.text('Jonc'));
      await settle(tester);
      expect((await productOf(tester, container, 'p1')).category, ProductCategory.bangle);

      await tester.enterText(find.byType(EditableText).at(1), '145');
      await settle(tester);
      expect((await productOf(tester, container, 'p1')).price, 145);
      await tester.enterText(find.byType(EditableText).at(1), '');
      await settle(tester);
      expect((await productOf(tester, container, 'p1')).price, 0);

      await tester.enterText(find.byType(EditableText).at(2), 'Anneau fin.');
      await settle(tester);
      expect((await productOf(tester, container, 'p1')).description, 'Anneau fin.');

      await tapVisible(tester, find.byType(EditableText).last);
      await tester.enterText(find.byType(EditableText).last, '  khatem dahab  ');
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
      expect(find.text('Bijou enregistré. L’IA utilise déjà ces informations.'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('stock goes up and down, never below zero', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue/p1');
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

    testWidgets('a new variant: toast, its finish selected, no photo yet', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue');
      await tester.tap(find.text('Ajouter'));
      await settle(tester);
      await waitForToast(tester);
      final created = (await latest(tester, container, productsProvider)).first;
      expect(created.metals, [Metal.gold]);

      await tapVisible(tester, find.text('Argenté').last);
      expect(find.text('Variante Argenté ajoutée. Photo réelle obligatoire avant la mise en ligne.'), findsOneWidget);
      final product = await productOf(tester, container, created.id);
      expect(product.metals, [Metal.gold, Metal.silver]);
      expect(product.variants.last.hasPhoto, isFalse);
      expect(find.text('Argenté · photo réelle'), findsOneWidget);
    });

    testWidgets('picking a finish shows its picture', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/catalogue/p1');
      expect(find.text('Doré · photo réelle'), findsOneWidget);
      // The big drawing comes first, then one thumbnail per finish: gold, silver, rose gold.
      await tester.tap(find.byType(CodJewelArt).at(3));
      await settle(tester);
      expect(find.text('Or rose · photo réelle'), findsOneWidget);
      expect(find.text('Doré · photo réelle'), findsNothing);
    });
  });
}
