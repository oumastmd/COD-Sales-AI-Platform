import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_state.dart';
import '../../app/navigation.dart';
import '../../app/push_notice.dart';
import '../../app/router.dart';
import '../../app/screens.dart';
import '../../core/clock.dart';
import '../../data/mock/mock_demo_server.dart';
import '../../data/models/escalation.dart';
import '../../data/models/message.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/components/cod_push_banner.dart';
import '../../ui/components/cod_toast.dart';
import '../conversations/conversations_state.dart';
import '../learned/learned_state.dart';
import '../orders/order_actions.dart';
import '../orders/orders_state.dart';
import '../questions/question_actions.dart';
import '../questions/questions_state.dart';
import '../sandbox/sandbox_state.dart';
import '../validation/validation_actions.dart';
import '../validation/validation_state.dart';
import 'demo_state.dart';

/// One beat of the demo (`buildDemo`): what it shows, how long it stays, and the events it triggers.
class _Step {
  const _Step(this.chapter, this.wait, this.run, {this.caption, this.end = false});

  final int chapter;

  /// Milliseconds before the next step (the prototype stretches them by 1.25).
  final int wait;
  final String Function(AppLocalizations l)? caption;
  final void Function(AppLocalizations l) run;
  final bool end;
}

/// Plays the guided demo: « de la pub à la commande validée » in about 3 minutes. It does what the server and the seller
/// would do — Rania writes, the AI answers, the seller replies and validates — through the same repositories and actions
/// as the screens, so the screens react the way they do for real.
class DemoRunner {
  DemoRunner(this._ref);

  final WidgetRef _ref;
  Timer? _timer;
  Timer? _typing;
  List<_Step> _steps = const [];

  static const _stretch = 1.25;
  static const _firstDelay = Duration(milliseconds: 900);
  static const _resumeDelay = Duration(milliseconds: 1200);

  DemoState? get _state => _ref.read(demoProvider);

  /// Starts again from the initial data (`startDemo`): the theme and the language stay, everything else is reset.
  void start() {
    _clear();
    _reset();
    final l = _l;
    _steps = _script();
    _ref.read(demoProvider.notifier).set(DemoState(caption: l.demoStarting));
    _ref.read(demoBarVisibleProvider.notifier).set(true);
    _schedule(_firstDelay, () => _play(0));
  }

  void togglePause() {
    final state = _state;
    if (state == null) return;
    if (state.paused) {
      _ref.read(demoProvider.notifier).set(state.copyWith(paused: false));
      _schedule(_resumeDelay, () => _play(state.step + 1));
    } else {
      _timer?.cancel();
      _ref.read(demoProvider.notifier).set(state.copyWith(paused: true));
    }
  }

  void next() {
    final state = _state;
    if (state == null) return;
    _clear();
    _ref.read(demoProvider.notifier).set(state.copyWith(paused: false));
    _play(state.step + 1);
  }

  void quit() {
    _clear();
    _ref.read(demoProvider.notifier).set(null);
    _ref.read(demoBarVisibleProvider.notifier).set(false);
  }

  void dispose() => _clear();

  void _clear() {
    _timer?.cancel();
    _typing?.cancel();
  }

  void _schedule(Duration after, void Function() action) {
    _timer?.cancel();
    _timer = Timer(after, action);
  }

  void _play(int index) {
    final state = _state;
    if (state == null || index >= _steps.length) return;
    final step = _steps[index];
    final l = _l;
    step.run(l);
    final current = _state ?? state;
    _ref.read(demoProvider.notifier).set(
      current.copyWith(step: index, chapter: step.chapter, caption: step.caption?.call(l), ended: step.end),
    );
    if (step.end) {
      _ref.read(demoBarVisibleProvider.notifier).set(false);
      return;
    }
    _schedule(Duration(milliseconds: (step.wait * _stretch).round()), () {
      if (!(_state?.paused ?? true)) _play(index + 1);
    });
  }

  // --- The script ---------------------------------------------------------------------------------------------------

  List<_Step> _script() => [
    // 1. La cliente arrive
    _Step(0, 3600, caption: (l) => l.demoCapArrives, (l) => _tab('/')),
    _Step(0, 2600, (l) {
      _server.customerArrives();
      _announce(CodPushKind.message, l.demoPushConversationTitle, l.demoPushConversationBody, () => _context?.openConversation(MockDemoServer.conversationId));
    }),
    _Step(0, 3000, caption: (l) => l.demoCapOpens, (l) {
      _ref.read(pushProvider.notifier).dismiss();
      _context?.openConversation(MockDemoServer.conversationId);
    }),
    _Step(0, 4200, caption: (l) => l.demoCapVoice, (l) {
      _tick();
      final id = _server.customerSendsVoice(
        duration: const Duration(seconds: 7),
        transcript: 'Salam, wach had l’bague kayna f l’or rose ? O bch7al ?',
        translation: 'Bonjour, cette bague existe en or rose ? Et combien ?',
        viewing: _viewing,
      );
      _ref.read(messageUiProvider.notifier).update((ui) => ui.openTranscript(id));
    }),
    _Step(0, 2200, (l) => _typingOn()),
    _Step(0, 2400, caption: (l) => l.demoCapAiAnswers, (l) {
      _write(
        () => _server.aiWrites(
          'Wa alaykoum salam, merhba bik. Bague Soleil b 129 DH. Kayna f doré, argenté o or rose. Hahiya f or rose :',
          why: const ['Pub reconnue · Bague Soleil', 'Catalogue · 129 DH · 3 couleurs', 'Contrôle réussi · aucune phrase interdite'],
        ),
      );
    }),
    _Step(0, 4000, (l) {
      final id = _server.aiSendsPhoto(
        productId: 'p1',
        metal: Metal.rose,
        caption: 'Photo réelle · Bague Soleil · Or rose',
        why: const ['Variante or rose · photo réelle disponible'],
      );
      _ref.read(messageUiProvider.notifier).update((ui) => ui.toggleReasons(id));
    }),
    // 2. Une question pour vous
    _Step(1, 3600, caption: (l) => l.demoCapUnknown, (l) {
      _tick();
      _server.customerWrites(
        MockDemoServer.question,
        translation: 'Pouvez-vous écrire le prénom de ma sœur sur une carte ? C’est un cadeau.',
        viewing: _viewing,
      );
    }),
    _Step(1, 1800, (l) => _typingOn()),
    _Step(1, 3000, caption: (l) => l.demoCapEscalates, (l) {
      _write(
        () => _server.aiWrites(
          'Ghadi nt2akkd lik mn hadchi o nrje3 lik daba.',
          why: const ['Aucune réponse dans ce que l’IA a appris', 'Question envoyée à la vendeuse'],
        ),
      );
      _server.askSeller();
    }),
    _Step(1, 2800, caption: (l) => l.demoCapNotifyQuestion, (l) {
      _announce(CodPushKind.question, l.pushQuestionTitle, l.demoPushQuestionBody, () => _context?.openQuestion(MockDemoServer.questionId));
    }),
    _Step(1, 1800, (l) {
      _ref.read(pushProvider.notifier).dismiss();
      _ref.read(questionsControllerProvider.notifier).open(0);
      _context?.openQuestion(MockDemoServer.questionId);
    }),
    _Step(1, 4400, caption: (l) => l.demoCapAnswerFrench, (l) => _autoType(MockDemoServer.suggestedAnswer)),
    _Step(1, 2800, caption: (l) => l.demoCapRemember, (l) {
      _typing?.cancel();
      final questions = _ref.read(questionsControllerProvider.notifier);
      questions.setDraft(MockDemoServer.suggestedAnswer);
      questions.setScope(AnswerScope.general);
    }),
    _Step(1, 2400, (l) => _sendAnswer()),
    _Step(1, 3600, caption: (l) => l.demoCapLearned, (l) => _router.push(AppScreen.learned.location())),
    _Step(1, 3000, (l) => _context?.openConversation(MockDemoServer.conversationId)),
    // 3. Commande validée
    _Step(2, 3600, caption: (l) => l.demoCapInfo, (l) {
      _tick();
      _server.customerWrites('Mzyan bzzaf ! Bghit wa7da or rose 54, f Agadir. Rania El Idrissi, Hay Dakhla rue 12 n° 8, 0661 23 45 67', viewing: _viewing);
    }),
    _Step(2, 1800, (l) => _typingOn()),
    _Step(2, 4600, caption: (l) => l.demoCapRecap, (l) {
      _write(
        () => _server.aiSendsRecap(
          lines: const [
            RecapLine('Bague Soleil · Or rose · 54', '129 DH'),
            RecapLine('Carte avec prénom', 'offerte'),
            RecapLine('Livraison Agadir · 24 h', '19 DH'),
          ],
          total: '148 DH',
          address: 'Rania El Idrissi · Hay Dakhla, rue 12, n° 8 · Agadir · +212 661 23 45 67',
          question: 'Wach nconfirmi lik ?',
          why: const ['Catalogue · Or rose 54 : 3 en stock', 'Villes · Agadir 19 DH · 24 h', 'Montants vérifiés par le contrôle'],
        ),
      );
    }),
    _Step(2, 2400, (l) {
      _tick();
      _server.customerWrites('Ah, confirmi.', viewing: _viewing);
    }),
    _Step(2, 3000, caption: (l) => l.demoCapToValidate, (l) {
      _server.createOrder();
      _announce(CodPushKind.order, l.demoPushOrderTitle, l.demoPushOrderBody, () => _router.push(_validationPath));
    }),
    _Step(2, 3200, caption: (l) => l.demoCapValidate, (l) {
      _ref.read(pushProvider.notifier).dismiss();
      _router.push(_validationPath);
    }),
    _Step(2, 3200, (l) => _validate()),
    _Step(2, 3600, caption: (l) => l.demoCapConfirmation, (l) => _context?.openConversation(MockDemoServer.conversationId)),
    // 4. Le suivi
    _Step(3, 3200, caption: (l) => l.demoCapTracking, (l) => _showOrders(OrderStatus.confirmed)),
    _Step(3, 3200, caption: (l) => l.demoCapPreparing, (l) => _moveOrder(OrderStatus.preparing)),
    _Step(3, 3000, caption: (l) => l.demoCapShipped, (l) => _moveOrder(OrderStatus.shipped)),
    _Step(3, 4400, caption: (l) => l.demoCapTrace, (l) => _router.push(AppScreen.order.location(MockDemoServer.orderId))),
    // 5. Sous contrôle
    _Step(4, 4600, caption: (l) => l.demoCapHome, (l) => _tab('/')),
    _Step(4, 5200, caption: (l) => l.demoCapCosts, (l) => _router.push(AppScreen.costs.location())),
    _Step(4, 0, caption: (l) => l.demoCapEnd, end: true, (l) {}),
  ];

  // --- What the steps use -------------------------------------------------------------------------------------------

  AppLocalizations get _l => lookupAppLocalizations(_ref.read(localeProvider));
  MockDemoServer get _server => _ref.read(demoServerProvider);
  GoRouter get _router => _ref.read(routerProvider);

  /// A context under the router (navigation helpers, toasts and actions need it); null before the first frame.
  BuildContext? get _context => _router.routerDelegate.navigatorKey.currentContext;

  static final _validationPath = '${AppScreen.validation.location()}?order=${MockDemoServer.orderId}';

  /// Rania's conversation is open on screen: her messages are read at once.
  bool get _viewing => _router.state.uri.path == AppScreen.conversation.location(MockDemoServer.conversationId);

  /// The time passes between two messages (`tick`).
  void _tick() => _ref.read(clockProvider.notifier).advance();

  void _tab(String path) => _router.go(path);

  void _typingOn() => _ref.read(typingConversationProvider.notifier).set(MockDemoServer.conversationId);

  /// The AI's message arrives: the « is writing » dots leave.
  void _write(void Function() send) {
    send();
    final typing = _ref.read(typingConversationProvider.notifier);
    if (_ref.read(typingConversationProvider) == MockDemoServer.conversationId) typing.set(null);
  }

  void _announce(CodPushKind kind, String title, String body, VoidCallback onOpen) =>
      _ref.read(pushProvider.notifier).announce(PushNotice(kind: kind, title: title, body: body, onOpen: onOpen));

  /// The seller's answer is typed two letters at a time (`autoType`).
  void _autoType(String text) {
    _typing?.cancel();
    var shown = 0;
    _typing = Timer.periodic(const Duration(milliseconds: 45), (timer) {
      shown = (shown + 2).clamp(0, text.length);
      _ref.read(questionsControllerProvider.notifier).setDraft(text.substring(0, shown));
      if (shown >= text.length) timer.cancel();
    });
  }

  Future<void> _sendAnswer() async {
    final context = _context;
    final question = (_ref.read(escalationsProvider).value ?? const <Escalation>[]).where((e) => e.id == MockDemoServer.questionId).firstOrNull;
    if (context == null || question == null) return;
    await sendAnswer(context, _ref, question);
  }

  Future<void> _validate() async {
    final context = _context;
    if (context == null) return;
    await validateOrder(context, _ref, MockDemoServer.orderId);
  }

  void _showOrders(OrderStatus tab) {
    _tab(AppScreen.orders.location());
    _ref.read(orderTabProvider.notifier).set(OrderTab.of(tab));
    _ref.read(highlightedOrderProvider.notifier).set(MockDemoServer.orderId);
  }

  Future<void> _moveOrder(OrderStatus status) async {
    final context = _context;
    if (context == null) return;
    await changeOrderStatus(context, _ref, MockDemoServer.orderId, status);
    _ref.read(orderTabProvider.notifier).set(OrderTab.of(status));
  }

  /// Back to the data the app opens with: the demo's own events start from there. Theme and language stay.
  void _reset() {
    _ref.invalidate(mockStoreProvider);
    _ref.invalidate(clockProvider);
    _ref.read(simulatedNightProvider.notifier).set(false);
    _ref
      ..invalidate(orderTabProvider)
      ..invalidate(highlightedOrderProvider)
      ..invalidate(validationControllerProvider)
      ..invalidate(questionsControllerProvider)
      ..invalidate(messageUiProvider)
      ..invalidate(typingConversationProvider)
      ..invalidate(selectedConversationIdProvider)
      ..invalidate(conversationSearchProvider)
      ..invalidate(lastLearnedIdProvider)
      ..invalidate(learnedSearchProvider)
      ..invalidate(editingLearnedProvider)
      ..invalidate(sandboxProvider)
      ..invalidate(pushProvider)
      ..invalidate(codToastProvider);
    _tab(AppScreen.home.location());
  }
}
