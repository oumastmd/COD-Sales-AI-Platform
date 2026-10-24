import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/streams.dart';
import '../config.dart';
import '../../features/demo/demo_host.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_badge.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_app_mark.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_pulse.dart';
import '../../ui/components/cod_switch.dart';
import '../app_state.dart';
import '../navigation.dart';
import '../screens.dart';
import 'ai_pause.dart';
import 'nav_badges.dart';
import 'nav_entry.dart';

/// Desktop sidebar (`side`): shop, AI switch, the three sections, display switches.
/// [rail] collapses it to icons (76 px), as on the orders board.
class SideNav extends ConsumerWidget {
  const SideNav({super.key, required this.current, this.rail = false});

  final AppScreen current;
  final bool rail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final badges = ref.watch(navBadgesProvider);
    final settings = ref.watch(settingsProvider).value;
    final paused = settings?.paused ?? false;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final arabic = ref.watch(localeProvider).languageCode == 'ar';
    final night = ref.watch(simulatedNightProvider);

    final items = <Widget>[
      _Header(shopName: settings?.shopName ?? '', rail: rail),
      _PauseSwitch(paused: paused, rail: rail, onTap: () => toggleAiPause(context, ref)),
      for (final MapEntry(key: section, value: screens) in sideSections.entries) ...[
        _SectionHeader(label: section.label(l), rail: rail),
        for (final screen in screens)
          () {
            final (count, urgent) = entryBadge(screen, badges);
            return _NavItem(
              icon: screen.icon,
              label: screen.label(l),
              selected: current.sideEntry == screen,
              badge: count,
              urgent: urgent,
              rail: rail,
              onTap: () => context.openTab(screen),
            );
          }(),
      ],
      const SizedBox(height: CodSpace.space4),
    ];
    // The guided demo and the simulated night only exist on the demo data: a real shop has its real clock.
    final live = ref.watch(appConfigProvider).isLive;
    final footer = [
      if (!live) _NavItem(icon: CodIcons.playCircle, label: l.demoGuided, rail: rail, onTap: () => startDemo(ref)),
      _NavItem(
        icon: dark ? CodIcons.sun : CodIcons.moon,
        label: dark ? l.themeLight : l.themeDark,
        rail: rail,
        onTap: () => ref.read(themeModeProvider.notifier).set(dark ? ThemeMode.light : ThemeMode.dark),
      ),
      _NavItem(
        icon: CodIcons.globe,
        label: arabic ? l.languageToFrench : l.languageToArabic,
        rail: rail,
        onTap: () => ref.read(localeProvider.notifier).set(Locale(arabic ? 'fr' : 'ar')),
      ),
      if (!live)
        _NavItem(
          icon: CodIcons.moon,
          label: night ? l.nightBack : l.nightSimulate,
          rail: rail,
          onTap: () => ref.read(simulatedNightProvider.notifier).set(!night),
        ),
    ];

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l.navMain,
      child: Container(
        width: rail ? CodProto.sidebarRailW : CodLayout.sidebarW,
        decoration: BoxDecoration(
          color: c.surface,
          border: BorderDirectional(end: BorderSide(color: c.border)),
        ),
        // The display switches stay at the bottom; the whole sidebar scrolls when the window is short.
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: CodSpace.space4),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 2 * CodSpace.space4),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: rail ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
                  children: [..._spaced(items, rail), const Spacer(), ..._spaced(footer, rail)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Items 2 px apart (`gap: 2px`), centred in the collapsed rail.
List<Widget> _spaced(List<Widget> items, bool rail) => [
  for (final item in items)
    Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: rail ? Center(child: item) : item,
    ),
];

class _Header extends StatelessWidget {
  const _Header({required this.shopName, required this.rail});

  final String shopName;
  final bool rail;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final logo = CodAppMark(semanticLabel: l.appTitle);
    if (rail) return Padding(padding: const EdgeInsets.only(top: 4, bottom: 14), child: logo);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 14),
      child: Row(
        children: [
          logo,
          const SizedBox(width: CodSpace.space2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shopName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CodText.subheading.copyWith(color: c.text),
                ),
                Text(l.sidebarPoweredBy, style: CodText.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// « IA active » card with the status dot and the switch (`sidepause`).
class _PauseSwitch extends StatelessWidget {
  const _PauseSwitch({required this.paused, required this.rail, required this.onTap});

  final bool paused;
  final bool rail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final label = paused ? l.aiPaused : l.aiActive;
    final radius = BorderRadius.circular(CodSpace.radiusLg);
    return Padding(
      padding: const EdgeInsets.only(bottom: CodSpace.space2),
      child: CodPressable(
        onTap: onTap,
        borderRadius: radius,
        semanticLabel: label,
        toggled: !paused,
        builder: (context, state) => ExcludeSemantics(
          child: Container(
            width: rail ? 48 : null,
            constraints: const BoxConstraints(minHeight: CodSize.touchTarget),
            // 44 px in all, as measured on the prototype (a 32 px switch plus 5 px each side and the border).
            padding: rail ? const EdgeInsets.all(14) : const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: 5),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.border),
              borderRadius: radius,
            ),
            child: rail
                ? Center(child: CodPulse(paused: paused))
                : Row(
                    children: [
                      CodPulse(paused: paused),
                      const SizedBox(width: CodSpace.space2),
                      Expanded(
                        child: Text(label, style: CodText.label.copyWith(color: c.text)),
                      ),
                      const SizedBox(width: CodSpace.space2),
                      CodSwitch(value: !paused, onChanged: (_) => onTap(), semanticLabel: label),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.rail});

  final String label;
  final bool rail;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    if (rail) {
      // The collapsed header keeps the 22 px line box of its hidden text under the 1 px rule (`font-size: 0` leaves `line-height`).
      return Container(
        width: 40,
        height: 23,
        margin: const EdgeInsets.symmetric(vertical: CodSpace.space2),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
      );
    }
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(CodSpace.space3, 14, CodSpace.space3, 6),
      child: Semantics(
        header: true,
        // The text keeps the page's 22 px line height (`.navh` sets only the font size): the header is 42 px high.
        child: Text(label.toUpperCase(), style: CodText.overline.copyWith(color: c.textMuted, letterSpacing: 0.88, height: 22 / 11)),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.badge = 0,
    this.urgent = false,
    this.rail = false,
  });

  final CodIcons icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final int badge;
  final bool urgent;
  final bool rail;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: rail ? label : '',
    excludeFromSemantics: true,
    child: CodPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(CodSpace.radiusMd),
      semanticLabel: badge > 0 ? '$label, $badge' : label,
      selected: selected,
      scaleOnPress: false,
      // The pressable carries the label; the visuals are not read a second time.
      builder: (context, state) => ExcludeSemantics(child: _visual(context, state)),
    ),
  );

  Widget _visual(BuildContext context, CodPressState state) {
    final c = context.cod;
    final radius = BorderRadius.circular(CodSpace.radiusMd);
    final variant = urgent ? CodBadgeVariant.danger : CodBadgeVariant.neutral;
    final fg = selected ? c.brandPrimary : (state.hovered ? c.text : c.textMuted);
    final bg = selected ? c.brandPrimarySoft : (state.hovered ? c.surfaceHover : Colors.transparent);
    if (rail) {
      return Container(
        width: 48,
        height: CodSize.touchTarget,
        decoration: BoxDecoration(color: bg, borderRadius: radius),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            CodIcon(icon, color: fg),
            if (badge > 0)
              PositionedDirectional(
                top: 2,
                end: -2,
                child: CodBadge(count: badge, variant: variant, tiny: true),
              ),
          ],
        ),
      );
    }
    return Container(
      constraints: const BoxConstraints(minHeight: CodProto.sideNavItemH),
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3),
      decoration: BoxDecoration(color: bg, borderRadius: radius),
      child: Row(
        children: [
          CodIcon(icon, color: fg),
          const SizedBox(width: CodSpace.space3),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CodText.label.copyWith(color: fg),
            ),
          ),
          if (badge > 0) ...[const SizedBox(width: CodSpace.space3), CodBadge(count: badge, variant: variant)],
        ],
      ),
    );
  }
}
