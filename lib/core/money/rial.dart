/// Integer Rial amounts (D-103) with the D-121 safe-integer bound.
///
/// The schema rejects money outside the IEEE-754 safe-integer range in
/// migrations 0012/0014; this type rejects it at the domain boundary too, so
/// validation errors happen before a write, not only at the trigger.
class Rial {
  const Rial._(this.value);

  /// SQLite/D-121 bound: JS/Web-safe integer range.
  static const int maxValue = 9007199254740991;
  static const int minValue = -9007199254740991;

  final int value;

  /// Creates a validated Rial amount; non-integral inputs are a programming
  /// error and money is never built from doubles.
  factory Rial(int value) {
    if (value < minValue || value > maxValue) {
      throw ArgumentError.value(
          value, 'value', 'outside the safe integer range (D-121)');
    }
    return Rial._(value);
  }

  /// Exact Toman→Rial conversion: 1 Toman = 10 Rial. Doubles are rejected.
  factory Rial.fromToman(int toman) => Rial(toman * 10);

  /// Exact Rial→Toman only when divisible; partial Tomans stay in Rial.
  int toTomanExact() {
    if (value % 10 != 0) {
      throw StateError('$value Rial is not a whole Toman amount');
    }
    return value ~/ 10;
  }

  Rial operator +(Rial other) => Rial(value + other.value);
  Rial operator -(Rial other) => Rial(value - other.value);

  @override
  bool operator ==(Object other) => other is Rial && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Rial($value)';
}
