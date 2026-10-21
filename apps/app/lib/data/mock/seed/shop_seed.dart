// Ported from the settings and activity of initState() in prototype/canvas/Main.dc.html.
import '../../models/activity.dart';
import '../../models/product.dart';
import '../../models/settings.dart';
import 'seed_time.dart';

AiSettings seedSettings() => const AiSettings(shopName: 'COD Agent');

/// « Ce qui s’est passé » on the home screen, newest first.
List<Activity> seedActivity() => [
  Activity(kind: ActivityKind.orderAwaitingPhone, orderId: 1048, customerId: 'k13', at: at('21:36'), target: ConversationTarget('c12')),
  Activity(kind: ActivityKind.aiAsked, customerId: 'k4', at: at('21:33'), target: EscalationTarget('e1')),
  Activity(kind: ActivityKind.orderToValidate, orderId: 1045, customerId: 'k2', amount: 218, at: at('21:19'), target: OrderTarget(1045)),
  Activity(kind: ActivityKind.replyBlocked, word: 'or massif', customerId: 'k5', at: at('21:05'), target: ConversationTarget('c4')),
  Activity(
    kind: ActivityKind.photoSent,
    productId: 'p1',
    metal: Metal.silver,
    customerId: 'k8',
    at: at('20:55'),
    target: ConversationTarget('c7'),
  ),
];
