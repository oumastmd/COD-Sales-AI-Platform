import 'package:flutter/widgets.dart';

import '../../core/formats.dart';
import '../../data/models/city.dart';
import '../../data/models/escalation.dart';
import '../../data/models/knowledge.dart';
import '../../data/models/product.dart';
import '../../l10n/app_localizations.dart';

/// The line under a reply of the AI in the sandbox: what happened to the question (`sys`).
enum SandboxNote { newChat, blocked, routedToHuman, unknownCity, unknownQuestion }

/// One step of what the AI did, as the journal shows it: the tool, what it returned, and whether the check let it through.
class SandboxLogLine {
  const SandboxLogLine(this.tool, this.result, {this.ok = true});

  final String tool;
  final String result;
  final bool ok;
}

/// The AI's answer to a message written in the sandbox: what it says, what it did to get there, and the question it
/// raised for the seller, if any.
/// Clickable choices the server's AI sent (buttons or a list), that the seller taps to play the customer.
class SandboxChoices {
  const SandboxChoices({required this.items, this.listButton});

  final List<({String id, String title, String? description})> items;
  final String? listButton;
}

class SandboxTurn {
  SandboxTurn({required String reply, required this.log, this.note, this.escalation}) : replies = [reply], raisedQuestionId = null, blocked = false, choices = const {};

  /// What the server's AI answered in live mode: one line per message it wrote (text, photo, order summary).
  const SandboxTurn.live({required this.replies, required this.log, this.note, this.raisedQuestionId, this.blocked = false, this.choices = const {}}) : escalation = null;

  /// The clickable choices under a reply, by the index of that reply (live mode).
  final Map<int, SandboxChoices> choices;

  /// Each message the AI wrote in this turn.
  final List<String> replies;

  String get reply => replies.join('\n');

  /// The question the server raised for the seller (live mode): it reaches « Questions de l’IA » by itself.
  final String? raisedQuestionId;

  /// The question was raised because the check blocked the reply (live mode).
  final bool blocked;

  /// In the order the steps happened.
  final List<SandboxLogLine> log;
  final SandboxNote? note;
  final Escalation? escalation;
}

final _notLetters = RegExp(r'[^a-zà-ÿ]+');

/// What the AI answers a customer who writes [text] (`sbSend`): it looks the answer up in the shop's data (cities, catalog,
/// what it learned), checks it before sending, and asks the seller when it cannot answer. The replies are the AI's own
/// words in Darija, as in the prototype; the journal and the notes are the app's.
///
/// Like the prototype, the first rule is fixed: a message about solid gold is always blocked, whatever the banned phrases
/// are now.
SandboxTurn answerInSandbox(
  AppLocalizations l,
  String text, {
  required List<City> cities,
  required List<Product> products,
  required List<LearnedAnswer> learned,
  required DateTime now,
  required String escalationId,
}) {
  final low = text.toLowerCase();
  bool has(String word) => low.contains(word);

  if (has('massif') || has('dhab') || has('or véritable') || has('vrai or')) {
    return SandboxTurn(
      reply: 'لحظة من فضلكم، غادي نتأكد ونرجع ليكم فأقرب وقت.',
      log: [
        SandboxLogLine('get_quality_sheet()', l.sandboxLogQualityRead),
        SandboxLogLine('draft_reply()', l.sandboxLogDraft),
        SandboxLogLine('check_reply()', l.sandboxLogBlockedPhrase, ok: false),
        SandboxLogLine('escalate(reason="blocked")', l.sandboxLogQuestionCreated),
      ],
      note: SandboxNote.blocked,
      escalation: Escalation(
        id: escalationId,
        conversationId: Escalation.sandboxConversationId,
        reason: EscalationReason.blocked,
        at: now,
        question: text,
        questionFr: 'Le produit est en or véritable ?',
        summary: 'Question posée dans le bac à sable. La réponse préparée contenait une phrase interdite.',
        questionAr: 'هل المنتج من الذهب الحقيقي؟',
        summaryAr: 'سؤال طُرح في فضاء الاختبار. الجواب المُعدّ كان يحتوي على عبارة ممنوعة.',
        blockedDraft: const BlockedDraft('إيه، هادا ', 'or massif', '، ما كيتبدلش اللون.'),
        suggestions: const [
          Suggestion(
            text: 'Non, c’est de l’acier inoxydable plaqué or. La couleur est garantie 6 mois.',
            adapted: 'لا، هادا فولاذ مقاوم للصدأ مطلي بالذهب، ماشي ذهب. اللون مضمون 6 شهور.',
          ),
        ],
        scope: AnswerScope.general,
      ),
    );
  }

  if (has('beddel') || has('échang') || has('rj3') || has('retour') || has('rembours')) {
    return SandboxTurn(
      reply: 'فهمتكم. واحد من الفريق غادي يتواصل معكم.',
      log: [
        SandboxLogLine('detect_intent()', l.sandboxLogIntentExchange),
        SandboxLogLine('route_to_human(reason="exchange")', l.sandboxLogAddedToHuman),
        SandboxLogLine('check_reply()', l.sandboxLogNoPromise),
      ],
      note: SandboxNote.routedToHuman,
    );
  }

  if (has('tiznit') || has('guelmim') || has('essaouira')) {
    final name = has('tiznit') ? 'Tiznit' : (has('guelmim') ? 'Guelmim' : 'Essaouira');
    final known = cities.where((c) => c.name == name).firstOrNull;
    if (known != null) return _cityFee(l, known);
    return SandboxTurn(
      reply: 'لحظة من فضلكم، غادي نتأكد من التوصيل ل $name ونرجع ليكم فأقرب وقت.',
      log: [
        SandboxLogLine('get_city_fee("${name.toLowerCase()}")', l.sandboxLogCityMissing, ok: false),
        SandboxLogLine('escalate(reason="city")', l.sandboxLogNoFeeInvented),
      ],
      note: SandboxNote.unknownCity,
    );
  }

  final city = cities.where((c) => [...c.altNames, c.name.toLowerCase()].any((a) => a.isNotEmpty && has(a.toLowerCase()))).firstOrNull;
  if (city != null) return _cityFee(l, city, offerToOrder: true);

  if (has('ch7al') || has('bch7al') || has('prix') || has('combien') || has('soleil') || has('bague')) {
    final ring = products.where((p) => p.id == 'p1').firstOrNull;
    if (ring != null) {
      return SandboxTurn(
        reply: 'Bague Soleil ب ${ring.price} DH، كاينة ف الذهبي، الفضي والذهب الوردي. بغيتو نصيفطو ليكم تصويرة؟',
        log: [
          SandboxLogLine('get_product("bague soleil")', l.sandboxLogProduct(dh(ring.price), ring.totalStock)),
          SandboxLogLine('check_reply()', l.sandboxLogPricePassed),
        ],
      );
    }
  }

  final query = text.characters.take(24).toString();
  final hit = learned.where((a) => a.question.toLowerCase().split(_notLetters).where((w) => w.length > 4).any(has)).firstOrNull;
  if (hit != null) {
    return SandboxTurn(
      reply: hit.answer,
      log: [
        SandboxLogLine('search_knowledge("$query")', l.sandboxLogFound(hit.question)),
        SandboxLogLine('check_reply()', l.sandboxLogPassed),
      ],
    );
  }
  return SandboxTurn(
    reply: 'لحظة من فضلكم، غادي نتأكد ونرجع ليكم فأقرب وقت.',
    log: [
      SandboxLogLine('search_knowledge("$query")', l.sandboxLogNothing, ok: false),
      SandboxLogLine('escalate(reason="unknown")', l.sandboxLogQuestionCreated),
    ],
    note: SandboxNote.unknownQuestion,
  );
}

/// The fee and the delay of a city that is in the table: the AI quotes only what the table says.
SandboxTurn _cityFee(AppLocalizations l, City city, {bool offerToOrder = false}) {
  return SandboxTurn(
    // The AI's words are written as the AI writes them, with plain spaces; the journal is the app's, with its typography.
    reply: 'التوصيل ل ${city.name} ب ${city.fee} DH، ف ${city.deliveryHours} ساعة.${offerToOrder ? ' بغيتو تكملو الطلب؟' : ''}',
    log: [
      SandboxLogLine('get_city_fee("${city.name.toLowerCase()}")', l.sandboxLogCityFee(dh(city.fee), deliveryLabel(city.deliveryHours))),
      SandboxLogLine('check_reply()', l.sandboxLogCityPassed),
    ],
  );
}
