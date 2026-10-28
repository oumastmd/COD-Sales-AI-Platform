// Audit (docs/14-app-audit): the Products screens on the real stack.
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/ui/components/cod_sheet.dart';
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'live_harness.dart';

/// The text input of the field with this label, in the open sheet or on the screen.
Finder field(String label) => find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && (w.label ?? w.semanticLabel) == label), matching: find.byType(EditableText)).first;
Finder sheetField(String label) => find.descendant(of: find.byType(CodSheet), matching: find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && w.label == label), matching: find.byType(EditableText)));

Future<void> sheetClosed(WidgetTester tester) => waitFor(tester, () => find.byType(CodSheet).evaluate().isEmpty, what: 'the sheet to close');

void main() {
  final suite = LiveSuite()..register();

  setUp(() async {
    // What an interrupted run left behind.
    final client = suite.shop?.client;
    await client?.from('products').delete().like('name', 'Audit%');
    await client?.from('categories').delete().like('name', 'Audit%');
  });

  suite.test('create a product with no option: sheet, database, product page and list', (tester, shop, other) async {
    final container = await shop.pump(tester, at: '/produits');
    await waitForText(tester, '6 catégories');
    final before = await db(tester, () => shop.client.from('products').select('id'));

    // No option: a single variant, with its starting stock.
    await tester.tap(find.text('Ajouter').first);
    await settle(tester);
    await tester.enterText(sheetField('Nom'), 'Audit sans option');
    await tester.enterText(sheetField('Prix'), '75');
    await tester.enterText(sheetField('Description'), 'Un produit simple');
    await tester.tap(find.text('Suivant'));
    await settle(tester);
    await tester.tap(find.text('Non, un seul modèle'));
    await settle(tester);
    await tester.tap(find.text('Suivant'));
    await settle(tester);
    await tester.tap(find.text('Créer le produit'));
    await sheetClosed(tester);
    await live(tester);
    final rows = await db(tester, () => shop.client.from('products').select('id, price_dh, description, variants(option1, option2, stock)').eq('name', 'Audit sans option'));
    expect(rows, hasLength(1));
    expect([rows.single['price_dh'], rows.single['description']], [75, 'Un produit simple']);
    expect(rows.single['variants'], hasLength(1));
    expect(await db(tester, () => shop.client.from('products').select('id')), hasLength(before.length + 1));
    // The product page opens on the new product (deep link /produits/<id>).
    expect(routeLocation(tester), '/produits/${rows.single['id']}');
    await waitForText(tester, 'Audit sans option');
    container.read(routerProvider).go('/produits');
    await live(tester);
    await waitForText(tester, 'Audit sans option');
  });

  suite.test('create a product with two options: four variants with their stock', (tester, shop, other) async {
    await shop.pump(tester, at: '/produits');
    await waitForText(tester, '6 catégories');
    await tester.tap(find.text('Ajouter').first);
    await settle(tester);
    await tester.enterText(sheetField('Nom'), 'Audit deux options');
    await tester.enterText(sheetField('Prix'), '120');
    await tester.tap(find.text('Suivant'));
    await settle(tester);
    await tester.tap(find.text('Oui, 2 options'));
    await settle(tester);
    // Option names and values: two options with two values each.
    Finder inputs() => find.descendant(of: find.byType(CodSheet), matching: find.byType(EditableText));
    Future<void> addValue(int option, int input, String value) async {
      await tester.ensureVisible(inputs().at(input));
      await tester.enterText(inputs().at(input), value);
      final add = find.descendant(of: find.byType(CodSheet), matching: find.text('Ajouter')).at(option);
      await tester.ensureVisible(add);
      await tester.tap(add);
      await settle(tester);
    }

    await tester.enterText(inputs().at(0), 'Couleur');
    await tester.pump();
    await addValue(0, 1, 'Rouge');
    await addValue(0, 1, 'Bleu');
    await tester.enterText(inputs().at(2), 'Taille');
    await tester.pump();
    await addValue(1, 3, '38');
    await addValue(1, 3, '40');
    await tester.tap(find.text('Suivant'));
    await settle(tester);
    // Four variants, each with a stock field: 5, 0, 3, 1.
    for (final (label, stock) in [('Rouge · 38', '5'), ('Rouge · 40', '0'), ('Bleu · 38', '3'), ('Bleu · 40', '1')]) {
      final stockField = find.descendant(of: find.byType(CodSheet), matching: find.byWidgetPredicate((w) => w is CodTextField && w.label == label));
      expect(stockField, findsOneWidget, reason: label);
      await tester.ensureVisible(stockField);
      await tester.enterText(find.descendant(of: stockField, matching: find.byType(EditableText)), stock);
    }
    await tester.tap(find.text('Créer le produit'));
    await sheetClosed(tester);
    await live(tester);
    final rows = await db(tester, () => shop.client.from('products').select('option1_name, option2_name, variants(option1, option2, stock)').eq('name', 'Audit deux options'));
    expect(rows, hasLength(1));
    expect([rows.single['option1_name'], rows.single['option2_name']], ['Couleur', 'Taille']);
    final variants = {for (final v in rows.single['variants'] as List) '${v['option1']} · ${v['option2']}': v['stock']};
    expect(variants, {'Rouge · 38': 5, 'Rouge · 40': 0, 'Bleu · 38': 3, 'Bleu · 40': 1});
    await waitForText(tester, 'Audit deux options');
  });

  /// A product made through the database, to work on.
  Future<String> seedProduct(WidgetTester tester, LiveShop shop, String name) async {
    final category = (await db(tester, () => shop.client.from('categories').select('id').eq('name', 'Bagues').single()))['id'];
    final product = await db(tester, () => shop.client.from('products').insert({'shop_id': shop.shopId, 'name': name, 'category_id': category, 'price_dh': 100, 'description': 'Description de départ'}).select('id').single());
    await db(tester, () => shop.client.from('variants').insert({'shop_id': shop.shopId, 'product_id': product['id']}).select('id'));
    return product['id'] as String;
  }

  suite.test('product page: a name then a price typed one after the other are both kept', (tester, shop, other) async {
    final id = await seedProduct(tester, shop, 'Audit édition');
    await shop.pump(tester, at: '/produits/$id');
    await waitForText(tester, 'Description de départ');
    await tester.enterText(field('Nom'), 'Audit édition 2');
    await tester.enterText(field('Prix'), '150');
    await waitForDb(tester, () async => (await shop.client.from('products').select('name, price_dh').eq('id', id).single()).values.toList(), ['Audit édition 2', 150], what: 'both edits reach the database');
  });

  suite.test('product page: a cleared price or a blank name is not saved; alternative names added one after the other are all kept', (tester, shop, other) async {
    final id = await seedProduct(tester, shop, 'Audit valeurs');
    await shop.pump(tester, at: '/produits/$id');
    await waitForText(tester, 'Description de départ');
    Future<Map<String, dynamic>> read() => shop.client.from('products').select('name, price_dh, alt_names').eq('id', id).single();
    Future<Map<String, dynamic>> stored() => db(tester, read);

    await tester.enterText(field('Prix'), '');
    await tester.enterText(field('Nom'), '  ');
    await live(tester, const Duration(seconds: 1));
    var row = await stored();
    expect([row['name'], row['price_dh']], ['Audit valeurs', 100], reason: 'a price of 0 or a blank name never reaches the database');

    await tester.enterText(field('Prix'), '130');
    await tester.enterText(field('Nom'), 'Audit valeurs 2');
    await waitForDb(tester, () async => (await read()).values.take(2).toList(), ['Audit valeurs 2', 130], what: 'the name and the price');

    // Two alternative names added in a row.
    for (final name in ['khatem', 'خاتم']) {
      await tester.enterText(field('Nouveau nom alternatif'), name);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
    }
    await waitForDb(tester, () async => (await read())['alt_names'], ['khatem', 'خاتم'], what: 'both alternative names');
    expect((await db(tester, () => other.from('products').select('alt_names').eq('id', id).single()))['alt_names'], ['khatem', 'خاتم'], reason: 'the second device reads the same names');
  });

  suite.test('variants: stock with the steppers, a new variant, never below zero, and the second device follows', (tester, shop, other) async {
    final id = await seedProduct(tester, shop, 'Audit stock');
    await db(tester, () => shop.client.from('products').update({'option1_name': 'Finition'}).eq('id', id).select('id'));
    await shop.pump(tester, at: '/produits/$id');
    await waitForText(tester, 'Description de départ');
    Future<List<dynamic>> variants() => shop.client.from('variants').select('option1, stock').eq('product_id', id).order('option1', ascending: true, nullsFirst: true);

    // The seeded variant has no label: the product name stands for it. Three quick taps on « + », then one on « − ».
    await tester.tap(find.bySemanticsLabel('Ajouter une pièce').first);
    await tester.tap(find.bySemanticsLabel('Ajouter une pièce').first);
    await tester.tap(find.bySemanticsLabel('Ajouter une pièce').first);
    await tester.pump();
    await waitForDb(tester, () async => [for (final v in await variants()) v['stock']], [3], what: 'three pieces in stock');
    await tester.tap(find.bySemanticsLabel('Retirer une pièce').first);
    await waitForDb(tester, () async => [for (final v in await variants()) v['stock']], [2], what: 'two pieces in stock');

    // Never below zero: five taps on « − » from 2.
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.bySemanticsLabel('Retirer une pièce').first);
    }
    await waitForDb(tester, () async => [for (final v in await variants()) v['stock']], [0], what: 'stock stays at zero');
    await waitForText(tester, 'Rupture · l’IA propose une autre variante');

    // A new variant: its value, then « Ajouter la variante ».
    await tester.enterText(find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && w.semanticLabel == 'Finition de la nouvelle variante'), matching: find.byType(EditableText)), 'Argenté');
    await tester.tap(find.text('Ajouter la variante'));
    await waitForDb(tester, () async => [for (final v in await variants()) v['option1']], [null, 'Argenté'], what: 'the new variant');
    await waitForText(tester, 'Argenté');
    expect((await db(tester, () => other.from('variants').select('id').eq('product_id', id))), hasLength(2));
  });

  suite.test('photo of a variant: stored, linked, shown; « photo manquante » goes away', (tester, shop, other) async {
    final id = await seedProduct(tester, shop, 'Audit photo');
    await shop.pump(tester, at: '/produits/$id', photo: tinyPng);
    await waitForText(tester, 'Ajouter la photo');
    await tester.tap(find.text('Ajouter la photo').first);
    await waitForText(tester, 'Photo ajoutée. L’IA peut maintenant l’envoyer.');
    final row = await db(tester, () => shop.client.from('variants').select('id, photo_path').eq('product_id', id).single());
    final path = '${shop.shopId}/$id/${row['id']}.png';
    expect(row['photo_path'], path);
    final files = await db(tester, () => shop.client.storage.from('product-media').list(path: '${shop.shopId}/$id'));
    expect(files.map((f) => f.name), ['${row['id']}.png']);
    await waitForGone(tester, 'Ajouter la photo');
    expect(find.byTooltip('Photo réelle'), findsWidgets);
    await db(tester, () => shop.client.storage.from('product-media').remove([path]));
  });

  suite.test('photo of a variant: cancelling the picker changes nothing and says nothing', (tester, shop, other) async {
    final id = await seedProduct(tester, shop, 'Audit photo annulée');
    await shop.pump(tester, at: '/produits/$id');
    await waitForText(tester, 'Ajouter la photo');
    await tester.tap(find.text('Ajouter la photo').first);
    await live(tester, const Duration(seconds: 1));
    expect(find.text('Photo ajoutée. L’IA peut maintenant l’envoyer.'), findsNothing, reason: 'no photo was added');
    expect((await db(tester, () => shop.client.from('variants').select('photo_path').eq('product_id', id).single()))['photo_path'], isNull);
  });

  suite.test('a product created on another device, a deep link and the old address of the catalogue', (tester, shop, other) async {
    final container = await shop.pump(tester, at: '/produits');
    await waitForText(tester, '6 catégories');
    final category = (await db(tester, () => other.from('categories').select('id').eq('name', 'Colliers').single()))['id'];
    final product = await db(tester, () => other.from('products').insert({'shop_id': shop.shopId, 'name': 'Audit autre appareil', 'category_id': category, 'price_dh': 88}).select('id').single());
    await db(tester, () => other.from('variants').insert({'shop_id': shop.shopId, 'product_id': product['id']}).select('id'));
    await waitForText(tester, 'Audit autre appareil');
    container.read(routerProvider).go('/catalogue/${product['id']}');
    await live(tester);
    expect(routeLocation(tester), '/produits/${product['id']}');
    await waitForText(tester, 'Audit autre appareil');
    // Deleted elsewhere: the page does not stay on a ghost.
    await db(tester, () => other.from('products').delete().eq('id', product['id']).select('id'));
    container.read(routerProvider).go('/produits');
    await waitForGone(tester, 'Audit autre appareil');
  });
}
