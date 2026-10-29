import 'package:cod_sales_app/data/models/message.dart';
import 'package:cod_sales_app/data/supabase/supabase_conversation_repository.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _row(String kind, {String sender = 'ai', String? body, Map<String, dynamic> payload = const {}}) => {
  'id': 'm1',
  'kind': kind,
  'sender': sender,
  'body': body,
  'payload': payload,
  'why': const <String>[],
  'status': 'sent',
  'created_at': '2026-10-29T10:00:00Z',
  'relayed': false,
  'original_body': null,
  'is_template': false,
  'product_id': null,
  'system_event': null,
};

void main() {
  test('a menu the server sent becomes clickable choices, a list keeps its button', () {
    final m = messageFromRow(_row('choices', body: 'الفئات:', payload: {
      'choices': {'type': 'list', 'button': 'الفئات', 'items': [{'id': 'c:1', 'title': 'Bagues', 'description': '3 منتجات'}]},
    }));
    expect(m, isA<ChoicesMessage>());
    final choices = m as ChoicesMessage;
    expect([choices.text, choices.list, choices.listButton, choices.choices.single.id, choices.choices.single.description], ['الفئات:', true, 'الفئات', 'c:1', '3 منتجات']);
  });

  test('a tap of the customer is a text that knows what was tapped; a summary keeps its buttons', () {
    final tap = messageFromRow(_row('text', sender: 'customer', body: 'المنتجات', payload: {'reply': {'id': 'm:cats', 'title': 'المنتجات'}})) as TextMessage;
    expect([tap.text, tap.tapped], ['المنتجات', 'm:cats']);
    final recap = messageFromRow(_row('recap', payload: {
      'lines': [{'label': 'Bague', 'amount': '99 DH'}],
      'total': '118 DH',
      'address': 'Agadir',
      'question': 'هل نؤكد طلبك؟',
      'choices': {'type': 'buttons', 'items': [{'id': 'confirm:yes', 'title': 'تأكيد الطلب'}, {'id': 'confirm:edit', 'title': 'تعديل الطلب'}]},
    })) as RecapMessage;
    expect([for (final c in recap.choices) c.id], ['confirm:yes', 'confirm:edit']);
  });
}
