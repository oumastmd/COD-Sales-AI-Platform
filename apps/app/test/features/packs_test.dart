import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/models/offer.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/packs/offer_sheet.dart';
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
  test('« 01/11 » is a day of the year; impossible days are refused', () {
    expect(parseDayMonth('01/11', 2026), DateTime.utc(2026, 11, 1));
    expect(parseDayMonth(' 5 / 3 ', 2026), DateTime.utc(2026, 3, 5));
    expect(parseDayMonth('31/02', 2026), isNull);
    expect(parseDayMonth('15/13', 2026), isNull);
    expect(parseDayMonth('demain', 2026), isNull);
    expect(parseDayMonth('29/02', 2028), DateTime.utc(2028, 2, 29));
  });

  group('the page', () {
    testWidgets('parures with their price against the sum of the jewels, and the offers with where they stand', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/packs');
      expect(find.text('Parures et packs'), findsOneWidget);
      expect(find.text(fr('Prix fixes : l’IA propose la parure, elle ne négocie pas.')), findsOneWidget);
      for (final name in ['Parure Lune', 'Parure Reine', 'Duo Soleil']) {
        expect(find.text(name), findsWidgets, reason: name);
      }
      expect(find.text('Collier Étoile lune + Boucles Perle'), findsOneWidget);
      expect(find.text(fr('199 DH')), findsOneWidget);
      expect(find.text(fr('278 DH')), findsOneWidget);
      expect(find.text(fr('−79 DH')), findsOneWidget);
      expect(find.text(fr('14 vendues ce mois')), findsOneWidget);

      expect(find.text('Offres'), findsOneWidget);
      expect(find.text('2 pièces = livraison gratuite'), findsOneWidget);
      expect(find.text('Du 01/10 au 31/10'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Programmée'), findsOneWidget);
      expect(find.text('Terminée'), findsOneWidget);
    });

    testWidgets('the switch of an offer stops it and restarts it', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/packs');
      await tester.tap(find.bySemanticsLabel('Activer 2 pièces = livraison gratuite'));
      await settle(tester);
      var offers = await latest(tester, container, offersProvider);
      expect(offers.firstWhere((o) => o.id == 'o1').active, isFalse);
      expect(find.text('Désactivée'), findsOneWidget);
      expect(find.text('Active'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Activer 2 pièces = livraison gratuite'));
      await settle(tester);
      offers = await latest(tester, container, offersProvider);
      expect(offers.firstWhere((o) => o.id == 'o1').active, isTrue);
      semantics.dispose();
    });

    testWidgets('mobile', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/packs');
      expect(find.text('Créer une offre'), findsOneWidget);
      expect(find.text('Créer une parure'), findsOneWidget);
      expect(find.text('Parure Lune'), findsOneWidget);
    });
  });

  group('create a parure', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.text('Créer une parure'));
      await settle(tester);
    }

    testWidgets('a name, two jewels and a price are needed', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/packs');
      await open(tester);
      expect(find.text('Choisissez au moins deux bijoux.'), findsOneWidget);
      // Every product can be part of a pack.
      expect(find.text('Bague Soleil'), findsOneWidget);
      expect(find.text('Jonc Torsadé'), findsOneWidget);
      expect(find.text('Parure Reine'), findsNWidgets(2)); // the card of the page behind, and the product in the sheet

      await tapVisible(tester, find.text('Créer la parure'));
      expect(find.text('Donnez un nom, au moins deux bijoux et un prix.'), findsOneWidget);
      expect((await latest(tester, container, packsProvider)).length, 3);

      await tester.enterText(find.byType(EditableText).first, 'Parure Aurore');
      await tapVisible(tester, find.text('Bague Soleil'));
      await tester.enterText(find.byType(EditableText).last, '249');
      await settle(tester);
      await tapVisible(tester, find.text('Créer la parure'));
      expect(find.text('Donnez un nom, au moins deux bijoux et un prix.'), findsOneWidget);
      expect((await latest(tester, container, packsProvider)).length, 3);
    });

    testWidgets('created at the top, with the sum of the jewels and what it saves', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/packs');
      await open(tester);
      await tester.enterText(find.byType(EditableText).first, '  Parure Aurore ');
      await tapVisible(tester, find.text('Bague Soleil'));
      await tapVisible(tester, find.text('Collier Étoile'));
      expect(find.text(fr('2 bijoux · 288 DH séparément')), findsOneWidget);
      await tester.enterText(find.byType(EditableText).last, '249');
      await settle(tester);
      await tapVisible(tester, find.text('Créer la parure'));

      expect(find.text('Créer la parure'), findsNothing);
      expect(find.text('Parure créée. L’IA peut la proposer dès maintenant.'), findsOneWidget);
      final packs = await latest(tester, container, packsProvider);
      expect(packs.length, 4);
      final pack = packs.first;
      expect([pack.name, pack.composition, pack.price, pack.separatePrice, pack.isNew], ['Parure Aurore', 'Bague Soleil + Collier Étoile', 249, 288, true]);
      expect(find.text(fr('−39 DH')), findsWidgets);
      expect(find.text('Nouvelle'), findsOneWidget);
    });
  });

  group('create an offer', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.text('Créer une offre'));
      await settle(tester);
    }

    testWidgets('created scheduled, on top, with the name of its kind and the typed dates', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/packs');
      await open(tester);
      expect(find.text('Type d’offre'), findsOneWidget);
      expect(find.text('01/11'), findsOneWidget);
      expect(find.text('30/11'), findsOneWidget);

      await tapVisible(tester, find.text('Prix spécial'));
      await tapVisible(tester, find.text('Créer l’offre'));
      expect(find.text('Offre créée. L’IA la proposera pendant ces dates.'), findsOneWidget);
      final offers = await latest(tester, container, offersProvider);
      expect(offers.length, 4);
      final offer = offers.first;
      expect([offer.name, offer.kind, offer.active], ['Prix spécial', OfferKind.specialPrice, true]);
      expect([offer.from, offer.to], [DateTime.utc(2026, 11, 1), DateTime.utc(2026, 11, 30)]);
      expect(find.text('Du 01/11 au 30/11'), findsOneWidget);
      expect(find.text('Programmée'), findsNWidgets(2));
    });

    testWidgets('dates that are not days are refused; the sheet stays open', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/packs');
      await open(tester);
      await tester.enterText(find.byType(EditableText).first, '31/02');
      await settle(tester);
      await tapVisible(tester, find.text('Créer l’offre'));
      expect(find.text('Indiquez les dates au format jour/mois, par exemple 01/11.'), findsOneWidget);
      expect(find.text('Type d’offre'), findsOneWidget);
      expect((await latest(tester, container, offersProvider)).length, 3);
      await waitForToast(tester);
    });
  });
}
