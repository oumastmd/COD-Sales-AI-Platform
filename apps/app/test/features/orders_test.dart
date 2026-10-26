import 'package:cod_sales_app/ui/components/cod_sheet.dart';
import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/core/clock.dart';
import 'package:cod_sales_app/data/mock/mock_store.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/orders/orders_state.dart';
import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:cod_sales_app/ui/components/cod_list_state.dart';
import 'package:cod_sales_app/ui/components/cod_states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

Future<Order> orderOf(WidgetTester tester, ProviderContainer container, int id) async =>
    (await latest(tester, container, ordersProvider)).firstWhere((o) => o.id == id);

/// Drags the card showing [card] onto [target] (onto itself when none is given), like a mouse would.
Future<void> dragTo(WidgetTester tester, Finder card, [Finder? target]) async {
  await tester.ensureVisible(card);
  await tester.pump();
  final from = tester.getCenter(card);
  final to = target == null ? from : tester.getCenter(target);
  final gesture = await tester.startGesture(from);
  await tester.pump(const Duration(milliseconds: 50));
  await gesture.moveBy(const Offset(0, 24));
  await tester.pump(const Duration(milliseconds: 50));
  await gesture.moveTo(to);
  await tester.pump(const Duration(milliseconds: 50));
  await gesture.up();
  await settle(tester);
}

/// Lets the toast of the previous action go.
Future<void> waitForToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await settle(tester);
}

/// The board is dragged with a mouse here (touch screens need a long press first).
final desktopMouse = TargetPlatformVariant.only(TargetPlatform.macOS);

void main() {
  final l = lookupAppLocalizations(const Locale('fr'));

  group('rules', () {
    final orders = MockStore().orders.value;

    test('stuck: off the normal path, waiting over 2 h for validation, shipped for over 4 000 minutes', () {
      final stuck = orders.where((o) => isStuckOrder(o, referenceNow)).map((o) => o.id).toSet();
      expect(stuck.length, 6);
      expect(stuck, containsAll([1043, 1031]));
      expect(orders.where((o) => o.status == OrderStatus.toValidate && isStuckOrder(o, referenceNow)).map((o) => o.id), [1043]);
      expect(orders.where((o) => o.status == OrderStatus.shipped && isStuckOrder(o, referenceNow)).map((o) => o.id), [1031]);
    });

    test('stuck labels', () {
      Order byId(int id) => orders.firstWhere((o) => o.id == id);
      expect(stuckLabel(l, byId(1043), referenceNow).replaceAll(' ', ' '), 'En attente depuis 2 h 40');
      expect(stuckLabel(l, byId(1031), referenceNow).replaceAll('\u00A0', ' '), 'Expédiée depuis 4 j');
      expect(stuckLabel(l, orders.firstWhere((o) => o.status == OrderStatus.duplicate), referenceNow), 'À vérifier');
      expect(stuckLabel(l, orders.firstWhere((o) => o.status == OrderStatus.unreachable), referenceNow), 'Bloquée');
    });

    test('13 tabs: « Bloquées » then the 12 statuses; each order is in exactly one status tab', () {
      expect(OrderTab.all.length, 13);
      expect(OrderTab.all.first.status, isNull);
      for (final order in orders) {
        expect(OrderTab.all.skip(1).where((t) => t.matches(order, referenceNow)).length, 1);
      }
    });

    test('the board holds all 30 orders in 7 columns', () {
      final counts = [for (final column in BoardColumn.values) orders.where((o) => column.statuses.contains(o.status)).length];
      expect(counts, [2, 3, 4, 3, 3, 9, 6]);
    });
  });

  group('desktop: the board', () {
    testWidgets('7 columns with their totals; cards with who, what, where and why they are stuck', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes');
      expect(routeLocation(tester), '/commandes');
      expect(find.text('3 commandes à valider'), findsOneWidget);
      expect(find.text(fr('640 DH au total · validez en un geste')), findsOneWidget);

      for (final total in ['323 DH', '640 DH', '724 DH', '511 DH', '1 507 DH', '1 098 DH']) {
        expect(find.text(fr(total)), findsWidgets, reason: total);
      }
      expect(find.text('Livrée · Payée'), findsOneWidget);
      expect(find.text('Exceptions'), findsOneWidget);

      expect(find.text('#1048'), findsOneWidget);
      expect(find.text('Fatima-Zahra L.'), findsNWidgets(2)); // the new order and the suspected duplicate
      expect(find.text('Marrakech'), findsWidgets);
      expect(find.text('À vérifier'), findsOneWidget);
      expect(find.textContaining('En attente depuis'), findsOneWidget);
      // « Livrée · Payée » and « Exceptions » name each card's own status.
      expect(find.text('Doublon suspect'), findsWidgets); // the tab and the card's pill
      expect(find.text('Injoignable'), findsWidgets);
    }, variant: desktopMouse);

    testWidgets('a card dragged to a column takes its status, with a toast and the highlight', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes');
      await dragTo(tester, find.text('#1048'), find.text('Confirmée').last);
      expect((await orderOf(tester, container, 1048)).status, OrderStatus.confirmed);
      expect(find.text('#1048 · Confirmée'), findsOneWidget);
      expect(container.read(highlightedOrderProvider), 1048);
      final history = (await orderOf(tester, container, 1048)).events;
      expect(history.last.kind, OrderEventKind.statusChanged);
    }, variant: desktopMouse);

    testWidgets('« Livrée · Payée » gives « Livrée »; an order already in the column stays as it is', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes');
      await dragTo(tester, find.text('#1035'), find.text('Livrée · Payée'));
      expect((await orderOf(tester, container, 1035)).status, OrderStatus.delivered);
      await waitForToast(tester);

      final paid = (await latest(tester, container, ordersProvider)).firstWhere((o) => o.status == OrderStatus.paid);
      final events = paid.events.length;
      await dragTo(tester, find.text('#${paid.id}'));
      final after = await orderOf(tester, container, paid.id);
      expect(after.status, OrderStatus.paid);
      expect(after.events.length, events);
      expect(find.text('#${paid.id} · Livrée'), findsNothing);
    }, variant: desktopMouse);

    testWidgets('« Exceptions » asks which status; the current one is marked and changes nothing', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes');
      await dragTo(tester, find.text('#1048'), find.text('Exceptions'));
      expect(find.text('Changer le statut'), findsOneWidget);
      expect(find.text('Statut actuel'), findsOneWidget);
      for (final label in ['À valider', 'Confirmée', 'En préparation', 'Expédiée', 'Livrée', 'Payée', 'Injoignable', 'Reportée', 'Annulée']) {
        expect(find.text(label), findsWidgets, reason: label);
      }

      await tester.tap(find.text('Nouvelle').last);
      await settle(tester);
      expect(find.text('Changer le statut'), findsNothing);
      expect((await orderOf(tester, container, 1048)).status, OrderStatus.newOrder);

      await dragTo(tester, find.text('#1048'), find.text('Exceptions'));
      await tester.tap(find.text('Injoignable').last);
      await settle(tester);
      expect(find.text('Changer le statut'), findsNothing);
      expect((await orderOf(tester, container, 1048)).status, OrderStatus.unreachable);
      expect(find.text('#1048 · Injoignable'), findsOneWidget);
    }, variant: desktopMouse);

    testWidgets('an empty column invites to drop an order', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes');
      for (final id in [1048, 1046]) {
        await dragTo(tester, find.text('#$id'), find.text('Confirmée').last);
        await waitForToast(tester);
      }
      expect(find.text('Déposez une commande ici'), findsOneWidget);
      expect((await orderOf(tester, container, 1046)).status, OrderStatus.confirmed);
    }, variant: desktopMouse);

    testWidgets('tabs and counts above the board; a card opens its order', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes');
      expect(find.text('Bloquées'), findsOneWidget);
      expect(find.text('Refusée / Retournée'), findsWidgets);
      await tester.tap(find.text('#1045'));
      await settle(tester);
      expect(routeLocation(tester), '/commandes/1045');
    }, variant: desktopMouse);
  });

  group('mobile: the list', () {
    testWidgets('opens on « À valider »: newest first, with who, what, where and the progress rail', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/commandes');
      expect(find.text('3 commandes à valider'), findsOneWidget);
      expect(find.text('#1045'), findsOneWidget);
      expect(find.text('Khadija E.'), findsOneWidget);
      expect(find.text(fr('218 DH')), findsOneWidget);
      expect(find.text('Parure Lune'), findsOneWidget);
      expect(find.text('Agadir'), findsWidgets);
      expect(find.text('Pub'), findsWidgets);
      expect(find.text(fr('il y a 23 min')), findsOneWidget);
      final first = tester.getTopLeft(find.text('#1045')).dy;
      expect(first, lessThan(tester.getTopLeft(find.text('#1044')).dy));
      expect(find.textContaining('En attente depuis'), findsOneWidget);
      // Validation has its own screen: no « Passer à … » on these cards.
      expect(find.textContaining('Passer à'), findsNothing);
    });

    testWidgets('a tab filters; « Bloquées » gathers the 6 that need attention', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/commandes');
      await tester.tap(find.text('Bloquées'));
      await settle(tester);
      expect(container.read(orderTabProvider), const OrderTab.stuck());
      expect(find.text('#1043'), findsOneWidget);
      expect(find.text('À vérifier'), findsOneWidget);
      expect(find.text('Bloquée'), findsWidgets);

      await tapVisible(tester, find.text('Confirmée').first);
      expect(find.text('#1042'), findsOneWidget);
      expect(find.text('#1041'), findsOneWidget);
      expect(find.text('#1045'), findsNothing);
    });

    testWidgets('« Passer à … » moves the order on: history, courier, toast; it leaves the tab', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/commandes');
      await tapVisible(tester, find.text('Confirmée').first);
      expect(find.text(fr('Passer à « En préparation »')), findsWidgets);

      await tester.tap(find.text(fr('Passer à « En préparation »')).first);
      await settle(tester);
      final order = await orderOf(tester, container, 1042);
      expect(order.status, OrderStatus.preparing);
      expect(order.courierId, 'cr1');
      expect(find.text('#1042 · En préparation'), findsOneWidget);
      expect(find.text('#1042'), findsNothing);
      expect(container.read(highlightedOrderProvider), 1042);
    });

    testWidgets('the card opens the order; the banner leads to validation', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/commandes');
      await tester.tap(find.text('#1045'));
      await settle(tester);
      expect(routeLocation(tester), '/commandes/1045');

      await goTo(tester, container, '/commandes');
      await tester.tap(find.text('3 commandes à valider'));
      await settle(tester);
      expect(routeLocation(tester), '/validation');
    });

    testWidgets('loading, empty and error states, with « Réessayer »', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/commandes');

      container.read(listDisplayProvider.notifier).set(ListDisplay.loading);
      await settle(tester);
      expect(find.byType(CodSkeleton), findsNWidgets(3));
      expect(find.text('#1045'), findsNothing);

      container.read(listDisplayProvider.notifier).set(ListDisplay.empty);
      await settle(tester);
      expect(find.text('Aucune commande dans ce statut.'), findsOneWidget);

      container.read(listDisplayProvider.notifier).set(ListDisplay.error);
      await settle(tester);
      expect(find.text('Impossible de charger les commandes.'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await settle(tester);
      expect(find.text('#1045'), findsOneWidget);
    });

    testWidgets('a tab left without orders says so', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/commandes');
      await tester.tap(find.text('Nouvelle').at(1));
      await settle(tester);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text(fr('Passer à « À valider »')).first);
        await settle(tester);
      }
      expect(find.text('Aucune commande dans ce statut.'), findsOneWidget);
    });
  });

  group('parcours 2: nouvelle commande', () {
    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.text('Nouvelle').first);
      await settle(tester);
      expect(find.text('Nouvelle commande'), findsOneWidget);
    }

    Future<void> fill(WidgetTester tester, {String name = 'Salma Idrissi', String phone = '06 61 00 11 22'}) async {
      await tester.enterText(find.byType(EditableText).first, name);
      await tester.enterText(find.byType(EditableText).last, phone);
      await tester.pump();
    }

    testWidgets('the sheet follows the choices: price with the delivery of the city, finishes of the jewel', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes');
      await openSheet(tester);
      expect(find.text('Bague Soleil · Doré · 52 + livraison Agadir'), findsOneWidget);
      expect(find.text(fr('148 DH')).last, findsOneWidget);
      // One chip per variant of the product.
      expect(find.text('Doré · 52'), findsOneWidget);
      expect(find.text('Argenté · 52'), findsOneWidget);
      expect(find.text('Or rose · 52'), findsOneWidget);

      await tapVisible(tester, find.text('Casablanca').last);
      expect(find.text('Bague Soleil · Doré · 52 + livraison Casablanca'), findsOneWidget);
      expect(tester.widgetList(find.text(fr('164 DH'))).length, greaterThanOrEqualTo(2)); // the summary, and the card of #1031

      await tapVisible(tester, find.text('Or rose · 54').last);
      expect(find.text('Bague Soleil · Or rose · 54 + livraison Casablanca'), findsOneWidget);

      await tapVisible(tester, find.text('Collier Étoile').last);
      expect(find.text('Collier Étoile · Doré · 40 cm + livraison Casablanca'), findsOneWidget);
      expect(find.text(fr('194 DH')), findsWidgets);
    });

    testWidgets('name and phone are checked, the sheet stays open with a toast', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes');
      await openSheet(tester);

      await tapVisible(tester, find.text('Créer la commande'));
      expect(find.text('Indiquez le nom de la cliente.'), findsOneWidget);
      expect(find.text('Nouvelle commande'), findsOneWidget);
      await waitForToast(tester);

      await fill(tester, phone: '05 61 00 11 22');
      // The sheet is taller than the window now (one chip per variant): scroll it to the end first.
      await tester.drag(find.byType(CodSheet), const Offset(0, -600));
      await settle(tester);
      await tester.tap(find.text('Créer la commande'));
      await settle(tester);
      expect(find.text(fr('Téléphone invalide : 10 chiffres commençant par 06 ou 07.')), findsOneWidget);
      expect(find.text('Nouvelle commande'), findsOneWidget);
      expect((await latest(tester, container, ordersProvider)).length, 30);
    });

    testWidgets('created « Confirmée », on top of its tab, highlighted, with a toast that opens it', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes');
      await openSheet(tester);
      await fill(tester);
      await tapVisible(tester, find.text('Créer la commande'));

      expect(find.text('Nouvelle commande'), findsNothing);
      final created = await orderOf(tester, container, 1049);
      expect([created.status, created.total, created.fee], [OrderStatus.confirmed, 148, 19]);
      expect(container.read(orderTabProvider), const OrderTab.of(OrderStatus.confirmed));
      expect(container.read(highlightedOrderProvider), 1049);
      expect(find.text(fr('Commande #1049 créée · 148 DH.')), findsOneWidget);
      expect(find.text('Salma I.'), findsOneWidget);
      expect(tester.getTopLeft(find.text('#1049')).dy, lessThan(tester.getTopLeft(find.text('#1042')).dy));

      await tester.tap(find.text('Ouvrir'));
      await settle(tester);
      expect(routeLocation(tester), '/commandes/1049');
    });

    testWidgets('from the phone to validation: the new order is confirmed already; the others wait in validation', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/commandes');
      await tester.tap(find.text('Nouvelle').first);
      await settle(tester);
      await fill(tester);
      await tapVisible(tester, find.text('Créer la commande'));
      await waitForToast(tester);
      expect(find.text('Salma I.'), findsOneWidget);

      await tapVisible(tester, find.text('À valider').first);
      await tester.tap(find.text('3 commandes à valider'));
      await settle(tester);
      expect(routeLocation(tester), '/validation');
      expect(find.text('3 restantes'), findsOneWidget);
      await tester.tap(find.text('Valider la commande'));
      await tester.pump(const Duration(milliseconds: 500));
      await settle(tester);
      expect((await orderOf(tester, container, 1043)).status, OrderStatus.confirmed);
    });
  });
}
