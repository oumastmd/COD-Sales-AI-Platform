import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

final l = lookupAppLocalizations(const Locale('fr'));

/// The line of a question: the customer, then the question as the data writes it (plain spaces).
String question(String customer, String text) => l.notifsQuestionBody(customer, text);

void main() {
  testWidgets('a kind of notification turned off in the settings is not shown', (tester) async {
    final container = await pumpCodApp(tester);
    final settings = await latest(tester, container, settingsProvider);
    await container.read(settingsRepositoryProvider).saveSettings(settings.copyWith(notifyQuestions: false, notifyBudget: false));
    await goTo(tester, container, '/notifications');
    expect(find.text('L’IA a une question'), findsNothing);
    expect(find.text('Budget du mois'), findsNothing);
    expect(find.text('Commande à valider'), findsNWidgets(3));
  });

  testWidgets('desktop: every waiting question and order, then the budget', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/notifications');
    expect(find.text('L’IA a une question'), findsNWidgets(4));
    expect(find.text(question('Sanaa T.', 'Bracelet reçu cassé')), findsOneWidget);
    expect(find.text(question('Imane R.', 'Vous livrez à Tiznit ?')), findsOneWidget);
    expect(find.text(question('Hajar M.', 'Le collier Étoile est en or véritable ?')), findsOneWidget);
    expect(find.text(question('Nora A.', 'Vous pouvez graver un prénom sur la bague ?')), findsOneWidget);
    expect(find.text(fr('il y a 2 h')), findsOneWidget);
    expect(find.text(fr('il y a 9 min')), findsOneWidget);

    expect(find.text('Commande à valider'), findsNWidgets(3));
    expect(find.text(fr('#1045 · Khadija E. · 218 DH')), findsOneWidget);
    expect(find.text(fr('#1043 · Kenza M. · 228 DH')), findsOneWidget);
    expect(find.text('il y a 2\u00A0h\u00A040'), findsOneWidget);

    expect(find.text('Budget du mois'), findsOneWidget);
    expect(find.text(fr('Vous avez utilisé 59 % du budget. Alerte prévue à 80 %.')), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('Écran verrouillé'), findsOneWidget);
    expect(find.text('Choisir les notifications'), findsOneWidget);
  });

  group('each one leads where it is handled', () {
    testWidgets('a question opens the question', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/notifications');
      await tester.tap(find.text(question('Imane R.', 'Vous livrez à Tiznit ?')));
      await settle(tester);
      expect(routeLocation(tester), '/questions');
      expect(find.text('Imane Rachidi'), findsOneWidget);
    });

    testWidgets('an order opens its validation', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/notifications');
      await tester.tap(find.text(fr('#1044 · Ghita B. · 194 DH')));
      await settle(tester);
      expect(routeLocation(tester), '/validation');
      expect(find.textContaining('Ghita'), findsWidgets);
    });

    testWidgets('the budget opens the costs; « Choisir les notifications » the settings; « Écran verrouillé » the lock screen', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/notifications');
      await tapVisible(tester, find.text('Budget du mois'));
      expect(routeLocation(tester), '/couts');

      await goTo(tester, container, '/notifications');
      await tapVisible(tester, find.text('Choisir les notifications'));
      expect(routeLocation(tester), '/reglages');

      await goTo(tester, container, '/notifications');
      await tester.tap(find.text('Écran verrouillé'));
      await settle(tester);
      expect(routeLocation(tester), '/verrouillage');
    });
  });

  testWidgets('what is handled leaves the centre: an answered question, a validated order', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/notifications');
    await container.read(orderRepositoryProvider).validate(1045);
    await settle(tester);
    expect(find.text('Commande à valider'), findsNWidgets(2));
    expect(find.text(fr('#1045 · Khadija E. · 218 DH')), findsNothing);
    expect((await latest(tester, container, escalationsProvider)).length, 4);
  });
}
