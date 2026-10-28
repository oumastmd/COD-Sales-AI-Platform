// Audit (docs/14-app-audit): Conversations on the real stack, with the API (scripted model, fake Meta).
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_api.dart';
import 'live_harness.dart';

const _customer = '212611002277';

void main() {
  final suite = LiveSuite(withApi: true)..register();

  suite.test('a customer writes: the conversation appears and the AI answers live; take over, write, hand back', (tester, shop, other) async {
    final api = suite.api!;
    await shop.pump(tester, at: '/conversations', api: api);
    await waitForText(tester, 'Khadija E. · Agadir');

    // The customer writes: nothing is reloaded by hand.
    await db(tester, () => api.script([LiveApi.say('أهلا بيكم! كيفاش نقدر نعاونكم؟')]));
    await db(tester, () => api.customerWrites(_customer, 'Salam, wach kayn chi bague?'));
    await waitForText(tester, 'Salam, wach kayn chi bague?');
    await waitForText(tester, 'أهلا بيكم! كيفاش نقدر نعاونكم؟');
    final conversation = await db(tester, () => shop.client.from('conversations').select('id, mode').order('created_at', ascending: false).limit(1).single());
    expect(conversation['mode'], 'ai');
    expect(find.text('L’IA répond à cette cliente.'), findsOneWidget);

    // Take over: a clear state in the footer, the database and the second device.
    await tester.tap(find.text('Prendre la main'));
    await waitForText(tester, 'Vous répondez. L’IA est en pause pour cette cliente.');
    await waitForDb(tester, () async => (await shop.client.from('conversations').select('mode').eq('id', conversation['id'] as String).single())['mode'], 'seller', what: 'the conversation in seller mode');
    expect((await db(tester, () => other.from('conversations').select('mode').eq('id', conversation['id'] as String).single()))['mode'], 'seller');

    // While she has the hand, the AI stays quiet: no scripted reply is used.
    await db(tester, () => api.script([LiveApi.say('هادي ما خاصهاش تخرج')]));
    await db(tester, () => api.customerWrites(_customer, 'Vous avez la taille 54 ?'));
    await waitForText(tester, 'Vous avez la taille 54 ?');
    await live(tester, const Duration(seconds: 2));
    expect(find.text('هادي ما خاصهاش تخرج'), findsNothing, reason: 'the AI does not answer while the seller has the hand');

    // She writes: the message appears and reaches the (fake) WhatsApp.
    await tester.enterText(find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && w.semanticLabel == 'Votre message'), matching: find.byType(EditableText)), 'Oui, nous avons la 54.');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await waitForText(tester, 'Oui, nous avons la 54.');
    final end = DateTime.now().add(const Duration(seconds: 10));
    var reached = false;
    while (!reached && DateTime.now().isBefore(end)) {
      reached = (await db(tester, () => api.sentToMeta())).any((b) => (b as Map)['text']?['body'] == 'Oui, nous avons la 54.');
      if (!reached) await live(tester, const Duration(milliseconds: 200));
    }
    expect(reached, isTrue, reason: 'the seller\'s message reaches WhatsApp');

    // Hand back: the AI takes the conversation again.
    await tester.tap(find.text('Rendre la main à l’IA'));
    await waitForText(tester, 'L’IA répond à cette cliente.');
    await waitForDb(tester, () async => (await shop.client.from('conversations').select('mode').eq('id', conversation['id'] as String).single())['mode'], 'ai', what: 'the conversation back to the AI');
  });
}
