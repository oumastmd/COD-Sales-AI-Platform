// Audit (docs/14-app-audit): « Configuration de l'IA » on the real stack.
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_harness.dart';

Finder field(String label) => find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && (w.label ?? w.semanticLabel) == label), matching: find.byType(EditableText)).first;

void main() {
  final suite = LiveSuite()..register();
  const columns = 'store_kind, store_profile, ai_instructions, ai_tone, use_emojis, negotiation_max_percent, free_delivery_from_dh, notify_orders';

  Future<Map<String, dynamic>> read(LiveShop shop) => shop.client.from('shop_settings').select(columns).eq('shop_id', shop.shopId).single();

  suite.test('text, tone and emojis chosen in a row are all kept; the screen left right after typing keeps the text', (tester, shop, other) async {
    final start = await db(tester, () => read(shop));
    try {
      await shop.pump(tester, at: '/configuration-ia');
      await waitForText(tester, 'Vos instructions à l’IA');
      await tester.enterText(field('Votre métier'), 'Audit bijouterie');
      await tester.ensureVisible(find.text('Chaleureux'));
      await tester.tap(find.text('Chaleureux'));
      await tester.pump();
      await tester.ensureVisible(find.text('Emojis dans les réponses'));
      await tester.tap(find.text('Emojis dans les réponses'));
      await tester.pump();
      await tester.enterText(field('Ce que vend la boutique'), 'Des bijoux en plaqué or, audit.');
      await tester.pump();
      // The seller leaves before the pause that would have saved the last text.
      await shop.leaveTo(tester, '/');
      await waitForDb(
        tester,
        () async {
          final row = await read(shop);
          return [row['store_kind'], row['ai_tone'], row['use_emojis'], row['store_profile']];
        },
        ['Audit bijouterie', 'warm', !(start['use_emojis'] as bool), 'Des bijoux en plaqué or, audit.'],
        what: 'the four changes',
      );
      // Something changed elsewhere (the orders switch of the settings, here by the second device) is not undone by the next save.
      await db(tester, () => other.from('shop_settings').update({'notify_orders': !(start['notify_orders'] as bool)}).eq('shop_id', shop.shopId).select('shop_id'));
      await shop.leaveTo(tester, '/configuration-ia');
      await waitForText(tester, 'Vos instructions à l’IA');
      await tester.ensureVisible(find.text('Sobre'));
      await tester.tap(find.text('Sobre'));
      await waitForDb(tester, () async => (await read(shop))['ai_tone'], 'sober', what: 'tone changed');
      expect((await db(tester, () => read(shop)))['notify_orders'], !(start['notify_orders'] as bool), reason: 'the change made on the other device stays');
    } finally {
      await db(tester, () => shop.client.from('shop_settings').update({for (final e in start.entries) e.key: e.value}).eq('shop_id', shop.shopId).select('shop_id'));
    }
  });
}
