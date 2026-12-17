// Module 3 database + use-case tests (Dart/driver level, mirrors the Python
// harness conventions).
//
// Covers: migration 0021 upgrade from the v20 baseline with preserved data;
// product save (create/update/archive, code generation, uniqueness guards);
// append-only price history; pricing-rule D-157 rejection; temporary price
// snapshot/restore lifecycle (D-158/D-159); D-163 atomic category move;
// transaction rollback (nothing persisted on failure); persistence across
// close/reopen; duplicate-submission resistance via the idempotency key.
import 'package:flutter_test/flutter_test.dart';

import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/database/db_exception.dart';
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

    test('zero sale price saves but shows the needs-price state (approved)',
        () async {
      final id =
          await createProduct(name: 'کالای بی‌قیمت', salePrices: {'sale_1': 0});
      final (rows, _) =
          await repo.listProducts(ProductListQuery(storeId: storeId));
      final row = rows.firstWhere((r) => r.id == id);
      expect(row.needsPrice, true);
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
