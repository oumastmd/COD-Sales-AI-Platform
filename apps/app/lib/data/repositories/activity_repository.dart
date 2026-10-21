import '../models/activity.dart';

abstract interface class ActivityRepository {
  /// Newest first.
  Stream<List<Activity>> watchActivity();
}
