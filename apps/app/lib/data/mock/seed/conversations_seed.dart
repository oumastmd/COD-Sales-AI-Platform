// Ported from buildConvs() in prototype/canvas/Main.dc.html.
import '../../models/conversation.dart';
import '../../models/escalation.dart';
import '../../models/message.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import 'seed_time.dart';

/// Hands out message ids (`m1`, `m2`…) in creation order, like `mid()` in the prototype.
class MessageIds {
  MessageIds([this._last = 0]);

  int _last;
  String next() => 'm${++_last}';
}

/// The 24 conversations, in the prototype's creation order (message ids follow it).
List<Conversation> seedConversations(MessageIds ids) {
  final m = _Messages(ids);
  const ok = 'Contrôle réussi · aucune phrase interdite';
  final list = [
    _conv('c3', 'k4', ConversationMode.waiting, unread: 1, adId: 'ad2', language: ConversationLanguage.french, freeUntil: date(27, 10), [
      m.system(at('21:30'), SystemEvent.adArrival, adId: 'ad2'),
      m.text(MessageSender.customer, at('21:31'), 'Bonsoir, la bague Soleil existe en argenté ?'),
      m.text(
        MessageSender.ai,
        at('21:31'),
        'Bonsoir ! Oui, la Bague Soleil existe en argenté, à 129 DH. Tailles 52 à 58.',
        why: ['Pub reconnue · Bague Soleil', 'Catalogue · argenté : 12 en stock', ok],
      ),
      m.image(at('21:31'), 'p1', Metal.silver, 'Photo réelle · Bague Soleil · Argenté'),
      m.text(MessageSender.customer, at('21:33'), 'Super. Vous pouvez graver un prénom sur la bague ?'),
      m.text(
        MessageSender.ai,
        at('21:33'),
        'Je vérifie et je reviens vers vous très vite.',
        why: ['Aucune réponse connue pour « gravure »', 'Question envoyée à la vendeuse'],
      ),
      m.system(at('21:33'), SystemEvent.escalated, reason: EscalationReason.unknown),
    ]),
    _conv('c12', 'k13', ConversationMode.ai, language: ConversationLanguage.darijaLatin, orderId: 1048, cost: 0.21, [
      m.text(
        MessageSender.customer,
        at('21:34'),
        'Salam, bghit l boucles perle doré, f Marrakech',
        tr: 'Bonjour, je veux les boucles perle dorées, à Marrakech',
      ),
      m.text(
        MessageSender.ai,
        at('21:34'),
        'Salam ! Boucles Perle doré b 119 DH, tawsil l Marrakech 30 DH. 3tini smitek o l3onwan 3afak.',
        why: ['Catalogue · Boucles Perle', 'Villes · Marrakech 30 DH', ok],
      ),
      m.text(MessageSender.customer, at('21:36'), 'Fatima-Zahra Lahlou, Gueliz, rue de Yougoslavie 22'),
      m.system(at('21:36'), SystemEvent.awaitingPhone, orderId: 1048, orderStatus: OrderStatus.newOrder),
    ]),
    _conv('c9', 'k10', ConversationMode.seller, adId: 'ad2', language: ConversationLanguage.darijaLatin, freeUntil: date(26, 10), [
      m.voice(
        at('21:18'),
        12,
        'Salam, bghit nchri 3 dyal l bagues l l3ers dyal khti, wach kayn chi remise ?',
        tr: 'Je veux acheter 3 bagues pour le mariage de ma sœur, il y a une remise ?',
      ),
      m.text(
        MessageSender.ai,
        at('21:19'),
        'Ma kaynch tkhfid f l’unité, walakin kayn l’offre : 2 pièces = tawsil b blash.',
        why: ['Pas de négociation', 'Offre active · 2 pièces = livraison gratuite'],
      ),
      m.system(at('21:20'), SystemEvent.takenOver),
      m.text(
        MessageSender.seller,
        at('21:22'),
        'Salam Zineb, pour 3 bagues je vous offre la livraison et une pochette cadeau pour chacune.',
      ),
      m.text(
        MessageSender.customer,
        at('21:26'),
        'Waaa mzyan, chokran bzzaf ! Ghadi nsifet lik les tailles.',
        tr: 'Super, merci beaucoup ! Je vous envoie les tailles.',
      ),
    ]),
    _conv(
      'c1',
      'k2',
      ConversationMode.ai,
      adId: 'ad1',
      language: ConversationLanguage.darijaLatin,
      orderId: 1045,
      freeUntil: date(25, 10),
      [
        m.system(at('21:12'), SystemEvent.adArrival, adId: 'ad1'),
        m.text(MessageSender.customer, at('21:12'), 'Salam, bch7al hadi ?', tr: 'Bonjour, c’est combien ?'),
        m.text(
          MessageSender.ai,
          at('21:12'),
          'Wa alaykoum salam, merhba bik. Parure Lune (collier + boucles) b 199 DH. Kayna f doré o argenté. Bghiti nsiftlik tsawer ?',
          why: ['Pub reconnue · Parure Lune', 'Catalogue · 199 DH · doré, argenté', ok],
        ),
        m.voice(at('21:14'), 6, 'Wach kayt7ell l’or ? Ma kaybdlch lloun ?', tr: 'Est-ce que la dorure part ? La couleur ne change pas ?'),
        m.text(
          MessageSender.ai,
          at('21:14'),
          'Hiya plaqué or 3la acier inoxydable, lloun mdemen 6 chhour f l’usage 3adi. Bach t3ich ktar, b3ediha 3la lma o l’parfum.',
          why: ['Vocal transcrit · confiance élevée', 'Source : fiche « Qualité et garantie »', ok],
        ),
        m.image(at('21:14'), 'p5', Metal.gold, 'Photo réelle · Parure Lune · Doré', why: ['Variante doré · photo réelle disponible']),
        m.text(MessageSender.customer, at('21:16'), 'Mzyan, bghit wa7da doré f Agadir.', tr: 'Très bien, j’en veux une dorée à Agadir.'),
        m.text(
          MessageSender.ai,
          at('21:16'),
          'Mzyan ! 3tini smitek kamla, l3onwan o nmra dyal tilifoun 3afak.',
          why: ['Ville reconnue · Agadir · 19 DH'],
        ),
        m.text(MessageSender.customer, at('21:18'), 'Khadija Elalami, Hay Salam bloc C n° 14, 0662 48 19 73'),
        m.recap(
          at('21:18'),
          [RecapLine('Parure Lune · Doré', '199 DH'), RecapLine('Livraison Agadir · 24 h', '19 DH')],
          total: '218 DH',
          address: 'Khadija Elalami · Hay Salam, bloc C, n° 14 · Agadir · +212 662 48 19 73',
          question: 'Wach nconfirmi lik ?',
          why: ['Téléphone valide et normalisé', 'Montants vérifiés : catalogue et tableau des villes'],
        ),
        m.text(MessageSender.customer, at('21:19'), 'Ah confirmi', tr: 'Oui, confirmez'),
        m.system(at('21:19'), SystemEvent.orderCreated, orderId: 1045, orderStatus: OrderStatus.toValidate),
      ],
    ),
    _conv(
      'c4',
      'k5',
      ConversationMode.waiting,
      unread: 1,
      adId: 'ad3',
      language: ConversationLanguage.darijaLatin,
      freeUntil: date(24, 10),
      [
        m.system(at('21:02'), SystemEvent.adArrival, adId: 'ad3'),
        m.text(MessageSender.customer, at('21:03'), 'Salam, chhal taman dyal had sansla ?', tr: 'Bonjour, combien coûte ce collier ?'),
        m.text(
          MessageSender.ai,
          at('21:03'),
          'Salam ! Collier Étoile b 159 DH, f doré o argenté. Kayn 40, 45 o 50 cm.',
          why: ['Pub reconnue · Collier Étoile', 'Catalogue · 159 DH', ok],
        ),
        m.text(
          MessageSender.customer,
          at('21:05'),
          'Wach l collier Étoile dhab bldi ?',
          tr: 'Le collier Étoile, c’est de l’or véritable ?',
        ),
        m.system(at('21:05'), SystemEvent.replyBlocked, word: 'or massif'),
        m.text(
          MessageSender.ai,
          at('21:05'),
          'Ghadi nt2akkd lik o nrje3 lik daba.',
          why: ['Réponse préparée bloquée par le contrôle', 'Question envoyée à la vendeuse'],
        ),
      ],
    ),
    _conv('c8', 'k9', ConversationMode.ai, adId: 'ad3', language: ConversationLanguage.french, orderId: 1044, freeUntil: date(24, 10), [
      m.system(at('20:56'), SystemEvent.adArrival, adId: 'ad3'),
      m.text(MessageSender.customer, at('20:57'), 'Bonjour, le collier Étoile existe en 45 cm ?'),
      m.text(
        MessageSender.ai,
        at('20:57'),
        'Bonjour ! Oui, le Collier Étoile existe en 45 cm, en doré et en argenté, à 159 DH.',
        why: ['Catalogue · 45 cm doré : 8 en stock', ok],
      ),
      m.text(MessageSender.customer, at('20:59'), 'Parfait, en doré. Ghita Bennis, 27 rue Ibnou Mounir, Maarif, Casablanca. 0675 21 90 44'),
      m.recap(
        at('20:59'),
        [RecapLine('Collier Étoile · Doré · 45 cm', '159 DH'), RecapLine('Livraison Casablanca · 48 h', '35 DH')],
        total: '194 DH',
        address: 'Ghita Bennis · 27 rue Ibnou Mounir, Maarif · Casablanca · +212 675 21 90 44',
        question: 'Je confirme la commande ?',
        why: ['Montants vérifiés', ok],
      ),
      m.text(MessageSender.customer, at('21:01'), 'Oui je confirme'),
      m.system(at('21:01'), SystemEvent.orderCreated, orderId: 1044, orderStatus: OrderStatus.toValidate),
    ]),
    _conv('c7', 'k8', ConversationMode.ai, unread: 2, language: ConversationLanguage.darijaArabic, cost: 0.18, [
      m.voice(
        at('20:55'),
        9,
        'واش كاين الخاتم ف الفضي؟ وبشحال التوصيل لفاس؟',
        tr: 'La bague existe en argenté ? Combien coûte la livraison à Fès ?',
      ),
      m.text(
        MessageSender.ai,
        at('20:55'),
        'مرحبا بيك. خاتم الشمس كاين ف الفضي ب 129 درهم. التوصيل لفاس 35 درهم ف 72 ساعة.',
        why: ['Vocal transcrit · darija arabe', 'Catalogue · Bague Soleil argenté', 'Villes · Fès 35 DH · 72 h', ok],
      ),
      m.image(at('20:55'), 'p1', Metal.silver, 'Photo réelle · Bague Soleil · Argenté'),
      m.text(MessageSender.customer, at('20:58'), 'شكرا، غادي نفكر ونرجع ليك', tr: 'Merci, je vais réfléchir et je reviens vers vous.'),
      m.text(MessageSender.ai, at('20:58'), 'مرحبا، أنا هنا إلى احتجتي شي حاجة.', why: [ok]),
    ]),
    _conv('c2', 'k3', ConversationMode.waiting, language: ConversationLanguage.darijaLatin, cost: 0.12, [
      m.text(MessageSender.customer, at('20:49'), 'Salam, 3endkom l jonc li f story ?', tr: 'Bonjour, vous avez le jonc de la story ?'),
      m.text(MessageSender.ai, at('20:49'), 'Salam ! Ah, Jonc Torsadé b 139 DH, f doré o or rose.', why: ['Catalogue · Jonc Torsadé', ok]),
      m.text(MessageSender.customer, at('20:51'), 'Wach kat siftou l Tiznit ?', tr: 'Vous livrez à Tiznit ?'),
      m.text(
        MessageSender.ai,
        at('20:51'),
        'Ghadi nt2akkd lik mn tawsil l Tiznit o nrje3 lik daba.',
        why: ['Tiznit absente du tableau des villes', 'Aucun tarif inventé', 'Question envoyée à la vendeuse'],
      ),
      m.system(at('20:51'), SystemEvent.escalated, reason: EscalationReason.city),
    ]),
    _conv('c13', 'k14', ConversationMode.ai, language: ConversationLanguage.french, orderId: 1046, cost: 0.24, [
      m.text(MessageSender.customer, at('21:22'), 'Bonsoir, je prends le jonc doré pour Rabat.'),
      m.text(
        MessageSender.ai,
        at('21:22'),
        'Avec plaisir ! Jonc Torsadé doré, 139 DH, livraison Rabat 35 DH. Il me manque votre adresse et votre téléphone.',
        why: ['Catalogue · Jonc Torsadé doré : 4', 'Villes · Rabat 35 DH', ok],
      ),
      m.text(MessageSender.customer, at('21:24'), 'Je vous les envoie demain matin.'),
      m.system(at('21:24'), SystemEvent.incompleteDetails, orderId: 1046, orderStatus: OrderStatus.newOrder),
    ]),
    _conv(
      'c11',
      'k12',
      ConversationMode.ai,
      adId: 'ad2',
      language: ConversationLanguage.darijaLatin,
      orderId: 1043,
      freeUntil: date(25, 10),
      [
        m.text(MessageSender.customer, at('18:58'), 'Bghit l bague soleil or rose 54 o bracelet doré'),
        m.text(
          MessageSender.ai,
          at('18:58'),
          'Mzyan ! B jouj d les pièces, tawsil b blash. Total 228 DH.',
          why: ['Offre · 2 pièces = livraison gratuite', ok],
        ),
        m.text(MessageSender.customer, at('19:02'), 'Ah confirmi'),
        m.system(at('19:02'), SystemEvent.orderCreated, orderId: 1043, orderStatus: OrderStatus.toValidate),
      ],
    ),
    _conv('c5', 'k6', ConversationMode.toHandle, language: ConversationLanguage.darijaLatin, orderId: 1027, cost: 0.31, [
      m.text(
        MessageSender.customer,
        at('19:40'),
        'Salam, jani l bracelet m9tou3 lyoum. Ana mamfr7ach.',
        tr: 'Bonjour, j’ai reçu le bracelet cassé aujourd’hui. Je ne suis pas contente.',
      ),
      m.text(
        MessageSender.ai,
        at('19:41'),
        'Sm7ili bzzaf 3la hadchi. Wa7ed men l’équipe ghadi ytwasel m3ak bach n7llo lmochkil.',
        why: ['Réclamation détectée', 'Aucune promesse faite', 'Envoyée à « À traiter par un humain »'],
      ),
      m.system(at('19:41'), SystemEvent.routedToHuman, requestKind: HumanRequestKind.complaint),
    ]),
    _conv(
      'c6',
      'k7',
      ConversationMode.toHandle,
      adId: 'ad2',
      language: ConversationLanguage.darijaLatin,
      orderId: 1026,
      freeUntil: date(23, 10),
      [
        m.text(
          MessageSender.customer,
          at('18:35'),
          'Salam, l bague jatni sghira, wach n9dr nbeddelha b 56 ?',
          tr: 'La bague est trop petite, puis-je l’échanger contre une 56 ?',
        ),
        m.text(
          MessageSender.ai,
          at('18:37'),
          'Fhmtek. Wa7ed men l’équipe ghadi ytwasel m3ak bach nchoufo lbeddel.',
          why: ['Échange détecté', 'Aucune promesse faite'],
        ),
        m.system(at('18:37'), SystemEvent.routedToHuman, requestKind: HumanRequestKind.exchange),
      ],
    ),
  ];
  // Older conversations: one question, one answer.
  for (final (id, customerId, minutes, adId, question, answer, orderId) in _short) {
    list.add(
      Conversation(
        id: id,
        customerId: customerId,
        mode: id == 'c10' ? ConversationMode.toHandle : ConversationMode.ai,
        adId: adId,
        language: ConversationLanguage.darijaLatin,
        orderId: orderId,
        cost: adId != null ? 0 : 0.2 + (minutes % 7) * 0.04,
        freeUntil: adId != null ? date(26, 10) : null,
        messages: [
          m.text(MessageSender.customer, ago(minutes), question),
          m.text(MessageSender.ai, ago(minutes), answer, why: ['Contrôle réussi']),
        ],
        lastActivityAt: ago(minutes),
      ),
    );
  }
  return list;
}

Conversation _conv(
  String id,
  String customerId,
  ConversationMode mode,
  List<Message> messages, {
  int unread = 0,
  String? adId,
  required ConversationLanguage language,
  int? orderId,
  double cost = 0,
  DateTime? freeUntil,
}) => Conversation(
  id: id,
  customerId: customerId,
  mode: mode,
  unread: unread,
  adId: adId,
  language: language,
  orderId: orderId,
  cost: cost,
  freeUntil: freeUntil,
  messages: messages,
  lastActivityAt: messages.last.at,
);

/// Builders matching tx(), vo(), im(), rc() and sy() of the prototype.
class _Messages {
  _Messages(this._ids);

  final MessageIds _ids;

  TextMessage text(MessageSender sender, DateTime at, String text, {String? tr, List<String> why = const []}) => TextMessage(
    id: _ids.next(),
    sender: sender,
    at: at,
    text: text,
    translation: tr,
    why: why,
    status: sender == MessageSender.customer ? null : DeliveryStatus.read,
  );

  VoiceMessage voice(DateTime at, int seconds, String transcript, {required String tr}) => VoiceMessage(
    id: _ids.next(),
    at: at,
    duration: Duration(seconds: seconds),
    transcript: transcript,
    translation: tr,
  );

  ImageMessage image(DateTime at, String productId, Metal metal, String caption, {List<String> why = const []}) =>
      ImageMessage(id: _ids.next(), at: at, productId: productId, metal: metal, caption: caption, why: why);

  RecapMessage recap(
    DateTime at,
    List<RecapLine> lines, {
    required String total,
    required String address,
    required String question,
    List<String> why = const [],
  }) => RecapMessage(id: _ids.next(), at: at, lines: lines, total: total, address: address, question: question, why: why);

  SystemMessage system(
    DateTime at,
    SystemEvent event, {
    String? adId,
    EscalationReason? reason,
    int? orderId,
    OrderStatus? orderStatus,
    String? word,
    HumanRequestKind? requestKind,
  }) => SystemMessage(
    id: _ids.next(),
    at: at,
    event: event,
    adId: adId,
    reason: reason,
    orderId: orderId,
    orderStatus: orderStatus,
    word: word,
    requestKind: requestKind,
  );
}

/// (id, customer, minutes ago, ad, question, answer, order): the `G` table of buildConvs().
const _short = [
  ('c14', 'k15', 182, 'ad2', 'Bch7al l bague fine duo ?', 'Bague Fine Duo b 79 DH, jouj d les bagues. Kayna f doré o argenté.', 1042),
  ('c10', 'k11', 227, null, 'Bghit nrj3 l boucles, ma 3jbonich.', 'Mfhoum. Wa7ed men l’équipe ghadi ytwasel m3ak.', 1028),
  ('c15', 'k16', 262, 'ad3', 'Wach wsel l colis dyali ?', 'Commande #1041 confirmée. Ghadi tweslek f 72 sa3a.', 1041),
  ('c16', 'k17', 337, null, 'Merci, j’ai bien reçu la confirmation.', 'Avec plaisir ! Le livreur vous appellera avant de passer.', 1040),
  ('c17', 'k18', 450, 'ad2', 'Imta ghadi ywsel ?', 'Ghadi ywslek ghda f Agadir, l livreur ghadi y3iyet lik 9bel.', 1039),
  ('c18', 'k19', 552, null, 'Salam, l bracelet ba9i ma wsel ?', 'Rah m3a l livreur Colis Atlas, ghadi ywslek f 24 sa3a.', 1038),
  ('c19', 'k20', 1500, 'ad1', 'Chokran, l parure zwina bzzaf !', 'Bsaha a Btissam ! Ila bghiti chi 7aja khra ana hna.', 1037),
  (
    'c20',
    'k21',
    1700,
    null,
    'Le livreur passe à quelle heure ?',
    'Le livreur Colis Atlas vous appellera avant de passer, en général l’après-midi.',
    1036,
  ),
  ('c21', 'k22', 1800, null, 'Salam', 'Salam Loubna ! L livreur 7awel y3iyet lik, wach n9dro n3awdo ghda ?', 1035),
  ('c22', 'k23', 2950, 'ad3', 'Wach kayn 50 cm ?', 'Ah, Collier Étoile 50 cm kayn f doré, 159 DH.', 1034),
  ('c23', 'k24', 4200, 'ad2', 'Bonjour, ma commande arrive quand ?', 'Votre colis est en route avec Colis Atlas.', 1031),
  ('c24', 'k25', 3050, 'ad2', '…', 'Salam Najat, l livreur ma l9akch. Imta n9dro n3awdo ?', 1033),
];
