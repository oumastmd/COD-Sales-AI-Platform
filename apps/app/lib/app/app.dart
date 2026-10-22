import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../features/demo/demo_host.dart';
import '../theme/cod_theme.dart';
import '../ui/components/cod_toast.dart';
import 'app_state.dart';
import 'push_notice.dart';
import 'router.dart';

class CodApp extends ConsumerWidget {
  const CodApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: CodTheme.light(),
      darkTheme: CodTheme.dark(),
      // The prototype opens in light and in French; the sidebar and « Plus » switch both.
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(localeProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => CodToastHost(child: CodPushHost(child: DemoHost(child: child!))),
      debugShowCheckedModeBanner: false,
    );
  }
}
