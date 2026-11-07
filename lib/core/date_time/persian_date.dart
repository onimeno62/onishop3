// Jalali business date value object (D-106, architecture §6.3).
//
// Conversion/validation is delegated to the vetted `shamsi_date` package;
// hand-written calendar math is forbidden by the approved architecture.
// The stored form in SQLite is the date-only integer tuple (*_jy, *_jm, *_jd).
import 'package:shamsi_date/shamsi_date.dart';

class PersianDate {
  const PersianDate._(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  /// Validates through the calendar: throws [DateException] on impossible
  /// dates (bad month/day, non-leap Esfand 30, ...).
  factory PersianDate(int year, int month, int day) {
    final j = Jalali(year, month, day);
    return PersianDate._(j.year, j.month, j.day);
  }

  factory PersianDate.fromDateTime(DateTime utc) {
    final j = Jalali.fromDateTime(utc);
    return PersianDate._(j.year, j.month, j.day);
  }

  /// Today in Tehran local time is NOT used here by design: business dates
  /// must be injected by the caller (clock injection keeps tests
  /// deterministic). This helper only converts an explicit instant.
  Jalali toJalali() => Jalali(year, month, day);

  /// True when the year is a Jalali leap year (Esfand has 30 days).
  bool get isLeapYear => Jalali(year, 1, 1).isLeapYear();

  /// Days in [month] of [year] (12th month differs on leap years).
  static int monthLength(int year, int month) =>
      Jalali(year, month, 1).monthLength;

  /// Tuple ordering matching the SQLite CHECK ((start_jy,start_jm,start_jd)
  /// <= (end_jy,end_jm,end_jd)) semantics.
  int compareTo(PersianDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  bool isBeforeOrEqual(PersianDate other) => compareTo(other) <= 0;

  @override
  bool operator ==(Object other) =>
      other is PersianDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$year/$month/$day';
}
