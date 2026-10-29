import 'dart:convert';

import '../../core/formats.dart';
import '../../data/api/sandbox_api.dart';
import '../../l10n/app_localizations.dart';
import 'sandbox_engine.dart';

String _compact(Object? value) {
  final text = value is String ? value : jsonEncode(value);
  return text.length <= 160 ? text : '${text.substring(0, 157)}…';
}

/// What the server's agent did in the sandbox, as the screen shows it: its messages, the journal of its tools, the pre-send
/// check and what the turn cost.
SandboxTurn turnFromReply(AppLocalizations l, SandboxReply reply) {
  final replies = <String>[
    if (reply.status == 'skipped') l.sandboxNoReply(reply.reason ?? '-'),
    for (final message in reply.messages) _textOf(message),
  ];
  final log = <SandboxLogLine>[
    for (final call in reply.tools)
      SandboxLogLine(
        '${call.name}(${call.input == null ? '' : _compact(call.input)})',
        _compact(call.output),
        ok: !(call.output is Map && (call.output as Map)['ok'] == false),
      ),
    ?_checkLine(l, reply),
    if (reply.model != null) SandboxLogLine('cost', l.sandboxLogCost(dh(reply.costDh), reply.model!, reply.tokens)),
  ];
  // A menu (or the order summary with its buttons) keeps its choices, so the seller can tap them as the customer would.
  final offset = reply.status == 'skipped' ? 1 : 0;
  final choices = <int, SandboxChoices>{
    for (final (i, message) in reply.messages.indexed) i + offset: ?_choicesOf(message),
  };
  return SandboxTurn.live(
    choices: choices,
    replies: replies,
    log: log,
    note: reply.handoffKind != null
        ? SandboxNote.routedToHuman
        : switch (reply.escalationReason) {
            'blocked' => SandboxNote.blocked,
            'city' => SandboxNote.unknownCity,
            'unknown' => SandboxNote.unknownQuestion,
            _ => null,
          },
    raisedQuestionId: reply.escalationId,
    blocked: reply.escalationReason == 'blocked',
  );
}

SandboxChoices? _choicesOf(SandboxMessageOut message) {
  final payload = message.payload;
  if (payload is! Map) return null;
  final choices = payload['choices'];
  if (choices is! Map) return null;
  final items = [
    for (final item in (choices['items'] as List? ?? const []).cast<Map>()) (id: item['id'] as String, title: item['title'] as String, description: item['description'] as String?),
  ];
  if (items.isEmpty) return null;
  return SandboxChoices(items: items, listButton: choices['type'] == 'list' ? choices['button'] as String? : null);
}

String _textOf(SandboxMessageOut message) {
  switch (message.kind) {
    case 'recap':
      final recap = message.payload as Map<String, dynamic>;
      final lines = [for (final line in (recap['lines'] as List).cast<Map<String, dynamic>>()) '${line['label']} : ${line['amount']}'];
      return [...lines, 'Total : ${recap['total']}', '${recap['address']}', '${recap['question']}'].join('\n');
    case 'image':
    case 'video':
      return '${message.kind == 'image' ? '📷' : '🎥'} ${message.body ?? ''}'.trim();
    default:
      return message.body ?? '';
  }
}

SandboxLogLine? _checkLine(AppLocalizations l, SandboxReply reply) => switch (reply.checkResult) {
  'passed' => SandboxLogLine('check_reply()', l.sandboxLogPassed),
  'retried' => SandboxLogLine('check_reply()', l.sandboxLogCheckRetried),
  'blocked' => SandboxLogLine('check_reply()', l.sandboxLogCheckBlocked(reply.checkFailures.join(' ; ')), ok: false),
  _ => null,
};
