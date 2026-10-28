import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/ui/components/cod_list_state.dart';
import 'package:cod_sales_app/ui/components/cod_sheet.dart';
import 'package:cod_sales_app/ui/components/cod_states.dart';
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

void main() {
  group('the table', () {
    testWidgets('6 cities with their spellings, fee and delay; the request of a customer on top', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/villes');
      expect(find.text('Tiznit demandée par Imane R.'), findsOneWidget);
      expect(find.text(fr('L’IA n’a donné aucun tarif : elle attend le vôtre.')), findsOneWidget);
      expect(find.text('L’IA ne donne jamais un tarif absent de ce tableau. Une ville inconnue devient une question pour vous.'), findsOneWidget);
      for (final name in ['Agadir', 'Casablanca', 'Marrakech', 'Rabat', 'Tanger', 'Fès']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      for (final spelling in ['gadir', 'dar lbida', 'الدار البيضاء', 'mraksh', 'tanja', 'فاس']) {
        expect(find.text(spelling), findsOneWidget, reason: spelling);
      }
      expect(find.text(fr('24 h')), findsOneWidget);
      expect(find.text(fr('48 h')), findsNWidgets(3));
      expect(find.text(fr('72 h')), findsNWidgets(2));
      expect(find.text(fr('Interrupteur : ville desservie. Tarifs modifiables directement.')), findsOneWidget);
      final fees = tester.widgetList<TextField>(find.byType(TextField)).map((f) => f.controller?.text).toList();
      expect(fees, ['19', '35', '30', '35', '40', '35']);
    });

    testWidgets('mobile: the rows wrap, nothing is lost', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/villes');
      expect(find.text('Agadir'), findsOneWidget);
      expect(find.text('أكادير'), findsOneWidget);
      expect(find.text(fr('24 h')), findsOneWidget);
    });

    testWidgets('a fee is edited in place; an empty fee is not saved, a typed 0 is free delivery', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/villes');
      await tester.enterText(find.byType(TextField).first, '25');
      await tester.pump(const Duration(seconds: 1)); // the fee is written once the seller paused typing
      await settle(tester);
      var cities = await latest(tester, container, citiesProvider);
      expect(cities.first.fee, 25);
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      cities = await latest(tester, container, citiesProvider);
      expect(cities.first.fee, 25, reason: 'a cleared field is the seller about to type another fee, not free delivery');
      await tester.enterText(find.byType(TextField).first, '0');
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      cities = await latest(tester, container, citiesProvider);
      expect(cities.first.fee, 0);
    });

    testWidgets('the switch stops serving a city and tells so; it serves it again', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/villes');
      await tester.tap(find.bySemanticsLabel('Agadir desservie'));
      await settle(tester);
      expect(find.text('Agadir n’est plus desservie. L’IA le dira aux clientes.'), findsOneWidget);
      expect((await latest(tester, container, citiesProvider)).first.served, isFalse);

      await tester.tap(find.bySemanticsLabel('Agadir desservie'));
      await settle(tester);
      expect(find.text('Agadir est de nouveau desservie.'), findsOneWidget);
      expect((await latest(tester, container, citiesProvider)).first.served, isTrue);
      semantics.dispose();
    });

    testWidgets('loading, empty and error states', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/villes');
      container.read(listDisplayProvider.notifier).set(ListDisplay.loading);
      await settle(tester);
      expect(find.byType(CodSkeleton), findsNWidgets(3));

      container.read(listDisplayProvider.notifier).set(ListDisplay.empty);
      await settle(tester);
      expect(find.text('Aucune ville.'), findsOneWidget);
      expect(find.text(fr('Commencez par Agadir, 19 DH, 24 h.')), findsOneWidget);

      container.read(listDisplayProvider.notifier).set(ListDisplay.error);
      await settle(tester);
      expect(find.text('Impossible de charger les villes.'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await settle(tester);
      expect(find.text('Agadir'), findsOneWidget);
    });
  });

  group('add a city', () {
    testWidgets('a name and a fee are needed', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/villes');
      await tester.tap(find.text('Ajouter').first);
      await settle(tester);
      expect(find.text('Ajouter une ville'), findsOneWidget);
      expect(find.text('Séparées par des virgules'), findsOneWidget);
      await tapVisible(tester, find.text('Ajouter la ville'));
      expect(find.text('Indiquez la ville et son tarif.'), findsOneWidget);
      expect(find.text('Ajouter une ville'), findsOneWidget);
      expect((await latest(tester, container, citiesProvider)).length, 6);
      await waitForToast(tester);
    });

    testWidgets('added at the end, new, with its spellings and a delay in hours', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/villes');
      await tester.tap(find.text('Ajouter').first);
      await settle(tester);
      final fields = find.descendant(of: find.byType(CodSheet), matching: find.byType(EditableText));
      await tester.enterText(fields.at(0), ' Ouarzazate ');
      await tester.enterText(fields.at(1), 'warzazat, ورزازات, ,');
      await tester.enterText(fields.at(2), '45');
      await tester.enterText(fields.at(3), '3 jours');
      await settle(tester);
      await tapVisible(tester, find.text('Ajouter la ville'));

      expect(find.text('Ouarzazate ajoutée. L’IA peut maintenant donner ce tarif.'), findsOneWidget);
      final city = (await latest(tester, container, citiesProvider)).last;
      expect([city.name, city.altNames, city.fee, city.deliveryHours, city.isNew], ['Ouarzazate', ['warzazat', 'ورزازات'], 45, 72, true]);
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
      expect(find.text('Ouarzazate'), findsOneWidget);
      expect(find.text('Nouvelle'), findsOneWidget);
    });

    testWidgets('the request of a customer opens the form with the city, its spelling and 25 DH', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/villes');
      // The second « Ajouter »: the one of the request card (the first is the header's).
      await tester.tap(find.text('Ajouter').last);
      await settle(tester);
      final fields = find.descendant(of: find.byType(CodSheet), matching: find.byType(EditableText));
      expect(tester.widget<EditableText>(fields.at(0)).controller.text, 'Tiznit');
      expect(tester.widget<EditableText>(fields.at(1)).controller.text, 'tiznit');
      expect(tester.widget<EditableText>(fields.at(2)).controller.text, '25');
      expect(tester.widget<EditableText>(fields.at(3)).controller.text, '48 h');
    });
  });

  testWidgets('parcours 3: the city typed in the question card appears in « Villes et livraison »', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/questions?id=e2');
    await tester.enterText(find.byType(TextField).at(0), '30');
    await tester.enterText(find.byType(TextField).last, 'Oui, nous livrons à Tiznit en 48 h, pour 30 DH.');
    await settle(tester);
    await tester.tap(find.text('Ajouter Tiznit et répondre'));
    await settle(tester);

    await goTo(tester, container, '/villes');
    expect(find.text('Tiznit'), findsOneWidget);
    expect(find.text('Nouvelle'), findsOneWidget);
    expect(find.text('Tiznit demandée par Imane R.'), findsNothing);
    final fees = tester.widgetList<TextField>(find.byType(TextField)).map((f) => f.controller?.text).toList();
    expect(fees.last, '30');
  });
}
