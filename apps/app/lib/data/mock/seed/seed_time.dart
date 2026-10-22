import '../../../core/clock.dart';

/// Today, the reference day, at [hhmm] (`'21:31'`).
DateTime at(String hhmm) {
  final parts = hhmm.split(':');
  return DateTime.utc(referenceNow.year, referenceNow.month, referenceNow.day, int.parse(parts[0]), int.parse(parts[1]));
}

/// [minutes] before the reference time.
DateTime ago(int minutes) => referenceNow.subtract(Duration(minutes: minutes));

/// A day of the reference year (`date(27, 10)`).
DateTime date(int day, int month) => DateTime.utc(referenceNow.year, month, day);
