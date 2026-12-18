// Module 3 database + use-case tests (Dart/driver level, mirrors the Python
// harness conventions).
//
// Covers: migration 0021 upgrade from the v20 baseline with preserved data;
// product save (create/update/archive, code generation, uniqueness guards);
// append-only price history; pricing-rule D-157 rejection; temporary price
// snapshot/restore lifecycle (D-158/D-159); D-163 atomic category move;
// transaction rollback (nothing persisted on failure); persistence across
// close/reopen; duplicate-submission resistance via the idempotency key.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/database/db_exception.dart';
import 'package:onishop/core/ids/ids.dart';
import 'package:onishop/core/usecase/transactional_usecase.dart';
import 'package:onishop/features/catalog/data/catalog_repositories.dart';
import 'package:onishop/features/catalog/data/catalog_usecases.dart';
import 'package:onishop/features/catalog/domain/attribute_rules.dart';

import 'package:onishop/core/database/generated/migrations_bundle.dart'
    show kMigrations, kSeeds;
import 'package:onishop/core/database/migrations_source.dart';

import 'support/test_db.dart';

void main() {
  String? sharedCategory;
  late TestDb tmp;
  late OpenedDatabase opened;
  late AppDatabase db;
  late String storeId;
  late CatalogReadRepository repo;

  setUp(() async {
    sharedCategory = null;
    tmp = createTempDb(label: 'module3');
    opened = await openBootstrappedApp(tmp);
    db = opened.database;
    storeId = (await db.queryOne('SELECT value FROM app_metadata WHERE key = ?',
        ['store_id']))!['value'] as String;
    repo = CatalogReadRepository(db);
  });

  tearDown(() async {
    await opened.database.close();
    if (tmp.directory.existsSync()) {
      tmp.directory.deleteSync(recursive: true);
    }
  });

  Future<String> createCategory(String name, {String? parent}) async {
    final result = await SaveCategoryUseCase(
      db,
      SaveCategoryInput(
          storeId: storeId, name: name, parentId: parent, today: testToday),
    ).execute();
    if (!result.isSuccess) {
      final failure = (result as UseCaseFailure<String>).failure;
      fail('${failure.message} / sqlite: '
          '${failure is ConstraintViolationException ? failure.sqliteMessage : '-'}');
    }
    return (result as UseCaseSuccess<String>).value;
  }

  Future<String> createProduct({
    String name = 'کالای آزمون',
    String? categoryId,
    Map<String, int> salePrices = const {'sale_1': 100000},
    List<BarcodeInput> barcodes = const [],
  }) async {
    final cat = categoryId ??=
        (sharedCategory ??= await createCategory('دسته پیش‌فرض تست'));
    final result = await SaveProductUseCase(
      db,
      SaveProductInput(
        storeId: storeId,
        name: name,
        categoryId: cat,
        baseUnitId: 'unit-piece',
        salePrices: salePrices,
        barcodes: barcodes,
        today: testToday,
      ),
    ).execute();
    if (!result.isSuccess) {
      fail((result as UseCaseFailure<String>).failure.message);
    }
    return (result as UseCaseSuccess<String>).value;
  }

  group('migration baseline', () {
    test('fresh open applies 0021 and the store is bootstrapped', () {
      expect(opened.migrations.toVersion, 21);
      expect(opened.migrations.appliedMigrations, contains(21));
    });

    test('upgrade path: v20 database migrates to 0021 preserving rows',
        () async {
      // build a v20 database in a second temp dir
      final tmp20 = createTempDb(label: 'v20');
      try {
        const source = GeneratedMigrationsSource20();
        final opened20 = await AppDatabase.open(tmp20.file, source: source);
        final db20 = opened20.database;
        await InitialStoreBootstrap(db20).run(
          storeName: 'فروشگاه v20',
          defaultWarehouseName: 'انبار مرکزی',
          today: testToday,
        );
        final sid = (await db20.queryOne(
            'SELECT value FROM app_metadata WHERE key = ?',
            ['store_id']))!['value'] as String;
        await db20.exec(
          'INSERT INTO products(id, store_id, name, base_unit_id,'
          ' quantity_precision, created_at_utc_us, updated_at_utc_us)'
          " VALUES ('p-old', ?, 'کالای قدیمی', 'unit-piece', 0, 1, 1)",
          [sid],
        );
        await db20.close();

        // reopen with the FULL bundle: the runner applies 0021 on top
        final reopened =
            await AppDatabase.open(tmp20.file, source: testMigrationsSource);
        expect(reopened.migrations.toVersion, 21);
        expect(reopened.migrations.appliedMigrations, contains(21));
        final row = await reopened.database.queryOne(
            'SELECT name, default_price_kind FROM products WHERE id = ?',
            ['p-old']);
        expect(row?['name'], 'کالای قدیمی');
        expect(row?['default_price_kind'], isNull);
        final fk = await reopened.database.query('PRAGMA foreign_key_check');
        expect(fk, isEmpty);
        await reopened.database.close();
      } finally {
        if (tmp20.directory.existsSync()) {
          tmp20.directory.deleteSync(recursive: true);
        }
      }
    });
  });

  group('product save', () {
    test('create generates a unique sequential code and records history',
        () async {
      final id1 = await createProduct(name: 'کالای اول');
      final id2 = await createProduct(name: 'کالای دوم');
      final row1 = await db
          .queryOne('SELECT internal_code FROM products WHERE id = ?', [id1]);
      final row2 = await db
          .queryOne('SELECT internal_code FROM products WHERE id = ?', [id2]);
      expect(row1!['internal_code'], isNotNull);
      expect(row1['internal_code'], isNot(row2!['internal_code']));
      final history = await repo.priceHistory(storeId, id1);
      expect(history.where((h) => h['price_kind'] == 'sale_1'), isNotEmpty);
      expect(history.first['change_kind'], 'initial');
    });

    test('manual code that duplicates another product is rejected', () async {
      final id1 = await createProduct(name: 'کالای اول');
      final row1 = await db
          .queryOne('SELECT internal_code FROM products WHERE id = ?', [id1]);
      final duplicateCode = row1!['internal_code'] as String;
      final cat = await createCategory('دسته دوم');
      final result = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          name: 'کالای تکراری',
          categoryId: cat,
          baseUnitId: 'unit-piece',
          internalCode: duplicateCode,
          today: testToday,
        ),
      ).execute();
      expect(result.isSuccess, false);
      expect((result as UseCaseFailure<String>).failure,
          isA<ConstraintViolationException>());
    });

    test('duplicate barcode across products is rejected by the schema',
        () async {
      await createProduct(
          name: 'کالای اول',
          barcodes: [BarcodeInput(barcode: '6001234567890')]);
      final result = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          name: 'کالای دوم',
          categoryId: await createCategory('دسته دوم'),
          baseUnitId: 'unit-piece',
          barcodes: [BarcodeInput(barcode: '6001234567890')],
          today: testToday,
        ),
      ).execute();
      expect(result.isSuccess, false);
    });

    test('archive keeps the product and its history (nothing deleted)',
        () async {
      final id = await createProduct(name: 'کالای آرشیوی');
      final result = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: id,
          name: 'کالای آرشیوی',
          categoryId: (await db.queryOne(
              'SELECT category_id FROM products WHERE id = ?',
              [id]))!['category_id'] as String,
          baseUnitId: 'unit-piece',
          archive: true,
          today: testToday,
        ),
      ).execute();
      expect(result.isSuccess, true);
      final row = await db
          .queryOne('SELECT is_archived FROM products WHERE id = ?', [id]);
      expect(row!['is_archived'], 1);
      // archived products remain searchable and viewable
      final (rows, _) = await repo.listProducts(ProductListQuery(
        storeId: storeId,
        archivedOnly: true,
      ));
      expect(rows.any((r) => r.id == id), true);
    });

    test(
        'saving without a price leaves the needs-price state; a zero price is '
        'rejected (D-162 audit)', () async {
      // UNSET: no sale_1 row at all — the approved «نیازمند تعیین قیمت» state
      final id =
          await createProduct(name: 'کالای بی‌قیمت', salePrices: const {});
      final (rows, _) =
          await repo.listProducts(ProductListQuery(storeId: storeId));
      final row = rows.firstWhere((r) => r.id == id);
      expect(row.needsPrice, true);
      // ZERO is not a storable price (D-162): rejected at the use-case layer
      final result = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          name: 'کالای قیمت صفر',
          categoryId: sharedCategory!,
          baseUnitId: 'unit-piece',
          salePrices: const {'sale_1': 0},
          today: testToday,
        ),
      ).execute();
      expect(result.isSuccess, false);
      expect((result as UseCaseFailure<String>).failure.message,
          contains('D-162'));
      final zeroRows = await db.query(
        'SELECT amount_rial FROM product_prices WHERE product_id = ?'
        ' AND price_kind = ?',
        [id, 'sale_1'],
      );
      expect(zeroRows, isEmpty);
    });

    test('SetProductPriceUseCase rejects zero for a sale level (D-162)',
        () async {
      final productId = await createProduct(name: 'کالای قیمت‌گذار');
      final result = await SetProductPriceUseCase(
        db,
        SetProductPriceInput(
          storeId: storeId,
          productId: productId,
          priceKind: 'sale_1',
          amountRial: 0,
          today: testToday,
        ),
      ).execute();
      expect(result.isSuccess, false);
      expect(
          (result as UseCaseFailure<void>).failure.message, contains('D-162'));
    });

    test('transaction rollback: a failing save leaves nothing behind',
        () async {
      final result = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          name: 'کالای خراب',
          categoryId: 'nonexistent-category',
          baseUnitId: 'unit-piece',
          today: testToday,
        ),
      ).execute();
      expect(result.isSuccess, false);
      final count = await db.scalar(
              'SELECT COUNT(*) FROM products WHERE name = ?', ['کالای خراب'])
          as int;
      expect(count, 0);
    });

    test('duplicate submission with the same idempotency key is rejected',
        () async {
      final cat = await createCategory('دسته idem');
      final input = SaveProductInput(
        storeId: storeId,
        name: 'کالای idempotency',
        categoryId: cat,
        baseUnitId: 'unit-piece',
        today: testToday,
        idempotencyKey: 'same-key-1',
      );
      final first = await SaveProductUseCase(db, input).execute();
      expect(first.isSuccess, true);
      final second = await SaveProductUseCase(db, input).execute();
      // the business_events UNIQUE(store_id, idempotency_key) guard rejects
      // the replay instead of silently duplicating the product
      expect(second.isSuccess, false);
    });
  });

  group('pricing rules (D-157)', () {
    test('same-condition rules are rejected at the use-case boundary',
        () async {
      final productId = await createProduct(name: 'کالای قاعده‌ای');
      await db.exec(
        'INSERT INTO customer_groups(id, store_id, name, created_at_utc_us,'
        ' updated_at_utc_us) VALUES (?, ?, ?, 1, 1)',
        ['g-1', storeId, 'گروه عمده'],
      );
      const gid = 'g-1';
      final first = await SavePricingRulesUseCase(
        db,
        SavePricingRulesInput(
          storeId: storeId,
          productId: productId,
          rules: [
            PricingRuleInput(
                priceKind: 'sale_2',
                ruleType: 'customer_group',
                customerGroupId: gid),
          ],
          today: testToday,
        ),
      ).execute();
      expect(first.isSuccess, true);

      // adding a same-condition rule on a different level must be rejected
      final second = await SavePricingRulesUseCase(
        db,
        SavePricingRulesInput(
          storeId: storeId,
          productId: productId,
          rules: [
            PricingRuleInput(
                priceKind: 'sale_2',
                ruleType: 'customer_group',
                customerGroupId: gid),
            PricingRuleInput(
                priceKind: 'sale_3',
                ruleType: 'customer_group',
                customerGroupId: gid),
          ],
          today: testToday,
        ),
      ).execute();
      expect(second.isSuccess, false);
      expect(
          (second as UseCaseFailure<void>).failure.message, contains('D-157'));
    });

    test('negative threshold is rejected before any write (D-162)', () async {
      final productId = await createProduct(name: 'کالای آستانه');
      final result = await SavePricingRulesUseCase(
        db,
        SavePricingRulesInput(
          storeId: storeId,
          productId: productId,
          rules: [
            PricingRuleInput(
                priceKind: 'sale_2',
                ruleType: 'quantity_tier',
                minBaseQtyScaled: -5),
          ],
          today: testToday,
        ),
      ).execute();
      expect(result.isSuccess, false);
      final count = await db.scalar(
          'SELECT COUNT(*) FROM pricing_rules WHERE product_id = ?',
          [productId]) as int;
      expect(count, 0);
    });
  });

  group('temporary price lifecycle (D-158/D-159)', () {
    test('start applies the amount and end restores the snapshot exactly',
        () async {
      final productId = await createProduct(name: 'کالای موقت');
      final tempId = await StartTemporaryPriceUseCase(
        db,
        StartTemporaryPriceInput(
          storeId: storeId,
          productId: productId,
          target: 'level_amount',
          priceKind: 'sale_1',
          mode: 'fixed',
          amountRial: 75000,
          startJy: testToday.year,
          startJm: testToday.month,
          startJd: testToday.day,
          endJy: testToday.year,
          endJm: testToday.month,
          endJd: 31,
          today: testToday,
          reason: 'تخفیف نوروزی',
        ),
      ).execute();
      expect(tempId.isSuccess, true);
      final prices = await repo.currentPrices(
          storeId, productId, testToday.year, testToday.month, testToday.day);
      expect(prices['sale_1']!['amount_rial'], 75000);

      // end of period: restoration from the snapshot (100000, not a
      // recalculation from current data)
      await EndTemporaryPriceUseCase(
        db,
        EndTemporaryPriceInput(
          storeId: storeId,
          temporaryId: (tempId as UseCaseSuccess<String>).value,
          today: testToday,
        ),
      ).execute();
      final restored = await repo.currentPrices(
          storeId, productId, testToday.year, testToday.month, testToday.day);
      expect(restored['sale_1']!['amount_rial'], 100000);
      final history = await repo.priceHistory(storeId, productId);
      expect(history.map((h) => h['change_kind']),
          containsAll(['temporary_start', 'temporary_end_restore']));
    });

    test('default-level temporary switches and restores the default source',
        () async {
      final productId = await createProduct(name: 'کالای پیش‌فرض');
      // product has no permanent default → snapshot source is 'store'
      final tempId = await StartTemporaryPriceUseCase(
        db,
        StartTemporaryPriceInput(
          storeId: storeId,
          productId: productId,
          target: 'default_level',
          tempDefaultPriceKind: 'sale_2',
          startJy: testToday.year,
          startJm: testToday.month,
          startJd: testToday.day,
          endJy: testToday.year,
          endJm: testToday.month,
          endJd: 31,
          today: testToday,
        ),
      ).execute();
      expect(tempId.isSuccess, true);
      final during = await db.queryOne(
          'SELECT default_price_kind FROM products WHERE id = ?', [productId]);
      expect(during!['default_price_kind'], 'sale_2');
      await EndTemporaryPriceUseCase(
        db,
        EndTemporaryPriceInput(
          storeId: storeId,
          temporaryId: (tempId as UseCaseSuccess<String>).value,
          today: testToday,
        ),
      ).execute();
      final after = await db.queryOne(
          'SELECT default_price_kind FROM products WHERE id = ?', [productId]);
      expect(after!['default_price_kind'], isNull);
    });
  });

  group('D-163 category move', () {
    test(
        'compatible values keep; incompatible values resolve explicitly and '
        'the move is atomic', () async {
      final sourceCategory = await createCategory('دسته مبدأ');
      final destinationCategory = await createCategory('دسته مقصد');
      // same key+type on both categories → compatible
      await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: sourceCategory,
          key: 'brand',
          label: 'برند',
          valueType: AttributeValueType.text,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: destinationCategory,
          key: 'brand',
          label: 'برند',
          valueType: AttributeValueType.text,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      // an incompatible definition only on the source
      await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: sourceCategory,
          key: 'weight',
          label: 'وزن',
          valueType: AttributeValueType.number,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      final productId =
          await createProduct(name: 'کالای متحرک', categoryId: sourceCategory);
      // record a weight value on the product (source-category definition)
      final weightDef = await db.queryOne(
          'SELECT id FROM attribute_definitions'
          " WHERE store_id = ? AND key = 'weight'",
          [storeId]);
      final brandDef = await db.queryOne(
          'SELECT id FROM attribute_definitions'
          " WHERE store_id = ? AND key = 'brand' AND category_id = ?",
          [storeId, sourceCategory]);
      await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای متحرک',
          categoryId: sourceCategory,
          baseUnitId: 'unit-piece',
          attributeValues: {
            (weightDef!['id'] as String): RawAttributeValue(scaledNumber: 750),
            (brandDef!['id'] as String): RawAttributeValue(text: 'فلزی'),
          },
          today: testToday,
        ),
      ).execute();

      // move WITH the plan: brand keeps (same key+type at destination),
      // the weight value is kept as legacy (D-163 explicit decision)
      final weightDefId = weightDef['id'] as String;
      final result = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای متحرک',
          categoryId: destinationCategory,
          baseUnitId: 'unit-piece',
          categoryChanged: true,
          legacyAttributeValues: {
            weightDefId: RawAttributeValue(scaledNumber: 750),
          },
          today: testToday,
        ),
      ).execute();
      expect(result.isSuccess, true);
      final row = await db.queryOne(
          'SELECT category_id FROM products WHERE id = ?', [productId]);
      expect(row!['category_id'], destinationCategory);
      // documents untouched: only the main category changed (categories doc §1)
      final events = await repo.attributeValueEvents(storeId, productId);
      expect(events, isNotEmpty);
    });

    test('unresolved plans never apply (D-163 all-or-none at the domain layer)',
        () {
      final plan = CategoryMovePlan(
        sourceCategoryId: 'a',
        destinationCategoryId: 'b',
        items: [
          IncompatibleItem(
            current: ProductAttributeValueView(
              definitionId: 'd1',
              valueJson: 'text=x',
              optionId: null,
              optionValue: null,
              valueText: 'x',
              scaledNumber: null,
              dateJy: null,
              dateJm: null,
              dateJd: null,
              isLegacy: false,
            ),
            currentDefinition: _defView('d1'),
          ),
        ],
      );
      expect(plan.isFullyResolved, false);
    });
  });

  group('persistence', () {
    test('data survives close and reopen', () async {
      final productId = await createProduct(name: 'کالای ماندگار');
      await opened.database.close();
      final reopened =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      try {
        final row = await reopened.database
            .queryOne('SELECT name FROM products WHERE id = ?', [productId]);
        expect(row?['name'], 'کالای ماندگار');
      } finally {
        await reopened.database.close();
      }
    });
  });

  group('children diff — no needless delete-and-recreate (audit F-2)', () {
    test('re-saving identical children keeps their row identity', () async {
      final productId = await createProduct(
        name: 'کالای پایدار',
        barcodes: [BarcodeInput(barcode: '6001111111111')],
      );
      final warehouse = await db.queryOne(
        'SELECT id FROM warehouses WHERE store_id = ? AND is_default = 1',
        [storeId],
      );
      final warehouseId = warehouse!['id'] as String;
      Future<SaveProductInput> identicalInput() async => SaveProductInput(
            storeId: storeId,
            productId: productId,
            name: 'کالای پایدار',
            categoryId: sharedCategory!,
            baseUnitId: 'unit-piece',
            salePrices: const {'sale_1': 100000},
            subUnits: const [
              SubUnitInput(unitId: 'unit-box', numerator: 12, denominator: 1),
            ],
            barcodes: const [BarcodeInput(barcode: '6001111111111')],
            minimumStock: [
              MinimumStockInput(warehouseId: warehouseId, minQtyScaled: 5),
            ],
            tagIds: const [],
            today: testToday,
          );
      final first =
          await SaveProductUseCase(db, await identicalInput()).execute();
      if (!first.isSuccess) {
        final failure = (first as UseCaseFailure<String>).failure;
        fail('${failure.message} / sqlite: '
            '${failure is ConstraintViolationException ? failure.sqliteMessage : '-'}');
      }
      expect(first.isSuccess, true);
      final conversions = await repo.productUnitConversions(storeId, productId);
      final barcodes = await repo.productBarcodes(storeId, productId);
      final minimums = await repo.minimumStockRows(storeId, productId);
      final conversionId = conversions.single['id'] as String;
      final barcodeId = barcodes.single['id'] as String;
      final minimumId = minimums.single['warehouse_id'] as String;
      final historyCount = await db.scalar(
          'SELECT COUNT(*) FROM product_price_history WHERE product_id = ?',
          [productId]) as int;
      // an identical second save must not churn anything
      final second =
          await SaveProductUseCase(db, await identicalInput()).execute();
      expect(second.isSuccess, true);
      final conversions2 =
          await repo.productUnitConversions(storeId, productId);
      final barcodes2 = await repo.productBarcodes(storeId, productId);
      final minimums2 = await repo.minimumStockRows(storeId, productId);
      expect(conversions2.single['id'], conversionId);
      expect(barcodes2.single['id'], barcodeId);
      expect(minimums2.single['warehouse_id'], minimumId);
      expect(
        await db.scalar(
            'SELECT COUNT(*) FROM product_price_history WHERE product_id = ?',
            [productId]) as int,
        historyCount,
      );
    });

    test('changed ratios update in place and removed rows are deleted',
        () async {
      final productId = await createProduct(name: 'کالای ضریبی');
      final update = SaveProductInput(
        storeId: storeId,
        productId: productId,
        name: 'کالای ضریبی',
        categoryId: sharedCategory!,
        baseUnitId: 'unit-piece',
        subUnits: const [
          SubUnitInput(unitId: 'unit-box', numerator: 12, denominator: 1),
        ],
        today: testToday,
      );
      final first = await SaveProductUseCase(db, update).execute();
      expect(first.isSuccess, true);
      final conversionId =
          (await repo.productUnitConversions(storeId, productId)).single['id']
              as String;
      // ratio change keeps the same row
      final changed = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای ضریبی',
          categoryId: sharedCategory!,
          baseUnitId: 'unit-piece',
          subUnits: const [
            SubUnitInput(unitId: 'unit-box', numerator: 24, denominator: 1),
          ],
          today: testToday,
        ),
      ).execute();
      expect(changed.isSuccess, true);
      final conversions = await repo.productUnitConversions(storeId, productId);
      expect(conversions.single['id'], conversionId);
      expect(conversions.single['numerator'], 24);
      // removing the sub-unit deletes exactly that row
      final removed = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای ضریبی',
          categoryId: sharedCategory!,
          baseUnitId: 'unit-piece',
          today: testToday,
        ),
      ).execute();
      expect(removed.isSuccess, true);
      expect(await repo.productUnitConversions(storeId, productId), isEmpty);
    });
  });

  group('attribute history — real before/after (audit F-3)', () {
    test('values survive a normal save and changes record real before/after',
        () async {
      final category = await createCategory('دسته ویژگی‌دار');
      final defResult = await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: category,
          key: 'weight',
          label: 'وزن',
          valueType: AttributeValueType.number,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      final defId = (defResult as UseCaseSuccess<String>).value;
      final productId =
          await createProduct(name: 'کالای ویژگی‌دار', categoryId: category);

      Future<SaveProductInput> inputWith(int? scaled) async => SaveProductInput(
            storeId: storeId,
            productId: productId,
            name: 'کالای ویژگی‌دار',
            categoryId: category,
            baseUnitId: 'unit-piece',
            attributeValues: scaled == null
                ? const {}
                : {
                    defId: RawAttributeValue(scaledNumber: scaled),
                  },
            today: testToday,
          );

      final setAttrs =
          await SaveProductUseCase(db, await inputWith(750)).execute();
      expect(setAttrs.isSuccess, true);
      final setEvent = (await repo.attributeValueEvents(storeId, productId))
          .firstWhere((e) => e['event_kind'] == 'set');
      // no previous value is the explicit {'kind':'empty'} state (B-07)
      expect(
          jsonDecode(setEvent['old_value_json'] as String), {'kind': 'empty'});
      expect(setEvent['new_value_json'], contains('"number":750'));

      // a NORMAL save without attribute input must not wipe the stored value
      final normal =
          await SaveProductUseCase(db, await inputWith(null)).execute();
      expect(normal.isSuccess, true);
      final values = await repo.productAttributeValues(storeId, productId);
      final active =
          values.where((v) => v.definitionId == defId && !v.isLegacy).toList();
      expect(active, hasLength(1));
      expect(active.single.scaledNumber, 750);

      // change → 'changed' event with the REAL old AND new values
      final change =
          await SaveProductUseCase(db, await inputWith(900)).execute();
      expect(change.isSuccess, true);
      final changedEvent = (await repo.attributeValueEvents(storeId, productId))
          .firstWhere((e) => e['event_kind'] == 'changed');
      expect(changedEvent['old_value_json'], contains('"number":750'));
      expect(changedEvent['new_value_json'], contains('"number":900'));

      // dropping the value → 'removed' event keeping the old value. An
      // explicit EMPTY value is the drop signal: an omitted entry means
      // "not part of this save" and never touches stored values (audit F-2).
      final drop = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای ویژگی‌دار',
          categoryId: category,
          baseUnitId: 'unit-piece',
          attributeValues: {defId: RawAttributeValue()},
          today: testToday,
        ),
      ).execute();
      expect(drop.isSuccess, true);
      final removedEvent = (await repo.attributeValueEvents(storeId, productId))
          .firstWhere((e) => e['event_kind'] == 'removed');
      expect(removedEvent['old_value_json'], contains('"number":900'));
      final after = await repo.productAttributeValues(storeId, productId);
      expect(
        after.where((v) => v.definitionId == defId && !v.isLegacy),
        isEmpty,
      );
    });
  });

  group('inheritance and overrides on validation and save (audit F-4)', () {
    test('inherited definitions validate on save and carry the origin',
        () async {
      final parent = await createCategory('دسته والد');
      final child = await createCategory('دسته فرزند', parent: parent);
      final parentDef = await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: parent,
          key: 'brand',
          label: 'برند',
          valueType: AttributeValueType.text,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      final parentDefId = (parentDef as UseCaseSuccess<String>).value;
      final childDef = await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: child,
          key: 'local_note',
          label: 'یادداشت محلی',
          valueType: AttributeValueType.text,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      final childDefId = (childDef as UseCaseSuccess<String>).value;
      final productId =
          await createProduct(name: 'کالای ارثی', categoryId: child);

      // the effective set contains BOTH with the correct origins
      final effective = await repo.effectiveDefinitions(storeId, child);
      expect(
        effective.singleWhere((e) => e.definition.id == parentDefId).origin,
        AttributeOrigin.inherited,
      );
      expect(
        effective.singleWhere((e) => e.definition.id == childDefId).origin,
        AttributeOrigin.own,
      );

      // a value for the INHERITED definition validates and stores on save
      final saved = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای ارثی',
          categoryId: child,
          baseUnitId: 'unit-piece',
          attributeValues: {
            parentDefId: RawAttributeValue(text: 'فلزی'),
            childDefId: RawAttributeValue(text: 'محلی'),
          },
          today: testToday,
        ),
      ).execute();
      expect(saved.isSuccess, true);
      final values = await repo.productAttributeValues(storeId, productId);
      expect(
        values.any((v) => v.definitionId == parentDefId && !v.isLegacy),
        true,
      );
    });

    test('a hidden inherited definition no longer accepts new values',
        () async {
      final parent = await createCategory('دسته والد پنهان');
      final child = await createCategory('دسته فرزند پنهان', parent: parent);
      final def = await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: parent,
          key: 'hidden_attr',
          label: 'ویژگی پنهان',
          valueType: AttributeValueType.text,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      final defId = (def as UseCaseSuccess<String>).value;
      final productId =
          await createProduct(name: 'کالای پنهان', categoryId: child);
      await HideInheritedAttributeUseCase(
        db,
        HideInheritedAttributeInput(
          storeId: storeId,
          categoryId: child,
          definitionId: defId,
          hide: true,
        ),
      ).execute();
      final effective = await repo.effectiveDefinitions(storeId, child);
      expect(effective.where((e) => e.definition.id == defId), isEmpty);
      final result = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای پنهان',
          categoryId: child,
          baseUnitId: 'unit-piece',
          attributeValues: {defId: RawAttributeValue(text: 'مقدار')},
          today: testToday,
        ),
      ).execute();
      expect(result.isSuccess, false);
    });
  });

  group('D-163 mapped decisions at the domain layer (audit F-3/F-4)', () {
    test('mapToDestination re-links with an explicit mapped event', () async {
      final sourceCategory = await createCategory('دسته مبدأ نگاشت');
      final destinationCategory = await createCategory('دسته مقصد نگاشت');
      final sourceDef = await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: sourceCategory,
          key: 'material',
          label: 'جنس',
          valueType: AttributeValueType.text,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      final sourceDefId = (sourceDef as UseCaseSuccess<String>).value;
      final destDef = await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: destinationCategory,
          key: 'mat',
          label: 'جنس مقصد',
          valueType: AttributeValueType.text,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      final destDefId = (destDef as UseCaseSuccess<String>).value;
      final productId =
          await createProduct(name: 'کالای نگاشت', categoryId: sourceCategory);
      await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای نگاشت',
          categoryId: sourceCategory,
          baseUnitId: 'unit-piece',
          attributeValues: {sourceDefId: RawAttributeValue(text: 'فلزی')},
          today: testToday,
        ),
      ).execute();

      final move = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای نگاشت',
          categoryId: destinationCategory,
          baseUnitId: 'unit-piece',
          categoryChanged: true,
          mappedAttributeValues: {
            sourceDefId: MappedAttributeValue(
              targetDefinitionId: destDefId,
              value: RawAttributeValue(text: 'فلزی'),
            ),
          },
          today: testToday,
        ),
      ).execute();
      expect(move.isSuccess, true);
      final values = await repo.productAttributeValues(storeId, productId);
      final active = values
          .where((v) => v.definitionId == destDefId && !v.isLegacy)
          .toList();
      expect(active, hasLength(1));
      expect(active.single.valueText, 'فلزی');
      final mappedEvent = (await repo.attributeValueEvents(storeId, productId))
          .firstWhere((e) => e['event_kind'] == 'mapped');
      expect(mappedEvent['old_value_json'], contains('فلزی'));
      expect(mappedEvent['new_value_json'], contains('فلزی'));
    });

    test('mapping to a different value type is rejected (D-163)', () async {
      final sourceCategory = await createCategory('دسته مبدأ نوع');
      final destinationCategory = await createCategory('دسته مقصد نوع');
      final sourceDef = await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: sourceCategory,
          key: 'weight',
          label: 'وزن',
          valueType: AttributeValueType.number,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      final sourceDefId = (sourceDef as UseCaseSuccess<String>).value;
      final destDef = await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: destinationCategory,
          key: 'note',
          label: 'یادداشت',
          valueType: AttributeValueType.text,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      final destDefId = (destDef as UseCaseSuccess<String>).value;
      final productId =
          await createProduct(name: 'کالای نوع', categoryId: sourceCategory);
      await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای نوع',
          categoryId: sourceCategory,
          baseUnitId: 'unit-piece',
          attributeValues: {sourceDefId: RawAttributeValue(scaledNumber: 500)},
          today: testToday,
        ),
      ).execute();
      final move = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای نوع',
          categoryId: destinationCategory,
          baseUnitId: 'unit-piece',
          categoryChanged: true,
          mappedAttributeValues: {
            sourceDefId: MappedAttributeValue(
              targetDefinitionId: destDefId,
              value: RawAttributeValue(scaledNumber: 500),
            ),
          },
          today: testToday,
        ),
      ).execute();
      expect(move.isSuccess, false);
      expect(
          (move as UseCaseFailure<String>).failure.message, contains('D-163'));
    });

    test('unresolved incompatible values block the move (domain layer)',
        () async {
      final sourceCategory = await createCategory('دسته مبدأ حل');
      final destinationCategory = await createCategory('دسته مقصد حل');
      final sourceDef = await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: sourceCategory,
          key: 'weight',
          label: 'وزن',
          valueType: AttributeValueType.number,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
        ),
      ).execute();
      final sourceDefId = (sourceDef as UseCaseSuccess<String>).value;
      final productId =
          await createProduct(name: 'کالای حل', categoryId: sourceCategory);
      await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای حل',
          categoryId: sourceCategory,
          baseUnitId: 'unit-piece',
          attributeValues: {sourceDefId: RawAttributeValue(scaledNumber: 500)},
          today: testToday,
        ),
      ).execute();
      final move = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای حل',
          categoryId: destinationCategory,
          baseUnitId: 'unit-piece',
          categoryChanged: true,
          today: testToday,
        ),
      ).execute();
      expect(move.isSuccess, false);
      expect(
          (move as UseCaseFailure<String>).failure.message, contains('D-163'));
      // nothing applied: the product is still in the source category
      final row = await db.queryOne(
        'SELECT category_id FROM products WHERE id = ?',
        [productId],
      );
      expect(row!['category_id'], sourceCategory);
    });
  });

  group('D-161 review state (audit F-5)', () {
    test('a manual sale price older than the reference write needs review',
        () async {
      final productId = await createProduct(name: 'کالای بازبینی');
      final before = await repo.priceReviewState(
          storeId, productId, testToday.year, testToday.month, testToday.day);
      expect(before['sale_1']!['needs_review'], false);
      // a LATER purchase-reference write makes the manual price stale
      final ref = await SetProductPriceUseCase(
        db,
        SetProductPriceInput(
          storeId: storeId,
          productId: productId,
          priceKind: 'purchase_reference',
          amountRial: 50000,
          today: testToday,
        ),
      ).execute();
      expect(ref.isSuccess, true);
      final stale = await repo.priceReviewState(
          storeId, productId, testToday.year, testToday.month, testToday.day);
      expect(stale['sale_1']!['is_manual'], true);
      expect(stale['sale_1']!['needs_review'], true);
      // a fresh manual write is the explicit acknowledgment
      final fresh = await SetProductPriceUseCase(
        db,
        SetProductPriceInput(
          storeId: storeId,
          productId: productId,
          priceKind: 'sale_1',
          amountRial: 120000,
          today: testToday,
        ),
      ).execute();
      expect(fresh.isSuccess, true);
      final cleared = await repo.priceReviewState(
          storeId, productId, testToday.year, testToday.month, testToday.day);
      expect(cleared['sale_1']!['needs_review'], false);
    });

    test('the list row carries the D-161 flag for a stale manual price',
        () async {
      final productId = await createProduct(name: 'کالای بازبینی فهرست');
      await SetProductPriceUseCase(
        db,
        SetProductPriceInput(
          storeId: storeId,
          productId: productId,
          priceKind: 'purchase_reference',
          amountRial: 50000,
          today: testToday,
        ),
      ).execute();
      final (rows, _) =
          await repo.listProducts(ProductListQuery(storeId: storeId));
      final row = rows.firstWhere((r) => r.id == productId);
      expect(row.sale1NeedsReview, true);
    });
  });

  group('temporary restore to unset (audit F-1)', () {
    test('ending a temporary on an unset level restores the unset state',
        () async {
      // the product is saved WITHOUT sale_1 (unset, needs price)
      final productId =
          await createProduct(name: 'کالای موقت بی‌قیمت', salePrices: const {});
      final tempId = await StartTemporaryPriceUseCase(
        db,
        StartTemporaryPriceInput(
          storeId: storeId,
          productId: productId,
          target: 'level_amount',
          priceKind: 'sale_1',
          mode: 'fixed',
          amountRial: 75000,
          startJy: testToday.year,
          startJm: testToday.month,
          startJd: testToday.day,
          endJy: testToday.year,
          endJm: testToday.month,
          endJd: 31,
          today: testToday,
        ),
      ).execute();
      expect(tempId.isSuccess, true);
      final during = await repo.currentPrices(
          storeId, productId, testToday.year, testToday.month, testToday.day);
      expect(during['sale_1']!['amount_rial'], 75000);
      await EndTemporaryPriceUseCase(
        db,
        EndTemporaryPriceInput(
          storeId: storeId,
          temporaryId: (tempId as UseCaseSuccess<String>).value,
          today: testToday,
        ),
      ).execute();
      final restored = await repo.currentPrices(
          storeId, productId, testToday.year, testToday.month, testToday.day);
      // the snapshot held "unset" — the restore writes the unset marker, so
      // the product is needs-price again, never a zero sellable price
      expect(restored['sale_1']!['amount_rial'], 0);
      final (rows, _) =
          await repo.listProducts(ProductListQuery(storeId: storeId));
      expect(rows.firstWhere((r) => r.id == productId).needsPrice, true);
      final history = await repo.priceHistory(storeId, productId);
      expect(history.map((h) => h['change_kind']),
          contains('temporary_end_restore'));
    });
  });

  group('per-warehouse list filter (parameter binding)', () {
    test('a warehouse filter returns only that warehouse quantity', () async {
      final productId = await createProduct(name: 'کالای انباری');
      // the bootstrap ships ONE default warehouse; add a second one
      final now = DateTime.now().microsecondsSinceEpoch;
      final secondWarehouseId = newId();
      await db.exec(
        'INSERT INTO warehouses(id, store_id, name, is_default,'
        ' created_at_utc_us, updated_at_utc_us, version)'
        ' VALUES (?, ?, ?, 0, ?, ?, 1)',
        [secondWarehouseId, storeId, 'انبار دوم', now, now],
      );
      final defaultRow = await db.queryOne(
        'SELECT id FROM warehouses WHERE store_id = ? AND is_default = 1',
        [storeId],
      );
      final w1 = defaultRow!['id'] as String;
      final w2 = secondWarehouseId;
      Future<void> movement(String warehouseId, int delta) async {
        final now = DateTime.now().microsecondsSinceEpoch;
        await db.exec(
          'INSERT INTO business_events(id, store_id, event_type, idempotency_key,'
          ' payload_hash, effective_jy, effective_jm, effective_jd,'
          ' recorded_at_utc_us) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            newId(),
            storeId,
            'system_adjustment',
            'test-$warehouseId-$delta-$now',
            'hash',
            testToday.year,
            testToday.month,
            testToday.day,
            now,
          ],
        );
        await db.exec(
          'INSERT INTO stock_movements(id, store_id, business_event_id, product_id,'
          ' warehouse_id, movement_type, quantity_delta, effective_jy,'
          ' effective_jm, effective_jd, created_at_utc_us)'
          ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            newId(),
            storeId,
            (await db.queryOne(
              'SELECT id FROM business_events WHERE store_id = ?'
              ' AND idempotency_key = ?',
              [storeId, 'test-$warehouseId-$delta-$now'],
            ))!['id'] as String,
            productId,
            warehouseId,
            'opening_in',
            delta,
            testToday.year,
            testToday.month,
            testToday.day,
            now,
          ],
        );
      }

      await movement(w1, 10);
      await movement(w2, 3);
      final storeWide = await repo.listProducts(ProductListQuery(
        storeId: storeId,
      ));
      expect(
          storeWide.$1.firstWhere((r) => r.id == productId).onHandScaled, 13);
      final scoped = await repo.listProducts(ProductListQuery(
        storeId: storeId,
        warehouseId: w1,
      ));
      expect(scoped.$1.firstWhere((r) => r.id == productId).onHandScaled, 10);
      final scopedBelow = await repo.listProducts(ProductListQuery(
        storeId: storeId,
        warehouseId: w1,
        stockStatus: 'in_stock',
      ));
      expect(
        scopedBelow.$1.firstWhere((r) => r.id == productId).onHandScaled,
        10,
      );
    });
  });

  Future<String> createNumberDef(String category,
      {required bool isRequiredFlag}) async {
    final result = await SaveAttributeDefinitionUseCase(
      db,
      SaveAttributeDefinitionInput(
        storeId: storeId,
        categoryId: category,
        key: 'weight_g',
        label: 'وزن گرم',
        valueType: AttributeValueType.number,
        selectionMode: 'single',
        isRequired: isRequiredFlag,
        today: testToday,
      ),
    ).execute();
    return (result as UseCaseSuccess<String>).value;
  }

  group('B-06 zero vs empty through the save paths', () {
    test('required numeric attribute accepts and stores a real zero', () async {
      final category = await createCategory('دسته عددی اجباری');
      final defId = await createNumberDef(category, isRequiredFlag: true);
      final productId =
          await createProduct(name: 'کالای صفر اجباری', categoryId: category);
      final save = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای صفر اجباری',
          categoryId: category,
          baseUnitId: 'unit-piece',
          attributeValues: {defId: RawAttributeValue(scaledNumber: 0)},
          today: testToday,
        ),
      ).execute();
      expect(save.isSuccess, true);
      final row = await db.queryOne(
        'SELECT value_integer FROM product_attribute_values'
        ' WHERE store_id = ? AND product_id = ? AND definition_id = ?'
        ' AND is_legacy = 0',
        [storeId, productId, defId],
      );
      expect(row!['value_integer'], 0);
    });

    test(
        'optional numeric zero is saved, survives normal saves and edits, '
        'and is never silently dropped', () async {
      final category = await createCategory('دسته عددی اختیاری');
      final defId = await createNumberDef(category, isRequiredFlag: false);
      final productId =
          await createProduct(name: 'کالای صفر اختیاری', categoryId: category);

      Future<UseCaseResult<String>> saveWith(int? scaled) => SaveProductUseCase(
            db,
            SaveProductInput(
              storeId: storeId,
              productId: productId,
              name: 'کالای صفر اختیاری',
              categoryId: category,
              baseUnitId: 'unit-piece',
              attributeValues: scaled == null
                  ? const {}
                  : {defId: RawAttributeValue(scaledNumber: scaled)},
              today: testToday,
            ),
          ).execute();

      Future<int?> storedValue() async {
        final row = await db.queryOne(
          'SELECT value_integer FROM product_attribute_values'
          ' WHERE store_id = ? AND product_id = ? AND definition_id = ?'
          ' AND is_legacy = 0',
          [storeId, productId, defId],
        );
        return row?['value_integer'] as int?;
      }

      // zero IS a value: stored, not dropped
      expect((await saveWith(0)).isSuccess, true);
      expect(await storedValue(), 0);

      // a NORMAL save (omitted entry = not part of the save) keeps the zero
      expect((await saveWith(null)).isSuccess, true);
      expect(await storedValue(), 0);

      // edit to non-zero and back to zero — no removal anywhere
      expect((await saveWith(900)).isSuccess, true);
      expect(await storedValue(), 900);
      expect((await saveWith(0)).isSuccess, true);
      expect(await storedValue(), 0);
      final kinds = (await repo.attributeValueEvents(storeId, productId))
          .map((e) => e['event_kind'] as String)
          .toList();
      expect(kinds, isNot(contains('removed')));
      expect(kinds, containsAll(['set', 'changed']));
    });
  });

  group('B-07 exact before/after history JSON contract', () {
    test('set/changed/removed carry the exact unified shape', () async {
      final category = await createCategory('دسته قرارداد');
      final defId = await createNumberDef(category, isRequiredFlag: false);
      final productId =
          await createProduct(name: 'کالای قرارداد', categoryId: category);

      Future<UseCaseResult<String>> saveWith(
              Map<String, RawAttributeValue> values) =>
          SaveProductUseCase(
            db,
            SaveProductInput(
              storeId: storeId,
              productId: productId,
              name: 'کالای قرارداد',
              categoryId: category,
              baseUnitId: 'unit-piece',
              attributeValues: values,
              today: testToday,
            ),
          ).execute();

      expect(
          (await saveWith({defId: RawAttributeValue(scaledNumber: 750)}))
              .isSuccess,
          true);
      final setEvent = (await repo.attributeValueEvents(storeId, productId))
          .firstWhere((e) => e['event_kind'] == 'set');
      expect(
          jsonDecode(setEvent['old_value_json'] as String), {'kind': 'empty'});
      expect(jsonDecode(setEvent['new_value_json'] as String),
          {'kind': 'number', 'number': 750});

      expect(
          (await saveWith({defId: RawAttributeValue(scaledNumber: 900)}))
              .isSuccess,
          true);
      final changedEvent = (await repo.attributeValueEvents(storeId, productId))
          .firstWhere((e) => e['event_kind'] == 'changed');
      expect(jsonDecode(changedEvent['old_value_json'] as String),
          {'kind': 'number', 'number': 750});
      expect(jsonDecode(changedEvent['new_value_json'] as String),
          {'kind': 'number', 'number': 900});

      expect(
          (await saveWith({defId: const RawAttributeValue()})).isSuccess, true);
      final removedEvent = (await repo.attributeValueEvents(storeId, productId))
          .firstWhere((e) => e['event_kind'] == 'removed');
      expect(jsonDecode(removedEvent['old_value_json'] as String),
          {'kind': 'number', 'number': 900});
      expect(jsonDecode(removedEvent['new_value_json'] as String),
          {'kind': 'empty'});
    });

    test('select values record option id AND display value on both sides',
        () async {
      final category = await createCategory('دسته انتخابی قرارداد');
      final defResult = await SaveAttributeDefinitionUseCase(
        db,
        SaveAttributeDefinitionInput(
          storeId: storeId,
          categoryId: category,
          key: 'size',
          label: 'اندازه',
          valueType: AttributeValueType.select,
          selectionMode: 'single',
          isRequired: false,
          today: testToday,
          options: const [
            AttributeOptionInput(value: 'کوچک'),
            AttributeOptionInput(value: 'بزرگ'),
          ],
        ),
      ).execute();
      final defId = (defResult as UseCaseSuccess<String>).value;
      final productId = await createProduct(
          name: 'کالای انتخابی قرارداد', categoryId: category);

      Future<String> optionId(String value) async {
        final row = await db.queryOne(
          'SELECT id FROM attribute_options'
          ' WHERE store_id = ? AND definition_id = ? AND value = ?',
          [storeId, defId, value],
        );
        return row!['id'] as String;
      }

      Future<UseCaseResult<String>> saveWithOption(String targetOptionId) =>
          SaveProductUseCase(
            db,
            SaveProductInput(
              storeId: storeId,
              productId: productId,
              name: 'کالای انتخابی قرارداد',
              categoryId: category,
              baseUnitId: 'unit-piece',
              attributeValues: {
                defId: RawAttributeValue(optionId: targetOptionId),
              },
              today: testToday,
            ),
          ).execute();

      final smallId = await optionId('کوچک');
      final largeId = await optionId('بزرگ');
      expect((await saveWithOption(smallId)).isSuccess, true);
      expect((await saveWithOption(largeId)).isSuccess, true);
      final changedEvent = (await repo.attributeValueEvents(storeId, productId))
          .firstWhere((e) => e['event_kind'] == 'changed');
      // the SAME shape on both sides: id AND display value together
      expect(jsonDecode(changedEvent['old_value_json'] as String), {
        'kind': 'select',
        'option': {'id': smallId, 'value': 'کوچک'},
      });
      expect(jsonDecode(changedEvent['new_value_json'] as String), {
        'kind': 'select',
        'option': {'id': largeId, 'value': 'بزرگ'},
      });
    });

    test(
        'compatible numeric zero survives a category move; the mapped event '
        'records an inner value OBJECT (never a double-encoded string)',
        () async {
      final sourceCategory = await createCategory('دسته مبدأ صفر');
      final destinationCategory = await createCategory('دسته مقصد صفر');
      // same key+type on both categories → compatible
      final srcDefId =
          await createNumberDef(sourceCategory, isRequiredFlag: false);
      final dstDefId =
          await createNumberDef(destinationCategory, isRequiredFlag: false);
      final productId = await createProduct(
          name: 'کالای صفر متحرک', categoryId: sourceCategory);
      final setZero = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای صفر متحرک',
          categoryId: sourceCategory,
          baseUnitId: 'unit-piece',
          attributeValues: {srcDefId: RawAttributeValue(scaledNumber: 0)},
          today: testToday,
        ),
      ).execute();
      expect(setZero.isSuccess, true);

      final move = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای صفر متحرک',
          categoryId: destinationCategory,
          baseUnitId: 'unit-piece',
          categoryChanged: true,
          today: testToday,
        ),
      ).execute();
      expect(move.isSuccess, true);

      final row = await db.queryOne(
        'SELECT definition_id, value_integer FROM product_attribute_values'
        ' WHERE store_id = ? AND product_id = ? AND is_legacy = 0',
        [storeId, productId],
      );
      expect(row!['definition_id'], dstDefId);
      expect(row['value_integer'], 0);

      final mappedEvent = (await repo.attributeValueEvents(storeId, productId))
          .firstWhere((e) => e['event_kind'] == 'mapped');
      final oldJson =
          jsonDecode(mappedEvent['old_value_json'] as String) as Map;
      final newJson =
          jsonDecode(mappedEvent['new_value_json'] as String) as Map;
      expect(oldJson['definition'], srcDefId);
      expect(newJson['definition'], dstDefId);
      // the inner value must decode to a MAP with the exact contract shape —
      // a regression of the double-encoded-string bug fails here
      expect(oldJson['value'], {'kind': 'number', 'number': 0});
      expect(newJson['value'], {'kind': 'number', 'number': 0});
    });

    test('kept_legacy records the exact old value and the empty after',
        () async {
      final sourceCategory = await createCategory('دسته مبدأ قدیمی');
      final destinationCategory = await createCategory('دسته مقصد قدیمی');
      final srcDefId =
          await createNumberDef(sourceCategory, isRequiredFlag: false);
      final productId =
          await createProduct(name: 'کالای قدیمی', categoryId: sourceCategory);
      final setOld = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای قدیمی',
          categoryId: sourceCategory,
          baseUnitId: 'unit-piece',
          attributeValues: {srcDefId: RawAttributeValue(scaledNumber: 750)},
          today: testToday,
        ),
      ).execute();
      expect(setOld.isSuccess, true);

      final move = await SaveProductUseCase(
        db,
        SaveProductInput(
          storeId: storeId,
          productId: productId,
          name: 'کالای قدیمی',
          categoryId: destinationCategory,
          baseUnitId: 'unit-piece',
          categoryChanged: true,
          legacyAttributeValues: {
            srcDefId: RawAttributeValue(scaledNumber: 750),
          },
          today: testToday,
        ),
      ).execute();
      expect(move.isSuccess, true);

      final legacyRow = await db.queryOne(
        'SELECT is_legacy, value_integer FROM product_attribute_values'
        ' WHERE store_id = ? AND product_id = ?',
        [storeId, productId],
      );
      expect(legacyRow!['is_legacy'], 1);
      expect(legacyRow['value_integer'], 750);

      final keptEvent = (await repo.attributeValueEvents(storeId, productId))
          .firstWhere((e) => e['event_kind'] == 'kept_legacy');
      expect(jsonDecode(keptEvent['old_value_json'] as String),
          {'kind': 'number', 'number': 750});
      expect(
          jsonDecode(keptEvent['new_value_json'] as String), {'kind': 'empty'});
    });
  });
}

AttributeDefinitionView _defView(String id) => AttributeDefinitionView(
      id: id,
      categoryId: 'cat',
      key: 'k',
      label: 'ویژگی',
      valueType: AttributeValueType.text,
      selectionMode: 'single',
      isRequired: false,
      isActive: true,
    );

/// Bundled source truncated to the first 20 migrations (the v20 baseline).
class GeneratedMigrationsSource20 implements MigrationsSource {
  const GeneratedMigrationsSource20();

  @override
  List<SqlScript> get migrations =>
      kMigrations.where((m) => m.version <= 20).toList(growable: false);

  @override
  List<SqlScript> get seeds => kSeeds;

  @override
  int get latestSchemaVersion => 20;
}
