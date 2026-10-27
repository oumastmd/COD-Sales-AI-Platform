// Ported from buildConvs() in prototype/canvas/Main.dc.html.
import '../../models/conversation.dart';
import '../../models/escalation.dart';
import '../../models/message.dart';
import '../../models/order.dart';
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
  const ok = 'check_passed_banned';
  final list = [
    _conv('c3', 'k4', ConversationMode.waiting, unread: 1, adId: 'ad2', language: ConversationLanguage.french, freeUntil: date(27, 10), [
      m.system(at('21:30'), SystemEvent.adArrival, adId: 'ad2'),
      m.text(MessageSender.customer, at('21:31'), 'Bonsoir, la bague Soleil existe en argenté ?'),
      m.text(
        MessageSender.ai,
        at('21:31'),
        'مساء الخير ! إيه، Bague Soleil كاينة ف الفضي ب 129 درهم. المقاسات من 52 حتى 58.',
        why: ['ad_recognized|Bague Soleil', 'catalog_stock|argenté|12', ok],
      ),
      m.image(at('21:31'), 'p1', 'Argenté · 52', 'Photo réelle · Bague Soleil · Argenté'),
      m.text(MessageSender.customer, at('21:33'), 'Super. Vous pouvez graver un prénom sur la bague ?'),
      m.text(
        MessageSender.ai,
        at('21:33'),
        'لحظة من فضلكم، غادي نتأكد ونرجع ليكم فأقرب وقت.',
        why: ['no_known_answer|gravure', 'question_sent'],
      ),
      m.system(at('21:33'), SystemEvent.escalated, reason: EscalationReason.unknown),
    ]),
    _conv('c12', 'k13', ConversationMode.ai, language: ConversationLanguage.darijaLatin, orderId: 1048, cost: 0.21, [
      m.text(
        MessageSender.customer,
        at('21:34'),
        'Salam, bghit l boucles perle doré, f Marrakech',
      ),
      m.text(
        MessageSender.ai,
        at('21:34'),
        'سلام ! Boucles Perle ذهبي ب 119 درهم، التوصيل لمراكش 30 درهم. عطيونا الاسم والعنوان ديالكم من فضلكم.',
        why: ['catalog_item|Boucles Perle', 'city_row_fee|Marrakech|30', ok],
      ),
      m.text(MessageSender.customer, at('21:36'), 'Fatima-Zahra Lahlou, Gueliz, rue de Yougoslavie 22'),
      m.system(at('21:36'), SystemEvent.awaitingPhone, orderId: 1048, orderStatus: OrderStatus.newOrder),
    ]),
    _conv('c9', 'k10', ConversationMode.seller, adId: 'ad2', language: ConversationLanguage.darijaLatin, freeUntil: date(26, 10), [
      m.voice(
        at('21:18'),
        12,
        'Salam, bghit nchri 3 dyal l bagues l l3ers dyal khti, wach kayn chi remise ?',
      ),
      m.text(
        MessageSender.ai,
        at('21:19'),
        'ما كاينش تخفيض فالقطعة، ولكن كاين عرض : قطعتين = التوصيل مجاني.',
        why: ['no_negotiation', 'offer_active|2 pièces = livraison gratuite'],
      ),
      m.system(at('21:20'), SystemEvent.takenOver),
      m.text(
        MessageSender.seller,
        at('21:22'),
        'سلام زينب، فـ 3 خواتم كنعطيكم التوصيل مجاني وكيس هدية لكل وحدة.',
      ),
      m.text(
        MessageSender.customer,
        at('21:26'),
        'Waaa mzyan, chokran bzzaf ! Ghadi nsifet lik les tailles.',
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
        m.text(MessageSender.customer, at('21:12'), 'Salam, bch7al hadi ?'),
        m.text(
          MessageSender.ai,
          at('21:12'),
          'وعليكم السلام، مرحبا بيكم. Parure Lune (قلادة + حلقان) ب 199 درهم. كاينة ف الذهبي والفضي. بغيتو نصيفطو ليكم الصور؟',
          why: ['ad_recognized|Parure Lune', 'catalog_amount_options|199|doré, argenté', ok],
        ),
        m.voice(at('21:14'), 6, 'Wach kayt7ell l’or ? Ma kaybdlch lloun ?'),
        m.text(
          MessageSender.ai,
          at('21:14'),
          'هي مطلية بالذهب على الفولاذ المقاوم للصدأ، واللون كيدوم 6 شهور ف الاستعمال العادي. باش تعيش بزاف، بعدوها على الما والعطر.',
          why: ['voice_confident', 'source_sheet', ok],
        ),
        m.image(at('21:14'), 'p5', 'Doré', 'Photo réelle · Parure Lune · Doré', why: ['variant_photo|doré']),
        m.text(MessageSender.customer, at('21:16'), 'Mzyan, bghit wa7da doré f Agadir.'),
        m.text(
          MessageSender.ai,
          at('21:16'),
          'مزيان ! عطيونا الاسم الكامل، العنوان ورقم التيليفون من فضلكم.',
          why: ['city_known|Agadir|19'],
        ),
        m.text(MessageSender.customer, at('21:18'), 'Khadija Elalami, Hay Salam bloc C n° 14, 0662 48 19 73'),
        m.recap(
          at('21:18'),
          [RecapLine('Parure Lune · Doré', '199 DH'), RecapLine('التوصيل Agadir · 24 س', '19 DH')],
          total: '218 DH',
          address: 'Khadija Elalami · Hay Salam, bloc C, n° 14 · Agadir · +212 662 48 19 73',
          question: 'واش نأكدو الطلب؟',
          why: ['phone_valid', 'amounts_verified'],
        ),
        m.text(MessageSender.customer, at('21:19'), 'Ah confirmi'),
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
        m.text(MessageSender.customer, at('21:03'), 'Salam, chhal taman dyal had sansla ?'),
        m.text(
          MessageSender.ai,
          at('21:03'),
          'سلام ! Collier Étoile ب 159 درهم، ف الذهبي والفضي. كاين 40، 45 و 50 سم.',
          why: ['ad_recognized|Collier Étoile', 'catalog_amount|159', ok],
        ),
        m.text(
          MessageSender.customer,
          at('21:05'),
          'Wach l collier Étoile dhab bldi ?',
        ),
        m.system(at('21:05'), SystemEvent.replyBlocked, word: 'or massif'),
        m.text(
          MessageSender.ai,
          at('21:05'),
          'لحظة من فضلكم، غادي نتأكد ونرجع ليكم فأقرب وقت.',
          why: ['draft_blocked', 'question_sent'],
        ),
      ],
    ),
    _conv('c8', 'k9', ConversationMode.ai, adId: 'ad3', language: ConversationLanguage.french, orderId: 1044, freeUntil: date(24, 10), [
      m.system(at('20:56'), SystemEvent.adArrival, adId: 'ad3'),
      m.text(MessageSender.customer, at('20:57'), 'Bonjour, le collier Étoile existe en 45 cm ?'),
      m.text(
        MessageSender.ai,
        at('20:57'),
        'مرحبا بيكم ! إيه، Collier Étoile كاين ب 45 سم، ف الذهبي والفضي، ب 159 درهم.',
        why: ['catalog_stock|45 cm doré|8', ok],
      ),
      m.text(MessageSender.customer, at('20:59'), 'Parfait, en doré. Ghita Bennis, 27 rue Ibnou Mounir, Maarif, Casablanca. 0675 21 90 44'),
      m.recap(
        at('20:59'),
        [RecapLine('Collier Étoile · Doré · 45 cm', '159 DH'), RecapLine('التوصيل Casablanca · 48 س', '35 DH')],
        total: '194 DH',
        address: 'Ghita Bennis · 27 rue Ibnou Mounir, Maarif · Casablanca · +212 675 21 90 44',
        question: 'واش نأكدو الطلب؟',
        why: ['amounts_ok', ok],
      ),
      m.text(MessageSender.customer, at('21:01'), 'Oui je confirme'),
      m.system(at('21:01'), SystemEvent.orderCreated, orderId: 1044, orderStatus: OrderStatus.toValidate),
    ]),
    _conv('c7', 'k8', ConversationMode.ai, unread: 2, language: ConversationLanguage.darijaArabic, cost: 0.18, [
      m.voice(
        at('20:55'),
        9,
        'واش كاين الخاتم ف الفضي؟ وبشحال التوصيل لفاس؟',
      ),
      m.text(
        MessageSender.ai,
        at('20:55'),
        'مرحبا بيكم. خاتم الشمس كاين ف الفضي ب 129 درهم. التوصيل لفاس 35 درهم ف 72 ساعة.',
        why: ['voice_language|darija_arabic', 'catalog_item|Bague Soleil argenté', 'city_row|Fès|35|72', ok],
      ),
      m.image(at('20:55'), 'p1', 'Argenté · 52', 'Photo réelle · Bague Soleil · Argenté'),
      m.text(MessageSender.customer, at('20:58'), 'شكرا، غادي نفكر ونرجع ليك'),
      m.text(MessageSender.ai, at('20:58'), 'مرحبا، أنا هنا إلى احتجتو شي حاجة.', why: [ok]),
    ]),
    _conv('c2', 'k3', ConversationMode.waiting, language: ConversationLanguage.darijaLatin, cost: 0.12, [
      m.text(MessageSender.customer, at('20:49'), 'Salam, 3endkom l jonc li f story ?'),
      m.text(MessageSender.ai, at('20:49'), 'سلام ! إيه، Jonc Torsadé ب 139 درهم، ف الذهبي والذهب الوردي.', why: ['catalog_item|Jonc Torsadé', ok]),
      m.text(MessageSender.customer, at('20:51'), 'Wach kat siftou l Tiznit ?'),
      m.text(
        MessageSender.ai,
        at('20:51'),
        'لحظة من فضلكم، غادي نتأكد من التوصيل لتيزنيت ونرجع ليكم فأقرب وقت.',
        why: ['city_missing|Tiznit', 'no_fee_invented', 'question_sent'],
      ),
      m.system(at('20:51'), SystemEvent.escalated, reason: EscalationReason.city),
    ]),
    _conv('c13', 'k14', ConversationMode.ai, language: ConversationLanguage.french, orderId: 1046, cost: 0.24, [
      m.text(MessageSender.customer, at('21:22'), 'Bonsoir, je prends le jonc doré pour Rabat.'),
      m.text(
        MessageSender.ai,
        at('21:22'),
        'بكل سرور ! Jonc Torsadé ذهبي، 139 درهم، التوصيل للرباط 35 درهم. خاصني العنوان ورقم التيليفون ديالكم.',
        why: ['catalog_count|Jonc Torsadé doré|4', 'city_row_fee|Rabat|35', ok],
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
          'مزيان ! بقطعتين، التوصيل مجاني. المجموع 228 درهم.',
          why: ['offer_named|2 pièces = livraison gratuite', ok],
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
      ),
      m.text(
        MessageSender.ai,
        at('19:41'),
        'سمحو ليا بزاف على هادشي. واحد من الفريق غادي يتواصل معكم باش نحلو المشكل.',
        why: ['complaint_detected', 'no_promise', 'routed_to_human'],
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
        ),
        m.text(
          MessageSender.ai,
          at('18:37'),
          'فهمتكم. واحد من الفريق غادي يتواصل معكم باش نشوفو البديل.',
          why: ['exchange_detected', 'no_promise'],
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
          m.text(MessageSender.ai, ago(minutes), answer, why: ['check_passed']),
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

  TextMessage text(MessageSender sender, DateTime at, String text, {List<String> why = const []}) => TextMessage(
    id: _ids.next(),
    sender: sender,
    at: at,
    text: text,
    why: why,
    status: sender == MessageSender.customer ? null : DeliveryStatus.read,
  );

  VoiceMessage voice(DateTime at, int seconds, String transcript) => VoiceMessage(
    id: _ids.next(),
    at: at,
    duration: Duration(seconds: seconds),
    transcript: transcript,
  );

  ImageMessage image(DateTime at, String productId, String variantLabel, String caption, {List<String> why = const []}) =>
      ImageMessage(id: _ids.next(), at: at, productId: productId, variantLabel: variantLabel, caption: caption, why: why);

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
  ('c14', 'k15', 182, 'ad2', 'Bch7al l bague fine duo ?', 'Bague Fine Duo ب 79 درهم، جوج خواتم. كاينة ف الذهبي والفضي.', 1042),
  ('c10', 'k11', 227, null, 'Bghit nrj3 l boucles, ma 3jbonich.', 'مفهوم. واحد من الفريق غادي يتواصل معكم.', 1028),
  ('c15', 'k16', 262, 'ad3', 'Wach wsel l colis dyali ?', 'الطلب #1041 تأكد. غادي يوصلكم ف 72 ساعة.', 1041),
  ('c16', 'k17', 337, null, 'Merci, j’ai bien reçu la confirmation.', 'بكل سرور ! الموزع غادي يتصل بيكم قبل ما يدوز.', 1040),
  ('c17', 'k18', 450, 'ad2', 'Imta ghadi ywsel ?', 'غادي يوصلكم غدا فأكادير، الموزع غادي يتصل بيكم قبل.', 1039),
  ('c18', 'k19', 552, null, 'Salam, l bracelet ba9i ma wsel ?', 'راه مع الموزع Colis Atlas، غادي يوصلكم ف 24 ساعة.', 1038),
  ('c19', 'k20', 1500, 'ad1', 'Chokran, l parure zwina bzzaf !', 'بصحتكم يا بتيسام ! إلى بغيتو شي حاجة أخرى أنا هنا.', 1037),
  (
    'c20',
    'k21',
    1700,
    null,
    'Le livreur passe à quelle heure ?',
    'الموزع Colis Atlas غادي يتصل بيكم قبل ما يدوز، غالبا ف العشية.',
    1036,
  ),
  ('c21', 'k22', 1800, null, 'Salam', 'سلام لبنى ! الموزع حاول يتصل بيكم، واش نقدرو نعاودو غدا؟', 1035),
  ('c22', 'k23', 2950, 'ad3', 'Wach kayn 50 cm ?', 'إيه، Collier Étoile 50 سم كاين ف الذهبي، 159 درهم.', 1034),
  ('c23', 'k24', 4200, 'ad2', 'Bonjour, ma commande arrive quand ?', 'الكولي ديالكم ف الطريق مع Colis Atlas.', 1031),
  ('c24', 'k25', 3050, 'ad2', '…', 'سلام نجاة، الموزع ما لقاكمش. إمتى نقدرو نعاودو؟', 1033),
];
