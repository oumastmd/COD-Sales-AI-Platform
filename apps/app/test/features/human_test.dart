import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/models/conversation.dart';
import 'package:cod_sales_app/data/models/message.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/human/human_card.dart';
import 'package:cod_sales_app/features/human/human_state.dart';
import 'package:cod_sales_app/ui/components/cod_chip.dart';
import 'package:cod_sales_app/ui/components/cod_list_state.dart';
import 'package:cod_sales_app/ui/components/cod_states.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

Future<void> waitForToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await settle(tester);
}

Future<Conversation> conversationOf(WidgetTester tester, ProviderContainer container, String id) async =>
    (await latest(tester, container, conversationsProvider)).firstWhere((c) => c.id == id);

Finder get cards => find.byType(HumanCard);
Finder inCard(int index, Finder finder) => find.descendant(of: cards.at(index), matching: finder);

/// `Toutes 3`: the chips with their counts.
List<(String, int?)> chips(WidgetTester tester) =>
    tester.widgetList<CodChip>(find.byType(CodChip)).map((chip) => (chip.label, chip.count)).toList();

void main() {
  group('the page', () {
    testWidgets('desktop: the filters with their counts, the rule, and one card per request', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/a-traiter');
      expect(chips(tester), [('Toutes', 3), ('Réclamations', 1), ('Échanges', 1), ('Retours', 1)]);
      expect(find.text(fr('L’IA ne promet jamais d’échange ni de remboursement : elle vous transmet la demande.')), findsOneWidget);
      expect(cards, findsNWidgets(3));

      expect(inCard(0, find.text('Réclamation')), findsOneWidget);
      expect(inCard(0, find.text('#1027')), findsOneWidget);
      expect(inCard(0, find.text(fr('il y a 2 h'))), findsOneWidget);
      expect(inCard(0, find.text('Sanaa Tazi')), findsOneWidget);
      expect(inCard(0, find.text('Rabat · +212 667 15 63 28')), findsOneWidget);
      expect(inCard(0, find.text('Bracelet reçu cassé. Sanaa attend une solution.')), findsOneWidget);
      expect(inCard(0, find.text(fr('L’IA a répondu : « Sm7ili bzzaf 3la hadchi. Wa7ed men l’équipe ghadi ytwasel m3ak. »'))), findsOneWidget);
      expect(inCard(1, find.text('Échange')), findsOneWidget);
      expect(inCard(1, find.text(fr('il y a 3 h'))), findsOneWidget);
      expect(inCard(2, find.text('Retour')), findsOneWidget);
      expect(inCard(2, find.text('#1028')), findsOneWidget);
      expect(find.text('Prendre la main'), findsNWidgets(3));
      expect(find.text('Voir la commande'), findsNWidgets(3));
      expect(find.text('Marquer comme traité'), findsNWidgets(3));
    });

    testWidgets('mobile: the cards follow each other, the buttons wrap', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/a-traiter');
      expect(cards, findsNWidgets(3));
      expect(tester.getTopLeft(cards.at(1)).dy, greaterThan(tester.getBottomLeft(cards.at(0)).dy));
      final first = tester.getTopLeft(inCard(0, find.text('Prendre la main')));
      final third = tester.getTopLeft(inCard(0, find.text('Marquer comme traité')));
      expect(third.dy, greaterThan(first.dy));
    });

    testWidgets('loading, empty and error states', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/a-traiter');
      container.read(listDisplayProvider.notifier).set(ListDisplay.loading);
      await settle(tester);
      expect(find.byType(CodSkeleton), findsNWidgets(2));
      expect(cards, findsNothing);

      container.read(listDisplayProvider.notifier).set(ListDisplay.empty);
      await settle(tester);
      expect(find.text('Rien à traiter.'), findsOneWidget);
      expect(find.text('Aucun échange, retour ou réclamation en attente.'), findsOneWidget);

      container.read(listDisplayProvider.notifier).set(ListDisplay.error);
      await settle(tester);
      expect(find.text('Impossible de charger la file.'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await settle(tester);
      expect(cards, findsNWidgets(3));
    });
  });

  testWidgets('each filter keeps its requests', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/a-traiter');
    await tester.tap(find.widgetWithText(CodChip, 'Échanges'));
    await settle(tester);
    expect(container.read(humanFilterProvider), HumanFilter.exchange);
    expect(cards, findsOneWidget);
    expect(find.text('Meryem Kettani'), findsOneWidget);

    await tester.tap(find.widgetWithText(CodChip, 'Retours'));
    await settle(tester);
    expect(cards, findsOneWidget);
    expect(find.text('Oumaima Tahiri'), findsOneWidget);

    await tester.tap(find.widgetWithText(CodChip, 'Toutes'));
    await settle(tester);
    expect(cards, findsNWidgets(3));
  });

  group('« Marquer comme traité »', () {
    testWidgets('the request leaves the queue, the counts follow, the AI takes the conversation back', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/a-traiter');
      expect((await conversationOf(tester, container, 'c5')).mode, ConversationMode.toHandle);

      await tester.tap(inCard(0, find.text('Marquer comme traité')));
      await settle(tester);
      expect(cards, findsNWidgets(2));
      expect(find.text('Sanaa Tazi'), findsNothing);
      expect(chips(tester), [('Toutes', 2), ('Réclamations', 0), ('Échanges', 1), ('Retours', 1)]);
      expect(find.text('Réclamation marquée comme traitée.'), findsOneWidget);
      expect((await conversationOf(tester, container, 'c5')).mode, ConversationMode.ai);
      await waitForToast(tester);

      await tester.tap(inCard(0, find.text('Marquer comme traité')));
      await settle(tester);
      expect(find.text('Échange marqué comme traité.'), findsOneWidget);
      await waitForToast(tester);
      await tester.tap(inCard(0, find.text('Marquer comme traité')));
      await settle(tester);
      expect(find.text('Retour marqué comme traité.'), findsOneWidget);

      // Nothing left: the same message whatever the filter.
      expect(cards, findsNothing);
      expect(find.text('Rien à traiter.'), findsOneWidget);
      await waitForToast(tester);
    });

    testWidgets('parcours 9: a complaint goes from the home screen to the queue and is handled', (tester) async {
      final container = await pumpCodApp(tester);
      expect(find.text('3 demandes à traiter par un humain'), findsOneWidget);
      await tapVisible(tester, find.text('3 demandes à traiter par un humain'));
      expect(routeLocation(tester), '/a-traiter');

      await tester.tap(inCard(0, find.text('Marquer comme traité')));
      await settle(tester);
      await goTo(tester, container, '/');
      expect(find.text('2 demandes à traiter par un humain'), findsOneWidget);
      await waitForToast(tester);
    });
  });

  group('« Prendre la main »', () {
    testWidgets('the seller answers this customer, in her conversation', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/a-traiter');
      await tester.tap(inCard(0, find.text('Prendre la main')));
      await settle(tester);
      expect(routeLocation(tester), '/conversations/c5');
      expect((await conversationOf(tester, container, 'c5')).mode, ConversationMode.seller);
      expect(find.text('Vous avez la main. L’IA ne répond plus à cette cliente.'), findsOneWidget);
      final messages = (await conversationOf(tester, container, 'c5')).messages;
      expect(messages.last, isA<SystemMessage>());
      expect((messages.last as SystemMessage).event, SystemEvent.takenOver);
      await waitForToast(tester);
    });

    testWidgets('a conversation already in hand is opened, not handed back', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/a-traiter');
      await tester.tap(inCard(0, find.text('Prendre la main')));
      await settle(tester);
      await waitForToast(tester);
      await goTo(tester, container, '/a-traiter');
      await tester.tap(inCard(0, find.text('Prendre la main')));
      await settle(tester);
      expect(routeLocation(tester), '/conversations/c5');
      expect((await conversationOf(tester, container, 'c5')).mode, ConversationMode.seller);
    });
  });

  testWidgets('« Voir la commande » opens the order of the request', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/a-traiter');
    await tester.tap(inCard(1, find.text('Voir la commande')));
    await settle(tester);
    expect(routeLocation(tester), '/commandes/1026');
  });
}
