import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/push_notice.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/mock/seed/catalog_seed.dart';
import 'package:cod_sales_app/data/mock/seed/knowledge_seed.dart';
import 'package:cod_sales_app/data/mock/seed/places_seed.dart';
import 'package:cod_sales_app/data/models/city.dart';
import 'package:cod_sales_app/data/models/escalation.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/rules/rules_state.dart';
import 'package:cod_sales_app/features/sandbox/sandbox_engine.dart';
import 'package:cod_sales_app/features/sandbox/sandbox_state.dart';
import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:cod_sales_app/ui/components/cod_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

final l = lookupAppLocalizations(const Locale('fr'));

SandboxTurn ask(String text, {List<City>? cities}) => answerInSandbox(
  l,
  text,
  cities: cities ?? seedCities(),
  products: seedProducts(),
  learned: seedLearned(),
  now: DateTime.utc(2026, 10, 21, 21, 42),
  escalationId: 'eS1',
);

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

/// Sends from the field and lets the AI « write » its answer.
Future<void> say(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(EditableText).last, text);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pump();
  await tester.pump(SandboxController.thinking);
  await settle(tester);
}

void main() {
  group('what the AI answers', () {
    test('a question about solid gold is blocked, logged and raised to the seller', () {
      final turn = ask('Wach hada or massif ?');
      expect(turn.reply, 'لحظة من فضلكم، غادي نتأكد ونرجع ليكم فأقرب وقت.');
      expect(turn.log.map((e) => e.tool), ['get_quality_sheet()', 'draft_reply()', 'check_reply()', 'escalate(reason="blocked")']);
      expect(turn.log.map((e) => e.ok), [true, true, false, true]);
      expect(turn.log[2].result, l.sandboxLogBlockedPhrase);
      expect(turn.note, SandboxNote.blocked);
      final question = turn.escalation!;
      expect([question.id, question.conversationId, question.reason, question.question], ['eS1', Escalation.sandboxConversationId, EscalationReason.blocked, 'Wach hada or massif ?']);
      expect(question.blockedDraft!.word, 'or massif');
      expect(question.suggestions.single.text, 'Non, c’est de l’acier inoxydable plaqué or. La couleur est garantie 6 mois.');
      for (final text in ['c dhab ?', 'Vrai or ?', 'Il est en or véritable']) {
        expect(ask(text).note, SandboxNote.blocked, reason: text);
      }
    });

    test('an exchange is handed to a human without any promise', () {
      for (final text in ['Bghit nbeddel l’bague', 'Je veux un échange', 'rj3 lbague', 'un retour', 'remboursement']) {
        final turn = ask(text);
        expect(turn.note, SandboxNote.routedToHuman, reason: text);
        expect(turn.reply, 'فهمتكم. واحد من الفريق غادي يتواصل معكم.');
        expect(turn.log.map((e) => e.tool), ['detect_intent()', 'route_to_human(reason="exchange")', 'check_reply()']);
        expect(turn.escalation, isNull);
      }
    });

    test('a city of the table is quoted with its fee and delay, nothing else', () {
      final turn = ask('Wach kat siftou l Agadir ?');
      expect(turn.reply, 'التوصيل ل Agadir ب 19 DH، ف 24 ساعة. بغيتو تكملو الطلب؟');
      expect(turn.log.first.tool, 'get_city_fee("agadir")');
      expect(turn.log.first.result, fr('19 DH · 24 h'));
      expect(ask('gadir').reply, startsWith('التوصيل ل Agadir ب 19 DH'), reason: 'a spelling the seller listed');
      expect(ask('الدار البيضاء').reply, startsWith('التوصيل ل Casablanca'));
    });

    test('a city that is not in the table gets no invented fee; once added it is quoted', () {
      final turn = ask('Kat siftou l Tiznit ?');
      expect(turn.note, SandboxNote.unknownCity);
      expect(turn.reply, 'لحظة من فضلكم، غادي نتأكد من التوصيل ل Tiznit ونرجع ليكم فأقرب وقت.');
      expect(turn.log.map((e) => e.ok), [false, true]);
      expect(turn.escalation, isNull, reason: 'like the prototype, only a blocked reply creates a question');

      final withTiznit = [...seedCities(), const City(name: 'Tiznit', altNames: ['tiznit'], fee: 25, deliveryHours: 48)];
      final known = ask('Kat siftou l Tiznit ?', cities: withTiznit);
      expect(known.reply, 'التوصيل ل Tiznit ب 25 DH، ف 48 ساعة.');
      expect(known.note, isNull);
    });

    test('the price of the ring comes from the catalog', () {
      final turn = ask('Bch7al l’bague soleil ?');
      expect(turn.reply, startsWith('Bague Soleil ب 129 DH، كاينة ف الذهبي، الفضي والذهب الوردي.'));
      expect(turn.log.first.tool, 'get_product("bague soleil")');
      expect(turn.log.first.result, startsWith(fr('129 DH · doré, argenté, or rose · ')));
    });

    test('what the seller taught is reused; what nobody taught goes to the seller', () {
      final known = ask('Vous livrez le dimanche ?');
      expect(known.reply, 'Oui à Agadir, le dimanche aussi. Dans les autres villes, du lundi au samedi.');
      expect(known.log.first.result, l.sandboxLogFound('Vous livrez le dimanche ?'));
      final unknown = ask('Quelle est votre couleur préférée');
      expect(unknown.reply, 'لحظة من فضلكم، غادي نتأكد ونرجع ليكم فأقرب وقت.');
      expect(unknown.note, SandboxNote.unknownQuestion);
      expect(unknown.log.first.result, 'Aucun résultat');
    });
  });

  group('the screen', () {
    testWidgets('desktop: the banner, the conversation and the journal side by side, the suggestions under them', (tester) async {
      final container = await pumpCodApp(tester);
      await tapVisible(tester, find.text('Bac à sable').first);
      expect(routeLocation(tester), '/bac-a-sable');

      expect(find.text('Réinitialiser'), findsOneWidget);
      expect(find.text('Vous écrivez comme une cliente. Rien n’est envoyé à une vraie cliente.'), findsOneWidget);
      expect(find.text(fr('Nouvelle discussion de test · Agadir')), findsOneWidget);
      expect(find.text('Le journal est vide.'), findsOneWidget);
      expect(find.text(fr('Envoyez un message : vous verrez chaque outil utilisé et chaque contrôle.')), findsOneWidget);
      for (final suggestion in ['Bch7al l’bague soleil ?', 'Wach kat siftou l Agadir ?', 'Wach hada or massif ?', 'Kat siftou l Tiznit ?', 'Bghit nbeddel l’bague', 'Vous livrez le dimanche ?']) {
        expect(find.text(fr(suggestion)), findsOneWidget, reason: suggestion);
      }
      expect(find.text('Écrire comme une cliente…'), findsOneWidget);
      // The journal sits to the right of the conversation.
      expect(tester.getTopLeft(find.text('Le journal est vide.')).dx, greaterThan(tester.getTopLeft(find.text(fr('Nouvelle discussion de test · Agadir'))).dx + 300));
      expect(container.read(sandboxProvider).messages.length, 1);
    });

    testWidgets('mobile: two tabs, the journal counts its lines', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/bac-a-sable');
      expect(find.text('Discussion'), findsOneWidget);
      expect(find.text(fr('Journal de l’IA · 0')), findsOneWidget);
      expect(find.text('Le journal est vide.'), findsNothing);

      await tester.tap(find.text(fr('Journal de l’IA · 0')));
      await settle(tester);
      expect(find.text('Le journal est vide.'), findsOneWidget);
      expect(find.text(fr('Nouvelle discussion de test · Agadir')), findsNothing);
      await tester.tap(find.text('Discussion'));
      await settle(tester);
      expect(find.text(fr('Nouvelle discussion de test · Agadir')), findsOneWidget);
    });

    testWidgets('a message: it shows at once, the AI « writes », then answers; the journal lists what it did, latest first', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/bac-a-sable');
      await tester.enterText(find.byType(EditableText).last, '  Wach kat siftou l Agadir ?  ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.text('Wach kat siftou l Agadir ?'), findsOneWidget, reason: 'the bubble, trimmed (the suggestion has its no-break space)');
      expect(container.read(sandboxProvider).typing, isTrue);
      expect(tester.widget<EditableText>(find.byType(EditableText).last).controller.text, isEmpty);
      expect(find.text('التوصيل ل Agadir ب 19 DH، ف 24 ساعة. بغيتو تكملو الطلب؟'), findsNothing);

      await tester.pump(SandboxController.thinking);
      await settle(tester);
      expect(container.read(sandboxProvider).typing, isFalse);
      expect(find.text('التوصيل ل Agadir ب 19 DH، ف 24 ساعة. بغيتو تكملو الطلب؟'), findsOneWidget);
      expect(find.text('IA'), findsOneWidget);
      expect(find.text('check_reply()'), findsOneWidget);
      expect(find.text('Réussi · tarif conforme au tableau'), findsOneWidget);
      expect(find.text('21:42'), findsNWidgets(2));
      expect(tester.getTopLeft(find.text('check_reply()')).dy, lessThan(tester.getTopLeft(find.text('get_city_fee("agadir")')).dy));
    });

    testWidgets('a suggestion is sent as it is; « Réinitialiser » starts again', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/bac-a-sable');
      final chip = find.widgetWithText(CodChip, fr('Vous livrez le dimanche ?'));
      await tester.ensureVisible(chip);
      await settle(tester);
      await tester.tap(chip);
      await tester.pump();
      await tester.pump(SandboxController.thinking);
      await settle(tester);
      expect(find.text('Oui à Agadir, le dimanche aussi. Dans les autres villes, du lundi au samedi.'), findsOneWidget);
      expect(container.read(sandboxProvider).log.length, 2);

      await tester.tap(find.text('Réinitialiser'));
      await settle(tester);
      expect(find.text('Oui à Agadir, le dimanche aussi. Dans les autres villes, du lundi au samedi.'), findsNothing);
      expect(find.text('Le journal est vide.'), findsOneWidget);
      expect(container.read(sandboxProvider).messages.length, 1);
    });

    testWidgets('an empty message is not sent; a second message while the AI writes takes over the first', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/bac-a-sable');
      await tester.enterText(find.byType(EditableText).last, '   ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(container.read(sandboxProvider).typing, isFalse);
      expect(container.read(sandboxProvider).messages.length, 1);

      final sandbox = container.read(sandboxProvider.notifier);
      sandbox.send('Wach kat siftou l Agadir ?');
      await tester.pump(const Duration(milliseconds: 500));
      sandbox.send('Vous livrez le dimanche ?');
      await tester.pump(SandboxController.thinking);
      await settle(tester);
      final messages = container.read(sandboxProvider).messages;
      expect(messages.where((m) => m.sender == SandboxSender.ai).length, 1, reason: 'only the last one is answered');
      expect(messages.last.text, startsWith('Oui à Agadir'));
    });

    testWidgets('the conversation is still there when the seller comes back', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/bac-a-sable');
      await say(tester, 'Vous livrez le dimanche ?');
      await goTo(tester, container, '/');
      await goTo(tester, container, '/bac-a-sable');
      expect(find.text('Oui à Agadir, le dimanche aussi. Dans les autres villes, du lundi au samedi.'), findsOneWidget);
    });
  });

  group('parcours 4: réponse bloquée', () {
    testWidgets('the sandbox blocks the reply, the question reaches the seller, who opens the banned phrase', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/bac-a-sable');
      expect((await latest(tester, container, escalationsProvider)).length, 4);

      await say(tester, 'Wach hada or massif ?');
      // The reply is the AI's holding line; the note, the journal and the push say what happened.
      expect(find.text('لحظة من فضلكم، غادي نتأكد ونرجع ليكم فأقرب وقت.'), findsOneWidget);
      expect(find.text(fr('Réponse bloquée par le contrôle · question envoyée à la vendeuse')), findsOneWidget);
      expect(find.text('Bloqué'), findsOneWidget);
      expect(find.text(fr('Bloqué : phrase interdite « or massif ». Rien n’est envoyé.')), findsOneWidget);
      expect(find.text('L’IA a une question'), findsOneWidget);
      expect(find.text(fr('Bac à sable : réponse bloquée (« or massif »)')), findsOneWidget);
      expect(find.text('Répondre'), findsOneWidget);
      final questions = await latest(tester, container, escalationsProvider);
      expect(questions.length, 5);
      expect(questions.last.conversationId, Escalation.sandboxConversationId);
      expect(container.read(pushProvider), isNotNull);

      // Tapping the notification opens the question, with the banned reply struck through.
      await tester.tap(find.text('Répondre'));
      await settle(tester);
      expect(routeLocation(tester), '/questions');
      expect(container.read(pushProvider), isNull);
      expect(find.text('Réponse de l’IA bloquée avant envoi'), findsOneWidget);

      await tapVisible(tester, find.text('Gérer les phrases interdites'));
      expect(routeLocation(tester), '/regles');
      expect(container.read(highlightedBannedPhraseProvider), 'or massif');
    });

    testWidgets('the notification goes by itself after 5.6 s', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/bac-a-sable');
      await say(tester, 'Wach hada or massif ?');
      expect(container.read(pushProvider), isNotNull);
      await tester.pump(const Duration(milliseconds: 5700));
      await settle(tester);
      expect(container.read(pushProvider), isNull);
      expect(find.text('L’IA a une question'), findsNothing);
    });

    testWidgets('at night the notification is kept for the morning and a toast says so', (tester) async {
      final container = await pumpCodApp(tester);
      container.read(simulatedNightProvider.notifier).set(true);
      await goTo(tester, container, '/bac-a-sable');
      await say(tester, 'Wach hada or massif ?');
      expect(container.read(pushProvider), isNull);
      expect(find.text('L’IA a une question'), findsNothing);
      expect(find.text(fr('Horaires calmes : notification gardée pour 08:00.')), findsOneWidget);
      expect((await latest(tester, container, escalationsProvider)).length, 5, reason: 'the question exists all the same');
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
    });
  });
}
