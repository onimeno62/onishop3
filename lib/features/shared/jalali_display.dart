// Jalali display formatting (D-106, persian-ui.md dates).
//
// Conversion/validation stays inside the vetted `shamsi_date` package; this
// file only formats an already-validated Jalali value for display. Persian
// month names are display labels, not calendar math. Pure Dart.
import 'package:shamsi_date/shamsi_date.dart';

import 'digit_utils.dart';
import 'money_display.dart' show DigitStyle;

/// Persian month names, 1..12 (Farvardin..Esfand).
const List<String> persianMonthNames = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];

/// Formats a Jalali date as «15 فروردین 1405» with the configured digit
/// style. The input Jalali value is unchanged: formatting never rewrites a
/// stored business date (settings §4 rule).
String formatJalaliDisplay(
  Jalali date, {
  DigitStyle digitStyle = DigitStyle.persian,
}) {
  final text = '${date.day} ${persianMonthNames[date.month - 1]} ${date.year}';
  return digitStyle == DigitStyle.persian ? toPersianDigits(text) : text;
}

/// Formats a Jalali date numerically «1405/01/15» (zero-padded) with the
/// configured digit style.
String formatJalaliNumeric(
  Jalali date, {
  DigitStyle digitStyle = DigitStyle.persian,
}) {
  final mm = date.month.toString().padLeft(2, '0');
  final dd = date.day.toString().padLeft(2, '0');
  final text = '${date.year}/$mm/$dd';
  return digitStyle == DigitStyle.persian ? toPersianDigits(text) : text;
}

/// Time-of-day greeting label (design §13/§20.1: greeting by hour of day).
String greetingForHour(int hour) {
  if (hour < 12) return 'صبح بخیر';
  if (hour < 17) return 'ظهر بخیر';
  if (hour < 21) return 'عصر بخیر';
  return 'شب بخیر';
}
