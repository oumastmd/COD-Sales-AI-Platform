import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/models/escalation.dart';
import 'package:cod_sales_app/data/models/message.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/data/repositories/escalation_repository.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/learned/learned_state.dart';
import 'package:cod_sales_app/features/rules/rules_state.dart';
import 'package:cod_sales_app/ui/components/cod_list_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

void main() {
  testWidgets('the queue: position, dots, previous and next', (tester) async {
    final semantics = tester.ensureSemantics();
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/questions');
    expect(find.text('Question 1 sur 4'), findsOneWidget);
    expect(find.text('4 en attente'), findsOneWidget);
    expect(find.text('Réclamation'), findsWidgets);
    expect(find.text('Sanaa Tazi'), findsOneWidget);
    expect(
      find.text('Cette demande reste aussi dans « À traiter par un humain ».'.replaceAll(' »', ' »').replaceAll('« ', '« ')),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsLabel('Question suivante'));
    await settle(tester);
    expect(find.text('Question 2 sur 4'), findsOneWidget);
    expect(find.text('Imane Rachidi'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Question précédente'));
    await settle(tester);
    expect(find.text('Question 1 sur 4'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('under her words, the question as the AI wrote it for the seller: no translation of what the customer wrote', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/questions?id=e2');
    expect(find.text('«\u00A0Wach kat siftou l Tiznit ?\u00A0»'), findsOneWidget);
    expect(find.text('Vous livrez à Tiznit ?'), findsOneWidget);
  });

  testWidgets('an address with an id opens that question; a conversation opens its own', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/questions?id=e3');
    expect(find.text('Question 3 sur 4'), findsOneWidget);
    expect(find.text('Hajar Mansouri'), findsOneWidget);

    await goTo(tester, container, '/conversations/c3');
    await tester.tap(find.text('Répondre'));
    await settle(tester);
    expect(routeLocation(tester), '/questions');
    expect(find.text('Question 4 sur 4'), findsOneWidget);
    expect(find.text('Nora Amrani'), findsOneWidget);
  });

  testWidgets('a blocked reply shows the banned phrase struck through and leads to the rules', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/questions?id=e3');
    expect(find.text('Réponse de l’IA bloquée avant envoi'), findsOneWidget);
    expect(find.textContaining('or massif', findRichText: true), findsWidgets);
    expect(find.textContaining('La cliente n’a rien reçu de faux'), findsOneWidget);

    await tapVisible(tester, find.text('Gérer les phrases interdites'));
    expect(routeLocation(tester), '/regles');
    expect(container.read(highlightedBannedPhraseProvider), 'or massif');
  });

  group('parcours 1: question de l’IA', () {
    testWidgets('answer with a suggestion, keep it for all customers, find it in the conversation and in what the AI learned', (
      tester,
    ) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/questions?id=e1');
      expect(find.text('Question 4 sur 4'), findsOneWidget);
      expect(find.text('CE QUE LA CLIENTE RECEVRA'), findsNothing);

      await tapVisible(tester, find.text('Pas de gravure, mais nous pouvons ajouter une petite carte avec le prénom.'));
      expect(find.text('CE QUE LA CLIENTE RECEVRA'), findsOneWidget);
      expect(
        find.text('ما كاينش النقش دابا، ولكن نقدرو نزيدو بطاقة صغيرة فيها السمية، مجانا.'),
        findsOneWidget,
      );
      expect(find.text('Adapté par l’IA à la langue et au ton de la cliente.'), findsOneWidget);
      // « Retenir pour toutes les clientes » is proposed.
      expect(find.textContaining('La réponse ira dans'), findsOneWidget);

      await tester.tap(find.text('Envoyer à la cliente'));
      await settle(tester);
      expect(find.text('Réponse envoyée. L’IA la retient pour toutes les clientes.'), findsOneWidget);
      expect(find.text('Voir'), findsOneWidget);
      expect(find.text('Question 3 sur 3'), findsOneWidget);

      // The answer is in the conversation, adapted to the customer…
      final conversation = (await latest(tester, container, conversationsProvider)).firstWhere((c) => c.id == 'c3');
      final reply = conversation.messages.last as TextMessage;
      expect(reply.relayed, isTrue);
      expect(reply.text, 'ما كاينش النقش دابا، ولكن نقدرو نزيدو بطاقة صغيرة فيها السمية، مجانا.');
      // …and in « Ce que l’IA a appris », first.
      final learned = (await latest(tester, container, learnedProvider));
      expect(learned.first.question, 'Vous pouvez graver un prénom sur la bague ?');
      expect(learned.first.id, container.read(lastLearnedIdProvider));
    });

    testWidgets('a particular case is sent but not kept', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/questions?id=e1');
      await tapVisible(tester, find.text('Cas particulier'));
      expect(find.textContaining('L’IA ne la réutilisera pas'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Oui, une carte est offerte.');
      await settle(tester);
      await tester.tap(find.text('Envoyer à la cliente'));
      await settle(tester);
      expect(find.text('Réponse envoyée à la cliente.'), findsOneWidget);
      expect(((await latest(tester, container, learnedProvider))).length, 7);
    });

    testWidgets('an empty answer is refused', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/questions');
      await tester.tap(find.text('Envoyer à la cliente'));
      await settle(tester);
      expect(find.text('Écrivez une réponse ou choisissez une suggestion.'), findsOneWidget);
      expect(find.text('Question 1 sur 4'), findsOneWidget);
    });

    testWidgets('« Voir » in the toast opens the conversation', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/questions?id=e1');
      await tapVisible(tester, find.text('Nous ne faisons pas de gravure pour le moment, désolée.'));
      await tester.tap(find.text('Envoyer à la cliente'));
      await settle(tester);
      await tester.tap(find.text('Voir'));
      await settle(tester);
      expect(routeLocation(tester), '/conversations/c3');
    });
  });

  group('parcours 3: ville inconnue', () {
    testWidgets('the fee and delay typed in the card add the city to the delivery table', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/questions?id=e2');
      expect(find.text('Tiznit n’est pas dans votre tableau des villes.'), findsOneWidget);
      expect(find.text('Ajouter Tiznit et répondre'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), '30');
      await tester.enterText(find.byType(TextField).last, 'Oui, nous livrons à Tiznit en 48 h, pour 30 DH.');
      await settle(tester);
      await tester.tap(find.text('Ajouter Tiznit et répondre'));
      await settle(tester);
      expect(find.textContaining('Tiznit ajoutée aux villes.'), findsOneWidget);

      final cities = (await latest(tester, container, citiesProvider));
      expect(cities.length, 7);
      expect([cities.last.name, cities.last.fee, cities.last.deliveryHours, cities.last.isNew], ['Tiznit', 30, 48, true]);
    });

    testWidgets('switching the addition off sends the answer without touching the table', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/questions?id=e2');
      await tapVisible(tester, find.text('Ajouter Tiznit au tableau des villes en envoyant'));
      expect(find.text('Envoyer à la cliente'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Oui.');
      await settle(tester);
      await tester.tap(find.text('Envoyer à la cliente'));
      await settle(tester);
      expect(((await latest(tester, container, citiesProvider))).length, 6);
    });
  });

  group('states', () {
    testWidgets('empty once everything is answered, with the way to what the AI learned', (tester) async {
      final container = await pumpCodApp(tester);
      for (var i = 0; i < 4; i++) {
        final next = (await latest(tester, container, escalationsProvider)).first;
        await container
            .read(escalationRepositoryProvider)
            .answer(EscalationAnswer(escalationId: next.id, text: 'Oui.', scope: AnswerScope.particular));
      }
      await goTo(tester, container, '/questions');
      expect(find.text('Aucune question en attente.'), findsOneWidget);
      expect(find.text('Envoyer à la cliente'), findsNothing);
      await tester.tap(find.text('Voir ce que l’IA a appris'));
      await settle(tester);
      expect(routeLocation(tester), '/appris');
    });

    testWidgets('loading, error and forced empty', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/questions');
      final display = container.read(listDisplayProvider.notifier);
      display.set(ListDisplay.loading);
      await settle(tester);
      expect(find.text('Question 1 sur 4'), findsNothing);
      display.set(ListDisplay.error);
      await settle(tester);
      expect(find.text('Impossible de charger les questions.'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await settle(tester);
      expect(find.text('Question 1 sur 4'), findsOneWidget);
      display.set(ListDisplay.empty);
      await settle(tester);
      expect(find.text('Aucune question en attente.'), findsOneWidget);
    });
  });

  testWidgets('mobile: the answer button stays under the card', (tester) async {
    final container = await pumpCodApp(tester, size: mobileSize);
    await goTo(tester, container, '/questions');
    expect(find.text('Envoyer à la cliente'), findsOneWidget);
    expect(tester.getBottomLeft(find.text('Envoyer à la cliente')).dy, greaterThan(780));
  });
}
