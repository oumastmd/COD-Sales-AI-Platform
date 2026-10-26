import '../../core/formats.dart';
import '../../data/models/activity.dart';
import '../../data/models/ad.dart';
import '../../data/models/courier.dart';
import '../../data/models/customer.dart';
import '../../data/models/knowledge.dart';
import '../../data/models/message.dart';
import '../../data/models/offer.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../../l10n/app_localizations.dart';
import 'enum_labels.dart';

/// A line of the order history.
String orderEventText(AppLocalizations l, OrderEvent e, Map<String, Courier> couriers) {
  String courier() => couriers[e.courierId]?.name ?? '';
  return switch (e.kind) {
    OrderEventKind.created => l.orderEventCreated,
    OrderEventKind.validated => l.orderEventValidated,
    OrderEventKind.courierAssignedPreparing => l.orderEventCourierPreparing(courier()),
    OrderEventKind.pickedUp => l.orderEventPickedUp(courier()),
    OrderEventKind.delivered => l.orderEventDelivered,
    OrderEventKind.paymentCollected => l.orderEventPaid(dh(e.amount ?? 0)),
    OrderEventKind.note => e.note ?? '',
    OrderEventKind.duplicateCheck => l.orderEventDuplicateCheck(e.note ?? ''),
    OrderEventKind.statusChanged => l.orderEventStatus(e.status?.label(l) ?? ''),
    OrderEventKind.courierAssigned => l.orderEventCourier(courier()),
    OrderEventKind.createdManually => l.orderEventManual,
  };
}

/// A system line of a conversation (« Arrivée par la pub… », « Vous avez pris la main… »).
String systemMessageText(AppLocalizations l, SystemMessage m, Map<String, Ad> ads) {
  final status = m.orderStatus?.label(l) ?? '';
  return switch (m.event) {
    SystemEvent.adArrival => switch (ads[m.adId]) {
      final ad? => l.systemAdArrival(ad.name, ad.networkLabel(l, network: m.network)),
      null => '',
    },
    SystemEvent.escalated => l.systemEscalated(m.reason?.label(l).toLowerCase() ?? ''),
    SystemEvent.awaitingPhone => l.systemAwaitingPhone(m.orderId ?? 0, status),
    SystemEvent.incompleteDetails => l.systemIncompleteDetails(m.orderId ?? 0, status),
    SystemEvent.takenOver => l.systemTakenOver,
    SystemEvent.handedBack => l.systemHandedBack,
    SystemEvent.orderCreated => l.systemOrderCreated(m.orderId ?? 0, status),
    SystemEvent.replyBlocked => l.systemReplyBlocked(m.word ?? ''),
    SystemEvent.routedToHuman => l.systemRoutedToHuman(m.requestKind?.label(l).toLowerCase() ?? ''),
  };
}

/// A line of « Ce qui s’est passé ».
String activityText(AppLocalizations l, Activity a, Map<String, Customer> customers, Map<String, Product> products) {
  final customer = customers[a.customerId]?.shortName ?? l.testCustomer;
  return switch (a.kind) {
    ActivityKind.orderAwaitingPhone => l.activityOrderAwaitingPhone(a.orderId ?? 0, customer),
    ActivityKind.aiAsked => l.activityAiAsked(customer),
    ActivityKind.orderToValidate => l.activityOrderToValidate(a.orderId ?? 0, customer, dh(a.amount ?? 0)),
    ActivityKind.replyBlocked => l.activityReplyBlocked(a.word ?? '', customer),
    ActivityKind.photoSent => l.activityPhotoSent([products[a.productId]?.name ?? '', if (a.variantLabel.isNotEmpty) a.variantLabel].join(' · '), customer),
    ActivityKind.sellerAnswered => a.remembered ? l.activitySellerAnsweredRemembered(customer) : l.activitySellerAnswered(customer),
    ActivityKind.sellerValidated => l.activitySellerValidated(a.orderId ?? 0, customer),
  };
}

/// `Réponse à Hind B.`
String learnedSource(AppLocalizations l, LearnedAnswer a) => l.learnedFrom(a.sourceCustomer ?? l.testCustomer);

/// `Du 01/10 au 31/10`
String offerDates(AppLocalizations l, Offer o) => l.offerDates(dayMonth(o.from), dayMonth(o.to));

/// `14 vendues ce mois`, or `Nouvelle` for a pack created today.
String packSold(AppLocalizations l, Pack p) => switch (p.soldThisMonth) {
  final n? => l.packSold(n, p.masculineName ? 'masculine' : 'feminine'),
  null => l.packSoldNew,
};
