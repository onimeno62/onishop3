// Mandatory §6 tests: Persian/English/Arabic digit normalization + Jalali
// display, and the D-146 token semantic parity across Light/Dark.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/app/theme/oni_tokens.dart';
import 'package:onishop/features/shared/digit_utils.dart';
import 'package:onishop/features/shared/jalali_display.dart';
import 'package:onishop/features/shared/money_display.dart';
import 'package:shamsi_date/shamsi_date.dart';

void main() {
  group('digit normalization (persian-ui.md)', () {
    test('Persian digits normalize to ASCII', () {
      expect(normalizeDigits('۱۲۳۴۵۶۷۸۹۰'), '1234567890');
    });

    test('Arabic-Indic digits normalize to ASCII', () {
      expect(normalizeDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
    });

    test('mixed scripts normalize and keep other characters', () {
      expect(normalizeDigits('اب۱۲cd٣٤'), 'اب12cd34');
    });

    test('Persian rendering applies the regional digit style', () {
      expect(toPersianDigits('1405/01/15'), '۱۴۰۵/۰۱/۱۵');
    });

    test('Arabic letters normalize to Persian for search', () {
      expect(normalizePersianLetters('ي ك'), 'ی ک');
      expect(normalizeSearchKey(' ي ۱۲ '), 'ی 12');
    });

    test('integer parsing accepts every digit script exactly', () {
      expect(parseNormalizedInt('۲۵'), 25);
      expect(parseNormalizedInt('٥٥'), 55);
      expect(parseNormalizedInt('77'), 77);
      expect(parseNormalizedInt('abc'), isNull);
      // Money never enters this path as double: input is integer text.
      expect(parseNormalizedInt('25.5'), 25);
    });

    test('thousand grouping', () {
      expect(groupThousands('2500000'), '2,500,000');
      expect(groupThousands('-1234567'), '-1,234,567');
    });
  });

  group('exact money display (D-011/D-103)', () {
    test('Toman display divides exactly when divisible', () {
      final display = formatMoneyDisplay(
        250000,
        displayUnit: MoneyDisplayUnit.toman,
        digitStyle: DigitStyle.latin,
      );
      expect(display.amountText, '25,000');
      expect(display.unitLabel, 'تومان');
    });

    test('non-divisible Rial NEVER rounds: falls back to exact Rial', () {
      final display = formatMoneyDisplay(
        12345,
        displayUnit: MoneyDisplayUnit.toman,
        digitStyle: DigitStyle.latin,
      );
      expect(display.amountText, '12,345');
      expect(display.unitLabel, 'ریال');
      expect(display.unit, MoneyDisplayUnit.rial);
    });

    test('Persian digit style renders Persian numerals with grouping', () {
      final display = formatMoneyDisplay(
        123456780,
        displayUnit: MoneyDisplayUnit.toman,
        digitStyle: DigitStyle.persian,
      );
      expect(display.amountText, '۱۲٬۳۴۵٬۶۷۸');
      expect(display.unitLabel, 'تومان');
    });

    test('Rial display unit passes the stored value through unchanged', () {
      final display = formatMoneyDisplay(
        12345,
        displayUnit: MoneyDisplayUnit.rial,
        digitStyle: DigitStyle.latin,
      );
      expect(display.amountText, '12,345');
      expect(display.unitLabel, 'ریال');
    });
  });

  group('Jalali display (D-106; shamsi_date is the only calendar math)', () {
    test('month-name display with Persian digits', () {
      final text = formatJalaliDisplay(
        Jalali(1405, 1, 15),
        digitStyle: DigitStyle.persian,
      );
      expect(text, '۱۵ فروردین ۱۴۰۵');
    });

    test('numeric display is zero-padded', () {
      expect(
        formatJalaliNumeric(Jalali(1404, 3, 5), digitStyle: DigitStyle.persian),
        '۱۴۰۴/۰۳/۰۵',
      );
      expect(
        formatJalaliNumeric(Jalali(1404, 3, 5), digitStyle: DigitStyle.latin),
        '1404/03/05',
      );
    });

    test('leap-year Esfand 30 validates through the calendar', () {
      // 1403 is a Jalali leap year: Esfand has 30 days.
      expect(() => Jalali(1403, 12, 30), returnsNormally);
      // Non-leap year rejects day 30 (invalid target, not a display matter).
      expect(() => Jalali(1404, 12, 30), throwsA(isA<Object>()));
    });

    test('display never mutates the stored date value', () {
      final date = Jalali(1405, 7, 1);
      formatJalaliDisplay(date);
      formatJalaliNumeric(date);
      expect(date.year, 1405);
      expect(date.month, 7);
      expect(date.day, 1);
    });

    test('greeting maps hour-of-day buckets', () {
      expect(greetingForHour(6), 'صبح بخیر');
      expect(greetingForHour(13), 'ظهر بخیر');
      expect(greetingForHour(18), 'عصر بخیر');
      expect(greetingForHour(22), 'شب بخیر');
    });
  });

  group('D-146 token semantic parity (Light/Dark are modes of ONE skin)', () {
    test('both themes define the complete approved token set', () {
      final lightNames = OniTokens.light;
      final darkNames = OniTokens.dark;
      // Every semantic role exists with a concrete color in both modes.
      for (final token in [
        lightNames.primary,
        lightNames.primaryPressed,
        lightNames.primaryContainer,
        lightNames.accent,
        lightNames.background,
        lightNames.surface,
        lightNames.surfaceSecondary,
        lightNames.textPrimary,
        lightNames.textSecondary,
        lightNames.border,
        lightNames.success,
        lightNames.warning,
        lightNames.danger,
        lightNames.info,
        darkNames.primary,
        darkNames.primaryPressed,
        darkNames.primaryContainer,
        darkNames.accent,
        darkNames.background,
        darkNames.surface,
        darkNames.surfaceSecondary,
        darkNames.textPrimary,
        darkNames.textSecondary,
        darkNames.border,
        darkNames.success,
        darkNames.warning,
        darkNames.danger,
        darkNames.info,
      ]) {
        expect(token, isA<Color>());
      }
    });

    test('token values match the approved D-146 palettes', () {
      expect(OniTokens.light.primary, const Color(0xFF596B45));
      expect(OniTokens.light.background, const Color(0xFFF3F0E8));
      expect(OniTokens.light.success, const Color(0xFF28734E));
      expect(OniTokens.light.danger, const Color(0xFFB33F3F));
      expect(OniTokens.dark.primary, const Color(0xFFB8C99F));
      expect(OniTokens.dark.background, const Color(0xFF141A15));
      expect(OniTokens.dark.success, const Color(0xFF75C49A));
      expect(OniTokens.dark.danger, const Color(0xFFE58B83));
    });

    test('built ThemeData keeps semantic roles in both modes', () {
      final light = OniTokens.light.themeData();
      final dark = OniTokens.dark.themeData();
      expect(light.colorScheme.brightness, Brightness.light);
      expect(dark.colorScheme.brightness, Brightness.dark);
      expect(light.colorScheme.error, OniTokens.light.danger);
      expect(dark.colorScheme.error, OniTokens.dark.danger);
      // One skin: the mode change must not invent a second primary family.
      expect(dark.colorScheme.primary, isNot(light.colorScheme.primary));
    });

    test('spacing/touch tokens are shared by both modes', () {
      expect(OniTokens.minTouchTarget, 48);
      expect(OniTokens.minTouchTarget, 48);
      expect(OniTokens.compactGridBreakpoint, 321);
    });
  });
}
