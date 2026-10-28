// Audit (docs/14-app-audit): « À traiter par un humain » on the real stack, with the API (scripted model, fake Meta).
import 'package:cod_sales_app/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_api.dart';
import 'live_harness.dart';

void main() {
  final suite = LiveSuite(withApi: true)..register();

  suite.test('a complaint reaches « À traiter » live; take over opens the conversation; mark as handled makes it leave', (tester, shop, other) async {
    final api = suite.api!;
    final container = await shop.pump(tester, at: '/a-traiter', api: api);
    final before = (await db(tester, () => shop.client.from('human_requests').select('id').eq('status', 'open'))).length;
    await db(tester, () async {
      await api.script([
        LiveApi.call('handoff_to_human', {'kind': 'complaint', 'summary': 'Audit : le bracelet est arrivé cassé', 'ai_said': 'Je suis désolée.'}),
        LiveApi.say('لحظة من فضلكم، شي واحد من الفريق غادي يتصل بيكم.'),
      ]);
      await api.customerWrites('212611004401', 'Le bracelet est arrivé cassé !');
    });
    await waitForTextContaining(tester, 'Audit : le bracelet est arrivé cassé');
    expect((await db(tester, () => shop.client.from('human_requests').select('id').eq('status', 'open'))).length, before + 1);

    // Take over: the conversation opens, the seller has the hand.
    await tester.tap(find.text('Prendre la main').first);
    await waitFor(tester, () => routeLocation(tester).startsWith('/conversations/'), what: 'the conversation to open');
    final conversationId = routeLocation(tester).split('/').last;
    await waitForDb(tester, () async => (await shop.client.from('conversations').select('mode').eq('id', conversationId).single())['mode'], 'seller', what: 'the seller has the hand');

    // Back to the queue: mark as handled.
    container.read(routerProvider).go('/a-traiter');
    await waitForTextContaining(tester, 'Audit : le bracelet est arrivé cassé');
    await tester.tap(find.text('Marquer comme traité').first);
    await waitForNoTextContaining(tester, 'Audit : le bracelet est arrivé cassé');
    expect((await db(tester, () => shop.client.from('human_requests').select('id').eq('status', 'open'))).length, before);
    // She took the hand herself: she keeps it until she hands the conversation back (the server only gives back the ones nobody took).
    expect((await db(tester, () => shop.client.from('conversations').select('mode').eq('id', conversationId).single()))['mode'], 'seller');
    expect((await db(tester, () => other.from('human_requests').select('status').eq('summary', 'Audit : le bracelet est arrivé cassé').single()))['status'], 'handled');
  });

  suite.test('a request handled without taking over gives the conversation back to the AI', (tester, shop, other) async {
    final api = suite.api!;
    await shop.pump(tester, at: '/a-traiter', api: api);
    await db(tester, () async {
      await api.script([
        LiveApi.call('handoff_to_human', {'kind': 'exchange', 'summary': 'Audit : veut échanger sa bague', 'ai_said': 'Je transmets.'}),
        LiveApi.say('لحظة من فضلكم، شي واحد من الفريق غادي يتصل بيكم.'),
      ]);
      await api.customerWrites('212611004402', 'Je veux échanger ma bague.');
    });
    await waitForTextContaining(tester, 'Audit : veut échanger sa bague');
    final request = await db(tester, () => shop.client.from('human_requests').select('conversation_id').eq('summary', 'Audit : veut échanger sa bague').single());
    expect((await db(tester, () => shop.client.from('conversations').select('mode').eq('id', request['conversation_id'] as String).single()))['mode'], 'to_handle');
    await tester.tap(find.text('Marquer comme traité').first);
    await waitForNoTextContaining(tester, 'Audit : veut échanger sa bague');
    await waitForDb(tester, () async => (await shop.client.from('conversations').select('mode').eq('id', request['conversation_id'] as String).single())['mode'], 'ai', what: 'the AI takes the conversation back');
  });
}
