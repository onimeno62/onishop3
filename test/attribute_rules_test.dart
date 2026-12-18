// Module 3 attribute rules tests (pure Dart): D-164 typed validation and
// D-163 category-move compatibility planning.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:onishop/core/date_time/persian_date.dart';
import 'package:onishop/features/catalog/domain/attribute_rules.dart';

AttributeDefinitionView _def(
  String id,
  AttributeValueType type, {
  bool required = false,
  int? min,
  int? max,
  String key = 'attr',
}) =>
    AttributeDefinitionView(
      id: id,
      categoryId: 'cat',
      key: key,
      label: 'ویژگی $id',
      valueType: type,
      selectionMode: 'single',
      isRequired: required,
      numberMin: min,
      numberMax: max,
      isActive: true,
    );

void main() {
  group('D-164 text validation', () {
    test('trims leading/trailing whitespace', () {
      final value =
          validateTextValue(_def('t', AttributeValueType.text), '  متن  ');
      expect(value.text, 'متن');
    });

    test('empty value rejected for a required attribute', () {
      expect(
        () => validateTextValue(
            _def('t', AttributeValueType.text, required: true), '   '),
        throwsA(isA<AttributeValidationException>()),
      );
    });

    test('empty value allowed for an optional attribute', () {
      final value = validateTextValue(_def('t', AttributeValueType.text), null);
      expect(value.text, '');
    });
  });

  group('D-164 number validation', () {
    test('bounds applied ONLY when configured (no invented limits)', () {
      final unbounded = _def('n', AttributeValueType.number);
      expect(
          (validateNumberValue(unbounded, -999999) as NumberAttributeValue)
              .scaled,
          -999999);
      final bounded = _def('n', AttributeValueType.number, min: 0, max: 100);
      expect((validateNumberValue(bounded, 100) as NumberAttributeValue).scaled,
          100);
      expect(
        () => validateNumberValue(bounded, 101),
        throwsA(isA<AttributeValidationException>()),
      );
      expect(
        () => validateNumberValue(bounded, -1),
        throwsA(isA<AttributeValidationException>()),
      );
    });

    test('required number without a value is rejected', () {
      expect(
        () => validateNumberValue(
            _def('n', AttributeValueType.number, required: true), null),
        throwsA(isA<AttributeValidationException>()),
      );
    });
  });

  group('D-164 select validation', () {
    final definition = _def('s', AttributeValueType.select);
    final options = [
      AttributeOptionView(
          id: 'o1', definitionId: 's', value: 'قرمز', isActive: true),
      AttributeOptionView(
          id: 'o2', definitionId: 's', value: 'آبی', isActive: false),
    ];

    test('active option accepted', () {
      final value = validateSelectValue(definition, 'o1',
          options: options, isHistoricalRead: false);
      expect(value.optionId, 'o1');
    });

    test('inactive option rejected for NEW values', () {
      expect(
        () => validateSelectValue(definition, 'o2',
            options: options, isHistoricalRead: false),
        throwsA(isA<AttributeValidationException>()),
      );
    });

    test('historical reads keep disabled-option values intact (no corruption)',
        () {
      final value = validateSelectValue(definition, 'o2',
          options: options, isHistoricalRead: true);
      expect(value.optionId, 'o2');
    });

    test('option from another definition is rejected', () {
      final other = [
        AttributeOptionView(
            id: 'x1', definitionId: 'other', value: 'x', isActive: true)
      ];
      expect(
        () => validateSelectValue(definition, 'x1',
            options: other, isHistoricalRead: false),
        throwsA(isA<AttributeValidationException>()),
      );
    });

    test('required select without an option is rejected', () {
      expect(
        () => validateSelectValue(
            _def('s', AttributeValueType.select, required: true), null,
            options: options, isHistoricalRead: false),
        throwsA(isA<AttributeValidationException>()),
      );
    });
  });

  group('D-164 date validation', () {
    test('a real Jalali date passes (leap-year Esfand 30 accepted)', () {
      // 1403 is a leap Jalali year: Esfand has 30 days
      final value =
          validateDateValue(_def('d', AttributeValueType.date), 1403, 12, 30);
      expect(value.date.year, 1403);
    });

    test('an impossible date is rejected through the approved calendar', () {
      expect(
        () =>
            validateDateValue(_def('d', AttributeValueType.date), 1404, 12, 30),
        throwsA(isA<Exception>()),
      );
      expect(
        () =>
            validateDateValue(_def('d', AttributeValueType.date), 1405, 13, 1),
        throwsA(isA<Exception>()),
      );
    });

    test('an incomplete date is rejected, never parsed from free text', () {
      expect(
        () => validateDateValue(
            _def('d', AttributeValueType.date), 1405, 5, null),
        throwsA(isA<AttributeValidationException>()),
      );
    });
  });

  group('D-164 option-list rules', () {
    test('duplicate options are rejected, not silently merged', () {
      expect(
        () => validateOptionValues(['قرمز', 'آبی', 'قرمز']),
        throwsA(isA<AttributeValidationException>()),
      );
    });

    test('empty option values are rejected', () {
      expect(
        () => validateOptionValues(['قرمز', '  ']),
        throwsA(isA<AttributeValidationException>()),
      );
    });

    test('a valid distinct list passes', () {
      validateOptionValues(['قرمز', 'آبی', 'سبز']);
    });
  });

  group('D-163 category-move plan', () {
    test('compatible values are kept with the same key and type', () {
      final sourceDefs = [
        EffectiveDefinition(
            definition: _def('d1', AttributeValueType.text, key: 'brand'),
            origin: AttributeOrigin.own),
      ];
      final destinationDefs = [
        EffectiveDefinition(
            definition: _def('d2', AttributeValueType.text, key: 'brand'),
            origin: AttributeOrigin.own),
      ];
      final plan = buildCategoryMovePlan(
        sourceCategoryId: 'cat-a',
        destinationCategoryId: 'cat-b',
        sourceDefinitions: sourceDefs,
        destinationDefinitions: destinationDefs,
        currentValues: [
          ProductAttributeValueView(
            definitionId: 'd1',
            valueJson: 'text=فلزی',
            optionId: null,
            optionValue: null,
            valueText: 'فلزی',
            scaledNumber: null,
            dateJy: null,
            dateJm: null,
            dateJd: null,
            isLegacy: false,
          ),
        ],
        destinationOptions: const [],
      );
      expect(plan.items, hasLength(1));
      expect(plan.items.first, isA<KeepCompatibleItem>());
      expect((plan.items.first as KeepCompatibleItem).destinationDefinitionId,
          'd2');
      expect(plan.hasIncompatibleValues, false);
      expect(plan.isFullyResolved, true);
    });

    test('incompatible values need an explicit decision before applying', () {
      final sourceDefs = [
        EffectiveDefinition(
            definition: _def('d1', AttributeValueType.number, key: 'weight'),
            origin: AttributeOrigin.own),
      ];
      final destinationDefs = [
        EffectiveDefinition(
            definition: _def('d9', AttributeValueType.text, key: 'brand'),
            origin: AttributeOrigin.own),
      ];
      final plan = buildCategoryMovePlan(
        sourceCategoryId: 'cat-a',
        destinationCategoryId: 'cat-b',
        sourceDefinitions: sourceDefs,
        destinationDefinitions: destinationDefs,
        currentValues: [
          ProductAttributeValueView(
            definitionId: 'd1',
            valueJson: 'number=500',
            optionId: null,
            optionValue: null,
            valueText: null,
            scaledNumber: 500,
            dateJy: null,
            dateJm: null,
            dateJd: null,
            isLegacy: false,
          ),
        ],
        destinationOptions: const [],
      );
      expect(plan.hasIncompatibleValues, true);
      expect(plan.isFullyResolved, false);
      final item = plan.items.first as IncompatibleItem;
      expect(item.chosenResolution, isNull);
      final resolved = item.withResolution(IncompatibleResolution.keepAsLegacy);
      expect(resolved.isResolved, true);
    });

    test('select values keep only when the option value exists at destination',
        () {
      final sourceDefs = [
        EffectiveDefinition(
            definition: _def('d1', AttributeValueType.select, key: 'color'),
            origin: AttributeOrigin.own),
      ];
      final destinationDefs = [
        EffectiveDefinition(
            definition: _def('d2', AttributeValueType.select, key: 'color'),
            origin: AttributeOrigin.own),
      ];
      final destinationOptions = [
        AttributeOptionView(
            id: 'o-new', definitionId: 'd2', value: 'قرمز', isActive: true),
      ];
      final plan = buildCategoryMovePlan(
        sourceCategoryId: 'cat-a',
        destinationCategoryId: 'cat-b',
        sourceDefinitions: sourceDefs,
        destinationDefinitions: destinationDefs,
        currentValues: [
          ProductAttributeValueView(
            definitionId: 'd1',
            valueJson: 'option=قرمز',
            optionId: 'o-old',
            optionValue: 'قرمز',
            valueText: null,
            scaledNumber: null,
            dateJy: null,
            dateJm: null,
            dateJd: null,
            isLegacy: false,
          ),
        ],
        destinationOptions: destinationOptions,
      );
      expect(plan.items.first, isA<KeepCompatibleItem>());
    });

    test('legacy values are frozen: they never participate in a move', () {
      final sourceDefs = [
        EffectiveDefinition(
            definition: _def('d1', AttributeValueType.text, key: 'brand'),
            origin: AttributeOrigin.own),
      ];
      final plan = buildCategoryMovePlan(
        sourceCategoryId: 'cat-a',
        destinationCategoryId: 'cat-b',
        sourceDefinitions: sourceDefs,
        destinationDefinitions: const [],
        currentValues: [
          ProductAttributeValueView(
            definitionId: 'd1',
            valueJson: 'text=قدیمی',
            optionId: null,
            optionValue: null,
            valueText: 'قدیمی',
            scaledNumber: null,
            dateJy: null,
            dateJm: null,
            dateJd: null,
            isLegacy: true,
          ),
        ],
        destinationOptions: const [],
      );
      expect(plan.items, isEmpty);
    });
  });

  group('PersianDate tuple semantics', () {
    test('Jalali tuple ordering matches the SQL tuple comparison', () {
      final a = PersianDate(1405, 1, 15);
      final b = PersianDate(1405, 2, 1);
      expect(a.isBeforeOrEqual(b), true);
      expect(b.isBeforeOrEqual(a), false);
    });
  });

  group('B-06 zero vs empty (audit round 2)', () {
    test('zero is a real value, never an absence', () {
      final value =
          validateNumberValue(_def('n', AttributeValueType.number), 0);
      expect(value, isA<NumberAttributeValue>());
      expect((value as NumberAttributeValue).scaled, 0);
      expect(isAttributeValueEmpty(value), false);
    });

    test('zero passes when the explicit bounds include it', () {
      final bounded = _def('n', AttributeValueType.number, min: 0, max: 100);
      final value = validateNumberValue(bounded, 0) as NumberAttributeValue;
      expect(value.scaled, 0);
      expect(isAttributeValueEmpty(value), false);
    });

    test('zero still violates an explicit minimum (D-164 bounds unchanged)',
        () {
      final bounded = _def('n', AttributeValueType.number, min: 5, max: 100);
      expect(() => validateNumberValue(bounded, 0),
          throwsA(isA<AttributeValidationException>()));
    });

    test('absent optional number is the EMPTY state, distinct from zero', () {
      final value =
          validateNumberValue(_def('n', AttributeValueType.number), null);
      expect(value, isA<EmptyAttributeValue>());
      expect(value, isNot(isA<NumberAttributeValue>()));
      expect(isAttributeValueEmpty(value), true);
    });

    test('absent required number stays rejected (D-164 unchanged)', () {
      expect(
        () => validateNumberValue(
            _def('n', AttributeValueType.number, required: true), null),
        throwsA(isA<AttributeValidationException>()),
      );
    });

    test('emptied TEXT is still empty; select and date values never are', () {
      expect(isAttributeValueEmpty(const TextAttributeValue('')), true);
      expect(isAttributeValueEmpty(const TextAttributeValue('متن')), false);
      expect(isAttributeValueEmpty(const SelectAttributeValue('o1')), false);
      expect(
        isAttributeValueEmpty(DateAttributeValue(PersianDate(1404, 5, 10))),
        false,
      );
    });
  });

  group('B-07 unified before/after JSON contract', () {
    test('text value shape', () {
      expect(
        attributeValueHistoryJson(const TextAttributeValue('متن')),
        {'kind': 'text', 'text': 'متن'},
      );
    });

    test('number zero is recorded as a value, never as empty', () {
      expect(
        attributeValueHistoryJson(const NumberAttributeValue(0)),
        {'kind': 'number', 'number': 0},
      );
    });

    test('select records BOTH the option id and the display value', () {
      final option = AttributeOptionView(
          id: 'o1', definitionId: 's', value: 'قرمز', isActive: true);
      expect(
        attributeValueHistoryJson(
          const SelectAttributeValue('o1'),
          option: option,
        ),
        {
          'kind': 'select',
          'option': {'id': 'o1', 'value': 'قرمز'},
        },
      );
    });

    test('date shape', () {
      expect(
        attributeValueHistoryJson(DateAttributeValue(PersianDate(1404, 5, 10))),
        {'kind': 'date', 'date': '1404/5/10'},
      );
    });

    test('absent value is the explicit empty state', () {
      expect(attributeValueHistoryJson(null), {'kind': 'empty'});
      expect(
        attributeValueHistoryJson(const EmptyAttributeValue()),
        {'kind': 'empty'},
      );
    });

    test('stored-row shapes mirror the value shapes exactly', () {
      expect(
        attributeRowHistoryJson({
          'option_id': 'o1',
          'option_value': 'قرمز',
          'value_text': null,
          'value_integer': null,
          'value_jy': null,
        }),
        {
          'kind': 'select',
          'option': {'id': 'o1', 'value': 'قرمز'},
        },
      );
      expect(
        attributeRowHistoryJson({'value_text': 'متن'}),
        {'kind': 'text', 'text': 'متن'},
      );
      expect(
        attributeRowHistoryJson({'value_integer': 0}),
        {'kind': 'number', 'number': 0},
      );
      expect(
        attributeRowHistoryJson(
            {'value_jy': 1404, 'value_jm': 5, 'value_jd': 10}),
        {'kind': 'date', 'date': '1404/5/10'},
      );
      expect(attributeRowHistoryJson({}), {'kind': 'empty'});
    });

    test('JSON round-trip decodes to the exact same structure', () {
      final encoded =
          jsonEncode(attributeValueHistoryJson(const NumberAttributeValue(0)));
      expect(jsonDecode(encoded), {'kind': 'number', 'number': 0});
      final encodedSelect = jsonEncode(
        attributeValueHistoryJson(
          const SelectAttributeValue('o1'),
          option: AttributeOptionView(
              id: 'o1', definitionId: 's', value: 'قرمز', isActive: true),
        ),
      );
      expect(jsonDecode(encodedSelect), {
        'kind': 'select',
        'option': {'id': 'o1', 'value': 'قرمز'},
      });
    });
  });
}
