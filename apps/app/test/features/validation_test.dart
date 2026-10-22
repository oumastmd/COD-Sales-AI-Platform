import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/models/message.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

/// Taps « Valider la commande » and lets the card fly away and the confirmation go out.
Future<void> validate(WidgetTester tester) async {
  await tester.tap(find.text('Valider la commande'));
  await tester.pump(const Duration(milliseconds: 500));
  await settle(tester);
}

Future<Order> orderOf(WidgetTester tester, ProviderContainer container, int id) async =>
    (await latest(tester, container, ordersProvider)).firstWhere((o) => o.id == id);

void main() {
  testWidgets('desktop: the oldest order first, its checks, address, and the conversation beside it', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/validation');
    expect(find.text('3 restantes'), findsOneWidget);
    expect(find.text('#1043 · confirmée par la cliente il y a 2\u00A0h\u00A040'), findsOneWidget);
    expect(find.text('Kenza Moussaoui'), findsOneWidget);
    expect(find.text(fr('228 DH')), findsOneWidget);
    expect(find.text('Bague Soleil'), findsOneWidget);
    expect(find.text('Or rose · 54'), findsOneWidget);
    expect(find.text('Bracelet Chaîne Fine'), findsOneWidget);
    expect(find.text('Téléphone valide · +212 678 26 55 83'), findsOneWidget);
    expect(find.text(fr('Ville connue · Agadir · livraison offerte · 24 h')), findsOneWidget);
    expect(find.text('Première commande de cette cliente'), findsOneWidget);
    expect(find.text('Adresse complète dans le récapitulatif · Agadir'), findsOneWidget);

    expect(find.text('Conversation avec Kenza'), findsOneWidget);
    expect(find.text(fr('Venue de la pub « Bague Soleil » · Darija latine')), findsOneWidget);
    expect(find.text('Bghit l bague soleil or rose 54 o bracelet doré'), findsOneWidget);

    await tester.tap(find.text('Ouvrir'));
    await settle(tester);
    expect(routeLocation(tester), '/conversations/c11');
  });

  testWidgets('mobile: the order alone, with a close button', (tester) async {
    final container = await pumpCodApp(tester, size: mobileSize);
    await goTo(tester, container, '/validation');
    expect(find.text('Kenza Moussaoui'), findsOneWidget);
    expect(find.text('Conversation avec Kenza'), findsNothing);
    expect(find.text('Valider la commande'), findsOneWidget);
    await tapVisible(tester, find.text('Relire la conversation'));
    expect(routeLocation(tester), '/conversations/c11');
  });

  testWidgets('an address with an order opens it first', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/validation?order=1045');
    expect(find.textContaining('#1045 · confirmée'), findsOneWidget);
    expect(find.text('Khadija Elalami'), findsOneWidget);
  });

  group('parcours 2: valider une commande', () {
    testWidgets('home tile, validation, confirmed order, confirmation in the conversation, undo within 5 s', (tester) async {
      final container = await pumpCodApp(tester);
      await tester.tap(find.text('Commandes à valider'));
      await settle(tester);
      expect(routeLocation(tester), '/validation');

      await validate(tester);
      expect(find.text('Commande validée. La cliente a été prévenue.'), findsOneWidget);
      expect(find.text('Annuler'), findsOneWidget);
      expect(find.text('2 restantes'), findsOneWidget);
      expect(find.textContaining('#1044 · confirmée'), findsOneWidget);

      final order = await orderOf(tester, container, 1043);
      expect(order.status, OrderStatus.confirmed);
      final conversation = (await latest(tester, container, conversationsProvider)).firstWhere((c) => c.id == 'c11');
      final confirmation = conversation.messages.last as TextMessage;
      expect(confirmation.template, isTrue);
      expect(confirmation.text, contains('Commande #1043 confirmée.'));

      await tester.tap(find.text('Annuler'));
      await settle(tester);
      expect(find.text('Validation annulée. La commande attend de nouveau.'), findsOneWidget);
      expect((await orderOf(tester, container, 1043)).status, OrderStatus.toValidate);
      expect(find.text('3 restantes'), findsOneWidget);
    });

    testWidgets('the undo toast lasts 5 seconds, then the validation stays', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/validation');
      await validate(tester);
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(find.text('Annuler'), findsNothing);
      expect((await orderOf(tester, container, 1043)).status, OrderStatus.confirmed);
    });

    testWidgets('« Plus tard » sends the order to the back of the queue', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/validation');
      await tester.tap(find.text('Plus tard'));
      await settle(tester);
      expect(find.text('3 restantes'), findsOneWidget);
      expect(find.textContaining('#1044 · confirmée'), findsOneWidget);
      expect((await orderOf(tester, container, 1043)).status, OrderStatus.toValidate);
    });

    testWidgets('« Annuler la commande » cancels it', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/validation');
      await tester.tap(find.text('Annuler la commande'));
      await settle(tester);
      expect(find.text('#1043 · Annulée'), findsOneWidget);
      expect(find.text('2 restantes'), findsOneWidget);
      expect((await orderOf(tester, container, 1043)).status, OrderStatus.cancelled);
    });

    testWidgets('everything validated: the done state leads to the orders', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/validation');
      for (var i = 0; i < 3; i++) {
        await validate(tester);
      }
      expect(find.text('Tout est validé.'), findsOneWidget);
      expect(find.text('Valider la commande'), findsNothing);
      await tester.tap(find.text('Voir les commandes'));
      await settle(tester);
      expect(routeLocation(tester), '/commandes');
    });
  });

  testWidgets('a second tap while the card is flying does nothing', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/validation');
    await tester.tap(find.text('Valider la commande'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Valider la commande'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 500));
    await settle(tester);
    expect(find.text('2 restantes'), findsOneWidget);
  });
}
