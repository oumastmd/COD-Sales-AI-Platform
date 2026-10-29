import 'package:flutter/foundation.dart';

enum AiTone { mirror, warm, sober }

/// « Réglages de l’IA » and the global pause.
class AiSettings {
  const AiSettings({
    required this.shopName,
    this.storeKind = '',
    this.storeProfile = '',
    this.aiInstructions = '',
    this.tone = AiTone.mirror,
    this.emojis = false,
    this.quickReplies = true,
    this.quietHoursOn = true,
    this.quietStartHour = 23,
    this.quietEndHour = 8,
    this.fallbackMinutes = 15,
    this.parcelOpeningAllowed = true,
    this.notifyQuestions = true,
    this.notifyOrders = true,
    this.notifyBudget = true,
    this.notifyEveningRecap = false,
    this.monthlyBudget = 1500,
    this.budgetAlertPercent = 80,
    this.negotiationMaxPercent = 10,
    this.freeDeliveryFromDh,
    this.paused = false,
  });

  final String shopName;

  /// The shop's trade in a few words (« Bijoux fantaisie »), what it is and sells, and the seller's own instructions to the AI.
  /// They come after the fixed rules of the platform, which win in case of conflict.
  final String storeKind;
  final String storeProfile;
  final String aiInstructions;
  final AiTone tone;
  final bool emojis;

  /// Clickable menus in the conversations (offers, categories, products, the order to confirm).
  final bool quickReplies;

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

  /// What the AI may cost in a month, in dirhams, and the share of it that raises the alert.
  final int monthlyBudget;
  final int budgetAlertPercent;

  /// How far the AI may haggle: the most it takes off the goods, in percent (0 = the price is firm). It resists first, then gives by
  /// steps up to this limit; beyond it, it asks the seller.
  final int negotiationMaxPercent;

  /// Delivery is free from this basket, in dirhams (null = never).
  final int? freeDeliveryFromDh;

  /// Global pause: the AI sends nothing.
  final bool paused;

  AiSettings copyWith({
    String? shopName,
    String? storeKind,
    String? storeProfile,
    String? aiInstructions,
    AiTone? tone,
    bool? emojis,
    bool? quickReplies,
    bool? quietHoursOn,
    int? quietStartHour,
    int? quietEndHour,
    int? fallbackMinutes,
    bool? parcelOpeningAllowed,
    bool? notifyQuestions,
    bool? notifyOrders,
    bool? notifyBudget,
    bool? notifyEveningRecap,
    int? monthlyBudget,
    int? budgetAlertPercent,
    int? negotiationMaxPercent,
    ValueGetter<int?>? freeDeliveryFromDh,
    bool? paused,
  }) => AiSettings(
    shopName: shopName ?? this.shopName,
    storeKind: storeKind ?? this.storeKind,
    storeProfile: storeProfile ?? this.storeProfile,
    aiInstructions: aiInstructions ?? this.aiInstructions,
    tone: tone ?? this.tone,
    emojis: emojis ?? this.emojis,
    quickReplies: quickReplies ?? this.quickReplies,
    quietHoursOn: quietHoursOn ?? this.quietHoursOn,
    quietStartHour: quietStartHour ?? this.quietStartHour,
    quietEndHour: quietEndHour ?? this.quietEndHour,
    fallbackMinutes: fallbackMinutes ?? this.fallbackMinutes,
    parcelOpeningAllowed: parcelOpeningAllowed ?? this.parcelOpeningAllowed,
    notifyQuestions: notifyQuestions ?? this.notifyQuestions,
    notifyOrders: notifyOrders ?? this.notifyOrders,
    notifyBudget: notifyBudget ?? this.notifyBudget,
    notifyEveningRecap: notifyEveningRecap ?? this.notifyEveningRecap,
    monthlyBudget: monthlyBudget ?? this.monthlyBudget,
    budgetAlertPercent: budgetAlertPercent ?? this.budgetAlertPercent,
    negotiationMaxPercent: negotiationMaxPercent ?? this.negotiationMaxPercent,
    freeDeliveryFromDh: freeDeliveryFromDh == null ? this.freeDeliveryFromDh : freeDeliveryFromDh(),
    paused: paused ?? this.paused,
  );
}
