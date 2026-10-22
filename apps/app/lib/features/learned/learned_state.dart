import '../../core/value_controller.dart';
import '../../data/models/knowledge.dart';

/// The answer just kept for all customers: highlighted for a moment on « Ce que l’IA a appris » (`lastLearned`).
final lastLearnedIdProvider = valueProvider<String?>(null);

/// What is typed in the search field (`lsearch`); it stays when the seller leaves the screen and comes back.
final learnedSearchProvider = valueProvider<String>('');

/// The answer being corrected in place, if any (`ledit`).
final editingLearnedProvider = valueProvider<String?>(null);

/// The answers whose question or text holds [query], whatever the case (`ll`).
List<LearnedAnswer> searchLearned(List<LearnedAnswer> answers, String query) {
  final needle = query.toLowerCase();
  if (needle.isEmpty) return answers;
  return [for (final a in answers) if ('${a.question} ${a.answer}'.toLowerCase().contains(needle)) a];
}
