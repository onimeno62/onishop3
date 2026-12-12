// Module 1 core value-object tests (money, ids, Jalali dates).
//
// Pure Dart: no Flutter imports, per the approved architecture — business
// logic lives in pure Dart and is unit-tested first. These tests close the
// Module 1 gap analysis for the §4 invariants that live at the core layer:
//   - Rial exactness: integer Rial storage (D-103), exact 1 Toman = 10 Rial
//     conversion (D-011), no floating point anywhere in money paths, safe
//     integer bounds (D-121) rejected before a write,
//   - sync-ready UUID ids (SKILL rule 10),
//   - PersianDate delegation to the vetted shamsi_date package (D-106):
//     hand-written calendar math is forbidden by the approved architecture.
import 'package:onishop/core/date_time/persian_date.dart';
import 'package:onishop/core/ids/ids.dart';
import 'package:onishop/core/money/rial.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:test/test.dart';

void main() {
  group('Rial (D-103 integer Rial, D-011 Toman display, D-014 exactness)', () {
    test('fromToman converts exactly: 1 Toman = 10 Rial', () {
      expect(Rial.fromToman(0).value, 0);
      expect(Rial.fromToman(1).value, 10);
      expect(Rial.fromToman(25000).value, 250000);
      expect(Rial.fromToman(-7).value, -70);
    });

    test('toTomanExact is exact only for whole-Toman amounts', () {
      expect(Rial(250000).toTomanExact(), 25000);
      expect(
        () => Rial(250001).toTomanExact(),
        throwsA(isA<StateError>()),
        reason: 'partial Tomans must stay in Rial, never silently rounded',
      );
    });

    test('addition and subtraction stay exact integer arithmetic', () {
      final a = Rial.fromToman(12345678901);
      final b = Rial(999999999);
      expect((a + b).value, 12345678901 * 10 + 999999999);
      expect((a - a).value, 0);
      expect((b - b).value, 0);
    });

    test('results beyond the D-121 safe-integer bound are rejected', () {
      expect(Rial(Rial.maxValue).value, Rial.maxValue);
      expect(Rial(Rial.minValue).value, Rial.minValue);
      expect(
        () => Rial(Rial.maxValue) + Rial(1),
        throwsA(isA<ArgumentError>()),
        reason: 'overflow beyond the SQLite/D-121 bound must throw before a '
            'write, not corrupt a stored amount',
      );
      expect(
        () => Rial(Rial.minValue) - Rial(1),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('the API accepts integers only — doubles cannot become money', () {
      // Rial(int) is typed: passing a double is a compile-time error, so the
      // "no binary floating point in money paths" invariant is enforced by
      // construction. This pins the runtime behavior for int inputs.
      expect(Rial(1).value, 1);
      expect(Rial(-1).value, -1);
    });
  });

  group('UUID ids (SKILL rule 10: sync-ready UUID ids)', () {
    test('newId returns a well-formed v4 UUID', () {
      final pattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}'
        r'-[0-9a-f]{12}$',
      );
      for (var i = 0; i < 100; i++) {
        final id = newId();
        expect(pattern.hasMatch(id), isTrue, reason: 'id $id is not UUID v4');
      }
    });

    test('newId never repeats across calls', () {
      final seen = <String>{};
      for (var i = 0; i < 500; i++) {
        seen.add(newId());
      }
      expect(seen.length, 500);
    });
  });

  group('PersianDate (D-106 via the vetted shamsi_date package)', () {
    test('Esfand length follows the Jalali leap cycle (1403 leap)', () {
      expect(PersianDate.monthLength(1403, 12), 30);
      expect(PersianDate.monthLength(1404, 12), 29);
      expect(PersianDate.monthLength(1403, 1), 31);
    });

    test('non-leap Esfand 30 is rejected by the calendar', () {
      expect(PersianDate(1403, 12, 30).day, 30);
      expect(
        () => PersianDate(1404, 12, 30),
        throwsA(anything),
        reason: '1404 is not a leap year; Esfand has 29 days',
      );
    });

    test('conversion delegates to shamsi_date (round-trip, no local math)', () {
      final probes = [
        Jalali(1403, 1, 1),
        Jalali(1403, 12, 30),
        Jalali(1404, 7, 15),
        Jalali(1405, 1, 15),
      ];
      for (final j in probes) {
        final round = PersianDate.fromDateTime(j.toDateTime());
        expect(round.year, j.year);
        expect(round.month, j.month);
        expect(round.day, j.day);
      }
    });

    test('tuple ordering matches the SQLite (jy, jm, jd) semantics', () {
      expect(
        PersianDate(1404, 12, 29).isBeforeOrEqual(PersianDate(1405, 1, 1)),
        isTrue,
      );
      expect(
        PersianDate(1405, 1, 15).isBeforeOrEqual(PersianDate(1405, 1, 15)),
        isTrue,
      );
      expect(
        PersianDate(1405, 2, 1).isBeforeOrEqual(PersianDate(1405, 1, 30)),
        isFalse,
      );
      expect(
        PersianDate(1404, 1, 1).isBeforeOrEqual(PersianDate(1405, 1, 1)),
        isTrue,
      );
    });

    test('isLeapYear exposes the calendar leap state', () {
      expect(PersianDate(1403, 1, 1).isLeapYear, isTrue);
      expect(PersianDate(1404, 1, 1).isLeapYear, isFalse);
    });
  });
}
