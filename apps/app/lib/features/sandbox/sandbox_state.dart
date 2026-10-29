import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../app/push_notice.dart';
import '../../app/router.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_push_banner.dart';
import '../../app/config.dart';
import 'sandbox_engine.dart';
import 'sandbox_live.dart';

/// The two halves of the screen; on mobile only one shows at a time.
enum SandboxPane { chat, log }

enum SandboxSender { customer, ai, note }

/// A line of the test conversation: what the "customer" wrote, what the AI answered, or a note under an answer.
@immutable
class SandboxMessage {
  const SandboxMessage.customer(this.text) : sender = SandboxSender.customer, note = null, choices = null;
  const SandboxMessage.ai(this.text, {this.choices}) : sender = SandboxSender.ai, note = null;
  const SandboxMessage.note(SandboxNote this.note) : sender = SandboxSender.note, text = '', choices = null;

  final SandboxSender sender;
  final String text;
  final SandboxNote? note;

  /// Buttons or a list under an answer of the server's AI (live mode).
  final SandboxChoices? choices;
}

/// A line of the journal: a tool the AI used, what it returned, and when.
@immutable
class SandboxLogEntry {
  const SandboxLogEntry({required this.tool, required this.result, required this.ok, required this.time});

  final String tool;
  final String result;
  final bool ok;
  final String time;
}

@immutable
class SandboxState {
  const SandboxState({required this.messages, this.log = const [], this.typing = false, this.pane = SandboxPane.chat});

  /// A fresh test conversation (`sb` after « Réinitialiser »).
  factory SandboxState.fresh() => const SandboxState(messages: [SandboxMessage.note(SandboxNote.newChat)]);

  final List<SandboxMessage> messages;

  /// Newest first.
  final List<SandboxLogEntry> log;
  final bool typing;
  final SandboxPane pane;

  SandboxState copyWith({List<SandboxMessage>? messages, List<SandboxLogEntry>? log, bool? typing, SandboxPane? pane}) =>
      SandboxState(messages: messages ?? this.messages, log: log ?? this.log, typing: typing ?? this.typing, pane: pane ?? this.pane);
}

/// The test conversation. It stays when the seller leaves the screen and comes back, until « Réinitialiser ».
class SandboxController extends Notifier<SandboxState> {
  Timer? _timer;
  int _questions = 0;

  /// How long the AI « writes » before it answers.
  static const thinking = Duration(milliseconds: 1100);

  @override
  SandboxState build() {
    ref.onDispose(() => _timer?.cancel());
    // The AI looks the answer up in the shop's data: keep it loaded while the test conversation lives.
    ref.listen(citiesProvider, (_, _) {});
    ref.listen(productsProvider, (_, _) {});
    ref.listen(learnedProvider, (_, _) {});
    return SandboxState.fresh();
  }

  bool get _live => ref.read(appConfigProvider).isLive;

  void reset() {
    _timer?.cancel();
    state = SandboxState.fresh();
    // Live: the server forgets the test conversation too, so the next message starts from nothing.
    if (_live) ref.read(sandboxApiProvider).reset();
  }

  void showPane(SandboxPane pane) => state = state.copyWith(pane: pane);

  /// The "customer" writes [text]; a moment later the AI answers. A message sent while the AI is still writing takes
  /// over: only the last one is answered.
  void send(String text, {String? replyId}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _timer?.cancel();
    state = state.copyWith(messages: [...state.messages, SandboxMessage.customer(trimmed)], typing: true);
    // Live, the AI really takes the time it takes; the demo pretends it takes a moment.
    _timer = Timer(_live ? Duration.zero : thinking, () => _answer(trimmed, replyId: replyId));
  }

  Future<void> _answer(String text, {String? replyId}) async {
    final l = lookupAppLocalizations(ref.read(localeProvider));
    final now = ref.read(clockProvider);
    if (_live) {
      await _answerLive(l, text, now, replyId: replyId);
      return;
    }
    final turn = answerInSandbox(
      l,
      text,
      cities: await ref.read(citiesProvider.future),
      products: await ref.read(productsProvider.future),
      learned: await ref.read(learnedProvider.future),
      now: now,
      escalationId: 'eS${++_questions}',
    );
    final time = hhmm(now);
    state = state.copyWith(
      messages: [...state.messages, for (final reply in turn.replies) SandboxMessage.ai(reply), if (turn.note != null) SandboxMessage.note(turn.note!)],
      // The journal reads from the latest step down.
      log: [
        for (final line in turn.log.reversed) SandboxLogEntry(tool: line.tool, result: line.result, ok: line.ok, time: time),
        ...state.log,
      ],
      typing: false,
    );
    final question = turn.escalation;
    if (question == null) return;
    await ref.read(escalationRepositoryProvider).addEscalation(question);
    final router = ref.read(routerProvider);
    ref.read(pushProvider.notifier).announce(
      PushNotice(
        kind: CodPushKind.question,
        title: l.pushQuestionTitle,
        body: l.pushSandboxBlocked,
        onOpen: () => router.push('/questions?id=${question.id}'),
      ),
    );
  }

  /// The server's agent answers: the whole agent runs (prompt, tools, check) on a test conversation of the shop.
  Future<void> _answerLive(AppLocalizations l, String text, DateTime now, {String? replyId}) async {
    final SandboxTurn turn;
    try {
      turn = turnFromReply(l, await ref.read(sandboxApiProvider).send(text, replyId: replyId));
    } finally {
      // A failure (no network, budget…) is reported by the global handler; the dots must not spin for ever.
      if (state.typing) state = state.copyWith(typing: false);
    }
    final time = hhmm(now);
    state = state.copyWith(
      messages: [
        ...state.messages,
        for (final (i, reply) in turn.replies.indexed) SandboxMessage.ai(reply, choices: turn.choices[i]),
        if (turn.note != null) SandboxMessage.note(turn.note!),
      ],
      log: [for (final line in turn.log.reversed) SandboxLogEntry(tool: line.tool, result: line.result, ok: line.ok, time: time), ...state.log],
      typing: false,
    );
    final id = turn.raisedQuestionId;
    if (id == null || !turn.blocked) return;
    final router = ref.read(routerProvider);
    ref.read(pushProvider.notifier).announce(
      PushNotice(kind: CodPushKind.question, title: l.pushQuestionTitle, body: l.pushSandboxBlocked, onOpen: () => router.push('/questions?id=$id')),
    );
  }
}

final sandboxProvider = NotifierProvider<SandboxController, SandboxState>(SandboxController.new);
