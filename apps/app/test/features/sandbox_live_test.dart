import 'dart:convert';
import 'dart:typed_data';

import 'package:cod_sales_app/data/api/api_client.dart';
import 'package:cod_sales_app/data/api/sandbox_api.dart';
import 'package:cod_sales_app/features/sandbox/sandbox_engine.dart';
import 'package:cod_sales_app/features/sandbox/sandbox_live.dart';
import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _l = lookupAppLocalizations(const Locale('fr'));

Map<String, dynamic> _json({
  String status = 'replied',
  List<Map<String, dynamic>> messages = const [],
  List<Map<String, dynamic>> tools = const [],
  String check = 'passed',
  List<Map<String, dynamic>> failures = const [],
  Map<String, dynamic>? escalation,
  Map<String, dynamic>? handoff,
}) => {
  'status': status,
  'messages': messages,
  'tools': tools,
  'check': {'result': check, 'failures': failures},
  'cost': {'dh': 0.0123, 'model': 'gpt-4o-mini', 'inputTokens': 900, 'cachedInputTokens': 0, 'outputTokens': 40},
  'escalation': escalation,
  'handoff': handoff,
};

void main() {
  test('the server\'s turn becomes messages, a journal of tools, the check and the cost', () {
    final turn = turnFromReply(
      _l,
      SandboxReply.fromJson(
        _json(
          messages: [
            {'kind': 'image', 'body': 'Bague Soleil dorée', 'payload': {}},
            {'kind': 'text', 'body': 'Bague Soleil b 129 DH.', 'payload': {}},
            {
              'kind': 'recap',
              'body': null,
              'payload': {
                'lines': [
                  {'label': 'Bague Soleil', 'amount': '129 DH'},
                ],
                'total': '148 DH',
                'address': 'Livraison à Agadir',
                'question': 'Wach nconfirmi ?',
              },
            },
          ],
          tools: [
            {'name': 'get_city_fee', 'input': {'city': 'agadir'}, 'output': {'ok': true, 'fee': 19}},
            {'name': 'check_stock', 'input': {'ref': 'v1'}, 'output': {'ok': false, 'error': 'out_of_stock'}},
          ],
        ),
      ),
    );
    expect(turn.replies, ['📷 Bague Soleil dorée', 'Bague Soleil b 129 DH.', 'Bague Soleil : 129 DH\nTotal : 148 DH\nLivraison à Agadir\nWach nconfirmi ?']);
    expect([for (final line in turn.log) (line.tool, line.ok)], [('get_city_fee({"city":"agadir"})', true), ('check_stock({"ref":"v1"})', false), ('check_reply()', true), ('cost', true)]);
    expect(turn.log.last.result, contains('gpt-4o-mini'));
    expect(turn.note, isNull);
  });

  test('a blocked reply, a missing city and a hand-over to a human each get their note', () {
    final blocked = turnFromReply(_l, SandboxReply.fromJson(_json(check: 'blocked', failures: [{'rule': 'banned', 'detail': 'phrase interdite « or massif »'}], escalation: {'id': 'e1', 'reason': 'blocked'})));
    expect([blocked.note, blocked.blocked, blocked.raisedQuestionId], [SandboxNote.blocked, true, 'e1']);
    expect(blocked.log.firstWhere((l) => l.tool == 'check_reply()').ok, isFalse);
    expect(turnFromReply(_l, SandboxReply.fromJson(_json(escalation: {'id': 'e2', 'reason': 'city'}))).note, SandboxNote.unknownCity);
    expect(turnFromReply(_l, SandboxReply.fromJson(_json(escalation: {'id': 'e3', 'reason': 'unknown'}))).note, SandboxNote.unknownQuestion);
    expect(turnFromReply(_l, SandboxReply.fromJson(_json(handoff: {'id': 'h1', 'kind': 'exchange'}))).note, SandboxNote.routedToHuman);
  });

  test('an agent that did not answer says why', () {
    final turn = turnFromReply(_l, SandboxReply.fromJson(_json(status: 'skipped', check: 'not_run')..['reason'] = 'ai_paused'));
    expect(turn.replies.single, contains('ai_paused'));
    expect(turn.log.any((l) => l.tool == 'check_reply()'), isFalse);
  });

  test('the sandbox calls the server with the shop, the text or the voice note', () async {
    final sent = <http.Request>[];
    final api = SandboxApi(
      ApiClient(
        baseUrl: 'http://api.test',
        accessToken: () => 'jwt',
        client: MockClient((request) async {
          sent.add(request);
          return http.Response(jsonEncode(_json()), 200);
        }),
      ),
      'shop-1',
    );
    await api.send('Salam');
    await api.sendVoice(Uint8List.fromList([1, 2, 3]), 'audio/webm');
    await api.reset();
    expect([for (final r in sent) r.url.path], ['/sandbox/messages', '/sandbox/voice', '/sandbox/reset']);
    expect(jsonDecode(sent[0].body), {'shopId': 'shop-1', 'text': 'Salam'});
    expect(jsonDecode(sent[1].body), {'shopId': 'shop-1', 'mimeType': 'audio/webm', 'audioBase64': base64Encode([1, 2, 3])});
    expect(jsonDecode(sent[2].body), {'shopId': 'shop-1'});
  });

  test('keeps the clickable choices of a menu, and sends a tap with its id', () async {
    final turn = turnFromReply(
      _l,
      SandboxReply.fromJson(_json(messages: [
        {'kind': 'text', 'body': 'أهلا وسهلا بك.'},
        {'kind': 'choices', 'body': 'اختر ما يناسبك:', 'payload': {'choices': {'type': 'buttons', 'items': [{'id': 'm:offers', 'title': 'العروض والباقات'}, {'id': 'm:cats', 'title': 'المنتجات'}]}}},
        {'kind': 'choices', 'body': 'الفئات:', 'payload': {'choices': {'type': 'list', 'button': 'الفئات', 'items': [{'id': 'c:1', 'title': 'Bagues', 'description': '3 منتجات'}]}}},
      ])),
    );
    expect(turn.replies, ['أهلا وسهلا بك.', 'اختر ما يناسبك:', 'الفئات:']);
    expect(turn.choices.keys, [1, 2]);
    expect([for (final item in turn.choices[1]!.items) item.id], ['m:offers', 'm:cats']);
    expect(turn.choices[2]!.listButton, 'الفئات');

    final sent = <http.Request>[];
    final api = SandboxApi(
      ApiClient(
        baseUrl: 'http://api.test',
        accessToken: () => 'jwt',
        client: MockClient((request) async {
          sent.add(request);
          return http.Response(jsonEncode(_json()), 200);
        }),
      ),
      'shop-1',
    );
    await api.send('المنتجات', replyId: 'm:cats');
    expect(jsonDecode(sent.single.body), {'shopId': 'shop-1', 'text': 'المنتجات', 'replyId': 'm:cats'});
  });
}
