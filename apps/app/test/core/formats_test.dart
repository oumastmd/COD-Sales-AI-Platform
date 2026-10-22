import 'dart:ui';

import 'package:cod_sales_app/core/clock.dart';
import 'package:cod_sales_app/core/formats.dart';
import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:cod_sales_app/ui/labels/time_labels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('fr'));
  final now = referenceNow;
  DateTime before(int minutes) => now.subtract(Duration(minutes: minutes));

  test('amounts use no-break spaces only (no U+202F, missing from the fonts)', () {
    expect(dh(1500), '1 500 DH');
    expect(dh(12345.5), '12 345,50 DH');
    expect(fmtNum(-42), '−42');
    expect(dh2(1.35), '1,35 DH');
    expect('${dh(1234567)}${fmtNum(1024)}'.contains(' '), isFalse);
  });

  test('Moroccan mobile numbers are normalized', () {
    expect(normalizeMoroccanPhone('0661234567'), '+212 661 23 45 67');
    expect(normalizeMoroccanPhone('+212 7 61 23 45 67'), '+212 761 23 45 67');
    expect(normalizeMoroccanPhone('06 61 23 45 67'), '+212 661 23 45 67');
    expect(normalizeMoroccanPhone('0561234567'), isNull);
    expect(normalizeMoroccanPhone('066123'), isNull);
  });

  test('relative times', () {
    String ago(int minutes) => timeAgo(l, before(minutes), now).replaceAll(' ', ' ');
    expect(ago(0), 'à l’instant');
    expect(ago(6), 'il y a 6 min');
    expect(ago(120), 'il y a 2 h');
    expect(ago(160), 'il y a 2 h 40');
    expect(ago(1590), 'hier');
    expect(ago(4300), 'il y a 3 j');
    expect(elapsedShort(l, before(160), now).replaceAll(' ', ' '), '2 h 40');
    expect(clockOrDay(l, before(9), now), '21:33');
    expect(clockOrDay(l, before(1500), now), 'hier');
    expect(dayOrDate(l, now, now), 'Aujourd’hui');
    expect(dayOrDate(l, DateTime.utc(2026, 10, 2), now), '02/10');
  });
}
