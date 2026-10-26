import 'package:flutter/widgets.dart';

import '../../core/value_controller.dart';
import '../../l10n/app_localizations.dart';

/// The banned phrase to highlight on « Qualité et règles » when coming from a blocked reply (`hlBanned`).
final highlightedBannedPhraseProvider = valueProvider<String?>(null);

/// Longest « Informations produits et garanties » sheet.
const qualityMaxLength = 1000;

final _sixMonths = RegExp(r'6\smois');

/// What the AI would answer « Wach kayt7ell l’or ? » from the sheet (`RU.preview`): the Darija reply once the sheet
/// promises 6 months, otherwise the start of the sheet, which is all the AI stands on.
String qualityPreview(AppLocalizations l, String quality) =>
    _sixMonths.hasMatch(quality) ? l.rulesPreviewReply : l.rulesPreviewFallback(quality.characters.take(90).toString());
