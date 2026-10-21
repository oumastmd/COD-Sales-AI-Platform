import 'package:cod_sales_app/app/app.dart';
import 'package:cod_sales_app/theme/cod_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('starts on an empty page with the COD light theme in French', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CodApp()));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(Scaffold));
    final theme = Theme.of(context);
    expect(theme.extension<CodColors>(), same(CodColors.light));
    expect(theme.scaffoldBackgroundColor, CodColors.light.bg);
    expect(Localizations.localeOf(context), const Locale('fr'));
  });
}
