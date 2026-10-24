import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config.dart';
import '../../app/app_state.dart';
import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../app/shell/nav_badges.dart';
import '../../app/shell/nav_entry.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../demo/demo_host.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_badge.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_switch.dart';

/// « Plus » (mobile): the demo, every screen outside the tab bar, display switches, sign-out.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final badges = ref.watch(navBadgesProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final arabic = ref.watch(localeProvider).languageCode == 'ar';
    final night = ref.watch(simulatedNightProvider);
    final live = ref.watch(appConfigProvider).isLive;

    Widget over(String label) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Semantics(
        header: true,
        child: Text(label.toUpperCase(), style: CodText.overline.copyWith(color: c.textMuted, letterSpacing: 0.88)),
      ),
    );

    Widget toggle(CodIcons icon, String label, bool value, VoidCallback onTap, {String? subtitle}) => CodListItem(
      leading: CodIcon(icon, color: c.text),
      title: label,
      subtitle: subtitle,
      onTap: onTap,
      trailing: ExcludeSemantics(
        child: CodSwitch(value: value, onChanged: (_) => onTap(), semanticLabel: label),
      ),
    );

    return CodScreen(
      title: l.navMore,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!live) _DemoTile(onTap: () => startDemo(ref)),
          for (final MapEntry(key: section, value: screens) in moreSections.entries) ...[
            over(section.label(l)),
            CodList(
              children: [
                for (final screen in screens)
                  () {
                    final (count, urgent) = entryBadge(screen, badges);
                    return CodListItem(
                      leading: CodIcon(screen.icon, color: c.text),
                      title: screen.label(l),
                      onTap: () => context.openScreen(screen),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (count > 0) ...[
                            CodBadge(count: count, variant: urgent ? CodBadgeVariant.danger : CodBadgeVariant.neutral),
                            const SizedBox(width: CodSpace.space3),
                          ],
                          CodIcon(CodIcons.chevronRight, size: CodSize.iconSm, color: c.textMuted),
                        ],
                      ),
                    );
                  }(),
              ],
            ),
          ],
          over(l.moreDisplay),
          CodList(
            children: [
              toggle(
                CodIcons.moon,
                l.themeDark,
                dark,
                () => ref.read(themeModeProvider.notifier).set(dark ? ThemeMode.light : ThemeMode.dark),
              ),
              toggle(CodIcons.globe, l.moreArabic, arabic, () => ref.read(localeProvider.notifier).set(Locale(arabic ? 'fr' : 'ar'))),
              if (!live)
                toggle(
                  CodIcons.clock,
                  l.nightSimulate,
                  night,
                  () => ref.read(simulatedNightProvider.notifier).set(!night),
                  subtitle: l.moreNightSubtitle,
                ),
            ],
          ),
          const SizedBox(height: CodSpace.space5),
          CodList(
            children: [
              CodListItem(
                leading: CodIcon(CodIcons.logout, color: c.danger),
                title: l.moreLogout,
                onTap: () async {
                  if (ref.read(appConfigProvider).isLive) {
                    // The router sends the seller back to the sign-in as soon as the session is gone.
                    await ref.read(authRepositoryProvider).signOut();
                  } else {
                    context.openTab(AppScreen.login);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// « Démo guidée » tile in the brand colour.
class _DemoTile extends StatelessWidget {
  const _DemoTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final radius = BorderRadius.circular(CodSpace.radiusLg);
    return CodPressable(
      onTap: onTap,
      borderRadius: radius,
      semanticLabel: l.demoGuided,
      builder: (context, state) => Container(
        // 1 px transparent border + 16 / 14 px padding, and `.tile` sets the gap to 4 px.
        padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4 + 1, vertical: 15),
        decoration: BoxDecoration(
          color: c.brandPrimary,
          borderRadius: radius,
          boxShadow: state.hovered ? CodShadows.level2(context.brightness) : CodShadows.level1(context.brightness),
        ),
        child: Row(
          children: [
            CodIcon(CodIcons.playCircle, size: CodSize.iconLg, color: c.onBrandPrimary),
            const SizedBox(width: CodSpace.space1),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.demoGuided, style: CodText.label.copyWith(color: c.onBrandPrimary)),
                  Text(l.moreDemoSubtitle, style: CodText.caption.copyWith(color: c.onBrandPrimary.withValues(alpha: 0.85))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
