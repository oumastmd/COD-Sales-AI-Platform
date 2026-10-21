import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reference time of the prototype: Wednesday 21 October 2026, 21:42 (`NOW` in Main.dc.html).
///
/// All times are the shop's wall-clock time, stored as UTC so that no time-zone or
/// daylight-saving shift applies to the simulated data.
final referenceNow = DateTime.utc(2026, 10, 21, 21, 42);

/// The app clock: fixed at [referenceNow]; the guided demo moves it forward.
class ClockController extends Notifier<DateTime> {
  @override
  DateTime build() => referenceNow;

  void advance([Duration by = const Duration(minutes: 1)]) => state = state.add(by);
}

final clockProvider = NotifierProvider<ClockController, DateTime>(ClockController.new);
