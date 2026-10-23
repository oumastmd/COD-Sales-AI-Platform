import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/stats/stats_state.dart';
import 'package:cod_sales_app/theme/cod_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

Color colorOf(WidgetTester tester, String text) => tester.widget<Text>(find.text(text)).style!.color!;

void main() {
  testWidgets('desktop: eight figures with their change, then the curves and how the AI did', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/statistiques');
    expect(find.text('7 jours'), findsOneWidget);
    expect(find.text('30 jours'), findsOneWidget);
    final figures = {
      '1RE RÉPONSE': ['38 s', '−4 s'],
      'GÉRÉES SEULE PAR L’IA': ['86 %', '+2 pts'],
      'CONVERSION': ['31 %', '+1 pt'],
      'CONFIRMATION': ['92 %', '+3 pts'],
      'LIVRAISON': ['88 %', '−1 pt'],
      'RETOURS': ['6 %', '−2 pts'],
      'COÛT PAR COMMANDE': ['1,47 DH', 'objectif < 2 DH'],
      'CONVERSATIONS': ['3 045', '+9 %'],
    };
    for (final MapEntry(:key, :value) in figures.entries) {
      expect(find.text(key), findsOneWidget, reason: key);
      expect(find.text(fr(value[0])), findsOneWidget, reason: key);
      expect(find.text(fr(value[1])), findsOneWidget, reason: key);
    }
    // A change is green when it is welcome, red when it is not: delivery went down, the delay of the first reply too.
    final c = tester.element(find.text('LIVRAISON')).cod;
    expect(colorOf(tester, fr('−1 pt')), c.danger);
    expect(colorOf(tester, fr('−4 s')), c.success);
    expect(colorOf(tester, fr('−2 pts')), c.success);

    expect(find.text('Conversations et commandes par jour'), findsOneWidget);
    expect(find.text('22/09'), findsOneWidget);
    expect(find.text('21/10'), findsOneWidget);
    expect(find.text('Qualité de l’IA cette semaine'), findsOneWidget);
    for (final (label, value) in [
      ('Questions posées à vous', '15'),
      ('Réponses bloquées par le contrôle', '3'),
      ('Réponses retenues pour toutes', '7'),
      ('Vocaux transcrits', '47'),
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
      expect(find.text(value), findsWidgets, reason: label);
    }
    // Four tiles to a row on a wide window.
    expect(tester.getTopLeft(find.text('CONVERSION')).dy, tester.getTopLeft(find.text('1RE RÉPONSE')).dy);
    expect(tester.getTopLeft(find.text('LIVRAISON')).dy, greaterThan(tester.getTopLeft(find.text('1RE RÉPONSE')).dy));
  });

  testWidgets('mobile: two tiles to a row', (tester) async {
    final container = await pumpCodApp(tester, size: mobileSize);
    await goTo(tester, container, '/statistiques');
    expect(tester.getTopLeft(find.text('GÉRÉES SEULE PAR L’IA')).dy, tester.getTopLeft(find.text('1RE RÉPONSE')).dy);
    expect(tester.getTopLeft(find.text('CONVERSION')).dy, greaterThan(tester.getTopLeft(find.text('1RE RÉPONSE')).dy));
  });

  testWidgets('7 days: the count, the curves and the first date follow the period', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/statistiques');
    final days = (await latest(tester, container, costsProvider)).days;
    final week = days.sublist(days.length - 7).fold(0, (sum, d) => sum + d.conversations);

    await tester.tap(find.text('7 jours'));
    await settle(tester);
    expect(container.read(statsPeriodProvider), 7);
    expect(find.text('15/10'), findsOneWidget);
    expect(find.text('22/09'), findsNothing);
    expect(find.text(fr(week.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' '))), findsOneWidget);
    // Only the count changes: the other figures are the shop's.
    expect(find.text(fr('86 %')), findsOneWidget);

    await tester.tap(find.text('30 jours'));
    await settle(tester);
    expect(find.text('22/09'), findsOneWidget);
    expect(find.text(fr('3 045')), findsOneWidget);
  });

  testWidgets('a question waiting for the seller counts in « Questions posées à vous »', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/statistiques');
    expect(find.text('15'), findsWidgets);
    expect((await latest(tester, container, escalationsProvider)).length, 4, reason: '11 asked before + 4 open');
  });
}
