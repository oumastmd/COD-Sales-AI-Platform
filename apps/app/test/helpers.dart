import 'package:cod_sales_app/app/app.dart';
import 'package:cod_sales_app/app/router.dart';
import 'package:cod_sales_app/app/shell/app_shell.dart';
import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:cod_sales_app/theme/cod_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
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
        home: Directionality(
          textDirection: direction,
          child: Scaffold(body: child),
        ),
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

const desktopSize = Size(1280, 800);
const mobileSize = Size(390, 844);

/// Starts the whole app (router, shell, mock data) at [size]; returns its provider container.
Future<ProviderContainer> pumpCodApp(WidgetTester tester, {Size size = desktopSize}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const ProviderScope(child: CodApp()));
  await settle(tester);
  return ProviderScope.containerOf(tester.element(find.byType(AppShell)));
}

/// Path of the screen on top.
String routeLocation(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(CodApp))).read(routerProvider).routeInformationProvider.value.uri.path;

/// Scrolls [finder] into view, taps it and lets the screen settle.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}

/// The app's French typography applied to a plain-text expectation: a no-break space before `? ! : ; % »`,
/// after `«`, between a number and its unit, and inside thousands (`1 500 DH`).
String fr(String text) => text
    .replaceAllMapped(RegExp(r'[  ]([?!:;%»])'), (m) => ' ${m[1]}')
    .replaceAll(RegExp(r'«[  ]'), '« ')
    .replaceAllMapped(RegExp(r'(\d)[  ](DH|s|h|min|pts|j)\b'), (m) => '${m[1]} ${m[2]}')
    .replaceAllMapped(RegExp(r'(\d)[  ](\d{3})\b'), (m) => '${m[1]} ${m[2]}');

/// Current value of a repository stream: listens to it, lets the first value arrive, and reads it.
/// (Awaiting `.first` on the stream itself leaves a widget test hanging at teardown.)
Future<T> latest<T>(WidgetTester tester, ProviderContainer container, ProviderListenable<AsyncValue<T>> provider) async {
  container.listen(provider, (previous, next) {});
  await settle(tester);
  return container.read(provider).requireValue;
}
