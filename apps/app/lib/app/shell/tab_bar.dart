import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_badge.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_pressable.dart';
import '../navigation.dart';
import '../screens.dart';
import 'nav_badges.dart';
import 'nav_entry.dart';

/// Mobile bottom bar (`tabbar`): the 5 destinations, active one in a `primary-soft` pill.
class CodTabBar extends ConsumerWidget {
  const CodTabBar({super.key, required this.current});

  final AppScreen current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final badges = ref.watch(navBadgesProvider);
    final bottom = math.max(MediaQuery.paddingOf(context).bottom, CodProto.tabBarBottom);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l.navMain,
      child: Container(
        padding: EdgeInsets.fromLTRB(CodSpace.space1, 6, CodSpace.space1, bottom),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: Row(
          children: [
            for (final tab in AppScreen.tabs)
              Expanded(
                child: _Tab(
                  icon: tab.icon,
                  label: tab.label(l),
                  selected: current.tab == tab,
                  badge: tabBadge(tab, badges),
                  onTap: () => context.openTab(tab),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.icon, required this.label, required this.selected, required this.badge, required this.onTap});

  final CodIcons icon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final fg = selected ? c.brandPrimary : c.textMuted;
    return CodPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(CodSpace.radiusMd),
      semanticLabel: badge > 0 ? '$label, $badge' : label,
      selected: selected,
      scaleOnPress: false,
      builder: (context, state) => ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: CodProto.tabMinH),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: CodProto.tabIconW,
                height: CodProto.tabIconH,
                decoration: BoxDecoration(
                  color: selected ? c.brandPrimarySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(CodSpace.radiusFull),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    CodIcon(icon, color: fg),
                    if (badge > 0) PositionedDirectional(top: -3, end: 4, child: CodBadge(count: badge, small: true)),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CodText.labelSm.copyWith(fontSize: 10.5, height: 14 / 10.5, letterSpacing: -0.105, color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
