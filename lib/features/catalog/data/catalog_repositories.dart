// Module 3 catalog/pricing read repositories over explicit SQL.
//
// Reads run against the authoritative schema/views (guard triggers shipped in
// the migrations stay the write-side enforcement). Derived values (stock,
// inventory value) come from ledger-derived views only — never a cached
// balance column (database/README.md data contracts). Inventory VALUE joins
// the store-wide WAC snapshot (D-111); per-warehouse value splits the
// snapshot proportionally with exact rational arithmetic, rounding per row at
// the final display stage (D-014).
import '../../../core/database/app_database.dart';
import '../../../core/database/db_access.dart';
import '../../../core/ids/ids.dart' as ids;
import '../domain/attribute_rules.dart';
import '../domain/pricing_engine.dart';
import '../domain/rational.dart';

/// Effective definition rows for a category (audit F-4): the own definitions
/// plus the inherited ones from the ancestor chain (farthest ancestor first),
/// minus the definitions hidden by an override on THIS category. An own
/// definition shadows an inherited one with the same key+value type; a nearer
/// ancestor shadows a farther one. Order: inherited first (Package §18.6
/// «ارث‌رسیده» group), then own.
///
/// ONE shared implementation for the read repository and the write use cases
/// so validation and saving see exactly the same effective set (D-163/D-164:
/// inheritance and overrides must apply in validation AND saving).
Future<List<Map<String, Object?>>> queryEffectiveDefinitionRows(
    AppDatabase db, String storeId, String categoryId) async {
  final chain = await db.query(
    'WITH RECURSIVE chain(id, depth) AS ('
    ' SELECT id, 0 FROM categories WHERE store_id = ? AND id = ?'
    ' UNION ALL'
    ' SELECT c.parent_id, chain.depth + 1 FROM categories c'
    ' JOIN chain ON c.id = chain.id AND c.store_id = ?'
    '  AND c.parent_id IS NOT NULL'
    ') SELECT id, depth FROM chain ORDER BY depth DESC',
    [storeId, categoryId, storeId],
  );
  if (chain.isEmpty) return const [];
  // chain is ordered farthest ancestor first; the LAST row is the category
  // itself (depth 0).
  final selfId = chain.last['id'] as String;
  final seenKeys = <String>{};

  // Own definitions win the key+type shadowing, so they are collected first;
  // they are appended last for the inherited-first display order. Overrides
  // are meaningless for own definitions and are ignored here.
  final own = <Map<String, Object?>>[];
  for (final row in await _definitionsOfCategory(db, storeId, selfId, selfId)) {
    final key = '${row['key']}\u0000${row['value_type']}';
    if (seenKeys.add(key)) {
      own.add({...row, 'origin': 'own'});
    }
  }

  final inherited = <Map<String, Object?>>[];
  for (final ancestor in chain) {
    final ancestorId = ancestor['id'] as String;
    if (ancestorId == selfId) continue;
    for (final row
        in await _definitionsOfCategory(db, storeId, ancestorId, selfId)) {
      if ((row['is_hidden'] as int) == 1) continue;
      final key = '${row['key']}\u0000${row['value_type']}';
      if (seenKeys.add(key)) {
        inherited.add({...row, 'origin': 'inherited'});
      }
    }
  }
  return [...inherited, ...own];
}

Future<List<Map<String, Object?>>> _definitionsOfCategory(
    AppDatabase db,
    String storeId,
    String definitionCategoryId,
    String viewerCategoryId) async {
  return db.query(
    'SELECT d.id, d.category_id, d.key, d.label, d.value_type, d.selection_mode,'
    ' d.is_required, d.number_min, d.number_max, d.is_archived,'
    ' COALESCE((SELECT o.is_hidden FROM category_attribute_overrides o'
    '  WHERE o.store_id = d.store_id AND o.definition_id = d.id'
    "  AND o.category_id = ?), 0) AS is_hidden"
    ' FROM attribute_definitions d'
    ' WHERE d.store_id = ? AND d.category_id = ?'
    " AND (d.is_archived = 0 OR EXISTS (SELECT 1 FROM product_attribute_values av"
    "   WHERE av.store_id = d.store_id AND av.definition_id = d.id AND av.is_legacy = 0))"
    ' ORDER BY d.sort_order, d.label COLLATE NOCASE',
    [viewerCategoryId, storeId, definitionCategoryId],
  );
}

/// Compact serialized form of one stored attribute-value row for the D-141
/// change history (before/after values). The option VALUE string is resolved
/// when joined so events stay human-readable. Shared with the write use cases
/// so the recorded history uses one canonical serialization.
String serializeAttributeValueRow(Map<String, Object?> row) {
  final parts = <String>[];
  if (row['option_value'] != null) parts.add('option=${row['option_value']}');
  if (row['value_text'] != null) parts.add('text=${row['value_text']}');
  if (row['value_integer'] != null) {
    parts.add('number=${row['value_integer']}');
  }
  if (row['value_jy'] != null) {
    parts.add('date=${row['value_jy']}/${row['value_jm']}/${row['value_jd']}');
  }
  return parts.isEmpty ? '' : parts.join('; ');
}

/// One product row for the list (compact/card/grid/table consumers).
class ProductListRow {
  const ProductListRow({
    required this.id,
    required this.name,
    required this.internalCode,
    required this.isArchived,
    required this.categoryId,
    required this.categoryName,
    required this.baseUnitName,
    required this.onHandScaled,
    required this.minimumStockScaled,
    required this.sale1Rial,
    required this.hasSale1Price,
    required this.needsPrice,
    required this.sale1NeedsReview,
    required this.inventoryValueRial,
    required this.updatedAtUtcUs,
  });

  final String id;
  final String name;
  final String internalCode;
  final bool isArchived;
  final String categoryId;
  final String categoryName;
  final String baseUnitName;

  /// Quantity on hand at the product's base precision. When [warehouseId]
  /// filters the list this is the selected warehouse's quantity, otherwise
  /// the store-wide total.
  final int onHandScaled;
  final int minimumStockScaled;

  /// Current sale_1 amount in Rial. An UNSET level (no price row, or the
  /// append-only unset-marker row) shows as «نیازمند تعیین قیمت» — unset is
  /// never a stored zero sale price (D-162 audit separation).
  final int sale1Rial;
  final bool hasSale1Price;
  final bool needsPrice;

  /// D-161: the sale_1 level is a manual price whose last write precedes the
  /// latest purchase-reference write — the list must flag it for review.
  final bool sale1NeedsReview;

  /// Authoritative inventory value at cost for the requested scope.
  final int inventoryValueRial;
  final int updatedAtUtcUs;
}

class ProductListSummary {
  const ProductListSummary({required this.count, required this.valueRial});
  final int count;
  final int valueRial;
}

class ProductListQuery {
  const ProductListQuery({
    required this.storeId,
    this.searchText,
    this.categoryId,
    this.includeSubcategories = true,
    this.warehouseId,
    this.includeArchived = false,
    this.archivedOnly = false,
    this.stockStatus = 'all', // all | in_stock | out_of_stock | below_minimum
    this.sort = 'name_asc',
    // name_asc | stock_asc | price_asc | newest | best_selling | last_sold
    this.attributeFilters = const {},
  });

  final String storeId;
  final String? searchText;
  final String? categoryId;
  final bool includeSubcategories;
  final String? warehouseId;
  final bool includeArchived;
  final bool archivedOnly;
  final String stockStatus;
  final String sort;

  /// Attribute-chip filters: definitionId -> match tokens (option ids or raw
  /// text values, matched against option_id/value_text respectively).
  final Map<String, Set<String>> attributeFilters;
}

class CatalogReadRepository {
  CatalogReadRepository(this._db);

  final AppDatabase _db;

  // ---------------------------------------------------------------- products

  Future<List<String>> categorySubtreeIds(
      String storeId, String categoryId) async {
    final rows = await _db.query(
      'WITH RECURSIVE subtree(id) AS ('
      ' SELECT id FROM categories WHERE store_id = ? AND id = ?'
      ' UNION ALL'
      ' SELECT c.id FROM categories c'
      ' JOIN subtree st ON c.parent_id = st.id AND c.store_id = ?'
      ') SELECT id FROM subtree',
      [storeId, categoryId, storeId],
    );
    return rows.map((r) => r['id'] as String).toList();
  }

  /// Lists products for the approved filters. Quantity/value come from
  /// ledger-derived sources only.
  Future<(List<ProductListRow>, ProductListSummary)> listProducts(
      ProductListQuery q) async {
    final search = q.searchText == null || q.searchText!.trim().isEmpty
        ? null
        : q.searchText!.trim();
    final categoryIds = <String>[];
    if (q.categoryId != null) {
      if (q.includeSubcategories) {
        categoryIds.addAll(await categorySubtreeIds(q.storeId, q.categoryId!));
      } else {
        categoryIds.add(q.categoryId!);
      }
    }

    // Stock scope: per-warehouse or store-wide total (stock_movements only).
    // The warehouse parameter is bound by POSITION, so every occurrence of
    // [stockExpr] in the final SQL (one in the SELECT list, plus each copy
    // re-interpolated into a stockStatus WHERE clause) contributes one
    // placeholder in SQL order; [params] mirrors that order exactly.
    final warehouseId = q.warehouseId;
    final stockExpr = warehouseId == null
        ? '(SELECT COALESCE(SUM(m.quantity_delta),0) FROM stock_movements m'
            ' WHERE m.store_id = p.store_id AND m.product_id = p.id)'
        : '(SELECT COALESCE(SUM(m.quantity_delta),0) FROM stock_movements m'
            ' WHERE m.store_id = p.store_id AND m.product_id = p.id'
            ' AND m.warehouse_id = ?)';
    var stockPlaceholdersAhead = 0; // placeholders inside the SELECT list
    if (warehouseId != null) stockPlaceholdersAhead = 1;

    // Current sale_1 price: latest effective row at or before today.
    final priceExpr = '(SELECT amount_rial FROM product_prices pp'
        ' WHERE pp.store_id = p.store_id AND pp.product_id = p.id'
        " AND pp.price_kind = 'sale_1'"
        ' ORDER BY pp.effective_jy DESC, pp.effective_jm DESC, pp.effective_jd DESC,'
        ' pp.created_at_utc_us DESC LIMIT 1)';
    final sale1WrittenExpr = '(SELECT created_at_utc_us FROM product_prices pp'
        ' WHERE pp.store_id = p.store_id AND pp.product_id = p.id'
        " AND pp.price_kind = 'sale_1'"
        ' ORDER BY pp.effective_jy DESC, pp.effective_jm DESC, pp.effective_jd DESC,'
        ' pp.created_at_utc_us DESC LIMIT 1)';

    // Parameters are assembled in SQL placeholder order: the SELECT-list
    // stock placeholder (when a warehouse filter is active) comes FIRST.
    final params = <Object?>[
      for (var i = 0; i < stockPlaceholdersAhead; i++) warehouseId,
    ];
    final where = <String>['p.store_id = ?'];
    params.add(q.storeId);
    if (q.archivedOnly) {
      where.add('p.is_archived = 1');
    } else if (!q.includeArchived) {
      where.add('p.is_archived = 0');
    }
    if (search != null) {
      where.add('(p.name LIKE ? OR p.internal_code LIKE ? OR EXISTS ('
          'SELECT 1 FROM product_barcodes b WHERE b.store_id = p.store_id'
          ' AND b.product_id = p.id AND b.barcode LIKE ?))');
      final like = '%$search%';
      params.addAll([like, like, like]);
    }
    if (categoryIds.isNotEmpty) {
      where.add(
          'p.category_id IN (${List.filled(categoryIds.length, '?').join(',')})');
      params.addAll(categoryIds);
    }
    if (q.stockStatus == 'in_stock') {
      where.add('$stockExpr > 0');
      if (warehouseId != null) params.add(warehouseId);
    } else if (q.stockStatus == 'out_of_stock') {
      where.add('$stockExpr <= 0');
      if (warehouseId != null) params.add(warehouseId);
    } else if (q.stockStatus == 'below_minimum') {
      // [stockExpr] appears twice in this clause; each copy carries its own
      // warehouse placeholder when a warehouse filter is active.
      where.add(
          '$stockExpr > 0 AND $stockExpr < COALESCE((SELECT ws.minimum_stock_qty'
          ' FROM product_warehouse_settings ws WHERE ws.store_id = p.store_id'
          ' AND ws.product_id = p.id AND ws.warehouse_id = ?),'
          ' COALESCE(p.minimum_stock_qty, 0))');
      if (warehouseId != null) {
        params
          ..add(warehouseId)
          ..add(warehouseId);
      }
      params.add(q.warehouseId);
    }
    q.attributeFilters.forEach((definitionId, tokens) {
      if (tokens.isEmpty) return;
      final placeholderList = List.filled(tokens.length, '?').join(',');
      where.add('EXISTS (SELECT 1 FROM product_attribute_values av'
          ' WHERE av.store_id = p.store_id AND av.product_id = p.id'
          ' AND av.definition_id = ? AND av.is_legacy = 0'
          ' AND (av.option_id IN ($placeholderList)'
          ' OR av.value_text IN ($placeholderList)))');
      params.add(definitionId);
      params.addAll(tokens);
      params.addAll(tokens);
    });

    final orderBy = switch (q.sort) {
      'stock_asc' => 'on_hand ASC, p.name COLLATE NOCASE ASC, p.id ASC',
      'price_asc' => 'sale1 ASC, p.name COLLATE NOCASE ASC, p.id ASC',
      'newest' => 'p.created_at_utc_us DESC, p.id ASC',
      'best_selling' => 'sold_qty DESC, p.name COLLATE NOCASE ASC, p.id ASC',
      'last_sold' =>
        'last_sold_at IS NOT NULL DESC, last_sold_at DESC, p.name COLLATE NOCASE ASC, p.id ASC',
      _ => 'p.name COLLATE NOCASE ASC, p.internal_code ASC, p.id ASC',
    };

    final sql = 'SELECT p.id, p.name, p.internal_code, p.is_archived,'
        " COALESCE(p.category_id, '') AS category_id,"
        " COALESCE((SELECT c.name FROM categories c WHERE c.store_id = p.store_id"
        "  AND c.id = p.category_id), '') AS category_name,"
        " COALESCE((SELECT u.name_fa FROM units u WHERE u.id = p.base_unit_id), '')"
        "  AS base_unit_name,"
        ' p.quantity_precision, COALESCE(p.minimum_stock_qty, 0) AS minimum_stock_qty,'
        ' p.created_at_utc_us, p.updated_at_utc_us,'
        ' $stockExpr AS on_hand,'
        ' $priceExpr AS sale1,'
        ' $sale1WrittenExpr AS sale1_written_at,'
        ' (SELECT pm.method FROM product_pricing_methods pm'
        "  WHERE pm.store_id = p.store_id AND pm.product_id = p.id"
        "  AND pm.price_kind = 'sale_1') AS sale1_method,"
        ' (SELECT MAX(ppr.created_at_utc_us) FROM product_prices ppr'
        "  WHERE ppr.store_id = p.store_id AND ppr.product_id = p.id"
        "  AND ppr.price_kind = 'purchase_reference') AS ref_written_at,"
        ' (SELECT s.quantity_on_hand FROM v_product_cost_latest s'
        '  WHERE s.store_id = p.store_id AND s.product_id = p.id) AS cost_qty,'
        ' (SELECT s.inventory_value_rial FROM v_product_cost_latest s'
        '  WHERE s.store_id = p.store_id AND s.product_id = p.id) AS cost_value,'
        ' (SELECT COALESCE(SUM(dl.quantity_scaled),0) FROM document_lines dl'
        '  JOIN documents d ON d.store_id = dl.store_id AND d.id = dl.document_id'
        "  WHERE dl.store_id = p.store_id AND dl.product_id = p.id"
        "  AND dl.line_type = 'product' AND d.status = 'finalized'"
        "  AND d.document_type = 'sale') AS sold_qty,"
        ' (SELECT MAX(d.document_jy * 10000 + d.document_jm * 100 + d.document_jd)'
        '  FROM document_lines dl'
        '  JOIN documents d ON d.store_id = dl.store_id AND d.id = dl.document_id'
        "  WHERE dl.store_id = p.store_id AND dl.product_id = p.id"
        "  AND dl.line_type = 'product' AND d.status = 'finalized'"
        "  AND d.document_type = 'sale') AS last_sold_at"
        ' FROM products p'
        " WHERE ${where.join(' AND ')}"
        ' ORDER BY $orderBy';
    final rows = await _db.query(sql, params);

    final products = <ProductListRow>[];
    Rational totalValue = Rational.fromInt(0);
    for (final row in rows) {
      final costQty = row['cost_qty'] as int?;
      final costValue = row['cost_value'] as int?;
      final onHand = row['on_hand'] as int;
      var valueRial = 0;
      if (costValue != null && costQty != null && costQty > 0 && onHand > 0) {
        if (q.warehouseId == null) {
          valueRial = costValue;
        } else {
          // exact proportional split of the authoritative store-wide value
          valueRial = Rational.fromInt(costValue)
              .multiply(Rational.fromInt(onHand))
              .divide(Rational.fromInt(costQty))
              .roundToInteger();
        }
      }
      totalValue = totalValue.add(Rational.fromInt(valueRial));
      final sale1 = row['sale1'] as int? ?? 0;
      final hasPrice = sale1 > 0;
      // D-161: a manual sale_1 whose write precedes the latest purchase-
      // reference write needs review (shared domain rule, one reference).
      final sale1Method = row['sale1_method'] as String?;
      final sale1NeedsReview = hasPrice
          ? manualLevelNeedsReview(
              isManual: sale1Method == null || sale1Method == 'manual',
              levelWrittenAtUtcUs: row['sale1_written_at'] as int?,
              latestReferenceWrittenAtUtcUs: row['ref_written_at'] as int?,
            )
          : false;
      products.add(ProductListRow(
        id: row['id'] as String,
        name: row['name'] as String,
        internalCode: row['internal_code'] as String? ?? '',
        isArchived: (row['is_archived'] as int) == 1,
        categoryId: row['category_id'] as String,
        categoryName: row['category_name'] as String,
        baseUnitName: row['base_unit_name'] as String,
        onHandScaled: onHand,
        minimumStockScaled: row['minimum_stock_qty'] as int,
        sale1Rial: sale1,
        hasSale1Price: hasPrice,
        needsPrice: !hasPrice,
        sale1NeedsReview: sale1NeedsReview,
        inventoryValueRial: valueRial,
        updatedAtUtcUs: row['updated_at_utc_us'] as int,
      ));
    }
    // exact rational sum, rounded once at the end (D-014)
    return (
      products,
      ProductListSummary(
          count: products.length, valueRial: totalValue.roundToInteger())
    );
  }

  Future<Map<String, Object?>?> productById(String storeId, String productId) =>
      _db.queryOne(
        'SELECT id, internal_code, name, category_id, brand_id, base_unit_id,'
        ' quantity_precision, minimum_stock_qty, minimum_sale_price_rial,'
        ' default_price_kind, notes, is_archived, created_at_utc_us, updated_at_utc_us'
        ' FROM products WHERE store_id = ? AND id = ?',
        [storeId, productId],
      );

  // -------------------------------------------------------------- categories

  Future<List<Map<String, Object?>>> listCategories(String storeId) =>
      _db.query(
        'SELECT id, parent_id, name, is_archived, sort_order, created_at_utc_us,'
        ' updated_at_utc_us,'
        ' (SELECT COUNT(*) FROM products p WHERE p.store_id = c.store_id'
        "  AND p.category_id = c.id) AS product_count,"
        ' (SELECT COUNT(*) FROM categories s WHERE s.store_id = c.store_id'
        "  AND s.parent_id = c.id) AS child_count"
        ' FROM categories c WHERE store_id = ?'
        ' ORDER BY sort_order, name COLLATE NOCASE',
        [storeId],
      );

  /// Returns (categoryId, created) for the protected default category.
  Future<(String, bool)> ensureUncategorizedCategory(String storeId) async {
    final existing = await _db.queryOne(
      'SELECT s.value_text AS id FROM store_settings s'
      " WHERE s.store_id = ? AND s.setting_key = 'catalog.uncategorized_category_id'",
      [storeId],
    );
    if (existing != null) {
      final row = await _db.queryOne(
          'SELECT id FROM categories WHERE store_id = ? AND id = ?',
          [storeId, existing['id']]);
      if (row != null) return (existing['id'] as String, false);
    }
    final id = ids.newId();
    final now = DateTime.now().microsecondsSinceEpoch;
    await _db.exec(
      'INSERT INTO categories(id, store_id, parent_id, name, sort_order, is_archived,'
      ' created_at_utc_us, updated_at_utc_us, version) VALUES (?, ?, NULL, ?, 0, 0, ?, ?, 1)',
      [id, storeId, 'دسته‌بندی‌نشده', now, now],
    );
    await _db.exec(
      'INSERT INTO store_settings(store_id, setting_key, value_type, value_text,'
      ' updated_at_utc_us) VALUES (?, ?, ?, ?, ?)'
      ' ON CONFLICT(store_id, setting_key) DO UPDATE SET value_text = excluded.value_text,'
      ' updated_at_utc_us = excluded.updated_at_utc_us',
      [storeId, 'catalog.uncategorized_category_id', 'text', id, now],
    );
    return (id, true);
  }

  // ------------------------------------------------------------------- tags

  Future<List<Map<String, Object?>>> listTags(String storeId) => _db.query(
        'SELECT t.id, t.name, t.is_archived,'
        " (SELECT COUNT(*) FROM product_tag_links l WHERE l.store_id = t.store_id"
        "  AND l.tag_id = t.id) AS product_count"
        ' FROM tags t WHERE t.store_id = ? ORDER BY t.name COLLATE NOCASE',
        [storeId],
      );

  Future<List<String>> productTagIds(String storeId, String productId) async {
    final rows = await _db.query(
      'SELECT tag_id FROM product_tag_links WHERE store_id = ? AND product_id = ?',
      [storeId, productId],
    );
    return rows.map((r) => r['tag_id'] as String).toList();
  }

  // -------------------------------------------------------------- attributes

  /// Effective definitions for a category: own + inherited minus hidden
  /// overrides. Delegates to the ONE shared implementation so the write side
  /// (validation and saving) sees exactly the same effective set (audit F-4).
  Future<List<EffectiveDefinition>> effectiveDefinitions(
      String storeId, String categoryId) async {
    final rows = await queryEffectiveDefinitionRows(_db, storeId, categoryId);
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

  Future<List<Map<String, Object?>>> attributeDefinitionsForCategory(
          String storeId, String categoryId) =>
      _db.query(
        'SELECT d.id, d.key, d.label, d.value_type, d.selection_mode, d.is_required,'
        ' d.number_min, d.number_max, d.sort_order, d.is_archived, d.created_at_utc_us,'
        ' d.updated_at_utc_us,'
        " (SELECT COUNT(*) FROM product_attribute_values v"
        "  WHERE v.store_id = d.store_id AND v.definition_id = d.id AND v.is_legacy = 0)"
        "  AS active_value_count"
        ' FROM attribute_definitions d WHERE d.store_id = ? AND d.category_id = ?'
        ' ORDER BY d.sort_order, d.label COLLATE NOCASE',
        [storeId, categoryId],
      );

  Future<List<Map<String, Object?>>> attributeOptions(
          String storeId, String definitionId) =>
      _db.query(
        'SELECT id, value, sort_order, is_active FROM attribute_options'
        ' WHERE store_id = ? AND definition_id = ?'
        ' ORDER BY sort_order, value COLLATE NOCASE',
        [storeId, definitionId],
      );

  Future<List<ProductAttributeValueView>> productAttributeValues(
      String storeId, String productId) async {
    final rows = await _db.query(
      'SELECT v.id, v.definition_id, v.option_id, v.value_text, v.value_integer,'
      ' v.value_jy, v.value_jm, v.value_jd, v.is_legacy,'
      ' o.value AS option_value'
      ' FROM product_attribute_values v'
      ' LEFT JOIN attribute_options o ON o.store_id = v.store_id AND o.id = v.option_id'
      ' WHERE v.store_id = ? AND v.product_id = ?'
      ' ORDER BY v.definition_id, v.id',
      [storeId, productId],
    );
    return [
      for (final row in rows)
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
          isLegacy: (row['is_legacy'] as int) == 1,
        ),
    ];
  }

  // ---------------------------------------------------------------- variants

  Future<List<Map<String, Object?>>> variantAxes(
          String storeId, String productId) =>
      _db.query(
        'SELECT a.id, a.name, a.sort_order, a.is_archived FROM product_variant_axes a'
        ' WHERE a.store_id = ? AND a.product_id = ? ORDER BY a.sort_order, a.id',
        [storeId, productId],
      );

  Future<List<Map<String, Object?>>> axisValues(
          String storeId, String axisId) =>
      _db.query(
        'SELECT id, value, sort_order, is_active FROM product_variant_axis_values'
        ' WHERE store_id = ? AND axis_id = ? ORDER BY sort_order, id',
        [storeId, axisId],
      );

  Future<List<Map<String, Object?>>> listVariants(
          String storeId, String productId) =>
      _db.query(
        'SELECT v.id, v.variant_code, v.is_active, v.created_at_utc_us,'
        ' v.updated_at_utc_us,'
        " (SELECT COALESCE(SUM(m.quantity_delta),0) FROM stock_movements m"
        "  WHERE m.store_id = v.store_id AND m.variant_id = v.id) AS on_hand,"
        ' (SELECT pp.amount_rial FROM product_variant_prices pp'
        "  WHERE pp.store_id = v.store_id AND pp.variant_id = v.id"
        "  AND pp.price_kind = 'sale_1'"
        '  ORDER BY pp.effective_jy DESC, pp.effective_jm DESC, pp.effective_jd DESC,'
        '  pp.created_at_utc_us DESC LIMIT 1) AS sale1,'
        ' (SELECT pb.barcode FROM product_barcodes pb'
        '  WHERE pb.store_id = v.store_id AND pb.variant_id = v.id LIMIT 1) AS barcode'
        ' FROM product_variants v'
        ' WHERE v.store_id = ? AND v.product_id = ?'
        ' ORDER BY v.created_at_utc_us, v.id',
        [storeId, productId],
      );

  Future<List<Map<String, Object?>>> variantOptions(
          String storeId, String variantId) =>
      _db.query(
        'SELECT po.axis_id, po.value_id, a.name AS axis_name, av.value AS value_text'
        ' FROM product_variant_options po'
        ' JOIN product_variant_axes a ON a.store_id = po.store_id AND a.id = po.axis_id'
        ' JOIN product_variant_axis_values av'
        '   ON av.store_id = po.store_id AND av.id = po.value_id'
        ' WHERE po.store_id = ? AND po.variant_id = ?'
        ' ORDER BY a.sort_order, a.id',
        [storeId, variantId],
      );

  // ------------------------------------------------------------------ prices

  /// Current amounts for the three sale levels plus the purchase reference.
  /// "Current" = the latest effective row at or before today's date tuple;
  /// each row also exposes its write time for review warnings (D-161).
  Future<Map<String, Map<String, Object?>>> currentPrices(
      String storeId, String productId, int todayJy, int todayJm, int todayJd) {
    return _queryCurrentPrices(
        storeId,
        productId,
        "SELECT price_kind, amount_rial, created_at_utc_us, created_by"
        " FROM product_prices"
        " WHERE store_id = ? AND product_id = ?",
        todayJy,
        todayJm,
        todayJd,
        storeId,
        productId);
  }

  Future<Map<String, Map<String, Object?>>> _queryCurrentPrices(
    String storeId,
    String productId,
    String base,
    int todayJy,
    int todayJm,
    int todayJd,
    String p1,
    String p2,
  ) async {
    final rows = await _db.query(
      '$base'
      ' AND (effective_jy < ? OR (effective_jy = ? AND (effective_jm < ? OR'
      '     (effective_jm = ? AND effective_jd <= ?))))'
      ' ORDER BY effective_jy DESC, effective_jm DESC, effective_jd DESC,'
      ' created_at_utc_us DESC',
      [p1, p2, todayJy, todayJy, todayJm, todayJm, todayJd],
    );
    final current = <String, Map<String, Object?>>{};
    for (final row in rows) {
      current.putIfAbsent(row['price_kind'] as String, () => row);
    }
    return current;
  }

  Future<List<Map<String, Object?>>> priceHistory(
          String storeId, String productId) =>
      _db.query(
        'SELECT price_kind, old_amount_rial, new_amount_rial, change_kind, reason,'
        ' effective_jy, effective_jm, effective_jd, changed_at_utc_us, changed_by'
        ' FROM product_price_history WHERE store_id = ? AND product_id = ?'
        ' ORDER BY changed_at_utc_us DESC, id DESC LIMIT 200',
        [storeId, productId],
      );

  Future<List<Map<String, Object?>>> pricingRules(
          String storeId, String productId) =>
      _db.query(
        'SELECT r.id, r.price_kind, r.rule_type, r.customer_group_id,'
        ' r.min_base_qty_scaled, r.is_active, r.created_at_utc_us, r.updated_at_utc_us,'
        " COALESCE((SELECT g.name FROM customer_groups g"
        "   WHERE g.store_id = r.store_id AND g.id = r.customer_group_id), '')"
        "  AS group_name"
        ' FROM pricing_rules r'
        ' WHERE r.store_id = ? AND r.product_id = ?'
        ' ORDER BY r.created_at_utc_us, r.id',
        [storeId, productId],
      );

  Future<List<Map<String, Object?>>> activeTemporaries(
          String storeId, String productId) =>
      _db.query(
        'SELECT id, target, price_kind, temp_default_price_kind, mode, amount_rial,'
        ' percent_numerator, percent_denominator, formula_spec_json,'
        ' start_jy, start_jm, start_jd, end_jy, end_jm, end_jd,'
        ' restore_amount_rial, restore_default_price_kind, restore_default_source,'
        " status, created_at_utc_us"
        ' FROM product_price_temporaries WHERE store_id = ? AND product_id = ?'
        " AND status = 'active' ORDER BY created_at_utc_us",
        [storeId, productId],
      );

  Future<List<Map<String, Object?>>> pricingMethods(
          String storeId, String productId) =>
      _db.query(
        'SELECT price_kind, method, percent_base, percent_numerator,'
        ' percent_denominator, formula_spec_json, updated_at_utc_us'
        ' FROM product_pricing_methods WHERE store_id = ? AND product_id = ?',
        [storeId, productId],
      );

  /// D-161 per-level review state for the product's sale levels, shared by
  /// the details surface (and any future invoice-side check). A level is
  /// manual when no per-product method row exists (or it says 'manual'); a
  /// manual level whose last write precedes the latest purchase-reference
  /// write needs review. Unset levels (no row, or the unset-marker row with
  /// amount 0) never warn — unset is not a price (D-162).
  Future<Map<String, Map<String, Object?>>> priceReviewState(String storeId,
      String productId, int todayJy, int todayJm, int todayJd) async {
    final current =
        await currentPrices(storeId, productId, todayJy, todayJm, todayJd);
    final methods = await pricingMethods(storeId, productId);
    final methodByKind = <String, String>{
      for (final row in methods)
        row['price_kind'] as String: row['method'] as String,
    };
    final refRow = await _db.queryOne(
      'SELECT MAX(created_at_utc_us) AS written_at FROM product_prices'
      ' WHERE store_id = ? AND product_id = ?'
      " AND price_kind = 'purchase_reference'",
      [storeId, productId],
    );
    final refWrittenAt = refRow?['written_at'] as int?;
    final state = <String, Map<String, Object?>>{};
    for (final kind in const ['sale_1', 'sale_2', 'sale_3']) {
      final row = current[kind];
      final amount = row?['amount_rial'] as int?;
      final writtenAt = row?['created_at_utc_us'] as int?;
      final method = methodByKind[kind];
      final isSet = amount != null && amount > 0;
      state[kind] = {
        'is_set': isSet,
        'is_manual': method == null || method == 'manual',
        'needs_review': isSet
            ? manualLevelNeedsReview(
                isManual: method == null || method == 'manual',
                levelWrittenAtUtcUs: writtenAt,
                latestReferenceWrittenAtUtcUs: refWrittenAt,
              )
            : false,
      };
    }
    return state;
  }

  Future<List<Map<String, Object?>>> customerGroups(String storeId) =>
      _db.query(
        'SELECT id, name, is_archived FROM customer_groups WHERE store_id = ?'
        ' ORDER BY name COLLATE NOCASE',
        [storeId],
      );

  // ------------------------------------------------------- inventory context

  Future<List<Map<String, Object?>>> productWarehouses(String storeId) =>
      _db.query(
        'SELECT id, name, is_default FROM warehouses WHERE store_id = ?'
        ' AND is_archived = 0 ORDER BY is_default DESC, name COLLATE NOCASE',
        [storeId],
      );

  Future<List<Map<String, Object?>>> stockByWarehouse(
          String storeId, String productId) =>
      _db.query(
        'SELECT w.id AS warehouse_id, w.name AS warehouse_name,'
        ' COALESCE(SUM(m.quantity_delta), 0) AS on_hand'
        ' FROM warehouses w'
        ' LEFT JOIN stock_movements m ON m.store_id = w.store_id'
        '  AND m.warehouse_id = w.id AND m.product_id = ?'
        ' WHERE w.store_id = ?'
        ' GROUP BY w.id, w.name ORDER BY w.is_default DESC, w.name COLLATE NOCASE',
        [productId, storeId],
      );

  Future<List<Map<String, Object?>>> minimumStockRows(
          String storeId, String productId) =>
      _db.query(
        'SELECT ws.warehouse_id, w.name AS warehouse_name, ws.minimum_stock_qty,'
        ' ws.location_text FROM product_warehouse_settings ws'
        ' JOIN warehouses w ON w.store_id = ws.store_id AND w.id = ws.warehouse_id'
        ' WHERE ws.store_id = ? AND ws.product_id = ?'
        ' ORDER BY w.name COLLATE NOCASE',
        [storeId, productId],
      );

  Future<List<Map<String, Object?>>> stockMovements(
          String storeId, String productId) =>
      _db.query(
        'SELECT m.id, m.movement_type, m.quantity_delta, m.variant_id,'
        ' m.effective_jy, m.effective_jm, m.effective_jd, m.created_at_utc_us,'
        ' w.name AS warehouse_name,'
        " COALESCE((SELECT d.final_number FROM documents d"
        "   WHERE d.store_id = m.store_id AND d.id = (SELECT dl.document_id"
        "    FROM document_lines dl WHERE dl.store_id = m.store_id"
        "    AND dl.id = m.document_line_id)), '') AS final_number"
        ' FROM stock_movements m'
        ' JOIN warehouses w ON w.store_id = m.store_id AND w.id = m.warehouse_id'
        ' WHERE m.store_id = ? AND m.product_id = ?'
        ' ORDER BY m.effective_jy DESC, m.effective_jm DESC, m.effective_jd DESC,'
        ' m.created_at_utc_us DESC LIMIT 200',
        [storeId, productId],
      );

  Future<List<Map<String, Object?>>> attributeValueEvents(
          String storeId, String productId) =>
      _db.query(
        'SELECT e.event_kind, e.old_value_json, e.new_value_json, e.reason,'
        ' e.occurred_at_utc_us, d.label AS definition_label'
        ' FROM product_attribute_value_events e'
        ' JOIN attribute_definitions d'
        '   ON d.store_id = e.store_id AND d.id = e.definition_id'
        ' WHERE e.store_id = ? AND e.product_id = ?'
        ' ORDER BY e.occurred_at_utc_us DESC LIMIT 200',
        [storeId, productId],
      );

  // --------------------------------------------------------- units & barcodes

  Future<List<Map<String, Object?>>> units() => _db.query(
        "SELECT id, code, name_fa, dimension FROM units WHERE is_active = 1"
        ' ORDER BY id',
        const [],
      );

  Future<List<Map<String, Object?>>> productUnitConversions(
          String storeId, String productId) =>
      _db.query(
        'SELECT pc.id, pc.unit_id, u.name_fa AS unit_name, pc.numerator, pc.denominator'
        ' FROM product_unit_conversions pc'
        ' JOIN units u ON u.id = pc.unit_id'
        ' WHERE pc.store_id = ? AND pc.product_id = ? ORDER BY pc.unit_id',
        [storeId, productId],
      );

  Future<List<Map<String, Object?>>> productBarcodes(
          String storeId, String productId) =>
      _db.query(
        'SELECT id, barcode, barcode_type, unit_id, variant_id FROM product_barcodes'
        ' WHERE store_id = ? AND product_id = ? ORDER BY created_at_utc_us, id',
        [storeId, productId],
      );
}

extension CatalogDetailQueries on CatalogReadRepository {
  /// Raw effective-definition rows (id/label/value_type/origin) for the
  /// details screen; same shared implementation as the write side (audit F-4).
  Future<List<Map<String, Object?>>> effectiveDefinitionsRaw(
          String storeId, String categoryId) =>
      queryEffectiveDefinitionRows(_db, storeId, categoryId);

  Future<Map<String, String>> categoryNames(String storeId) async {
    final rows = await listCategories(storeId);
    return {for (final row in rows) row['id'] as String: row['name'] as String};
  }

  Future<Map<String, String>> unitNames() async {
    final rows = await units();
    return {
      for (final row in rows) row['id'] as String: row['name_fa'] as String
    };
  }

  Future<Map<String, List<Map<String, Object?>>>> productAttributeValuesGrouped(
      String storeId, String productId) async {
    final rows = await _db.query(
      'SELECT v.id, v.definition_id, v.option_id, v.value_text, v.value_integer,'
      ' v.value_jy, v.value_jm, v.value_jd, v.is_legacy, o.value AS option_value'
      ' FROM product_attribute_values v'
      ' LEFT JOIN attribute_options o ON o.store_id = v.store_id AND o.id = v.option_id'
      ' WHERE v.store_id = ? AND v.product_id = ?'
      ' ORDER BY v.definition_id, v.id',
      [storeId, productId],
    );
    final grouped = <String, List<Map<String, Object?>>>{};
    for (final row in rows) {
      grouped.putIfAbsent(row['definition_id'] as String, () => []).add(row);
    }
    return grouped;
  }
}
