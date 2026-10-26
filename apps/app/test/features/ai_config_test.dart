import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/models/settings.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/ai_config/ai_config_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

Future<AiSettings> settingsOf(WidgetTester tester, ProviderContainer container) => latest(tester, container, settingsProvider);

/// The fields of the screen, in reading order: kind, profile, instructions, free delivery.
Finder field(int index) => find.byType(EditableText).at(index);

/// Typed text is saved once the seller pauses.
Future<void> pause(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await settle(tester);
}

void main() {
  group('« Configuration de l’IA »', () {
    testWidgets('the shop, the instructions, the tone, the negotiation, the fixed rules and the way to the sandbox', (tester) async {
      final container = await pumpCodApp(tester);
      await tapVisible(tester, find.text('Configuration de l’IA').first);
      expect(routeLocation(tester), '/configuration-ia');
      for (final title in ['La boutique', 'Instructions de vente', 'Ton et emojis', 'Négociation', 'Règles fixes de la plateforme', 'Essayer']) {
        await tester.ensureVisible(find.text(title));
        expect(find.text(title), findsOneWidget, reason: title);
      }
      // What the seller writes starts from the demo shop's profile.
      final settings = await settingsOf(tester, container);
      expect(tester.widget<EditableText>(field(0)).controller.text, settings.storeKind);
      expect(tester.widget<EditableText>(field(1)).controller.text, settings.storeProfile);
      expect(tester.widget<EditableText>(field(2)).controller.text, settings.aiInstructions);
      expect(find.text('Tester dans le bac à sable'), findsOneWidget);
    });

    testWidgets('typing saves after a pause, with the toast; the characters are counted', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/configuration-ia');

      await tester.enterText(field(0), 'Parfums et électroménager');
      await tester.enterText(field(1), 'Boutique de parfums pour femmes et de petit électroménager.');
      await tester.enterText(field(2), 'Termine chaque réponse par « Merci de votre confiance ! ».');
      // Nothing is written while the seller is still typing.
      expect(container.read(settingsProvider).requireValue.aiInstructions, isNot(contains('Merci de votre confiance')));
      await pause(tester);
      final saved = await settingsOf(tester, container);
      expect([saved.storeKind, saved.storeProfile, saved.aiInstructions], ['Parfums et électroménager', 'Boutique de parfums pour femmes et de petit électroménager.', 'Termine chaque réponse par « Merci de votre confiance ! ».']);
      expect(find.text('L’IA applique la nouvelle configuration dès le prochain message.'), findsOneWidget);
      expect(find.textContaining(fr('/ 4 000')), findsOneWidget);
    });

    testWidgets('leaving right after typing still saves what was typed', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/configuration-ia');
      await tester.enterText(field(2), 'Écrit juste avant de partir.');
      await goTo(tester, container, '/');
      expect(tester.takeException(), isNull);
      expect((await settingsOf(tester, container)).aiInstructions, 'Écrit juste avant de partir.');
    });

    testWidgets('a choice made while a field waits for its pause keeps both', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/configuration-ia');
      await tester.ensureVisible(field(3));
      await settle(tester);
      // Typed, then the negotiation chosen before the pause is over.
      await tester.enterText(field(3), '300');
      await tester.ensureVisible(find.text(fr('5 %')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text(fr('5 %')));
      await pause(tester);
      final saved = await settingsOf(tester, container);
      expect([saved.freeDeliveryFromDh, saved.negotiationMaxPercent], [300, 5]);
    });

    testWidgets('« Revenir au texte par défaut » puts the default instructions back and saves them', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/configuration-ia');
      await tester.enterText(field(2), 'Autre chose.');
      await pause(tester);
      expect((await settingsOf(tester, container)).aiInstructions, 'Autre chose.');

      await tapVisible(tester, find.text('Revenir au texte par défaut'));
      const standard = 'Sois chaleureuse et brève. Propose un produit complémentaire quand c’est naturel. Ne force jamais la vente.';
      expect(tester.widget<EditableText>(field(2)).controller.text, standard);
      expect((await settingsOf(tester, container)).aiInstructions, standard);
    });

    testWidgets('tone, emojis, negotiation and free delivery moved here and still count at once', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/configuration-ia');
      for (final tone in ['Imite la cliente', 'Chaleureux', 'Sobre']) {
        expect(find.text(tone), findsOneWidget, reason: tone);
      }
      await tapVisible(tester, find.text('Chaleureux'));
      expect((await settingsOf(tester, container)).tone, AiTone.warm);
      expect(find.text('Plus de formules de politesse, toujours court.'), findsOneWidget);
      await tapVisible(tester, find.text('Emojis dans les réponses'));
      expect((await settingsOf(tester, container)).emojis, isTrue);

      expect((await settingsOf(tester, container)).negotiationMaxPercent, 10);
      await tapVisible(tester, find.text('Aucune'));
      expect((await settingsOf(tester, container)).negotiationMaxPercent, 0);
      await tapVisible(tester, find.text(fr('15 %')));
      expect((await settingsOf(tester, container)).negotiationMaxPercent, 15);

      await tester.ensureVisible(find.text('Livraison offerte dès'));
      await tester.enterText(find.byType(TextField).last, '350');
      await pause(tester);
      expect((await settingsOf(tester, container)).freeDeliveryFromDh, 350);
      await tester.enterText(find.byType(TextField).last, '');
      await pause(tester);
      expect((await settingsOf(tester, container)).freeDeliveryFromDh, isNull);
    });

    testWidgets('the fixed rules are shown and cannot be edited', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/configuration-ia');
      final fieldsBefore = find.byType(EditableText).evaluate().length;
      await tester.ensureVisible(find.text('Règles fixes de la plateforme'));
      await settle(tester);
      await tester.ensureVisible(find.textContaining('Version des règles'));
      await settle(tester);
      expect(find.text(fr('Ces règles protègent vos prix et vos clientes : elles ne se modifient pas. L’IA les suit avant vos instructions.')), findsOneWidget);
      expect(find.textContaining('Tu ne calcules JAMAIS un total'), findsOneWidget);
      expect(find.text(fr('Version des règles : ${demoAiRules.version}')), findsOneWidget);
      // The rules are text to read, not a field: there are no more editable fields than the ones the seller fills in.
      expect(find.byType(EditableText).evaluate().length, fieldsBefore);
      expect(find.widgetWithText(TextField, 'Tu ne calcules'), findsNothing);
    });

    testWidgets('the sandbox is one tap away', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/configuration-ia');
      await tapVisible(tester, find.text('Tester dans le bac à sable'));
      expect(routeLocation(tester), '/bac-a-sable');
    });

    testWidgets('mobile: reachable from « Plus » and from the settings', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await tester.tap(find.text('Plus'));
      await settle(tester);
      await tapVisible(tester, find.text('Configuration de l’IA'));
      expect(routeLocation(tester), '/configuration-ia');
      await goTo(tester, container, '/reglages');
      await tapVisible(tester, find.text('Configuration de l’IA').last);
      expect(routeLocation(tester), '/configuration-ia');
    });
  });
}
