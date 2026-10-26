// Ported from the settings and activity of initState() in prototype/canvas/Main.dc.html.
import '../../models/activity.dart';
import '../../models/settings.dart';
import 'seed_time.dart';

AiSettings seedSettings() => const AiSettings(
  shopName: 'COD Agent',
  storeKind: 'Bijoux fantaisie',
  storeProfile:
      "Boutique en ligne de bijoux fantaisie en acier inoxydable (bagues, colliers, bracelets, boucles d'oreilles, parures), pour les femmes de 18 à 40 ans. Livraison dans tout le Maroc, paiement à la livraison.",
  aiInstructions:
      "Sois chaleureuse et brève. Pour une cliente qui hésite, propose une parure plutôt qu'une pièce seule. Parle toujours de l'ouverture du colis à la livraison.",
);

/// « Ce qui s’est passé » on the home screen, newest first.
List<Activity> seedActivity() => [
  Activity(kind: ActivityKind.orderAwaitingPhone, orderId: 1048, customerId: 'k13', at: at('21:36'), target: ConversationTarget('c12')),
  Activity(kind: ActivityKind.aiAsked, customerId: 'k4', at: at('21:33'), target: EscalationTarget('e1')),
  Activity(kind: ActivityKind.orderToValidate, orderId: 1045, customerId: 'k2', amount: 218, at: at('21:19'), target: OrderTarget(1045)),
  Activity(kind: ActivityKind.replyBlocked, word: 'or massif', customerId: 'k5', at: at('21:05'), target: ConversationTarget('c4')),
  Activity(
    kind: ActivityKind.photoSent,
    productId: 'p1',
    variantLabel: 'Argenté · 52',
    customerId: 'k8',
    at: at('20:55'),
    target: ConversationTarget('c7'),
  ),
];
