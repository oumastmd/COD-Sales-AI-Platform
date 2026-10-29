// Audit (docs/14-app-audit): « Informations produits et règles » on the real stack.
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_harness.dart';

Finder field(String label) => find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && (w.label ?? w.semanticLabel) == label), matching: find.byType(EditableText)).first;

void main() {
  final suite = LiveSuite()..register();

  Future<List<String>> banned(LiveShop shop) async => [for (final row in await shop.client.from('banned_phrases').select('phrase').order('created_at', ascending: true).order('id', ascending: true)) row['phrase'] as String];

  suite.test('banned phrases: two added in a row are both kept, one removed, the second device follows', (tester, shop, other) async {
    final start = await db(tester, () => banned(shop));
    try {
      await shop.pump(tester, at: '/regles');
      await waitForText(tester, 'Phrases interdites');
      for (final phrase in ['audit un', 'audit deux']) {
        await tester.enterText(field('Nouvelle phrase interdite'), phrase);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
      }
      await waitForDb(tester, () async => (await banned(shop)).where((p) => p.startsWith('audit')).toList(), ['audit un', 'audit deux'], what: 'both phrases in the database');
      await waitForText(tester, 'audit deux');
      expect(find.text('audit un'), findsOneWidget);
      expect(await db(tester, () => other.from('banned_phrases').select('phrase').like('phrase', 'audit%')), hasLength(2));

      await tester.tap(find.bySemanticsLabel('Retirer audit un'));
      await waitForGone(tester, 'audit un');
      await waitForDb(tester, () async => (await banned(shop)).where((p) => p.startsWith('audit')).toList(), ['audit deux'], what: 'the first removed, the second kept');
    } finally {
      await db(tester, () => shop.client.from('banned_phrases').delete().like('phrase', 'audit%').select('id'));
    }
    expect(await db(tester, () => banned(shop)), start);
  });

  suite.test('the quality sheet and the return policy are saved as typed, even when the seller leaves at once', (tester, shop, other) async {
    final start = await db(tester, () => shop.client.from('shop_settings').select('quality_sheet, return_policy').eq('shop_id', shop.shopId).single());
    try {
      await shop.pump(tester, at: '/regles');
      await waitForText(tester, 'Phrases interdites');
      await tester.enterText(field('Fiche d’informations produits'), 'Plaqué or 18 carats, audit.');
      await tester.enterText(field('Votre politique (pour vous et votre équipe)'), 'Échange sous 7 jours, audit.');
      await tester.pump();
      await shop.leaveTo(tester, '/');
      await waitForDb(
        tester,
        () async => (await shop.client.from('shop_settings').select('quality_sheet, return_policy').eq('shop_id', shop.shopId).single()).values.toList(),
        ['Plaqué or 18 carats, audit.', 'Échange sous 7 jours, audit.'],
        what: 'both texts typed just before leaving',
      );
    } finally {
      await db(tester, () => shop.client.from('shop_settings').update({'quality_sheet': start['quality_sheet'], 'return_policy': start['return_policy']}).eq('shop_id', shop.shopId).select('shop_id'));
    }
  });
}
