import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/mock/seed/knowledge_seed.dart';
import 'package:cod_sales_app/data/models/knowledge.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/rules/rules_state.dart';
import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:cod_sales_app/ui/components/cod_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const darija = 'Iyeh, kayn garantie dyal 6 chhour f l’usage 3adi. Ila bghiti chi 7aja okhra, ana hna.';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

Future<void> waitForToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await settle(tester);
}

Future<ShopRules> rulesOf(WidgetTester tester, ProviderContainer container) => latest(tester, container, rulesProvider);

/// The fields of the screen, in reading order: the quality sheet, the new banned phrase, the policy.
Finder get qualityField => find.byType(EditableText).at(0);
Finder get newBannedField => find.byType(EditableText).at(1);
Finder get policyField => find.byType(EditableText).at(2);

List<String> chipLabels(WidgetTester tester) => tester.widgetList<CodChip>(find.byType(CodChip)).map((chip) => chip.label).toList();

void main() {
  test('the preview answers in Darija once the sheet promises 6 months; otherwise it shows what the AI stands on', () {
    final l = lookupAppLocalizations(const Locale('fr'));
    expect(qualityPreview(l, 'Couleur garantie 6 mois en usage normal.'), darija);
    expect(qualityPreview(l, 'Couleur garantie 6 mois.'), darija);
    expect(
      qualityPreview(l, 'Bijoux en acier.'),
      fr('L’IA répondra uniquement avec ce que dit votre fiche : « Bijoux en acier.… »'),
    );
    expect(
      qualityPreview(l, 'a' * 200),
      fr('L’IA répondra uniquement avec ce que dit votre fiche : « ${'a' * 90}… »'),
    );
  });

  group('the page', () {
    testWidgets('desktop: the sheet and its preview on the left, the banned phrases and the policy on the right', (tester) async {
      await pumpCodApp(tester);
      await tapVisible(tester, find.text('Informations produits et règles').first);
      expect(routeLocation(tester), '/regles');

      expect(find.text(fr('Fiche « Informations produits et garanties »')), findsOneWidget);
      expect(find.text('La seule source des réponses de l’IA sur la matière, la qualité et la garantie.'), findsOneWidget);
      expect(tester.widget<EditableText>(qualityField).controller.text, seedRules().quality);
      expect(find.text(fr('241 / 1 000')), findsOneWidget);
      expect(find.text(fr('APERÇU · « WACH KAYN L’GARANTIE ? »')), findsOneWidget);
      expect(find.text(darija), findsOneWidget);

      expect(find.text('Phrases interdites'), findsOneWidget);
      expect(find.text('Vérifiées par le serveur avant chaque envoi. Une réponse qui les contient est bloquée.'), findsOneWidget);
      expect(chipLabels(tester), ['or massif', 'ne noircit jamais', 'garanti à vie', 'or 18 carats', '100 % hypoallergénique']);
      expect(find.text('Ex. garanti à vie'), findsOneWidget);
      expect(find.text(fr('3 réponses bloquées cette semaine, dont 2 pour « or massif ».')), findsOneWidget);

      expect(find.text('Échanges, retours et réclamations'), findsOneWidget);
      expect(find.textContaining('L’IA ne promet jamais d’échange ni de remboursement.'), findsOneWidget);
      expect(find.text('Votre politique (pour vous et votre équipe)'), findsOneWidget);
      expect(tester.widget<EditableText>(policyField).controller.text, seedRules().returnPolicy);
      expect(find.text(fr('Voir la file « À traiter »')), findsOneWidget);
      expect(find.text('Enregistrer'), findsOneWidget);

      // The two columns sit side by side.
      expect(tester.getTopLeft(find.text('Phrases interdites')).dx, greaterThan(tester.getTopLeft(find.text(fr('Fiche « Informations produits et garanties »'))).dx + 400));
    });

    testWidgets('mobile: one column, the banned phrases right after the preview', (tester) async {
      await pumpCodApp(tester, size: mobileSize);
      await tester.tap(find.text('Plus'));
      await settle(tester);
      await tapVisible(tester, find.text('Informations produits et règles'));
      expect(routeLocation(tester), '/regles');
      final label = find.text('Phrases interdites');
      expect(tester.getTopLeft(label).dx, tester.getTopLeft(find.text(fr('Fiche « Informations produits et garanties »'))).dx);
      expect(tester.getTopLeft(label).dy, greaterThan(tester.getBottomLeft(find.textContaining('Iyeh, kayn garantie')).dy));
    });
  });

  group('the quality sheet', () {
    testWidgets('the preview and the counter follow what is typed, and the rules keep it', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/regles');

      await tester.enterText(qualityField, 'Bijoux en acier inoxydable.');
      await settle(tester);
      expect((await rulesOf(tester, container)).quality, 'Bijoux en acier inoxydable.');
      expect(find.text(fr('27 / 1 000')), findsOneWidget);
      expect(find.text(darija), findsNothing);
      expect(
        find.text(fr('L’IA répondra uniquement avec ce que dit votre fiche : « Bijoux en acier inoxydable.… »')),
        findsOneWidget,
      );

      await tester.enterText(qualityField, 'Bijoux en acier. Couleur garantie 6 mois.');
      await settle(tester);
      expect(find.text(darija), findsOneWidget);
    });

    testWidgets('it stops at 1 000 characters', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/regles');
      await tester.enterText(qualityField, 'a' * 1200);
      await settle(tester);
      expect((await rulesOf(tester, container)).quality.length, 1000);
      expect(find.text(fr('1 000 / 1 000')), findsOneWidget);
    });
  });

  group('the banned phrases', () {
    testWidgets('a cross lets the AI say a phrase again; the toast says so', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/regles');
      await tester.tap(find.bySemanticsLabel('Retirer or massif'));
      await settle(tester);
      expect((await rulesOf(tester, container)).banned, ['ne noircit jamais', 'garanti à vie', 'or 18 carats', '100 % hypoallergénique']);
      expect(chipLabels(tester), isNot(contains('or massif')));
      expect(find.text(fr('« or massif » retirée des phrases interdites.')), findsOneWidget);
      await waitForToast(tester);
      semantics.dispose();
    });

    testWidgets('a phrase is added at the end, trimmed, with a toast; the field empties', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/regles');
      await tester.enterText(newBannedField, '  ne se démode jamais  ');
      await settle(tester);
      await tester.tap(find.text('Ajouter'));
      await settle(tester);
      expect((await rulesOf(tester, container)).banned.last, 'ne se démode jamais');
      expect(chipLabels(tester).last, 'ne se démode jamais');
      expect(find.text('Phrase interdite ajoutée. Le contrôle s’applique tout de suite.'), findsOneWidget);
      expect(tester.widget<EditableText>(newBannedField).controller.text, isEmpty);
      expect(find.text('Ex. garanti à vie'), findsOneWidget);
      await waitForToast(tester);
    });

    testWidgets('Enter adds the phrase too; an empty text adds nothing', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/regles');

      await tester.tap(find.text('Ajouter'));
      await settle(tester);
      await tester.enterText(newBannedField, '   ');
      await settle(tester);
      await tester.tap(find.text('Ajouter'));
      await settle(tester);
      expect((await rulesOf(tester, container)).banned.length, 5);
      expect(find.text('Phrase interdite ajoutée. Le contrôle s’applique tout de suite.'), findsNothing);

      await tester.enterText(newBannedField, 'garanti sans allergie');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect((await rulesOf(tester, container)).banned.last, 'garanti sans allergie');
      await waitForToast(tester);
    });

    testWidgets('parcours 4, rules side: a blocked reply leads to the phrase, lit up; it can be removed', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/questions?id=e3');
      await tapVisible(tester, find.text('Gérer les phrases interdites'));
      expect(routeLocation(tester), '/regles');

      final chips = tester.widgetList<CodChip>(find.byType(CodChip));
      expect([for (final chip in chips) if (chip.highlighted) chip.label], ['or massif']);

      await tester.tap(find.bySemanticsLabel('Retirer or massif'));
      await settle(tester);
      expect((await rulesOf(tester, container)).banned, isNot(contains('or massif')));
      await waitForToast(tester);
      semantics.dispose();
    });
  });

  group('the policy', () {
    testWidgets('what is typed is kept; « Enregistrer » confirms', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/regles');
      await tester.enterText(policyField, 'Échange possible sous 14 jours.');
      await settle(tester);
      expect((await rulesOf(tester, container)).returnPolicy, 'Échange possible sous 14 jours.');

      await tester.tap(find.text('Enregistrer'));
      await settle(tester);
      expect(find.text('Règles enregistrées. L’IA les applique dès maintenant.'), findsOneWidget);
      await waitForToast(tester);
    });

    testWidgets('« Voir la file « À traiter » » opens the requests for a human', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/regles');
      await tapVisible(tester, find.text(fr('Voir la file « À traiter »')));
      expect(routeLocation(tester), '/a-traiter');
    });
  });
}
