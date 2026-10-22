import '../../core/value_controller.dart';

/// Text typed in the search field of the conversation list.
final conversationSearchProvider = valueProvider('');

/// Conversation shown in the detail pane on desktop when the address names none (`convId` in the prototype: Khadija's, c1).
final selectedConversationIdProvider = valueProvider('c1');

/// Conversation where the AI « is writing » (guided demo, sandbox).
final typingConversationProvider = valueProvider<String?>(null);

/// What is opened or playing in the messages (transcriptions, « Pourquoi cette réponse ? », voice notes).
class MessageUiState {
  const MessageUiState({this.transcriptsOpen = const {}, this.reasonsOpen = const {}, this.playing});

  final Set<String> transcriptsOpen;
  final Set<String> reasonsOpen;

  /// Voice note playing, one at a time.
  final String? playing;

  MessageUiState toggleTranscript(String id) =>
      MessageUiState(transcriptsOpen: _flip(transcriptsOpen, id), reasonsOpen: reasonsOpen, playing: playing);

  MessageUiState toggleReasons(String id) =>
      MessageUiState(transcriptsOpen: transcriptsOpen, reasonsOpen: _flip(reasonsOpen, id), playing: playing);

  MessageUiState togglePlaying(String id) =>
      MessageUiState(transcriptsOpen: transcriptsOpen, reasonsOpen: reasonsOpen, playing: playing == id ? null : id);

  MessageUiState openTranscript(String id) =>
      MessageUiState(transcriptsOpen: {...transcriptsOpen, id}, reasonsOpen: reasonsOpen, playing: playing);

  static Set<String> _flip(Set<String> set, String id) => set.contains(id) ? ({...set}..remove(id)) : {...set, id};
}

final messageUiProvider = valueProvider(const MessageUiState());
