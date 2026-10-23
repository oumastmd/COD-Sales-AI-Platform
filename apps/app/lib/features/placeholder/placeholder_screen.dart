import 'package:flutter/material.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/display_text.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';

/// Empty screen with its title, until the step that builds it.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.screen});

  final AppScreen screen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return CodScreen(
      title: screen.label(l),
      body: Text(l.screenComingSoon, style: CodText.bodySm.copyWith(color: context.cod.textMuted)),
    );
  }
}

/// Welcome, sign-in and lock screens, outside the app frame; one button enters the app.
class OutsidePlaceholderScreen extends StatelessWidget {
  const OutsidePlaceholderScreen({super.key, required this.screen});

  final AppScreen screen;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return ColoredBox(
      color: c.bg,
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.all(CodSpace.space6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(screen.label(l), style: context.display(CodText.titleLg).copyWith(color: c.text)),
                    ),
                    const SizedBox(height: CodSpace.space2),
                    Text(l.screenComingSoon, style: CodText.bodySm.copyWith(color: c.textMuted)),
                    const SizedBox(height: CodSpace.space6),
                    CodButton(label: l.enterApp, size: CodButtonSize.large, onPressed: () => context.openTab(AppScreen.home)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
