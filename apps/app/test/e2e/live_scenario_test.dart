// The whole chain, with the real code of the app: Supabase session and realtime, the repositories, the API, the agent
// (scripted model, fake Meta), the database.
//
//   customer writes (WhatsApp webhook) → shows up live in the conversation → the AI answers → an order « À valider » →
//   the seller validates it and takes it back → the AI asks a question → the seller answers and keeps it for everyone →
//   the next turn uses it → the seller changes a delivery fee → the next turn quotes the new fee.
//
// Needs `npx supabase start` + `npx supabase db reset` (the scenario changes the demo shop: reset again afterwards) and
// `npm install` in apps/api. Starts the API itself. Not part of the default run:
//
//   flutter test --dart-define=E2E=true test/e2e
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cod_sales_app/app/config.dart';
import 'package:cod_sales_app/data/api/api_client.dart';
import 'package:cod_sales_app/data/models/conversation.dart';
import 'package:cod_sales_app/data/models/escalation.dart';
import 'package:cod_sales_app/data/models/message.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/data/repositories/escalation_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_catalog_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_conversation_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_escalation_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_order_repository.dart';
import 'package:cod_sales_app/data/supabase/supabase_places_repositories.dart';
import 'package:cod_sales_app/data/supabase/supabase_shop_repositories.dart';
import 'package:cod_sales_app/data/supabase/supabase_support.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

const _enabled = bool.fromEnvironment('E2E');
const _customer = '212611002299';

void main() {
  test(
    'from the customer\'s message to the seller\'s validation, answer and settings',
    skip: _enabled ? null : 'end-to-end scenario: run with --dart-define=E2E=true',
    timeout: const Timeout(Duration(minutes: 5)),
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      HttpOverrides.global = null;
      final apiDir = Directory('${Directory.current.path}/../api').absolute.path;
      final portFile = File('${Directory.systemTemp.path}/cod-e2e-${DateTime.now().microsecondsSinceEpoch}.port');
      final server = await Process.start(
        'node',
        ['node_modules/vitest/vitest.mjs', 'run', 'test/e2e/e2e-server.test.ts'],
        workingDirectory: apiDir,
        environment: {...Platform.environment, 'E2E_SERVER': '1', 'E2E_PORT_FILE': portFile.path},
      );
      final output = StringBuffer();
      server.stdout.transform(utf8.decoder).listen(output.write);
      server.stderr.transform(utf8.decoder).listen(output.write);
      addTearDown(() async {
        server.kill();
        await server.exitCode.timeout(const Duration(seconds: 10), onTimeout: () => -1);
        if (portFile.existsSync()) portFile.deleteSync();
      });

      Future<void> until(String what, FutureOr<bool> Function() condition, {Duration timeout = const Duration(seconds: 45), String Function()? detail}) async {
        final deadline = DateTime.now().add(timeout);
        while (!await condition()) {
          if (DateTime.now().isAfter(deadline)) fail('Timed out waiting for: $what${detail == null ? '' : '\n${detail()}'}\n--- server output ---\n$output');
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }

      await until('the API to start', () => portFile.existsSync() && portFile.readAsStringSync().isNotEmpty, timeout: const Duration(seconds: 90));
      final base = 'http://127.0.0.1:${portFile.readAsStringSync()}';

      Future<Map<String, dynamic>> control(String method, String path, [Object? body]) async {
        final request = http.Request(method, Uri.parse('$base/__e2e$path'))..headers['content-type'] = 'application/json';
        if (body != null) request.body = jsonEncode(body);
        final response = await http.Response.fromStream(await request.send());
        expect(response.statusCode, lessThan(300), reason: response.body);
        return jsonDecode(response.body) as Map<String, dynamic>;
      }

      Future<void> script(List<Map<String, dynamic>> replies) => control('POST', '/script', replies);
      // WhatsApp dates a customer's message to the second, and the thread is ordered by date: a customer who answers within the
      // second of the shop's message would be placed before it. A real customer takes longer than that to read and type.
      Future<void> customerWrites(String text) async {
        await Future<void>.delayed(const Duration(milliseconds: 1300));
        await control('POST', '/customer', {'from': _customer, 'text': text});
      }
      Map<String, dynamic> usage() => {'input': 3000, 'cached': 0, 'output': 30};
      Map<String, dynamic> say(String text) => {'text': text, 'usage': usage()};
      Map<String, dynamic> call(String name, Map<String, dynamic> input) => {
        'toolCalls': [
          {'name': name, 'input': input},
        ],
        'usage': usage(),
      };
      Future<List<dynamic>> sentToMeta() async => (await control('GET', '/state'))['sent'] as List<dynamic>;

      // -- The seller signs in, exactly as the app does ---------------------------------------------------------------
      final config = AppConfig.fromEnvironment();
      final client = SupabaseClient(config.supabaseUrl, config.supabasePublishableKey);
      addTearDown(client.dispose);
      await client.auth.signInWithPassword(email: 'salma@boutique.ma', password: 'motdepasse');
      final membership = await client.from('shop_members').select('shop_id').eq('user_id', client.auth.currentUser!.id).single();
      final scope = ShopScope(client: client, shopId: membership['shop_id'] as String);
      final api = ApiClient(baseUrl: base, accessToken: () => client.auth.currentSession?.accessToken);
      DateTime now() => DateTime.now().toUtc();

      final conversations = SupabaseConversationRepository(scope, api);
      final orders = SupabaseOrderRepository(scope, api);
      final escalations = SupabaseEscalationRepository(scope, api);
      final cities = SupabaseCityRepository(scope, now);
      final knowledge = SupabaseKnowledgeRepository(scope, now);
      final catalog = SupabaseCatalogRepository(scope, now);

      // What the screens would show, kept up to date by the realtime streams.
      var conversationList = <Conversation>[];
      var orderList = <Order>[];
      var questionList = <Escalation>[];
      var learnedList = <dynamic>[];
      final subscriptions = [
        conversations.watchConversations().listen((v) => conversationList = v),
        orders.watchOrders().listen((v) => orderList = v),
        escalations.watchEscalations().listen((v) => questionList = v),
        knowledge.watchLearned().listen((v) => learnedList = v),
      ];
      addTearDown(() async {
        for (final s in subscriptions) {
          await s.cancel();
        }
      });
      List<Message> thread(String id) => conversationList.where((c) => c.id == id).firstOrNull?.messages ?? const [];
      bool aiSaid(String id, String text) => thread(id).any((m) => m is TextMessage && m.sender == MessageSender.ai && m.text == text);
      Conversation? theirs() => conversationList.where((c) => c.messages.any((m) => m is TextMessage && m.sender == MessageSender.customer)).where((c) => c.messages.any((m) => m is TextMessage && m.text.startsWith('Bonjour, quel est le prix'))).firstOrNull;

      final variantRow = await client.from('variants').select('id, stock, products!inner(name)').eq('products.name', 'Bague Soleil').eq('option1', 'Doré').eq('option2', '54').single();
      final variant = 'v_${(variantRow['id'] as String).substring(0, 8)}';
      Future<int> stock() async => (await client.from('variants').select('stock').eq('id', variantRow['id'] as String).single())['stock'] as int;
      final stockAtStart = await stock();

      // -- 1. The customer asks a price: it appears live, and the AI answers ------------------------------------------
      await script([say('La Bague Soleil coûte 129 DH.')]);
      await customerWrites('Bonjour, quel est le prix de la Bague Soleil ?');
      await until('the customer\'s message in the conversation, live', () => theirs() != null);
      final conversationId = theirs()!.id;
      await until('the AI\'s answer in the conversation', () => aiSaid(conversationId, 'La Bague Soleil coûte 129 DH.'));
      await until('the answer to reach the fake Meta', () async => (await sentToMeta()).any((b) => (b as Map)['text']?['body'] == 'La Bague Soleil coûte 129 DH.'));
      expect(conversationList.first.id, conversationId, reason: 'the newest conversation is on top of the list');

      // -- 2. She orders: an order « À valider » arrives --------------------------------------------------------------
      await script([
        call('upsert_order_draft', {
          'items': [
            {'variant': variant, 'quantity': 1},
          ],
          'recipient_name': 'Salima Test',
          'recipient_phone': '0662481973',
          'city_text': 'Agadir',
          'address': 'Hay Salam, n° 14',
        }),
        call('request_confirmation', {'question': 'Confirmez-vous la commande ?'}),
        say('Voici votre récapitulatif.'),
      ]);
      await customerWrites('Je prends la Bague Soleil dorée en 54. Salima Test, 0662481973, Hay Salam n° 14, Agadir.');
      await until('the order summary in the conversation', () => thread(conversationId).any((m) => m is RecapMessage));
      await script([
        call('confirm_order', {}),
        say('Merci beaucoup ! Votre commande est enregistrée, la boutique vous contactera pour confirmer la livraison.'),
      ]);
      await customerWrites('Oui, je confirme.');
      await until('the order « À valider »', () => orderList.any((o) => o.status == OrderStatus.toValidate && o.total == 148), detail: () => 'orders seen: ${orderList.length}, newest: ${orderList.take(3).map((o) => '#${o.id} ${o.status.name} ${o.total}').join(', ')}');
      final order = orderList.firstWhere((o) => o.status == OrderStatus.toValidate && o.total == 148);
      expect(order.items.single.variantLabel, 'Doré · 54');
      await until('the « order created » line in the conversation', () => thread(conversationId).whereType<SystemMessage>().any((m) => m.event == SystemEvent.orderCreated));

      // -- 3. The seller validates, takes it back, validates again ----------------------------------------------------
      await orders.validate(order.id);
      await until('the order « Confirmée » everywhere', () => orderList.firstWhere((o) => o.id == order.id).status == OrderStatus.confirmed);
      expect(await stock(), stockAtStart - 1, reason: 'the stock goes down when the order is validated');
      await until('the confirmation in the conversation (a plain text: her 24-hour window is open)', () => thread(conversationId).any((m) => m is TextMessage && !m.template && m.text.contains('confirmée')));
      await orders.undoValidation(order.id);
      await until('the order back to « À valider »', () => orderList.firstWhere((o) => o.id == order.id).status == OrderStatus.toValidate);
      expect(await stock(), stockAtStart, reason: 'taking the validation back gives the stock back');
      await orders.validate(order.id);
      await until('the order « Confirmée » again', () => orderList.firstWhere((o) => o.id == order.id).status == OrderStatus.confirmed);
      await until('the confirmation (plain text, inside her 24-hour window) to reach the fake Meta', () async => (await sentToMeta()).any((b) => (b as Map)['type'] == 'text' && ('${b['text']?['body']}').contains('confirmée')));
      await expectLater(orders.validate(99999), throwsA(isA<ApiException>()), reason: 'an unknown order is refused before it reaches the API');

      // -- 4. The AI does not know: the seller answers, and the answer is kept for everyone ---------------------------
      await script([
        call('escalate', {'reason': 'unknown', 'customer_words': 'Vous livrez le dimanche ?', 'question_fr': 'Livrez-vous le dimanche ?'}),
        say('Un instant, je vérifie et je reviens vers vous.'),
      ]);
      await customerWrites('Vous livrez le dimanche ?');
      await until('the question for the seller', () => questionList.any((q) => q.questionFr == 'Livrez-vous le dimanche ?'));
      final question = questionList.firstWhere((q) => q.questionFr == 'Livrez-vous le dimanche ?');
      const answer = 'Oui, nous livrons le dimanche à Agadir.';
      final outcome = await escalations.answer(EscalationAnswer(escalationId: question.id, text: answer, scope: AnswerScope.general));
      expect(outcome.learnedId, isNotNull);
      await until('the question to leave the queue', () => !questionList.any((q) => q.id == question.id));
      await until('the answer sent to the customer', () => thread(conversationId).any((m) => m is TextMessage && m.relayed && m.text == answer));
      await until('the answer in « Ce que l\'IA a appris »', () => learnedList.any((a) => (a as dynamic).answer == answer));
      await until('the answer to reach the fake Meta', () async => (await sentToMeta()).any((b) => (b as Map)['text']?['body'] == answer));

      // -- 5. The next turn uses what was learned ----------------------------------------------------------------------
      await until('the answer to be turned into a vector by a job', () async => (await control('GET', '/state'))['unembedded'] == 0);
      await script([say(answer)]);
      await customerWrites('Livrez-vous le dimanche à Agadir ?');
      await until('the model to be asked again', () async => (await control('GET', '/state'))['repliesLeft'] == 0);
      final prompts = ((await control('GET', '/state'))['agentPrompts'] as List).cast<String>();
      expect(prompts.any((p) => p.contains('Réponses déjà validées par la vendeuse') && p.contains('Oui, nous livrons le dimanche à Agadir.')), isTrue, reason: 'the learned answer reaches the next prompt');

      // -- 6. The seller changes a delivery fee: the AI quotes the new one --------------------------------------------
      await cities.setFee('Agadir', 25);
      await script([call('get_delivery_fee', {'city_text': 'Agadir'}), say('La livraison à Agadir coûte 25 DH, en 24 h.')]);
      await customerWrites('Quel est le tarif de livraison à Agadir ?');
      await until('the AI\'s answer with the new fee', () => aiSaid(conversationId, 'La livraison à Agadir coûte 25 DH, en 24 h.'));
      final feePrompts = ((await control('GET', '/state'))['agentPrompts'] as List).cast<String>();
      expect(feePrompts.any((p) => RegExp(r'feeDh\\*"?:25').hasMatch(p)), isTrue, reason: 'the new fee reaches the model through the tool');

      // And what the catalog shows is what the database holds.
      expect((await firstOf(catalog.watchProducts())).firstWhere((p) => p.name == 'Bague Soleil').variants.length, greaterThan(0));
    },
  );
}

Future<T> firstOf<T>(Stream<T> stream) => stream.first.timeout(const Duration(seconds: 15));
