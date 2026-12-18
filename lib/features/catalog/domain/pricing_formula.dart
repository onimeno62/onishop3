// Safe pricing-formula model and evaluator (design §20.3, calculations.md).
//
// Formulas are built from chips and stored as a JSON AST — user formulas are
// NEVER evaluated as code and there is no eval anywhere. The approved Stage 1
// surface is exactly: variables (last_purchase, wac, sale_1, sale_2,
// extra_cost, tax_rate), operations (+ - * /, parentheses) and rounding to a
// multiple. Everything else is rejected at parse time. Evaluation is exact
// rational arithmetic; rounding to Rial happens once, at the final stage.
library;

import 'dart:convert';

import 'rational.dart';

/// Approved Stage 1 formula variables (design §20.3 / calculations.md).
/// `sale_3` deliberately does not exist so a level can never reference the
/// level it builds, and cycles between levels are detected in the engine.
const Set<String> formulaVariables = <String>{
  'last_purchase',
  'wac',
  'sale_1',
  'sale_2',
  'extra_cost',
  'tax_rate',
};

/// One evaluation input in Rial (tax_rate is a Rational num/den pair, not a
/// double).
class FormulaInputs {
  const FormulaInputs({
    this.lastPurchaseRial,
    this.wacRial,
    this.sale1Rial,
    this.sale2Rial,
    this.extraCostRial,
    this.taxRate,
  });

  final int? lastPurchaseRial;
  final int? wacRial;
  final int? sale1Rial;
  final int? sale2Rial;
  final int? extraCostRial;

  /// Exact tax rate as a rational (numerator/denominator), nullable.
  final (int, int)? taxRate;

  /// Builds the variable table; a missing variable becomes an absent entry so
  /// evaluation fails with "missing variable" instead of a fake zero.
  Map<String, Rational> toVariables() {
    final map = <String, Rational>{};
    void put(String name, int? value) {
      if (value != null) map[name] = Rational.fromInt(value);
    }

    put('last_purchase', lastPurchaseRial);
    put('wac', wacRial);
    put('sale_1', sale1Rial);
    put('sale_2', sale2Rial);
    put('extra_cost', extraCostRial);
    final rate = taxRate;
    if (rate != null) {
      map['tax_rate'] = Rational(rate.$1, rate.$2);
    }
    return map;
  }
}

/// Formula AST nodes — only the approved shapes exist.
sealed class FormulaNode {
  const FormulaNode();

  factory FormulaNode.fromJson(Object? json) {
    if (json is Map<String, Object?>) {
      final kind = json['kind'];
      switch (kind) {
        case 'number':
          final raw = json['value'];
          if (raw is int) return FormulaNumber(raw);
          if (raw is String) {
            final parsed = int.tryParse(raw);
            if (parsed != null) return FormulaNumber(parsed);
          }
          throw FormulaSpecException('invalid number literal');
        case 'rational':
          // decimal literals from the chip builder (e.g. 1.25 → 5/4)
          final n = json['numerator'];
          final d = json['denominator'];
          if (n is int && d is int && d > 0) {
            return FormulaRational(n, d);
          }
          throw FormulaSpecException(
              'rational literal needs a positive integer denominator');
        case 'variable':
          final name = json['name'];
          if (name is String && formulaVariables.contains(name)) {
            return FormulaVariable(name);
          }
          throw FormulaSpecException('unknown formula variable: $name');
        case 'binary':
          final op = json['op'];
          final left = FormulaNode.fromJson(json['left']);
          final right = FormulaNode.fromJson(json['right']);
          switch (op) {
            case '+':
              return FormulaBinary(FormulaOperator.add, left, right);
            case '-':
              return FormulaBinary(FormulaOperator.subtract, left, right);
            case '*':
              return FormulaBinary(FormulaOperator.multiply, left, right);
            case '/':
              return FormulaBinary(FormulaOperator.divide, left, right);
            default:
              throw FormulaSpecException('unknown formula operator: $op');
          }
        case 'round':
          final inner = FormulaNode.fromJson(json['value']);
          final multiple = json['multiple'];
          if (multiple is int && multiple > 0) {
            return FormulaRound(inner, multiple);
          }
          throw FormulaSpecException(
              'round multiple must be a positive integer');
        default:
          throw FormulaSpecException('unknown formula node kind: $kind');
      }
    }
    throw FormulaSpecException('formula node must be a JSON object');
  }

  Object toJson();

  Rational evaluate(Map<String, Rational> variables);
}

class FormulaNumber extends FormulaNode {
  const FormulaNumber(this.value);
  final int value;

  @override
  Object toJson() => {'kind': 'number', 'value': value};

  @override
  Rational evaluate(Map<String, Rational> variables) => Rational.fromInt(value);
}

/// An exact decimal literal (numerator/denominator) — how the chip builder
/// emits values like 1.25 without any binary floating point.
class FormulaRational extends FormulaNode {
  const FormulaRational(this.numerator, this.denominator)
      : assert(denominator > 0);
  final int numerator;
  final int denominator;

  @override
  Object toJson() => {
        'kind': 'rational',
        'numerator': numerator,
        'denominator': denominator,
      };

  @override
  Rational evaluate(Map<String, Rational> variables) =>
      Rational(numerator, denominator);
}

class FormulaVariable extends FormulaNode {
  const FormulaVariable(this.name);
  final String name;

  @override
  Object toJson() => {'kind': 'variable', 'name': name};

  @override
  Rational evaluate(Map<String, Rational> variables) {
    final value = variables[name];
    if (value == null) {
      throw FormulaEvaluationException('missing variable: $name');
    }
    return value;
  }
}

enum FormulaOperator { add, subtract, multiply, divide }

class FormulaBinary extends FormulaNode {
  const FormulaBinary(this.operator, this.left, this.right);
  final FormulaOperator operator;
  final FormulaNode left;
  final FormulaNode right;

  @override
  Object toJson() => {
        'kind': 'binary',
        'op': switch (operator) {
          FormulaOperator.add => '+',
          FormulaOperator.subtract => '-',
          FormulaOperator.multiply => '*',
          FormulaOperator.divide => '/',
        },
        'left': left.toJson(),
        'right': right.toJson(),
      };

  @override
  Rational evaluate(Map<String, Rational> variables) {
    final l = left.evaluate(variables);
    final r = right.evaluate(variables);
    return switch (operator) {
      FormulaOperator.add => l.add(r),
      FormulaOperator.subtract => l.subtract(r),
      FormulaOperator.multiply => l.multiply(r),
      FormulaOperator.divide => l.divide(r),
    };
  }
}

class FormulaRound extends FormulaNode {
  const FormulaRound(this.value, this.multiple);
  final FormulaNode value;
  final int multiple;

  @override
  Object toJson() =>
      {'kind': 'round', 'value': value.toJson(), 'multiple': multiple};

  @override
  Rational evaluate(Map<String, Rational> variables) =>
      Rational.fromInt(value.evaluate(variables).roundToMultiple(multiple));
}

/// The parsed, validated formula with its origin JSON.
class PricingFormula {
  const PricingFormula._(this.root, this.specJson);

  final FormulaNode root;
  final String specJson;

  /// Parses and validates a stored JSON spec. Anything outside the approved
  /// Stage 1 surface (unknown variable, unknown operator, non-positive round
  /// multiple, malformed node) is rejected here.
  factory PricingFormula.fromJsonSpec(String specJson) {
    Object? decoded;
    try {
      decoded = jsonDecode(specJson);
    } on FormatException catch (error) {
      throw FormulaSpecException(
          'formula spec is not valid JSON: ${error.message}');
    }
    final root = FormulaNode.fromJson(decoded);
    return PricingFormula._(root, specJson);
  }

  /// Evaluates exactly; the caller applies D-014 rounding at the final
  /// recording stage via [roundToRial].
  Rational evaluate(Map<String, Rational> variables) =>
      root.evaluate(variables);

  /// Final-stage result in integer Rial (D-014).
  int evaluateToRial(Map<String, Rational> variables) =>
      root.evaluate(variables).roundToInteger();
}

class FormulaSpecException implements Exception {
  const FormulaSpecException(this.message);
  final String message;
  @override
  String toString() => 'FormulaSpecException: $message';
}

class FormulaEvaluationException implements Exception {
  const FormulaEvaluationException(this.message);
  final String message;
  @override
  String toString() => 'FormulaEvaluationException: $message';
}
