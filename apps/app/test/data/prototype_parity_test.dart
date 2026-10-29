// Compares the mock data, value by value, with the initial state of the prototype exported by
// tools/prototype-viewer/export-data.mjs (test/fixtures/prototype_data.json).
//
// Only one difference is allowed: no-break spaces. The app puts U+00A0 before « : » and inside
// « » where the prototype has plain spaces, and groups thousands with U+00A0 instead of U+202F.
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:cod_sales_app/core/why.dart';
import 'package:cod_sales_app/core/clock.dart';
import 'package:cod_sales_app/core/deterministic.dart';
import 'package:cod_sales_app/core/formats.dart';
import 'package:cod_sales_app/data/mock/mock_store.dart';
import 'package:cod_sales_app/data/models/activity.dart';
import 'package:cod_sales_app/data/models/message.dart';
import 'package:cod_sales_app/data/models/order.dart';
import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:cod_sales_app/l10n/app_localizations_fr.dart';
import 'package:cod_sales_app/ui/labels/enum_labels.dart';
import 'package:cod_sales_app/ui/labels/event_labels.dart';
import 'package:cod_sales_app/ui/labels/time_labels.dart';
import 'package:flutter_test/flutter_test.dart';

/// The lines under an AI message are codes the app writes in the seller's language; in French they read as the prototype's.
List<String> shown(List<String> codes) => [for (final code in codes) norm(whyText(AppLocalizationsFr(), code))];

/// The prototype's lines, with its old name of the product information sheet.
List<Object?> protoWhy(Object? lines) => [for (final line in (lines as List?) ?? const []) norm((line as String).replaceAll('Qualité et garantie', 'Informations produits et garanties'))];

/// Is the text written in Arabic letters (names of products and amounts in Latin letters allowed)?
bool inArabicLetters(String s) => RegExp('[\u0600-\u06FF]').allMatches(s).length >= RegExp('[A-Za-zÀ-ÿ]').allMatches(s).length;

String norm(String? s) => (s ?? '').replaceAll(RegExp('[\u00A0\u202F]'), ' ');

const statusKeys = {
  'new': OrderStatus.newOrder,
  'validate': OrderStatus.toValidate,
  'confirmed': OrderStatus.confirmed,
  'preparing': OrderStatus.preparing,
  'shipped': OrderStatus.shipped,
  'delivered': OrderStatus.delivered,
  'paid': OrderStatus.paid,
  'unreachable': OrderStatus.unreachable,
  'postponed': OrderStatus.postponed,
  'cancelled': OrderStatus.cancelled,
  'returned': OrderStatus.returned,
  'duplicate': OrderStatus.duplicate,
};
// The prototype's category keys, and the ids the app gives its categories.
const categoryKeys = {
  'bague': 'ring',
  'collier': 'necklace',
  'bracelet': 'bracelet',
  'boucles': 'earrings',
  'parure': 'jewelrySet',
  'jonc': 'bangle',
};
// The prototype keeps a finish (`gold`) and a size apart; the app keeps their labels (`Doré · 54`).
const finishLabels = {'gold': 'Doré', 'silver': 'Argenté', 'rose': 'Or rose'};
String variantLabelOf(Object? metal, Object? size) => [finishLabels[metal], ?size].join(' · ');
const modeKeys = {'ai': 'ai', 'human': 'seller', 'waiting': 'waiting', 'todo': 'toHandle'};
const senderKeys = {'client': MessageSender.customer, 'ai': MessageSender.ai, 'me': MessageSender.seller, 'sys': MessageSender.system};
const actorKeys = {'ai': OrderActor.ai, 'me': OrderActor.seller, 'courier': OrderActor.courier, 'client': OrderActor.customer};
const avatarStatuses = ['confirmed', 'shipped', 'paid', 'postponed', 'duplicate', 'preparing', 'unreachable'];
const systemIcons = {
  SystemEvent.adArrival: 'ad',
  SystemEvent.escalated: 'bell',
  SystemEvent.awaitingPhone: 'bag',
  SystemEvent.incompleteDetails: 'bag',
  SystemEvent.takenOver: 'hand',
  SystemEvent.handedBack: 'hand',
  SystemEvent.orderCreated: 'bag',
  SystemEvent.replyBlocked: 'shield',
  SystemEvent.routedToHuman: 'inbox',
};
const activityTones = {
  ActivityKind.orderAwaitingPhone: 'validate',
  ActivityKind.aiAsked: 'ai',
  ActivityKind.orderToValidate: 'validate',
  ActivityKind.replyBlocked: 'danger',
  ActivityKind.photoSent: 'ai',
  ActivityKind.sellerAnswered: 'me',
  ActivityKind.sellerValidated: 'me',
};

String deliveryKey(DeliveryStatus? s) => s?.name ?? 'null';
String duration(Duration d) => '${d.inMinutes}:${pad2(d.inSeconds % 60)}';

void main() {
  final fixture = jsonDecode(File('test/fixtures/prototype_data.json').readAsStringSync()) as Map<String, dynamic>;
  List<dynamic> list(String key) => fixture[key] as List<dynamic>;
  final l = lookupAppLocalizations(const Locale('fr'));
  final db = MockStore();
  final now = referenceNow;
  final customers = {for (final c in db.customers.value) c.id: c};
  final products = {for (final p in db.products.value) p.id: p};
  final couriers = {for (final c in db.couriers.value) c.id: c};
  final ads = {for (final a in db.ads.value) a.id: a};

  test('reference time is NOW = 21:42', () {
    expect(fixture['now'], now.hour * 60 + now.minute);
  });

  test('rnd and number formats', () {
    for (final [i, v] in fixture['rnd'] as List) {
      expect(rnd(i as num), closeTo(v as num, 1e-9), reason: 'rnd($i)');
    }
    final formats = fixture['formats'] as Map<String, dynamic>;
    for (final [n, s] in formats['fmtNum'] as List) {
      expect(norm(fmtNum(n as num)), norm(s as String));
    }
    for (final [n, s] in formats['dh'] as List) {
      expect(norm(dh(n as num)), norm(s as String));
    }
    for (final [n, s] in formats['dh2'] as List) {
      expect(dh2(n as num), s);
    }
    final midnight = DateTime.utc(now.year, now.month, now.day);
    for (final [m, s] in formats['hhmm'] as List) {
      expect(hhmm(midnight.add(Duration(minutes: m as int))), s);
    }
  });

  test('products and variants', () {
    final mine = db.products.value;
    expect(mine.length, list('products').length);
    for (final (i, p as Map<String, dynamic>) in list('products').indexed) {
      final q = mine[i];
      expect(
        [q.id, q.name, q.categoryId, q.price, q.bestSeller, q.description, q.altNames, q.points, duration(q.video!)],
        [p['id'], p['name'], categoryKeys[p['cat']], p['price'], p['best'] ?? false, p['desc'], p['alt'], p['pts'], p['video']],
      );
      expect({for (final v in q.variants) v.options.first}.toList(), [for (final m in p['metals'] as List) finishLabels[m]]);
      expect(
        [for (final v in q.variants) '${v.id}|${v.label}|${v.stock}|${v.hasPhoto}'],
        [for (final v in p['variants'] as List) '${v['id']}|${variantLabelOf(v['metal'], v['size'])}|${v['stock']}|${v['photo']}'],
      );
    }
  });

  test('cities, couriers, customers and ads', () {
    expect(
      [for (final c in db.cities.value) '${c.name}|${c.altNames}|${c.fee}|${c.deliveryHours} h|${c.served}'],
      [for (final c in list('cities')) '${c['name']}|${c['alts']}|${c['fee']}|${c['delay']}|${c['on']}'],
    );
    expect(
      [for (final c in db.couriers.value) '${c.id}|${c.name}|${c.contact}|${c.phone}|${c.cities}|${c.active}'],
      [for (final c in list('couriers')) '${c['id']}|${c['name']}|${c['contact']}|${c['phone']}|${c['cities']}|${c['on']}'],
    );
    expect(
      [
        for (final c in db.customers.value)
          '${c.id}|${c.name}|${c.firstName}|${c.shortName}|${c.initials}|${c.city}|${c.phone}|var(--st-${avatarStatuses[c.avatarHue]})',
      ],
      [
        for (final c in list('customers'))
          '${c['id']}|${c['name']}|${c['first']}|${c['short']}|${c['init']}|${c['city']}|${c['phone']}|${c['fg']}',
      ],
    );
    final protoAds = fixture['ads'] as Map<String, dynamic>;
    expect(
      [
        for (final a in db.ads.value)
          '${a.id}|${a.name}|${a.networkLabel(l)}|${a.formatLabel(l)}|${dayMonth(a.date)}|${a.productId}|${a.variantLabel.split(' · ').first}',
      ],
      [
        for (final MapEntry(:key, :value) in protoAds.entries)
          '$key|${value['name']}|${value['net']}|${value['fmt']}|${value['date']}|${value['pid']}|${finishLabels[value['metal']]}',
      ],
    );
  });

  test('orders, with their age and history', () {
    final mine = db.orders.value;
    expect(mine.length, list('orders').length);
    for (final (i, o as Map<String, dynamic>) in list('orders').indexed) {
      final q = mine[i];
      final label = '#${q.id}';
      expect(
        [
          q.id,
          q.customerId,
          q.status,
          norm(timeAgo(l, q.createdAt, now)),
          now.difference(q.createdAt).inMinutes,
          q.adId,
          q.courierId,
          q.note,
        ],
        [o['id'], o['cid'], statusKeys[o['status']], norm(o['age'] as String), o['ageMin'], o['ad'], o['courier'], o['note']],
        reason: label,
      );
      expect([q.fee, q.total, q.aiCost], [o['fee'], o['total'], o['cost']], reason: label);
      expect(
        [for (final it in q.items) '${it.productId}|${it.variantLabel}|${it.quantity}'],
        [for (final it in o['items'] as List) '${it['pid']}|${variantLabelOf(it['metal'], it['size'])}|${it['qty']}'],
        reason: label,
      );
      expect(
        [for (final e in q.events) '${e.actor}|${norm(orderEventText(l, e, couriers))}|${eventTime(e.at)}'],
        [for (final e in o['events'] as List) '${actorKeys[e['who']]}|${norm(e['text'] as String)}|${e['t']}'],
        reason: label,
      );
    }
  });

  test('conversations and their messages', () {
    final mine = {for (final c in db.conversations.value) c.id: c};
    final proto = list('conversations').cast<Map<String, dynamic>>();
    expect(mine.length, proto.length);
    // The list is sorted like the prototype's conversation list (`ago`, most recent first).
    final byAgo = proto.indexed.toList()
      ..sort((a, b) {
        final d = (a.$2['ago'] as int).compareTo(b.$2['ago'] as int);
        return d != 0 ? d : a.$1.compareTo(b.$1);
      });
    expect(db.conversations.value.map((c) => c.id), byAgo.map((e) => e.$2['id']));

    for (final c in proto) {
      final q = mine[c['id']]!;
      final label = q.id;
      expect(
        [q.customerId, q.mode.name, q.unread, q.adId, norm(clockOrDay(l, q.lastActivityAt, now)), q.language.label(l), q.orderId, q.cost],
        [c['cid'], modeKeys[c['mode']], c['unread'], c['ad'], norm(c['t'] as String), c['lang'], c['order'], c['cost']],
        reason: label,
      );
      expect(q.freeUntil == null ? null : dayMonth(q.freeUntil!), c['free'], reason: label);
      final msgs = (c['msgs'] as List).cast<Map<String, dynamic>>();
      expect(q.messages.length, msgs.length, reason: label);
      for (final (i, m) in msgs.indexed) {
        final x = q.messages[i];
        final where = '$label ${m['id']}';
        expect([x.id, x.sender, norm(clockOrDay(l, x.at, now))], [m['id'], senderKeys[m['from']], norm(m['t'] as String)], reason: where);
        switch (x) {
          case TextMessage():
            expect(m['type'], 'text', reason: where);
            // Since the darija-only agent, what the AI and the seller write to a customer is darija in Arabic letters: the prototype's
            // French and Latin-letter sentences are no longer the reference. What customers write is unchanged.
            if (x.sender == MessageSender.customer) expect(x.text, m['text'], reason: where);
            if (x.sender != MessageSender.customer) expect(inArabicLetters(x.text), isTrue, reason: '$where ${x.text}');
            expect([shown(x.why), deliveryKey(x.status)], [protoWhy(m['why']), '${m['status']}'], reason: where);
          case VoiceMessage():
            expect(
              [m['type'], duration(x.duration), x.transcript],
              ['voice', m['dur'], m['transcript']],
              reason: where,
            );
          case ImageMessage():
            expect(
              [m['type'], x.productId, x.variantLabel.split(' · ').first, x.caption, shown(x.why), x.status.name],
              ['image', m['pid'], finishLabels[m['metal']], m['cap'], protoWhy(m['why']), m['status']],
              reason: where,
            );
          case ChoicesMessage():
            fail('$where: the prototype has no clickable menus');
          case RecapMessage():
            final r = m['r'] as Map<String, dynamic>;
            // The labels the server writes (delivery, offer, gift) and the closing question are darija now; the amounts, the total and
            // the address are the prototype's.
            expect(
              [
                m['type'],
                [
                  for (final line in x.lines) line.amount,
                ],
                x.total,
                x.address,
                shown(x.why),
                x.status.name,
              ],
              [
                'recap',
                [for (final line in r['lines'] as List) (line as List)[1]],
                r['total'],
                r['addr'],
                protoWhy(m['why']),
                m['status'],
              ],
              reason: where,
            );
            expect(inArabicLetters(x.question), isTrue, reason: where);
          case SystemMessage():
            expect(
              [m['type'], norm(systemMessageText(l, x, ads)), systemIcons[x.event]],
              ['sys', norm(m['text'] as String), m['ic']],
              reason: where,
            );
        }
      }
    }
  });

  test('questions of the AI and requests for a human', () {
    final mine = db.escalations.value;
    final proto = list('escalations').cast<Map<String, dynamic>>();
    expect(mine.map((e) => e.id), proto.map((e) => e['id']));
    for (final (i, e) in proto.indexed) {
      final q = mine[i];
      final d = q.blockedDraft;
      expect(
        [
          q.conversationId,
          q.reason.name,
          timeAgo(l, q.at, now),
          q.city,
          q.question,
          q.questionFr,
          q.summary,
          q.scope.name,
        ].map((v) => v is String ? norm(v) : v),
        [
          e['convId'],
          e['reason'],
          norm(e['t'] as String),
          e['city'],
          e['q'],
          e['qFr'],
          e['summary'],
          e['scope'],
        ].map((v) => v is String ? norm(v) : v),
        reason: q.id,
      );
      // The blocked reply and the AI's wording of each suggestion are darija in Arabic letters now.
      expect(d == null, e['draft'] == null, reason: q.id);
      expect(d?.word, e['word'], reason: q.id);
      if (d != null) expect(inArabicLetters('${d.before}${d.after}'), isTrue, reason: q.id);
      expect([for (final s in q.suggestions) s.text], [for (final s in e['sugg'] as List) s['fr']], reason: q.id);
      for (final s in q.suggestions) {
        expect(inArabicLetters(s.adapted), isTrue, reason: '${q.id} ${s.adapted}');
      }
    }
    expect(
      [
        for (final h in db.humanRequests.value)
          '${h.id}|${h.conversationId}|${h.kind.label(l)}|${h.orderId}|${norm(timeAgo(l, h.since, now))}|${h.summary}|${h.done}',
      ],
      [
        for (final h in list('human'))
          '${h['id']}|${h['convId']}|${{'complaint': 'Réclamation', 'exchange': 'Échange', 'return': 'Retour'}[h['kind']]}|${h['orderId']}|${norm(h['since'] as String)}|${h['summary']}|${h['done']}',
      ],
    );
  });

  test('learned answers, quality sheet, banned phrases, return policy', () {
    expect(
      [for (final a in db.learned.value) '${a.id}|${a.question}|${a.answer}|${learnedSource(l, a)}|${dayOrDate(l, a.date, now)}|${a.uses}'],
      [for (final a in list('learned')) '${a['id']}|${a['q']}|${a['a']}|${a['from']}|${a['date']}|${a['uses']}'],
    );
    final rules = db.rules.value;
    expect([rules.quality, rules.banned, rules.returnPolicy], [fixture['quality'], fixture['banned'], fixture['policy']]);
  });

  test('30 days of costs', () {
    final days = db.costs.value.days;
    final proto = list('costs').cast<Map<String, dynamic>>();
    expect(days.length, proto.length);
    for (final (i, d) in proto.indexed) {
      final q = days[i];
      expect(
        [
          dayMonth(q.date),
          q.aiCost,
          q.whatsappCost,
          q.hostingCost,
          q.total,
          q.conversations,
          q.orders,
          q.freePercent,
          q.firstResponseSeconds,
          q.autoPercent,
        ],
        [d['day'], d['ai'], d['wa'], d['host'], d['total'], d['conv'], d['orders'], d['free'], d['resp'], d['auto']],
        reason: d['day'] as String,
      );
    }
  });

  test('packs, offers, settings and activity', () {
    expect(
      [for (final p in db.packs.value) '${p.name}|${p.composition}|${p.price}|${p.separatePrice}|${packSold(l, p)}'],
      [for (final p in list('packs')) '${p['name']}|${p['comp']}|${p['price']}|${p['was']}|${p['sold']}'],
    );
    expect(
      [for (final o in db.offers.value) '${o.id}|${o.name}|${offerDates(l, o)}|${o.active}|${o.isScheduled(now)}|${o.isPast(now)}'],
      [for (final o in list('offers')) '${o['id']}|${o['name']}|${o['dates']}|${o['on']}|${o['future'] ?? false}|${o['past'] ?? false}'],
    );
    expect(db.offers.value.map((o) => o.kind.name), ['freeShipping', 'secondHalfPrice', 'specialPrice']);

    final s = db.settings.value;
    final p = fixture['settings'] as Map<String, dynamic>;
    expect(
      [s.shopName, s.tone.name, s.emojis, s.quietHoursOn, '${pad2(s.quietStartHour)}:00', '${pad2(s.quietEndHour)}:00', s.fallbackMinutes],
      [p['shop'], p['tone'], p['emojis'], p['quietOn'], p['qs'], p['qe'], p['fallback']],
    );
    expect(
      [s.parcelOpeningAllowed, s.notifyQuestions, s.notifyOrders, s.notifyBudget, s.notifyEveningRecap, s.paused],
      [p['open'], p['nEsc'], p['nOrd'], p['nBudget'], p['nRecap'], false],
    );

    String target(NavTarget t) => switch (t) {
      ConversationTarget(:final conversationId) => 'conv:$conversationId',
      EscalationTarget(:final escalationId) => 'esc:$escalationId',
      OrderTarget(:final orderId) => 'order:$orderId',
    };
    expect(
      [
        for (final a in db.activity.value)
          '${norm(activityText(l, a, customers, products))}|${hhmm(a.at)}|${target(a.target)}|${activityTones[a.kind]}',
      ],
      // The prototype agrees « argentée » with the jewel; the app names the variant (« Argenté · 52 ») for any product.
      [
        for (final a in list('activity'))
          '${norm((a['text'] as String).replaceFirst('Photo Bague Soleil argentée', 'Photo Bague Soleil · Argenté · 52'))}|${a['t']}|${a['go']['go']}:${a['go']['convId'] ?? a['go']['escId'] ?? a['go']['orderId']}|${a['k']}',
      ],
    );
  });
}
