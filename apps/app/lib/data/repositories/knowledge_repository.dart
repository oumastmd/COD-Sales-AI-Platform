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

  /// Applies [change] to the rules as they are in the database *now* and keeps the result: two phrases added one after the
  /// other are both kept, even when the screen has not received the first yet.
  Future<void> updateRules(ShopRules Function(ShopRules rules) change);
}
