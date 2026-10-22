import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/app_state.dart';
import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/components/cod_toast.dart';

/// Greeting with the date, the demo shortcut and the notification bell.
class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key, required this.notificationCount});

  final int notificationCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final desktop = context.isDesktop;
    final night = ref.watch(simulatedNightProvider);
    final locale = Localizations.localeOf(context).toString();
    // Simulated night is Thursday 22 October, 01:12; the app clock stays on the evening.
    final moment = night ? DateTime.utc(referenceNow.year, referenceNow.month, referenceNow.day + 1, 1, 12) : ref.watch(clockProvider);
    final date = DateFormat.MMMMEEEEd(locale).format(moment);
    final label = l.homeDate('${date.substring(0, 1).toUpperCase()}${date.substring(1)}', hhmm(moment));
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        desktop ? CodSpace.space8 : CodSpace.space4,
        18,
        desktop ? CodSpace.space8 : CodSpace.space4,
        desktop ? 12 : 8,
      ),
      constraints: const BoxConstraints(minHeight: CodProto.appbarMinH),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CodOverline(label),
                const SizedBox(height: CodSpace.space1),
                Semantics(
                  header: true,
                  child: Text(l.homeGreeting, style: (desktop ? CodText.displayLg : CodText.displaySm).copyWith(color: c.text)),
                ),
              ],
            ),
          ),
          CodIconButton(
            icon: CodIcons.playCircle,
            semanticLabel: l.homeDemoLabel,
            onPressed: () => ref.read(codToastProvider.notifier).show(CodToastData(l.demoComingSoon)),
          ),
          CodIconButton(
            icon: CodIcons.bell,
            semanticLabel: l.navNotifications,
            badge: notificationCount,
            onPressed: () => context.openScreen(AppScreen.notifications),
          ),
        ],
      ),
    );
  }
}
