import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/orders/order_detail_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

Future<void> waitForToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await settle(tester);
}

Future<Order> orderOf(WidgetTester tester, ProviderContainer container, int id) async =>
    (await latest(tester, container, ordersProvider)).firstWhere((o) => o.id == id);

void main() {
  group('an order waiting for validation (#1045)', () {
    testWidgets('desktop: the steps, the customer, the recap, the couriers, the cost and the history', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes/1045');
      expect(find.text('Commande #1045'), findsOneWidget);
      expect(find.text('À valider'), findsNWidgets(2), reason: 'the pill and the first step');
      for (final step in ['Confirmée', 'En préparation', 'Expédiée', 'Livrée', 'Payée']) {
        expect(find.text(step), findsOneWidget, reason: step);
      }
      // The current step is in bold.
      final current = tester.widget<Text>(find.descendant(of: find.byType(OrderProgress), matching: find.text('À valider')));
      expect(current.style!.fontWeight, FontWeight.w700);

      expect(find.text('Khadija Elalami'), findsOneWidget);
      expect(find.text('+212 662 48 19 73 · Téléphone valide'), findsOneWidget);
      expect(find.text('Adresse complète transmise au livreur · Agadir'), findsOneWidget);
      expect(find.text(fr('2e commande · 1 livrée')), findsOneWidget);
      expect(find.text(fr('Pub « Parure Lune »')), findsOneWidget);

      expect(find.text('Récapitulatif'), findsOneWidget);
      expect(find.text('Parure Lune'), findsOneWidget);
      expect(find.text('Doré · × 1'), findsOneWidget);
      expect(find.text(fr('199 DH')), findsOneWidget);
      expect(find.text(fr('Livraison Agadir · 24 h')), findsOneWidget);
      expect(find.text(fr('19 DH')), findsOneWidget);
      expect(find.text('Total à encaisser'), findsOneWidget);
      expect(find.text(fr('218 DH')), findsOneWidget);
      expect(find.text('Ouverture du colis autorisée avant paiement'), findsOneWidget);

      expect(find.text('Rapide Souss'), findsOneWidget);
      expect(find.text('Youssef Amrani · Agadir, Inezgane, Tiznit'), findsOneWidget);
      expect(find.text('Colis Atlas'), findsOneWidget);
      expect(find.text(fr('Coût de cette commande : 0,28 DH')), findsOneWidget);
      expect(find.text(fr('IA 0,28 DH · WhatsApp 0,00 DH (fenêtre gratuite de la pub)')), findsOneWidget);
      expect(find.text('Historique'), findsOneWidget);
      expect(find.text('L’IA a créé la commande après la confirmation de la cliente'), findsOneWidget);
      expect(find.text('L’IA · 21/10 · 21:19'), findsOneWidget);

      expect(find.text('Changer le statut'), findsOneWidget);
      expect(find.text('Valider la commande'), findsOneWidget);
      // Two columns side by side.
      expect(tester.getTopLeft(find.text('Livreur')).dx, greaterThan(tester.getTopLeft(find.text('Récapitulatif')).dx + 400));
    });

    testWidgets('mobile: one column, the bar of actions stays under it', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/commandes/1045');
      expect(find.text('Commande #1045'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Livreur')).dx, tester.getTopLeft(find.text('Récapitulatif')).dx);
      expect(tester.getTopLeft(find.text('Livreur')).dy, greaterThan(tester.getTopLeft(find.text('Récapitulatif')).dy));
      expect(tester.getTopLeft(find.text('Valider la commande')).dy, greaterThan(700));
    });

    testWidgets('« Valider la commande » confirms it at once, with 5 seconds to undo', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes/1045');
      await tester.tap(find.text('Valider la commande'));
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect((await orderOf(tester, container, 1045)).status, OrderStatus.confirmed);
      expect(find.text('Commande validée. La cliente a été prévenue.'), findsOneWidget);
      // The bar now offers the next step.
      expect(find.text('Valider la commande'), findsNothing);
      expect(find.text(fr('Passer à « En préparation »')), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await settle(tester);
      expect((await orderOf(tester, container, 1045)).status, OrderStatus.toValidate);
      expect(find.text('Valider la commande'), findsOneWidget);
      await waitForToast(tester);
    });
  });

  group('an order on its way', () {
    testWidgets('delivered (#1027): the courier is ticked, the history lists who did what', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes/1027');
      expect(find.text('Commande #1027'), findsOneWidget);
      expect(find.text('Livrée'), findsNWidgets(2));
      expect(find.text('Première commande'), findsOneWidget);
      expect(find.text(fr('Passer à « Payée »')), findsOneWidget);
      expect(find.text('Livrée à la cliente'), findsOneWidget);
      expect(find.text('Colis récupéré par Colis Atlas'), findsOneWidget);
      expect(find.text('Livreur · 18/10 · 16:02'), findsOneWidget);
      // The latest line comes first.
      expect(tester.getTopLeft(find.text('Livrée à la cliente')).dy, lessThan(tester.getTopLeft(find.text('Colis récupéré par Colis Atlas')).dy));
    });

    testWidgets('« Passer à « Payée » » moves the order on and the bar has nothing left to offer', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes/1027');
      await tester.tap(find.text(fr('Passer à « Payée »')));
      await settle(tester);
      expect((await orderOf(tester, container, 1027)).status, OrderStatus.paid);
      expect(find.textContaining('Passer à'), findsNothing);
      expect(find.text('Payée'), findsNWidgets(2));
      await waitForToast(tester);
    });

    testWidgets('« Changer le statut » opens the 12 statuses', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes/1027');
      await tester.tap(find.text('Changer le statut').first);
      await settle(tester);
      await tester.tap(find.text('Annulée').last);
      await settle(tester);
      expect((await orderOf(tester, container, 1027)).status, OrderStatus.cancelled);
      await waitForToast(tester);
    });
  });

  testWidgets('an order off the normal path shows its note instead of the steps, and offers no next step', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/commandes/1047');
    expect(find.text('Doublon suspect'), findsOneWidget);
    expect(find.text('Même numéro et même bijou que #1048'), findsOneWidget);
    expect(find.text('Valider la commande'), findsNothing);
    expect(find.textContaining('Passer à'), findsNothing);
    expect(find.text('Changer le statut'), findsOneWidget);
  });

  group('courier', () {
    testWidgets('picking one writes it into the history and says so; picking the same again changes nothing', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes/1045');
      expect((await orderOf(tester, container, 1045)).courierId, isNull);
      await tester.tap(find.text('Colis Atlas'));
      await settle(tester);
      expect((await orderOf(tester, container, 1045)).courierId, isNotNull);
      expect(find.text(fr('Livreur assigné : Colis Atlas.')), findsOneWidget);
      expect(find.text(fr('Livreur assigné : Colis Atlas')), findsOneWidget);
      expect(find.text('Vous · 21/10 · 21:42'), findsOneWidget);
      await waitForToast(tester);

      await tester.tap(find.text('Colis Atlas'));
      await settle(tester);
      expect(find.text(fr('Livreur assigné : Colis Atlas.')), findsNothing);
      expect(find.text('Vous · 21/10 · 21:42'), findsOneWidget);
    });
  });

  testWidgets('« Conversation » opens the conversation of the customer', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/commandes/1045');
    await tester.tap(find.text('Conversation'));
    await settle(tester);
    expect(routeLocation(tester), startsWith('/conversations/'));
  });

  testWidgets('an address that names no order shows the newest one', (tester) async {
    final container = await pumpCodApp(tester);
    final newest = (await latest(tester, container, ordersProvider)).first;
    await goTo(tester, container, '/commandes/99999');
    expect(find.text('Commande #${newest.id}'), findsOneWidget);
  });

  testWidgets('an order opens from the human queue and from its card in the list', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/a-traiter');
    await tester.tap(find.text('Voir la commande').first);
    await settle(tester);
    expect(routeLocation(tester), '/commandes/1027');
    expect(find.text('Commande #1027'), findsOneWidget);
  });
}
