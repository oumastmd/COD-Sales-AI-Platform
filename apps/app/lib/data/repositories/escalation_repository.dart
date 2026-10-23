import '../models/city.dart';
import '../models/escalation.dart';

class EscalationAnswer {
  const EscalationAnswer({required this.escalationId, required this.text, required this.scope, this.cityToAdd});

  final String escalationId;

  /// What the seller wrote, in French; the AI adapts it to the customer.
  final String text;
  final AnswerScope scope;

  /// For an unknown city: the city to add to the delivery table.
  final City? cityToAdd;
}

class AnswerOutcome {
  const AnswerOutcome({this.learnedId, this.addedCity});

  /// The answer kept in « Ce que l’IA a appris », if [AnswerScope.general].
  final String? learnedId;
  final String? addedCity;
}

/// « Questions de l’IA » and « À traiter par un humain ».
abstract interface class EscalationRepository {
  /// Open questions, in the order the seller handles them.
  Stream<List<Escalation>> watchEscalations();

  /// A question raised by the AI while it answers (the sandbox): it joins the end of the queue.
  Future<void> addEscalation(Escalation escalation);

  /// Sends the answer to the customer, closes the question, and remembers it or adds the city if asked.
  Future<AnswerOutcome> answer(EscalationAnswer answer);
  Stream<List<HumanRequest>> watchHumanRequests();

  /// Marks a request as handled; the AI takes the conversation back.
  Future<void> markHandled(String requestId);
}
