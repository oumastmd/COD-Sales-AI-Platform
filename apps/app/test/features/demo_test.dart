import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/data/models/conversation.dart';
import 'package:cod_sales_app/data/models/escalation.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/demo/demo_host.dart';
import 'package:cod_sales_app/features/demo/demo_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Lets the demo run until it has played step [index].
Future<void> playUntil(WidgetTester tester, ProviderContainer container, int index) async {
  for (var i = 0; i < 4000 && (container.read(demoProvider)?.step ?? -1) < index; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(container.read(demoProvider)?.step, greaterThanOrEqualTo(index));
}

/// Desktop by default: the test font is wider than the real one, and the mobile headers of the screens opened by the demo overflow.
Future<ProviderContainer> startDemoApp(WidgetTester tester, {Size size = desktopSize}) async {
  final container = await pumpCodApp(tester, size: size);
  await tester.pump(const Duration(milliseconds: 50));
  container.read(demoRunnerProvider)!.start();
  await tester.pump();
  return container;
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

void main() {
  group('Démo guidée', () {
    testWidgets('the bar shows the chapter, the caption and the controls; the tab bar leaves', (tester) async {
      final container = await startDemoApp(tester, size: mobileSize);
      expect(container.read(demoBarVisibleProvider), isTrue);
      expect(find.text('La démo commence.'), findsOneWidget);
      expect(find.text('DÉMO · LA CLIENTE ARRIVE'), findsOneWidget);
      expect(find.text('1 / 5'), findsOneWidget);
      expect(find.bySemanticsLabel('Mettre la démo en pause'), findsOneWidget);
      expect(find.bySemanticsLabel('Étape suivante'), findsOneWidget);
      expect(find.bySemanticsLabel('Quitter la démo'), findsOneWidget);

      await playUntil(tester, container, 0);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Il est 21:42. Une cliente clique sur une publicité Instagram « Bague Soleil ».'), findsOneWidget);
      expect(find.text('Conversations'), findsNothing, reason: 'the tab bar leaves while the bar is shown');
      await unmount(tester);
    });

    testWidgets('Rania arrives: a notification, then the conversation with the voice note and the AI reply', (tester) async {
      final container = await startDemoApp(tester);
      await playUntil(tester, container, 1);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Nouvelle conversation'), findsOneWidget);
      expect(find.text('Rania E. · via la pub « Bague Soleil »'), findsOneWidget);
      var conversations = await latest(tester, container, conversationsProvider);
      expect(conversations.first.id, 'c0');
      expect(conversations.first.unread, 1);

      await playUntil(tester, container, 2);
      await tester.pump(const Duration(milliseconds: 400));
      expect(routeLocation(tester), '/conversations/c0');
      expect(find.text('Nouvelle conversation'), findsNothing);

      await playUntil(tester, container, 6);
      await tester.pump(const Duration(milliseconds: 400));
      conversations = await latest(tester, container, conversationsProvider);
      final rania = conversations.firstWhere((c) => c.id == 'c0');
      expect(rania.messages.length, 5, reason: 'ad arrival, text, voice, AI text, AI photo… as in the prototype');
      expect(rania.unread, 0, reason: 'the seller is looking at the conversation');
      await unmount(tester);
    });

    testWidgets('the unknown question reaches « Questions de l’IA » and the answer is kept for everyone', (tester) async {
      final container = await startDemoApp(tester);
      await playUntil(tester, container, 9);
      await tester.pump(const Duration(milliseconds: 200));
      var questions = await latest(tester, container, escalationsProvider);
      expect(questions.first.id, 'e0');
      expect(questions.first.conversationId, 'c0');
      var conversations = await latest(tester, container, conversationsProvider);
      expect(conversations.firstWhere((c) => c.id == 'c0').mode, ConversationMode.waiting);

      await playUntil(tester, container, 11);
      await tester.pump(const Duration(milliseconds: 300));
      expect(routeLocation(tester), startsWith('/questions'));

      await playUntil(tester, container, 13);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Oui, on ajoute une petite carte avec le prénom, c’est offert.'), findsWidgets);

      await playUntil(tester, container, 14);
      await tester.pump(const Duration(milliseconds: 600));
      questions = await latest(tester, container, escalationsProvider);
      expect(questions.any((e) => e.id == 'e0'), isFalse);
      final learned = await latest(tester, container, learnedProvider);
      expect(learned.first.answer, 'Oui, on ajoute une petite carte avec le prénom, c’est offert.');
      expect(learned.first.question, 'Vous pouvez ajouter une carte avec un prénom ?');
      conversations = await latest(tester, container, conversationsProvider);
      expect(conversations.firstWhere((c) => c.id == 'c0').mode, ConversationMode.ai);

      await playUntil(tester, container, 15);
      await tester.pump(const Duration(milliseconds: 400));
      expect(routeLocation(tester), '/appris');
      await unmount(tester);
    });

    testWidgets('order #1049 is created, validated, prepared and shipped; the demo ends on its closing card', (tester) async {
      final container = await startDemoApp(tester);
      await playUntil(tester, container, 21);
      await tester.pump(const Duration(milliseconds: 200));
      var orders = await latest(tester, container, ordersProvider);
      final created = orders.firstWhere((o) => o.id == 1049);
      expect(created.status, OrderStatus.toValidate);
      expect(created.total, 148);
      expect(created.fee, 19);
      expect(find.text('Commande à valider'), findsOneWidget);
      expect(find.text('#1049 · Rania E. · 148 DH'), findsOneWidget);

      await playUntil(tester, container, 23);
      await tester.pump(const Duration(seconds: 1));
      orders = await latest(tester, container, ordersProvider);
      expect(orders.firstWhere((o) => o.id == 1049).status, OrderStatus.confirmed);
      expect(find.text('Commande validée. La cliente a été prévenue.'), findsOneWidget);

      await playUntil(tester, container, 27);
      await tester.pump(const Duration(milliseconds: 400));
      orders = await latest(tester, container, ordersProvider);
      final shipped = orders.firstWhere((o) => o.id == 1049);
      expect(shipped.status, OrderStatus.shipped);
      expect(shipped.courierId, isNotNull);

      await playUntil(tester, container, 31);
      await tester.pump(const Duration(milliseconds: 600));
      final last = container.read(demoProvider)!;
      expect(last.ended, isTrue);
      expect(container.read(demoBarVisibleProvider), isFalse);
      expect(find.text('Fin de la démo'), findsNothing, reason: 'only a semantic label');
      expect(find.text('Votre boutique répond toute seule, vous gardez la main.'), findsOneWidget);
      expect(find.text('Rejouer'), findsOneWidget);
      expect(find.text('Explorer librement'), findsOneWidget);

      await tester.tap(find.text('Explorer librement'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(container.read(demoProvider), isNull);
      expect(find.text('Rejouer'), findsNothing);
      await unmount(tester);
    });

    testWidgets('pause stops the demo, « Étape suivante » plays the next step, « Quitter » ends it', (tester) async {
      final container = await startDemoApp(tester);
      await playUntil(tester, container, 0);
      await tester.tap(find.bySemanticsLabel('Mettre la démo en pause'));
      await tester.pump();
      final paused = container.read(demoProvider)!;
      expect(paused.paused, isTrue);
      expect(find.bySemanticsLabel('Reprendre la démo'), findsOneWidget);
      await tester.pump(const Duration(seconds: 30));
      expect(container.read(demoProvider)!.step, paused.step, reason: 'nothing moves while paused');

      await tester.tap(find.bySemanticsLabel('Étape suivante'));
      await tester.pump();
      expect(container.read(demoProvider)!.step, paused.step + 1);
      expect(container.read(demoProvider)!.paused, isFalse);

      await tester.tap(find.bySemanticsLabel('Quitter la démo'));
      await tester.pump(const Duration(seconds: 20));
      expect(container.read(demoProvider), isNull);
      expect(container.read(demoBarVisibleProvider), isFalse);
      expect(find.bySemanticsLabel('Quitter la démo'), findsNothing);
      await unmount(tester);
    });

    testWidgets('« Rejouer » starts again from the initial data', (tester) async {
      final container = await startDemoApp(tester);
      await playUntil(tester, container, 21);
      var conversations = await latest(tester, container, conversationsProvider);
      expect(conversations.any((c) => c.id == 'c0'), isTrue);

      container.read(demoRunnerProvider)!.start();
      await tester.pump(const Duration(milliseconds: 100));
      conversations = await latest(tester, container, conversationsProvider);
      expect(conversations.any((c) => c.id == 'c0'), isFalse, reason: 'Rania has not written yet');
      final orders = await latest(tester, container, ordersProvider);
      expect(orders.any((o) => o.id == 1049), isFalse);
      final questions = await latest(tester, container, escalationsProvider);
      expect(questions.any((e) => e.id == 'e0' || e.reason == EscalationReason.unknown && e.conversationId == 'c0'), isFalse);
      await unmount(tester);
    });

    testWidgets('on desktop the bar sits in the bottom end corner, 400 px wide', (tester) async {
      final container = await startDemoApp(tester);
      await playUntil(tester, container, 0);
      final bar = tester.getRect(find.text('1 / 5').first);
      expect(bar.right, lessThan(desktopSize.width - 24));
      expect(bar.right, greaterThan(desktopSize.width - 24 - 400));
      await unmount(tester);
    });
  });
}
