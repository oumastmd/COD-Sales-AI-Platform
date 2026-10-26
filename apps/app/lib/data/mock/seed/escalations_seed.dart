// Ported from ESCS0 and HUMAN0 in prototype/canvas/Main.dc.html. The prototype's labels
// (« il y a 2 h »…) are kept as times relative to the reference clock.
import '../../models/escalation.dart';
import 'seed_time.dart';

/// The 4 open questions, in the order of the queue.
List<Escalation> seedEscalations() => [
  Escalation(
    id: 'e4',
    conversationId: 'c5',
    reason: EscalationReason.complaint,
    at: ago(120),
    question: 'Salam, jani l bracelet m9tou3 lyoum. Ana mamfr7ach.',
    translation: 'Bonjour, j’ai reçu le bracelet cassé aujourd’hui. Je ne suis pas contente.',
    questionFr: 'Bracelet reçu cassé',
    summary: 'Commande #1027 livrée hier à Rabat · Bracelet Chaîne Fine doré · première réclamation de Sanaa.',
    questionAr: 'وصل السوار مكسورًا',
    summaryAr: 'الطلب #1027 وصل أمس إلى الرباط · Bracelet Chaîne Fine ذهبي · أول شكوى من سناء.',
    suggestions: [
      Suggestion(
        text: 'Je suis désolée. Envoyez-moi une photo du bracelet, je regarde et je reviens vers vous.',
        adapted: 'Sm7ili bzzaf a Sanaa. Siftili tswira dyal l bracelet, nchoufha o nrje3 lik.',
      ),
    ],
    scope: AnswerScope.particular,
  ),
  Escalation(
    id: 'e2',
    conversationId: 'c2',
    reason: EscalationReason.city,
    at: ago(51),
    city: 'Tiznit',
    question: 'Wach kat siftou l Tiznit ?',
    translation: 'Vous livrez à Tiznit ?',
    questionFr: 'Vous livrez à Tiznit ?',
    summary: 'Imane veut le Jonc Torsadé doré. Tiznit n’est pas dans votre tableau des villes : l’IA n’a donné aucun tarif.',
    questionAr: 'هل توصلون إلى تزنيت؟',
    summaryAr: 'إيمان تريد Jonc Torsadé الذهبي. تزنيت ليست في جدول المدن: لم يعطِ المساعد أي سعر.',
    suggestions: [
      Suggestion(text: 'Oui, nous livrons à Tiznit en 48 h, pour 25 DH.', adapted: 'Ah, kansiftou l Tiznit f 48 sa3a, tawsil b 25 DH.'),
    ],
    scope: AnswerScope.general,
  ),
  Escalation(
    id: 'e3',
    conversationId: 'c4',
    reason: EscalationReason.blocked,
    at: ago(37),
    question: 'Wach l collier Étoile dhab bldi ?',
    translation: 'Le collier Étoile, c’est de l’or véritable ?',
    questionFr: 'Le collier Étoile est en or véritable ?',
    summary: 'Hajar hésite sur le Collier Étoile doré. Elle veut savoir si c’est de l’or.',
    questionAr: 'هل Collier Étoile من الذهب الحقيقي؟',
    summaryAr: 'هاجر مترددة في Collier Étoile الذهبي. تريد أن تعرف هل هو ذهب.',
    blockedDraft: BlockedDraft('Ah, l collier Étoile ', 'or massif', ', ma kaytbeddelch lloun.'),
    suggestions: [
      Suggestion(
        text: 'Non, c’est de l’acier inoxydable plaqué or. La couleur est garantie 6 mois.',
        adapted: 'La, hada acier inoxydable plaqué or, machi dhab. Lloun mdemen 6 chhour.',
      ),
    ],
    scope: AnswerScope.general,
  ),
  Escalation(
    id: 'e1',
    conversationId: 'c3',
    reason: EscalationReason.unknown,
    at: ago(9),
    question: 'Vous pouvez graver un prénom sur la bague ?',
    questionFr: 'Vous pouvez graver un prénom sur la bague ?',
    summary: 'Nora veut offrir la Bague Soleil argentée. Elle demande une gravure.',
    questionAr: 'هل يمكنكم نقش اسم على الخاتم؟',
    summaryAr: 'نورة تريد إهداء Bague Soleil الفضي. تطلب نقش اسم.',
    suggestions: [
      Suggestion(
        text: 'Nous ne faisons pas de gravure pour le moment, désolée.',
        adapted: 'Nous ne faisons pas de gravure pour le moment, désolée. La Bague Soleil reste un très joli cadeau.',
      ),
      Suggestion(
        text: 'Pas de gravure, mais nous pouvons ajouter une petite carte avec le prénom.',
        adapted: 'Pas de gravure pour le moment, mais nous pouvons ajouter une petite carte avec le prénom, offerte.',
      ),
    ],
    scope: AnswerScope.general,
  ),
];

/// « À traiter par un humain »: one complaint, one exchange, one return.
List<HumanRequest> seedHumanRequests() => [
  HumanRequest(
    id: 'h1',
    conversationId: 'c5',
    kind: HumanRequestKind.complaint,
    orderId: 1027,
    since: ago(120),
    summary: 'Bracelet reçu cassé. Sanaa attend une solution.',
    summaryAr: 'وصل السوار مكسورًا. سناء تنتظر حلًا.',
    aiSaid: 'Sm7ili bzzaf 3la hadchi. Wa7ed men l’équipe ghadi ytwasel m3ak.',
  ),
  HumanRequest(
    id: 'h2',
    conversationId: 'c6',
    kind: HumanRequestKind.exchange,
    orderId: 1026,
    since: ago(180),
    summary: 'Bague Fine Duo trop petite (52). Elle voudrait une 56.',
    summaryAr: 'Bague Fine Duo صغير جدًا (52). تريد مقاس 56.',
    aiSaid: 'Fhmtek. Wa7ed men l’équipe ghadi ytwasel m3ak bach nchoufo lbeddel.',
  ),
  HumanRequest(
    id: 'h3',
    conversationId: 'c10',
    kind: HumanRequestKind.productReturn,
    orderId: 1028,
    since: ago(240),
    summary: 'Boucles Perle argentées : elles ne lui plaisent pas, elle veut les renvoyer.',
    summaryAr: 'Boucles Perle الفضية: لم تعجبها، تريد إرجاعها.',
    aiSaid: 'Mfhoum. Wa7ed men l’équipe ghadi ytwasel m3ak.',
  ),
];
