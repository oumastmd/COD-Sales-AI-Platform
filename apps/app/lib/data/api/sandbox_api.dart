import 'dart:convert';
import 'dart:typed_data';

import 'api_client.dart';

/// One step the AI took in the sandbox: the tool, what it was given and what it returned.
class SandboxToolCall {
  const SandboxToolCall({required this.name, required this.input, required this.output});

  final String name;
  final Object? input;
  final Object? output;
}

/// What the server returns for a message written in the sandbox (`POST /sandbox/messages`).
class SandboxReply {
  const SandboxReply({
    required this.status,
    this.reason,
    required this.messages,
    required this.tools,
    required this.checkResult,
    required this.checkFailures,
    required this.costDh,
    this.model,
    required this.tokens,
    this.escalationId,
    this.escalationReason,
    this.handoffKind,
  });

  factory SandboxReply.fromJson(Map<String, dynamic> json) {
    final check = json['check'] as Map<String, dynamic>;
    final cost = json['cost'] as Map<String, dynamic>;
    final escalation = json['escalation'] as Map<String, dynamic>?;
    final handoff = json['handoff'] as Map<String, dynamic>?;
    return SandboxReply(
      status: json['status'] as String,
      reason: json['reason'] as String?,
      messages: [
        for (final m in (json['messages'] as List).cast<Map<String, dynamic>>())
          SandboxMessageOut(kind: m['kind'] as String, body: m['body'] as String?, payload: m['payload']),
      ],
      tools: [
        for (final t in (json['tools'] as List).cast<Map<String, dynamic>>()) SandboxToolCall(name: t['name'] as String, input: t['input'], output: t['output']),
      ],
      checkResult: check['result'] as String,
      checkFailures: [for (final f in (check['failures'] as List).cast<Map<String, dynamic>>()) f['detail'] as String],
      costDh: (cost['dh'] as num).toDouble(),
      model: cost['model'] as String?,
      tokens: (cost['inputTokens'] as num).toInt() + (cost['outputTokens'] as num).toInt(),
      escalationId: escalation?['id'] as String?,
      escalationReason: escalation?['reason'] as String?,
      handoffKind: handoff?['kind'] as String?,
    );
  }

  /// `replied`, `superseded` or `skipped`.
  final String status;
  final String? reason;
  final List<SandboxMessageOut> messages;
  final List<SandboxToolCall> tools;

  /// `passed`, `retried`, `blocked` or `not_run`.
  final String checkResult;
  final List<String> checkFailures;
  final double costDh;
  final String? model;
  final int tokens;
  final String? escalationId;
  final String? escalationReason;
  final String? handoffKind;
}

class SandboxMessageOut {
  const SandboxMessageOut({required this.kind, this.body, this.payload});

  final String kind;
  final String? body;
  final Object? payload;
}

/// The sandbox of the server: the whole agent runs on a test conversation of the shop, nothing goes to a customer.
class SandboxApi {
  SandboxApi(this._api, this._shopId);

  final ApiClient _api;
  final String _shopId;

  /// [replyId]: the customer taps a button or a row of a menu the AI sent ([text] is its title).
  Future<SandboxReply> send(String text, {String? replyId}) async =>
      SandboxReply.fromJson((await _api.post('/sandbox/messages', body: {'shopId': _shopId, 'text': text, 'replyId': ?replyId}))! as Map<String, dynamic>);

  /// A voice note of the seller playing the customer: transcribed by the server like a real one, then answered.
  Future<SandboxReply> sendVoice(Uint8List audio, String mimeType) async =>
      SandboxReply.fromJson((await _api.post('/sandbox/voice', body: {'shopId': _shopId, 'mimeType': mimeType, 'audioBase64': base64Encode(audio)}))! as Map<String, dynamic>);

  Future<void> reset() async {
    await _api.post('/sandbox/reset', body: {'shopId': _shopId});
  }
}
