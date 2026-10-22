import 'package:flutter/painting.dart';

import '../../data/models/activity.dart';
import '../../data/models/escalation.dart';
import '../../data/models/order.dart';
import '../../theme/cod_theme.dart';
import '../components/cod_avatar.dart';
import '../components/cod_icon.dart';

typedef Tone = ({Color fg, Color bg});

/// Colours of an order status (`stStyle`): text on its soft background.
Tone orderStatusTone(CodColors c, OrderStatus s) => switch (s) {
  OrderStatus.newOrder => (fg: c.statusNew, bg: c.statusNewSoft),
  OrderStatus.toValidate => (fg: c.statusToValidate, bg: c.statusToValidateSoft),
  OrderStatus.confirmed => (fg: c.statusConfirmed, bg: c.statusConfirmedSoft),
  OrderStatus.preparing => (fg: c.statusPreparing, bg: c.statusPreparingSoft),
  OrderStatus.shipped => (fg: c.statusShipped, bg: c.statusShippedSoft),
  OrderStatus.delivered => (fg: c.statusDelivered, bg: c.statusDeliveredSoft),
  OrderStatus.paid => (fg: c.statusPaid, bg: c.statusPaidSoft),
  OrderStatus.unreachable => (fg: c.statusUnreachable, bg: c.statusUnreachableSoft),
  OrderStatus.postponed => (fg: c.statusPostponed, bg: c.statusPostponedSoft),
  OrderStatus.cancelled => (fg: c.statusCancelled, bg: c.statusCancelledSoft),
  OrderStatus.returned => (fg: c.statusReturned, bg: c.statusReturnedSoft),
  OrderStatus.duplicate => (fg: c.statusDuplicate, bg: c.statusDuplicateSoft),
};

CodIcons orderStatusIcon(OrderStatus s) => switch (s) {
  OrderStatus.newOrder => CodIcons.inbox,
  OrderStatus.toValidate => CodIcons.clock,
  OrderStatus.confirmed => CodIcons.check,
  OrderStatus.preparing => CodIcons.boxOpen,
  OrderStatus.shipped => CodIcons.truck,
  OrderStatus.delivered => CodIcons.city,
  OrderStatus.paid => CodIcons.coin,
  OrderStatus.unreachable => CodIcons.phoneMissed,
  OrderStatus.postponed => CodIcons.calendar,
  OrderStatus.cancelled => CodIcons.close,
  OrderStatus.returned => CodIcons.undo,
  OrderStatus.duplicate => CodIcons.copy,
};

/// Avatar colours cycle over 7 statuses by customer (`AVC`).
const _avatarTones = [
  CodAvatarTone.confirmed,
  CodAvatarTone.shipped,
  CodAvatarTone.paid,
  CodAvatarTone.postponed,
  CodAvatarTone.duplicate,
  CodAvatarTone.preparing,
  CodAvatarTone.unreachable,
];

CodAvatarTone avatarTone(int hue) => _avatarTones[hue % _avatarTones.length];

/// Reason of a question of the AI (`REASON`).
({CodIcons icon, Tone tone}) escalationReasonStyle(CodColors c, EscalationReason r) => switch (r) {
  EscalationReason.unknown => (icon: CodIcons.conversation, tone: (fg: c.info, bg: c.infoSoft)),
  EscalationReason.city => (icon: CodIcons.city, tone: (fg: c.info, bg: c.infoSoft)),
  EscalationReason.blocked => (icon: CodIcons.shield, tone: (fg: c.danger, bg: c.dangerSoft)),
  EscalationReason.complaint => (icon: CodIcons.alert, tone: (fg: c.danger, bg: c.dangerSoft)),
};

/// Kind of request for a human (`KIND`).
({CodIcons icon, Tone tone}) humanKindStyle(CodColors c, HumanRequestKind k) => switch (k) {
  HumanRequestKind.complaint => (icon: CodIcons.alert, tone: (fg: c.danger, bg: c.dangerSoft)),
  HumanRequestKind.exchange => (icon: CodIcons.reset, tone: (fg: c.info, bg: c.infoSoft)),
  HumanRequestKind.productReturn => (icon: CodIcons.undo, tone: (fg: c.warning, bg: c.warningSoft)),
};

/// Line of « Ce que l’IA vient de faire »: icon and colours (`K` in rvHome).
({CodIcons icon, Tone tone}) activityStyle(CodColors c, ActivityKind k) {
  final validate = (fg: c.statusToValidate, bg: c.statusToValidateSoft);
  final ai = (fg: c.ai, bg: c.aiSoft);
  final danger = (fg: c.danger, bg: c.dangerSoft);
  final me = (fg: c.brandPrimary, bg: c.brandPrimarySoft);
  return switch (k) {
    ActivityKind.orderAwaitingPhone => (icon: CodIcons.bag, tone: validate),
    ActivityKind.aiAsked => (icon: CodIcons.bell, tone: ai),
    ActivityKind.orderToValidate => (icon: CodIcons.bag, tone: validate),
    ActivityKind.replyBlocked => (icon: CodIcons.shield, tone: danger),
    ActivityKind.photoSent => (icon: CodIcons.photo, tone: ai),
    ActivityKind.sellerAnswered => (icon: CodIcons.send, tone: me),
    ActivityKind.sellerValidated => (icon: CodIcons.check, tone: me),
  };
}

/// Text and background colours of a customer's avatar (the same 7 hues as [avatarTone]).
Tone avatarColors(CodColors c, int hue) => switch (avatarTone(hue)) {
  CodAvatarTone.confirmed => (fg: c.statusConfirmed, bg: c.statusConfirmedSoft),
  CodAvatarTone.toValidate => (fg: c.statusToValidate, bg: c.statusToValidateSoft),
  CodAvatarTone.preparing => (fg: c.statusPreparing, bg: c.statusPreparingSoft),
  CodAvatarTone.shipped => (fg: c.statusShipped, bg: c.statusShippedSoft),
  CodAvatarTone.paid => (fg: c.statusPaid, bg: c.statusPaidSoft),
  CodAvatarTone.unreachable => (fg: c.statusUnreachable, bg: c.statusUnreachableSoft),
  CodAvatarTone.postponed => (fg: c.statusPostponed, bg: c.statusPostponedSoft),
  CodAvatarTone.duplicate => (fg: c.statusDuplicate, bg: c.statusDuplicateSoft),
};
