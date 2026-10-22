import '../../core/formats.dart';
import '../../l10n/app_localizations.dart';

int _calendarDays(DateTime at, DateTime now) =>
    DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(at.year, at.month, at.day)).inDays;

/// `2 h 40`, `hier`, `3 j`: how long ago, without « il y a ».
String elapsedShort(AppLocalizations l, DateTime at, DateTime now) {
  final elapsed = now.difference(at);
  if (elapsed.inMinutes < 1) return l.timeJustNow;
  if (elapsed.inMinutes < 60) return l.durationMinutes(elapsed.inMinutes);
  if (elapsed.inHours < 24) {
    final minutes = elapsed.inMinutes % 60;
    return minutes == 0 ? l.durationHours(elapsed.inHours) : l.durationHoursMinutes(elapsed.inHours, pad2(minutes));
  }
  final days = _calendarDays(at, now);
  return days <= 1 ? l.timeYesterday : l.durationDays(days);
}

/// `il y a 6 min`, `il y a 2 h 40`, `hier`, `il y a 3 j`, `à l’instant` (orders, questions, requests).
String timeAgo(AppLocalizations l, DateTime at, DateTime now) {
  final short = elapsedShort(l, at, now);
  return short == l.timeJustNow || short == l.timeYesterday ? short : l.timeAgo(short);
}

/// `21:33` today, `hier`, then `il y a 2 j` (conversation list and bubbles).
String clockOrDay(AppLocalizations l, DateTime at, DateTime now) {
  final days = _calendarDays(at, now);
  if (days <= 0) return hhmm(at);
  return days == 1 ? l.timeYesterday : l.timeAgo(l.durationDays(days));
}

/// `Aujourd’hui` or `02/10`.
String dayOrDate(AppLocalizations l, DateTime date, DateTime now) => _calendarDays(date, now) == 0 ? l.timeToday : dayMonth(date);
