// Business "today" for the catalog feature (D-106: Jalali business dates).
//
// The default clock reads Tehran-local time — business dates must not shift
// across a day boundary because of a UTC conversion. Tests override the
// factory to keep dates deterministic.
import '../../../core/date_time/persian_date.dart';

/// Overridable today provider (tests set a fixed Jalali date).
PersianDate Function() catalogTodayFactory = () {
  final now = DateTime.now().toUtc().add(const Duration(hours: 3, minutes: 30));
  return PersianDate.fromDateTime(now);
};

PersianDate catalogToday() => catalogTodayFactory();
