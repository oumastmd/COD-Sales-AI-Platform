import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/welcome/welcome_state.dart';
import 'package:cod_sales_app/ui/components/cod_page_dots.dart';
import 'package:cod_sales_app/ui/components/cod_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

void main() {
  group('« Bienvenue »', () {
    testWidgets('three slides, each with its picture, its title and its text; the button changes on the last', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/bienvenue');
      expect(find.text('COD Agent'), findsOneWidget);
      expect(find.text('Passer'), findsOneWidget);
      expect(find.byType(CodPageDots), findsOneWidget);

      expect(find.text('1 / 3 · L’AGENT'), findsOneWidget);
      expect(find.text('Votre boutique répond toute seule.'), findsOneWidget);
      expect(find.text(fr('Salam, bch7al hadi ?')), findsOneWidget);
      expect(find.text(fr('Parure Lune b 199 DH. Kayna f doré o argenté.')), findsOneWidget);
      expect(find.text('Continuer'), findsOneWidget);

      await tester.tap(find.text('Continuer'));
      await settle(tester);
      expect(find.text('2 / 3 · VOUS'), findsOneWidget);
      expect(find.text('Vous gardez la main.'), findsOneWidget);
      expect(find.text('Question de l’IA'), findsOneWidget);
      expect(find.text(fr('« Vous pouvez graver un prénom sur la bague ? »')), findsOneWidget);
      expect(find.text('Retenir pour toutes'), findsOneWidget);
      expect(find.text('Cas particulier'), findsOneWidget);

      await tester.tap(find.text('Continuer'));
      await settle(tester);
      expect(find.text('3 / 3 · LES COMMANDES'), findsOneWidget);
      expect(find.text('Vous validez en un geste.'), findsOneWidget);
      expect(find.text('Khadija E. · Agadir'), findsOneWidget);
      expect(find.text(fr('218 DH')), findsOneWidget);
      expect(find.text('Valider la commande'), findsOneWidget);
      expect(find.text('Continuer'), findsNothing);
      expect(container.read(introPageProvider), 2);

      await tester.tap(find.text('Commencer'));
      await settle(tester);
      expect(routeLocation(tester), '/connexion');
    });

    testWidgets('« Passer » goes to the sign-in from any slide', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/bienvenue');
      await tester.tap(find.text('Passer'));
      await settle(tester);
      expect(routeLocation(tester), '/connexion');
    });

    testWidgets('the pictures are only pictures: the buttons in them do nothing', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      container.read(introPageProvider.notifier).set(2);
      await goTo(tester, container, '/bienvenue');
      await tester.tap(find.text('Valider la commande'), warnIfMissed: false);
      await settle(tester);
      expect(routeLocation(tester), '/bienvenue');
    });

    testWidgets('on desktop the column is centred, 460 px wide at most', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/bienvenue');
      final button = tester.getRect(find.text('Continuer'));
      expect(button.center.dx, closeTo(640, 1));
      expect(tester.getTopLeft(find.text('Passer')).dx, lessThan(860));
      expect(tester.getTopLeft(find.text('COD Agent')).dx, greaterThan(400));
    });
  });

  group('« Connexion »', () {
    testWidgets('the fields come filled in, the password is hidden', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/connexion');
      expect(find.text('Bon retour'), findsOneWidget);
      expect(find.text('Votre boutique répond toute seule, vous gardez la main.'), findsOneWidget);
      expect(find.text('Adresse e-mail'), findsOneWidget);
      expect(find.text('Mot de passe'), findsOneWidget);
      expect(find.text(fr('Mot de passe oublié ?')), findsOneWidget);
      expect(find.text('propulsé par COD Agent'), findsOneWidget);
      final fields = tester.widgetList<EditableText>(find.byType(EditableText)).toList();
      expect(fields.map((f) => f.controller.text), [demoEmail, demoPassword]);
      expect(fields.map((f) => f.obscureText), [false, true]);
      expect(find.byType(CodTextField), findsNWidgets(2));
    });

    testWidgets('« Se connecter » opens the app on the home screen and says so', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/connexion');
      await tester.tap(find.text('Se connecter'));
      await settle(tester);
      expect(routeLocation(tester), '/');
      expect(find.text(fr('Connectée. L’IA travaille depuis 3 h sans interruption.')), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
    });

    testWidgets('nothing is checked: whatever is typed, it opens', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/connexion');
      await tester.enterText(find.byType(EditableText).first, '');
      await tester.tap(find.text('Se connecter'));
      await settle(tester);
      expect(routeLocation(tester), '/');
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
    });

    testWidgets('« Se déconnecter » of « Plus » leads here', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/plus');
      await tapVisible(tester, find.text('Se déconnecter'));
      expect(routeLocation(tester), '/connexion');
    });
  });

  group('« Écran verrouillé »', () {
    testWidgets('the time and the day, the first two questions and the first order, no mention of quiet hours', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/verrouillage');
      expect(find.text('21:42'), findsOneWidget);
      expect(find.text('mercredi 21 octobre'), findsOneWidget);
      expect(find.textContaining('Horaires calmes'), findsNothing);
      expect(find.text('L’IA a une question'), findsNWidgets(2));
      expect(find.text('Commande à valider'), findsOneWidget);
      expect(find.text('COD AGENT'), findsNWidgets(3));
      expect(find.text('Répondre'), findsNWidgets(2));
      expect(find.text('Valider'), findsOneWidget);
      expect(find.text(fr('Sanaa T. : « Bracelet reçu cassé »')), findsOneWidget, reason: 'the oldest question comes first');
      expect(find.text('#1045 · Khadija E. · ${fr('218 DH')}'), findsOneWidget);
      expect(find.text('Ouvrir COD Agent'), findsOneWidget);
    });

    testWidgets('a question opens « Questions de l’IA » on that question, with the home screen behind it', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/verrouillage');
      await tester.tap(find.text('Répondre').first);
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 50));
      expect(routeLocation(tester), '/questions');
      expect(container.read(routerProvider).routeInformationProvider.value.uri.queryParameters['id'], 'e4');
      expect(container.read(routerProvider).canPop(), isTrue);
    });

    testWidgets('the order opens « Validation » on that order', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/verrouillage');
      await tester.tap(find.text('Valider'));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 50));
      expect(routeLocation(tester), '/validation');
      expect(container.read(routerProvider).routeInformationProvider.value.uri.queryParameters['order'], '1045');
    });

    testWidgets('« Ouvrir COD Agent » opens the home screen', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/verrouillage');
      await tester.tap(find.text('Ouvrir COD Agent'));
      await settle(tester);
      expect(routeLocation(tester), '/');
    });

    testWidgets('parcours 8: at night the time is 01:12, Thursday, and the notifications are kept until 08:00', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      container.read(simulatedNightProvider.notifier).set(true);
      await goTo(tester, container, '/verrouillage');
      expect(find.text('01:12'), findsOneWidget);
      expect(find.text('jeudi 22 octobre'), findsOneWidget);
      expect(find.text(fr('Horaires calmes : COD Agent vous préviendra à 08:00')), findsOneWidget);
      expect(find.text('L’IA a une question'), findsNWidgets(2));
    });

    testWidgets('with quiet hours switched off, the night does not hold the notifications back', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      final settings = await latest(tester, container, settingsProvider);
      await container.read(settingsRepositoryProvider).saveSettings(settings.copyWith(quietHoursOn: false));
      container.read(simulatedNightProvider.notifier).set(true);
      await goTo(tester, container, '/verrouillage');
      expect(find.text('01:12'), findsOneWidget);
      expect(find.textContaining('Horaires calmes'), findsNothing);
    });

    testWidgets('what is handled leaves the lock screen', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await container.read(orderRepositoryProvider).validate(1045);
      await goTo(tester, container, '/verrouillage');
      expect(find.text('Commande à valider'), findsOneWidget, reason: 'the next order to validate takes its place');
      expect(find.text('#1045 · Khadija E. · ${fr('218 DH')}'), findsNothing);
    });
  });
}
