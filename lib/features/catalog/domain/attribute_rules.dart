// Typed attribute-value validation (D-164) and category-move compatibility
// planning (D-163) — pure Dart domain logic, no Flutter imports.
//
// D-164 (category doc §7-2 / decisions.md D-164):
//   - text: trim leading/trailing whitespace; empty value rejected for a
//     required attribute.
//   - number: must be a valid integer; min/max enforced ONLY when explicitly
//     configured on that definition; no invented default bounds.
//   - select: option must be a non-empty unique option of the same definition;
//     NEW values may only use ACTIVE options; disabling an option never
//     corrupts historical values.
//   - date: a valid calendar date through the approved Jalali calendar.
// Validation has a single domain reference; the UI only renders the error.
library;

import '../../../core/database/db_exception.dart';
import '../../../core/date_time/persian_date.dart';

/// Attribute value types (migration 0021 attribute_definitions.value_type).
enum AttributeValueType { text, number, select, date }

extension AttributeValueTypeKey on AttributeValueType {
  String get key => switch (this) {
        AttributeValueType.text => 'text',
        AttributeValueType.number => 'number',
        AttributeValueType.select => 'select',
        AttributeValueType.date => 'date',
      };

  static AttributeValueType fromKey(String key) => switch (key) {
        'text' => AttributeValueType.text,
        'number' => AttributeValueType.number,
        'select' => AttributeValueType.select,
        'date' => AttributeValueType.date,
        _ => throw ArgumentError.value(key, 'key', 'unknown value type'),
      };
}

/// One attribute definition as supplied by the application layer.
class AttributeDefinitionView {
  const AttributeDefinitionView({
    required this.id,
    required this.categoryId,
    required this.key,
    required this.label,
    required this.valueType,
    required this.selectionMode,
    required this.isRequired,
    this.numberMin,
    this.numberMax,
    required this.isActive,
  });

  final String id;
  final String categoryId;
  final String key;
  final String label;
  final AttributeValueType valueType;
  final String selectionMode; // 'single' | 'multi'
  final bool isRequired;

  /// Optional configured numeric bounds (D-164: applied only when explicitly
  /// defined; values are scaled integers at the product's precision).
  final int? numberMin;
  final int? numberMax;
  final bool isActive;
}

/// One select option as supplied by the application layer.
class AttributeOptionView {
  const AttributeOptionView({
    required this.id,
    required this.definitionId,
    required this.value,
    required this.isActive,
  });

  final String id;
  final String definitionId;
  final String value;
  final bool isActive;
}

/// The validated, typed attribute value ready for persistence.
sealed class AttributeValue {
  const AttributeValue();
}

class TextAttributeValue extends AttributeValue {
  const TextAttributeValue(this.text);
  final String text;
}

class NumberAttributeValue extends AttributeValue {
  const NumberAttributeValue(this.scaled);
  final int scaled;
}

/// The explicit EMPTY state (audit B-06): no value at all. This is a
/// DIFFERENT state from a real zero — zero is a valid number value (D-164:
/// bounds apply only when explicitly configured, and nothing invents a
/// non-zero default), while empty means the attribute has no value.
class EmptyAttributeValue extends AttributeValue {
  const EmptyAttributeValue();
}

/// B-06: ONLY the explicit empty state (and an emptied TEXT) is empty. A
/// stored zero is a value, never an absence — a required numeric attribute
/// may hold 0 and an optional numeric 0 is persisted, not dropped.
bool isAttributeValueEmpty(AttributeValue value) => switch (value) {
      EmptyAttributeValue() => true,
      TextAttributeValue(:final text) => text.isEmpty,
      NumberAttributeValue() => false, // zero is a real value (audit B-06)
      SelectAttributeValue() => false,
      DateAttributeValue() => false,
    };

class SelectAttributeValue extends AttributeValue {
  const SelectAttributeValue(this.optionId);
  final String optionId;
}

class DateAttributeValue extends AttributeValue {
  const DateAttributeValue(this.date);
  final PersianDate date;
}

/// Raw unvalidated value payload from the UI (one field per value type).
class RawAttributeValue {
  const RawAttributeValue({
    this.text,
    this.scaledNumber,
    this.optionId,
    this.dateJy,
    this.dateJm,
    this.dateJd,
  });
  final String? text;
  final int? scaledNumber;
  final String? optionId;
  final int? dateJy;
  final int? dateJm;
  final int? dateJd;

  /// Compact serialized form for event logs (before/after audit trails).
  Map<String, Object?> toJson() => {
        if (text != null) 'text': text,
        if (scaledNumber != null) 'number': scaledNumber,
        if (optionId != null) 'option': optionId,
        if (dateJy != null) 'date': '$dateJy/$dateJm/$dateJd',
      };
}

/// Validation failure with the exact domain reason (the UI shows the message;
/// it never invents its own rules). Extends the approved domain-rejection
/// taxonomy so transactional use cases return a typed failure.
class AttributeValidationException extends OperationRejectedException {
  const AttributeValidationException(super.message);
}

/// B-07 — the ONE canonical before/after JSON contract for attribute-value
/// history events (D-141 history tab, D-163 migration decisions). Every
/// event kind (`set`, `changed`, `removed`, `mapped`, `kept_legacy`,
/// `removed_from_active`) records its old/new value in exactly this shape,
/// so before/after values are mechanically comparable and the history tab
/// renders consistently.
///
///   text   -> `{'kind':'text',   'text': <trimmed text>}`
///   number -> `{'kind':'number', 'number': <scaled integer>}`  (0 is a value)
///   select -> `{'kind':'select', 'option': {'id': …, 'value': …}}`
///   date   -> `{'kind':'date',   'date': 'jy/jm/jd'}`
///   empty  -> `{'kind':'empty'}`
///
/// Select values record BOTH the option id AND its display value, with the
/// same shape on the old and the new side. A missing value is the explicit
/// empty state — never a zero and never a differently-shaped object.
const Map<String, Object?> emptyAttributeValueEvent = {'kind': 'empty'};

Map<String, Object?> attributeValueHistoryJson(
  AttributeValue? value, {
  AttributeOptionView? option,
}) =>
    switch (value) {
      null => emptyAttributeValueEvent,
      EmptyAttributeValue() => emptyAttributeValueEvent,
      TextAttributeValue(:final text) => {'kind': 'text', 'text': text},
      NumberAttributeValue(:final scaled) => {
          'kind': 'number',
          'number': scaled
        },
      SelectAttributeValue(:final optionId) => {
          'kind': 'select',
          'option': {'id': optionId, 'value': option?.value ?? ''},
        },
      DateAttributeValue(:final date) => {
          'kind': 'date',
          'date': '${date.year}/${date.month}/${date.day}',
        },
    };

/// The same contract from a STORED `product_attribute_values` row (the
/// queries join attribute_options, so the option display value is resolved).
Map<String, Object?> attributeRowHistoryJson(Map<String, Object?> row) {
  if (row['option_id'] != null) {
    return {
      'kind': 'select',
      'option': {'id': row['option_id'], 'value': row['option_value'] ?? ''},
    };
  }
  if (row['value_text'] != null) {
    return {'kind': 'text', 'text': row['value_text']};
  }
  if (row['value_integer'] != null) {
    return {'kind': 'number', 'number': row['value_integer']};
  }
  if (row['value_jy'] != null) {
    return {
      'kind': 'date',
      'date': '${row['value_jy']}/${row['value_jm']}/${row['value_jd']}',
    };
  }
  return emptyAttributeValueEvent;
}

/// Validates and normalizes a text value (D-164 text rule).
TextAttributeValue validateTextValue(
  AttributeDefinitionView definition,
  String? rawInput,
) {
  final trimmed = (rawInput ?? '').trim();
  if (trimmed.isEmpty && definition.isRequired) {
    throw AttributeValidationException(
        'مقدار ویژگی اجباری «${definition.label}» نمی‌تواند خالی باشد');
  }
  return TextAttributeValue(trimmed);
}

/// Validates a number value (D-164 number rule): valid integer, configured
/// bounds only. [scaled] is the value at the product's precision.
///
/// B-06: an ABSENT value (null) is the explicit [EmptyAttributeValue] state
/// for an optional attribute — it is never silently turned into a zero, and
/// a real zero is never turned into an absence.
AttributeValue validateNumberValue(
  AttributeDefinitionView definition,
  int? scaled,
) {
  if (scaled == null) {
    if (definition.isRequired) {
      throw AttributeValidationException(
          'مقدار ویژگی اجباری «${definition.label}» ثبت نشده است');
    }
    return const EmptyAttributeValue(); // absent ≠ zero (audit B-06)
  }
  final min = definition.numberMin;
  final max = definition.numberMax;
  if (min != null && scaled < min) {
    throw AttributeValidationException(
        'مقدار «${definition.label}» کمتر از حداقل پیکربندی‌شده است');
  }
  if (max != null && scaled > max) {
    throw AttributeValidationException(
        'مقدار «${definition.label}» بیشتر از حداکثر پیکربندی‌شده است');
  }
  return NumberAttributeValue(scaled);
}

/// Validates a select value (D-164 select rule): the option must belong to
/// the same definition and be ACTIVE for new values.
SelectAttributeValue validateSelectValue(
  AttributeDefinitionView definition,
  String? optionId, {
  required List<AttributeOptionView> options,
  required bool isHistoricalRead,
}) {
  if (optionId == null) {
    if (definition.isRequired) {
      throw AttributeValidationException(
          'مقدار ویژگی اجباری «${definition.label}» انتخاب نشده است');
    }
    throw AttributeValidationException(
        'مقدار انتخابی بدون گزینه معتبر ثبت نمی‌شود');
  }
  final option = options.where((o) => o.id == optionId).toList();
  final exists = option.isNotEmpty &&
      option.first.definitionId == definition.id &&
      option.first.value.trim().isNotEmpty;
  if (!exists) {
    throw AttributeValidationException(
        'گزینه انتخابی متعلق به ویژگی «${definition.label}» نیست');
  }
  if (!isHistoricalRead && !option.first.isActive) {
    throw AttributeValidationException(
        'گزینه غیرفعال برای مقدار جدید قابل انتخاب نیست');
  }
  return SelectAttributeValue(optionId);
}

/// Validates a date value (D-164 date rule): must be a real Jalali calendar
/// date; free text is never accepted as a date.
DateAttributeValue validateDateValue(
  AttributeDefinitionView definition,
  int? jy,
  int? jm,
  int? jd,
) {
  if (jy == null || jm == null || jd == null) {
    throw AttributeValidationException(
        'تاریخ ویژگی «${definition.label}» کامل نیست');
  }
  // PersianDate validates month/day ranges and leap years through the
  // approved shamsi_date package.
  final date = PersianDate(jy, jm, jd);
  return DateAttributeValue(date);
}

/// Validated option-list creation (D-164: options must be non-empty and
/// unique; duplicates are rejected, not silently merged).
void validateOptionValues(List<String> values) {
  final seen = <String>{};
  for (final raw in values) {
    final value = raw.trim();
    if (value.isEmpty) {
      throw AttributeValidationException('مقدار گزینه نمی‌تواند خالی باشد');
    }
    if (!seen.add(value)) {
      throw AttributeValidationException('گزینه تکراری «$value» پذیرفته نیست');
    }
  }
}

// ---------------------------------------------------------------------------
// D-163 — category move with attribute compatibility preview and atomic
// explicit resolution.
// ---------------------------------------------------------------------------

/// Where an attribute definition comes from (categories doc §3).
enum AttributeOrigin { own, inherited }

/// An effective definition visible on a category: its own definitions plus
/// the inherited ones from ancestors, minus the ones hidden by an override.
class EffectiveDefinition {
  const EffectiveDefinition({
    required this.definition,
    required this.origin,
  });

  final AttributeDefinitionView definition;
  final AttributeOrigin origin;
}

/// One product value that participates in a category move.
class ProductAttributeValueView {
  const ProductAttributeValueView({
    required this.definitionId,
    required this.valueJson,
    required this.optionId,
    required this.optionValue,
    required this.valueText,
    required this.scaledNumber,
    required this.dateJy,
    required this.dateJm,
    required this.dateJd,
    required this.isLegacy,
  });

  final String definitionId;

  /// Serialized old value for the audit event (kept verbatim).
  final String valueJson;
  final String? optionId;
  final String? optionValue;
  final String? valueText;
  final int? scaledNumber;
  final int? dateJy;
  final int? dateJm;
  final int? dateJd;
  final bool isLegacy;
}

/// What the user chose for one incompatible value (D-163).
enum IncompatibleResolution { mapToDestination, keepAsLegacy, removeFromActive }

/// The move plan for one current value.
sealed class MovePlanItem {
  const MovePlanItem();
}

/// Compatible value: kept as-is, re-linked to the destination definition
/// with the same key and value type.
class KeepCompatibleItem extends MovePlanItem {
  const KeepCompatibleItem({
    required this.current,
    required this.destinationDefinitionId,
  });
  final ProductAttributeValueView current;
  final String destinationDefinitionId;
}

/// Incompatible value awaiting the user's explicit decision (D-163).
class IncompatibleItem extends MovePlanItem {
  const IncompatibleItem({
    required this.current,
    required this.currentDefinition,
    this.chosenResolution,
    this.mappedDefinitionId,
    this.mappedOptionId,
  });

  final ProductAttributeValueView current;
  final AttributeDefinitionView currentDefinition;

  /// Null during preview; set when the user decides.
  final IncompatibleResolution? chosenResolution;

  /// For mapToDestination: the destination definition (same value type).
  final String? mappedDefinitionId;

  /// For mapToDestination on select attributes: the chosen destination
  /// option (matched by option value string, confirmed by the user).
  final String? mappedOptionId;

  IncompatibleItem withResolution(
    IncompatibleResolution resolution, {
    String? mappedDefinitionId,
    String? mappedOptionId,
  }) =>
      IncompatibleItem(
        current: current,
        currentDefinition: currentDefinition,
        chosenResolution: resolution,
        mappedDefinitionId: mappedDefinitionId,
        mappedOptionId: mappedOptionId,
      );

  bool get isResolved => chosenResolution != null;
}

/// A move is blocked until every incompatible value carries an explicit
/// decision (D-163: nothing applies while any item is unresolved).
class CategoryMovePlan {
  const CategoryMovePlan({
    required this.sourceCategoryId,
    required this.destinationCategoryId,
    required this.items,
  });

  final String sourceCategoryId;
  final String destinationCategoryId;
  final List<MovePlanItem> items;

  bool get isFullyResolved =>
      items.whereType<IncompatibleItem>().every((item) => item.isResolved);

  bool get hasIncompatibleValues =>
      items.any((item) => item is IncompatibleItem);
}

/// Builds the compatibility preview for moving a product from
/// [sourceDefinitions] to [destinationDefinitions] (D-163: the system checks
/// compatibility BEFORE applying and shows the impact).
///
/// Compatibility rule: a value is kept when the destination's effective set
/// contains a definition with the same key AND the same value type. Select
/// values additionally need the option VALUE string to exist under the
/// destination definition; otherwise they become an explicit decision.
CategoryMovePlan buildCategoryMovePlan({
  required String sourceCategoryId,
  required String destinationCategoryId,
  required List<EffectiveDefinition> sourceDefinitions,
  required List<EffectiveDefinition> destinationDefinitions,
  required List<ProductAttributeValueView> currentValues,
  required List<AttributeOptionView> destinationOptions,
}) {
  final destinationByKey = <String, AttributeDefinitionView>{};
  for (final effective in destinationDefinitions) {
    final d = effective.definition;
    destinationByKey.putIfAbsent('${d.key}\u0000${d.valueType.key}', () => d);
  }
  final definitionById = <String, AttributeDefinitionView>{
    for (final e in sourceDefinitions) e.definition.id: e.definition,
  };

  final items = <MovePlanItem>[];
  for (final value in currentValues) {
    if (value.isLegacy) continue; // legacy data is frozen; it never migrates
    final currentDef = definitionById[value.definitionId];
    if (currentDef == null) continue;
    final target =
        destinationByKey['${currentDef.key}\u0000${currentDef.valueType.key}'];
    if (target == null) {
      items.add(IncompatibleItem(
        current: value,
        currentDefinition: currentDef,
      ));
      continue;
    }
    if (currentDef.valueType == AttributeValueType.select) {
      final match = destinationOptions.any(
        (o) =>
            o.definitionId == target.id &&
            o.value == value.optionValue &&
            o.isActive,
      );
      if (!match) {
        items.add(IncompatibleItem(
          current: value,
          currentDefinition: currentDef,
        ));
        continue;
      }
    }
    items.add(KeepCompatibleItem(
      current: value,
      destinationDefinitionId: target.id,
    ));
  }
  return CategoryMovePlan(
    sourceCategoryId: sourceCategoryId,
    destinationCategoryId: destinationCategoryId,
    items: items,
  );
}
