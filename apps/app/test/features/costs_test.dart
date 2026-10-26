import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/data/providers.dart';
import 'package:cod_sales_app/data/streams.dart';
import 'package:cod_sales_app/features/costs/costs_state.dart';
import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

Future<void> goTo(WidgetTester tester, ProviderContainer container, String path) async {
  container.read(routerProvider).go(path);
  await settle(tester);
}

void main() {
  group('the month', () {
    testWidgets('what it cost against the budget, the projection, the cost of an order and of a conversation', (tester) async {
      final container = await pumpCodApp(tester);
      final summary = CostsSummary.of(await latest(tester, container, costsProvider), await latest(tester, container, shopStatsProvider));
      expect([summary.month.round(), summary.budget, summary.percent, summary.alertPercent], [882, 1500, 59, 80]);
      expect([summary.daysElapsed, summary.daysInMonth, summary.projection], [21, 31, 1302]);
      expect(summary.alerting, isFalse);
      expect(summary.projectionWithinBudget, isTrue);
      expect(summary.perOrder.toStringAsFixed(2), '1.47');
      expect(summary.perConversation.toStringAsFixed(2), '0.42');
      expect(summary.conversations, 2107);
      expect([summary.whatsapp.round(), summary.ai.round(), summary.hosting.round()], [591, 228, 63]);
      expect([summary.share(summary.whatsapp), summary.share(summary.ai), summary.share(summary.hosting)], [67, 26, 7]);
    });

    test('a month that outruns the budget says so', () {
      const summary = CostsSummary(
        month: 1300,
        budget: 1500,
        alertPercent: 80,
        daysElapsed: 21,
        daysInMonth: 31,
        orders: 600,
        conversations: 2000,
        whatsapp: 900,
        ai: 300,
        hosting: 100,
      );
      expect(summary.percent, 87);
      expect(summary.alerting, isTrue);
      expect(summary.projection, 1919);
      expect(summary.projectionWithinBudget, isFalse);
    });
  });

  group('the page', () {
    testWidgets('desktop: the month, the two figures, the 30 days, the split, the free share, the tips and the dearest conversations', (tester) async {
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/couts');
      expect(find.text('CE MOIS · OCTOBRE'), findsOneWidget);
      expect(find.text(fr('882 DH')), findsOneWidget);
      expect(find.text(fr('sur un budget de 1 500 DH')), findsOneWidget);
      expect(find.text(fr('59 % du budget')), findsOneWidget);
      expect(find.text(fr('Alerte à 80 %')), findsOneWidget);
      expect(find.text(fr('Projection fin octobre : environ 1 302 DH, sous le budget.')), findsOneWidget);

      expect(find.text('PAR COMMANDE'), findsOneWidget);
      expect(find.text(fr('1,47 DH')), findsOneWidget);
      expect(find.text(fr('Objectif : moins de 2 DH')), findsOneWidget);
      expect(find.text('PAR CONVERSATION'), findsOneWidget);
      expect(find.text(fr('0,42 DH')), findsOneWidget);
      expect(find.text(fr('2 107 conversations')), findsOneWidget);

      expect(find.text('30 derniers jours'), findsOneWidget);
      expect(find.text('22/09'), findsOneWidget);
      expect(find.text('21/10'), findsNWidgets(2), reason: 'the end of the axis and the day picked');
      expect(find.text(fr('14 commandes · 61 conversations · 85 % gratuites')), findsOneWidget);
      expect(find.text(fr('24,30 DH')), findsOneWidget);

      expect(find.text('D’où vient le coût'), findsOneWidget);
      expect(find.text('WhatsApp · messages payants'), findsOneWidget);
      expect(find.text(fr('591 DH')), findsOneWidget);
      expect(find.text('IA · réponses et vocaux'), findsOneWidget);
      expect(find.text(fr('228 DH')), findsOneWidget);
      expect(find.text('Hébergement'), findsOneWidget);
      expect(find.text(fr('63 DH')), findsOneWidget);

      expect(find.text('Conversations gratuites'), findsOneWidget);
      expect(find.text(fr('86 % gratuites')), findsOneWidget);
      expect(find.text(fr('14 % payantes')), findsOneWidget);
      expect(find.textContaining('fenêtre gratuite jusqu’à 7 jours'), findsOneWidget);
      expect(find.text('Comment dépenser moins'), findsOneWidget);
      expect(find.textContaining('Une seule confirmation par commande'), findsOneWidget);

      expect(find.text('Conversations les plus coûteuses'), findsOneWidget);
      expect(find.text('hors fenêtre gratuite'), findsNWidgets(3));
      expect(find.text('Ikram L. · Tanger'), findsOneWidget);
      expect(find.text(fr('0,44 DH')), findsWidgets);
      // The two columns sit side by side.
      expect(tester.getTopLeft(find.text('D’où vient le coût')).dx, greaterThan(tester.getTopLeft(find.text('30 derniers jours')).dx + 400));
    });

    testWidgets('mobile: one column', (tester) async {
      final container = await pumpCodApp(tester, size: mobileSize);
      await goTo(tester, container, '/couts');
      expect(tester.getTopLeft(find.text('D’où vient le coût')).dx, tester.getTopLeft(find.text('30 derniers jours')).dx);
      expect(tester.getTopLeft(find.text('D’où vient le coût')).dy, greaterThan(tester.getTopLeft(find.text('30 derniers jours')).dy));
    });
  });

  group('the 30 days', () {
    testWidgets('a bar for each day, today picked at first; another day shows its own figures', (tester) async {
      final semantics = tester.ensureSemantics();
      final container = await pumpCodApp(tester);
      await goTo(tester, container, '/couts');
      final days = (await latest(tester, container, costsProvider)).days;
      expect(find.bySemanticsLabel(RegExp(r'^\d\d/\d\d\s: ')), findsNWidgets(30));
      expect(container.read(selectedCostDayProvider), 29);

      final day = days[10];
      await tester.tap(find.bySemanticsLabel(RegExp('^${day.date.day.toString().padLeft(2, '0')}/${day.date.month.toString().padLeft(2, '0')}\\s: ')));
      await settle(tester);
      expect(container.read(selectedCostDayProvider), 10);
      expect(find.textContaining('${day.orders} commande'), findsOneWidget);
      expect(find.textContaining('${day.conversations} conversations'), findsOneWidget);
      expect(find.textContaining(fr('${day.freePercent} % gratuites')), findsWidgets);
      semantics.dispose();
    });
  });

  testWidgets('in Arabic the figures keep their order and the month is written in Arabic', (tester) async {
    final container = await pumpCodApp(tester);
    container.read(localeProvider.notifier).set(const Locale('ar'));
    await goTo(tester, container, '/couts');
    expect(find.text('هذا الشهر · أكتوبر'), findsOneWidget);
    expect(find.text('\u200e882\u00a0درهم\u200e'), findsOneWidget, reason: 'the kpi is isolated left to right');
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect(find.text('\u206659 %\u2069 من الميزانية'), findsOneWidget, reason: 'only the figure of the sentence is isolated');
    expect(find.text(ar.costsAlertAt('80')), findsOneWidget);
    expect(find.textContaining('أكتوبر'), findsWidgets);
  });

  testWidgets('parcours 10: the cost of a conversation, the cost of an order, then the costs with the free share', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/conversations/c12');
    expect(find.text(fr('Coût : 0,21 DH')), findsOneWidget, reason: 'the cost ticket of the conversation');

    await goTo(tester, container, '/commandes/1048');
    expect(find.text(fr('Coût de cette commande : 1,79 DH')), findsOneWidget, reason: 'the cost of the order, AI and WhatsApp');

    await goTo(tester, container, '/couts');
    expect(find.text('PAR COMMANDE'), findsOneWidget);
    expect(find.text('PAR CONVERSATION'), findsOneWidget);
    expect(find.text(fr('86 % gratuites')), findsOneWidget, reason: 'the share of WhatsApp messages that cost nothing');
    expect(find.text(fr('14 % payantes')), findsOneWidget);
  });

  testWidgets('a costly conversation opens', (tester) async {
    final container = await pumpCodApp(tester);
    await goTo(tester, container, '/couts');
    await tapVisible(tester, find.text('Ikram L. · Tanger'));
    expect(routeLocation(tester), startsWith('/conversations/'));
  });

  testWidgets('validating an order sends a WhatsApp template, which adds its cost to the day and to the month', (tester) async {
    final container = await pumpCodApp(tester);
    final before = CostsSummary.of(await latest(tester, container, costsProvider), await latest(tester, container, shopStatsProvider)).month;
    await container.read(orderRepositoryProvider).validate(1045);
    await settle(tester);
    final after = CostsSummary.of(await latest(tester, container, costsProvider), await latest(tester, container, shopStatsProvider)).month;
    expect(after - before, closeTo(0.21, 0.001));
  });
}
