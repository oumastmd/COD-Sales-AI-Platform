enum AiTone { mirror, warm, sober }

/// « Réglages de l’IA » and the global pause.
class AiSettings {
  const AiSettings({
    required this.shopName,
    this.tone = AiTone.mirror,
    this.emojis = false,
    this.quietHoursOn = true,
    this.quietStartHour = 23,
    this.quietEndHour = 8,
    this.fallbackMinutes = 15,
    this.parcelOpeningAllowed = true,
    this.notifyQuestions = true,
    this.notifyOrders = true,
    this.notifyBudget = true,
    this.notifyEveningRecap = false,
    this.paused = false,
  });

  final String shopName;
  final AiTone tone;
  final bool emojis;

  /// Notifications are kept until [quietEndHour] during quiet hours.
  final bool quietHoursOn;
  final int quietStartHour;
  final int quietEndHour;

  /// Delay before the WhatsApp fallback when a notification is not seen.
  final int fallbackMinutes;

  /// « Ouverture du colis autorisée », added to the order summary.
  final bool parcelOpeningAllowed;
  final bool notifyQuestions;
  final bool notifyOrders;
  final bool notifyBudget;
  final bool notifyEveningRecap;

  /// Global pause: the AI sends nothing.
  final bool paused;

  AiSettings copyWith({
    String? shopName,
    AiTone? tone,
    bool? emojis,
    bool? quietHoursOn,
    int? quietStartHour,
    int? quietEndHour,
    int? fallbackMinutes,
    bool? parcelOpeningAllowed,
    bool? notifyQuestions,
    bool? notifyOrders,
    bool? notifyBudget,
    bool? notifyEveningRecap,
    bool? paused,
  }) => AiSettings(
    shopName: shopName ?? this.shopName,
    tone: tone ?? this.tone,
    emojis: emojis ?? this.emojis,
    quietHoursOn: quietHoursOn ?? this.quietHoursOn,
    quietStartHour: quietStartHour ?? this.quietStartHour,
    quietEndHour: quietEndHour ?? this.quietEndHour,
    fallbackMinutes: fallbackMinutes ?? this.fallbackMinutes,
    parcelOpeningAllowed: parcelOpeningAllowed ?? this.parcelOpeningAllowed,
    notifyQuestions: notifyQuestions ?? this.notifyQuestions,
    notifyOrders: notifyOrders ?? this.notifyOrders,
    notifyBudget: notifyBudget ?? this.notifyBudget,
    notifyEveningRecap: notifyEveningRecap ?? this.notifyEveningRecap,
    paused: paused ?? this.paused,
  );
}
