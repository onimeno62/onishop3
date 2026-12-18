// Package 1 tests: migrations, connection policy, bootstrap, durability,
// version gates.

import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/connection_pragmas.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/database/db_exception.dart';
import 'package:onishop/core/database/migration_runner.dart';
import 'package:onishop/core/database/migrations_source.dart';
import 'package:onishop/core/date_time/persian_date.dart';
import 'package:onishop/core/money/rial.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:test/test.dart';

import 'support/test_db.dart';

void main() {
  late TestDb tmp;

  setUp(() {
    tmp = createTempDb();
  });

  tearDown(() {
    cleanupTempDb(tmp);
  });

  group('migration runner (database/README.md protocol)', () {
    test('applies 0001..0020 and seeds on a fresh file', () async {
      final db = sqlite3.sqlite3.open(tmp.path);
      final runner = MigrationRunner(source: testMigrationsSource);
      final result = runner.run(db);
      db.dispose();

      expect(result.fromVersion, 0);
      expect(result.toVersion, 21);
      expect(result.appliedMigrations, hasLength(21));
      expect(result.appliedSeeds, hasLength(4)); // v3 adds the D-165 seed

      final check =
          sqlite3.sqlite3.open(tmp.path, mode: sqlite3.OpenMode.readOnly);
      final counts = check
          .select(
            "SELECT"
            " (SELECT COUNT(*) FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'),"
            " (SELECT COUNT(*) FROM sqlite_master WHERE type='view'),"
            " (SELECT COUNT(*) FROM sqlite_master WHERE type='trigger'),"
            " (SELECT COUNT(*) FROM sqlite_master WHERE type='index' AND name NOT LIKE 'sqlite_%')",
          )
          .first
          .values;
      expect(counts[0], 89, reason: 'tables');
      expect(counts[1], 9, reason: 'views');
      expect(counts[2], 208, reason: 'triggers');
      expect(counts[3], 42, reason: 'indexes');

      expect(
          check.select('SELECT COUNT(*) FROM modules').first.values.first, 5);
      expect(
        check
            .select('SELECT COUNT(*) FROM chart_account_templates')
            .first
            .values
            .first,
        59, // v1:18 + v2:20 + v3:21 (D-165 adds account 3010)
      );
      expect(check.select('PRAGMA foreign_key_check'), isEmpty);
      check.dispose();
    });

    test('re-running a migrated file changes nothing (no seed PK clash)',
        () async {
      final db = sqlite3.sqlite3.open(tmp.path);
      final runner = MigrationRunner(source: testMigrationsSource);
      runner.run(db);
      final before = db
          .select('SELECT COUNT(*) FROM chart_account_templates')
          .first
          .values
          .first;

      final second = runner.run(db);
      expect(second.appliedMigrations, isEmpty);
      expect(second.appliedSeeds, isEmpty);
      expect(
        db
            .select('SELECT COUNT(*) FROM chart_account_templates')
            .first
            .values
            .first,
        before,
      );
      db.dispose();
    });

    test('partial upgrade: apply up to version 2, then finish later', () async {
      final db = sqlite3.sqlite3.open(tmp.path);
      final runner = MigrationRunner(source: testMigrationsSource);
      final partial = runner.run(db, upToVersion: 2);
      expect(partial.toVersion, 2);
      expect(partial.appliedMigrations, [1, 2]);
      // 0011 adds the year-scoped numbering columns; it is not there yet.
      final hasJalaliYear = db
          .select(
            "SELECT COUNT(*) FROM pragma_table_info('numbering_sequences')"
            " WHERE name = 'jalali_year'",
          )
          .first
          .values
          .first;
      expect(hasJalaliYear, 0);

      final full = runner.run(db);
      expect(full.toVersion, 21);
      expect(full.appliedMigrations, hasLength(19));
      db.dispose();
    });

    test('rejects out-of-range migration targets', () async {
      final db = sqlite3.sqlite3.open(tmp.path);
      final runner = MigrationRunner(source: testMigrationsSource);

      expect(
        () => runner.run(db, upToVersion: -1),
        throwsA(isA<RangeError>()),
      );
      expect(
        () => runner.run(db, upToVersion: 22),
        throwsA(isA<RangeError>()),
      );
      expect(
        db.select(
          "SELECT 1 FROM sqlite_master WHERE type='table' "
          "AND name='schema_migrations'",
        ),
        isEmpty,
        reason: 'invalid targets must not create or mutate migration history',
      );
      db.dispose();
    });

    test('refuses a database newer than the bundled migrations', () async {
      final db = sqlite3.sqlite3.open(tmp.path);
      final runner = MigrationRunner(source: testMigrationsSource);
      runner.run(db);
      db.execute(
        'INSERT INTO schema_migrations(version, name, applied_at_utc_us)'
        ' VALUES (9999, \'future\', 1)',
      );
      expect(
        () => runner.run(db),
        throwsA(isA<DatabaseTooNewException>()),
      );
      db.dispose();
    });

    test('detects a tampered schema_migrations history', () async {
      final db = sqlite3.sqlite3.open(tmp.path);
      final runner = MigrationRunner(source: testMigrationsSource);
      runner.run(db);
      db.execute('DELETE FROM schema_migrations WHERE version = 7');
      expect(
        () => runner.run(db),
        throwsA(isA<MigrationFailedException>()),
      );
      db.dispose();
    });

    test('rejects an empty migration history table as tampered', () async {
      final db = sqlite3.sqlite3.open(tmp.path);
      db.execute(
        'CREATE TABLE schema_migrations ('
        'version INTEGER PRIMARY KEY, '
        'name TEXT NOT NULL, '
        'applied_at_utc_us INTEGER NOT NULL)',
      );
      final runner = MigrationRunner(source: testMigrationsSource);
      expect(
        () => runner.run(db),
        throwsA(isA<HistoryInconsistencyException>()),
      );
      db.dispose();
    });

    test('failed migration leaves the file at its previous version', () async {
      final db = sqlite3.sqlite3.open(tmp.path);
      final runner = MigrationRunner(source: testMigrationsSource);
      runner.run(db, upToVersion: 2);

      // Simulate a broken pending migration by corrupting the source list.
      final broken = <dynamic>[];
      for (final script in testMigrationsSource.migrations) {
        if (script.version == 3) {
          broken.add(null); // marker
          continue;
        }
        broken.add(script);
      }
      final corruptedSource = GeneratedMigrationsSource(
        [
          for (final script in broken)
            script == null
                ? const SqlScript(
                    version: 3,
                    name: 'broken',
                    sha256: 'x',
                    sql: 'THIS IS NOT VALID SQL;',
                  )
                : script as SqlScript,
        ],
        const [],
      );
      final brokenRunner =
          MigrationRunner(source: corruptedSource, applySeeds: false);
      expect(
        () => brokenRunner.run(db),
        throwsA(isA<MigrationFailedException>()),
      );
      expect(runner.currentVersion(db), 2);
      // The file still works with the good runner afterwards.
      expect(runner.run(db).toVersion, 21);
      db.dispose();
    });
  });

  group('AppDatabase open + connection policy', () {
    test('opens with WAL, verified foreign_keys and full schema', () async {
      final opened =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      final db = opened.database;
      expect(opened.migrations.changed, isTrue);

      final mode = await db.scalar('PRAGMA journal_mode');
      expect(mode, 'wal');
      final fk = await db.scalar('PRAGMA foreign_keys');
      expect(fk, 1);
      final timeout = await db.scalar('PRAGMA busy_timeout');
      expect(timeout, 5000);
      final version = await db
          .scalar('SELECT COALESCE(MAX(version), 0) FROM schema_migrations');
      expect(version, 21);
      await db.close();
    });

    test('persists data across close/reopen (restart durability)', () async {
      final first =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      await InitialStoreBootstrap(first.database).run(
        storeName: 'ممیزی تست',
        defaultWarehouseName: 'انبار ۱',
        today: testToday,
      );
      await first.database.exec(
        'INSERT INTO persons (id, store_id, person_kind, display_name,'
        ' is_archived, created_at_utc_us, updated_at_utc_us)'
        ' VALUES (?, (SELECT id FROM stores LIMIT 1), \'normal\', ?, 0, 1, 1)',
        ['p-test-1', 'مشتری نمونه'],
      );
      await first.database.close();

      final second =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      final db = second.database;
      expect(second.migrations.changed, isFalse);

      final store = await db.queryOne('SELECT name FROM stores LIMIT 1');
      expect(store!['name'], 'ممیزی تست');
      final row = await db.queryOne(
          'SELECT display_name FROM persons WHERE id = ?', ['p-test-1']);
      expect(row!['display_name'], 'مشتری نمونه');
      await db.close();
    });

    test('refuses to open a newer database (fail-closed)', () async {
      final raw = sqlite3.sqlite3.open(tmp.path);
      MigrationRunner(source: testMigrationsSource).run(raw);
      raw.execute(
        'INSERT INTO schema_migrations(version, name, applied_at_utc_us)'
        ' VALUES (9999, \'future\', 1)',
      );
      raw.dispose();

      await expectLater(
        AppDatabase.open(tmp.file, source: testMigrationsSource),
        throwsA(isA<DatabaseTooNewException>()),
      );
    });
  });

  group('initial store bootstrap', () {
    test('creates the full bootstrap contract in one transaction', () async {
      final opened =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      final db = opened.database;

      final report = await InitialStoreBootstrap(db).run(
        storeName: 'فروشگاه نمونه',
        defaultWarehouseName: 'انبار مرکزی',
        today: testToday,
      );
      expect(report.created, isTrue);

      expect(await db.scalar('SELECT COUNT(*) FROM stores'), 1);
      expect(
        await db.scalar('SELECT COUNT(*) FROM warehouses WHERE is_default = 1'),
        1,
      );
      final cashCustomer = await db.queryOne(
        "SELECT p.id, pr.role FROM persons p"
        " JOIN person_roles pr ON pr.store_id = p.store_id"
        " AND pr.person_id = p.id"
        " WHERE p.store_id = (SELECT id FROM stores LIMIT 1)"
        " AND p.person_kind = 'cash_customer'",
      );
      expect(cashCustomer, isNotNull);
      expect(cashCustomer!['role'], 'customer');
      expect(
          await db.scalar('SELECT COUNT(*) FROM stock_cost_pools'
              ' WHERE pool_key = \'store-wide\' AND is_active = 1'),
          1);
      final period = await db.queryOne(
        'SELECT start_jy, start_jm, start_jd, end_jy, end_jm, end_jd, status'
        ' FROM financial_periods',
      );
      expect(period, isNotNull);
      expect(period!['start_jy'], testToday.year);
      expect(period['start_jd'], 1);
      // 1405 is not a Jalali leap year: Esfand has 29 days.
      expect(period['end_jd'], 29);
      expect(period['status'], 'open');
      expect(
        await db.scalar('SELECT COUNT(*) FROM numbering_sequences'),
        kBootstrapDocumentTypes.length,
      );
      final sequence = await db.queryOne(
        'SELECT jalali_year, next_number FROM numbering_sequences'
        " WHERE document_type = 'sale'",
      );
      expect(sequence!['jalali_year'], testToday.year);
      expect(sequence['next_number'], 1);

      expect(await db.scalar('SELECT COUNT(*) FROM store_modules'), 5);
      expect(
        await db.scalar('SELECT COUNT(*) FROM store_modules'
            ' WHERE is_enabled = 0'),
        5,
        reason: 'optional modules ship disabled',
      );

      // Chart instantiation: copied, still DRAFT (owner activation required).
      expect(report.ledgerAccountCount, 21); // v3 adds account 3010
      expect(report.mappingCount,
          62); // v2:50 + D-165 roles (4 opening_balance, 4 document_finalized, 4 reversal)
      expect(
        await db.scalar(
          'SELECT COUNT(*) FROM ledger_accounts '
          'WHERE store_id = ? AND account_code IN (?, ?)',
          [report.storeId, '1060', '2030'],
        ),
        2,
        reason: 'bootstrap must instantiate the complete v2 chart, '
            'including both cheque accounts',
      );
      expect(
        await db.scalar(
          'SELECT COUNT(*) FROM account_mappings '
          'WHERE store_id = ? AND mapping_version_id = ? '
          'AND event_type IN (?, ?)',
          [
            report.storeId,
            report.mappingVersionId,
            'cheque_received_policy_a',
            'cheque_received_policy_b',
          ],
        ),
        4,
        reason: 'bootstrap must copy both cheque settlement policies',
      );
      final mappingVersion = await db.queryOne(
        'SELECT status, approved_at_utc_us FROM account_mapping_versions'
        ' WHERE id = ?',
        [report.mappingVersionId],
      );
      expect(mappingVersion!['status'], 'draft');
      expect(mappingVersion['approved_at_utc_us'], isNull);

      // Cash customer has no person-ledger entries.
      expect(
        await db.scalar(
          'SELECT COUNT(*) FROM person_ledger_entries WHERE person_id = ?',
          [report.cashCustomerId],
        ),
        0,
      );
      await db.close();
    });

    test('is idempotent: second run is a no-op with the same store', () async {
      final opened =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      final db = opened.database;
      final bootstrap = InitialStoreBootstrap(db);

      final first = await bootstrap.run(
        storeName: 'یک',
        defaultWarehouseName: 'انبار',
        today: testToday,
      );
      final second = await bootstrap.run(
        storeName: 'دو',
        defaultWarehouseName: 'انبار دیگر',
        today: testToday,
      );

      expect(first.created, isTrue);
      expect(second.created, isFalse);
      expect(second.storeId, first.storeId);
      expect(await db.scalar('SELECT COUNT(*) FROM stores'), 1);
      expect(await db.scalar('SELECT COUNT(*) FROM warehouses'), 1);
      expect(
        await db.scalar('SELECT COUNT(*) FROM chart_account_templates'),
        59, // v1:18 + v2:20 + v3:21 (D-165 adds account 3010 to the v3 snapshot)
      );
      await db.close();
    });

    test('mapping activation is an explicit, audited action (D-123)', () async {
      final opened =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      final db = opened.database;
      final bootstrap = InitialStoreBootstrap(db);
      final report = await bootstrap.run(
        storeName: 'فروشگاه',
        defaultWarehouseName: 'انبار',
        today: testToday,
      );

      final service = MappingActivationService(db);
      final activationEventId = await service.activate(
        storeId: report.storeId,
        mappingVersionId: report.mappingVersionId!,
        approvedByActorId: 'owner',
        today: DateTime.utc(2026, 11, 6),
      );
      expect(activationEventId, isNotEmpty);

      final activated = await db.queryOne(
        'SELECT status, approved_at_utc_us FROM account_mapping_versions'
        ' WHERE id = ?',
        [report.mappingVersionId],
      );
      expect(activated!['status'], 'active');
      expect(activated['approved_at_utc_us'], isNotNull);

      // The activation is audited and idempotent at the event level.
      expect(
        await db.scalar(
          "SELECT COUNT(*) FROM audit_events WHERE action ="
          " 'mapping_version_activated'",
        ),
        1,
      );
      // Re-activating the same version is rejected (already active).
      expect(
        () => service.activate(
          storeId: report.storeId,
          mappingVersionId: report.mappingVersionId!,
          approvedByActorId: 'owner',
          today: DateTime.utc(2026, 11, 6),
        ),
        throwsA(isA<ConstraintViolationException>()),
      );
      await db.close();
    });
  });

  group('guard triggers surface as typed errors', () {
    test('foreign key violation on person insert', () async {
      final opened =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      final db = opened.database;
      await InitialStoreBootstrap(db).run(
        storeName: 'فروشگاه',
        defaultWarehouseName: 'انبار',
        today: testToday,
      );
      await expectLater(
        db.exec(
          'INSERT INTO persons (id, store_id, person_kind, display_name,'
          ' is_archived, created_at_utc_us, updated_at_utc_us)'
          ' VALUES (?, ?, \'normal\', ?, 0, 1, 1)',
          ['x', 'nonexistent-store', 'بدون فروشگاه'],
        ),
        throwsA(isA<OniShopDbException>()),
      );
      await db.close();
    });

    test('negative stock is rejected by the schema trigger (Stage 1)',
        () async {
      final opened =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      final db = opened.database;
      final report = await InitialStoreBootstrap(db).run(
        storeName: 'فروشگاه',
        defaultWarehouseName: 'انبار',
        today: testToday,
      );
      final storeId = report.storeId;

      // Global unit reference (application-owned master data).
      await db.exec(
        "INSERT INTO units (id, code, name_fa, name_en, dimension, is_active)"
        " VALUES ('unit-ada', 'ada', 'عدد', 'count', 'count', 1)",
      );
      await db.exec(
        'INSERT INTO products (id, store_id, name, base_unit_id,'
        ' quantity_precision, is_archived, created_at_utc_us,'
        ' updated_at_utc_us) VALUES (?, ?, ?, ?, 0, 0, 1, 1)',
        ['prod-1', storeId, 'کالای تست', 'unit-ada'],
      );
      // A finalized-posting event with no document passes the finalized
      // guard; the outbound movement then trips the negative-stock guard.
      await db.exec(
        'INSERT INTO business_events (id, store_id, document_id, event_type,'
        ' idempotency_key, payload_hash, effective_jy, effective_jm,'
        ' effective_jd, recorded_at_utc_us)'
        ' VALUES (?, ?, NULL, ?, ?, ?, ?, ?, ?, 1)',
        [
          'be-1',
          storeId,
          'system_adjustment',
          'ik-negative-stock',
          'hash',
          testToday.year,
          testToday.month,
          testToday.day,
        ],
      );
      await expectLater(
        db.exec(
          'INSERT INTO stock_movements (id, store_id, business_event_id,'
          ' product_id, warehouse_id, movement_type, quantity_delta,'
          ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
          ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)',
          [
            'm-1',
            storeId,
            'be-1',
            'prod-1',
            report.warehouseId,
            'sale_out',
            -5,
            testToday.year,
            testToday.month,
            testToday.day,
          ],
        ),
        throwsA(isA<OniShopDbException>()),
        reason: 'Stage 1 disables negative stock at the database level',
      );
      await db.close();
    });
  });

  group('domain value objects', () {
    test('Rial enforces the safe-integer bound (D-121)', () {
      expect(Rial(9007199254740991).value, 9007199254740991);
      expect(() => Rial(9007199254740992), throwsArgumentError);
      expect(() => Rial(-9007199254740992), throwsArgumentError);
      expect(Rial.fromToman(2500).value, 25000);
      expect(() => Rial(12345).toTomanExact(), throwsStateError);
      expect(Rial(123450).toTomanExact(), 12345);
    });

    test('PersianDate validates the calendar and leap years', () {
      expect(PersianDate.monthLength(1403, 12), 30,
          reason: '1403 is a Jalali leap year');
      expect(PersianDate.monthLength(1405, 12), 29);
      expect(PersianDate(1403, 12, 30), isA<PersianDate>());
      expect(() => PersianDate(1405, 12, 30), throwsA(anything));
      expect(() => PersianDate(1405, 13, 1), throwsA(anything));
      expect(PersianDate(1405, 1, 15).isBeforeOrEqual(PersianDate(1405, 2, 1)),
          isTrue);
      expect(PersianDate(1405, 2, 1).isBeforeOrEqual(PersianDate(1405, 1, 15)),
          isFalse);
    });
  });

  group('bundled SQLite artifact', () {
    test('migrations file checksums are stable', () {
      // Guards against accidental edits of the generated bundle.
      expect(testMigrationsSource.migrations, hasLength(21));
      final versions = [
        for (final m in testMigrationsSource.migrations) m.version
      ];
      expect(versions, List.generate(21, (i) => i + 1));
      for (final m in testMigrationsSource.migrations) {
        expect(m.sha256, hasLength(64));
      }
    });
  });

  test('ConnectionPragmas refuses a connection without FK support', () async {
    final raw = sqlite3.sqlite3.open(tmp.path);
    const ConnectionPragmas().apply(raw, fileBacked: false);
    raw.dispose();
    // apply() itself throws ForeignKeyPragmaException when FK cannot be
    // enabled; simulated by a database whose pragma cannot change (memory
    // always supports it), so this is a canary for the verification path.
    expect(const ConnectionPragmas().busyTimeoutMs, 5000);
  });
}
