// Audit (docs/14-app-audit): Villes and Livreurs on the real stack.
import 'package:cod_sales_app/ui/components/cod_sheet.dart';
import 'package:cod_sales_app/ui/components/cod_switch.dart';
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'live_harness.dart';

Finder sheetField(String label) => find.descendant(of: find.byType(CodSheet), matching: find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && w.label == label), matching: find.byType(EditableText)));
Finder rowField(String label) => find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && w.semanticLabel == label), matching: find.byType(EditableText));
Future<void> sheetClosed(WidgetTester tester) => waitFor(tester, () => find.byType(CodSheet).evaluate().isEmpty, what: 'the sheet to close');

void main() {
  final suite = LiveSuite()..register();

  setUp(() async {
    await suite.shop?.client.from('cities').delete().like('name', 'Audit%');
    await suite.shop?.client.from('couriers').delete().like('name', 'Audit%');
  });

  suite.test('cities: add (with spellings and a delay in days), refusals, a duplicate, two quick taps', (tester, shop, other) async {
    await shop.pump(tester, at: '/villes');
    await waitForText(tester, 'Agadir');
    await tester.tap(find.text('Ajouter').first);
    await settle(tester);
    // Incomplete: refused with a message.
    await tester.enterText(sheetField('Ville'), 'Audit Ville');
    await tester.tap(find.text('Ajouter la ville'));
    await waitForText(tester, 'Indiquez la ville et son tarif.');
    await tester.pump(const Duration(seconds: 4));
    // Complete: two quick taps make one city.
    await tester.enterText(sheetField('Variantes d’écriture'), 'audit v, أوديت');
    await tester.enterText(sheetField('Tarif'), '35');
    await tester.enterText(sheetField('Délai'), '3 j');
    await tester.tap(find.text('Ajouter la ville'));
    await tester.tap(find.text('Ajouter la ville'), warnIfMissed: false);
    await sheetClosed(tester);
    await live(tester);
    final rows = await db(tester, () => shop.client.from('cities').select('alt_names, fee_dh, delivery_hours, served').eq('name', 'Audit Ville'));
    expect(rows, hasLength(1));
    expect([rows.single['alt_names'], rows.single['fee_dh'], rows.single['delivery_hours'], rows.single['served']], [['audit v', 'أوديت'], 35, 72, true]);
    await waitForText(tester, 'Audit Ville');

    // The same city again (other capitals): a clear message, the sheet stays, nothing is added.
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.text('Ajouter').first);
    await settle(tester);
    await tester.enterText(sheetField('Ville'), 'AUDIT ville');
    await tester.enterText(sheetField('Tarif'), '40');
    await tester.tap(find.text('Ajouter la ville'));
    await waitForText(tester, 'Cette ville existe déjà.');
    expect(find.byType(CodSheet), findsOneWidget, reason: 'the sheet stays open on a refusal');
    expect(await db(tester, () => shop.client.from('cities').select('id').ilike('name', 'audit ville')), hasLength(1));
  });

  suite.test('cities: fee edited, a cleared fee is not saved, served switch, a spelling added; the second device follows', (tester, shop, other) async {
    await db(tester, () => shop.client.from('cities').insert({'shop_id': shop.shopId, 'name': 'Audit Frais', 'alt_names': <String>[], 'fee_dh': 30, 'delivery_hours': 48}).select('id'));
    await shop.pump(tester, at: '/villes');
    await waitForText(tester, 'Audit Frais');
    Future<Map<String, dynamic>> read() => shop.client.from('cities').select('fee_dh, served, alt_names').eq('name', 'Audit Frais').single();

    await tester.enterText(rowField('Tarif Audit Frais'), '45');
    await waitForDb(tester, () async => (await read())['fee_dh'], 45, what: 'the fee typed');
    // Cleared to type another: nothing is written (a fee of 0 would give free delivery to every customer of the city).
    await tester.enterText(rowField('Tarif Audit Frais'), '');
    await live(tester, const Duration(seconds: 2));
    expect((await db(tester, read))['fee_dh'], 45, reason: 'a cleared fee is not saved as 0');

    final switchAt = find.byWidgetPredicate((w) => w is CodSwitch && w.semanticLabel.contains('Audit Frais'));
    await tester.ensureVisible(switchAt.first);
    await tester.tap(switchAt.first);
    await waitForDb(tester, () async => (await read())['served'], false, what: 'the city no longer served');
    expect((await db(tester, () => other.from('cities').select('served').eq('name', 'Audit Frais').single()))['served'], false);

    await tester.tap(find.text('+ Écriture').last);
    await settle(tester);
    await tester.enterText(sheetField('Variantes d’écriture'), 'frais audit');
    await tester.tap(find.text('Ajouter l’écriture'));
    await sheetClosed(tester);
    await waitForDb(tester, () async => (await read())['alt_names'], ['frais audit'], what: 'the spelling added');
    await waitForText(tester, 'frais audit');
  });

  suite.test('couriers: add with a phone typed the Moroccan way, refusals, the available switch', (tester, shop, other) async {
    await shop.pump(tester, at: '/livreurs');
    await waitForText(tester, 'Livreurs et export');
    await tester.tap(find.text('Ajouter').first);
    await settle(tester);
    await tester.enterText(sheetField('Nom du livreur ou de la société'), 'Audit Express');
    await tester.enterText(sheetField('Téléphone'), '0661998877');
    await tester.tap(find.text('Ajouter le livreur'));
    await sheetClosed(tester);
    final stored = await db(tester, () => shop.client.from('couriers').select('phone').eq('name', 'Audit Express'));
    expect(stored.single['phone'], '+212661998877', reason: 'a number typed with its leading 0 is the same number');
    await waitForText(tester, 'Livreur ajouté.');
    await tester.pump(const Duration(seconds: 4));

    // A number that is not a mobile is refused with a clear message, the sheet stays; no number at all is allowed.
    await tester.tap(find.text('Ajouter').first);
    await settle(tester);
    await tester.enterText(sheetField('Nom du livreur ou de la société'), 'Audit Faux');
    await tester.enterText(sheetField('Téléphone'), '12345');
    await tester.tap(find.text('Ajouter le livreur'));
    await waitForText(tester, 'Numéro invalide. Exemple : 06 61 99 88 77.');
    expect(await db(tester, () => shop.client.from('couriers').select('id').eq('name', 'Audit Faux')), isEmpty);
    await tester.pump(const Duration(seconds: 4));
    await tester.enterText(sheetField('Téléphone'), '');
    await tester.tap(find.text('Ajouter le livreur'));
    await sheetClosed(tester);
    expect((await db(tester, () => shop.client.from('couriers').select('phone').eq('name', 'Audit Faux').single()))['phone'], isNull);

    // The available switch.
    final toggle = find.byWidgetPredicate((w) => w is CodSwitch && w.semanticLabel.contains('Audit Express'));
    await tester.ensureVisible(toggle.first);
    await tester.tap(toggle.first);
    await waitForDb(tester, () async => (await shop.client.from('couriers').select('active').eq('name', 'Audit Express').single())['active'], false, what: 'the courier unavailable');
    expect((await db(tester, () => other.from('couriers').select('active').eq('name', 'Audit Express').single()))['active'], false);
  });
}
