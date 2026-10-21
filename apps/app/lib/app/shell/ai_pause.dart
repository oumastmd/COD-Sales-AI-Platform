import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_toast.dart';

/// The global AI switch (`togglePause`): resumes at once, but asks before pausing.
Future<void> toggleAiPause(BuildContext context, WidgetRef ref) async {
  final settings = ref.read(settingsProvider).value;
  if (settings == null) return;
  final l = AppLocalizations.of(context);
  final repository = ref.read(settingsRepositoryProvider);
  final toast = ref.read(codToastProvider.notifier);
  if (settings.paused) {
    await repository.saveSettings(settings.copyWith(paused: false));
    toast.show(CodToastData(l.toastResumed));
    return;
  }
  final confirmed = await showCodSheet<bool>(context, title: l.pauseSheetTitle, builder: (context) => const _PauseSheet());
  if (confirmed != true) return;
  final latest = ref.read(settingsProvider).value ?? settings;
  await repository.saveSettings(latest.copyWith(paused: true));
  toast.show(CodToastData(l.toastPaused));
}

class _PauseSheet extends StatelessWidget {
  const _PauseSheet();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.pauseSheetText, style: CodText.body.copyWith(color: c.text)),
        const SizedBox(height: CodSpace.space4),
        Text(l.pauseSheetHint, style: CodText.bodySm.copyWith(color: c.textMuted)),
        const SizedBox(height: CodSpace.space4),
        CodButton(
          label: l.pauseConfirm,
          icon: CodIcons.pause,
          variant: CodButtonVariant.danger,
          size: CodButtonSize.large,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: CodSpace.space4),
        CodButton(label: l.pauseCancel, variant: CodButtonVariant.outline, block: true, onPressed: () => Navigator.of(context).pop(false)),
      ],
    );
  }
}
