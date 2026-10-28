// Audit (docs/14-app-audit): the Categories screen on the real stack. Each step looks at the screen, the database and a second
// device.
import 'package:cod_sales_app/data/supabase/supabase_catalog_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_support.dart';
import 'package:cod_sales_app/ui/components/cod_sheet.dart';
import 'package:cod_sales_app/ui/components/cod_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'live_harness.dart';

Finder sheetFields() => find.descendant(of: find.byType(CodSheet), matching: find.byType(EditableText));

void main() {
  final suite = LiveSuite()..register();

  setUp(() async {
    // What an interrupted run left behind.
    await suite.shop?.client.from('categories').delete().like('name', 'Audit%');
  });

  suite.test('create, rename, delete a category: the screen, the database and a second device follow', (tester, shop, other) async {
    await shop.pump(tester, at: '/categories');
    await waitForText(tester, 'Bagues');

    // The second device keeps a list open.
    final second = SupabaseCatalogRepository(ShopScope(client: other, shopId: shop.shopId), () => DateTime.now());
    var seen = <String>[];
    final subscription = second.watchCategories().listen((list) => seen = [for (final c in list) c.name]);
    addTearDown(subscription.cancel);

    // Create.
    await tester.tap(find.text('Ajouter'));
    await settle(tester);
    await tester.enterText(sheetFields().at(0), 'Audit catégorie');
    await tester.enterText(sheetFields().at(1), 'Pour le test');
    await tester.tap(find.text('Créer la catégorie'));
    await waitFor(tester, () => find.byType(CodSheet).evaluate().isEmpty, what: 'the sheet to close');
    await waitForText(tester, 'aucun produit · Pour le test');
    expect(find.text('Audit catégorie'), findsOneWidget);
    final rows = await db(tester, () => shop.client.from('categories').select().eq('name', 'Audit catégorie'));
    expect(rows.length, 1);
    expect(rows.single['description'], 'Pour le test');
    await waitFor(tester, () => seen.contains('Audit catégorie'), what: 'the second device to see the new category');

    // Rename.
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.bySemanticsLabel('Modifier la catégorie').last);
    await settle(tester);
    await tester.enterText(sheetFields().at(0), 'Audit renommée');
    await tester.tap(find.text('Enregistrer'));
    await waitFor(tester, () => find.byType(CodSheet).evaluate().isEmpty, what: 'the sheet to close');
    await waitForText(tester, 'Audit renommée');
    expect(find.text('Audit catégorie'), findsNothing);
    await waitFor(tester, () => seen.contains('Audit renommée') && !seen.contains('Audit catégorie'), what: 'the second device to see the new name');

    // Delete: the row leaves the screen without reloading, the row leaves the database, the second device follows.
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.bySemanticsLabel('Modifier la catégorie').last);
    await settle(tester);
    await tester.tap(find.text('Supprimer la catégorie'));
    await waitFor(tester, () => find.byType(CodSheet).evaluate().isEmpty, what: 'the sheet to close');
    await waitForGone(tester, 'Audit renommée');
    expect(await db(tester, () => shop.client.from('categories').select().like('name', 'Audit%')), isEmpty);
    await waitFor(tester, () => !seen.contains('Audit renommée'), what: 'the second device to lose the category');
  });

  suite.test('refusals: empty name, name already used, category with products; two quick taps make one category', (tester, shop, other) async {
    await shop.pump(tester, at: '/categories');
    await waitForText(tester, 'Bagues');
    final before = await db(tester, () => shop.client.from('categories').select('id'));

    // Empty name.
    await tester.tap(find.text('Ajouter'));
    await settle(tester);
    await tester.tap(find.text('Créer la catégorie'));
    await waitForText(tester, 'Donnez un nom à la catégorie.');
    // Name already used (the sheet stays open and says why).
    await tester.pump(const Duration(seconds: 4));
    await tester.enterText(sheetFields().at(0), 'Bagues');
    await tester.tap(find.text('Créer la catégorie'));
    await waitForText(tester, 'Une catégorie porte déjà ce nom.');
    expect(find.byType(CodSheet), findsOneWidget);
    // Two quick taps: one category, no false error.
    await tester.enterText(sheetFields().at(0), 'Audit double');
    await tester.tap(find.text('Créer la catégorie'));
    await tester.tap(find.text('Créer la catégorie'), warnIfMissed: false);
    await waitFor(tester, () => find.byType(CodSheet).evaluate().isEmpty, what: 'the sheet to close');
    await live(tester);
    expect(await db(tester, () => shop.client.from('categories').select('id').eq('name', 'Audit double')), hasLength(1));
    expect(await db(tester, () => shop.client.from('categories').select('id')), hasLength(before.length + 1));

    // A category with products cannot be deleted: a message, the row stays.
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.bySemanticsLabel('Modifier la catégorie').first);
    await settle(tester);
    await tester.tap(find.text('Supprimer la catégorie'));
    await waitForText(tester, 'Déplacez ou désactivez d’abord ses produits.');
    expect(find.text('Bagues'), findsWidgets);
    expect(await db(tester, () => shop.client.from('categories').select('id').eq('name', 'Bagues')), hasLength(1));
  });

  suite.test('the switch deactivates a category: the database and the second device follow, then it comes back', (tester, shop, other) async {
    await shop.pump(tester, at: '/categories');
    await waitForText(tester, 'Joncs');
    final second = SupabaseCatalogRepository(ShopScope(client: other, shopId: shop.shopId), () => DateTime.now());
    var active = <String, bool>{};
    final subscription = second.watchCategories().listen((list) => active = {for (final c in list) c.name: c.active});
    addTearDown(subscription.cancel);
    await live(tester);

    Future<bool> stored() async => (await db(tester, () => shop.client.from('categories').select('active').eq('name', 'Joncs').single()))['active'] as bool;
    final before = await stored();
    await tester.tap(find.byType(CodSwitch).last);
    await live(tester);
    expect(await stored(), !before, reason: 'the switch writes the new state');
    await waitFor(tester, () => active['Joncs'] == !before, what: 'the second device to see the new state');
    await waitFor(tester, () => tester.widget<CodSwitch>(find.byType(CodSwitch).last).value == !before, what: 'the switch of the screen to follow');
    // Back to how it was.
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.byType(CodSwitch).last);
    await live(tester);
    expect(await stored(), before);
    await waitFor(tester, () => active['Joncs'] == before, what: 'the second device to see the old state');
  });
}
