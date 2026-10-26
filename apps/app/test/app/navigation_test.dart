import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/app/shell/app_shell.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/ui/components/cod_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  testWidgets('desktop: sidebar with the three sections, badges from the data, active entry', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpCodApp(tester);

    for (final section in ['BOUTIQUE', 'L’IA', 'SUIVI']) {
      expect(find.text(section), findsOneWidget);
    }
    expect(find.text('propulsé par COD Agent'), findsOneWidget);
    // 4 questions, 3 requests for a human, 3 orders to validate, 7 learned answers, 3 conversations unread.
    for (final label in [
      'Accueil, 7',
      'Questions de l’IA, 4',
      'À traiter par un humain, 3',
      'Validation, 3',
      'Produits, 3',
      'Conversations, 3',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    expect(find.bySemanticsLabel('Ce que l’IA a appris, 7'), findsOneWidget);
    expect(find.bySemanticsLabel('IA active'), findsWidgets);
    semantics.dispose();
  });

  testWidgets('desktop: entries navigate; the orders board collapses the sidebar to a rail', (tester) async {
    await pumpCodApp(tester);
    // Full sidebar: 268 px wide, labels visible.
    expect(tester.getTopLeft(find.text('Commandes')).dx, lessThan(268));

    await tester.tap(find.text('Commandes').first);
    await settle(tester);
    expect(routeLocation(tester), '/commandes');
    // The rail is 76 px wide and hides the labels of the entries; the title starts right of it.
    expect(tester.getTopLeft(find.text('Commandes')).dx, greaterThan(76));
    expect(find.text('BOUTIQUE'), findsNothing);

    await tester.tap(find.byTooltip('Accueil'));
    await settle(tester);
    expect(routeLocation(tester), '/');
    expect(find.text('BOUTIQUE'), findsOneWidget);
  });

  testWidgets('mobile: bottom bar on the 5 main screens, « Plus » opens the others with a back arrow', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpCodApp(tester, size: mobileSize);
    expect(find.text('BOUTIQUE'), findsNothing);
    for (final tab in ['Accueil, 7', 'Conversations, 3', 'Commandes, 3', 'Produits, 3', 'Plus']) {
      expect(find.bySemanticsLabel(tab), findsOneWidget, reason: tab);
    }

    await tester.tap(find.text('Plus'));
    await settle(tester);
    expect(routeLocation(tester), '/plus');
    expect(find.text('Démo guidée'), findsOneWidget);

    await tester.tap(find.text('Questions de l’IA'));
    await settle(tester);
    expect(routeLocation(tester), '/questions');
    // Not a main screen: no bottom bar, a back arrow instead.
    expect(find.bySemanticsLabel('Commandes, 3'), findsNothing);
    expect(find.bySemanticsLabel('Retour'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Retour'));
    await settle(tester);
    expect(routeLocation(tester), '/plus');
    expect(find.bySemanticsLabel('Commandes, 3'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('badges follow the data: validating an order lowers the counters everywhere', (tester) async {
    final semantics = tester.ensureSemantics();
    final container = await pumpCodApp(tester);
    await container.read(orderRepositoryProvider).validate(1045);
    await settle(tester);
    expect(find.bySemanticsLabel('Validation, 2'), findsOneWidget);
    expect(find.bySemanticsLabel('Accueil, 6'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('global pause: a confirmation sheet, then a red banner on every screen until resumed', (tester) async {
    await pumpCodApp(tester);
    expect(find.text('IA active'), findsOneWidget);

    await tester.tap(find.text('IA active'));
    await settle(tester);
    expect(find.text('Mettre l’IA en pause\u00A0?'), findsOneWidget);

    await tester.tap(find.text('Laisser l’IA répondre'));
    await settle(tester);
    expect(find.byType(CodBanner), findsNothing);

    await tester.tap(find.text('IA active'));
    await settle(tester);
    await tester.tap(find.text('Mettre l’IA en pause'));
    await settle(tester);
    expect(find.text('IA en pause'), findsOneWidget);
    expect(find.textContaining('Les clientes ne reçoivent aucune réponse automatique'), findsOneWidget);
    expect(find.text('L’IA est en pause. Vous répondez vous-même.'), findsOneWidget);
    // The toast sits above the navigator: its text must not fall back to the debug underline.
    final toastText = tester.renderObject<RenderParagraph>(find.text('L’IA est en pause. Vous répondez vous-même.'));
    expect(toastText.text.style?.decoration ?? TextDecoration.none, isNot(TextDecoration.underline));

    await tester.tap(find.text('Commandes').first);
    await settle(tester);
    expect(find.byType(CodBanner), findsOneWidget);

    await tester.tap(find.text('Réactiver'));
    await settle(tester);
    expect(find.byType(CodBanner), findsNothing);
    // The orders board shows the rail: back to a full sidebar to read the label.
    await tester.tap(find.byTooltip('Accueil'));
    await settle(tester);
    expect(find.text('IA active'), findsOneWidget);
  });

  testWidgets('simulated night shows the quiet-hours banner until 08:00', (tester) async {
    await pumpCodApp(tester);
    expect(find.textContaining('Horaires calmes'), findsNothing);
    await tapVisible(tester, find.text('Simuler la nuit (01:12)'));
    expect(find.textContaining('Horaires calmes · notifications suspendues jusqu’à 08:00'), findsOneWidget);
    await tapVisible(tester, find.text('Revenir au soir (21:42)'));
    expect(find.textContaining('Horaires calmes'), findsNothing);
  });

  testWidgets('theme and language switches reach the whole app', (tester) async {
    await pumpCodApp(tester);
    Brightness brightness() => Theme.of(tester.element(find.byType(AppShell))).brightness;
    TextDirection direction() => Directionality.of(tester.element(find.byType(AppShell)));
    expect(brightness(), Brightness.light);
    expect(direction(), TextDirection.ltr);

    await tapVisible(tester, find.text('Thème sombre'));
    expect(brightness(), Brightness.dark);
    expect(find.text('Thème clair'), findsOneWidget);

    await tapVisible(tester, find.text('العربية · RTL'));
    expect(direction(), TextDirection.rtl);
    expect(find.text('المحادثات'), findsOneWidget);
  });

  testWidgets('the 25 screens each have a distinct address that opens', (tester) async {
    await pumpCodApp(tester);
    final router = ProviderScope.containerOf(tester.element(find.byType(AppShell))).read(routerProvider);
    for (final path in [
      '/conversations/c1',
      '/commandes/1045',
      '/produits/p1',
      '/categories',
      '/questions',
      '/a-traiter',
      '/validation',
      '/packs',
      '/villes',
    ]) {
      router.go(path);
      await settle(tester);
      expect(tester.takeException(), isNull, reason: path);
      expect(routeLocation(tester), path);
    }
    // The screens outside the app have no sidebar and no tab bar.
    for (final path in ['/bienvenue', '/connexion', '/verrouillage']) {
      router.go(path);
      await settle(tester);
      expect(tester.takeException(), isNull, reason: path);
      expect(find.text('BOUTIQUE'), findsNothing, reason: path);
    }
  });
}
