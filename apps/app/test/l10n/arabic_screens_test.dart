import 'dart:convert';
import 'dart:io';

import 'package:cod_sales_app/app/app_state.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// In Arabic every screen is read from right to left and shows no text of `app_fr.arb`: what stays French is the seller's own data
/// (names, products, messages), never an interface text.
String _plain(String text) => text.replaceAll(RegExp('[\\u200e\\u200f\\u2066-\\u2069]'), '').replaceAll('\u00a0', ' ').trim();

/// The French interface texts that have no variable and differ from their Arabic text. The sample customers, the introduction and the
/// suggested questions of the sandbox are the shop's own words (customers write in darija or French): the demo data repeats them.
Set<String> _frenchTexts() {
  Map<String, dynamic> arb(String name) => jsonDecode(File('lib/l10n/$name').readAsStringSync()) as Map<String, dynamic>;
  final fr = arb('app_fr.arb');
  final ar = arb('app_ar.arb');
  return {
    for (final e in fr.entries)
      if (!e.key.startsWith('@') &&
          !RegExp('^(sample|intro|sandboxSuggestion)').hasMatch(e.key) &&
          e.value is String &&
          !(e.value as String).contains('{') &&
          (e.value as String).length >= 4 &&
          _plain(e.value as String) != _plain('${ar[e.key]}'))
        _plain(e.value as String),
  };
}

/// The texts on screen, as the seller reads them.
List<String> _shown(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(find.byType(Text)))
    _plain(text.data ?? text.textSpan?.toPlainText() ?? ''),
];

const _screens = [
  '/',
  '/conversations',
  '/conversations/c1',
  '/questions',
  '/a-traiter',
  '/commandes',
  '/commandes/1045',
  '/validation',
  '/produits',
  '/categories',
  '/packs',
  '/villes',
  '/livreurs',
  '/configuration-ia',
  '/reglages',
  '/regles',
  '/appris',
  '/bac-a-sable',
  '/couts',
  '/statistiques',
  '/notifications',
  '/plus',
  '/bienvenue',
  '/connexion',
  '/verrouillage',
];

void main() {
  final french = _frenchTexts();

  for (final (name, size) in [('desktop', desktopSize), ('mobile', mobileSize)]) {
    group('in Arabic, $name', () {
      for (final path in _screens) {
        testWidgets('$path is right to left and shows no French interface text', (tester) async {
          final container = await pumpCodApp(tester, size: size);
          container.read(localeProvider.notifier).set(const Locale('ar'));
          container.read(routerProvider).go(path);
          await settle(tester);
          expect(Directionality.of(tester.element(find.byType(Text).first)), TextDirection.rtl);
          final leaks = {for (final t in _shown(tester)) if (french.contains(t)) t};
          expect(leaks, isEmpty, reason: 'French text on $path');
        });
      }
    });
  }

  testWidgets('in Arabic the questions and requests show the Arabic text the server wrote, in French the French one', (tester) async {
    final container = await pumpCodApp(tester);
    container.read(routerProvider).go('/questions');
    await settle(tester);
    expect(find.textContaining('première réclamation de Sanaa'), findsOneWidget);
    container.read(localeProvider.notifier).set(const Locale('ar'));
    await settle(tester);
    expect(find.textContaining('أول شكوى من سناء'), findsOneWidget);
    expect(find.text('وصل السوار مكسورًا'), findsOneWidget, reason: 'what her words mean, in Arabic');
    expect(find.textContaining('reçu le bracelet cassé'), findsNothing);
    expect(find.textContaining('première réclamation de Sanaa'), findsNothing);
    container.read(routerProvider).go('/a-traiter');
    await settle(tester);
    expect(find.text('وصل السوار مكسورًا. سناء تنتظر حلًا.'), findsOneWidget);
    container.read(routerProvider).go('/notifications');
    await settle(tester);
    expect(find.textContaining('هل توصلون إلى تزنيت؟'), findsWidgets);
  });
}
