// COD Agent — thème Flutter généré depuis tokens.json (ne pas éditer à la main).
// Usage : MaterialApp(theme: CodTheme.light(), darkTheme: CodTheme.dark())
//         final c = Theme.of(context).extension<CodColors>()!;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';

class CodColors extends ThemeExtension<CodColors> {
  final Color bg;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceSunken;
  final Color surfaceHover;
  final Color surfacePressed;
  final Color scrim;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color textMuted;
  final Color textDisabled;
  final Color textInverse;
  final Color surfaceInverse;
  final Color link;
  final Color brandPrimary;
  final Color brandPrimaryHover;
  final Color brandPrimaryPressed;
  final Color onBrandPrimary;
  final Color brandPrimarySoft;
  final Color brandSecondary;
  final Color accent;
  final Color accentInk;
  final Color accentSoft;
  final Color onAccent;
  final Color focus;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color info;
  final Color infoSoft;
  final Color onDanger;
  final Color whatsapp;
  final Color whatsappInk;
  final Color whatsappSoft;
  final Color ai;
  final Color aiSoft;
  final Color onAi;
  final Color statusNew;
  final Color statusNewSoft;
  final Color statusToValidate;
  final Color statusToValidateSoft;
  final Color statusConfirmed;
  final Color statusConfirmedSoft;
  final Color statusPreparing;
  final Color statusPreparingSoft;
  final Color statusShipped;
  final Color statusShippedSoft;
  final Color statusDelivered;
  final Color statusDeliveredSoft;
  final Color statusPaid;
  final Color statusPaidSoft;
  final Color statusUnreachable;
  final Color statusUnreachableSoft;
  final Color statusPostponed;
  final Color statusPostponedSoft;
  final Color statusCancelled;
  final Color statusCancelledSoft;
  final Color statusReturned;
  final Color statusReturnedSoft;
  final Color statusDuplicate;
  final Color statusDuplicateSoft;
  final Color metalGold;
  final Color metalSilver;
  final Color metalRoseGold;
  final Color metalOutline;
  final Color chart1;
  final Color chart2;
  final Color chart3;
  final Color chart4;
  final Color chart5;
  final Color chart6;
  const CodColors({required this.bg, required this.surface, required this.surfaceRaised, required this.surfaceSunken, required this.surfaceHover, required this.surfacePressed, required this.scrim, required this.border, required this.borderStrong, required this.text, required this.textMuted, required this.textDisabled, required this.textInverse, required this.surfaceInverse, required this.link, required this.brandPrimary, required this.brandPrimaryHover, required this.brandPrimaryPressed, required this.onBrandPrimary, required this.brandPrimarySoft, required this.brandSecondary, required this.accent, required this.accentInk, required this.accentSoft, required this.onAccent, required this.focus, required this.success, required this.successSoft, required this.warning, required this.warningSoft, required this.danger, required this.dangerSoft, required this.info, required this.infoSoft, required this.onDanger, required this.whatsapp, required this.whatsappInk, required this.whatsappSoft, required this.ai, required this.aiSoft, required this.onAi, required this.statusNew, required this.statusNewSoft, required this.statusToValidate, required this.statusToValidateSoft, required this.statusConfirmed, required this.statusConfirmedSoft, required this.statusPreparing, required this.statusPreparingSoft, required this.statusShipped, required this.statusShippedSoft, required this.statusDelivered, required this.statusDeliveredSoft, required this.statusPaid, required this.statusPaidSoft, required this.statusUnreachable, required this.statusUnreachableSoft, required this.statusPostponed, required this.statusPostponedSoft, required this.statusCancelled, required this.statusCancelledSoft, required this.statusReturned, required this.statusReturnedSoft, required this.statusDuplicate, required this.statusDuplicateSoft, required this.metalGold, required this.metalSilver, required this.metalRoseGold, required this.metalOutline, required this.chart1, required this.chart2, required this.chart3, required this.chart4, required this.chart5, required this.chart6});
  static const light = CodColors(
    bg: Color(0xFFFDF8F3),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF5F0EB),
    surfaceHover: Color(0x0D211D18),
    surfacePressed: Color(0x17211D18),
    scrim: Color(0x7A071226),
    border: Color(0xFFE7E3DD),
    borderStrong: Color(0xFF8C8780),
    text: Color(0xFF211D18),
    textMuted: Color(0xFF625D56),
    textDisabled: Color(0xFFB1ABA4),
    textInverse: Color(0xFFFFFFFF),
    surfaceInverse: Color(0xFF211D18),
    link: Color(0xFF395995),
    brandPrimary: Color(0xFF1A2F56),
    brandPrimaryHover: Color(0xFF284273),
    brandPrimaryPressed: Color(0xFF101F3D),
    onBrandPrimary: Color(0xFFFFFFFF),
    brandPrimarySoft: Color(0xFFF3F7FF),
    brandSecondary: Color(0xFF395995),
    accent: Color(0xFFC6952C),
    accentInk: Color(0xFF7F5D09),
    accentSoft: Color(0xFFFFF6E5),
    onAccent: Color(0xFF2B1D00),
    focus: Color(0xFFA4780E),
    success: Color(0xFF24783F),
    successSoft: Color(0xFFE6FAE9),
    warning: Color(0xFF945B03),
    warningSoft: Color(0xFFFFF1E2),
    danger: Color(0xFFBC3832),
    dangerSoft: Color(0xFFFFEFED),
    info: Color(0xFF256DA3),
    infoSoft: Color(0xFFEAF5FF),
    onDanger: Color(0xFFFFFFFF),
    whatsapp: Color(0xFF25D366),
    whatsappInk: Color(0xFF207F40),
    whatsappSoft: Color(0xFFE1FCE6),
    ai: Color(0xFF0F7075),
    aiSoft: Color(0xFFDFF7F8),
    onAi: Color(0xFFFFFFFF),
    statusNew: Color(0xFF5C6B7A),
    statusNewSoft: Color(0xFFEAF1F9),
    statusToValidate: Color(0xFF925E04),
    statusToValidateSoft: Color(0xFFFFEDD9),
    statusConfirmed: Color(0xFF2F6AB3),
    statusConfirmedSoft: Color(0xFFE7F1FE),
    statusPreparing: Color(0xFF047488),
    statusPreparingSoft: Color(0xFFD7F7FF),
    statusShipped: Color(0xFF6F5E9E),
    statusShippedSoft: Color(0xFFF1EDFF),
    statusDelivered: Color(0xFF2B7933),
    statusDeliveredSoft: Color(0xFFDEF9DE),
    statusPaid: Color(0xFF087864),
    statusPaidSoft: Color(0xFFD2FBEE),
    statusUnreachable: Color(0xFFAC4C18),
    statusUnreachableSoft: Color(0xFFFEECE4),
    statusPostponed: Color(0xFF756924),
    statusPostponedSoft: Color(0xFFF6F1D3),
    statusCancelled: Color(0xFF6D6863),
    statusCancelledSoft: Color(0xFFF2F0EC),
    statusReturned: Color(0xFFBD3838),
    statusReturnedSoft: Color(0xFFFFEBE9),
    statusDuplicate: Color(0xFFA04A7F),
    statusDuplicateSoft: Color(0xFFFEE9F4),
    metalGold: Color(0xFFCFA74A),
    metalSilver: Color(0xFFC3C8CF),
    metalRoseGold: Color(0xFFD9A090),
    metalOutline: Color(0x47211D18),
    chart1: Color(0xFF0072B2),
    chart2: Color(0xFFBB7F0B),
    chart3: Color(0xFF009E73),
    chart4: Color(0xFFC2689B),
    chart5: Color(0xFF6B7785),
    chart6: Color(0xFFD55E00));
  static const dark = CodColors(
    bg: Color(0xFF0D111B),
    surface: Color(0xFF131720),
    surfaceRaised: Color(0xFF1B212A),
    surfaceSunken: Color(0xFF0B0E15),
    surfaceHover: Color(0x0FF2EEE8),
    surfacePressed: Color(0x1CF2EEE8),
    scrim: Color(0x9E000000),
    border: Color(0xFF282E38),
    borderStrong: Color(0xFF60697B),
    text: Color(0xFFF2EEE8),
    textMuted: Color(0xFFB2B8C1),
    textDisabled: Color(0xFF4F5661),
    textInverse: Color(0xFF211D18),
    surfaceInverse: Color(0xFFF2EEE8),
    link: Color(0xFFA6BBE2),
    brandPrimary: Color(0xFFA6BBE2),
    brandPrimaryHover: Color(0xFFC9D8F3),
    brandPrimaryPressed: Color(0xFF7D99CA),
    onBrandPrimary: Color(0xFF071226),
    brandPrimarySoft: Color(0xFF1D2B44),
    brandSecondary: Color(0xFFA6BBE2),
    accent: Color(0xFFDCAC4D),
    accentInk: Color(0xFFEBC070),
    accentSoft: Color(0xFF30240E),
    onAccent: Color(0xFF2B1D00),
    focus: Color(0xFFEBC070),
    success: Color(0xFF8DD19B),
    successSoft: Color(0xFF17321E),
    warning: Color(0xFFE9B174),
    warningSoft: Color(0xFF3C260D),
    danger: Color(0xFFFEA197),
    dangerSoft: Color(0xFF41211E),
    info: Color(0xFF8AC4F6),
    infoSoft: Color(0xFF142E43),
    onDanger: Color(0xFF0D111B),
    whatsapp: Color(0xFF25D366),
    whatsappInk: Color(0xFF75DF8F),
    whatsappSoft: Color(0xFF15301B),
    ai: Color(0xFF83D4D8),
    aiSoft: Color(0xFF0B2F31),
    onAi: Color(0xFF0D111B),
    statusNew: Color(0xFFB9C6D3),
    statusNewSoft: Color(0xFF282F35),
    statusToValidate: Color(0xFFEEB976),
    statusToValidateSoft: Color(0xFF402804),
    statusConfirmed: Color(0xFF9DC7FE),
    statusConfirmedSoft: Color(0xFF182E4B),
    statusPreparing: Color(0xFF85D2E5),
    statusPreparingSoft: Color(0xFF05343D),
    statusShipped: Color(0xFFC7BAF3),
    statusShippedSoft: Color(0xFF302844),
    statusDelivered: Color(0xFF99D69A),
    statusDeliveredSoft: Color(0xFF18361A),
    statusPaid: Color(0xFF8BD6C1),
    statusPaidSoft: Color(0xFF0A362C),
    statusUnreachable: Color(0xFFFEAE8A),
    statusUnreachableSoft: Color(0xFF462312),
    statusPostponed: Color(0xFFCFC690),
    statusPostponedSoft: Color(0xFF332E12),
    statusCancelled: Color(0xFFC7C3BE),
    statusCancelledSoft: Color(0xFF2F2D2B),
    statusReturned: Color(0xFFFFABA3),
    statusReturnedSoft: Color(0xFF47211E),
    statusDuplicate: Color(0xFFF5A9D4),
    statusDuplicateSoft: Color(0xFF432135),
    metalGold: Color(0xFFD8B25A),
    metalSilver: Color(0xFFC9CED6),
    metalRoseGold: Color(0xFFE0A998),
    metalOutline: Color(0x5CF2EEE8),
    chart1: Color(0xFF56A8E0),
    chart2: Color(0xFFF0B429),
    chart3: Color(0xFF2FC495),
    chart4: Color(0xFFE29CC4),
    chart5: Color(0xFFA9B4C2),
    chart6: Color(0xFFF08A3C));
  @override
  CodColors copyWith({Color? bg, Color? surface, Color? surfaceRaised, Color? surfaceSunken, Color? surfaceHover, Color? surfacePressed, Color? scrim, Color? border, Color? borderStrong, Color? text, Color? textMuted, Color? textDisabled, Color? textInverse, Color? surfaceInverse, Color? link, Color? brandPrimary, Color? brandPrimaryHover, Color? brandPrimaryPressed, Color? onBrandPrimary, Color? brandPrimarySoft, Color? brandSecondary, Color? accent, Color? accentInk, Color? accentSoft, Color? onAccent, Color? focus, Color? success, Color? successSoft, Color? warning, Color? warningSoft, Color? danger, Color? dangerSoft, Color? info, Color? infoSoft, Color? onDanger, Color? whatsapp, Color? whatsappInk, Color? whatsappSoft, Color? ai, Color? aiSoft, Color? onAi, Color? statusNew, Color? statusNewSoft, Color? statusToValidate, Color? statusToValidateSoft, Color? statusConfirmed, Color? statusConfirmedSoft, Color? statusPreparing, Color? statusPreparingSoft, Color? statusShipped, Color? statusShippedSoft, Color? statusDelivered, Color? statusDeliveredSoft, Color? statusPaid, Color? statusPaidSoft, Color? statusUnreachable, Color? statusUnreachableSoft, Color? statusPostponed, Color? statusPostponedSoft, Color? statusCancelled, Color? statusCancelledSoft, Color? statusReturned, Color? statusReturnedSoft, Color? statusDuplicate, Color? statusDuplicateSoft, Color? metalGold, Color? metalSilver, Color? metalRoseGold, Color? metalOutline, Color? chart1, Color? chart2, Color? chart3, Color? chart4, Color? chart5, Color? chart6}) => CodColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      surfaceHover: surfaceHover ?? this.surfaceHover,
      surfacePressed: surfacePressed ?? this.surfacePressed,
      scrim: scrim ?? this.scrim,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      textDisabled: textDisabled ?? this.textDisabled,
      textInverse: textInverse ?? this.textInverse,
      surfaceInverse: surfaceInverse ?? this.surfaceInverse,
      link: link ?? this.link,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      brandPrimaryHover: brandPrimaryHover ?? this.brandPrimaryHover,
      brandPrimaryPressed: brandPrimaryPressed ?? this.brandPrimaryPressed,
      onBrandPrimary: onBrandPrimary ?? this.onBrandPrimary,
      brandPrimarySoft: brandPrimarySoft ?? this.brandPrimarySoft,
      brandSecondary: brandSecondary ?? this.brandSecondary,
      accent: accent ?? this.accent,
      accentInk: accentInk ?? this.accentInk,
      accentSoft: accentSoft ?? this.accentSoft,
      onAccent: onAccent ?? this.onAccent,
      focus: focus ?? this.focus,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      info: info ?? this.info,
      infoSoft: infoSoft ?? this.infoSoft,
      onDanger: onDanger ?? this.onDanger,
      whatsapp: whatsapp ?? this.whatsapp,
      whatsappInk: whatsappInk ?? this.whatsappInk,
      whatsappSoft: whatsappSoft ?? this.whatsappSoft,
      ai: ai ?? this.ai,
      aiSoft: aiSoft ?? this.aiSoft,
      onAi: onAi ?? this.onAi,
      statusNew: statusNew ?? this.statusNew,
      statusNewSoft: statusNewSoft ?? this.statusNewSoft,
      statusToValidate: statusToValidate ?? this.statusToValidate,
      statusToValidateSoft: statusToValidateSoft ?? this.statusToValidateSoft,
      statusConfirmed: statusConfirmed ?? this.statusConfirmed,
      statusConfirmedSoft: statusConfirmedSoft ?? this.statusConfirmedSoft,
      statusPreparing: statusPreparing ?? this.statusPreparing,
      statusPreparingSoft: statusPreparingSoft ?? this.statusPreparingSoft,
      statusShipped: statusShipped ?? this.statusShipped,
      statusShippedSoft: statusShippedSoft ?? this.statusShippedSoft,
      statusDelivered: statusDelivered ?? this.statusDelivered,
      statusDeliveredSoft: statusDeliveredSoft ?? this.statusDeliveredSoft,
      statusPaid: statusPaid ?? this.statusPaid,
      statusPaidSoft: statusPaidSoft ?? this.statusPaidSoft,
      statusUnreachable: statusUnreachable ?? this.statusUnreachable,
      statusUnreachableSoft: statusUnreachableSoft ?? this.statusUnreachableSoft,
      statusPostponed: statusPostponed ?? this.statusPostponed,
      statusPostponedSoft: statusPostponedSoft ?? this.statusPostponedSoft,
      statusCancelled: statusCancelled ?? this.statusCancelled,
      statusCancelledSoft: statusCancelledSoft ?? this.statusCancelledSoft,
      statusReturned: statusReturned ?? this.statusReturned,
      statusReturnedSoft: statusReturnedSoft ?? this.statusReturnedSoft,
      statusDuplicate: statusDuplicate ?? this.statusDuplicate,
      statusDuplicateSoft: statusDuplicateSoft ?? this.statusDuplicateSoft,
      metalGold: metalGold ?? this.metalGold,
      metalSilver: metalSilver ?? this.metalSilver,
      metalRoseGold: metalRoseGold ?? this.metalRoseGold,
      metalOutline: metalOutline ?? this.metalOutline,
      chart1: chart1 ?? this.chart1,
      chart2: chart2 ?? this.chart2,
      chart3: chart3 ?? this.chart3,
      chart4: chart4 ?? this.chart4,
      chart5: chart5 ?? this.chart5,
      chart6: chart6 ?? this.chart6);
  @override
  CodColors lerp(ThemeExtension<CodColors>? other, double t) {
    if (other is! CodColors) return this;
    final o = other;
    return CodColors(
      bg: Color.lerp(bg, o.bg, t)!,
      surface: Color.lerp(surface, o.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, o.surfaceRaised, t)!,
      surfaceSunken: Color.lerp(surfaceSunken, o.surfaceSunken, t)!,
      surfaceHover: Color.lerp(surfaceHover, o.surfaceHover, t)!,
      surfacePressed: Color.lerp(surfacePressed, o.surfacePressed, t)!,
      scrim: Color.lerp(scrim, o.scrim, t)!,
      border: Color.lerp(border, o.border, t)!,
      borderStrong: Color.lerp(borderStrong, o.borderStrong, t)!,
      text: Color.lerp(text, o.text, t)!,
      textMuted: Color.lerp(textMuted, o.textMuted, t)!,
      textDisabled: Color.lerp(textDisabled, o.textDisabled, t)!,
      textInverse: Color.lerp(textInverse, o.textInverse, t)!,
      surfaceInverse: Color.lerp(surfaceInverse, o.surfaceInverse, t)!,
      link: Color.lerp(link, o.link, t)!,
      brandPrimary: Color.lerp(brandPrimary, o.brandPrimary, t)!,
      brandPrimaryHover: Color.lerp(brandPrimaryHover, o.brandPrimaryHover, t)!,
      brandPrimaryPressed: Color.lerp(brandPrimaryPressed, o.brandPrimaryPressed, t)!,
      onBrandPrimary: Color.lerp(onBrandPrimary, o.onBrandPrimary, t)!,
      brandPrimarySoft: Color.lerp(brandPrimarySoft, o.brandPrimarySoft, t)!,
      brandSecondary: Color.lerp(brandSecondary, o.brandSecondary, t)!,
      accent: Color.lerp(accent, o.accent, t)!,
      accentInk: Color.lerp(accentInk, o.accentInk, t)!,
      accentSoft: Color.lerp(accentSoft, o.accentSoft, t)!,
      onAccent: Color.lerp(onAccent, o.onAccent, t)!,
      focus: Color.lerp(focus, o.focus, t)!,
      success: Color.lerp(success, o.success, t)!,
      successSoft: Color.lerp(successSoft, o.successSoft, t)!,
      warning: Color.lerp(warning, o.warning, t)!,
      warningSoft: Color.lerp(warningSoft, o.warningSoft, t)!,
      danger: Color.lerp(danger, o.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, o.dangerSoft, t)!,
      info: Color.lerp(info, o.info, t)!,
      infoSoft: Color.lerp(infoSoft, o.infoSoft, t)!,
      onDanger: Color.lerp(onDanger, o.onDanger, t)!,
      whatsapp: Color.lerp(whatsapp, o.whatsapp, t)!,
      whatsappInk: Color.lerp(whatsappInk, o.whatsappInk, t)!,
      whatsappSoft: Color.lerp(whatsappSoft, o.whatsappSoft, t)!,
      ai: Color.lerp(ai, o.ai, t)!,
      aiSoft: Color.lerp(aiSoft, o.aiSoft, t)!,
      onAi: Color.lerp(onAi, o.onAi, t)!,
      statusNew: Color.lerp(statusNew, o.statusNew, t)!,
      statusNewSoft: Color.lerp(statusNewSoft, o.statusNewSoft, t)!,
      statusToValidate: Color.lerp(statusToValidate, o.statusToValidate, t)!,
      statusToValidateSoft: Color.lerp(statusToValidateSoft, o.statusToValidateSoft, t)!,
      statusConfirmed: Color.lerp(statusConfirmed, o.statusConfirmed, t)!,
      statusConfirmedSoft: Color.lerp(statusConfirmedSoft, o.statusConfirmedSoft, t)!,
      statusPreparing: Color.lerp(statusPreparing, o.statusPreparing, t)!,
      statusPreparingSoft: Color.lerp(statusPreparingSoft, o.statusPreparingSoft, t)!,
      statusShipped: Color.lerp(statusShipped, o.statusShipped, t)!,
      statusShippedSoft: Color.lerp(statusShippedSoft, o.statusShippedSoft, t)!,
      statusDelivered: Color.lerp(statusDelivered, o.statusDelivered, t)!,
      statusDeliveredSoft: Color.lerp(statusDeliveredSoft, o.statusDeliveredSoft, t)!,
      statusPaid: Color.lerp(statusPaid, o.statusPaid, t)!,
      statusPaidSoft: Color.lerp(statusPaidSoft, o.statusPaidSoft, t)!,
      statusUnreachable: Color.lerp(statusUnreachable, o.statusUnreachable, t)!,
      statusUnreachableSoft: Color.lerp(statusUnreachableSoft, o.statusUnreachableSoft, t)!,
      statusPostponed: Color.lerp(statusPostponed, o.statusPostponed, t)!,
      statusPostponedSoft: Color.lerp(statusPostponedSoft, o.statusPostponedSoft, t)!,
      statusCancelled: Color.lerp(statusCancelled, o.statusCancelled, t)!,
      statusCancelledSoft: Color.lerp(statusCancelledSoft, o.statusCancelledSoft, t)!,
      statusReturned: Color.lerp(statusReturned, o.statusReturned, t)!,
      statusReturnedSoft: Color.lerp(statusReturnedSoft, o.statusReturnedSoft, t)!,
      statusDuplicate: Color.lerp(statusDuplicate, o.statusDuplicate, t)!,
      statusDuplicateSoft: Color.lerp(statusDuplicateSoft, o.statusDuplicateSoft, t)!,
      metalGold: Color.lerp(metalGold, o.metalGold, t)!,
      metalSilver: Color.lerp(metalSilver, o.metalSilver, t)!,
      metalRoseGold: Color.lerp(metalRoseGold, o.metalRoseGold, t)!,
      metalOutline: Color.lerp(metalOutline, o.metalOutline, t)!,
      chart1: Color.lerp(chart1, o.chart1, t)!,
      chart2: Color.lerp(chart2, o.chart2, t)!,
      chart3: Color.lerp(chart3, o.chart3, t)!,
      chart4: Color.lerp(chart4, o.chart4, t)!,
      chart5: Color.lerp(chart5, o.chart5, t)!,
      chart6: Color.lerp(chart6, o.chart6, t)!);
  }
}

class CodSpace {
  static const double space0 = 0.0;
  static const double space1 = 4.0;
  static const double space2 = 8.0;
  static const double space3 = 12.0;
  static const double space4 = 16.0;
  static const double space5 = 20.0;
  static const double space6 = 24.0;
  static const double space8 = 32.0;
  static const double space10 = 40.0;
  static const double space12 = 48.0;
  static const double space16 = 64.0;
  static const double radiusSm = 6.0;
  static const double radiusMd = 10.0;
  static const double radiusLg = 16.0;
  static const double radiusFull = 999.0;
}

class CodMotion {
  static const Duration durationInstant = Duration(milliseconds: 80);
  static const Duration durationFast = Duration(milliseconds: 140);
  static const Duration durationBase = Duration(milliseconds: 220);
  static const Duration durationSlow = Duration(milliseconds: 320);
  static const Duration durationDeliberate = Duration(milliseconds: 480);
  static const Curve easeStandard = Cubic(0.2, 0, 0, 1);
  static const Curve easeEnter = Cubic(0.05, 0.7, 0.1, 1);
  static const Curve easeExit = Cubic(0.3, 0, 1, 1);
  static const Curve easeSpring = Cubic(0.34, 1.4, 0.64, 1);
  /// Respecter « réduire les animations ».
  static Duration of(BuildContext c, Duration d) => MediaQuery.of(c).disableAnimations ? Duration.zero : d;
}

class CodText {
  static const TextStyle displayLg = TextStyle(fontFamily: 'Newsreader', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 40.0, height: 1.150, fontWeight: FontWeight.w500, letterSpacing: -0.40);
  static const TextStyle titleLg = TextStyle(fontFamily: 'Newsreader', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 28.0, height: 1.214, fontWeight: FontWeight.w500, letterSpacing: -0.14);
  static const TextStyle displaySm = TextStyle(fontFamily: 'Newsreader', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 28.0, height: 1.143, fontWeight: FontWeight.w500, letterSpacing: -0.28);
  static const TextStyle titleSm = TextStyle(fontFamily: 'Newsreader', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 22.0, height: 1.273, fontWeight: FontWeight.w500, letterSpacing: 0.00);
  static const TextStyle heading = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 18.0, height: 1.333, fontWeight: FontWeight.w600, letterSpacing: 0.00);
  static const TextStyle subheading = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 16.0, height: 1.375, fontWeight: FontWeight.w600, letterSpacing: 0.00);
  static const TextStyle bodyLg = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 16.0, height: 1.500, fontWeight: FontWeight.w400, letterSpacing: 0.00);
  static const TextStyle body = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 15.0, height: 1.467, fontWeight: FontWeight.w400, letterSpacing: 0.00);
  static const TextStyle bodySm = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 13.0, height: 1.385, fontWeight: FontWeight.w400, letterSpacing: 0.00);
  static const TextStyle label = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 14.0, height: 1.429, fontWeight: FontWeight.w600, letterSpacing: 0.00);
  static const TextStyle labelSm = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 12.0, height: 1.333, fontWeight: FontWeight.w600, letterSpacing: 0.12);
  static const TextStyle caption = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 12.0, height: 1.333, fontWeight: FontWeight.w500, letterSpacing: 0.00);
  static const TextStyle overline = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 11.0, height: 1.273, fontWeight: FontWeight.w600, letterSpacing: 0.66);
  static const TextStyle kpi = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 28.0, height: 1.143, fontWeight: FontWeight.w600, letterSpacing: -0.28, fontFeatures: [FontFeature.tabularFigures()]);
  static const TextStyle priceLg = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 22.0, height: 1.273, fontWeight: FontWeight.w600, letterSpacing: 0.00, fontFeatures: [FontFeature.tabularFigures()]);
  static const TextStyle price = TextStyle(fontFamily: 'Instrument Sans', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 15.0, height: 1.467, fontWeight: FontWeight.w600, letterSpacing: 0.00, fontFeatures: [FontFeature.tabularFigures()]);
  static const TextStyle arTitle = TextStyle(fontFamily: 'Noto Naskh Arabic', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 24.0, height: 1.500, fontWeight: FontWeight.w600, letterSpacing: 0.00);
  static const TextStyle arBody = TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 16.0, height: 1.625, fontWeight: FontWeight.w400, letterSpacing: 0.00);
  static const TextStyle arLabel = TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 14.0, height: 1.571, fontWeight: FontWeight.w600, letterSpacing: 0.00);
  static const TextStyle code = TextStyle(fontFamily: 'IBM Plex Mono', fontFamilyFallback: ['IBM Plex Sans Arabic'], fontSize: 13.0, height: 1.385, fontWeight: FontWeight.w400, letterSpacing: 0.00);
}

class CodTheme {
  static ThemeData _base(CodColors c, Brightness b) => ThemeData(
        useMaterial3: true,
        brightness: b,
        fontFamily: 'Instrument Sans',
        scaffoldBackgroundColor: c.bg,
        colorScheme: ColorScheme(
          brightness: b,
          primary: c.brandPrimary, onPrimary: c.onBrandPrimary,
          primaryContainer: c.brandPrimarySoft, onPrimaryContainer: c.brandSecondary,
          secondary: c.brandSecondary, onSecondary: c.surface,
          tertiary: c.accent, onTertiary: c.onAccent,
          error: c.danger, onError: c.onDanger,
          surface: c.surface, onSurface: c.text, onSurfaceVariant: c.textMuted,
          outline: c.borderStrong, outlineVariant: c.border,
        ),
        extensions: [c],
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
          minimumSize: const Size(44, 44), textStyle: CodText.label,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(CodSpace.radiusMd)))),
        cardTheme: CardThemeData(color: c.surface, elevation: 0, shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CodSpace.radiusLg), side: BorderSide(color: c.border))),
      );
  static ThemeData light() => _base(CodColors.light, Brightness.light);
  static ThemeData dark() => _base(CodColors.dark, Brightness.dark);
}
