import '../../core/formats.dart';
import '../../data/models/ad.dart';
import '../../data/models/conversation.dart';
import '../../data/models/customer.dart';
import '../../data/models/message.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/labels/event_labels.dart';
import '../../ui/style/status_style.dart';

/// Label, icon and colours of who answers a conversation (`modeMeta`).
({String label, CodIcons icon, Tone tone}) conversationModeStyle(
  CodColors c,
  AppLocalizations l,
  ConversationMode mode, {
  required bool paused,
}) => switch (mode) {
  ConversationMode.seller => (label: l.modeSeller, icon: CodIcons.hand, tone: (fg: c.brandPrimary, bg: c.brandPrimarySoft)),
  ConversationMode.waiting => (label: l.modeWaiting, icon: CodIcons.bell, tone: (fg: c.warning, bg: c.warningSoft)),
  ConversationMode.toHandle => (label: l.modeToHandle, icon: CodIcons.inbox, tone: (fg: c.danger, bg: c.dangerSoft)),
  ConversationMode.ai when paused => (label: l.modeAiPaused, icon: CodIcons.pause, tone: (fg: c.danger, bg: c.dangerSoft)),
  ConversationMode.ai => (label: l.modeAi, icon: CodIcons.ai, tone: (fg: c.ai, bg: c.aiSoft)),
};

/// The words of a message as the list and the search see them: text, transcription, nothing for photos and recaps.
String _text(AppLocalizations l, Message m, Map<String, Ad> ads) => switch (m) {
  TextMessage() => m.text,
  SystemMessage() => systemMessageText(l, m, ads),
  _ => '',
};

/// One line under the customer's name: the last message that is not a system line, prefixed by who wrote it (`preview`).
String conversationPreview(AppLocalizations l, Conversation c) {
  final spoken = c.messages.where((m) => m is! SystemMessage);
  final m = spoken.isEmpty ? c.messages.last : spoken.last;
  String prefixed(String text) => switch (m.sender) {
    MessageSender.ai => l.previewAi(text),
    MessageSender.seller => l.previewSeller(text),
    _ => text,
  };
  return switch (m) {
    VoiceMessage() => prefixed(l.previewVoice('${m.duration.inMinutes}:${pad2(m.duration.inSeconds % 60)}')),
    ImageMessage() => prefixed(l.previewPhoto),
    RecapMessage() => prefixed(l.previewRecap),
    TextMessage() => prefixed(m.text),
    SystemMessage() => systemMessageText(l, m, const {}),
  };
}

/// Text the search looks in: name, city, ad and the last message (`csearch`).
String conversationSearchText(AppLocalizations l, Conversation c, Customer customer, Map<String, Ad> ads) =>
    '${customer.name} ${customer.city} ${ads[c.adId]?.name ?? ''} ${_text(l, c.messages.last, ads)}'.toLowerCase();
