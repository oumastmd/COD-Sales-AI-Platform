import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/formats.dart';
import '../data/providers.dart';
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
    final locale = ref.watch(localeProvider);
    // The number and date formats are plain functions: they follow the interface language through this.
    formatLanguage = locale.languageCode;
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: CodTheme.light(),
      darkTheme: CodTheme.dark(),
      // The prototype opens in light and in French; the sidebar and « Plus » switch both.
      themeMode: ref.watch(themeModeProvider),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => CodToastHost(
        child: CodPushHost(
          child: DemoHost(
            // Live mode: nothing is shown before we know whether a session exists, or screens would read a shop that is not there yet.
            child: ref.watch(membershipProvider).isLoading ? const _Waiting() : child!,
          ),
        ),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => ColoredBox(color: Theme.of(context).scaffoldBackgroundColor, child: const Center(child: CircularProgressIndicator()));
}
