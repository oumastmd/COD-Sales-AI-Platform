import '../api/api_client.dart';
import '../models/conversation.dart';
import '../models/escalation.dart';
import '../models/message.dart';
import '../repositories/conversation_repository.dart';
import 'supabase_order_repository.dart';
import 'supabase_support.dart';

/// Messages read per conversation (the latest ones); older ones are paged later.
const messagesPerConversation = 50;

DeliveryStatus? _delivery(Object? sql) => sql == null ? null : parseEnum(DeliveryStatus.values, sql as String);

Message messageFromRow(Row row) {
  final id = 'm${row['seq']}';
  final at = asTime(row['created_at']);
  final sender = parseEnum(MessageSender.values, row['sender'] as String);
  final why = asStrings(row['why']);
  final body = row['body'] as String?;
  final payload = (row['payload'] as Map?)?.cast<String, dynamic>() ?? const {};
  switch (row['kind'] as String) {
    case 'text':
      return TextMessage(
        id: id,
        sender: sender,
        at: at,
        text: body ?? '',
        why: why,
        status: _delivery(row['status']),
        relayed: row['relayed'] as bool,
        original: row['original_body'] as String?,
        template: row['is_template'] as bool,
        sendError: payload['send_error'] as String?,
        tapped: (payload['reply'] as Map?)?['id'] as String?,
      );
    case 'voice':
      return VoiceMessage(
        id: id,
        at: at,
        duration: Duration(seconds: (row['duration_seconds'] as int?) ?? 0),
        transcript: (row['transcript'] as String?) ?? '',
      );
    case 'image' when row['product_id'] != null && sender == MessageSender.ai:
      return ImageMessage(
        id: id,
        at: at,
        productId: row['product_id'] as String,
        variantLabel: variantLabelOf(row['variant'] as Row?),
        caption: body ?? '',
        why: why,
        status: _delivery(row['status']) ?? DeliveryStatus.read,
        mediaPath: row['media_path'] as String?,
      );
    case 'recap':
      return RecapMessage(
        id: id,
        at: at,
        lines: [for (final l in (payload['lines'] as List).cast<Map>()) RecapLine(l['label'] as String, l['amount'] as String)],
        total: payload['total'] as String,
        address: payload['address'] as String,
        question: payload['question'] as String,
        why: why,
        status: _delivery(row['status']) ?? DeliveryStatus.read,
        choices: _choices(payload['choices']),
      );
    case 'choices':
      final choices = payload['choices'] as Map? ?? const {};
      return ChoicesMessage(
        id: id,
        at: at,
        sender: sender,
        text: body ?? '',
        choices: _choices(choices),
        list: choices['type'] == 'list',
        listButton: choices['button'] as String?,
        why: why,
        status: _delivery(row['status']) ?? DeliveryStatus.read,
      );
    case 'system':
      return SystemMessage(
        id: id,
        at: at,
        event: parseEnum(SystemEvent.values, row['system_event'] as String),
        adId: payload['ad_id'] as String?,
        reason: payload['reason'] == null ? null : parseEnum(EscalationReason.values, payload['reason'] as String),
        orderId: payload['order_number'] as int?,
        orderStatus: payload['order_status'] == null ? null : orderStatusOf(payload['order_status']),
        word: payload['word'] as String?,
        requestKind: payload['request_kind'] == null
            ? null
            : parseEnum(HumanRequestKind.values, payload['request_kind'] as String, special: {'return': HumanRequestKind.productReturn}),
      );
    default:
      // A photo from the customer, a video, a location or a message WhatsApp could not carry: shown as a line of text
      // until the media screens (M5c step 5) draw them.
      return TextMessage(id: id, sender: sender, at: at, text: body ?? '', why: why, status: _delivery(row['status']));
  }
}

Conversation conversationFromRow(Row row, List<Message> messages, int? orderNumber) => Conversation(
  id: row['id'] as String,
  customerId: row['customer_id'] as String,
  mode: parseEnum(ConversationMode.values, row['mode'] as String),
  unread: row['unread_count'] as int,
  adId: row['ad_id'] as String?,
  language: parseEnum(ConversationLanguage.values, row['language'] as String),
  orderId: orderNumber,
  cost: asDouble(row['cost_dh']),
  freeUntil: asTimeOrNull(row['free_until']),
  messages: messages,
  lastActivityAt: asTime(row['last_activity_at']),
);

class SupabaseConversationRepository implements ConversationRepository {
  SupabaseConversationRepository(this._scope, this._api);

  final ShopScope _scope;
  final ApiClient _api;

  /// The 100 most recent conversations, each with its latest messages.
  @override
  Stream<List<Conversation>> watchConversations() => watchQuery(_scope, ['conversations', 'messages', 'orders'], () async {
    final rows = await _scope.client
        .from('conversations')
        .select()
        .eq('is_sandbox', false)
        .order('last_activity_at', ascending: false)
        .order('id', ascending: true)
        .limit(100);
    if (rows.isEmpty) return const <Conversation>[];
    final ids = [for (final row in rows) row['id'] as String];

    final messageRows = await _scope.client
        .from('messages')
        .select('*, variant:variants(option1, option2)')
        .inFilter('conversation_id', ids)
        .order('created_at', ascending: false)
        .order('seq', ascending: false)
        .limit(messagesPerConversation * ids.length);
    final byConversation = <String, List<Message>>{};
    for (final row in messageRows) {
      final list = byConversation.putIfAbsent(row['conversation_id'] as String, () => []);
      if (list.length < messagesPerConversation) list.add(messageFromRow(row));
    }

    final orderIds = {for (final row in rows) if (row['active_order_id'] != null) row['active_order_id'] as String};
    final numbers = <String, int>{};
    if (orderIds.isNotEmpty) {
      final orderRows = await _scope.client.from('orders').select('id, number').inFilter('id', orderIds.toList());
      for (final row in orderRows) {
        numbers[row['id'] as String] = row['number'] as int;
      }
    }

    return [
      for (final row in rows)
        conversationFromRow(row, (byConversation[row['id']] ?? const <Message>[]).reversed.toList(), numbers[row['active_order_id']]),
    ];
  });

  @override
  Future<void> markRead(String conversationId) async {
    await _api.post('/conversations/$conversationId/read');
  }

  /// Stored at once as « pending » and sent by the server; the conversation shows it through the realtime stream.
  @override
  Future<void> sendMessage(String conversationId, String text) async {
    await _api.post('/conversations/$conversationId/messages', body: {'type': 'text', 'text': text});
  }

  @override
  Future<void> takeOver(String conversationId) async {
    await _api.post('/conversations/$conversationId/takeover');
  }

  @override
  Future<void> handBack(String conversationId) async {
    await _api.post('/conversations/$conversationId/handback');
  }
}

List<Choice> _choices(Object? choices) => [
  for (final item in ((choices as Map?)?['items'] as List? ?? const []).cast<Map>())
    Choice(id: item['id'] as String, title: item['title'] as String, description: item['description'] as String?),
];
