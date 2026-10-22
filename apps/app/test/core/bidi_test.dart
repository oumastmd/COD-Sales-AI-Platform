import 'package:cod_sales_app/core/bidi.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs [probe] in a [direction] interface.
Future<T> inDirection<T>(WidgetTester tester, TextDirection direction, T Function(BuildContext) probe) async {
  late T result;
  await tester.pumpWidget(
    Directionality(
      textDirection: direction,
      child: Builder(
        builder: (context) {
          result = probe(context);
          return const SizedBox();
        },
      ),
    ),
  );
  return result;
}

void main() {
  test('isolateLtr wraps a value in left-to-right isolate marks', () {
    expect(isolateLtr('882 DH'), '\u2066882 DH\u2069');
  });

  group('ltr', () {
    testWidgets('left-to-right text is left as it is', (tester) async {
      expect(await inDirection(tester, TextDirection.ltr, (c) => c.ltr('882 DH')), '882 DH');
    });

    testWidgets('right-to-left text isolates the value', (tester) async {
      expect(await inDirection(tester, TextDirection.rtl, (c) => c.ltr('882 DH')), '\u2066882 DH\u2069');
    });
  });

  group('ltrIn', () {
    testWidgets('left-to-right text is left as it is', (tester) async {
      expect(await inDirection(tester, TextDirection.ltr, (c) => c.ltrIn('86 % gratuites', '86 %')), '86 % gratuites');
    });

    testWidgets('right-to-left text isolates only the part', (tester) async {
      expect(await inDirection(tester, TextDirection.rtl, (c) => c.ltrIn('86 % gratuites', '86 %')), '\u206686 %\u2069 gratuites');
      expect(await inDirection(tester, TextDirection.rtl, (c) => c.ltrIn('Alerte à 80 %', '80 %')), 'Alerte à \u206680 %\u2069');
    });

    testWidgets('only the first occurrence is isolated, and a missing part changes nothing', (tester) async {
      expect(await inDirection(tester, TextDirection.rtl, (c) => c.ltrIn('4 sur 4', '4')), '\u20664\u2069 sur 4');
      expect(await inDirection(tester, TextDirection.rtl, (c) => c.ltrIn('gratuites', '86 %')), 'gratuites');
      expect(await inDirection(tester, TextDirection.rtl, (c) => c.ltrIn('gratuites', '')), 'gratuites');
    });
  });

  group('autoDirection', () {
    test('follows the first strong character, and falls back for text without letters', () {
      expect(autoDirection('Bonjour', fallback: TextDirection.rtl), TextDirection.ltr);
      expect(autoDirection('مرحبا'), TextDirection.rtl);
      expect(autoDirection('12 : 30', fallback: TextDirection.rtl), TextDirection.rtl);
    });
  });
}
