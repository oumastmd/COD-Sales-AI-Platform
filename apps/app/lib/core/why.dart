import '../l10n/app_localizations.dart';
import 'formats.dart';

/// « Pourquoi cette réponse ? »: a line explaining an AI message is stored as a **code** the app writes in the seller's language:
/// `code` or `code|argument|argument` (`stock_checked|Bague Soleil|Doré · 54|5|1`). The API writes these codes (and so does the
/// demo data); a line that is not a code (a message stored before the codes, a free text) is shown as it is.
final _code = RegExp(r'^([a-z][a-z0-9_]*)(?:\|(.*))?$', dotAll: true);

/// What the lines of a message look like in the seller's language.
List<String> whyTexts(AppLocalizations l, List<String> lines) => [for (final line in lines) whyText(l, line)];

/// The codes that show a warning sign instead of a check mark (the check refused something, or nothing was found).
const _alerts = {'reply_blocked', 'draft_blocked', 'no_fee_invented', 'no_promise', 'no_known_answer', 'no_learned_answer'};
final _legacyAlert = RegExp('bloqu|introuvable|Aucun', caseSensitive: false);

bool whyIsAlert(String line) {
  final match = _code.firstMatch(line);
  return match == null ? _legacyAlert.hasMatch(line) : _alerts.contains(match[1]);
}

String whyText(AppLocalizations l, String line) {
  final match = _code.firstMatch(line);
  if (match == null) return line;
  final args = match[2]?.split('|') ?? const <String>[];
  String a(int i) => i < args.length ? args[i] : '';
  num number(int i) => num.tryParse(a(i)) ?? 0;
  int whole(int i) => number(i).round();
  String item(String product, String variant) => variant.isEmpty ? product : '$product · $variant';
  String fields(String csv) => [
    for (final f in csv.split(',').where((f) => f.isNotEmpty))
      switch (f) {
        'items' => l.whyFieldItems,
        'name' => l.whyFieldName,
        'phone' => l.whyFieldPhone,
        'city' => l.whyFieldCity,
        'address' => l.whyFieldAddress,
        _ => f,
      },
  ].join(', ');

  return switch (match[1]!) {
    'stock_checked' => l.whyStockChecked(item(a(0), a(1)), a(3) == '1' ? l.whyStockIn(whole(2)) : l.whyStockOut),
    'delivery_fee' => l.whyDeliveryFee(a(0), dh(number(1)), deliveryLabel(whole(2))),
    'delivery_unknown' => l.whyDeliveryUnknown,
    'total_computed' => l.whyTotal(dh(number(0))),
    'offer_applied' => l.whyOffer(a(0)),
    'video_sent' => l.whyVideoSent,
    'photo_sent' => l.whyPhotoSent,
    'order_updated' => l.whyOrderUpdated(whole(0), a(1).isEmpty ? l.whyOrderComplete : l.whyOrderMissing(fields(a(1)))),
    'phone_refused' => l.whyPhoneRefused,
    'recap_server' => l.whyRecapServer,
    'menu_server' => l.whyMenuServer,
    'order_submitted' => l.whyOrderSubmitted(whole(0)),
    'question_asked' => l.whyQuestionAsked,
    'handed_to_seller' => l.whyHandedToSeller,
    'learned_used' => l.whyLearnedUsed(a(0)),
    'ad_origin' => l.whyAdOrigin(a(0)),
    'reply_corrected' => l.whyReplyCorrected,
    'amounts_verified' => l.whyAmountsVerified,
    'reply_blocked' => l.whyReplyBlocked(a(0)),
    'seller_relayed' => l.whySellerRelayed,
    'no_fee_invented' => l.whyNoFeeInvented,
    'no_promise' => l.whyNoPromise,
    'no_known_answer' => l.whyNoKnownAnswer(a(0)),
    'catalog_amount' => l.whyCatalogAmount(dh(number(0))),
    'catalog_amount_options' => l.whyCatalogAmountOptions(dh(number(0)), a(1)),
    'catalog_stock' => l.whyCatalogStock(a(0), whole(1)),
    'catalog_count' => l.whyCatalogCount(a(0), whole(1)),
    'catalog_item' => l.whyCatalogItem(a(0)),
    'check_passed' => l.whyCheckPassed,
    'check_passed_banned' => l.whyCheckPassedBanned,
    'routed_to_human' => l.whyRoutedToHuman,
    'amounts_ok' => l.whyAmountsOk,
    'offer_active' => l.whyOfferActive(a(0)),
    'offer_named' => l.whyOfferNamed(a(0)),
    'no_negotiation' => l.whyNoNegotiation,
    'ad_recognized' => l.whyAdRecognized(a(0)),
    'question_sent' => l.whyQuestionSent,
    'complaint_detected' => l.whyComplaintDetected,
    'exchange_detected' => l.whyExchangeDetected,
    'draft_blocked' => l.whyDraftBlocked,
    'source_sheet' => l.whySourceSheet,
    'city_missing' => l.whyCityMissing(a(0)),
    'phone_valid' => l.whyPhoneValid,
    'variant_photo' => l.whyVariantPhoto(a(0)),
    'city_known' => l.whyCityKnown(a(0), dh(number(1))),
    'city_row' => l.whyCityRow(a(0), dh(number(1)), deliveryLabel(whole(2))),
    'city_row_fee' => l.whyCityRowFee(a(0), dh(number(1))),
    'voice_confident' => l.whyVoiceConfident,
    'voice_language' => l.whyVoiceLanguage(switch (a(0)) {
      'darija_arabic' => l.languageDarijaArabic.toLowerCase(),
      'darija_latin' => l.languageDarijaLatin.toLowerCase(),
      'french' => l.languageFrench.toLowerCase(),
      final other => other,
    }),
    'no_learned_answer' => l.whyNoLearnedAnswer,
    'amounts_checked' => l.whyAmountsChecked,
    'seller_reply_shown' => l.whySellerReplyShown(a(0)),
    'adapted_to_language' => l.whyAdaptedToLanguage,
    'remembered_for_all' => l.whyRememberedForAll,
    'particular_not_remembered' => l.whyParticularNotRemembered,
    'template_approved' => l.whyTemplateApproved,
    'sent_after_validation' => l.whySentAfterValidation,
    'notice_confirmed' => l.whyNoticeConfirmed,
    'notice_shipped' => l.whyNoticeShipped,
    'notice_language' => l.whyNoticeLanguage,
    'template_named' => l.whyTemplateNamed(a(0)),
    'sent_after_action' => l.whySentAfterAction,
    _ => line,
  };
}
