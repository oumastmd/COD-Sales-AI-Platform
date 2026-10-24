import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/models/settings.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

Future<AiSettings> settingsOf(WidgetTester tester, ProviderContainer container) async =>
    (await latest(tester, container, settingsProvider));

void main() {
  testWidgets('desktop: the pause card, the tone, quiet hours, notifications and the way on', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/reglages');
    expect(find.text('L’IA répond aux clientes'), findsOneWidget);
    expect(find.text('Coupez-la d’un geste, partout dans l’application.'), findsOneWidget);
    for (final title in ['Boutique et ton', 'Horaires calmes et alertes', 'Notifications push', 'Aller plus loin']) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    expect(find.text('COD Agent'), findsWidgets);
    expect(find.text(fr('Affiché aux clientes. « propulsé par COD Agent » reste en petit.')), findsOneWidget);
    for (final tone in ['Imite la cliente', 'Chaleureux', 'Sobre']) {
      expect(find.text(tone), findsOneWidget, reason: tone);
    }
    expect(find.text('Neutre, reprend la langue et le style de la cliente (par défaut).'), findsOneWidget);
    expect(find.text('Emojis dans les réponses'), findsOneWidget);
    expect(find.text(fr('« Ouverture du colis autorisée »')), findsOneWidget);
    expect(find.text('Horaires calmes'), findsOneWidget);
    expect(find.text('23:00'), findsOneWidget);
    expect(find.text('08:00'), findsOneWidget);
    for (final delay in ['5 min', '15 min', '30 min', '1 h']) {
      expect(find.text(fr(delay)), findsOneWidget, reason: delay);
    }
    for (final title in ['Questions de l’IA', 'Commandes à valider', 'Alerte de budget', 'Récapitulatif du soir']) {
      expect(find.text(title), findsWidgets, reason: title);
    }
    expect(find.text(fr('À 80 % du budget du mois')), findsOneWidget);
    expect(find.text('Qualité et règles'), findsWidgets);
  });

  testWidgets('mobile', (tester) async {
    final container = await pumpCodApp(tester, size: mobileSize);
    await goTo(tester, container, '/reglages');
    expect(find.text('L’IA répond aux clientes'), findsOneWidget);
    await tapVisible(tester, find.text('Sobre'));
    expect((await settingsOf(tester, container)).tone, AiTone.sober);
  });

  testWidgets('each change counts at once: shop, tone, emojis, parcel, quiet hours, fallback, notifications', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/reglages');

    await tester.enterText(find.byType(EditableText).first, 'Bijoux Salma');
    await settle(tester);
    expect((await settingsOf(tester, container)).shopName, 'Bijoux Salma');
    expect(find.text('Bijoux Salma'), findsWidgets);

    await tapVisible(tester, find.text('Chaleureux'));
    expect((await settingsOf(tester, container)).tone, AiTone.warm);
    expect(find.text('Plus de formules de politesse, toujours court.'), findsOneWidget);
    expect(find.text('Neutre, reprend la langue et le style de la cliente (par défaut).'), findsNothing);

    await tapVisible(tester, find.text('Emojis dans les réponses'));
    expect((await settingsOf(tester, container)).emojis, isTrue);
    await tapVisible(tester, find.text(fr('« Ouverture du colis autorisée »')));
    expect((await settingsOf(tester, container)).parcelOpeningAllowed, isFalse);
    await tapVisible(tester, find.text('Horaires calmes'));
    expect((await settingsOf(tester, container)).quietHoursOn, isFalse);

    await tapVisible(tester, find.text(fr('30 min')));
    expect((await settingsOf(tester, container)).fallbackMinutes, 30);
    await tapVisible(tester, find.text(fr('1 h')));
    expect((await settingsOf(tester, container)).fallbackMinutes, 60);

    await tapVisible(tester, find.text('Récapitulatif du soir'));
    expect((await settingsOf(tester, container)).notifyEveningRecap, isTrue);
    await tapVisible(tester, find.text('Alerte de budget'));
    expect((await settingsOf(tester, container)).notifyBudget, isFalse);
  });

  testWidgets('negotiation: how far the AI may haggle, and the basket from which delivery is free', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/reglages');
    expect(find.text('Négociation'), findsOneWidget);
    expect(find.text('Remise maximale que l’IA peut accorder'), findsOneWidget);
    expect((await settingsOf(tester, container)).negotiationMaxPercent, 10);
    expect((await settingsOf(tester, container)).freeDeliveryFromDh, isNull);

    await tapVisible(tester, find.text('Aucune'));
    expect((await settingsOf(tester, container)).negotiationMaxPercent, 0);
    await tapVisible(tester, find.text(fr('15 %')));
    expect((await settingsOf(tester, container)).negotiationMaxPercent, 15);

    await tester.ensureVisible(find.text('Livraison offerte dès'));
    await tester.enterText(find.byType(TextField).last, '350');
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect((await settingsOf(tester, container)).freeDeliveryFromDh, 350);
    await tester.enterText(find.byType(TextField).last, '');
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect((await settingsOf(tester, container)).freeDeliveryFromDh, isNull);
  });

  testWidgets('the quiet hours are picked from a list of hours', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/reglages');
    await tapVisible(tester, find.text('23:00'));
    await tester.tap(find.text('22:00').last);
    await settle(tester);
    expect((await settingsOf(tester, container)).quietStartHour, 22);

    await tapVisible(tester, find.text('08:00'));
    await tester.tap(find.text('09:00').last);
    await settle(tester);
    expect((await settingsOf(tester, container)).quietEndHour, 9);
  });

  testWidgets('parcours 7: pausing from the settings shows the red banner everywhere; resuming removes it', (tester) async {
    final semantics = tester.ensureSemantics();
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/reglages');
    await tester.tap(find.bySemanticsLabel('IA active').last);
    await settle(tester);
    expect(find.text(fr('Mettre l’IA en pause ?')), findsOneWidget);
    await tester.tap(find.text('Mettre l’IA en pause'));
    await settle(tester);

    expect((await settingsOf(tester, container)).paused, isTrue);
    expect(find.text('L’IA est en pause'), findsOneWidget);
    expect(find.text('Aucune réponse automatique. Réactivez-la d’un geste.'), findsOneWidget);
    expect(find.textContaining('L’IA est en pause. Les clientes ne reçoivent aucune réponse automatique.'), findsOneWidget);

    await goTo(tester, container, '/');
    expect(find.textContaining('L’IA est en pause. Les clientes ne reçoivent aucune réponse automatique.'), findsOneWidget);
    await tester.tap(find.textContaining('Réactiver').first);
    await settle(tester);
    expect((await settingsOf(tester, container)).paused, isFalse);
    expect(find.textContaining('L’IA est en pause. Les clientes ne reçoivent aucune réponse automatique.'), findsNothing);
    semantics.dispose();
  });

  testWidgets('« Aller plus loin » leads to the rules, what the AI learned and the sandbox', (tester) async {
    final container = await pumpCodApp(tester);
    for (final (label, route) in [('Qualité et règles', '/regles'), ('Ce que l’IA a appris', '/appris'), ('Bac à sable', '/bac-a-sable')]) {
      await goTo(tester, container, '/reglages');
      await tapVisible(tester, find.text(label).last);
      expect(routeLocation(tester), route, reason: label);
    }
  });
}
