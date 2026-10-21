import '../models/conversation.dart';

/// WhatsApp conversations, most recent first.
abstract interface class ConversationRepository {
  Stream<List<Conversation>> watchConversations();
  Future<void> markRead(String conversationId);

  /// The seller writes to the customer directly.
  Future<void> sendMessage(String conversationId, String text);

  /// The seller answers this customer; the AI stops for this conversation.
  Future<void> takeOver(String conversationId);
  Future<void> handBack(String conversationId);
}
