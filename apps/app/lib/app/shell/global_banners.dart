import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formats.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_banner.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_list_state.dart';
import '../../ui/components/cod_icon.dart';
import '../app_state.dart';
import 'ai_pause.dart';

/// Banners above every screen: AI paused, quiet hours, offline.
class GlobalBanners extends ConsumerWidget {
  const GlobalBanners({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider).value;
    final quiet = ref.watch(quietHoursActiveProvider);
    final offline = ref.watch(listDisplayProvider) == ListDisplay.error || ref.watch(dataStateProvider).failing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (settings?.paused ?? false)
          CodBanner(
            text: l.bannerPaused,
            tone: CodBannerTone.paused,
            icon: CodIcons.pause,
            action: CodButton(
              label: l.bannerResume,
              size: CodButtonSize.small,
              variant: CodButtonVariant.outline,
              onPressed: () => toggleAiPause(context, ref),
            ),
          ),
        if (quiet)
          CodBanner(text: l.bannerQuiet('${pad2(settings?.quietEndHour ?? 8)}:00'), tone: CodBannerTone.quiet, icon: CodIcons.moon),
        if (offline) CodBanner(text: l.bannerOffline, tone: CodBannerTone.warning, icon: CodIcons.alert),
      ],
    );
  }
}
