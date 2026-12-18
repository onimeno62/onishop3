// Module 3 pricing-engine domain tests (pure Dart, no Flutter).
//
// Covers the execution package's mandatory pricing domain tests: exact
// integer-Rial percentage/formula calculation with D-014 final rounding;
// price-level precedence; customer-group resolution (D-156); combined/type/
// quantity priority; highest eligible threshold applied to all units;
// duplicate/conflict rejection (D-157); temporary formula recalculation vs
// fixed amount (D-158/D-159); snapshot-based restoration semantics inputs;
// review warnings (D-161); zero/negative price and threshold validation
// (D-162).
import 'package:flutter_test/flutter_test.dart';

import 'package:onishop/features/catalog/domain/pricing_engine.dart';
import 'package:onishop/features/catalog/domain/pricing_formula.dart';
import 'package:onishop/features/catalog/domain/rational.dart';

PriceResolutionRequest _request({int qty = 5, String? group}) =>
    PriceResolutionRequest(
      todayJy: 1405,
      todayJm: 5,
      todayJd: 10,
      customerGroupId: group,
      quantityBaseScaled: qty,
    );

Map<PriceKind, LevelAmount> levels({
  required int sale1,
  int? sale2,
  int? sale3,
  bool manual = true,
  int writtenAt = 100,
}) =>
    {
      PriceKind.sale1: LevelAmount(
        priceKind: PriceKind.sale1,
        amountRial: sale1,
        isManual: manual,
        lastWrittenAtUtcUs: writtenAt,
      ),
      if (sale2 != null)
        PriceKind.sale2: LevelAmount(
          priceKind: PriceKind.sale2,
          amountRial: sale2,
          isManual: manual,
          lastWrittenAtUtcUs: writtenAt,
        ),
      if (sale3 != null)
        PriceKind.sale3: LevelAmount(
          priceKind: PriceKind.sale3,
          amountRial: sale3,
          isManual: manual,
          lastWrittenAtUtcUs: writtenAt,
        ),
    };

void main() {
  group('D-014 exact arithmetic', () {
    test('integer Rial arithmetic never produces fractional money', () {
      final price = calculatePercentPrice(
          baseRial: 1234567, numerator: 25, denominator: 100);
      expect(price, 308642); // exact half-up rounding of 308641.75
    });

    test('percent half-up rounding at the final stage only', () {
      // 1000000 * 1/3 = 333333.33… → 333333
      expect(
          calculatePercentPrice(
              baseRial: 1000000, numerator: 1, denominator: 3),
          333333);
      // 2000000 * 1/3 = 666666.67 → 666667
      expect(
          calculatePercentPrice(
              baseRial: 2000000, numerator: 1, denominator: 3),
          666667);
    });

    test('roundToMultiple rounds to the approved nearest multiple', () {
      expect(Rational.fromInt(12500).roundToMultiple(10000), 10000);
      expect(Rational.fromInt(15000).roundToMultiple(10000), 20000);
      expect(Rational.fromInt(99999).roundToMultiple(1000), 100000);
    });

    test('safe formula evaluation without eval (rational literal)', () {
      final formula = PricingFormula.fromJsonSpec(
          '{"kind":"binary","op":"*","left":{"kind":"variable","name":"wac"},'
          '"right":{"kind":"rational","numerator":5,"denominator":4}}');
      final result =
          formula.evaluateToRial(FormulaInputs(wacRial: 80000).toVariables());
      expect(result, 100000); // 80000 × 1.25 exactly (5/4)
    });

    test('formula division by zero is rejected, not computed', () {
      final formula = PricingFormula.fromJsonSpec(
          '{"kind":"binary","op":"/","left":{"kind":"variable","name":"wac"},'
          '"right":{"kind":"number","value":0}}');
      expect(
        () =>
            formula.evaluateToRial(FormulaInputs(wacRial: 10000).toVariables()),
        throwsA(isA<DivisionByZeroException>()),
      );
    });

    test('unknown formula variables are rejected at parse time', () {
      expect(
        () => PricingFormula.fromJsonSpec(
            '{"kind":"variable","name":"evil_eval"}'),
        throwsA(isA<FormulaSpecException>()),
      );
    });

    test('missing formula variable surfaces a clear error', () {
      final formula = PricingFormula.fromJsonSpec(
          '{"kind":"variable","name":"last_purchase"}');
      expect(
        () => formula.evaluateToRial(FormulaInputs().toVariables()),
        throwsA(isA<FormulaEvaluationException>()),
      );
    });

    test('D-108: calculated price with missing WAC reference is null', () {
      final price = calculateSuggestedPrice(
        method: PricingMethod.percent,
        percentBase: PercentBase.weightedAverageCost,
        percentNumerator: 20,
        percentDenominator: 100,
        references: const PricingReferences(),
      );
      expect(price, isNull);
    });

    test('D-108: calculated price remains a suggestion (pure function)', () {
      final price = calculateSuggestedPrice(
        method: PricingMethod.percent,
        percentBase: PercentBase.lastPurchase,
        percentNumerator: 15,
        percentDenominator: 100,
        references: const PricingReferences(lastPurchaseRial: 200000),
      );
      expect(price, 230000); // 200000 × 1.15 (15% profit over the base)
    });
  });

  group('rule precedence (product-pricing.md)', () {
    test('default level resolves when no rule matches', () {
      final resolved = resolvePrice(
        request: _request(group: 'wholesale'),
        rules: const [],
        levels: levels(sale1: 100000, sale2: 90000),
        defaultLevel: PriceKind.sale2,
      );
      expect(resolved.priceKind, PriceKind.sale2);
      expect(resolved.amountRial, 90000);
      expect(resolved.source, 'default');
    });

    test('quantity tier beats the default; highest eligible threshold wins',
        () {
      final resolved = resolvePrice(
        request: _request(qty: 12),
        rules: [
          PricingRule(
              id: 'tier-5',
              priceKind: PriceKind.sale2,
              ruleType: 'quantity_tier',
              minBaseQtyScaled: 5),
          PricingRule(
              id: 'tier-10',
              priceKind: PriceKind.sale3,
              ruleType: 'quantity_tier',
              minBaseQtyScaled: 10),
        ],
        levels: levels(sale1: 100000, sale2: 90000, sale3: 80000),
        defaultLevel: PriceKind.sale1,
      );
      expect(resolved.ruleId, 'tier-10');
      expect(resolved.priceKind, PriceKind.sale3);
      expect(resolved.amountRial, 80000);
      expect(resolved.source, 'rule_quantity');
    });

    test('quantity below the threshold falls back to the default', () {
      final resolved = resolvePrice(
        request: _request(qty: 9),
        rules: [
          PricingRule(
              id: 'tier-10',
              priceKind: PriceKind.sale3,
              ruleType: 'quantity_tier',
              minBaseQtyScaled: 10),
        ],
        levels: levels(sale1: 100000, sale3: 80000),
        defaultLevel: PriceKind.sale1,
      );
      expect(resolved.source, 'default');
    });

    test('customer-group rule (D-156) beats quantity tiers', () {
      final resolved = resolvePrice(
        request: _request(group: 'wholesale', qty: 100),
        rules: [
          PricingRule(
              id: 'tier-10',
              priceKind: PriceKind.sale3,
              ruleType: 'quantity_tier',
              minBaseQtyScaled: 10),
          PricingRule(
              id: 'group-w',
              priceKind: PriceKind.sale2,
              ruleType: 'customer_group',
              customerGroupId: 'wholesale'),
        ],
        levels: levels(sale1: 100000, sale2: 90000, sale3: 80000),
        defaultLevel: PriceKind.sale1,
      );
      expect(resolved.ruleId, 'group-w');
      expect(resolved.priceKind, PriceKind.sale2);
      expect(resolved.source, 'rule_group');
    });

    test('combined rule beats group and tier rules', () {
      final resolved = resolvePrice(
        request: _request(group: 'wholesale', qty: 50),
        rules: [
          PricingRule(
              id: 'tier-10',
              priceKind: PriceKind.sale3,
              ruleType: 'quantity_tier',
              minBaseQtyScaled: 10),
          PricingRule(
              id: 'group-w',
              priceKind: PriceKind.sale2,
              ruleType: 'customer_group',
              customerGroupId: 'wholesale'),
          PricingRule(
              id: 'combo-w50',
              priceKind: PriceKind.sale3,
              ruleType: 'combined',
              customerGroupId: 'wholesale',
              minBaseQtyScaled: 50),
        ],
        levels: levels(sale1: 100000, sale2: 90000, sale3: 80000),
        defaultLevel: PriceKind.sale1,
      );
      expect(resolved.ruleId, 'combo-w50');
      expect(resolved.source, 'rule_combined');
    });

    test('highest eligible combined threshold applies to all units', () {
      final resolved = resolvePrice(
        request: _request(group: 'wholesale', qty: 60),
        rules: [
          PricingRule(
              id: 'combo-w20',
              priceKind: PriceKind.sale2,
              ruleType: 'combined',
              customerGroupId: 'wholesale',
              minBaseQtyScaled: 20),
          PricingRule(
              id: 'combo-w50',
              priceKind: PriceKind.sale3,
              ruleType: 'combined',
              customerGroupId: 'wholesale',
              minBaseQtyScaled: 50),
        ],
        levels: levels(sale1: 100000, sale2: 90000, sale3: 80000),
        defaultLevel: PriceKind.sale1,
      );
      expect(resolved.ruleId, 'combo-w50');
      expect(resolved.amountRial, 80000);
    });

    test('D-157: two matching group rules are a hard conflict', () {
      expect(
        () => resolvePrice(
          request: _request(group: 'wholesale'),
          rules: [
            PricingRule(
                id: 'g1',
                priceKind: PriceKind.sale1,
                ruleType: 'customer_group',
                customerGroupId: 'wholesale'),
            PricingRule(
                id: 'g2',
                priceKind: PriceKind.sale2,
                ruleType: 'customer_group',
                customerGroupId: 'wholesale'),
          ],
          levels: levels(sale1: 100000, sale2: 90000),
          defaultLevel: PriceKind.sale1,
        ),
        throwsA(isA<PricingConflictException>()),
      );
    });

    test(
        'D-157: a tie between combined rules with the same threshold conflicts',
        () {
      expect(
        () => resolvePrice(
          request: _request(group: 'wholesale', qty: 50),
          rules: [
            PricingRule(
                id: 'c1',
                priceKind: PriceKind.sale2,
                ruleType: 'combined',
                customerGroupId: 'wholesale',
                minBaseQtyScaled: 50),
            PricingRule(
                id: 'c2',
                priceKind: PriceKind.sale3,
                ruleType: 'combined',
                customerGroupId: 'wholesale',
                minBaseQtyScaled: 50),
          ],
          levels: levels(sale1: 100000, sale2: 90000, sale3: 80000),
          defaultLevel: PriceKind.sale1,
        ),
        throwsA(isA<PricingConflictException>()),
      );
    });

    test('D-157: duplicate same-condition rules are detected for rejection',
        () {
      final duplicates = findDuplicateCondition([
        PricingRule(
            id: 'a',
            priceKind: PriceKind.sale1,
            ruleType: 'customer_group',
            customerGroupId: 'w'),
        PricingRule(
            id: 'b',
            priceKind: PriceKind.sale2,
            ruleType: 'customer_group',
            customerGroupId: 'w'),
      ]);
      expect(duplicates, 'a and b');
      expect(
        findDuplicateCondition([
          PricingRule(
              id: 'a',
              priceKind: PriceKind.sale1,
              ruleType: 'customer_group',
              customerGroupId: 'w'),
          PricingRule(
              id: 'b',
              priceKind: PriceKind.sale1,
              ruleType: 'quantity_tier',
              minBaseQtyScaled: 5),
        ]),
        isNull,
      );
    });
  });

  group('D-162 validation', () {
    test('zero and negative sale prices are invalid', () {
      expect(() => validateSalePriceRial(0),
          throwsA(isA<PriceValidationException>()));
      expect(() => validateSalePriceRial(-1),
          throwsA(isA<PriceValidationException>()));
      validateSalePriceRial(1);
    });

    test('thresholds must be positive, ascending and unique', () {
      expect(validateThresholdsAscending([5, 10, 20]), [5, 10, 20]);
      expect(() => validateThresholdsAscending([0]),
          throwsA(isA<PriceValidationException>()));
      expect(() => validateThresholdsAscending([-5]),
          throwsA(isA<PriceValidationException>()));
      expect(() => validateThresholdsAscending([10, 10]),
          throwsA(isA<PriceValidationException>()));
    });
  });

  group('temporary prices (D-158/D-159)', () {
    test('D-158: formula temporary recalculates from the current reference',
        () {
      final temp = TemporaryPrice(
        id: 'temp-f',
        target: 'level_amount',
        mode: 'formula',
        priceKind: PriceKind.sale1,
        startJy: 1405,
        startJm: 5,
        startJd: 1,
        endJy: 1405,
        endJm: 5,
        endJd: 31,
        createdAtUtcUs: 100,
        percentNumerator: 20,
        percentDenominator: 100,
      );
      final resolved = resolvePrice(
        request: _request(),
        rules: const [],
        levels: levels(sale1: 100000),
        defaultLevel: PriceKind.sale1,
        activeLevelTemps: [temp],
        references: const PricingReferences(weightedAverageCostRial: 50000),
      );
      expect(resolved.amountRial, 60000); // 20% profit over the CURRENT wac
      expect(resolved.temporaryId, 'temp-f');
    });

    test('D-158: a changed reference flows into the recalculation', () {
      final temp = TemporaryPrice(
        id: 'temp-f',
        target: 'level_amount',
        mode: 'formula',
        priceKind: PriceKind.sale1,
        startJy: 1405,
        startJm: 5,
        startJd: 1,
        endJy: 1405,
        endJm: 5,
        endJd: 31,
        createdAtUtcUs: 100,
        percentNumerator: 20,
        percentDenominator: 100,
      );
      final before = resolvePrice(
        request: _request(),
        rules: const [],
        levels: levels(sale1: 100000),
        defaultLevel: PriceKind.sale1,
        activeLevelTemps: [temp],
        references: const PricingReferences(weightedAverageCostRial: 50000),
      );
      final after = resolvePrice(
        request: _request(),
        rules: const [],
        levels: levels(sale1: 100000),
        defaultLevel: PriceKind.sale1,
        activeLevelTemps: [temp],
        references: const PricingReferences(weightedAverageCostRial: 60000),
      );
      expect(before.amountRial, 60000);
      expect(after.amountRial, 72000); // recalculated per the same formula
    });

    test('D-159: fixed temporary keeps its amount through the period', () {
      final temp = TemporaryPrice(
        id: 'temp-x',
        target: 'level_amount',
        mode: 'fixed',
        priceKind: PriceKind.sale1,
        startJy: 1405,
        startJm: 5,
        startJd: 1,
        endJy: 1405,
        endJm: 5,
        endJd: 31,
        createdAtUtcUs: 100,
        amountRial: 75000,
      );
      final before = resolvePrice(
        request: _request(),
        rules: const [],
        levels: levels(sale1: 100000),
        defaultLevel: PriceKind.sale1,
        activeLevelTemps: [temp],
        references: const PricingReferences(weightedAverageCostRial: 50000),
        latestReferenceWrittenAtUtcUs: 50, // reference older than the temp
      );
      final after = resolvePrice(
        request: _request(),
        rules: const [],
        levels: levels(sale1: 100000),
        defaultLevel: PriceKind.sale1,
        activeLevelTemps: [temp],
        references: const PricingReferences(weightedAverageCostRial: 90000),
        latestReferenceWrittenAtUtcUs: 200, // changed AFTER the temp started
      );
      expect(before.amountRial, 75000);
      expect(before.hasWarning, false);
      expect(after.amountRial, 75000); // fixed amount never auto-recalculates
      expect(
          after.hasWarning, true); // D-159 review warning on reference change
    });

    test('a temporary outside its period does not apply', () {
      final temp = TemporaryPrice(
        id: 'temp-old',
        target: 'level_amount',
        mode: 'fixed',
        priceKind: PriceKind.sale1,
        startJy: 1405,
        startJm: 1,
        startJd: 1,
        endJy: 1405,
        endJm: 1,
        endJd: 31,
        createdAtUtcUs: 100,
        amountRial: 75000,
      );
      final resolved = resolvePrice(
        request: _request(), // today = 1405/05/10
        rules: const [],
        levels: levels(sale1: 100000),
        defaultLevel: PriceKind.sale1,
        activeLevelTemps: [temp],
      );
      expect(resolved.temporaryId, isNull);
      expect(resolved.amountRial, 100000);
    });

    test('overlapping active temporaries on one level are a conflict', () {
      final a = TemporaryPrice(
        id: 't1',
        target: 'level_amount',
        mode: 'fixed',
        priceKind: PriceKind.sale1,
        startJy: 1405,
        startJm: 5,
        startJd: 1,
        endJy: 1405,
        endJm: 5,
        endJd: 20,
        createdAtUtcUs: 100,
        amountRial: 70000,
      );
      final b = TemporaryPrice(
        id: 't2',
        target: 'level_amount',
        mode: 'fixed',
        priceKind: PriceKind.sale1,
        startJy: 1405,
        startJm: 5,
        startJd: 5,
        endJy: 1405,
        endJm: 5,
        endJd: 31,
        createdAtUtcUs: 110,
        amountRial: 80000,
      );
      expect(
        () => resolvePrice(
          request: _request(),
          rules: const [],
          levels: levels(sale1: 100000),
          defaultLevel: PriceKind.sale1,
          activeLevelTemps: [a, b],
        ),
        throwsA(isA<PricingConflictException>()),
      );
    });

    test('default-level temporary switches the effective default', () {
      final temp = TemporaryPrice(
        id: 'temp-d',
        target: 'default_level',
        mode: 'fixed',
        tempDefaultPriceKind: PriceKind.sale3,
        startJy: 1405,
        startJm: 5,
        startJd: 1,
        endJy: 1405,
        endJm: 5,
        endJd: 31,
        createdAtUtcUs: 100,
      );
      final resolved = resolvePrice(
        request: _request(),
        rules: const [],
        levels: levels(sale1: 100000, sale3: 80000),
        defaultLevel: PriceKind.sale1,
        activeDefaultTemps: [temp],
      );
      expect(resolved.priceKind, PriceKind.sale3);
      expect(resolved.source, 'temporary_default');
    });
  });

  group('D-161 review warnings', () {
    test('manual price older than the reference change needs review', () {
      final resolved = resolvePrice(
        request: _request(),
        rules: const [],
        levels: levels(sale1: 100000, writtenAt: 100),
        defaultLevel: PriceKind.sale1,
        latestReferenceWrittenAtUtcUs: 200,
      );
      expect(resolved.hasWarning, true);
    });

    test('a fresh manual price write clears the warning (acknowledgment)', () {
      final resolved = resolvePrice(
        request: _request(),
        rules: const [],
        levels: levels(sale1: 100000, writtenAt: 300),
        defaultLevel: PriceKind.sale1,
        latestReferenceWrittenAtUtcUs: 200,
      );
      expect(resolved.hasWarning, false);
    });

    test('no warning without a reference price', () {
      final resolved = resolvePrice(
        request: _request(),
        rules: const [],
        levels: levels(sale1: 100000, writtenAt: 100),
        defaultLevel: PriceKind.sale1,
      );
      expect(resolved.hasWarning, false);
    });

    test('calculated levels never carry the manual-review warning', () {
      final resolved = resolvePrice(
        request: _request(),
        rules: const [],
        levels: levels(sale1: 100000, manual: false, writtenAt: 100),
        defaultLevel: PriceKind.sale1,
        latestReferenceWrittenAtUtcUs: 200,
      );
      expect(resolved.hasWarning, false);
    });
  });

  group('default chain (product-pricing.md «قیمت پیش‌فرض»)', () {
    test('product temporary > product permanent > store temp > store default',
        () {
      expect(
        resolveDefaultLevel(
          request: _request(),
          productTemporaryDefault: PriceKind.sale3,
          productPermanentDefault: PriceKind.sale2,
          storeTemporaryDefault: PriceKind.sale2,
          storePermanentDefault: PriceKind.sale1,
        ),
        PriceKind.sale3,
      );
      expect(
        resolveDefaultLevel(
          request: _request(),
          productPermanentDefault: PriceKind.sale2,
          storeTemporaryDefault: PriceKind.sale3,
          storePermanentDefault: PriceKind.sale1,
        ),
        PriceKind.sale2,
      );
      expect(
        resolveDefaultLevel(
          request: _request(),
          storeTemporaryDefault: PriceKind.sale3,
          storePermanentDefault: PriceKind.sale1,
        ),
        PriceKind.sale3,
      );
      expect(
        resolveDefaultLevel(
          request: _request(),
          storePermanentDefault: PriceKind.sale1,
        ),
        PriceKind.sale1,
      );
    });
  });

  group('resolved amount guards', () {
    test('a zero level cannot resolve as a sellable price (D-162)', () {
      expect(
        () => resolvePrice(
          request: _request(),
          rules: const [],
          levels: levels(sale1: 0),
          defaultLevel: PriceKind.sale1,
        ),
        throwsA(isA<PriceValidationException>()),
      );
    });
  });

  group('unset vs zero (D-162 audit separation)', () {
    test('an unset level resolves to the needs-price state, not an error', () {
      final state = resolvePriceState(
        request: _request(),
        rules: const [],
        levels: const <PriceKind, LevelAmount>{},
        defaultLevel: PriceKind.sale1,
      );
      expect(state, isA<UnsetPriceResolution>());
      expect((state as UnsetPriceResolution).priceKind, PriceKind.sale1);
    });

    test('resolvePriceState returns the priced resolution when a price exists',
        () {
      final state = resolvePriceState(
        request: _request(),
        rules: const [],
        levels: levels(sale1: 100000),
        defaultLevel: PriceKind.sale1,
      );
      expect(state, isA<PricedResolution>());
      expect((state as PricedResolution).price.amountRial, 100000);
    });

    test('resolvePrice throws the typed PriceNotSetException for unset levels',
        () {
      expect(
        () => resolvePrice(
          request: _request(),
          rules: const [],
          levels: const <PriceKind, LevelAmount>{},
          defaultLevel: PriceKind.sale1,
        ),
        throwsA(isA<PriceNotSetException>()),
      );
    });

    test('a stored zero amount stays a D-162 validation failure, never unset',
        () {
      // unset (absence) and zero (a stored amount of 0) are distinct states;
      // only absence is the approved «نیازمند تعیین قیمت» representation.
      expect(
        () => resolvePriceState(
          request: _request(),
          rules: const [],
          levels: levels(sale1: 0),
          defaultLevel: PriceKind.sale1,
        ),
        throwsA(isA<PriceValidationException>()),
      );
    });
  });

  group('D-161 shared review helper', () {
    test('a manual stale level needs review; a fresh write clears it', () {
      expect(
        manualLevelNeedsReview(
            isManual: true,
            levelWrittenAtUtcUs: 100,
            latestReferenceWrittenAtUtcUs: 200),
        true,
      );
      expect(
        manualLevelNeedsReview(
            isManual: true,
            levelWrittenAtUtcUs: 300,
            latestReferenceWrittenAtUtcUs: 200),
        false,
      );
    });

    test('calculated levels and missing inputs never warn', () {
      expect(
        manualLevelNeedsReview(
            isManual: false,
            levelWrittenAtUtcUs: 100,
            latestReferenceWrittenAtUtcUs: 200),
        false,
      );
      expect(
        manualLevelNeedsReview(
            isManual: true,
            levelWrittenAtUtcUs: 100,
            latestReferenceWrittenAtUtcUs: null),
        false,
      );
      expect(
        manualLevelNeedsReview(
            isManual: true,
            levelWrittenAtUtcUs: null,
            latestReferenceWrittenAtUtcUs: 200),
        false,
      );
    });
  });

  group('Stage 1 formula boundary (calculations.md, audit F-6)', () {
    test('cross-level variables evaluate only from supplied level values', () {
      final formula = PricingFormula.fromJsonSpec(
          '{"kind":"binary","op":"*","left":{"kind":"variable","name":"sale_2"},'
          '"right":{"kind":"rational","numerator":11,"denominator":10}}');
      // without the other level's amount the reference is a hard error —
      // never a fabricated zero
      expect(
        () =>
            formula.evaluateToRial(FormulaInputs(wacRial: 50000).toVariables()),
        throwsA(isA<FormulaEvaluationException>()),
      );
      // with the supplied level amount the exact suggestion computes
      final variables = FormulaInputs(wacRial: 50000).toVariables()
        ..addAll({'sale_2': Rational.fromInt(90000)});
      expect(formula.evaluateToRial(variables), 99000);
    });

    test('sale_3 can never be referenced by a Stage 1 formula', () {
      expect(
        () =>
            PricingFormula.fromJsonSpec('{"kind":"variable","name":"sale_3"}'),
        throwsA(isA<FormulaSpecException>()),
      );
    });
  });
}
