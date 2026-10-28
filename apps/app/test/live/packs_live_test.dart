// Audit (docs/14-app-audit): Packs et offres on the real stack.
import 'package:cod_sales_app/ui/components/cod_chip.dart';
import 'package:cod_sales_app/ui/components/cod_sheet.dart';
import 'package:cod_sales_app/ui/components/cod_switch.dart';
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'live_harness.dart';

Finder sheetField(String label) => find.descendant(of: find.byType(CodSheet), matching: find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && w.label == label), matching: find.byType(EditableText)));
Future<void> sheetClosed(WidgetTester tester) => waitFor(tester, () => find.byType(CodSheet).evaluate().isEmpty, what: 'the sheet to close');

void main() {
  final suite = LiveSuite()..register();

  setUp(() async {
    await suite.shop?.client.from('packs').delete().like('name', 'Audit%');
    await suite.shop?.client.from('offers').delete().like('name', 'Audit%');
  });

  suite.test('packs: create with two jewels, refusals, two quick taps make one pack, the second device follows', (tester, shop, other) async {
    await shop.pump(tester, at: '/packs');
    await waitForText(tester, 'Créer un pack');
    final before = await db(tester, () => shop.client.from('packs').select('id'));
    await tester.tap(find.text('Créer un pack'));
    await settle(tester);
    await tester.enterText(sheetField('Nom du pack'), 'Audit Pack');
    await tester.tap(find.text('Créer le pack'));
    await waitForText(tester, 'Donnez un nom, au moins deux produits et un prix.');
    await tester.pump(const Duration(seconds: 4));
    // Two jewels and a negative price: refused.
    await tester.tap(find.widgetWithText(CodChip, 'Bague Soleil'));
    await tester.tap(find.widgetWithText(CodChip, 'Collier Étoile'));
    await tester.pump();
    await tester.enterText(sheetField('Prix du pack'), '-5');
    await tester.tap(find.text('Créer le pack'));
    await waitForText(tester, 'Donnez un nom, au moins deux produits et un prix.');
    expect(await db(tester, () => shop.client.from('packs').select('id').eq('name', 'Audit Pack')), isEmpty, reason: 'a negative price makes no pack');
    expect(find.byType(CodSheet), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.enterText(sheetField('Prix du pack'), '250');
    await tester.tap(find.text('Créer le pack'));
    await tester.tap(find.text('Créer le pack'), warnIfMissed: false);
    await sheetClosed(tester);
    await waitForText(tester, 'Audit Pack');
    final rows = await db(tester, () => shop.client.from('packs').select('price_dh, composition, pack_items(quantity)').eq('name', 'Audit Pack'));
    expect(rows, hasLength(1), reason: 'two quick taps make one pack');
    expect([rows.single['price_dh'], rows.single['composition']], [250, 'Bague Soleil + Collier Étoile']);
    expect(await db(tester, () => other.from('packs').select('id')), hasLength(before.length + 1));
  });

  suite.test('offers: dates over the new year, a bad date, two quick taps make one offer', (tester, shop, other) async {
    await shop.pump(tester, at: '/packs');
    await waitForText(tester, 'Créer une offre');
    final before = (await db(tester, () => shop.client.from('offers').select('id'))).length;
    await tester.tap(find.text('Créer une offre'));
    await settle(tester);
    await tester.enterText(sheetField('Début'), 'bientôt');
    await tester.tap(find.text('Créer l’offre'));
    await waitForText(tester, 'Indiquez les dates au format jour/mois, par exemple 01/11.');
    await tester.pump(const Duration(seconds: 4));
    await tester.enterText(sheetField('Début'), '01/12');
    await tester.enterText(sheetField('Fin'), '15/01');
    await tester.tap(find.text('Créer l’offre'));
    await tester.tap(find.text('Créer l’offre'), warnIfMissed: false);
    await sheetClosed(tester);
    await live(tester);
    final rows = await db(tester, () => shop.client.from('offers').select('kind, starts_on, ends_on, active').order('created_at', ascending: false).limit(3));
    expect((await db(tester, () => shop.client.from('offers').select('id'))).length, before + 1, reason: 'two quick taps make one offer');
    expect([rows.first['starts_on'], rows.first['ends_on'], rows.first['active']], ['2026-12-01', '2027-01-15', true]);
  });

  suite.test('offers: the switch of an offer that needs a product and a price first says so instead of failing silently', (tester, shop, other) async {
    await db(tester, () => shop.client.from('offers').insert({'shop_id': shop.shopId, 'name': 'Audit Prix spécial', 'kind': 'special_price', 'starts_on': '2026-11-01', 'ends_on': '2026-11-30', 'active': false}).select('id'));
    await shop.pump(tester, at: '/packs');
    await waitForText(tester, 'Audit Prix spécial');
    final toggle = find.byWidgetPredicate((w) => w is CodSwitch && w.semanticLabel.contains('Audit Prix spécial'));
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await live(tester, const Duration(seconds: 1));
    expect((await db(tester, () => shop.client.from('offers').select('active').eq('name', 'Audit Prix spécial').single()))['active'], isFalse);
    await waitForText(tester, 'Cette offre a besoin d’un produit et d’un prix avant d’être activée.');
  });
}
