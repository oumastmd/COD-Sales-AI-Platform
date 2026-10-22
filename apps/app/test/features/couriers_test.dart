import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/models/courier.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/couriers/couriers_state.dart';
import 'package:cod_sales_app/features/couriers/export_card.dart';
import 'package:cod_sales_app/ui/components/cod_button.dart';
import 'package:cod_sales_app/ui/components/cod_sheet.dart';
import 'package:flutter/material.dart';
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

Future<List<Courier>> couriersOf(WidgetTester tester, ProviderContainer container) => latest(tester, container, couriersProvider);

/// The figure of the export card (the sidebar has badges of its own).
Finder inExport(String text) => find.descendant(of: find.byType(ExportCard), matching: find.text(text));

void main() {
  group('the page', () {
    testWidgets('desktop: the couriers on the left, the export on the right', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/livreurs');
      expect(find.text('Livreurs'), findsOneWidget);
      expect(find.text('Ajouter'), findsOneWidget);
      expect(find.text('Rapide Souss'), findsOneWidget);
      expect(find.text('Youssef Amrani · +212 661 24 88 10'), findsOneWidget);
      for (final city in ['Agadir', 'Inezgane', 'Tiznit', 'Casablanca', 'Rabat', 'Marrakech', 'Tanger', 'Fès']) {
        expect(find.text(city), findsWidgets, reason: city);
      }
      expect(find.text('2 colis en cours'), findsOneWidget);
      expect(find.text('4 colis en cours'), findsOneWidget);

      expect(find.text('Export'), findsOneWidget);
      expect(find.text('En attendant l’intégration du livreur'), findsOneWidget);
      expect(inExport('4'), findsOneWidget);
      expect(find.text('commandes confirmées prêtes à partir'), findsOneWidget);
      expect(find.text('CSV'), findsOneWidget);
      expect(find.text('Excel'), findsOneWidget);
      for (final header in ['N°', 'Cliente', 'Ville', 'Total']) {
        expect(find.text(header), findsOneWidget, reason: header);
      }
      expect(find.text('#1042'), findsOneWidget);
      expect(find.text('Wiam Naciri'), findsOneWidget);
      expect(find.text(fr('98 DH')), findsOneWidget);
      expect(find.text('#1039'), findsOneWidget);
      expect(find.text('Exporter 4 commandes (CSV)'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Export')).dx, greaterThan(tester.getTopLeft(find.text('Livreurs')).dx + 400));
    });

    testWidgets('mobile: one column', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/livreurs');
      expect(tester.getTopLeft(find.text('Export')).dx, tester.getTopLeft(find.text('Livreurs')).dx);
      expect(tester.getTopLeft(find.text('Export')).dy, greaterThan(tester.getTopLeft(find.text('Colis Atlas')).dy));
    });

    testWidgets('« Exporter » of the orders leads here', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/commandes');
      await tester.tap(find.text('Exporter'));
      await settle(tester);
      expect(routeLocation(tester), '/livreurs');
    });
  });

  testWidgets('the switch of a courier says whether he is available', (tester) async {
    final semantics = tester.ensureSemantics();
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/livreurs');
    expect((await couriersOf(tester, container)).first.active, isTrue);
    await tester.tap(find.bySemanticsLabel('Rapide Souss disponible'));
    await settle(tester);
    expect((await couriersOf(tester, container)).first.active, isFalse);
    await tester.tap(find.bySemanticsLabel('Rapide Souss disponible'));
    await settle(tester);
    expect((await couriersOf(tester, container)).first.active, isTrue);
    semantics.dispose();
  });

  group('export', () {
    testWidgets('the format changes the button and the name of the file', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/livreurs');
      await tester.tap(find.text('Exporter 4 commandes (CSV)'));
      await settle(tester);
      expect(find.text(fr('Fichier prêt : commandes-21-10.csv · 4 commandes.')), findsOneWidget);
      await waitForToast(tester);

      await tester.tap(find.text('Excel'));
      await settle(tester);
      expect(container.read(exportFormatProvider), ExportFormat.excel);
      expect(find.text('Exporter 4 commandes (Excel)'), findsOneWidget);
      await tester.tap(find.text('Exporter 4 commandes (Excel)'));
      await settle(tester);
      expect(find.text(fr('Fichier prêt : commandes-21-10.xlsx · 4 commandes.')), findsOneWidget);
      await waitForToast(tester);
    });

    testWidgets('it counts the confirmed orders: a newly validated one joins, the table keeps four lines', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/livreurs');
      await container.read(orderRepositoryProvider).validate(1045);
      await settle(tester);
      expect(inExport('5'), findsOneWidget);
      expect(find.text('Exporter 5 commandes (CSV)'), findsOneWidget);
      expect(find.text('#1045'), findsOneWidget);
      expect(find.text('#1039'), findsNothing, reason: 'only the first four lines are shown');
    });

    testWidgets('with nothing confirmed there is nothing to export', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/livreurs');
      final orders = await latest(tester, container, ordersProvider);
      for (final order in confirmedOrders(orders)) {
        await container.read(orderRepositoryProvider).setStatus(order.id, OrderStatus.preparing);
      }
      await settle(tester);
      expect(inExport('0'), findsOneWidget);
      expect(find.text('Exporter 0 commande (CSV)'), findsOneWidget);
      expect(tester.widget<CodButton>(find.widgetWithText(CodButton, 'Exporter 0 commande (CSV)')).onPressed, isNull);
    });
  });

  group('add a courier', () {
    testWidgets('a name is needed; the courier starts on Agadir with the phone typed after +212', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/livreurs');
      await tester.tap(find.text('Ajouter'));
      await settle(tester);
      expect(find.text('Ajouter un livreur'), findsOneWidget);
      final fields = find.descendant(of: find.byType(CodSheet), matching: find.byType(EditableText));

      await tapVisible(tester, find.text('Ajouter le livreur'));
      expect(find.text('Ajouter un livreur'), findsOneWidget, reason: 'no name: the sheet stays');
      expect((await couriersOf(tester, container)).length, 2);

      await tester.enterText(fields.at(0), '  Express Agadir ');
      await tester.enterText(fields.at(1), '661 00 00 00');
      await settle(tester);
      await tapVisible(tester, find.text('Ajouter le livreur'));
      expect(find.text('Ajouter un livreur'), findsNothing);
      expect(find.text('Livreur ajouté.'), findsOneWidget);
      final added = (await couriersOf(tester, container)).last;
      expect([added.name, added.contact, added.phone, added.cities, added.active], ['Express Agadir', 'Express Agadir', '+212 661 00 00 00', ['Agadir'], true]);
      expect(find.text('Express Agadir'), findsWidgets);
      expect(find.text('0 colis en cours'), findsOneWidget);
      await waitForToast(tester);
    });
  });
}
