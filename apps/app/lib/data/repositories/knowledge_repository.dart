import '../models/knowledge.dart';

/// « Ce que l’IA a appris » and « Qualité et règles ».
abstract interface class KnowledgeRepository {
  /// Newest first.
  Stream<List<LearnedAnswer>> watchLearned();
  Future<void> updateAnswer(String learnedId, String answer);

  /// Deletes an answer and returns it, for the 5-second undo.
  Future<LearnedAnswer?> deleteAnswer(String learnedId);
  Future<void> restoreAnswer(LearnedAnswer answer);
  Stream<ShopRules> watchRules();
  Future<void> saveRules(ShopRules rules);
}
