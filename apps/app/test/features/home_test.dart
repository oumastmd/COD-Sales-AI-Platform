import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/data/models/escalation.dart';
import 'package:cod_sales_app/data/models/product.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/data/repositories/escalation_repository.dart';
import 'package:cod_sales_app/data/repositories/order_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Parcours 11: every tile of the home screen leads to the screen where the seller acts.
void main() {
  testWidgets('desktop: greeting, queue, oldest question, figures of the day and shortcuts', (tester) async {
    await pumpCodApp(tester);
    expect(find.text('MERCREDI 21 OCTOBRE · 21:42'), findsOneWidget);
    expect(find.text('Bonsoir Salma'), findsOneWidget);
    expect(find.text('L’IA répond en ce moment'), findsOneWidget);
    expect(find.text('17 conversations en cours · dernière réponse il y a 12 s'), findsOneWidget);
    expect(find.text('À faire maintenant'), findsOneWidget);
    expect(find.text('10 éléments'), findsOneWidget);
    expect(find.text('La plus ancienne : il y a 2 h'), findsOneWidget);
    expect(find.text('640 DH · il y a 2 h 40'), findsOneWidget);
    expect(find.text('3 demandes à traiter par un humain'), findsOneWidget);
    expect(find.text('réclamation, échange, retour'), findsOneWidget);
    expect(find.text('Sanaa T. · Rabat'), findsOneWidget);
    expect(find.text('« Salam, jani l bracelet m9tou3 lyoum. Ana mamfr7ach. »'), findsOneWidget);

    expect(find.text('2 086 DH'), findsOneWidget);
    expect(find.text('+3 vs hier'), findsOneWidget);
    expect(find.text('38 s'), findsOneWidget);
    expect(find.text('86 %'), findsWidgets);
    expect(find.text('24,30 DH'), findsOneWidget);
    expect(find.text('1,74 DH par commande'), findsOneWidget);
    expect(find.text('Ce mois : 882 DH sur 1 500 DH'), findsOneWidget);
    expect(find.text('Alerte à 80 %'), findsOneWidget);
  });

  testWidgets('mobile: everything is there in one column, under the bottom bar', (tester) async {
    await pumpCodApp(tester, size: mobileSize);
    expect(find.text('À faire maintenant'), findsOneWidget);
    await tester.drag(find.text('À faire maintenant'), const Offset(0, -900));
    await settle(tester);
    expect(find.text('Aujourd’hui'), findsOneWidget);
    expect(find.text('Raccourcis'), findsOneWidget);
  });

  group('each tile opens its screen', () {
    const cases = <(String, String)>[
      ('Questions de l’IA', '/questions'),
      ('Commandes à valider', '/validation'),
      ('3 demandes à traiter par un humain', '/a-traiter'),
      ('Répondre', '/questions'),
      ('Tout voir', '/conversations'),
      ('Statistiques', '/statistiques'),
      ('COMMANDES', '/statistiques'),
      ('COÛT DU JOUR', '/couts'),
      ('Tester l’IA dans le bac à sable', '/bac-a-sable'),
      ('Ce que l’IA a appris', '/appris'),
      ('Voir l’écran verrouillé', '/verrouillage'),
    ];
    for (final (label, path) in cases) {
      testWidgets(label, (tester) async {
        await pumpCodApp(tester);
        // The first match can be the sidebar entry: take the one inside the home content.
        final finder = find.text(label);
        final target = finder.evaluate().length > 1 ? finder.last : finder.first;
        await tapVisible(tester, target);
        expect(routeLocation(tester), path, reason: label);
      });
    }
  });

  testWidgets('a line of activity opens its conversation; the bell opens the notifications', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpCodApp(tester);
    await tapVisible(tester, find.textContaining('#1048 · Fatima-Zahra L.'));
    expect(routeLocation(tester), '/conversations/c12');
    expect(find.bySemanticsLabel('Retour'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Retour'));
    await settle(tester);
    expect(routeLocation(tester), '/');
    await tester.tap(find.bySemanticsLabel('Notifications\n7'));
    await settle(tester);
    expect(routeLocation(tester), '/notifications');
    semantics.dispose();
  });

  testWidgets('the pulse card pauses the AI with a confirmation and shows « Réactiver » afterwards', (tester) async {
    await pumpCodApp(tester);
    await tester.tap(find.text('Pause'));
    await settle(tester);
    await tester.tap(find.text('Mettre l’IA en pause'));
    await settle(tester);
    expect(find.text('L’IA est en pause'), findsOneWidget);
    expect(find.text('Aucune réponse automatique. Vous répondez vous-même.'), findsOneWidget);
    expect(find.text('Réactiver'), findsNWidgets(2)); // the global banner and the card
  });

  testWidgets('in Arabic the date stays French, like the text it is written in', (tester) async {
    final container = await pumpCodApp(tester);
    container.read(localeProvider.notifier).set(const Locale('ar'));
    await settle(tester);
    expect(find.text('مساء الخير Salma'), findsOneWidget);
    expect(find.text('MERCREDI 21 OCTOBRE · 21:42'), findsOneWidget);
  });

  testWidgets('at night the card says the AI answers while the seller sleeps', (tester) async {
    await pumpCodApp(tester);
    await tapVisible(tester, find.text('Simuler la nuit (01:12)'));
    expect(find.text('L’IA répond, vous dormez'), findsOneWidget);
    expect(find.text('Questions gardées pour 08:00 · clientes prévenues'), findsOneWidget);
    expect(find.text('JEUDI 22 OCTOBRE · 01:12'), findsOneWidget);
  });

  testWidgets('figures follow the data: a manual order adds to the day, answered questions empty the queue', (tester) async {
    final container = await pumpCodApp(tester);
    await container
        .read(orderRepositoryProvider)
        .createManualOrder(
          const ManualOrder(customerName: 'Salma Idrissi', phone: '+212 661 00 11 22', city: 'Agadir', productId: 'p1', metal: Metal.rose),
        );
    await settle(tester);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('2 234 DH'), findsOneWidget); // 2 086 + the 148 DH order

    final escalations = container.read(escalationRepositoryProvider);
    for (final id in ['e4', 'e2', 'e3', 'e1']) {
      await escalations.answer(EscalationAnswer(escalationId: id, text: 'Oui.', scope: _particular));
    }
    for (final id in ['h1', 'h2', 'h3']) {
      await escalations.markHandled(id);
    }
    final orders = container.read(orderRepositoryProvider);
    for (final id in [1045, 1044, 1043]) {
      await orders.validate(id);
    }
    await settle(tester);
    expect(find.text('Tout est à jour.'), findsOneWidget);
    expect(find.text('Rien en attente'), findsOneWidget);
    expect(find.text('Question la plus ancienne'), findsNothing);
  });
}

const _particular = AnswerScope.particular;
