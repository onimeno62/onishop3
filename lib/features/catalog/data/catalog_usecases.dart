// Module 3 catalog/pricing write use cases (transactional, all-or-none).
//
// Every write follows the approved TransactionalUseCase pattern: domain
// validation BEFORE any write, guard triggers as the second line of defense,
// one transaction per operation, and a recorded business event + audit entry
// for state-changing master-data operations. Nothing with history is deleted:
// archive/deactivate with reason is the only lifecycle path (SKILL rule 4).
//
// The product save covers D-163 category moves atomically: the form builds
// the compatibility plan first (attribute_rules.dart), the user resolves
// every incompatible value explicitly, and the save applies product fields,
// children, prices, tags and attribute decisions in ONE transaction.
library;

import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../../../core/database/db_access.dart';
import '../../../core/database/db_exception.dart';
import '../../../core/database/idempotency_service.dart';
import '../../../core/date_time/persian_date.dart';
import '../../../core/ids/ids.dart';
import '../../../core/usecase/transactional_usecase.dart';
import '../../shared/catalog_settings.dart';
import '../domain/attribute_rules.dart';
import '../domain/pricing_engine.dart' as engine;
import '../domain/pricing_formula.dart';
import '../domain/rational.dart';
import 'catalog_repositories.dart';

/// Jalali date-tuple comparison (records have no relational operators).
bool dateTupleLessOrEqual(int ay, int am, int ad, int by, int bm, int bd) {
  if (ay != by) return ay < by;
  if (am != bm) return am < bm;
  return ad <= bd;
}

int _nowUs() => DateTime.now().microsecondsSinceEpoch;

/// Records a master-data business event + audit entry (linked, append-only).
Future<void> recordCatalogEvent(
  AppDatabase db,
  String storeId, {
  required String eventType,
  required String idempotencyKey,
  required Map<String, Object?> payload,
  required String action,
  required PersianDate today,
  String? actorId,
  String? reason,
  Object? before,
  Object? after,
}) async {
  final now = _nowUs();
  final eventId = newId();
  await db.exec(
    'INSERT INTO business_events(id, store_id, event_type, idempotency_key,'
    ' payload_hash, effective_jy, effective_jm, effective_jd, recorded_at_utc_us, actor_id)'
    ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      eventId,
      storeId,
      eventType,
      idempotencyKey,
      IdempotencyService.payloadHash(payload),
      today.year,
      today.month,
      today.day,
      now,
      actorId,
    ],
  );
  await db.exec(
    'INSERT INTO audit_events(id, store_id, business_event_id, action, actor_id,'
    ' reason, before_json, after_json, recorded_at_utc_us)'
    ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      newId(),
      storeId,
      eventId,
      action,
      actorId,
      reason,
      before == null ? null : jsonEncode(before),
      after == null ? null : jsonEncode(after),
      now,
    ],
  );
}

// ---------------------------------------------------------------------------
// Product save (create / update / archive / D-163 category move)
// ---------------------------------------------------------------------------

/// A sub-unit with its exact conversion ratio to the base unit.
class SubUnitInput {
  const SubUnitInput({
    required this.unitId,
    required this.numerator,
    required this.denominator,
  });

  final String unitId;

  /// Exact ratio: [numerator] base units per [denominator] sub-units
  /// (positive integers; no floating point).
  final int numerator;
  final int denominator;
}

class BarcodeInput {
  const BarcodeInput({
    required this.barcode,
    this.unitId,
    this.type = 'unknown',
  });
  final String barcode;
  final String? unitId;
  final String type;
}

class MinimumStockInput {
  const MinimumStockInput(
      {required this.warehouseId, required this.minQtyScaled});
  final String warehouseId;
  final int minQtyScaled;
}

class MappedAttributeValue {
  const MappedAttributeValue({
    required this.targetDefinitionId,
    required this.value,
  });

  /// A definition of the DESTINATION category with the same value type
  /// (D-163 «نگاشت به ویژگی سازگار مقصد»).
  final String targetDefinitionId;
  final RawAttributeValue value;
}

class SaveProductInput {
  const SaveProductInput({
    required this.storeId,
    required this.name,
    required this.categoryId,
    required this.baseUnitId,
    required this.today,
    this.productId,
    this.internalCode,
    this.quantityPrecision = 0,
    // 'sale_1'..'sale_3' -> Rial (> 0). An absent level is UNSET (the
    // approved «نیازمند تعیین قیمت» state); zero is rejected (D-162).
    this.salePrices = const {},
    this.purchaseReferenceRial,
    this.minimumSalePriceRial,
    this.defaultPriceKind,
    this.minimumStock = const [],
    this.subUnits = const [],
    this.barcodes = const [],
    this.tagIds,
    this.attributeValues = const {}, // definitionId -> raw value (active set)
    this.legacyAttributeValues = const {}, // D-163 keepAsLegacy decisions
    this.removedFromActiveValues = const {}, // D-163 removeFromActive decisions
    this.mappedAttributeValues = const {}, // D-163 mapToDestination decisions
    this.categoryChanged = false,
    this.notes,
    this.archive,
    this.idempotencyKey,
    this.actorId,
  });

  final String storeId;
  final String? productId; // null = create
  final String name;
  final String categoryId;
  final String baseUnitId;
  final String? internalCode;
  final int quantityPrecision;
  final Map<String, int> salePrices;
  final int? purchaseReferenceRial;
  final int? minimumSalePriceRial;
  final String? defaultPriceKind;
  final List<MinimumStockInput> minimumStock;
  final List<SubUnitInput> subUnits;
  final List<BarcodeInput> barcodes;

  /// Final tag set (null = unchanged on update).
  final List<String>? tagIds;

  /// Active attribute values for the (possibly new) category.
  final Map<String, RawAttributeValue> attributeValues;

  /// D-163 «نگهداری به‌عنوان مقدار قدیمی»: old values frozen as legacy.
  final Map<String, RawAttributeValue> legacyAttributeValues;

  /// D-163 «حذف از مشخصات فعال با تأیید صریح»: definition id -> old value
  /// payload, recorded in the event log while the active row is removed.
  final Map<String, RawAttributeValue> removedFromActiveValues;

  /// D-163 «نگاشت به ویژگی سازگار مقصد»: source definition id -> the chosen
  /// destination definition (same value type) and the carried value.
  final Map<String, MappedAttributeValue> mappedAttributeValues;

  final bool categoryChanged;
  final String? notes;
  final bool? archive; // null = unchanged
  final PersianDate today;
  final String? idempotencyKey;
  final String? actorId;
}

class SaveProductUseCase extends TransactionalUseCase<String> {
  SaveProductUseCase(super.db, this.input);

  final SaveProductInput input;

  @override
  Future<String> action() async {
    final db = this.db;
    final now = _nowUs();
    final isCreate = input.productId == null;

    // ---- domain validation before any write -------------------------------
    if (input.name.trim().isEmpty) {
      throw const OperationRejectedException('نام کالا الزامی است');
    }
    for (final entry in input.salePrices.entries) {
      if (!const {'sale_1', 'sale_2', 'sale_3'}.contains(entry.key)) {
        throw OperationRejectedException('سطح قیمت نامعتبر: ${entry.key}');
      }
      // D-162: a zero or negative sale price is never valid. An unset level
      // is expressed by the ABSENCE of the entry, never by a zero amount.
      if (entry.value <= 0) {
        throw const OperationRejectedException(
            'قیمت فروش صفر یا منفی معتبر نیست (D-162)');
      }
    }
    if (input.defaultPriceKind != null &&
        !const {'sale_1', 'sale_2', 'sale_3'}
            .contains(input.defaultPriceKind)) {
      throw const OperationRejectedException('سطح پیش‌فرض نامعتبر است');
    }
    if (input.minimumSalePriceRial != null &&
        input.minimumSalePriceRial! <= 0) {
      throw const OperationRejectedException(
          'حداقل قیمت فروش باید مثبت باشد (D-162)');
    }
    if (input.purchaseReferenceRial != null &&
        input.purchaseReferenceRial! < 0) {
      throw const OperationRejectedException(
          'قیمت خرید مرجع منفی پذیرفته نیست');
    }
    if (input.quantityPrecision < 0 || input.quantityPrecision > 6) {
      throw const OperationRejectedException(
          'دقت مقدار باید بین ۰ تا ۶ رقم باشد');
    }
    for (final unit in input.subUnits) {
      if (unit.numerator <= 0 || unit.denominator <= 0) {
        throw const OperationRejectedException(
            'ضریب تبدیل واحد باید مثبت باشد');
      }
      if (unit.unitId == input.baseUnitId) {
        throw const OperationRejectedException(
            'واحد فرعی نمی‌تواند با واحد پایه یکسان باشد');
      }
    }
    for (final barcode in input.barcodes) {
      if (barcode.barcode.trim().isEmpty) {
        throw const OperationRejectedException('بارکد خالی قابل ذخیره نیست');
      }
    }
    for (final minStock in input.minimumStock) {
      if (minStock.minQtyScaled < 0) {
        throw const OperationRejectedException(
            'حداقل موجودی منفی پذیرفته نیست');
      }
    }
    final category = await db.queryOne(
      'SELECT id, is_archived FROM categories WHERE store_id = ? AND id = ?',
      [input.storeId, input.categoryId],
    );
    if (category == null || (category['is_archived'] as int) == 1) {
      throw const OperationRejectedException(
          'دسته انتخابی نامعتبر یا غیرفعال است');
    }

    // ---- product row -------------------------------------------------------
    String productId;
    String? sourceCategoryId;
    if (isCreate) {
      productId = newId();
      final code = input.internalCode?.trim() ??
          (await _generateCode(db, input.storeId));
      await db.exec(
        'INSERT INTO products(id, store_id, internal_code, name, category_id,'
        ' base_unit_id, quantity_precision, minimum_stock_qty, minimum_sale_price_rial,'
        ' default_price_kind, notes, is_archived, created_at_utc_us, updated_at_utc_us,'
        ' version) VALUES (?, ?, ?, ?, ?, ?, ?, NULL, ?, ?, ?, 0, ?, ?, 1)',
        [
          productId,
          input.storeId,
          code,
          input.name.trim(),
          input.categoryId,
          input.baseUnitId,
          input.quantityPrecision,
          input.minimumSalePriceRial,
          input.defaultPriceKind,
          input.notes,
          now,
          now,
        ],
      );
    } else {
      productId = input.productId!;
      final existing = await db.queryOne(
        'SELECT * FROM products WHERE store_id = ? AND id = ?',
        [input.storeId, productId],
      );
      if (existing == null) {
        throw const OperationRejectedException('کالای مورد نظر یافت نشد');
      }
      // The category BEFORE this save — the source side of a D-163 move.
      sourceCategoryId = existing['category_id'] as String?;
      final code =
          input.internalCode?.trim() ?? existing['internal_code'] as String?;
      final archived = input.archive ?? (existing['is_archived'] as int) == 1;
      // precision is locked once movements exist (schema doc §6.4)
      final hasMovements = await db.scalar(
        'SELECT 1 FROM stock_movements WHERE store_id = ? AND product_id = ? LIMIT 1',
        [input.storeId, productId],
      );
      final precision = hasMovements != null
          ? existing['quantity_precision'] as int
          : input.quantityPrecision;
      await db.exec(
        'UPDATE products SET internal_code = ?, name = ?, category_id = ?,'
        ' base_unit_id = ?, quantity_precision = ?, minimum_sale_price_rial = ?,'
        ' default_price_kind = ?, notes = ?, is_archived = ?, updated_at_utc_us = ?,'
        ' version = version + 1 WHERE store_id = ? AND id = ?',
        [
          code,
          input.name.trim(),
          input.categoryId,
          input.baseUnitId,
          precision,
          input.minimumSalePriceRial,
          input.defaultPriceKind,
          input.notes,
          archived ? 1 : 0,
          now,
          input.storeId,
          productId,
        ],
      );
      if (input.archive != null &&
          (input.archive! != ((existing['is_archived'] as int) == 1))) {
        await recordCatalogEvent(db, input.storeId,
            eventType: 'master_data_changed',
            idempotencyKey:
                input.idempotencyKey ?? 'product-archive-$productId-$now',
            payload: {'product': productId, 'archived': archived},
            action: archived ? 'product.archive' : 'product.reactivate',
            today: input.today,
            actorId: input.actorId,
            reason: archived ? 'آرشیو کالا' : 'فعال‌سازی مجدد کالا',
            before: {'is_archived': existing['is_archived']},
            after: {'is_archived': archived ? 1 : 0});
      }
    }

    // ---- product/units children (form scope; audit F-2: diff, not wipe) -----
    // Identical rows keep their identity (no delete-and-recreate churn); only
    // real changes are written and only truly removed rows are deleted.
    final existingConversions = await db.query(
      'SELECT id, unit_id, numerator, denominator'
      ' FROM product_unit_conversions WHERE store_id = ? AND product_id = ?',
      [input.storeId, productId],
    );
    final conversionByUnit = <String, Map<String, Object?>>{
      for (final row in existingConversions) row['unit_id'] as String: row,
    };
    final requestedUnits = <String>{};
    for (final unit in input.subUnits) {
      if (!requestedUnits.add(unit.unitId)) {
        throw const OperationRejectedException(
            'هر واحد فرعی فقط یک‌بار قابل ثبت است');
      }
    }
    for (final unit in input.subUnits) {
      final existing = conversionByUnit[unit.unitId];
      if (existing == null) {
        await db.exec(
          'INSERT INTO product_unit_conversions(id, store_id, product_id, unit_id,'
          ' numerator, denominator, quantity_precision, is_base_unit, created_at_utc_us)'
          ' VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?)',
          [
            newId(),
            input.storeId,
            productId,
            unit.unitId,
            unit.numerator,
            unit.denominator,
            input.quantityPrecision,
            now,
          ],
        );
      } else if ((existing['numerator'] as int) != unit.numerator ||
          (existing['denominator'] as int) != unit.denominator) {
        // a ratio change updates the SAME row in place (audit F-2)
        await db.exec(
          'UPDATE product_unit_conversions SET numerator = ?, denominator = ?,'
          ' quantity_precision = ? WHERE store_id = ? AND id = ?',
          [
            unit.numerator,
            unit.denominator,
            input.quantityPrecision,
            input.storeId,
            existing['id'] as String,
          ],
        );
      }
    }
    for (final entry in conversionByUnit.entries) {
      if (!requestedUnits.contains(entry.key)) {
        await db.exec(
          'DELETE FROM product_unit_conversions WHERE store_id = ? AND id = ?',
          [input.storeId, entry.value['id'] as String],
        );
      }
    }

    // barcodes: only the product/unit rows are form-managed; variant barcodes
    // belong to the variant editor and are never touched here. Identical
    // barcodes keep their row identity (audit F-2).
    final existingBarcodes = await db.query(
      'SELECT id, barcode, unit_id, barcode_type FROM product_barcodes'
      ' WHERE store_id = ? AND product_id = ? AND variant_id IS NULL',
      [input.storeId, productId],
    );
    final barcodeByCode = <String, Map<String, Object?>>{
      for (final row in existingBarcodes) row['barcode'] as String: row,
    };
    final requestedBarcodes = <String>{};
    for (final barcode in input.barcodes) {
      final code = barcode.barcode.trim();
      if (!requestedBarcodes.add(code)) {
        throw OperationRejectedException('بارکد تکراری در ورودی: $code');
      }
    }
    for (final barcode in input.barcodes) {
      final code = barcode.barcode.trim();
      final existing = barcodeByCode[code];
      if (existing == null) {
        await db.exec(
          'INSERT INTO product_barcodes(id, store_id, product_id, unit_id, variant_id,'
          ' barcode, barcode_type, created_at_utc_us) VALUES (?, ?, ?, ?, NULL, ?, ?, ?)',
          [
            newId(),
            input.storeId,
            productId,
            barcode.unitId,
            code,
            barcode.type,
            now,
          ],
        );
      } else if ((existing['unit_id'] as String?) != barcode.unitId ||
          (existing['barcode_type'] as String) != barcode.type) {
        await db.exec(
          'UPDATE product_barcodes SET unit_id = ?, barcode_type = ?'
          ' WHERE store_id = ? AND id = ?',
          [
            barcode.unitId,
            barcode.type,
            input.storeId,
            existing['id'] as String,
          ],
        );
      }
    }
    for (final entry in barcodeByCode.entries) {
      if (!requestedBarcodes.contains(entry.key)) {
        await db.exec(
          'DELETE FROM product_barcodes WHERE store_id = ? AND id = ?'
          ' AND variant_id IS NULL',
          [input.storeId, entry.value['id'] as String],
        );
      }
    }

    // per-warehouse minimums: diff by warehouse (audit F-2)
    final existingMinimums = await db.query(
      'SELECT id, warehouse_id, minimum_stock_qty'
      ' FROM product_warehouse_settings WHERE store_id = ? AND product_id = ?',
      [input.storeId, productId],
    );
    final minimumByWarehouse = <String, Map<String, Object?>>{
      for (final row in existingMinimums) row['warehouse_id'] as String: row,
    };
    final requestedWarehouses = <String>{};
    for (final minStock in input.minimumStock) {
      if (!requestedWarehouses.add(minStock.warehouseId)) {
        throw const OperationRejectedException(
            'حداقل موجودی هر انبار فقط یک‌بار قابل ثبت است');
      }
    }
    for (final minStock in input.minimumStock) {
      final existing = minimumByWarehouse[minStock.warehouseId];
      if (existing == null) {
        await db.exec(
          'INSERT INTO product_warehouse_settings(id, store_id, product_id,'
          ' warehouse_id, minimum_stock_qty, created_at_utc_us, updated_at_utc_us)'
          ' VALUES (?, ?, ?, ?, ?, ?, ?)',
          [
            newId(),
            input.storeId,
            productId,
            minStock.warehouseId,
            minStock.minQtyScaled,
            now,
            now
          ],
        );
      } else if ((existing['minimum_stock_qty'] as int?) !=
          minStock.minQtyScaled) {
        await db.exec(
          'UPDATE product_warehouse_settings SET minimum_stock_qty = ?'
          ' WHERE store_id = ? AND id = ?',
          [minStock.minQtyScaled, input.storeId, existing['id'] as String],
        );
      }
    }
    for (final entry in minimumByWarehouse.entries) {
      if (!requestedWarehouses.contains(entry.key)) {
        await db.exec(
          'DELETE FROM product_warehouse_settings WHERE store_id = ? AND id = ?',
          [input.storeId, entry.value['id'] as String],
        );
      }
    }

    // ---- prices (append-only rows + history) --------------------------------
    final today = input.today;
    final current = await _currentPriceMap(db, input.storeId, productId);
    for (final entry in input.salePrices.entries) {
      final kind = entry.key;
      final amount = entry.value;
      if (current[kind] == amount) continue;
      await db.exec(
        'INSERT INTO product_prices(id, store_id, product_id, price_kind, amount_rial,'
        ' effective_jy, effective_jm, effective_jd, created_at_utc_us, created_by)'
        ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          newId(),
          input.storeId,
          productId,
          kind,
          amount,
          today.year,
          today.month,
          today.day,
          now,
          input.actorId,
        ],
      );
      await db.exec(
        'INSERT INTO product_price_history(id, store_id, product_id, variant_id,'
        ' price_kind, old_amount_rial, new_amount_rial, change_kind, effective_jy,'
        ' effective_jm, effective_jd, changed_at_utc_us, changed_by)'
        ' VALUES (?, ?, ?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          newId(),
          input.storeId,
          productId,
          kind,
          current[kind],
          amount,
          current[kind] == null ? 'initial' : 'manual',
          today.year,
          today.month,
          today.day,
          now,
          input.actorId,
        ],
      );
    }
    if (input.purchaseReferenceRial != null &&
        input.purchaseReferenceRial != current['purchase_reference']) {
      await db.exec(
        'INSERT INTO product_prices(id, store_id, product_id, price_kind, amount_rial,'
        ' effective_jy, effective_jm, effective_jd, created_at_utc_us, created_by)'
        ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          newId(),
          input.storeId,
          productId,
          'purchase_reference',
          input.purchaseReferenceRial!,
          today.year,
          today.month,
          today.day,
          now,
          input.actorId,
        ],
      );
      await db.exec(
        'INSERT INTO product_price_history(id, store_id, product_id, variant_id,'
        ' price_kind, old_amount_rial, new_amount_rial, change_kind, effective_jy,'
        ' effective_jm, effective_jd, changed_at_utc_us, changed_by)'
        ' VALUES (?, ?, ?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          newId(),
          input.storeId,
          productId,
          'purchase_reference',
          current['purchase_reference'],
          input.purchaseReferenceRial!,
          current['purchase_reference'] == null ? 'initial' : 'manual',
          today.year,
          today.month,
          today.day,
          now,
          input.actorId,
        ],
      );
    }

    // ---- tags (same transaction keeps the save consistent; audit F-2: diff) --
    if (input.tagIds != null) {
      final existingLinks = await db.query(
        'SELECT id, tag_id FROM product_tag_links'
        ' WHERE store_id = ? AND product_id = ?',
        [input.storeId, productId],
      );
      final linkByTag = <String, String>{
        for (final row in existingLinks)
          row['tag_id'] as String: row['id'] as String,
      };
      // removals: links absent from the requested set are detached
      for (final entry in linkByTag.entries) {
        if (!input.tagIds!.contains(entry.key)) {
          await db.exec(
            'DELETE FROM product_tag_links WHERE store_id = ? AND id = ?',
            [input.storeId, entry.value],
          );
        }
      }
      // additions carry the active-tag validation; kept links are untouched
      for (final tagId in input.tagIds!) {
        if (linkByTag.containsKey(tagId)) continue;
        final tag = await db.queryOne(
          'SELECT is_archived FROM tags WHERE store_id = ? AND id = ?',
          [input.storeId, tagId],
        );
        if (tag == null) {
          throw const OperationRejectedException('برچسب یافت نشد');
        }
        if ((tag['is_archived'] as int) == 1) {
          throw const OperationRejectedException(
              'برچسب غیرفعال برای اتصال جدید قابل انتخاب نیست');
        }
        await db.exec(
          'INSERT INTO product_tag_links(id, store_id, product_id, tag_id,'
          ' created_at_utc_us) VALUES (?, ?, ?, ?, ?)',
          [newId(), input.storeId, productId, tagId, now],
        );
      }
    }

    // ---- attributes (typed validation + D-163 decisions) ---------------------
    await _applyAttributes(db, productId, now,
        sourceCategoryId: sourceCategoryId);

    await recordCatalogEvent(db, input.storeId,
        eventType: 'master_data_changed',
        idempotencyKey: input.idempotencyKey ?? 'product-save-$productId-$now',
        payload: {'product': productId, 'name': input.name.trim()},
        action: isCreate ? 'product.create' : 'product.update',
        today: input.today,
        actorId: input.actorId,
        after: {'category_id': input.categoryId});
    return productId;
  }

  Future<void> _applyAttributes(AppDatabase db, String productId, int now,
      {required String? sourceCategoryId}) async {
    // The ACTUAL stored active values with their real payloads — the BEFORE
    // side of every history event (D-141: before/after, time and actor).
    final previousRows = await db.query(
      'SELECT v.id, v.definition_id, v.option_id, v.value_text, v.value_integer,'
      ' v.value_jy, v.value_jm, v.value_jd, v.is_legacy, o.value AS option_value'
      ' FROM product_attribute_values v'
      ' LEFT JOIN attribute_options o'
      '   ON o.store_id = v.store_id AND o.id = v.option_id'
      ' WHERE v.store_id = ? AND v.product_id = ? AND v.is_legacy = 0',
      [input.storeId, productId],
    );
    final previousByDefinition = <String, Map<String, Object?>>{
      for (final row in previousRows) row['definition_id'] as String: row,
    };

    if (!input.categoryChanged) {
      if (input.attributeValues.isEmpty) {
        // Attribute values are not part of this save (they are edited through
        // their dedicated flows): nothing is deleted or rewritten, so a
        // normal save can never wipe stored values (audit F-2/F-3).
        return;
      }
      await _saveExplicitAttributeValues(db, productId, now,
          previousByDefinition: previousByDefinition);
      return;
    }
    await _applyCategoryMoveDecisions(db, productId, now,
        sourceCategoryId: sourceCategoryId,
        previousByDefinition: previousByDefinition);
  }

  Future<AttributeValue> _validateRawValue(
      AttributeDefinitionView definition, RawAttributeValue raw) async {
    return switch (definition.valueType) {
      AttributeValueType.text => validateTextValue(definition, raw.text),
      AttributeValueType.number =>
        validateNumberValue(definition, raw.scaledNumber),
      AttributeValueType.select => validateSelectValue(definition, raw.optionId,
          options: await _options(input.storeId, definition.id),
          isHistoricalRead: false),
      AttributeValueType.date =>
        validateDateValue(definition, raw.dateJy, raw.dateJm, raw.dateJd),
    };
  }

  /// Typed columns of one validated value, keyed by column name. The empty
  /// state (audit B-06) maps to no columns — its callers never persist it.
  Map<String, Object?> _valuePayload(AttributeValue value) => switch (value) {
        SelectAttributeValue(:final optionId) => {'option_id': optionId},
        TextAttributeValue(:final text) => {'value_text': text},
        NumberAttributeValue(:final scaled) => {'value_integer': scaled},
        DateAttributeValue(:final date) => {
            'value_jy': date.year,
            'value_jm': date.month,
            'value_jd': date.day,
          },
        EmptyAttributeValue() => const {},
      };

  /// The NEW side of a history event through the ONE B-07 contract; select
  /// values resolve their display value through the loaded options.
  Map<String, Object?> _valueEventJson(
          AttributeValue? value, Map<String, AttributeOptionView> optionById) =>
      attributeValueHistoryJson(value,
          option: value is SelectAttributeValue
              ? optionById[value.optionId]
              : null);

  /// The OLD side of a history event: the actual stored row through the ONE
  /// B-07 contract (D-141: before/after with time and actor).
  Map<String, Object?> _rowEventJson(Map<String, Object?> row) =>
      attributeRowHistoryJson(row);

  Future<void> _insertAttributeValue(AppDatabase db, String productId,
      String definitionId, Map<String, Object?> payload, int now) async {
    await db.exec(
      'INSERT INTO product_attribute_values(id, store_id, product_id, definition_id,'
      ' option_id, value_text, value_integer, value_jy, value_jm, value_jd,'
      ' is_legacy, recorded_at_utc_us, recorded_by)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, ?)',
      [
        newId(),
        input.storeId,
        productId,
        definitionId,
        payload['option_id'],
        payload['value_text'],
        payload['value_integer'],
        payload['value_jy'],
        payload['value_jm'],
        payload['value_jd'],
        now,
        input.actorId,
      ],
    );
  }

  Future<void> _recordAttributeEvent(
      AppDatabase db, String productId, String definitionId, String eventKind,
      {String? oldJson,
      String? newJson,
      String? reason,
      required int occurredAt}) async {
    await db.exec(
      'INSERT INTO product_attribute_value_events(id, store_id, product_id,'
      ' definition_id, event_kind, old_value_json, new_value_json, reason,'
      ' occurred_at_utc_us, occurred_by) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        newId(),
        input.storeId,
        productId,
        definitionId,
        eventKind,
        oldJson,
        newJson,
        reason,
        occurredAt,
        input.actorId,
      ],
    );
  }

  /// Explicit attribute save (audit F-3): diff-write with real before/after
  /// history. Identical values keep their row and record no event; only real
  /// changes are written and only truly dropped values are removed.
  Future<void> _saveExplicitAttributeValues(
      AppDatabase db, String productId, int now,
      {required Map<String, Map<String, Object?>> previousByDefinition}) async {
    final definitions =
        await _effectiveDefinitions(input.storeId, input.categoryId);
    // Option display values for the unified history contract (B-07).
    final optionById = <String, AttributeOptionView>{};
    for (final definition in definitions.values) {
      for (final option in await _options(input.storeId, definition.id)) {
        optionById[option.id] = option;
      }
    }
    final validated = <String, AttributeValue>{};
    for (final entry in input.attributeValues.entries) {
      final definition = definitions[entry.key];
      if (definition == null) {
        throw OperationRejectedException(
            'ویژگی ${entry.key} متعلق به دسته انتخابی نیست');
      }
      validated[entry.key] = await _validateRawValue(definition, entry.value);
    }
    for (final definition in definitions.values) {
      if (definition.isRequired && definition.isActive) {
        final value = validated[definition.id];
        if (value == null || isAttributeValueEmpty(value)) {
          throw AttributeValidationException(
              'مقدار ویژگی اجباری «${definition.label}» ثبت نشده است');
        }
      }
    }
    for (final entry in validated.entries) {
      final value = entry.value;
      final previous = previousByDefinition[entry.key];
      if (isAttributeValueEmpty(value)) {
        // an emptied optional value: remove the stored row explicitly
        if (previous != null) {
          await db.exec(
            'DELETE FROM product_attribute_values WHERE store_id = ? AND id = ?',
            [input.storeId, previous['id'] as String],
          );
          await _recordAttributeEvent(db, productId, entry.key, 'removed',
              oldJson: jsonEncode(_rowEventJson(previous)),
              newJson: jsonEncode(emptyAttributeValueEvent),
              occurredAt: now);
        }
        continue;
      }
      final payload = _valuePayload(value);
      if (previous == null) {
        await _insertAttributeValue(db, productId, entry.key, payload, now);
        await _recordAttributeEvent(db, productId, entry.key, 'set',
            oldJson: jsonEncode(emptyAttributeValueEvent),
            newJson: jsonEncode(_valueEventJson(value, optionById)),
            occurredAt: now);
      } else if (_payloadChanged(previous, payload)) {
        await db.exec(
          'UPDATE product_attribute_values SET option_id = ?, value_text = ?,'
          ' value_integer = ?, value_jy = ?, value_jm = ?, value_jd = ?,'
          ' recorded_at_utc_us = ? WHERE store_id = ? AND id = ?',
          [
            payload['option_id'],
            payload['value_text'],
            payload['value_integer'],
            payload['value_jy'],
            payload['value_jm'],
            payload['value_jd'],
            now,
            input.storeId,
            previous['id'] as String,
          ],
        );
        await _recordAttributeEvent(db, productId, entry.key, 'changed',
            oldJson: jsonEncode(_rowEventJson(previous)),
            newJson: jsonEncode(_valueEventJson(value, optionById)),
            occurredAt: now);
      }
    }
    // Removals cover only definitions still inside the effective set: values
    // of hidden or since-disabled definitions are never silently dropped.
    for (final previousId in previousByDefinition.keys) {
      if (validated.containsKey(previousId)) continue;
      if (!definitions.containsKey(previousId)) continue;
      final previous = previousByDefinition[previousId]!;
      await db.exec(
        'DELETE FROM product_attribute_values WHERE store_id = ? AND id = ?',
        [input.storeId, previous['id'] as String],
      );
      await _recordAttributeEvent(db, productId, previousId, 'removed',
          oldJson: jsonEncode(_rowEventJson(previous)),
          newJson: jsonEncode(emptyAttributeValueEvent),
          occurredAt: now);
    }
  }

  bool _payloadChanged(
      Map<String, Object?> previous, Map<String, Object?> payload) {
    if (payload.containsKey('option_id')) {
      return previous['option_id'] != payload['option_id'];
    }
    if (payload.containsKey('value_text')) {
      return previous['value_text'] != payload['value_text'];
    }
    if (payload.containsKey('value_integer')) {
      return previous['value_integer'] != payload['value_integer'];
    }
    return previous['value_jy'] != payload['value_jy'] ||
        previous['value_jm'] != payload['value_jm'] ||
        previous['value_jd'] != payload['value_jd'];
  }

  void _requireIncompatible(CategoryMovePlan plan, String definitionId) {
    final incompatible = plan.items
        .whereType<IncompatibleItem>()
        .any((item) => item.current.definitionId == definitionId);
    if (!incompatible) {
      throw OperationRejectedException(
          'تعیین تکلیف برای مقدار سازگار مجاز نیست (D-163): $definitionId');
    }
  }

  /// D-163 category move (audit F-3): the plan is computed at the domain
  /// layer from the ACTUAL stored values; compatible values are re-linked to
  /// the destination definition with a 'mapped' event, and every incompatible
  /// value needs an explicit keep-legacy / remove / map decision — the move
  /// is blocked at the domain layer while any decision is missing.
  Future<void> _applyCategoryMoveDecisions(
      AppDatabase db, String productId, int now,
      {required String? sourceCategoryId,
      required Map<String, Map<String, Object?>> previousByDefinition}) async {
    if (previousByDefinition.isEmpty) {
      if (input.legacyAttributeValues.isNotEmpty ||
          input.removedFromActiveValues.isNotEmpty ||
          input.mappedAttributeValues.isNotEmpty) {
        throw const OperationRejectedException(
            'این کالا مقدار ویژگی فعالی برای انتقال ندارد (D-163)');
      }
      return;
    }
    final sourceDefs = await _effectiveDefinitionList(
        input.storeId, sourceCategoryId ?? input.categoryId);
    final destinationList =
        await _effectiveDefinitionList(input.storeId, input.categoryId);
    final destinationDefs = {
      for (final effective in destinationList)
        effective.definition.id: effective.definition,
    };
    final destinationOptions = <AttributeOptionView>[];
    for (final definition in destinationDefs.values) {
      destinationOptions.addAll(await _options(input.storeId, definition.id));
    }
    final currentValues = [
      for (final row in previousByDefinition.values)
        ProductAttributeValueView(
          definitionId: row['definition_id'] as String,
          valueJson: serializeAttributeValueRow(row),
          optionId: row['option_id'] as String?,
          optionValue: row['option_value'] as String?,
          valueText: row['value_text'] as String?,
          scaledNumber: row['value_integer'] as int?,
          dateJy: row['value_jy'] as int?,
          dateJm: row['value_jm'] as int?,
          dateJd: row['value_jd'] as int?,
          isLegacy: false,
        ),
    ];
    final plan = buildCategoryMovePlan(
      sourceCategoryId: sourceCategoryId ?? input.categoryId,
      destinationCategoryId: input.categoryId,
      sourceDefinitions: sourceDefs,
      destinationDefinitions: destinationList,
      currentValues: currentValues,
      destinationOptions: destinationOptions,
    );

    for (final item in plan.items.whereType<IncompatibleItem>()) {
      final key = item.current.definitionId;
      final hasDecision = input.legacyAttributeValues.containsKey(key) ||
          input.removedFromActiveValues.containsKey(key) ||
          input.mappedAttributeValues.containsKey(key);
      if (!hasDecision) {
        throw const OperationRejectedException(
            'همه مقادیر ناسازگار باید پیش از انتقال تعیین تکلیف شوند (D-163)');
      }
    }
    for (final entry in input.legacyAttributeValues.entries) {
      _requireIncompatible(plan, entry.key);
    }
    for (final entry in input.removedFromActiveValues.entries) {
      _requireIncompatible(plan, entry.key);
    }
    for (final entry in input.mappedAttributeValues.entries) {
      _requireIncompatible(plan, entry.key);
    }

    for (final item in plan.items) {
      switch (item) {
        case KeepCompatibleItem(:final current, :final destinationDefinitionId):
          final previous = previousByDefinition[current.definitionId]!;
          if (destinationDefinitionId != current.definitionId) {
            // re-link to the destination definition; a select value moves to
            // the destination option with the same VALUE string.
            var newOptionId = previous['option_id'] as String?;
            if (newOptionId != null) {
              final match = destinationOptions
                  .where((o) =>
                      o.definitionId == destinationDefinitionId &&
                      o.value == current.optionValue &&
                      o.isActive)
                  .toList();
              if (match.isEmpty) {
                throw AttributeValidationException(
                    'گزینه «${current.optionValue}» در ویژگی مقصد یافت نشد (D-163)');
              }
              newOptionId = match.first.id;
            }
            await db.exec(
              'UPDATE product_attribute_values SET definition_id = ?, option_id = ?,'
              ' recorded_at_utc_us = ? WHERE store_id = ? AND id = ?',
              [
                destinationDefinitionId,
                newOptionId,
                now,
                input.storeId,
                previous['id'] as String,
              ],
            );
            await _recordAttributeEvent(
                db, productId, destinationDefinitionId, 'mapped',
                oldJson: jsonEncode({
                  'definition': current.definitionId,
                  'value': _rowEventJson(previous),
                }),
                newJson: jsonEncode({
                  'definition': destinationDefinitionId,
                  // the display value is unchanged; a select re-links to the
                  // destination option id (same value string)
                  'value': attributeRowHistoryJson(
                      {...previous, 'option_id': newOptionId}),
                }),
                reason:
                    'انتقال دسته: حفظ مقدار سازگار با نگاشت به مقصد (D-163)',
                occurredAt: now);
          }
        case IncompatibleItem(:final current, :final currentDefinition):
          final key = current.definitionId;
          final previous = previousByDefinition[key]!;
          if (input.legacyAttributeValues.containsKey(key)) {
            await db.exec(
              'UPDATE product_attribute_values SET is_legacy = 1,'
              ' recorded_at_utc_us = ? WHERE store_id = ? AND id = ?',
              [now, input.storeId, previous['id'] as String],
            );
            await _recordAttributeEvent(db, productId, key, 'kept_legacy',
                oldJson: jsonEncode(_rowEventJson(previous)),
                newJson: jsonEncode(emptyAttributeValueEvent),
                reason: 'انتقال دسته: نگهداری به‌عنوان مقدار قدیمی (D-163)',
                occurredAt: now);
          } else if (input.removedFromActiveValues.containsKey(key)) {
            await db.exec(
              'DELETE FROM product_attribute_values WHERE store_id = ? AND id = ?',
              [input.storeId, previous['id'] as String],
            );
            await _recordAttributeEvent(
                db, productId, key, 'removed_from_active',
                oldJson: jsonEncode(_rowEventJson(previous)),
                newJson: jsonEncode(emptyAttributeValueEvent),
                reason: 'انتقال دسته: حذف از مشخصات فعال با تأیید صریح (D-163)',
                occurredAt: now);
          } else {
            final mapped = input.mappedAttributeValues[key]!;
            final target = destinationDefs[mapped.targetDefinitionId];
            if (target == null) {
              throw OperationRejectedException(
                  'مقصد نگاشت متعلق به دسته مقصد نیست: ${mapped.targetDefinitionId}');
            }
            if (target.valueType != currentDefinition.valueType) {
              throw const OperationRejectedException(
                  'نگاشت فقط به ویژگی با نوع مقدار یکسان مجاز است (D-163)');
            }
            final mappedValue =
                await _mappedValue(target, current, destinationOptions);
            final destOptionById = {
              for (final option in destinationOptions) option.id: option,
            };
            // An empty mapped value (audit B-06) is NOT persisted as a row:
            // the explicit empty state is recorded in the history instead.
            final mappedIsEmpty = isAttributeValueEmpty(mappedValue);
            await db.exec(
              'DELETE FROM product_attribute_values WHERE store_id = ? AND id = ?',
              [input.storeId, previous['id'] as String],
            );
            if (!mappedIsEmpty) {
              await _insertAttributeValue(
                  db, productId, target.id, _valuePayload(mappedValue), now);
            }
            await _recordAttributeEvent(db, productId, target.id, 'mapped',
                oldJson: jsonEncode({
                  'definition': key,
                  'value': _rowEventJson(previous),
                }),
                newJson: jsonEncode({
                  'definition': target.id,
                  'value': mappedIsEmpty
                      ? emptyAttributeValueEvent
                      : _valueEventJson(mappedValue, destOptionById),
                }),
                reason: 'انتقال دسته: نگاشت به ویژگی سازگار مقصد (D-163)',
                occurredAt: now);
          }
      }
    }
  }

  /// The destination value for a D-163 map decision, re-validated against the
  /// TARGET definition (same value type); select values must match a ACTIVE
  /// destination option by their option VALUE string.
  Future<AttributeValue> _mappedValue(
      AttributeDefinitionView target,
      ProductAttributeValueView current,
      List<AttributeOptionView> destinationOptions) async {
    final raw = RawAttributeValue(
      text: current.valueText,
      scaledNumber: current.scaledNumber,
      optionId: current.optionId,
      dateJy: current.dateJy,
      dateJm: current.dateJm,
      dateJd: current.dateJd,
    );
    return switch (target.valueType) {
      AttributeValueType.text => validateTextValue(target, raw.text),
      AttributeValueType.number =>
        validateNumberValue(target, raw.scaledNumber),
      AttributeValueType.select =>
        _mappedSelectValue(target, current, destinationOptions),
      AttributeValueType.date =>
        validateDateValue(target, raw.dateJy, raw.dateJm, raw.dateJd),
    };
  }

  AttributeValue _mappedSelectValue(
      AttributeDefinitionView target,
      ProductAttributeValueView current,
      List<AttributeOptionView> destinationOptions) {
    if (current.optionValue == null) {
      throw const AttributeValidationException(
          'مقدار انتخابی برای نگاشت فاقد گزینه معتبر است (D-163)');
    }
    final match = destinationOptions
        .where((o) =>
            o.definitionId == target.id &&
            o.value == current.optionValue &&
            o.isActive)
        .toList();
    if (match.isEmpty) {
      throw AttributeValidationException(
          'گزینه «${current.optionValue}» در ویژگی مقصد یافت نشد (D-163)');
    }
    return SelectAttributeValue(match.first.id);
  }

  /// Effective definitions (own + inherited minus hidden overrides) through
  /// the ONE shared implementation — validation and saving apply inheritance
  /// and overrides exactly like the read side (audit F-4).
  Future<List<EffectiveDefinition>> _effectiveDefinitionList(
      String storeId, String categoryId) async {
    final rows = await queryEffectiveDefinitionRows(db, storeId, categoryId);
    return [
      for (final row in rows)
        EffectiveDefinition(
          definition: AttributeDefinitionView(
            id: row['id'] as String,
            categoryId: row['category_id'] as String,
            key: row['key'] as String,
            label: row['label'] as String,
            valueType:
                AttributeValueTypeKey.fromKey(row['value_type'] as String),
            selectionMode: row['selection_mode'] as String,
            isRequired: (row['is_required'] as int) == 1,
            numberMin: row['number_min'] as int?,
            numberMax: row['number_max'] as int?,
            isActive: (row['is_archived'] as int) == 0,
          ),
          origin: row['origin'] == 'own'
              ? AttributeOrigin.own
              : AttributeOrigin.inherited,
        ),
    ];
  }

  /// The same effective set keyed by definition id for validation lookups.
  Future<Map<String, AttributeDefinitionView>> _effectiveDefinitions(
      String storeId, String categoryId) async {
    final list = await _effectiveDefinitionList(storeId, categoryId);
    return {
      for (final effective in list)
        effective.definition.id: effective.definition
    };
  }

  Future<List<AttributeOptionView>> _options(
      String storeId, String definitionId) async {
    final rows = await db.query(
      'SELECT id, value, is_active FROM attribute_options'
      ' WHERE store_id = ? AND definition_id = ?',
      [storeId, definitionId],
    );
    return [
      for (final row in rows)
        AttributeOptionView(
          id: row['id'] as String,
          definitionId: definitionId,
          value: row['value'] as String,
          isActive: (row['is_active'] as int) == 1,
        ),
    ];
  }

  Future<Map<String, int?>> _currentPriceMap(
      AppDatabase db, String storeId, String productId) async {
    final rows = await db.query(
      'SELECT price_kind, amount_rial FROM product_prices'
      ' WHERE store_id = ? AND product_id = ?'
      ' ORDER BY effective_jy DESC, effective_jm DESC, effective_jd DESC,'
      ' created_at_utc_us DESC',
      [storeId, productId],
    );
    final map = <String, int?>{};
    for (final row in rows) {
      map.putIfAbsent(
          row['price_kind'] as String, () => row['amount_rial'] as int);
    }
    return map;
  }

  Future<String> _generateCode(AppDatabase db, String storeId) async {
    final prefixRow = await db.queryOne(
      'SELECT value_text FROM store_settings WHERE store_id = ? AND setting_key = ?',
      [storeId, CatalogSettingKeys.productCodePrefix],
    );
    final prefix = prefixRow?['value_text'] as String? ?? 'PR-';
    final counterKey = CatalogSettingKeys.productCodeSequence;
    final counterRow = await db.queryOne(
      'SELECT value_text FROM store_settings WHERE store_id = ? AND setting_key = ?',
      [storeId, counterKey],
    );
    // store_settings stores every value in value_text (schema 0001); the
    // integer counter lives there with value_type = 'integer'.
    final next =
        (int.tryParse(counterRow?['value_text'] as String? ?? '') ?? 0) + 1;
    await db.exec(
      'INSERT INTO store_settings(id, store_id, setting_key, value_type,'
      ' value_text, updated_at_utc_us) VALUES (?, ?, ?, ?, ?, ?)'
      ' ON CONFLICT(store_id, setting_key) DO UPDATE SET'
      ' value_text = excluded.value_text,'
      ' updated_at_utc_us = excluded.updated_at_utc_us,'
      ' version = version + 1',
      [newId(), storeId, counterKey, 'integer', '$next', _nowUs()],
    );
    return '$prefix$next';
  }
}

// ---------------------------------------------------------------------------
// Category management (tree rules §1)
// ---------------------------------------------------------------------------

class SaveCategoryInput {
  const SaveCategoryInput({
    required this.storeId,
    required this.name,
    required this.today,
    this.categoryId,
    this.parentId,
    this.renameTo,
    this.moveToParentId,
    this.deactivate,
    this.actorId,
  });

  final String storeId;
  final String? categoryId; // null = create
  final String? parentId; // create-time parent
  final String name;
  final String? renameTo;
  final String? moveToParentId; // subtree stays intact
  final bool? deactivate;
  final PersianDate today;
  final String? actorId;
}

class SaveCategoryUseCase extends TransactionalUseCase<String> {
  SaveCategoryUseCase(super.db, this.input);

  final SaveCategoryInput input;

  @override
  Future<String> action() async {
    final db = this.db;
    final now = _nowUs();
    if (input.categoryId == null) {
      if (input.name.trim().isEmpty) {
        throw const OperationRejectedException('نام دسته الزامی است');
      }
      final id = newId();
      await db.exec(
        'INSERT INTO categories(id, store_id, parent_id, name, sort_order,'
        ' is_archived, created_at_utc_us, updated_at_utc_us, version)'
        ' VALUES (?, ?, ?, ?, 0, 0, ?, ?, 1)',
        [id, input.storeId, input.parentId, input.name.trim(), now, now],
      );
      return id;
    }
    final existing = await db.queryOne(
      'SELECT id, parent_id, name, is_archived FROM categories'
      ' WHERE store_id = ? AND id = ?',
      [input.storeId, input.categoryId],
    );
    if (existing == null) {
      throw const OperationRejectedException('دسته یافت نشد');
    }
    final newName = (input.renameTo ?? existing['name'] as String).trim();
    if (newName.isEmpty) {
      throw const OperationRejectedException('نام دسته نمی‌تواند خالی شود');
    }
    var newParent = existing['parent_id'] as String?;
    if (input.moveToParentId != null &&
        input.moveToParentId != existing['parent_id']) {
      final target = input.moveToParentId!;
      final subtree = await db.query(
        'WITH RECURSIVE sub(id) AS ('
        ' SELECT id FROM categories WHERE store_id = ? AND id = ?'
        ' UNION ALL SELECT c.id FROM categories c JOIN sub'
        '  ON c.parent_id = sub.id AND c.store_id = ?) SELECT id FROM sub',
        [input.storeId, input.categoryId!, input.storeId],
      );
      if (subtree.any((r) => r['id'] == target)) {
        throw const OperationRejectedException(
            'جابه‌جایی دسته زیرمجموعه خودش مجاز نیست');
      }
      newParent = target;
    }
    final deactivated =
        input.deactivate ?? (existing['is_archived'] as int) == 1;
    if (deactivated) {
      final children = await db.scalar(
        'SELECT COUNT(*) FROM categories WHERE store_id = ? AND parent_id = ?'
        ' AND is_archived = 0',
        [input.storeId, input.categoryId],
      ) as int;
      if (children > 0) {
        throw const OperationRejectedException(
            'ابتدا زیر‌دسته‌های فعال این دسته را تعیین تکلیف کنید');
      }
    }
    await db.exec(
      'UPDATE categories SET parent_id = ?, name = ?, is_archived = ?,'
      ' updated_at_utc_us = ?, version = version + 1 WHERE store_id = ? AND id = ?',
      [
        newParent,
        newName,
        deactivated ? 1 : 0,
        now,
        input.storeId,
        input.categoryId
      ],
    );
    await recordCatalogEvent(db, input.storeId,
        eventType: 'master_data_changed',
        idempotencyKey: 'category-save-${input.categoryId}-$now',
        payload: {'category': input.categoryId},
        action: 'category.update',
        today: input.today,
        actorId: input.actorId);
    return input.categoryId!;
  }
}

// ---------------------------------------------------------------------------
// Attributes (definitions/options)
// ---------------------------------------------------------------------------

class AttributeOptionInput {
  const AttributeOptionInput({
    required this.value,
    this.optionId,
    this.isActive = true,
  });
  final String? optionId; // null = create
  final String value;
  final bool isActive;
}

class SaveAttributeDefinitionInput {
  const SaveAttributeDefinitionInput({
    required this.storeId,
    required this.categoryId,
    required this.key,
    required this.label,
    required this.valueType,
    required this.selectionMode,
    required this.isRequired,
    required this.today,
    this.definitionId,
    this.numberMin,
    this.numberMax,
    this.options = const [],
    this.deactivate = false,
    this.actorId,
  });

  final String storeId;
  final String? definitionId; // null = create
  final String categoryId;
  final String key;
  final String label;
  final AttributeValueType valueType;
  final String selectionMode;
  final bool isRequired;
  final int? numberMin;
  final int? numberMax;
  final List<AttributeOptionInput> options;
  final bool deactivate;
  final PersianDate today;
  final String? actorId;
}

class SaveAttributeDefinitionUseCase extends TransactionalUseCase<String> {
  SaveAttributeDefinitionUseCase(super.db, this.input);

  final SaveAttributeDefinitionInput input;

  @override
  Future<String> action() async {
    final db = this.db;
    final now = _nowUs();
    if (input.label.trim().isEmpty || input.key.trim().isEmpty) {
      throw const OperationRejectedException('کلید و برچسب ویژگی الزامی است');
    }
    validateOptionValues(input.options.map((o) => o.value).toList());
    String definitionId;
    if (input.definitionId == null) {
      definitionId = newId();
      await db.exec(
        'INSERT INTO attribute_definitions(id, store_id, category_id, key, label,'
        ' value_type, selection_mode, is_required, number_min, number_max, sort_order,'
        ' is_archived, created_at_utc_us, updated_at_utc_us, version)'
        ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, 0, ?, ?, 1)',
        [
          definitionId,
          input.storeId,
          input.categoryId,
          input.key.trim(),
          input.label.trim(),
          input.valueType.key,
          input.selectionMode,
          input.isRequired ? 1 : 0,
          input.numberMin,
          input.numberMax,
          now,
          now,
        ],
      );
    } else {
      definitionId = input.definitionId!;
      final existing = await db.queryOne(
        'SELECT value_type FROM attribute_definitions WHERE store_id = ? AND id = ?',
        [input.storeId, definitionId],
      );
      if (existing == null) {
        throw const OperationRejectedException('ویژگی یافت نشد');
      }
      // a type change that would corrupt recorded data is blocked (§3)
      if (existing['value_type'] as String != input.valueType.key) {
        final hasValues = await db.scalar(
          'SELECT COUNT(*) FROM product_attribute_values WHERE store_id = ?'
          ' AND definition_id = ?',
          [input.storeId, definitionId],
        ) as int;
        if (hasValues > 0) {
          throw const OperationRejectedException(
              'تغییر نوع ویژگی دارای مقدار ثبت‌شده مجاز نیست؛ ابتدا داده‌ها را تعیین تکلیف کنید');
        }
      }
      await db.exec(
        'UPDATE attribute_definitions SET key = ?, label = ?, selection_mode = ?,'
        ' is_required = ?, number_min = ?, number_max = ?, is_archived = ?,'
        ' updated_at_utc_us = ?, version = version + 1'
        ' WHERE store_id = ? AND id = ?',
        [
          input.key.trim(),
          input.label.trim(),
          input.selectionMode,
          input.isRequired ? 1 : 0,
          input.numberMin,
          input.numberMax,
          input.deactivate ? 1 : 0,
          now,
          input.storeId,
          definitionId,
        ],
      );
    }

    // options: update existing, create new; deactivation is the safe path
    final existingOptions = await db.query(
      'SELECT id, value FROM attribute_options WHERE store_id = ? AND definition_id = ?',
      [input.storeId, definitionId],
    );
    final existingValues = {
      for (final row in existingOptions)
        row['value'] as String: row['id'] as String
    };
    for (final option in input.options) {
      final value = option.value.trim();
      final existingId = option.optionId ?? existingValues[value];
      if (existingId != null) {
        await db.exec(
          'UPDATE attribute_options SET value = ?, is_active = ?, updated_at_utc_us = ?'
          ' WHERE store_id = ? AND id = ?',
          [value, option.isActive ? 1 : 0, now, input.storeId, existingId],
        );
      } else {
        await db.exec(
          'INSERT INTO attribute_options(id, store_id, definition_id, value,'
          ' sort_order, is_active, created_at_utc_us, updated_at_utc_us)'
          ' VALUES (?, ?, ?, ?, 0, ?, ?, ?)',
          [
            newId(),
            input.storeId,
            definitionId,
            value,
            option.isActive ? 1 : 0,
            now,
            now
          ],
        );
      }
    }
    await recordCatalogEvent(db, input.storeId,
        eventType: 'master_data_changed',
        idempotencyKey: 'attribute-save-$definitionId-$now',
        payload: {'definition': definitionId},
        action: 'attribute.save',
        today: input.today,
        actorId: input.actorId);
    return definitionId;
  }
}

/// Hides (or re-shows) an inherited attribute on a subcategory (§3).
class HideInheritedAttributeUseCase extends TransactionalUseCase<String> {
  HideInheritedAttributeUseCase(super.db, this.input);

  final HideInheritedAttributeInput input;

  @override
  Future<String> action() async {
    final now = _nowUs();
    await db.exec(
      'INSERT INTO category_attribute_overrides(id, store_id, category_id,'
      ' definition_id, is_hidden, created_at_utc_us, updated_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?)'
      ' ON CONFLICT(store_id, category_id, definition_id) DO UPDATE SET'
      ' is_hidden = excluded.is_hidden, updated_at_utc_us = excluded.updated_at_utc_us',
      [
        newId(),
        input.storeId,
        input.categoryId,
        input.definitionId,
        input.hide ? 1 : 0,
        now,
        now,
      ],
    );
    return input.definitionId;
  }
}

class HideInheritedAttributeInput {
  const HideInheritedAttributeInput({
    required this.storeId,
    required this.categoryId,
    required this.definitionId,
    required this.hide,
  });

  final String storeId;
  final String categoryId;
  final String definitionId;
  final bool hide;
}

// ---------------------------------------------------------------------------
// Tags
// ---------------------------------------------------------------------------

class SaveTagUseCase extends TransactionalUseCase<String> {
  SaveTagUseCase(super.db, this.input);

  final SaveTagInput input;

  @override
  Future<String> action() async {
    final db = this.db;
    final now = _nowUs();
    if (input.name.trim().isEmpty) {
      throw const OperationRejectedException('نام برچسب نمی‌تواند خالی باشد');
    }
    String tagId;
    if (input.tagId == null) {
      tagId = newId();
      await db.exec(
        'INSERT INTO tags(id, store_id, name, is_archived, created_at_utc_us,'
        ' updated_at_utc_us, version) VALUES (?, ?, ?, 0, ?, ?, 1)',
        [tagId, input.storeId, input.name.trim(), now, now],
      );
    } else {
      tagId = input.tagId!;
      if (input.deactivate == true) {
        await db.exec(
          'UPDATE tags SET is_archived = 1, updated_at_utc_us = ?, version = version + 1'
          ' WHERE store_id = ? AND id = ?',
          [now, input.storeId, tagId],
        );
      } else {
        await db.exec(
          'UPDATE tags SET name = ?, updated_at_utc_us = ?, version = version + 1'
          ' WHERE store_id = ? AND id = ?',
          [input.name.trim(), now, input.storeId, tagId],
        );
      }
    }
    return tagId;
  }
}

class SaveTagInput {
  const SaveTagInput({
    required this.storeId,
    required this.name,
    required this.today,
    this.tagId,
    this.deactivate,
  });
  final String storeId;
  final String? tagId;
  final String name;
  final bool? deactivate;
  final PersianDate today;
}

// ---------------------------------------------------------------------------
// Pricing rules (D-157/D-162) and manual price set
// ---------------------------------------------------------------------------

class PricingRuleInput {
  const PricingRuleInput({
    required this.priceKind,
    required this.ruleType,
    this.customerGroupId,
    this.minBaseQtyScaled,
  });

  final String priceKind; // sale_1..3
  final String ruleType; // combined | customer_group | quantity_tier
  final String? customerGroupId;
  final int? minBaseQtyScaled;
}

class SavePricingRulesUseCase extends TransactionalUseCase<void> {
  SavePricingRulesUseCase(super.db, this.input);

  final SavePricingRulesInput input;

  @override
  Future<void> action() async {
    final db = this.db;
    final now = _nowUs();
    engine.validateThresholdsAscending(input.rules
        .where((r) => r.minBaseQtyScaled != null)
        .map((r) => r.minBaseQtyScaled!)
        .toList());
    for (var i = 0; i < input.rules.length; i++) {
      for (var j = i + 1; j < input.rules.length; j++) {
        final a = input.rules[i];
        final b = input.rules[j];
        if (a.ruleType == b.ruleType &&
            a.customerGroupId == b.customerGroupId &&
            a.minBaseQtyScaled == b.minBaseQtyScaled) {
          throw const OperationRejectedException(
              'دو قاعده با شرایط یکسان تعریف نمی‌شود (D-157)');
        }
      }
    }
    for (final rule in input.rules) {
      if (!const {'sale_1', 'sale_2', 'sale_3'}.contains(rule.priceKind)) {
        throw OperationRejectedException('سطح قیمت نامعتبر: ${rule.priceKind}');
      }
      switch (rule.ruleType) {
        case 'combined':
          if (rule.customerGroupId == null || rule.minBaseQtyScaled == null) {
            throw const OperationRejectedException(
                'قاعده ترکیبی هم گروه و هم آستانه تعداد لازم دارد');
          }
        case 'customer_group':
          if (rule.customerGroupId == null || rule.minBaseQtyScaled != null) {
            throw const OperationRejectedException(
                'قاعده گروه مشتری نباید آستانه تعداد داشته باشد');
          }
        case 'quantity_tier':
          if (rule.customerGroupId != null || rule.minBaseQtyScaled == null) {
            throw const OperationRejectedException(
                'قاعده آستانه تعداد نباید گروه مشتری داشته باشد');
          }
        default:
          throw OperationRejectedException(
              'نوع قاعده نامعتبر: ${rule.ruleType}');
      }
      if (rule.customerGroupId != null) {
        final group = await db.queryOne(
          'SELECT is_archived FROM customer_groups WHERE store_id = ? AND id = ?',
          [input.storeId, rule.customerGroupId],
        );
        if (group == null || (group['is_archived'] as int) == 1) {
          throw const OperationRejectedException(
              'گروه مشتری نامعتبر یا غیرفعال است');
        }
      }
    }

    await db.exec(
      'DELETE FROM pricing_rules WHERE store_id = ? AND product_id = ?',
      [input.storeId, input.productId],
    );
    for (final rule in input.rules) {
      await db.exec(
        'INSERT INTO pricing_rules(id, store_id, product_id, price_kind, rule_type,'
        ' customer_group_id, min_base_qty_scaled, is_active, created_at_utc_us,'
        ' updated_at_utc_us, version) VALUES (?, ?, ?, ?, ?, ?, ?, 1, ?, ?, 1)',
        [
          newId(),
          input.storeId,
          input.productId,
          rule.priceKind,
          rule.ruleType,
          rule.customerGroupId,
          rule.minBaseQtyScaled,
          now,
          now,
        ],
      );
    }
    await recordCatalogEvent(db, input.storeId,
        eventType: 'master_data_changed',
        idempotencyKey: 'pricing-rules-${input.productId}-$now',
        payload: {'product': input.productId, 'rule_count': input.rules.length},
        action: 'pricing.rules_save',
        today: input.today,
        actorId: input.actorId);
  }
}

class SavePricingRulesInput {
  const SavePricingRulesInput({
    required this.storeId,
    required this.productId,
    required this.rules,
    required this.today,
    this.actorId,
  });
  final String storeId;
  final String productId;
  final List<PricingRuleInput> rules;
  final PersianDate today;
  final String? actorId;
}

/// Manual price set with append-only price row + history event (D-161 review
/// acknowledgment: a new price write is the explicit user decision).
class SetProductPriceUseCase extends TransactionalUseCase<void> {
  SetProductPriceUseCase(super.db, this.input);

  final SetProductPriceInput input;

  @override
  Future<void> action() async {
    final db = this.db;
    final now = _nowUs();
    if (!const {'sale_1', 'sale_2', 'sale_3', 'purchase_reference'}
        .contains(input.priceKind)) {
      throw OperationRejectedException('سطح قیمت نامعتبر: ${input.priceKind}');
    }
    if (input.amountRial < 0) {
      throw const OperationRejectedException('مبلغ منفی پذیرفته نیست');
    }
    if (input.priceKind != 'purchase_reference' && input.amountRial == 0) {
      // D-162 (audit F-1): a zero sale price is never valid. The unset state
      // is expressed by the absence of a price row, never by a zero amount.
      throw const OperationRejectedException(
          'قیمت فروش صفر یا منفی معتبر نیست (D-162)');
    }
    final current = await db.queryOne(
      'SELECT amount_rial FROM product_prices WHERE store_id = ? AND product_id = ?'
      ' AND price_kind = ? ORDER BY effective_jy DESC, effective_jm DESC,'
      ' effective_jd DESC, created_at_utc_us DESC LIMIT 1',
      [input.storeId, input.productId, input.priceKind],
    );
    final oldAmount = current?['amount_rial'] as int?;
    if (oldAmount == input.amountRial) return;
    await db.exec(
      'INSERT INTO product_prices(id, store_id, product_id, price_kind, amount_rial,'
      ' effective_jy, effective_jm, effective_jd, created_at_utc_us, created_by)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        newId(),
        input.storeId,
        input.productId,
        input.priceKind,
        input.amountRial,
        input.today.year,
        input.today.month,
        input.today.day,
        now,
        input.actorId,
      ],
    );
    await db.exec(
      'INSERT INTO product_price_history(id, store_id, product_id, variant_id,'
      ' price_kind, old_amount_rial, new_amount_rial, change_kind, reason,'
      ' effective_jy, effective_jm, effective_jd, changed_at_utc_us, changed_by)'
      ' VALUES (?, ?, ?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        newId(),
        input.storeId,
        input.productId,
        input.priceKind,
        oldAmount,
        input.amountRial,
        'manual',
        input.reason,
        input.today.year,
        input.today.month,
        input.today.day,
        now,
        input.actorId,
      ],
    );
  }
}

class SetProductPriceInput {
  const SetProductPriceInput({
    required this.storeId,
    required this.productId,
    required this.priceKind,
    required this.amountRial,
    required this.today,
    this.reason,
    this.actorId,
  });
  final String storeId;
  final String productId;
  final String priceKind;
  final int amountRial;
  final PersianDate today;
  final String? reason;
  final String? actorId;
}

// ---------------------------------------------------------------------------
// Temporary prices (D-158/D-159)
// ---------------------------------------------------------------------------

class StartTemporaryPriceInput {
  const StartTemporaryPriceInput({
    required this.storeId,
    required this.productId,
    required this.target,
    required this.startJy,
    required this.startJm,
    required this.startJd,
    required this.endJy,
    required this.endJm,
    required this.endJd,
    required this.today,
    this.variantId,
    this.priceKind,
    this.tempDefaultPriceKind,
    this.mode,
    this.percentNumerator,
    this.percentDenominator,
    this.formulaSpecJson,
    this.amountRial,
    this.reason,
    this.actorId,
  });

  final String storeId;
  final String productId;
  final String? variantId;
  final String target; // level_amount | default_level
  final String? priceKind;
  final String? tempDefaultPriceKind;
  final String? mode; // formula | fixed
  final int? percentNumerator;
  final int? percentDenominator;
  final String? formulaSpecJson;
  final int? amountRial;
  final int startJy;
  final int startJm;
  final int startJd;
  final int endJy;
  final int endJm;
  final int endJd;
  final PersianDate today;
  final String? reason;
  final String? actorId;
}

class StartTemporaryPriceUseCase extends TransactionalUseCase<String> {
  StartTemporaryPriceUseCase(super.db, this.input);

  final StartTemporaryPriceInput input;

  @override
  Future<String> action() async {
    final db = this.db;
    final now = _nowUs();
    if (!dateTupleLessOrEqual(input.startJy, input.startJm, input.startJd,
        input.endJy, input.endJm, input.endJd)) {
      throw const OperationRejectedException(
          'پایان دوره موقت پیش از شروع آن است');
    }
    if (input.amountRial != null) {
      engine.validateSalePriceRial(input.amountRial!);
    }
    if (input.mode == 'formula') {
      if (input.formulaSpecJson == null &&
          (input.percentNumerator == null ||
              input.percentDenominator == null)) {
        throw const OperationRejectedException(
            'قیمت موقت فرمولی به فرمول یا درصد معتبر نیاز دارد');
      }
      if (input.formulaSpecJson != null) {
        PricingFormula.fromJsonSpec(input.formulaSpecJson!); // parse = validate
      }
    }

    final isDefaultTarget = input.target == 'default_level';
    int? restoreAmount;
    String? restoreDefault;
    String? restoreDefaultSource;
    if (!isDefaultTarget) {
      final current = await db.queryOne(
        'SELECT amount_rial FROM product_prices WHERE store_id = ? AND product_id = ?'
        ' AND price_kind = ? ORDER BY effective_jy DESC, effective_jm DESC,'
        ' effective_jd DESC, created_at_utc_us DESC LIMIT 1',
        [input.storeId, input.productId, input.priceKind!],
      );
      restoreAmount = current?['amount_rial'] as int? ?? 0;
    } else {
      final productRow = await db.queryOne(
        'SELECT default_price_kind FROM products WHERE store_id = ? AND id = ?',
        [input.storeId, input.productId],
      );
      final productDefault = productRow?['default_price_kind'] as String?;
      if (productDefault != null) {
        restoreDefault = productDefault;
        restoreDefaultSource = 'product';
      } else {
        final storeRow = await db.queryOne(
          'SELECT value_text FROM store_settings WHERE store_id = ? AND setting_key = ?',
          [input.storeId, CatalogSettingKeys.storeDefaultPriceLevel],
        );
        restoreDefault = storeRow?['value_text'] as String? ?? 'sale_1';
        restoreDefaultSource = 'store';
      }
    }

    final tempId = newId();
    await db.exec(
      'INSERT INTO product_price_temporaries(id, store_id, product_id, variant_id,'
      ' target, price_kind, temp_default_price_kind, mode, percent_numerator,'
      ' percent_denominator, formula_spec_json, amount_rial,'
      ' start_jy, start_jm, start_jd, end_jy, end_jm, end_jd,'
      ' restore_amount_rial, restore_default_price_kind, restore_default_source,'
      " status, reason, created_at_utc_us, updated_at_utc_us, version)"
      " VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,"
      " 'active', ?, ?, ?, 1)",
      [
        tempId,
        input.storeId,
        input.productId,
        input.variantId,
        input.target,
        input.priceKind,
        input.tempDefaultPriceKind,
        input.mode,
        input.percentNumerator,
        input.percentDenominator,
        input.formulaSpecJson,
        input.amountRial,
        input.startJy,
        input.startJm,
        input.startJd,
        input.endJy,
        input.endJm,
        input.endJd,
        restoreAmount,
        restoreDefault,
        restoreDefaultSource,
        input.reason,
        now,
        now,
      ],
    );

    // apply immediately: level amount → new append-only price row;
    // default selection → product-level override column.
    if (!isDefaultTarget) {
      final applied = await _computeTemporaryAmount(db, input);
      await db.exec(
        'INSERT INTO product_prices(id, store_id, product_id, price_kind, amount_rial,'
        ' effective_jy, effective_jm, effective_jd, created_at_utc_us, created_by)'
        ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          newId(),
          input.storeId,
          input.productId,
          input.priceKind!,
          applied,
          input.startJy,
          input.startJm,
          input.startJd,
          now,
          input.actorId,
        ],
      );
      await db.exec(
        'INSERT INTO product_price_history(id, store_id, product_id, variant_id,'
        ' price_kind, old_amount_rial, new_amount_rial, change_kind, reason,'
        ' effective_jy, effective_jm, effective_jd, changed_at_utc_us, changed_by)'
        ' VALUES (?, ?, ?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          newId(),
          input.storeId,
          input.productId,
          input.priceKind!,
          restoreAmount,
          applied,
          'temporary_start',
          input.reason,
          input.startJy,
          input.startJm,
          input.startJd,
          now,
          input.actorId,
        ],
      );
    } else {
      await db.exec(
        'UPDATE products SET default_price_kind = ?, updated_at_utc_us = ?,'
        ' version = version + 1 WHERE store_id = ? AND id = ?',
        [input.tempDefaultPriceKind, now, input.storeId, input.productId],
      );
    }
    await recordCatalogEvent(db, input.storeId,
        eventType: 'master_data_changed',
        idempotencyKey: 'temp-start-$tempId',
        payload: {'temporary': tempId},
        action: 'pricing.temporary_start',
        today: input.today,
        actorId: input.actorId,
        reason: input.reason);
    return tempId;
  }

  Future<int> _computeTemporaryAmount(
      AppDatabase db, StartTemporaryPriceInput input) async {
    if (input.mode == 'fixed') {
      return input.amountRial!;
    }
    final refs = await _references(db, input.storeId, input.productId);
    if (input.formulaSpecJson != null) {
      final formula = PricingFormula.fromJsonSpec(input.formulaSpecJson!);
      return formula.evaluateToRial(FormulaInputs(
        lastPurchaseRial: refs.lastPurchaseRial,
        wacRial: refs.weightedAverageCostRial,
        extraCostRial: refs.extraCostRial,
        taxRate: refs.taxRate,
      ).toVariables());
    }
    final base = refs.weightedAverageCostRial;
    if (base == null) {
      throw const OperationRejectedException(
          'مبنای میانگین موزون برای محاسبه موقت در دسترس نیست');
    }
    return engine.calculateProfitPercentPrice(
      baseRial: base,
      numerator: input.percentNumerator!,
      denominator: input.percentDenominator!,
    );
  }

  Future<engine.PricingReferences> _references(
      AppDatabase db, String storeId, String productId) async {
    final cost = await db.queryOne(
      'SELECT inventory_value_rial, quantity_on_hand FROM v_product_cost_latest'
      ' WHERE store_id = ? AND product_id = ?',
      [storeId, productId],
    );
    int? wac;
    if (cost != null) {
      final qty = cost['quantity_on_hand'] as int;
      final value = cost['inventory_value_rial'] as int;
      if (qty > 0) {
        wac = Rational.fromInt(value)
            .divide(Rational.fromInt(qty))
            .roundToInteger();
      }
    }
    final lastPurchase = await db.queryOne(
      'SELECT dl.unit_price_rial FROM document_lines dl'
      ' JOIN documents d ON d.store_id = dl.store_id AND d.id = dl.document_id'
      " WHERE dl.store_id = ? AND dl.product_id = ? AND dl.line_type = 'product'"
      " AND d.status = 'finalized' AND d.document_type = 'purchase'"
      ' ORDER BY d.document_jy DESC, d.document_jm DESC, d.document_jd DESC,'
      ' d.finalized_at_utc_us DESC, dl.line_no DESC LIMIT 1',
      [storeId, productId],
    );
    final manual = await db.queryOne(
      "SELECT amount_rial FROM product_prices WHERE store_id = ? AND product_id = ?"
      " AND price_kind = 'purchase_reference'"
      ' ORDER BY effective_jy DESC, effective_jm DESC, effective_jd DESC,'
      ' created_at_utc_us DESC LIMIT 1',
      [storeId, productId],
    );
    return engine.PricingReferences(
      weightedAverageCostRial: wac,
      lastPurchaseRial: lastPurchase?['unit_price_rial'] as int?,
      manualCostRial: manual?['amount_rial'] as int?,
    );
  }
}

/// Ends (or cancels) a temporary price and RESTORES the snapshotted settings
/// (D-158: restoration from the snapshot, never from current calculations).
class EndTemporaryPriceUseCase extends TransactionalUseCase<void> {
  EndTemporaryPriceUseCase(super.db, this.input);

  final EndTemporaryPriceInput input;

  @override
  Future<void> action() async {
    final db = this.db;
    final now = _nowUs();
    final temp = await db.queryOne(
      "SELECT * FROM product_price_temporaries WHERE store_id = ? AND id = ?"
      " AND status = 'active'",
      [input.storeId, input.temporaryId],
    );
    if (temp == null) {
      throw const OperationRejectedException('قیمت موقت فعالی یافت نشد');
    }
    final newStatus = input.cancel ? 'cancelled' : 'ended';

    if (temp['target'] == 'level_amount') {
      final kind = temp['price_kind'] as String;
      final restore = temp['restore_amount_rial'] as int? ?? 0;
      await db.exec(
        'INSERT INTO product_prices(id, store_id, product_id, price_kind, amount_rial,'
        ' effective_jy, effective_jm, effective_jd, created_at_utc_us, created_by)'
        ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          newId(),
          input.storeId,
          temp['product_id'] as String,
          kind,
          restore,
          input.today.year,
          input.today.month,
          input.today.day,
          now,
          input.actorId,
        ],
      );
      await db.exec(
        'INSERT INTO product_price_history(id, store_id, product_id, variant_id,'
        ' price_kind, old_amount_rial, new_amount_rial, change_kind, reason,'
        ' effective_jy, effective_jm, effective_jd, changed_at_utc_us, changed_by)'
        ' VALUES (?, ?, ?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          newId(),
          input.storeId,
          temp['product_id'] as String,
          kind,
          null,
          restore,
          'temporary_end_restore',
          input.reason ??
              (input.cancel ? 'لغو قیمت موقت' : 'پایان دوره قیمت موقت'),
          input.today.year,
          input.today.month,
          input.today.day,
          now,
          input.actorId,
        ],
      );
    } else {
      final source = temp['restore_default_source'] as String?;
      final restored = temp['restore_default_price_kind'] as String?;
      if (source == 'product') {
        await db.exec(
          'UPDATE products SET default_price_kind = ?, updated_at_utc_us = ?,'
          ' version = version + 1 WHERE store_id = ? AND id = ?',
          [restored, now, input.storeId, temp['product_id'] as String],
        );
      } else {
        await db.exec(
          'UPDATE products SET default_price_kind = NULL, updated_at_utc_us = ?,'
          ' version = version + 1 WHERE store_id = ? AND id = ?',
          [now, input.storeId, temp['product_id'] as String],
        );
      }
    }
    await db.exec(
      'UPDATE product_price_temporaries SET status = ?, updated_at_utc_us = ?,'
      ' version = version + 1 WHERE store_id = ? AND id = ?',
      [newStatus, now, input.storeId, input.temporaryId],
    );
    await recordCatalogEvent(db, input.storeId,
        eventType: 'master_data_changed',
        idempotencyKey: 'temp-end-${input.temporaryId}-$now',
        payload: {'temporary': input.temporaryId, 'status': newStatus},
        action:
            input.cancel ? 'pricing.temporary_cancel' : 'pricing.temporary_end',
        today: input.today,
        actorId: input.actorId,
        reason: input.reason);
  }
}

class EndTemporaryPriceInput {
  const EndTemporaryPriceInput({
    required this.storeId,
    required this.temporaryId,
    required this.today,
    this.cancel = false,
    this.reason,
    this.actorId,
  });
  final String storeId;
  final String temporaryId;
  final PersianDate today;
  final bool cancel;
  final String? reason;
  final String? actorId;
}

// ---------------------------------------------------------------------------
// Variant setup (categories doc §4 — real combinations only)
// ---------------------------------------------------------------------------

class VariantAxisInput {
  const VariantAxisInput({required this.name, required this.values});
  final String name;
  final List<String> values;
}

class VariantCombinationInput {
  const VariantCombinationInput({
    required this.valuesByAxis, // axis name -> value string
    this.variantCode,
    this.isActive = true,
  });
  final Map<String, String> valuesByAxis;
  final String? variantCode;
  final bool isActive;
}

class SaveVariantSetupInput {
  const SaveVariantSetupInput({
    required this.storeId,
    required this.productId,
    required this.enabled,
    required this.axes,
    required this.combinations,
    required this.today,
    this.actorId,
  });

  final String storeId;
  final String productId;
  final bool enabled;
  final List<VariantAxisInput> axes;
  final List<VariantCombinationInput> combinations;
  final PersianDate today;
  final String? actorId;
}

class SaveVariantSetupUseCase extends TransactionalUseCase<void> {
  SaveVariantSetupUseCase(super.db, this.input);

  final SaveVariantSetupInput input;

  @override
  Future<void> action() async {
    final db = this.db;
    final now = _nowUs();

    if (input.enabled && input.axes.isEmpty) {
      throw const OperationRejectedException(
          'برای فعال‌سازی تنوع، ویژگی‌های تنوع را تعریف کنید');
    }
    for (final axis in input.axes) {
      if (axis.name.trim().isEmpty || axis.values.isEmpty) {
        throw const OperationRejectedException(
            'نام محور تنوع و مقادیر آن الزامی است');
      }
    }

    final existingAxes = await db.query(
      'SELECT id, name FROM product_variant_axes WHERE store_id = ? AND product_id = ?',
      [input.storeId, input.productId],
    );
    final axisIds = <String, String>{
      for (final row in existingAxes) row['name'] as String: row['id'] as String
    };
    for (final axis in input.axes) {
      if (axisIds.containsKey(axis.name.trim())) continue;
      final id = newId();
      await db.exec(
        'INSERT INTO product_variant_axes(id, store_id, product_id, name,'
        ' sort_order, is_archived, created_at_utc_us, updated_at_utc_us, version)'
        ' VALUES (?, ?, ?, ?, 0, 0, ?, ?, 1)',
        [id, input.storeId, input.productId, axis.name.trim(), now, now],
      );
      axisIds[axis.name.trim()] = id;
    }
    final valueIds = <String, String>{};
    final axisValueRows = await db.query(
      'SELECT av.id, av.value, av.axis_id FROM product_variant_axis_values av'
      ' JOIN product_variant_axes a ON a.store_id = av.store_id AND a.id = av.axis_id'
      ' WHERE av.store_id = ? AND a.product_id = ?',
      [input.storeId, input.productId],
    );
    for (final row in axisValueRows) {
      valueIds['${row['axis_id']}\u0000${row['value']}'] = row['id'] as String;
    }
    for (final axis in input.axes) {
      final axisId = axisIds[axis.name.trim()]!;
      for (final value in axis.values) {
        final key = '$axisId\u0000${value.trim()}';
        if (valueIds.containsKey(key)) continue;
        final id = newId();
        await db.exec(
          'INSERT INTO product_variant_axis_values(id, store_id, axis_id, value,'
          ' sort_order, is_active, created_at_utc_us, updated_at_utc_us)'
          ' VALUES (?, ?, ?, ?, 0, 1, ?, ?)',
          [id, input.storeId, axisId, value.trim(), now, now],
        );
        valueIds[key] = id;
      }
    }

    // ONLY explicitly selected real combinations (§4: no Cartesian generation)
    for (final combination in input.combinations) {
      final optionRows = <(String, String)>[];
      for (final entry in combination.valuesByAxis.entries) {
        final axisId = axisIds[entry.key.trim()];
        final valueId = valueIds['$axisId\u0000${entry.value.trim()}'];
        if (axisId == null || valueId == null) {
          throw OperationRejectedException(
              'ترکیب تنوع به محور/مقدار تعریف‌نشده ارجاع دارد: ${entry.key}');
        }
        optionRows.add((axisId, valueId));
      }
      if (optionRows.isEmpty) continue;
      final existingVariant = await _findExistingVariant(db, optionRows);
      if (existingVariant != null) {
        throw const OperationRejectedException(
            'این ترکیب تنوع قبلاً ایجاد شده است');
      }
      final newVariantId = newId();
      await db.exec(
        'INSERT INTO product_variants(id, store_id, product_id, variant_code,'
        ' is_active, created_at_utc_us, updated_at_utc_us, version)'
        ' VALUES (?, ?, ?, ?, ?, ?, ?, 1)',
        [
          newVariantId,
          input.storeId,
          input.productId,
          combination.variantCode?.trim(),
          combination.isActive ? 1 : 0,
          now,
          now,
        ],
      );
      for (final (axisId, valueId) in optionRows) {
        await db.exec(
          'INSERT INTO product_variant_options(id, store_id, variant_id, axis_id,'
          ' value_id, created_at_utc_us) VALUES (?, ?, ?, ?, ?, ?)',
          [newId(), input.storeId, newVariantId, axisId, valueId, now],
        );
      }
    }

    if (!input.enabled) {
      await db.exec(
        'UPDATE product_variants SET is_active = 0, updated_at_utc_us = ?'
        ' WHERE store_id = ? AND product_id = ?',
        [now, input.storeId, input.productId],
      );
    }
    await recordCatalogEvent(db, input.storeId,
        eventType: 'master_data_changed',
        idempotencyKey: 'variant-setup-${input.productId}-$now',
        payload: {'product': input.productId, 'enabled': input.enabled},
        action: 'variant.setup',
        today: input.today,
        actorId: input.actorId);
  }

  Future<String?> _findExistingVariant(
      AppDatabase db, List<(String, String)> optionRows) async {
    final candidates = await db.query(
      'SELECT v.id,'
      ' (SELECT COUNT(*) FROM product_variant_options po'
      '   WHERE po.store_id = v.store_id AND po.variant_id = v.id) AS option_count'
      ' FROM product_variants v WHERE v.store_id = ? AND v.product_id = ?',
      [input.storeId, input.productId],
    );
    for (final candidate in candidates) {
      if ((candidate['option_count'] as int) != optionRows.length) continue;
      var matchesAll = true;
      for (final (axisId, valueId) in optionRows) {
        final match = await db.scalar(
          'SELECT 1 FROM product_variant_options WHERE store_id = ?'
          ' AND variant_id = ? AND axis_id = ? AND value_id = ? LIMIT 1',
          [input.storeId, candidate['id'] as String, axisId, valueId],
        );
        if (match == null) {
          matchesAll = false;
          break;
        }
      }
      if (matchesAll) return candidate['id'] as String;
    }
    return null;
  }
}

/// Deactivates/reactivates a variant (safe lifecycle; history preserved).
class SetVariantActiveUseCase extends TransactionalUseCase<void> {
  SetVariantActiveUseCase(super.db, this.input);

  final SetVariantActiveInput input;

  @override
  Future<void> action() async {
    final now = _nowUs();
    await db.exec(
      'UPDATE product_variants SET is_active = ?, updated_at_utc_us = ?,'
      ' version = version + 1 WHERE store_id = ? AND id = ?',
      [input.isActive ? 1 : 0, now, input.storeId, input.variantId],
    );
  }
}

class SetVariantActiveInput {
  const SetVariantActiveInput({
    required this.storeId,
    required this.variantId,
    required this.isActive,
  });
  final String storeId;
  final String variantId;
  final bool isActive;
}

/// Independent variant price (same three-level structure, append-only).
class SetVariantPriceInput {
  const SetVariantPriceInput({
    required this.storeId,
    required this.variantId,
    required this.priceKind,
    required this.amountRial,
    required this.today,
    this.reason,
    this.actorId,
  });
  final String storeId;
  final String variantId;
  final String priceKind;
  final int amountRial;
  final PersianDate today;
  final String? reason;
  final String? actorId;
}

class SetVariantPriceUseCase extends TransactionalUseCase<void> {
  SetVariantPriceUseCase(super.db, this.input);

  final SetVariantPriceInput input;

  @override
  Future<void> action() async {
    final db = this.db;
    final now = _nowUs();
    if (!const {'sale_1', 'sale_2', 'sale_3'}.contains(input.priceKind)) {
      throw OperationRejectedException('سطح قیمت نامعتبر: ${input.priceKind}');
    }
    engine.validateSalePriceRial(input.amountRial);
    final variant = await db.queryOne(
      'SELECT product_id FROM product_variants WHERE store_id = ? AND id = ?',
      [input.storeId, input.variantId],
    );
    if (variant == null) {
      throw const OperationRejectedException('تنوع یافت نشد');
    }
    final current = await db.queryOne(
      'SELECT amount_rial FROM product_variant_prices WHERE store_id = ?'
      ' AND variant_id = ? AND price_kind = ?'
      ' ORDER BY effective_jy DESC, effective_jm DESC, effective_jd DESC,'
      ' created_at_utc_us DESC LIMIT 1',
      [input.storeId, input.variantId, input.priceKind],
    );
    final oldAmount = current?['amount_rial'] as int?;
    if (oldAmount == input.amountRial) return;
    await db.exec(
      'INSERT INTO product_variant_prices(id, store_id, variant_id, price_kind,'
      ' amount_rial, effective_jy, effective_jm, effective_jd, created_at_utc_us,'
      ' created_by) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        newId(),
        input.storeId,
        input.variantId,
        input.priceKind,
        input.amountRial,
        input.today.year,
        input.today.month,
        input.today.day,
        now,
        input.actorId,
      ],
    );
    await db.exec(
      'INSERT INTO product_price_history(id, store_id, product_id, variant_id,'
      ' price_kind, old_amount_rial, new_amount_rial, change_kind, reason,'
      ' effective_jy, effective_jm, effective_jd, changed_at_utc_us, changed_by)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        newId(),
        input.storeId,
        variant['product_id'] as String,
        input.variantId,
        input.priceKind,
        oldAmount,
        input.amountRial,
        'manual',
        input.reason,
        input.today.year,
        input.today.month,
        input.today.day,
        now,
        input.actorId,
      ],
    );
  }
}
