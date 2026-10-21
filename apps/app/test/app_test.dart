import 'package:cod_sales_app/app/app.dart';
import 'package:cod_sales_app/app/shell/app_shell.dart';
import 'package:cod_sales_app/theme/cod_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('starts on the home screen with the COD light theme in French', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: CodApp()));
    await settle(tester);

    final context = tester.element(find.byType(AppShell));
    final theme = Theme.of(context);
    expect(theme.extension<CodColors>(), same(CodColors.light));
    expect(theme.scaffoldBackgroundColor, CodColors.light.bg);
    expect(Localizations.localeOf(context), const Locale('fr'));
    expect(find.text('Accueil'), findsWidgets);
  });
}
