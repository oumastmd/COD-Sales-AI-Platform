import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/config.dart';

/// How far the seller's wall clock is from UTC (read from the device at start-up in live mode; zero in demo mode and in tests).
/// The whole app shows « wall-clock time stored as UTC »: an instant from the database is moved by this offset.
Duration wallClockOffset = Duration.zero;

/// The instant as the seller's clock shows it, labelled UTC.
DateTime toWallClock(DateTime instant) => instant.toUtc().add(wallClockOffset);

/// Reference time of the prototype: Wednesday 21 October 2026, 21:42 (`NOW` in Main.dc.html).
///
/// All times are the shop's wall-clock time, stored as UTC so that no time-zone or
/// daylight-saving shift applies to the simulated data.
final referenceNow = DateTime.utc(2026, 10, 21, 21, 42);

/// The app clock. Demo mode: fixed at [referenceNow], the guided demo moves it forward.
/// Live mode: the real time, read again every minute.
class ClockController extends Notifier<DateTime> {
  @override
  DateTime build() {
    if (!ref.watch(appConfigProvider).isLive) return referenceNow;
    final timer = Timer.periodic(const Duration(minutes: 1), (_) => state = toWallClock(DateTime.now()));
    ref.onDispose(timer.cancel);
    return toWallClock(DateTime.now());
  }

  void advance([Duration by = const Duration(minutes: 1)]) => state = state.add(by);
}

final clockProvider = NotifierProvider<ClockController, DateTime>(ClockController.new);
