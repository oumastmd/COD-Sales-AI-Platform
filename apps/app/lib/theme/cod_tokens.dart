import 'package:flutter/material.dart';

import 'cod_theme.dart';

/// Tokens from design-system/tokens.json that the generated cod_theme.dart does not export.
abstract final class CodSize {
  static const double touchTarget = 44;
  static const double controlH = 44;
  static const double controlHDense = 36;
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double avatarTiny = 18;
  static const double avatarSm = 28;
  static const double avatarMd = 40;
  static const double avatarLg = 56;
  static const double thumb = 48;
}

abstract final class CodLayout {
  static const double marginMobile = 16;
  static const double marginTablet = 24;
  static const double marginDesktop = 32;
  static const double gutterMobile = 12;
  static const double gutterTablet = 16;
  static const double gutterDesktop = 24;
  static const double appbarH = 56;
  static const double bottomnavH = 64;

  /// 268 in the prototype; tokens.json says 248 (see MIGRATION_NOTES.md: the prototype wins).
  static const double sidebarW = 268;
  static const double contentMax = 1440;
}

abstract final class CodBreakpoint {
  static const double tablet = 600;

  /// Single mobile/desktop threshold of the app (sidebar, two-pane views).
  static const double desktop = 1024;
  static const double wide = 1440;
}

abstract final class CodOpacity {
  static const double disabled = 0.48;
  static const double dragGhost = 0.4;
}

/// Prototype dimensions outside the token scale. The prototype is the visual contract,
/// so components use these where it differs from bundle.css (listed in MIGRATION_NOTES.md).
abstract final class CodProto {
  static const double inputH = 48;
  static const double chipH = 36;
  static const double tagH = 22;
  static const double pillH = 24;
  static const double buttonLgH = 56;
  static const double buttonLgRadius = 14;
  static const double sheetRadius = 20;
  static const double toastRadius = 14;
  static const double segRadius = 12;
  static const double segInnerRadius = 9;
  static const double segPadding = 4;
  static const double segButtonH = 40;
  static const double skeletonRadius = 8;
  static const double switchW = 52;
  static const double switchH = 32;
  static const double switchKnob = 21;
  static const double badgeSmallH = 18;
  static const double badgeTinyH = 16;
  static const double listItemMinH = 56;
  static const double sheetDesktopW = 520;
  static const double toastDesktopW = 420;
  static const double appbarMinH = 60;
  static const double sidebarRailW = 76;
  static const double sideNavItemH = 40;
  static const double tabIconW = 56;
  static const double tabIconH = 30;
  static const double tabMinH = 52;
  static const double tabBarBottom = 20;

  /// A validated order's card leaves the screen in 380 ms (`fly`).
  static const Duration flyAway = Duration(milliseconds: 380);
}

/// Elevations (shadow-1..3) and the keyboard focus ring, per theme brightness.
abstract final class CodShadows {
  static List<BoxShadow> level1(Brightness b) => b == Brightness.light
      ? const [
          BoxShadow(offset: Offset(0, 1), blurRadius: 2, color: Color(0x0F211D18)),
          BoxShadow(offset: Offset(0, 1), blurRadius: 1, color: Color(0x0A211D18)),
        ]
      : const [BoxShadow(offset: Offset(0, 1), blurRadius: 2, color: Color(0x80000000))];

  static List<BoxShadow> level2(Brightness b) => b == Brightness.light
      ? const [
          BoxShadow(offset: Offset(0, 2), blurRadius: 4, color: Color(0x0F211D18)),
          BoxShadow(offset: Offset(0, 8), blurRadius: 20, color: Color(0x1A211D18)),
        ]
      : const [BoxShadow(offset: Offset(0, 8), blurRadius: 20, color: Color(0x8C000000))];

  static List<BoxShadow> level3(Brightness b) => b == Brightness.light
      ? const [
          BoxShadow(offset: Offset(0, 8), blurRadius: 16, color: Color(0x14211D18)),
          BoxShadow(offset: Offset(0, 24), blurRadius: 56, color: Color(0x2E071226)),
        ]
      : const [BoxShadow(offset: Offset(0, 24), blurRadius: 56, color: Color(0xB3000000))];

  /// 2 px of background (white in light, `bg` in dark), then 2 px of solid gold (`focus`).
  static List<BoxShadow> focusRing(CodColors c, Brightness b) => [
        BoxShadow(color: c.focus, spreadRadius: 4),
        BoxShadow(color: b == Brightness.light ? c.surface : c.bg, spreadRadius: 2),
      ];
}

extension CodThemeContext on BuildContext {
  CodColors get cod => Theme.of(this).extension<CodColors>()!;
  Brightness get brightness => Theme.of(this).brightness;
  bool get isDesktop => MediaQuery.sizeOf(this).width >= CodBreakpoint.desktop;
}
