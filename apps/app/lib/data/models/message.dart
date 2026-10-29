import 'ad.dart';
import 'escalation.dart';
import 'order.dart';

enum MessageSender { customer, ai, seller, system }

/// WhatsApp delivery ticks of an outgoing message.
enum DeliveryStatus { sent, delivered, read, failed }

/// A message of a conversation. Texts written by the customer, the AI or the seller are data;
/// system lines ([SystemMessage]) are typed and worded in the UI.
sealed class Message {
  const Message({required this.id, required this.sender, required this.at});

  /// `m1`, `m2`… in creation order, as in the prototype (the digits seed the voice waveform).
  final String id;
  final MessageSender sender;
  final DateTime at;
}

class TextMessage extends Message {
  const TextMessage({
    required super.id,
    required super.sender,
    required super.at,
    required this.text,
    this.why = const [],
    this.status,
    this.relayed = false,
    this.original,
    this.template = false,
    this.sendError,
    this.tapped,
  });

  final String text;

  /// The id of the button or row the customer tapped, when this message is a tap.
  final String? tapped;

  /// Why WhatsApp refused the message (stored by the server when it is `failed`).
  final String? sendError;

  /// « Pourquoi cette réponse » lines of an AI message.
  final List<String> why;

  /// Null for incoming messages.
  final DeliveryStatus? status;

  /// The seller's answer, adapted by the AI to the customer's language; [original] is what the seller wrote.
  final bool relayed;
  final String? original;

  /// Sent with an approved WhatsApp template (order confirmation).
  final bool template;
}

class VoiceMessage extends Message {
  const VoiceMessage({required super.id, required super.at, required this.duration, required this.transcript})
    : super(sender: MessageSender.customer);

  final Duration duration;
  final String transcript;
}

/// A real photo of a variant, sent by the AI.
class ImageMessage extends Message {
  const ImageMessage({
    required super.id,
    required super.at,
    required this.productId,
    this.variantLabel = '',
    required this.caption,
    this.why = const [],
    this.status = DeliveryStatus.read,
    this.mediaPath,
  }) : super(sender: MessageSender.ai);

  final String productId;
  /// Label of the variant whose photo was sent (`Doré · 54`).
  final String variantLabel;
  final String caption;
  final List<String> why;
  final DeliveryStatus status;

  /// Where the photo sent is stored (bucket `chat-media`); null in the demo.
  final String? mediaPath;
}

/// A choice the customer can tap (a WhatsApp reply button or list row).
class Choice {
  const Choice({required this.id, required this.title, this.description});

  final String id;
  final String title;
  final String? description;
}

/// Clickable choices the shop sent (menu of offers, categories, products), built by the server from the catalog.
class ChoicesMessage extends Message {
  const ChoicesMessage({
    required super.id,
    required super.at,
    required super.sender,
    required this.text,
    required this.choices,
    this.list = false,
    this.listButton,
    this.why = const [],
    this.status = DeliveryStatus.read,
  });

  final String text;
  final List<Choice> choices;

  /// A list (opened by [listButton]) rather than buttons.
  final bool list;
  final String? listButton;
  final List<String> why;
  final DeliveryStatus status;
}

class RecapLine {
  const RecapLine(this.label, this.amount);

  final String label;
  final String amount;
}

/// The single order summary the AI sends before the customer confirms.
class RecapMessage extends Message {
  const RecapMessage({
    required super.id,
    required super.at,
    required this.lines,
    required this.total,
    required this.address,
    required this.question,
    this.why = const [],
    this.status = DeliveryStatus.read,
    this.choices = const [],
  }) : super(sender: MessageSender.ai);

  /// Buttons sent under the summary (« تأكيد الطلب »), when the shop uses clickable menus.
  final List<Choice> choices;
  final List<RecapLine> lines;
  final String total;
  final String address;

  /// Closing question in the customer's language (« Wach nconfirmi lik ? »).
  final String question;
  final List<String> why;
  final DeliveryStatus status;
}

enum SystemEvent {
  /// The customer came from [SystemMessage.adId].
  adArrival,

  /// The AI asked the seller ([SystemMessage.reason]).
  escalated,

  /// Order [SystemMessage.orderId] is « Nouvelle »: the AI waits for the phone number.
  awaitingPhone,

  /// Order [SystemMessage.orderId] is « Nouvelle »: details missing.
  incompleteDetails,
  takenOver,
  handedBack,

  /// The AI created order [SystemMessage.orderId] with status [SystemMessage.orderStatus].
  orderCreated,

  /// The pre-send check blocked a reply containing [SystemMessage.word].
  replyBlocked,

  /// Sent to « À traiter par un humain » ([SystemMessage.requestKind]).
  routedToHuman,
}

class SystemMessage extends Message {
  const SystemMessage({
    required super.id,
    required super.at,
    required this.event,
    this.adId,
    this.reason,
    this.orderId,
    this.orderStatus,
    this.word,
    this.requestKind,
    this.network,
  }) : super(sender: MessageSender.system);

  final SystemEvent event;
  final String? adId;
  final EscalationReason? reason;
  final int? orderId;
  final OrderStatus? orderStatus;
  final String? word;
  final HumanRequestKind? requestKind;

  /// The network named on an ad-arrival line when it is not the ad's own (the demo's line says Instagram for a Facebook ad, as the prototype does).
  final AdNetwork? network;
}
