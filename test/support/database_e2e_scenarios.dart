// oniShop database end-to-end scenarios — the REAL application stack
// (AppDatabase open, the platform SQLite engine, migrations, bootstrap,
// guards) executed as one uninterrupted lifecycle.
//
// The same suite runs in two CI jobs:
//   - dart-tests (Linux host): system SQLite, temp-dir database file.
//   - android-database-tests (Android emulator): the app process, the
//     bundled per-ABI SQLite engine and a real device directory.
// Covered checklist: fresh database creation, runtime SQLite version >= 3.37
// (STRICT), migrations 0001..0021 from an empty file, database object
// counts, bootstrap, seed/bootstrap data checks, valid writes, close,
// reopen, persistence, read/write after reopen, simulated error paths,
// migration/bootstrap idempotency, PRAGMA re-verification after reopen.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/database/db_exception.dart';
import 'package:onishop/core/database/migration_runner.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

import 'test_db.dart';

/// Device path on Android/emulator; system temp on the Linux host (the
/// path_provider platform channel is unavailable under the host tester).
Future<Directory> resolveDatabaseDirectory() async {
  try {
    return await getApplicationDocumentsDirectory();
  } on MissingPluginException {
    return Directory.systemTemp;
  } on StateError {
    // A tester environment without an initialized ServicesBinding.
    return Directory.systemTemp;
  }
}

void _log(String message) {
  // ignore: avoid_print
  print('oniShop E2E: $message');
}

void runDatabaseE2eScenarios() {
  test('database lifecycle end-to-end', () async {
    final source = testMigrationsSource;
    final dir = await resolveDatabaseDirectory();
    final dbFile = File(
      '${dir.path}/onishop_e2e_${DateTime.now().millisecondsSinceEpoch}.db',
    );
    _log('database file ${dbFile.path}');
    _log('OS ${Platform.operatingSystem} ${Platform.operatingSystemVersion}');

    try {
      // --- runtime SQLite version and STRICT capability --------------------
      final versionText = sqlite3.sqlite3.version.libVersion;
      _log('runtime SQLite $versionText');
      final parts = versionText.split('.').map(int.parse).toList();
      final versionNumber = parts[0] * 1000000 + parts[1] * 1000 + parts[2];
      expect(versionNumber, greaterThanOrEqualTo(3042000),
          reason: 'STRICT tables need SQLite >= 3.37; the platform engine '
              'must be recent');
      final probe = sqlite3.sqlite3.openInMemory();
      probe.execute('CREATE TABLE strict_probe(a INTEGER) STRICT');
      expect(
        () => probe.execute("INSERT INTO strict_probe VALUES ('oops')"),
        throwsA(anything),
        reason: 'the platform engine must enforce STRICT typing',
      );
      probe.dispose();

      // --- fresh database file, migrations 0001..0020 from empty -----------
      final opened = await AppDatabase.open(dbFile, source: source);
      final db = opened.database;
      expect(opened.migrations.fromVersion, 0);
      expect(opened.migrations.toVersion, 21);
      expect(opened.migrations.appliedMigrations, hasLength(21));
      expect(opened.migrations.appliedSeeds, hasLength(4));

      // --- database object counts after migration ---------------------------
      expect(
        await db.scalar("SELECT COUNT(*) FROM sqlite_master"
            " WHERE type='table' AND name NOT LIKE 'sqlite_%'"),
        89,
        reason: 'tables',
      );
      expect(
        await db.scalar("SELECT COUNT(*) FROM sqlite_master WHERE type='view'"),
        9,
        reason: 'views',
      );
      expect(
        await db
            .scalar("SELECT COUNT(*) FROM sqlite_master WHERE type='trigger'"),
        208,
        reason: 'triggers',
      );
      expect(
        await db.scalar("SELECT COUNT(*) FROM sqlite_master"
            " WHERE type='index' AND name NOT LIKE 'sqlite_%'"),
        42,
        reason: 'indexes',
      );

      // --- bootstrap and its data contract ----------------------------------
      final report = await InitialStoreBootstrap(db).run(
        storeName: 'فروشگاه تست E2E',
        defaultWarehouseName: 'انبار مرکزی',
        today: testToday,
      );
      expect(report.created, isTrue);
      expect(await db.scalar('SELECT COUNT(*) FROM stores'), 1);
      expect(await db.scalar('SELECT COUNT(*) FROM modules'), 5);
      expect(
        await db
            .scalar('SELECT COUNT(*) FROM store_modules WHERE is_enabled = 0'),
        5,
        reason: 'optional modules ship disabled',
      );
      expect(
        await db.scalar('SELECT COUNT(*) FROM chart_account_templates'),
        59,
        reason: 'versioned generic chart template snapshots applied: '
            'v1(18) + v2(20) + v3(21) all remain present and untouched',
      );
      // Historical versions must survive untouched (D-123 reproducibility);
      // the numbers are the complete per-version snapshots, not a running
      // total: v1 = 18 accounts, v2 = 20 accounts, v3 = 21 accounts
      // (v3 = v2 + the D-165 account 3010).
      expect(
        await db.scalar('SELECT COUNT(*) FROM chart_account_templates'
            ' WHERE template_version = 1'),
        18,
        reason: 'historical v1 snapshot preserved',
      );
      expect(
        await db.scalar('SELECT COUNT(*) FROM chart_account_templates'
            ' WHERE template_version = 2'),
        20,
        reason: 'historical v2 snapshot preserved',
      );
      expect(
        await db.scalar('SELECT COUNT(*) FROM chart_account_templates'
            ' WHERE template_version = 3'),
        21,
        reason: 'active v3 snapshot (v2 + account 3010 per D-165)',
      );
      expect(
        await db.scalar('SELECT COUNT(*) FROM chart_mapping_templates'
            ' WHERE template_version = 3'),
        62,
        reason: 'active v3 mapping snapshot (v2 50 + 12 D-165 opening rows)',
      );
      // Bootstrap instantiates ONLY the latest template version
      // (MAX(template_version) = v3): the store chart is the active
      // snapshot — 21 accounts and 62 mappings — not the 59-row historical
      // total across all template versions.
      expect(report.ledgerAccountCount, 21,
          reason: 'bootstrap copies the MAX(template_version) v3 snapshot');
      expect(report.mappingCount, 62);
      expect(
        await db.scalar(
            'SELECT COUNT(*) FROM ledger_accounts WHERE store_id = ?',
            [report.storeId]),
        21,
        reason: 'the store chart equals the active v3 snapshot',
      );
      final mappingVersion = await db.queryOne(
        'SELECT status FROM account_mapping_versions WHERE id = ?',
        [report.mappingVersionId],
      );
      expect(mappingVersion!['status'], 'draft',
          reason: 'D-123: activation is a separate owner action');
      expect(
        await db.scalar('SELECT COUNT(*) FROM numbering_sequences'),
        kBootstrapDocumentTypes.length,
      );
      final cash = await db.queryOne(
        "SELECT id FROM persons WHERE store_id = ?"
        " AND person_kind = 'cash_customer'",
        [report.storeId],
      );
      expect(cash, isNotNull);

      // --- valid test data ---------------------------------------------------
      await db.exec(
        "INSERT INTO units (id, code, name_fa, name_en, dimension, is_active)"
        " VALUES ('e2e-unit', 'ada', 'عدد', 'count', 'count', 1)",
      );
      await db.exec(
        'INSERT INTO products (id, store_id, name, base_unit_id,'
        ' quantity_precision, is_archived, created_at_utc_us,'
        ' updated_at_utc_us) VALUES (?, ?, ?, ?, 0, 0, 1, 1)',
        ['e2e-prod', report.storeId, 'کالای E2E', 'e2e-unit'],
      );
      await db.exec(
        'INSERT INTO persons (id, store_id, person_kind, display_name,'
        ' is_archived, created_at_utc_us, updated_at_utc_us)'
        ' VALUES (?, ?, \'normal\', ?, 0, 1, 1)',
        ['e2e-person-1', report.storeId, 'مشتری E2E'],
      );

      // --- PRAGMA policy on the live connection ------------------------------
      expect(await db.scalar('PRAGMA journal_mode'), 'wal');
      expect(await db.scalar('PRAGMA foreign_keys'), 1);
      expect(await db.scalar('PRAGMA busy_timeout'), 5000);
      expect(await db.scalar('PRAGMA synchronous'), 2,
          reason: 'synchronous=FULL');

      // --- close --------------------------------------------------------------
      await db.close();

      // --- reopen, persistence, read/write after reopen ----------------------
      final reopened = await AppDatabase.open(dbFile, source: source);
      final db2 = reopened.database;
      expect(reopened.migrations.changed, isFalse,
          reason: 'a migrated file must not re-apply anything');

      expect(
        await db2
            .queryOne('SELECT name FROM products WHERE id = ?', ['e2e-prod']),
        isNotNull,
        reason: 'product persisted across close/reopen',
      );
      expect(
        await db2.queryOne(
            'SELECT display_name FROM persons WHERE id = ?', ['e2e-person-1']),
        isNotNull,
        reason: 'person persisted across close/reopen',
      );
      await db2.exec(
        'INSERT INTO persons (id, store_id, person_kind, display_name,'
        ' is_archived, created_at_utc_us, updated_at_utc_us)'
        ' VALUES (?, ?, \'normal\', ?, 0, 1, 1)',
        ['e2e-person-2', report.storeId, 'مشتری پس از بازگشایی'],
      );
      expect(
        await db2.scalar(
            "SELECT COUNT(*) FROM persons WHERE person_kind = 'normal'"),
        2,
      );

      // --- PRAGMA policy survives the reopen ---------------------------------
      expect(await db2.scalar('PRAGMA journal_mode'), 'wal');
      expect(await db2.scalar('PRAGMA foreign_keys'), 1);
      expect(await db2.scalar('PRAGMA busy_timeout'), 5000);
      expect(await db2.scalar('PRAGMA synchronous'), 2);

      // --- simulated error paths surface as typed failures -------------------
      await expectLater(
        db2.exec(
          'INSERT INTO persons (id, store_id, person_kind, display_name,'
          ' is_archived, created_at_utc_us, updated_at_utc_us)'
          ' VALUES (?, ?, \'normal\', ?, 0, 1, 1)',
          ['e2e-bad', 'missing-store', 'بدون فروشگاه'],
        ),
        throwsA(isA<OniShopDbException>()),
        reason: 'FK guard',
      );
      await db2.exec(
        'INSERT INTO business_events (id, store_id, document_id, event_type,'
        ' idempotency_key, payload_hash, effective_jy, effective_jm,'
        ' effective_jd, recorded_at_utc_us)'
        ' VALUES (?, ?, NULL, ?, ?, ?, ?, ?, ?, 1)',
        [
          'e2e-be-1',
          report.storeId,
          'system_adjustment',
          'ik-e2e-negative',
          'hash',
          testToday.year,
          testToday.month,
          testToday.day,
        ],
      );
      await expectLater(
        db2.exec(
          'INSERT INTO stock_movements (id, store_id, business_event_id,'
          ' product_id, warehouse_id, movement_type, quantity_delta,'
          ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
          ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)',
          [
            'e2e-m-1',
            report.storeId,
            'e2e-be-1',
            'e2e-prod',
            report.warehouseId,
            'sale_out',
            -5,
            testToday.year,
            testToday.month,
            testToday.day,
          ],
        ),
        throwsA(isA<OniShopDbException>()),
        reason: 'Stage 1 disables negative stock at the schema level',
      );

      // --- idempotency: re-running migrations/bootstrap changes nothing ------
      final raw = sqlite3.sqlite3.open(dbFile.path);
      final rerun = MigrationRunner(source: source).run(raw);
      expect(rerun.appliedMigrations, isEmpty);
      expect(rerun.appliedSeeds, isEmpty);
      raw.dispose();
      final bootstrapAgain = await InitialStoreBootstrap(db2).run(
        storeName: 'فروشگاه دیگر',
        defaultWarehouseName: 'انبار دیگر',
        today: testToday,
      );
      expect(bootstrapAgain.created, isFalse);
      expect(bootstrapAgain.storeId, report.storeId);
      expect(await db2.scalar('SELECT COUNT(*) FROM stores'), 1);

      // --- final integrity gates ----------------------------------------------
      expect(await db2.query('PRAGMA foreign_key_check'), isEmpty);
      expect(await db2.scalar('PRAGMA integrity_check'), 'ok');

      await db2.close();
      _log('all database scenarios passed');
    } finally {
      if (dbFile.existsSync()) dbFile.deleteSync();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
