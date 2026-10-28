// Audit (docs/14-app-audit): Questions de l'IA and « À traiter » on the real stack, with the API (scripted model, fake Meta).
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_api.dart';
import 'live_harness.dart';

void main() {
  final suite = LiveSuite(withApi: true)..register();

  /// The customer asks something the AI does not know: the question reaches the seller.
  Future<void> customerAsks(WidgetTester tester, LiveApi api, String phone, String words, String questionFr) async {
    await db(tester, () async {
      await api.script([
        LiveApi.call('escalate', {'reason': 'unknown', 'customer_words': words, 'question_fr': questionFr}),
        LiveApi.say('لحظة من فضلكم، غادي نتأكد ونرجع ليكم.'),
      ]);
      await api.customerWrites(phone, words);
    });
  }

  /// Opens the question the customer's words made (the queue holds older ones too).
  Future<void> openQuestion(WidgetTester tester, LiveShop shop, ProviderContainer container, String questionFr, String words) async {
    final end = DateTime.now().add(const Duration(seconds: 25));
    String? id;
    while (id == null) {
      final rows = await db(tester, () => shop.client.from('escalations').select('id').eq('question_fr', questionFr));
      if (rows.isNotEmpty) id = rows.first['id'] as String;
      if (id == null) {
        if (DateTime.now().isAfter(end)) fail('The question never reached the database.');
        await live(tester, const Duration(milliseconds: 300));
      }
    }
    // The app has received it too (the queue grew) before the address names it.
    await waitFor(tester, () => (container.read(escalationsProvider).value ?? const []).any((e) => e.id == id), what: 'the question in the app');
    container.read(routerProvider).go('/questions?id=$id');
    await waitForText(tester, 'Envoyer à la cliente');
    await waitForTextContaining(tester, words);
  }

  Finder replyField() => find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && w.semanticLabel == 'Votre réponse'), matching: find.byType(EditableText));

  suite.test('a question reaches the seller live; her answer goes to the customer and is kept for everyone; two quick taps send once', (tester, shop, other) async {
    final api = suite.api!;
    final container = await shop.pump(tester, at: '/questions', api: api);
    await customerAsks(tester, api, '212611003301', 'Vous livrez le dimanche ?', 'Livrez-vous le dimanche ?');
    await openQuestion(tester, shop, container, 'Livrez-vous le dimanche ?', 'Vous livrez le dimanche ?');
    final before = await db(tester, () => shop.client.from('knowledge_entries').select('id').eq('active', true));

    await tester.enterText(replyField(), 'Oui, nous livrons le dimanche à Agadir.');
    await tester.pump();
    await tester.ensureVisible(find.text('Envoyer à la cliente'));
    await tester.tap(find.text('Envoyer à la cliente'));
    await tester.tap(find.text('Envoyer à la cliente'), warnIfMissed: false);
    await waitForText(tester, 'Réponse envoyée. L’IA la retient pour toutes les clientes.');
    await waitForNoTextContaining(tester, 'Vous livrez le dimanche ?');

    final after = await db(tester, () => shop.client.from('knowledge_entries').select('id, answer').eq('active', true));
    expect(after.length, before.length + 1, reason: 'one learned answer, not two');
    expect(after.any((e) => e['answer'] == 'Oui, nous livrons le dimanche à Agadir.'), isTrue);
    final end = DateTime.now().add(const Duration(seconds: 10));
    var reached = 0;
    while (reached == 0 && DateTime.now().isBefore(end)) {
      reached = (await db(tester, () => api.sentToMeta())).where((b) => (b as Map)['text']?['body'] == 'Oui, nous livrons le dimanche à Agadir.').length;
      if (reached == 0) await live(tester, const Duration(milliseconds: 250));
    }
    expect(reached, 1, reason: 'the customer receives the answer once');
  });

  suite.test('a particular case: sent to this customer only, nothing learned', (tester, shop, other) async {
    final api = suite.api!;
    final container = await shop.pump(tester, at: '/questions', api: api);
    await customerAsks(tester, api, '212611003302', 'Je peux changer la taille ?', 'Peut-elle changer la taille de sa commande ?');
    await openQuestion(tester, shop, container, 'Peut-elle changer la taille de sa commande ?', 'Je peux changer la taille ?');
    final before = await db(tester, () => shop.client.from('knowledge_entries').select('id').eq('active', true));
    await tester.enterText(replyField(), 'Oui, pour cette fois.');
    await tester.pump();
    await tester.ensureVisible(find.text('Cas particulier'));
    await tester.tap(find.text('Cas particulier'));
    await tester.pump();
    await tester.ensureVisible(find.text('Envoyer à la cliente'));
    await tester.tap(find.text('Envoyer à la cliente'));
    await waitForNoTextContaining(tester, 'Je peux changer la taille ?');
    expect(await db(tester, () => shop.client.from('knowledge_entries').select('id').eq('active', true)), hasLength(before.length));
  });
}
