import '../../data/models/ad.dart';
import '../../data/models/conversation.dart';
import '../../data/models/escalation.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../../l10n/app_localizations.dart';

extension OrderStatusLabel on OrderStatus {
  String label(AppLocalizations l) => switch (this) {
    OrderStatus.newOrder => l.orderStatusNew,
    OrderStatus.toValidate => l.orderStatusToValidate,
    OrderStatus.confirmed => l.orderStatusConfirmed,
    OrderStatus.preparing => l.orderStatusPreparing,
    OrderStatus.shipped => l.orderStatusShipped,
    OrderStatus.delivered => l.orderStatusDelivered,
    OrderStatus.paid => l.orderStatusPaid,
    OrderStatus.unreachable => l.orderStatusUnreachable,
    OrderStatus.postponed => l.orderStatusPostponed,
    OrderStatus.cancelled => l.orderStatusCancelled,
    OrderStatus.returned => l.orderStatusReturned,
    OrderStatus.duplicate => l.orderStatusDuplicate,
  };
}

extension MetalLabel on Metal {
  /// `Doré`
  String label(AppLocalizations l) => switch (this) {
    Metal.gold => l.metalGold,
    Metal.silver => l.metalSilver,
    Metal.rose => l.metalRose,
  };

  /// `dorée`, agreeing with a feminine noun (« Photo … argentée »).
  String feminine(AppLocalizations l) => switch (this) {
    Metal.gold => l.metalGoldFeminine,
    Metal.silver => l.metalSilverFeminine,
    Metal.rose => l.metalRoseFeminine,
  };
}

extension ConversationLanguageLabel on ConversationLanguage {
  String label(AppLocalizations l) => switch (this) {
    ConversationLanguage.darijaLatin => l.languageDarijaLatin,
    ConversationLanguage.darijaArabic => l.languageDarijaArabic,
    ConversationLanguage.french => l.languageFrench,
  };
}

extension EscalationReasonLabel on EscalationReason {
  String label(AppLocalizations l) => switch (this) {
    EscalationReason.unknown => l.escalationReasonUnknown,
    EscalationReason.city => l.escalationReasonCity,
    EscalationReason.blocked => l.escalationReasonBlocked,
    EscalationReason.complaint => l.escalationReasonComplaint,
  };
}

extension HumanRequestKindLabel on HumanRequestKind {
  String label(AppLocalizations l) => switch (this) {
    HumanRequestKind.complaint => l.humanKindComplaint,
    HumanRequestKind.exchange => l.humanKindExchange,
    HumanRequestKind.productReturn => l.humanKindReturn,
  };
}

extension AdLabels on Ad {
  String networkLabel(AppLocalizations l, {AdNetwork? network}) => switch (network ?? this.network) {
    AdNetwork.instagram => l.adNetworkInstagram,
    AdNetwork.facebook => l.adNetworkFacebook,
  };

  String formatLabel(AppLocalizations l) => switch (format) {
    AdFormat.story => l.adFormatStory,
    AdFormat.reel => l.adFormatReel,
    AdFormat.post => l.adFormatPost,
  };
}

extension ProductCategoryLabel on ProductCategory {
  /// `Bague`
  String label(AppLocalizations l) => switch (this) {
    ProductCategory.ring => l.categoryRing,
    ProductCategory.necklace => l.categoryNecklace,
    ProductCategory.bracelet => l.categoryBracelet,
    ProductCategory.bangle => l.categoryBangle,
    ProductCategory.earrings => l.categoryEarrings,
    ProductCategory.jewelrySet => l.categorySet,
  };
}
