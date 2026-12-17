// Digit and Persian-letter normalization (persian-ui.md, design §19/§20).
//
// Input accepts Persian, English and Arabic-Indic digits and normalizes
// them before any persistence. Search normalizes Arabic letters to Persian
// (ي→ی, ك→ک). Pure Dart: unit-tested without Flutter.
library;

/// ASCII '0'..'9' produced by every normalization path.
const String asciiDigits = '0123456789';

/// Persian digits ۰..۹ (U+06F0..U+06F9).
const String persianDigits = '۰۱۲۳۴۵۶۷۸۹';

/// Arabic-Indic digits ٠..٩ (U+0660..U+0669).
const String arabicIndicDigits = '٠١٢٣٤٥٦٧٨٩';

/// Normalizes Persian and Arabic-Indic digits to ASCII; every other
/// character passes through unchanged.
String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final code in input.codeUnits) {
    if (code >= 0x06F0 && code <= 0x06F9) {
      buffer.writeCharCode(0x30 + (code - 0x06F0));
    } else if (code >= 0x0660 && code <= 0x0669) {
      buffer.writeCharCode(0x30 + (code - 0x0660));
    } else {
      buffer.writeCharCode(code);
    }
  }
  return buffer.toString();
}

/// Renders ASCII digits as Persian digits when the regional setting asks
/// for it; other characters (letters, separators) pass through.
String toPersianDigits(String input) {
  final buffer = StringBuffer();
  for (final code in input.codeUnits) {
    if (code >= 0x30 && code <= 0x39) {
      buffer.writeCharCode(0x06F0 + (code - 0x30));
    } else {
      buffer.writeCharCode(code);
    }
  }
  return buffer.toString();
}

/// Normalizes Arabic letter forms to Persian so search matches
/// (persian-ui.md digits/input section).
String normalizePersianLetters(String input) {
  return input
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll('ة', 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('إ', 'ا')
      .replaceAll('أ', 'ا');
}

/// Search-key normalization: digits + Arabic letters collapsed, trimmed.
String normalizeSearchKey(String input) =>
    normalizePersianLetters(normalizeDigits(input)).trim();

/// Parses an integer from any digit script; returns null when the input
/// contains no complete number. Never rounds: the caller decides how to
/// treat the value (money never enters this path as double).
int? parseNormalizedInt(String input) {
  final normalized = normalizeDigits(input);
  final match = RegExp(r'-?\d+').firstMatch(normalized);
  if (match == null) return null;
  return int.tryParse(match.group(0)!);
}

/// Thousand-grouped numeric string: 2500000 → '2,500,000'.
String groupThousands(String digits, {String separator = ','}) {
  final negative = digits.startsWith('-');
  final body = negative ? digits.substring(1) : digits;
  final buffer = StringBuffer();
  for (var i = 0; i < body.length; i++) {
    final remaining = body.length - i;
    buffer.writeCharCode(body.codeUnitAt(i));
    if (remaining > 1 && remaining % 3 == 1) buffer.write(separator);
  }
  return negative ? '-$buffer' : buffer.toString();
}
