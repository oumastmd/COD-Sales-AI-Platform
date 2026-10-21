import '../models/conversation.dart';
import '../models/message.dart';
import '../repositories/conversation_repository.dart';
import 'mock_store.dart';

class MockConversationRepository implements ConversationRepository {
  MockConversationRepository(this._db);

  final MockStore _db;

  @override
  Stream<List<Conversation>> watchConversations() => _db.conversations.watch();

  @override
  Future<void> markRead(String conversationId) async => _db.updateConversation(conversationId, (c) => c.copyWith(unread: 0));

  @override
  Future<void> sendMessage(String conversationId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _db.appendMessage(
      conversationId,
      TextMessage(id: _db.messageIds.next(), sender: MessageSender.seller, at: _db.now, text: trimmed, status: DeliveryStatus.delivered),
    );
  }

  @override
  Future<void> takeOver(String conversationId) => _setMode(conversationId, ConversationMode.seller, SystemEvent.takenOver);

  @override
  Future<void> handBack(String conversationId) => _setMode(conversationId, ConversationMode.ai, SystemEvent.handedBack);

  Future<void> _setMode(String conversationId, ConversationMode mode, SystemEvent event) async {
    _db.updateConversation(conversationId, (c) => c.copyWith(mode: mode));
    _db.appendMessage(conversationId, SystemMessage(id: _db.messageIds.next(), at: _db.now, event: event));
  }
}
