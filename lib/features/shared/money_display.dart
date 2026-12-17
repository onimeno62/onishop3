// Exact money display (D-011/D-103/D-014, persian-ui.md).
//
// Stored monetary amounts are integer Rial. The display unit is Toman by
// default and may be switched to Rial. Conversion is EXACT at the UI
// boundary (1 Toman = 10 Rial): a Rial amount that is not divisible by 10
// can never be silently rounded — the display falls back to the exact Rial
// value with the Rial unit. No binary floating point participates anywhere.
import 'digit_utils.dart';

/// Configured display unit (settings §4 / onboarding step B).
enum MoneyDisplayUnit { toman, rial }

/// Configured digit style (settings §4).
enum DigitStyle { persian, latin }

/// Result of formatting an integer-Rial amount for display.
class MoneyDisplay {
  const MoneyDisplay({
    required this.amountText,
    required this.unitLabel,
    required this.unit,
  });

  /// Grouped, digit-styled numeric text WITHOUT the unit.
  final String amountText;

  /// Persian unit label ('تومان' or 'ریال').
  final String unitLabel;

  /// The unit actually displayed (differs from the configured unit only in
  /// the non-divisible fallback case).
  final MoneyDisplayUnit unit;
}

const String _tomanLabel = 'تومان';
const String _rialLabel = 'ریال';

/// Formats an integer-Rial amount exactly. [groupThousandsSeparator] is the
/// configured separator (',' by default); [digitStyle] applies the
/// regional Persian/Latin preference. D-103 exactness is never violated.
MoneyDisplay formatMoneyDisplay(
  int rial, {
  required MoneyDisplayUnit displayUnit,
  required DigitStyle digitStyle,
  String thousandsSeparator = ',',
}) {
  var unit = displayUnit;
  var value = rial;
  if (displayUnit == MoneyDisplayUnit.toman) {
    if (rial % 10 == 0) {
      value = rial ~/ 10;
    } else {
      // Exactness rule: never round a non-divisible Rial amount; show the
      // exact Rial value with the Rial unit instead.
      unit = MoneyDisplayUnit.rial;
    }
  }
  var text = groupThousands(value.toString(), separator: thousandsSeparator);
  if (digitStyle == DigitStyle.persian) {
    // Persian digit presentation also renders the grouping separator with
    // the Persian thousands mark (U+066C) so digits and separators share
    // one script presentation.
    text = toPersianDigits(text).replaceAll(
      thousandsSeparator,
      thousandsSeparator == ',' ? '٬' : thousandsSeparator,
    );
  }
  return MoneyDisplay(
    amountText: text,
    unitLabel: unit == MoneyDisplayUnit.toman ? _tomanLabel : _rialLabel,
    unit: unit,
  );
}
