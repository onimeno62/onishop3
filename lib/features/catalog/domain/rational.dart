// Exact rational arithmetic for pricing formulas (D-103/D-014, calculations.md).
//
// Formula and percentage evaluation never touches binary floating point:
// intermediate values are exact rationals (integer numerator / positive
// denominator) and rounding happens only once, at the final recording stage,
// to the nearest Rial (half-up for positive amounts).
library;

/// An exact rational number. [denominator] is always positive and the value
/// is stored reduced.
class Rational {
  /// Creates a reduced rational. A zero denominator is a programming error.
  factory Rational(int numerator, int denominator) {
    if (denominator == 0) {
      throw ArgumentError('denominator must not be zero');
    }
    if (denominator < 0) {
      numerator = -numerator;
      denominator = -denominator;
    }
    final g = _gcd(numerator, denominator);
    return Rational._raw(numerator ~/ g, denominator ~/ g);
  }

  const Rational._raw(this.numerator, this.denominator);

  factory Rational.fromInt(int value) => Rational._raw(value, 1);

  static int _gcd(int a, int b) {
    a = a < 0 ? -a : a;
    b = b < 0 ? -b : b;
    while (b != 0) {
      final t = a % b;
      a = b;
      b = t;
    }
    return a == 0 ? 1 : a;
  }

  final int numerator;
  final int denominator;

  Rational add(Rational other) => Rational(
        numerator * other.denominator + other.numerator * denominator,
        denominator * other.denominator,
      );

  Rational subtract(Rational other) => Rational(
        numerator * other.denominator - other.numerator * denominator,
        denominator * other.denominator,
      );

  Rational multiply(Rational other) => Rational(
        numerator * other.numerator,
        denominator * other.denominator,
      );

  /// Division by zero is a domain error, never a numeric accident.
  Rational divide(Rational other) {
    if (other.numerator == 0) {
      throw const DivisionByZeroException();
    }
    return Rational(
        numerator * other.denominator, denominator * other.numerator);
  }

  bool get isZero => numerator == 0;
  bool get isPositive => numerator > 0;
  bool get isNegative => numerator < 0;
  bool get isInteger => denominator == 1;

  bool isGreaterOrEqual(Rational other) =>
      numerator * other.denominator >= other.numerator * denominator;

  /// D-014: rounding happens at the final recording stage only. Rounds to the
  /// nearest integer (Rial) with half-up behavior for positive values and
  /// half-down for negatives; integer values pass through exactly.
  int roundToInteger() {
    if (denominator == 1) return numerator;
    final negative = numerator < 0;
    final n = negative ? -numerator : numerator;
    final whole = n ~/ denominator;
    final remainder = n % denominator;
    var result = whole;
    if (remainder * 2 >= denominator) result += 1;
    return negative ? -result : result;
  }

  /// Rounds to the nearest multiple of [multiple] (the approved
  /// rounding-to-multiple operation of the formula builder). [multiple] must
  /// be positive. Ties round up.
  int roundToMultiple(int multiple) {
    if (multiple <= 0) {
      throw ArgumentError.value(multiple, 'multiple', 'must be positive');
    }
    final exact = roundToInteger();
    final remainder = exact % multiple;
    if (remainder == 0) return exact;
    final down = exact - remainder;
    final up = remainder * 2 >= multiple ? down + multiple : down;
    final distanceDown = (exact - down).abs();
    final distanceUp = (up - exact).abs();
    return distanceUp <= distanceDown ? up : down;
  }

  @override
  bool operator ==(Object other) =>
      other is Rational &&
      numerator == other.numerator &&
      denominator == other.denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);

  @override
  String toString() =>
      denominator == 1 ? '$numerator' : '$numerator/$denominator';
}

/// A formula or percentage step divided by zero (approved rejection case:
/// the builder shows a live error instead of storing an invalid formula).
class DivisionByZeroException implements Exception {
  const DivisionByZeroException();
  @override
  String toString() => 'division by zero in pricing formula';
}
