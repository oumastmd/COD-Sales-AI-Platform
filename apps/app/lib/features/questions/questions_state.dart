import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/escalation.dart';

/// The answer being written on « Questions de l’IA » (`escIdx`, `draft`, `scope`, `cityFee`, `cityDelay`, `cityAdd`).
class QuestionsState {
  const QuestionsState({this.index = 0, this.draft = '', this.scope, this.cityFee = '25', this.cityDelay = '48 h', this.cityAdd = true});

  /// Position in the queue.
  final int index;
  final String draft;

  /// The seller's choice; null keeps the scope proposed by the question.
  final AnswerScope? scope;

  /// For an unknown city: fee, delay and whether to add it to the delivery table while answering.
  final String cityFee;
  final String cityDelay;
  final bool cityAdd;

  QuestionsState copyWith({int? index, String? draft, AnswerScope? scope, String? cityFee, String? cityDelay, bool? cityAdd}) =>
      QuestionsState(
        index: index ?? this.index,
        draft: draft ?? this.draft,
        scope: scope ?? this.scope,
        cityFee: cityFee ?? this.cityFee,
        cityDelay: cityDelay ?? this.cityDelay,
        cityAdd: cityAdd ?? this.cityAdd,
      );
}

class QuestionsController extends Notifier<QuestionsState> {
  @override
  QuestionsState build() => const QuestionsState();

  /// Shows question [index] with an empty answer (opening the screen, going to another question, after sending).
  void open(int index) => state = QuestionsState(index: index, cityFee: state.cityFee, cityDelay: state.cityDelay, cityAdd: state.cityAdd);

  void setDraft(String text) => state = state.copyWith(draft: text);
  void setScope(AnswerScope scope) => state = state.copyWith(scope: scope);
  void setCityFee(String fee) => state = state.copyWith(cityFee: fee);
  void setCityDelay(String delay) => state = state.copyWith(cityDelay: delay);
  void toggleCityAdd() => state = state.copyWith(cityAdd: !state.cityAdd);
}

final questionsControllerProvider = NotifierProvider<QuestionsController, QuestionsState>(QuestionsController.new);

/// Index of the question to show, kept inside the queue.
int clampedIndex(QuestionsState state, int count) => count == 0 ? 0 : state.index.clamp(0, count - 1);

/// Delivery delay typed by the seller (« 48 h », « 2 jours ») in hours; 48 when unreadable.
int parseDelayHours(String text) {
  final number = int.tryParse(RegExp(r'\d+').firstMatch(text)?.group(0) ?? '');
  if (number == null) return 48;
  return RegExp('j', caseSensitive: false).hasMatch(text) ? number * 24 : number;
}
