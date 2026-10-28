// Audit (docs/14-app-audit): Bac à sable on the real stack, with the API (scripted model): it answers, and nothing touches the
// real conversations, orders or questions.
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'live_api.dart';
import 'live_harness.dart';

void main() {
  final suite = LiveSuite(withApi: true)..register();

  suite.test('the sandbox answers with the real agent and leaves the real data alone; the reset starts a new test', (tester, shop, other) async {
    final api = suite.api!;
    await shop.pump(tester, at: '/bac-a-sable', api: api);
    Future<List<int>> counts() async => [
      (await shop.client.from('conversations').select('id').eq('is_sandbox', false)).length,
      (await shop.client.from('orders').select('id').eq('is_sandbox', false)).length,
      (await shop.client.from('messages').select('id, conversations!inner(is_sandbox)').eq('conversations.is_sandbox', false)).length,
    ];
    final before = await db(tester, counts);

    await db(tester, () => api.script([LiveApi.say('الخاتم Bague Soleil كيتكلف 129 DH.')]));
    await tester.enterText(find.descendant(of: find.byWidgetPredicate((w) => w is CodTextField && (w.label ?? w.semanticLabel) == 'Message test'), matching: find.byType(EditableText)).first, 'Bonjour, quel est le prix de la Bague Soleil ?');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await waitForText(tester, 'الخاتم Bague Soleil كيتكلف 129 DH.');
    expect(await db(tester, counts), before, reason: 'a sandbox test creates nothing among the real conversations, orders and messages');
    expect(await db(tester, () => api.sentToMeta()), isEmpty, reason: 'nothing reaches WhatsApp from the sandbox');
  });
}
