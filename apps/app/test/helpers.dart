import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:cod_sales_app/theme/cod_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps [child] inside the COD theme, French localizations and a ProviderScope.
Future<void> pumpCod(
  WidgetTester tester,
  Widget child, {
  ThemeData? theme,
  TextDirection direction = TextDirection.ltr,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: theme ?? CodTheme.light(),
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Directionality(textDirection: direction, child: Scaffold(body: child)),
      ),
    ),
  );
  await settle(tester);
}

/// Advances past entry animations; unlike pumpAndSettle it tolerates endless ones (spinners, skeletons).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}
