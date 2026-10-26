import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/cod_tokens.dart';

/// A thin bar along the top of the screen while the app waits for the server: every action reacts at once, however long the
/// server takes. Silent (and drawn as nothing) when [pending] is 0.
class CodProgressBar extends StatelessWidget {
  const CodProgressBar({super.key, required this.pending});

  final ValueListenable<int> pending;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: pending,
      builder: (context, count, _) {
        if (count <= 0) return const SizedBox.shrink();
        return Semantics(
          label: AppLocalizations.of(context).commonLoading,
          child: LinearProgressIndicator(
            key: const ValueKey('cod-progress-bar'),
            minHeight: 3,
            color: context.cod.brandPrimary,
            backgroundColor: context.cod.brandPrimarySoft,
          ),
        );
      },
    );
  }
}
