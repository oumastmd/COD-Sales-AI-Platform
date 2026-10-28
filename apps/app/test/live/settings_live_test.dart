// Audit (docs/14-app-audit): Réglages on the real stack.
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_harness.dart';

Finder field(String label) => find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && w.label == label), matching: find.byType(EditableText)).first;

void main() {
  final suite = LiveSuite()..register();
  const columns = 'notify_questions, notify_orders, notify_budget, notify_evening_recap, parcel_opening_allowed, quiet_hours_enabled, monthly_budget_dh';

  Future<Map<String, dynamic>> read(LiveShop shop) => shop.client.from('shop_settings').select(columns).eq('shop_id', shop.shopId).single();

  suite.test('switches changed one right after the other are all kept', (tester, shop, other) async {
    final start = await db(tester, () => read(shop));
    try {
      await shop.pump(tester, at: '/reglages');
      await waitForText(tester, 'Horaires calmes');
      for (final title in ['Questions de l’IA', 'Commandes à valider', 'Alerte de budget', 'Récapitulatif du soir']) {
        await tester.ensureVisible(find.text(title).last);
        await tester.tap(find.text(title).last);
        await tester.pump();
      }
      await waitForDb(
        tester,
        () async {
          final row = await read(shop);
          return [row['notify_questions'], row['notify_orders'], row['notify_budget'], row['notify_evening_recap']];
        },
        [!(start['notify_questions'] as bool), !(start['notify_orders'] as bool), !(start['notify_budget'] as bool), !(start['notify_evening_recap'] as bool)],
        what: 'the four switches changed',
      );
    } finally {
      await db(tester, () => shop.client.from('shop_settings').update({for (final e in start.entries) e.key: e.value}).eq('shop_id', shop.shopId).select('shop_id'));
    }
  });

  suite.test('a text and a switch changed in a row are both kept; the budget text is saved when the seller leaves at once', (tester, shop, other) async {
    final start = await db(tester, () => read(shop));
    final name = (await db(tester, () => shop.client.from('shops').select('name').eq('id', shop.shopId).single()))['name'];
    try {
      await shop.pump(tester, at: '/reglages');
      await waitForText(tester, 'Horaires calmes');
      await tester.enterText(field('Budget mensuel de l’IA'), '777');
      await tester.ensureVisible(find.text('Récapitulatif du soir').last);
      await tester.tap(find.text('Récapitulatif du soir').last);
      await tester.pump();
      await waitForDb(
        tester,
        () async {
          final row = await read(shop);
          return [row['monthly_budget_dh'], row['notify_evening_recap']];
        },
        [777, !(start['notify_evening_recap'] as bool)],
        what: 'the budget and the switch',
      );
      // Typed, then the seller leaves the screen straight away: the text is not lost.
      await tester.enterText(field('Nom de la boutique'), 'Audit boutique');
      await tester.pump();
      await shop.leaveTo(tester, '/');
      await waitForDb(tester, () async => (await shop.client.from('shops').select('name').eq('id', shop.shopId).single())['name'], 'Audit boutique', what: 'the shop name typed just before leaving');
    } finally {
      await db(tester, () => shop.client.from('shop_settings').update({for (final e in start.entries) e.key: e.value}).eq('shop_id', shop.shopId).select('shop_id'));
      await db(tester, () => shop.client.from('shops').update({'name': name}).eq('id', shop.shopId).select('id'));
    }
  });
}
