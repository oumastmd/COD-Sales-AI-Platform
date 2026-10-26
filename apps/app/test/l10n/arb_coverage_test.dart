import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The Arabic interface must be complete: Flutter shows the French text for every key missing from `app_ar.arb`, which is how
/// screens and components stayed in French when the app was in Arabic. This test fails as soon as a key is added to
/// `app_fr.arb` without its Arabic text, or when a translation loses (or invents) a variable of the French text.
Map<String, dynamic> _arb(String name) => jsonDecode(File('lib/l10n/$name').readAsStringSync()) as Map<String, dynamic>;

Iterable<String> _keys(Map<String, dynamic> arb) => arb.keys.where((k) => !k.startsWith('@'));

/// The variables the French text declares (`@key.placeholders`).
Set<String> _declared(Map<String, dynamic> fr, String key) {
  final meta = fr['@$key'] as Map<String, dynamic>?;
  return {...((meta?['placeholders'] as Map<String, dynamic>?)?.keys ?? const <String>[])};
}

/// The variables a text uses: `{name}` or the `{name, plural, …}` / `{name, select, …}` that opens it.
Set<String> _used(String text, Set<String> declared) => {
  for (final name in declared)
    if (RegExp('\\{$name\\s*[,}]').hasMatch(text)) name,
};

void main() {
  final fr = _arb('app_fr.arb');
  final ar = _arb('app_ar.arb');

  test('every text of app_fr.arb has its Arabic text (and none is left over)', () {
    final missing = [for (final key in _keys(fr)) if (!ar.containsKey(key)) key];
    final leftOver = [for (final key in _keys(ar)) if (!fr.containsKey(key)) key];
    expect(missing, isEmpty, reason: '${missing.length} keys missing from app_ar.arb');
    expect(leftOver, isEmpty, reason: 'keys of app_ar.arb unknown to app_fr.arb');
    expect(_keys(ar).length, _keys(fr).length);
  });

  test('a translation uses the same variables as the French text', () {
    final problems = <String>[];
    for (final key in _keys(fr)) {
      final text = ar[key];
      if (text is! String) continue;
      final declared = _declared(fr, key);
      final inFrench = _used(fr[key] as String, declared);
      final inArabic = _used(text, declared);
      if (inFrench.length != inArabic.length || !inFrench.containsAll(inArabic)) {
        problems.add('$key: French uses $inFrench, Arabic uses $inArabic');
      }
    }
    expect(problems, isEmpty);
  });

  test('an Arabic plural has all the forms of the language (zero, one, two, few, many, other)', () {
    final problems = <String>[];
    for (final key in _keys(fr)) {
      final text = ar[key];
      if (text is! String || !text.contains(', plural,')) continue;
      for (final form in const ['=0', '=1', '=2', 'few', 'many', 'other']) {
        if (!text.contains('$form{')) problems.add('$key: no "$form" form');
      }
    }
    expect(problems, isEmpty);
  });

  test('no Arabic text is empty', () {
    expect([for (final key in _keys(ar)) if ((ar[key] as String).trim().isEmpty) key], isEmpty);
  });
}
