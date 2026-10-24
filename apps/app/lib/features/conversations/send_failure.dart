import '../../l10n/app_localizations.dart';

/// What the seller reads next to « Échec » when WhatsApp refused a message: the cause in plain words, from the error the server
/// stored (`Graph API answered 400: (#131030) …`). Meta's own wording is kept only for what is not known.
String sendFailureReason(AppLocalizations l, String? error) {
  if (error == null || error.trim().isEmpty) return l.sendFailOther;
  final code = RegExp(r'\(#(\d+)\)').firstMatch(error)?.group(1);
  final text = error.toLowerCase();
  if (code == '131030') return l.sendFailNotAllowed;
  if (code == '190' || text.contains('access token') || text.contains('session has expired')) return l.sendFailToken;
  if (code == '132001' || code == '132000' || text.contains('template')) return l.sendFailTemplate;
  if (code == '131047' || code == '131026' && text.contains('re-engagement')) return l.sendFailWindow;
  if (text.contains('no whatsapp number')) return l.sendFailNoNumber;
  return l.sendFailOther;
}
