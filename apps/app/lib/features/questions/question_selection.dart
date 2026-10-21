import '../../core/value_controller.dart';

/// Question of the AI to open on « Questions de l’IA » (`escIdx`): by its id, or by the conversation it comes from.
final selectedQuestionIdProvider = valueProvider<String?>(null);
final selectedQuestionConversationProvider = valueProvider<String?>(null);
