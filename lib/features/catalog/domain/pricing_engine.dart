// Central pricing engine (product-pricing.md, D-156…D-162, D-108, D-014).
//
// ONE domain authority for price resolution — the UI and later modules (the
// sales invoice) call this resolver and must never recalculate prices on
// their own. All arithmetic is integer/rational; money is integer Rial;
// rounding happens only at the final recording stage (D-014).
//
// Approved precedence (product-pricing.md):
//   1. combined rule (customer group + minimum quantity)
//   2. customer-group rule
//   3. quantity-tier rule
//   4. default level (product temporary default > product permanent default
//      > store temporary default > store permanent default)
// Highest eligible quantity threshold applies to ALL units of the product in
// the document (per-unit-tier model, not marginal pricing). Same-level
// ambiguous ties never resolve silently: they surface as a conflict (D-157).
//
// D-162 unset-vs-zero contract: a SALE price of zero or less is never valid,
// so no write path accepts one. A level with no stored amount (or the
// append-only unset marker row) is the approved «نیازمند تعیین قیمت» state —
// it is reported separately through PriceNotSetException/resolvePriceState
// and is never conflated with a zero price.
library;

import '../../../core/database/db_exception.dart';
import 'pricing_formula.dart';
import 'rational.dart';

/// Jalali date-tuple comparison (Dart records have no relational operators).
bool jalaliTupleLessOrEqual(int ay, int am, int ad, int by, int bm, int bd) {
  if (ay != by) return ay < by;
  if (am != bm) return am < bm;
  return ad <= bd;
}

/// The three approved sale-price levels (design §20.3). There is no fourth
/// level; names are store configuration, not system constants.
enum PriceKind { sale1, sale2, sale3 }

extension PriceKindKey on PriceKind {
  String get key => switch (this) {
        PriceKind.sale1 => 'sale_1',
        PriceKind.sale2 => 'sale_2',
        PriceKind.sale3 => 'sale_3',
      };

  static PriceKind fromKey(String key) => switch (key) {
        'sale_1' => PriceKind.sale1,
        'sale_2' => PriceKind.sale2,
        'sale_3' => PriceKind.sale3,
        _ => throw ArgumentError.value(key, 'key', 'unknown price kind'),
      };
}

/// How a level's amount is maintained (design §20.3).
enum PricingMethod { manual, percent, formula }

/// Base options for percentage pricing — weighted-average cost is the
/// default (D-108).
enum PercentBase { weightedAverageCost, lastPurchase, manualCost }

extension PercentBaseKey on PercentBase {
  String get key => switch (this) {
        PercentBase.weightedAverageCost => 'wac',
        PercentBase.lastPurchase => 'last_purchase',
        PercentBase.manualCost => 'manual_cost',
      };

  static PercentBase fromKey(String key) => switch (key) {
        'wac' => PercentBase.weightedAverageCost,
        'last_purchase' => PercentBase.lastPurchase,
        'manual_cost' => PercentBase.manualCost,
        _ => throw ArgumentError.value(key, 'key', 'unknown percent base'),
      };
}

/// A quantity/customer-group pricing rule row as read from `pricing_rules`.
class PricingRule {
  const PricingRule({
    required this.id,
    required this.priceKind,
    required this.ruleType,
    this.customerGroupId,
    this.minBaseQtyScaled,
  });

  final String id;
  final PriceKind priceKind;

  /// 'combined' | 'customer_group' | 'quantity_tier'
  final String ruleType;
  final String? customerGroupId;

  /// Positive, base-unit scaled threshold (D-162).
  final int? minBaseQtyScaled;

  bool get isCombined => ruleType == 'combined';
  bool get isGroup => ruleType == 'customer_group';
  bool get isTier => ruleType == 'quantity_tier';
}

/// A rule target chosen by the resolution. Carries provenance for audit
/// (pricing doc: the applied rule and resulting price must be visible).
class ResolvedPrice {
  const ResolvedPrice({
    required this.priceKind,
    required this.amountRial,
    required this.source,
    this.ruleId,
    this.temporaryId,
    this.warning,
  });

  final PriceKind priceKind;
  final int amountRial;

  /// Provenance: 'rule_combined' | 'rule_group' | 'rule_quantity' |
  /// 'default' | 'manual' — what decided the LEVEL. The amount may
  /// additionally come from an active temporary (temporaryId != null).
  final String source;
  final String? ruleId;
  final String? temporaryId;

  /// Review warning text (D-161) when the resolved value needs review.
  final String? warning;

  bool get hasWarning => warning != null;
}

/// Deterministic price ambiguity (D-157): two same-level eligible rules with
/// identical effective conditions — the store must fix the data before an
/// invoice can be finalized. Extends the approved domain-rejection taxonomy
/// so the transactional use-case pattern returns a typed failure and rolls
/// the transaction back.
class PricingConflictException extends OperationRejectedException {
  const PricingConflictException(super.message);
}

/// A price input rejected by D-162 (zero/negative price, non-ascending or
/// duplicate thresholds, ...).
class PriceValidationException extends OperationRejectedException {
  const PriceValidationException(super.message);
}

/// The approved «نیازمند تعیین قیمت» state (D-162 audit separation): the
/// level has no stored amount at all. This is distinct from a stored ZERO
/// amount, which stays a [PriceValidationException] — zero is never a price.
class PriceNotSetException extends OperationRejectedException {
  // not const: the message interpolates the level key at throw time
  PriceNotSetException(this.priceKind)
      : super('price level ${priceKind.key} is not set (نیازمند تعیین قیمت)');

  final PriceKind priceKind;
}

/// D-162: a sale price of zero or less is never valid. Positive amounts pass.
void validateSalePriceRial(int amountRial) {
  if (amountRial <= 0) {
    throw PriceValidationException(
        'sale price must be positive (D-162); got $amountRial Rial');
  }
  if (amountRial > 9007199254740991) {
    throw PriceValidationException('amount outside the safe integer range');
  }
}

/// D-161 (shared by the resolver and the list/details read paths so all
/// surfaces agree): a MANUAL level price whose last write precedes the
/// latest purchase-reference write needs review. Unset levels and calculated
/// levels never warn.
bool manualLevelNeedsReview({
  required bool isManual,
  required int? levelWrittenAtUtcUs,
  required int? latestReferenceWrittenAtUtcUs,
}) =>
    isManual &&
    levelWrittenAtUtcUs != null &&
    latestReferenceWrittenAtUtcUs != null &&
    levelWrittenAtUtcUs < latestReferenceWrittenAtUtcUs;

/// D-162: thresholds must be positive, strictly ascending and unique. Returns
/// them normalized in ascending order; a violation throws.
List<int> validateThresholdsAscending(List<int> thresholdsScaled) {
  if (thresholdsScaled.isEmpty) return const [];
  final sorted = [...thresholdsScaled]..sort();
  for (final t in sorted) {
    if (t <= 0) {
      throw PriceValidationException(
          'quantity thresholds must be positive (D-162)');
    }
  }
  for (var i = 1; i < sorted.length; i++) {
    if (sorted[i] == sorted[i - 1]) {
      throw PriceValidationException(
          'duplicate quantity threshold ${sorted[i]} (D-162)');
    }
  }
  return sorted;
}

/// D-157: rejects two rules with identical effective conditions for the same
/// product — including different target levels, so ambiguity can never be
/// stored. Returns the offending description pair for the caller's message.
String? findDuplicateCondition(List<PricingRule> newRules) {
  for (var i = 0; i < newRules.length; i++) {
    for (var j = i + 1; j < newRules.length; j++) {
      final a = newRules[i];
      final b = newRules[j];
      final sameGroup = a.customerGroupId == b.customerGroupId;
      final sameQty = a.minBaseQtyScaled == b.minBaseQtyScaled;
      final sameCondition = sameGroup && sameQty && a.ruleType == b.ruleType;
      if (sameCondition) {
        return '${a.id} and ${b.id}';
      }
    }
  }
  return null;
}

/// The resolution context assembled by the application layer.
class PriceResolutionRequest {
  const PriceResolutionRequest({
    required this.todayJy,
    required this.todayJm,
    required this.todayJd,
    this.customerGroupId,
    required this.quantityBaseScaled,
  });

  final int todayJy;
  final int todayJm;
  final int todayJd;

  /// The person's single effective group (D-156); null when unassigned.
  final String? customerGroupId;

  /// Total quantity of THIS product across all invoice lines, converted to
  /// the base unit and scaled by the product's precision. Thresholds compare
  /// in this space.
  final int quantityBaseScaled;
}

/// An active temporary price row (from `product_price_temporaries`).
class TemporaryPrice {
  const TemporaryPrice({
    required this.id,
    required this.target,
    required this.mode,
    required this.startJy,
    required this.startJm,
    required this.startJd,
    required this.endJy,
    required this.endJm,
    required this.endJd,
    required this.createdAtUtcUs,
    this.variantId,
    this.priceKind,
    this.tempDefaultPriceKind,
    this.percentNumerator,
    this.percentDenominator,
    this.formulaSpecJson,
    this.amountRial,
  });

  final String id;
  final String target; // 'level_amount' | 'default_level'
  final String mode; // 'formula' | 'fixed'
  final int startJy;
  final int startJm;
  final int startJd;
  final int endJy;
  final int endJm;
  final int endJd;

  /// Creation time — used by the D-159 review warning (a fixed temporary
  /// needs review when the reference changed after the temporary started).
  final int createdAtUtcUs;
  final String? variantId;
  final PriceKind? priceKind;
  final PriceKind? tempDefaultPriceKind;
  final int? percentNumerator;
  final int? percentDenominator;
  final String? formulaSpecJson;
  final int? amountRial;

  bool get isDefaultTarget => target == 'default_level';

  /// The temporary is in effect on [request]'s date (inclusive on both ends).
  bool covers(PriceResolutionRequest request) {
    final startBeforeToday = jalaliTupleLessOrEqual(startJy, startJm, startJd,
        request.todayJy, request.todayJm, request.todayJd);
    final todayBeforeEnd = jalaliTupleLessOrEqual(
        request.todayJy, request.todayJm, request.todayJd, endJy, endJm, endJd);
    return startBeforeToday && todayBeforeEnd;
  }
}

/// One level's resolved current state supplied by the application layer.
class LevelAmount {
  const LevelAmount({
    required this.priceKind,
    required this.amountRial,
    required this.isManual,
    required this.lastWrittenAtUtcUs,
  });

  final PriceKind priceKind;
  final int amountRial;
  final bool isManual;

  /// Creation time of the current price row — used for the D-161 review
  /// warning (manual price older than the latest reference-price change).
  final int lastWrittenAtUtcUs;
}

/// Reference prices used by percentage/formula methods (D-108).
class PricingReferences {
  const PricingReferences({
    this.weightedAverageCostRial,
    this.lastPurchaseRial,
    this.manualCostRial,
    this.taxRate,
    this.extraCostRial,
  });

  final int? weightedAverageCostRial;
  final int? lastPurchaseRial;
  final int? manualCostRial;
  final (int, int)? taxRate;
  final int? extraCostRial;
}

/// Percentage calculation with exact integer math; D-014 rounding at the
/// final stage only. Returns `base × numerator / denominator` in Rial.
int calculatePercentPrice({
  required int baseRial,
  required int numerator,
  required int denominator,
}) {
  if (denominator <= 0) {
    throw PriceValidationException('percent denominator must be positive');
  }
  final result = Rational.fromInt(baseRial)
      .multiply(Rational(numerator, denominator))
      .roundToInteger();
  return result;
}

/// Profit-percent price: `base × (1 + numerator/denominator)` — the approved
/// «درصد سود روی مبنا» semantics of design §20.3/D-108. Exact rational math;
/// rounding only at the final stage.
int calculateProfitPercentPrice({
  required int baseRial,
  required int numerator,
  required int denominator,
}) {
  if (denominator <= 0) {
    throw PriceValidationException('percent denominator must be positive');
  }
  final result = Rational.fromInt(baseRial)
      .multiply(Rational(denominator + numerator, denominator))
      .roundToInteger();
  return result;
}

/// D-108: percentage pricing over a selected base. The calculated price is a
/// SUGGESTION until the user confirms — this function never persists.
///
/// Stage 1 formula surface (calculations.md, design §20.3): variables are
/// exactly last_purchase, wac, sale_1, sale_2, extra_cost and tax_rate (no
/// sale_3 — a level never references itself); operations are + - * / with
/// parentheses and rounding to a multiple; evaluation is exact rational
/// arithmetic with D-014 rounding at the final stage only. Cross-level
/// variables (sale_1/sale_2) are only resolvable when the caller supplies
/// their current amounts through [formulaVariableOverrides]; otherwise the
/// evaluation fails with a missing-variable error — never a fabricated zero.
int? calculateSuggestedPrice({
  required PricingMethod method,
  PricingFormula? formula,
  PercentBase? percentBase,
  int? percentNumerator,
  int? percentDenominator,
  required PricingReferences references,
  Map<String, Rational>? formulaVariableOverrides,
}) {
  switch (method) {
    case PricingMethod.manual:
      return null; // manual prices are typed, not calculated
    case PricingMethod.percent:
      final baseRial = switch (percentBase) {
        PercentBase.weightedAverageCost => references.weightedAverageCostRial,
        PercentBase.lastPurchase => references.lastPurchaseRial,
        PercentBase.manualCost => references.manualCostRial,
        null =>
          throw PriceValidationException('percent base is not configured'),
      };
      if (baseRial == null) {
        return null; // reference not available yet — a suggestion cannot be built
      }
      if (percentNumerator == null || percentDenominator == null) {
        throw PriceValidationException('percent value is not configured');
      }
      return calculateProfitPercentPrice(
        baseRial: baseRial,
        numerator: percentNumerator,
        denominator: percentDenominator,
      );
    case PricingMethod.formula:
      if (formula == null) {
        throw PriceValidationException('formula spec is not configured');
      }
      final inputs = FormulaInputs(
        lastPurchaseRial: references.lastPurchaseRial,
        wacRial: references.weightedAverageCostRial,
        sale1Rial: null,
        sale2Rial: null,
        extraCostRial: references.extraCostRial,
        taxRate: references.taxRate,
      );
      final variables = inputs.toVariables();
      if (formulaVariableOverrides != null) {
        variables.addAll(formulaVariableOverrides);
      }
      return formula.evaluateToRial(variables);
  }
}

/// Core resolver. [defaultLevel] is the level chosen by the caller from the
/// approved default chain (product temporary default > product permanent
/// default > store temporary default > store permanent default); [levels]
/// carries the current amounts of the product's three levels (or the
/// variant's independent levels); [activeLevelTemps] carries the temporaries
/// that apply to this product/variant's levels.
///
/// Returns the resolved price with provenance, or throws
/// [PricingConflictException] on a same-level ambiguity (D-157).
///
/// Unset levels throw [PriceNotSetException] (the «نیازمند تعیین قیمت»
/// state); stored zero/negative amounts throw [PriceValidationException]
/// (D-162). Use [resolvePriceState] when the caller wants the unset state as
/// a value instead of an exception.
ResolvedPrice resolvePrice({
  required PriceResolutionRequest request,
  required List<PricingRule> rules,
  required Map<PriceKind, LevelAmount> levels,
  required PriceKind defaultLevel,
  List<TemporaryPrice> activeLevelTemps = const [],
  List<TemporaryPrice> activeDefaultTemps = const [],
  PricingReferences? references,

  /// UTC-microsecond write time of the LATEST purchase-reference price row;
  /// drives the D-161 review warning on manual levels and the D-159 warning
  /// on fixed temporaries. Null when no reference price exists yet.
  int? latestReferenceWrittenAtUtcUs,
}) {
  // 1-3. rule precedence
  final ruleOutcome = _resolveRuleLevel(request, rules);
  var priceKind = ruleOutcome?.level ?? defaultLevel;
  var source = ruleOutcome?.source ?? 'default';
  var ruleId = ruleOutcome?.ruleId;

  // 4. default chain already folded into [defaultLevel] by the caller;
  //    default-level temporaries are part of that chain and surfaced here
  //    only for provenance/warnings when no rule applied.
  if (ruleOutcome == null) {
    for (final temp in activeDefaultTemps) {
      if (temp.isDefaultTarget && temp.tempDefaultPriceKind != null) {
        priceKind = temp.tempDefaultPriceKind!;
        source = 'temporary_default';
        ruleId = temp.id;
        break;
      }
    }
  }

  final amount = _resolveAmount(
    request: request,
    priceKind: priceKind,
    levels: levels,
    levelTemps:
        activeLevelTemps.where((t) => t.priceKind == priceKind).toList(),
    latestReferenceWrittenAtUtcUs: latestReferenceWrittenAtUtcUs,
    references: references,
  );

  // D-162: a stored zero/negative amount can never resolve as a sellable
  // price. Unset levels never reach this point — they throw
  // PriceNotSetException inside _resolveAmount before any amount is read.
  validateSalePriceRial(amount.amount);

  return ResolvedPrice(
    priceKind: priceKind,
    amountRial: amount.amount,
    source: source,
    ruleId: amount.appliedTempId ?? ruleId,
    temporaryId: amount.appliedTempId,
    warning: amount.warning,
  );
}

/// The resolution outcome as a VALUE: either a priced resolution with
/// provenance, or the approved unset state («نیازمند تعیین قیمت»). A stored
/// zero amount still throws [PriceValidationException] (D-162) — unset and
/// zero are never conflated.
sealed class PriceResolutionState {
  const PriceResolutionState();
}

class PricedResolution extends PriceResolutionState {
  const PricedResolution(this.price);

  final ResolvedPrice price;
}

class UnsetPriceResolution extends PriceResolutionState {
  const UnsetPriceResolution(this.priceKind);

  final PriceKind priceKind;
}

/// Non-throwing wrapper around [resolvePrice] for callers (the future invoice
/// price selection, the details surfaces) that must render the unset state.
PriceResolutionState resolvePriceState({
  required PriceResolutionRequest request,
  required List<PricingRule> rules,
  required Map<PriceKind, LevelAmount> levels,
  required PriceKind defaultLevel,
  List<TemporaryPrice> activeLevelTemps = const [],
  List<TemporaryPrice> activeDefaultTemps = const [],
  PricingReferences? references,
  int? latestReferenceWrittenAtUtcUs,
}) {
  try {
    return PricedResolution(resolvePrice(
      request: request,
      rules: rules,
      levels: levels,
      defaultLevel: defaultLevel,
      activeLevelTemps: activeLevelTemps,
      activeDefaultTemps: activeDefaultTemps,
      references: references,
      latestReferenceWrittenAtUtcUs: latestReferenceWrittenAtUtcUs,
    ));
  } on PriceNotSetException catch (error) {
    return UnsetPriceResolution(error.priceKind);
  }
}

class _RuleOutcome {
  const _RuleOutcome(this.level, this.source, this.ruleId);
  final PriceKind level;
  final String source;
  final String ruleId;
}

_RuleOutcome? _resolveRuleLevel(
  PriceResolutionRequest request,
  List<PricingRule> rules,
) {
  final group = request.customerGroupId;
  // 1. combined rules: group matches AND quantity reaches the threshold.
  //    Highest eligible threshold wins; a tie is a conflict (D-157).
  final combined = rules.where((r) => r.isCombined).toList();
  if (group != null) {
    final eligible = combined
        .where((r) =>
            r.customerGroupId == group &&
            r.minBaseQtyScaled != null &&
            request.quantityBaseScaled >= r.minBaseQtyScaled!)
        .toList();
    if (eligible.isNotEmpty) {
      final best = eligible
          .reduce((a, b) => a.minBaseQtyScaled! >= b.minBaseQtyScaled! ? a : b);
      final ties = eligible
          .where((r) => r.minBaseQtyScaled == best.minBaseQtyScaled)
          .toList();
      if (ties.length > 1) {
        throw const PricingConflictException(
            'multiple combined rules match with the same threshold (D-157)');
      }
      return _RuleOutcome(best.priceKind, 'rule_combined', best.id);
    }
  }

  // 2. customer-group rules (no quantity condition).
  if (group != null) {
    final groupRules =
        rules.where((r) => r.isGroup && r.customerGroupId == group).toList();
    if (groupRules.length > 1) {
      throw const PricingConflictException(
          'multiple customer-group rules match (D-157)');
    }
    if (groupRules.isNotEmpty) {
      return _RuleOutcome(
          groupRules.first.priceKind, 'rule_group', groupRules.first.id);
    }
  }

  // 3. quantity tiers: highest eligible threshold applies to all units.
  final tiers = rules
      .where((r) =>
          r.isTier &&
          r.minBaseQtyScaled != null &&
          request.quantityBaseScaled >= r.minBaseQtyScaled!)
      .toList();
  if (tiers.isNotEmpty) {
    final best = tiers
        .reduce((a, b) => a.minBaseQtyScaled! >= b.minBaseQtyScaled! ? a : b);
    final ties = tiers
        .where((r) => r.minBaseQtyScaled == best.minBaseQtyScaled)
        .toList();
    if (ties.length > 1) {
      throw const PricingConflictException(
          'multiple quantity tiers match with the same threshold (D-157)');
    }
    return _RuleOutcome(best.priceKind, 'rule_quantity', best.id);
  }
  return null;
}

class _AmountOutcome {
  const _AmountOutcome(this.amount, this.appliedTempId, this.warning);
  final int amount;
  final String? appliedTempId;
  final String? warning;
}

_AmountOutcome _resolveAmount({
  required PriceResolutionRequest request,
  required PriceKind priceKind,
  required Map<PriceKind, LevelAmount> levels,
  required List<TemporaryPrice> levelTemps,
  required int? latestReferenceWrittenAtUtcUs,
  required PricingReferences? references,
}) {
  final level = levels[priceKind];
  if (level == null) {
    // D-162 audit separation: an UNSET level is stored-data absence, not a
    // zero price. It surfaces as the typed needs-price state (the UI shows
    // «نیازمند تعیین قیمت»); a stored zero amount below still throws D-162.
    throw PriceNotSetException(priceKind);
  }

  // D-158/D-159: an active temporary on this level decides the amount.
  TemporaryPrice? appliedTemp;
  for (final temp in levelTemps) {
    if (!temp.covers(request)) continue;
    if (temp.target != 'level_amount') continue;
    if (appliedTemp != null) {
      throw const PricingConflictException(
          'overlapping active temporaries on one level (D-157)');
    }
    appliedTemp = temp;
  }

  String? warning;
  int amount;
  String? tempId;
  if (appliedTemp != null) {
    switch (appliedTemp.mode) {
      case 'fixed':
        // D-159: the fixed amount is kept for the whole period; a reference
        // change during the period is surfaced as a review warning instead of
        // an automatic recalculation.
        final fixed = appliedTemp.amountRial;
        if (fixed == null) {
          throw PriceValidationException('fixed temporary price has no amount');
        }
        amount = fixed;
        tempId = appliedTemp.id;
        if (latestReferenceWrittenAtUtcUs != null &&
            latestReferenceWrittenAtUtcUs > appliedTemp.createdAtUtcUs) {
          warning = 'مبلغ ثابت موقت نیازمند بازبینی پس از تغییر قیمت مرجع است';
        }
        break;
      case 'formula':
        // D-158: formula-linked temporary prices recalculate from the valid
        // formula whenever the reference changes.
        final spec = appliedTemp.formulaSpecJson;
        final num = appliedTemp.percentNumerator;
        final den = appliedTemp.percentDenominator;
        final refs = references;
        if (spec != null) {
          final formula = PricingFormula.fromJsonSpec(spec);
          final inputs = FormulaInputs(
            lastPurchaseRial: refs?.lastPurchaseRial,
            wacRial: refs?.weightedAverageCostRial,
            extraCostRial: refs?.extraCostRial,
            taxRate: refs?.taxRate,
          );
          amount = formula.evaluateToRial(inputs.toVariables());
        } else if (num != null && den != null) {
          final base = refs?.weightedAverageCostRial;
          if (base == null) {
            throw PriceValidationException(
                'formula temporary has no weighted-average reference yet');
          }
          amount = calculateProfitPercentPrice(
              baseRial: base, numerator: num, denominator: den);
        } else {
          throw PriceValidationException(
              'formula temporary has neither formula spec nor percent pair');
        }
        tempId = appliedTemp.id;
        break;
      default:
        throw PriceValidationException('unknown temporary mode');
    }
  } else {
    amount = level.amountRial;
  }

  // D-161: a manual level price whose last write precedes the latest
  // reference-price change needs review. Surfaces on the resolved price so
  // list/details/invoice can render the approved warning.
  if (manualLevelNeedsReview(
    isManual: level.isManual,
    levelWrittenAtUtcUs: level.lastWrittenAtUtcUs,
    latestReferenceWrittenAtUtcUs: latestReferenceWrittenAtUtcUs,
  )) {
    warning = 'قیمت دستی نیازمند بازبینی پس از تغییر قیمت مرجع است';
  }

  return _AmountOutcome(amount, tempId, warning);
}

/// Default-level chain (product-pricing.md «قیمت پیش‌فرض»): folds the four
/// approved sources into the effective default level. [storeDefault] must be
/// non-null after bootstrap; [temporaryDefaults] carries the active
/// default-selection temporaries for the product and the store.
PriceKind resolveDefaultLevel({
  required PriceResolutionRequest request,
  PriceKind? productTemporaryDefault,
  PriceKind? productPermanentDefault,
  PriceKind? storeTemporaryDefault,
  required PriceKind storePermanentDefault,
}) {
  return productTemporaryDefault ??
      productPermanentDefault ??
      storeTemporaryDefault ??
      storePermanentDefault;
}
