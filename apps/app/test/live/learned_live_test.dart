// Audit (docs/14-app-audit): « Ce que l'IA a appris » on the real stack.
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'live_harness.dart';

Finder answerField() => find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && w.semanticLabel == 'Réponse'), matching: find.byType(EditableText));

void main() {
  final suite = LiveSuite()..register();

  setUp(() async {
    await adminSql("delete from knowledge_entries where question like 'Audit%'");
  });

  suite.test('learned answers: edit, delete with the undo, and the second device follows', (tester, shop, other) async {
    await db(tester, () => adminSql("insert into knowledge_entries (shop_id, question, answer) values ('${shop.shopId}', 'Audit : livrez-vous le dimanche ?', 'Non, du lundi au samedi.')"));
    await shop.pump(tester, at: '/appris');
    await waitForText(tester, 'Audit : livrez-vous le dimanche ?');
    Future<Map<String, dynamic>> read() => shop.client.from('knowledge_entries').select('answer, active').eq('question', 'Audit : livrez-vous le dimanche ?').single();
    final semantics = tester.ensureSemantics();

    await tester.tap(find.text('Modifier').first);
    await settle(tester);
    await tester.enterText(find.byType(EditableText).last, 'Oui, le dimanche aussi.');
    await tester.pump();
    await tester.tap(find.text('Enregistrer').last);
    await waitForText(tester, 'Réponse corrigée. L’IA utilise la nouvelle version.');
    await waitForDb(tester, () async => (await read())['answer'], 'Oui, le dimanche aussi.', what: 'the corrected answer');
    await waitForText(tester, 'Oui, le dimanche aussi.');

    // Delete: the card leaves the screen at once, the answer is switched off (not erased), the second device follows.
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.bySemanticsLabel('Supprimer').first);
    await waitForGone(tester, 'Audit : livrez-vous le dimanche ?');
    expect((await db(tester, read))['active'], false);
    // The undo brings it back.
    await tester.tap(find.text('Annuler').last);
    await waitForText(tester, 'Audit : livrez-vous le dimanche ?');
    expect((await db(tester, read))['active'], true);
    expect(await db(tester, () => other.from('knowledge_entries').select('active').eq('question', 'Audit : livrez-vous le dimanche ?')), hasLength(1));
    semantics.dispose();
  });
}
