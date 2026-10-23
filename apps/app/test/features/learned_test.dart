import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/mock/seed/knowledge_seed.dart';
import 'package:cod_sales_app/data/models/knowledge.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/learned/learned_card.dart';
import 'package:cod_sales_app/features/learned/learned_state.dart';
import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:cod_sales_app/ui/components/cod_highlight.dart';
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

Future<void> waitForToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await settle(tester);
}

Future<List<LearnedAnswer>> learnedOf(WidgetTester tester, ProviderContainer container) => latest(tester, container, learnedProvider);

/// The search field is the first field of the screen; a card being corrected holds the last one.
Finder get searchField => find.byType(EditableText).first;
Finder get cards => find.byType(LearnedCard);
Finder inCard(int index, Finder finder) => find.descendant(of: cards.at(index), matching: finder);

void main() {
  test('the search looks in the question and in the answer, whatever the case, and keeps the order', () {
    final answers = seedLearned();
    List<String> ids(String query) => searchLearned(answers, query).map((a) => a.id).toList();
    expect(ids(''), ['L1', 'L2', 'L3', 'L4', 'L5', 'L6', 'L7']);
    expect(ids('dimanche'), ['L1']);
    expect(ids('PAIEMENT'), ['L2']);
    expect(ids('pochette'), ['L6']);
    expect(ids('Agadir'), ['L1']);
    expect(ids('zzz'), isEmpty);
  });

  test('the count agrees with the number of answers', () {
    final l = lookupAppLocalizations(const Locale('fr'));
    expect([l.learnedCount(0), l.learnedCount(1), l.learnedCount(7)], ['0 réponse', '1 réponse', '7 réponses']);
  });

  group('the page', () {
    testWidgets('desktop: 7 answers, with where they come from, how often they were used and the way to correct or remove them', (tester) async {
      await pumpCodApp(tester);
      // The sidebar entry (the home screen has a shortcut of the same name).
      await tester.tap(find.text('Ce que l’IA a appris').first);
      await settle(tester);
      expect(routeLocation(tester), '/appris');

      expect(find.text('7 réponses'), findsOneWidget);
      expect(find.text('Chercher une question ou une réponse'), findsOneWidget);
      expect(
        find.text(fr('Chaque réponse que vous avez choisi de « retenir pour toutes les clientes ». L’IA l’utilise telle quelle, adaptée à la langue de la cliente.')),
        findsOneWidget,
      );
      expect(cards, findsNWidgets(7));
      expect(find.text('QUESTION'), findsNWidgets(7));
      expect(find.text('Nouveau'), findsNothing);

      expect(inCard(0, find.text('Vous livrez le dimanche ?')), findsOneWidget);
      expect(inCard(0, find.text('Oui à Agadir, le dimanche aussi. Dans les autres villes, du lundi au samedi.')), findsOneWidget);
      expect(inCard(0, find.text('Utilisée 14 fois')), findsOneWidget);
      expect(inCard(0, find.text('Réponse à Hind B. · 02/10')), findsOneWidget);
      expect(inCard(1, find.text('Réponse à Amal Z. · 28/09')), findsOneWidget);
      expect(inCard(6, find.text('Utilisée 3 fois')), findsOneWidget);
      expect(find.text('Modifier'), findsNWidgets(7));
    });

    testWidgets('mobile: one column of cards under the search field', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/appris');
      expect(find.text('7 réponses'), findsOneWidget);
      expect(tester.getTopLeft(cards.at(1)).dy, greaterThan(tester.getBottomLeft(cards.at(0)).dy));
      expect(tester.getTopLeft(cards.at(1)).dx, tester.getTopLeft(cards.at(0)).dx);
      expect(tester.getTopLeft(searchField).dy, lessThan(tester.getTopLeft(cards.at(0)).dy));
    });

    testWidgets('loading, empty and error states', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/appris');
      container.read(listDisplayProvider.notifier).set(ListDisplay.loading);
      await settle(tester);
      expect(find.byType(CodSkeleton), findsNWidgets(2));
      expect(cards, findsNothing);

      container.read(listDisplayProvider.notifier).set(ListDisplay.empty);
      await settle(tester);
      expect(find.text('Rien pour l’instant.'), findsOneWidget);
      expect(find.text(fr('Quand vous répondez à une question de l’IA, choisissez « Retenir pour toutes les clientes ».')), findsOneWidget);

      container.read(listDisplayProvider.notifier).set(ListDisplay.error);
      await settle(tester);
      expect(find.text('Impossible de charger les connaissances.'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await settle(tester);
      expect(cards, findsNWidgets(7));
    });
  });

  group('search', () {
    testWidgets('narrows the answers as it is typed; nothing found shows the empty state', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/appris');

      await tester.enterText(searchField, 'dimanche');
      await settle(tester);
      expect(cards, findsOneWidget);
      expect(find.text('Vous livrez le dimanche ?'), findsOneWidget);
      // The tag keeps counting every answer.
      expect(find.text('7 réponses'), findsOneWidget);

      await tester.enterText(searchField, 'POCHETTE');
      await settle(tester);
      expect(cards, findsOneWidget);
      expect(find.text('Le bijou est livré dans une boîte ?'), findsOneWidget);

      await tester.enterText(searchField, 'zzz');
      await settle(tester);
      expect(cards, findsNothing);
      expect(find.text('Rien pour l’instant.'), findsOneWidget);

      await tester.enterText(searchField, '');
      await settle(tester);
      expect(cards, findsNWidgets(7));
    });

    testWidgets('what was typed is still there when the seller comes back', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/appris');
      await tester.enterText(searchField, 'dimanche');
      await settle(tester);
      await goTo(tester, container, '/');
      await goTo(tester, container, '/appris');
      expect(tester.widget<EditableText>(searchField).controller.text, 'dimanche');
      expect(cards, findsOneWidget);
    });
  });

  group('correcting an answer', () {
    testWidgets('« Modifier » turns the answer into a field; « Enregistrer » keeps the new version for the AI', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/appris');
      await tester.tap(find.text('Modifier').first);
      await settle(tester);
      expect(tester.widget<EditableText>(find.byType(EditableText).last).controller.text, 'Oui à Agadir, le dimanche aussi. Dans les autres villes, du lundi au samedi.');
      expect(find.text('Enregistrer'), findsOneWidget);
      expect(find.text('Annuler'), findsOneWidget);

      await tester.enterText(find.byType(EditableText).last, 'Oui à Agadir, tous les jours.');
      await settle(tester);
      await tester.tap(find.text('Enregistrer'));
      await settle(tester);
      expect((await learnedOf(tester, container)).first.answer, 'Oui à Agadir, tous les jours.');
      expect(find.text('Réponse corrigée. L’IA utilise la nouvelle version.'), findsOneWidget);
      expect(find.text('Enregistrer'), findsNothing);
      expect(inCard(0, find.text('Oui à Agadir, tous les jours.')), findsOneWidget);
      await waitForToast(tester);
    });

    testWidgets('« Annuler » leaves the answer as it was', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/appris');
      await tester.tap(find.text('Modifier').first);
      await settle(tester);
      await tester.enterText(find.byType(EditableText).last, 'Autre chose');
      await settle(tester);
      await tester.tap(find.text('Annuler'));
      await settle(tester);
      expect((await learnedOf(tester, container)).first.answer, startsWith('Oui à Agadir, le dimanche aussi'));
      expect(find.text('Enregistrer'), findsNothing);
      expect(find.text('Autre chose'), findsNothing);
    });

    testWidgets('an empty answer cannot be kept', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/appris');
      await tester.tap(find.text('Modifier').first);
      await settle(tester);
      await tester.enterText(find.byType(EditableText).last, '   ');
      await settle(tester);
      await tester.tap(find.text('Enregistrer'));
      await settle(tester);
      expect((await learnedOf(tester, container)).first.answer, startsWith('Oui à Agadir, le dimanche aussi'));
      expect(find.text('Enregistrer'), findsOneWidget);
      expect(find.text('Réponse corrigée. L’IA utilise la nouvelle version.'), findsNothing);
    });

    testWidgets('one answer at a time is corrected', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/appris');
      await tester.tap(find.text('Modifier').first);
      await settle(tester);
      await tapVisible(tester, find.text('Modifier').at(2));
      expect(find.text('Enregistrer'), findsOneWidget);
      expect(container.read(editingLearnedProvider), 'L3');
      expect(inCard(2, find.text('Enregistrer')), findsOneWidget);
    });
  });

  group('removing an answer', () {
    testWidgets('the AI stops using it; « Annuler » within 5 seconds brings it back, first', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/appris');
      await tester.tap(find.descendant(of: cards.at(2), matching: find.bySemanticsLabel('Supprimer')));
      await settle(tester);
      expect(cards, findsNWidgets(6));
      expect(find.text('6 réponses'), findsOneWidget);
      expect((await learnedOf(tester, container)).map((a) => a.id), ['L1', 'L2', 'L4', 'L5', 'L6', 'L7']);
      expect(find.text('Réponse supprimée. L’IA ne l’utilisera plus.'), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await settle(tester);
      expect(cards, findsNWidgets(7));
      expect((await learnedOf(tester, container)).map((a) => a.id), ['L3', 'L1', 'L2', 'L4', 'L5', 'L6', 'L7']);
      expect(inCard(0, find.text('La bague est réglable ?')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('after 5 seconds it is gone for good', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/appris');
      await tester.tap(find.descendant(of: cards.first, matching: find.bySemanticsLabel('Supprimer')));
      await settle(tester);
      await waitForToast(tester);
      expect(find.text('Réponse supprimée. L’IA ne l’utilisera plus.'), findsNothing);
      expect(cards, findsNWidgets(6));
      expect((await learnedOf(tester, container)).length, 6);
      semantics.dispose();
    });
  });

  group('parcours 1: retenir pour toutes les clientes', () {
    testWidgets('the answer kept from a question is first here, new, lit up, used 0 times', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/questions?id=e1');
      await tapVisible(tester, find.text('Pas de gravure, mais nous pouvons ajouter une petite carte avec le prénom.'));
      await tester.tap(find.text('Envoyer à la cliente'));
      await settle(tester);

      await goTo(tester, container, '/appris');
      expect(find.text('8 réponses'), findsOneWidget);
      expect(cards, findsNWidgets(8));
      expect(inCard(0, find.text('Vous pouvez graver un prénom sur la bague ?')), findsOneWidget);
      expect(inCard(0, find.text('Nouveau')), findsOneWidget);
      expect(inCard(0, find.text('Utilisée 0 fois')), findsOneWidget);
      expect(inCard(0, find.textContaining('Aujourd’hui')), findsOneWidget);
      expect(find.text('Nouveau'), findsOneWidget);

      expect(tester.widget<CodHighlight>(inCard(0, find.byType(CodHighlight))).active, isTrue);
      expect(tester.widget<CodHighlight>(inCard(1, find.byType(CodHighlight))).active, isFalse);
      await waitForToast(tester);
    });
  });
}
