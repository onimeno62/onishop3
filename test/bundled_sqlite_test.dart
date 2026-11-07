// Practical proof that the full stack — Drift + the dart:sqlite3 driver +
// a BUNDLED recent SQLite engine (the sqlite3_flutter_libs approach) — runs
// this repository's schema, including STRICT tables (which need SQLite
// >= 3.37; Android's system SQLite cannot be relied on).
//
// The engine is built by `tool/build_bundled_sqlite.sh` from the official
// amalgamation. Point ONISHOP_BUNDLED_SQLITE at the produced .so; without
// the artifact the test fails with build instructions (CI builds it first).
import 'dart:ffi';
import 'dart:io';

import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/database/db_exception.dart';
import 'package:onishop/features/people/data/person_repository.dart';
import 'package:sqlite3/open.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:test/test.dart';

import 'support/test_db.dart';

DynamicLibrary _openBundled() {
  final path = Platform.environment['ONISHOP_BUNDLED_SQLITE'];
  if (path == null || path.isEmpty || !File(path).existsSync()) {
    throw StateError('ONISHOP_BUNDLED_SQLITE is not set to a built library');
  }
  return DynamicLibrary.open(path);
}

void main() {
  test('bundled SQLite engine runs the full schema and STRICT tables',
      () async {
    final bundledPath = Platform.environment['ONISHOP_BUNDLED_SQLITE'];
    final bundledAvailable = bundledPath != null &&
        bundledPath.isNotEmpty &&
        File(bundledPath).existsSync();
    expect(bundledAvailable, isTrue,
        reason: 'build the bundled engine first: '
            'tool/build_bundled_sqlite.sh, then set ONISHOP_BUNDLED_SQLITE');

    // Every sqlite3 call in this test isolate now uses the bundled engine.
    open.overrideFor(OperatingSystem.linux, _openBundled);
    final versionText = sqlite3.sqlite3.version.libVersion;
    final parts = versionText.split('.').map(int.parse).toList();
    final versionNumber = parts[0] * 1000000 + parts[1] * 1000 + parts[2];
    expect(versionNumber, greaterThanOrEqualTo(3042000),
        reason: 'STRICT tables need SQLite >= 3.37; bundled engine must be '
            'recent');

    final tmp = createTempDb(label: 'bundled');
    try {
      // STRICT is honored by the engine: a TEXT value into an INTEGER
      // column of a STRICT table must fail.
      final probe = sqlite3.sqlite3.openInMemory();
      probe.execute('CREATE TABLE strict_probe(a INTEGER) STRICT');
      expect(
        () => probe.execute("INSERT INTO strict_probe VALUES ('oops')"),
        throwsA(anything),
        reason: 'the bundled engine enforces STRICT typing',
      );
      probe.dispose();

      // Full stack: drift facade + bundled engine + repo schema + bootstrap.
      final opened = await AppDatabase.open(tmp.file,
          source: testMigrationsSource);
      final db = opened.database;
      final report = await InitialStoreBootstrap(db).run(
        storeName: 'اثبات موتور باندل‌شده',
        defaultWarehouseName: 'انبار',
        today: testToday,
      );
      expect(report.created, isTrue);
      expect(
        await db.scalar(
            'SELECT COALESCE(MAX(version), 0) FROM schema_migrations'),
        20,
      );
      expect(
        await db.scalar(
            "SELECT COUNT(*) FROM sqlite_master WHERE type = 'trigger'"),
        177,
      );

      // Typed repository read through the same engine.
      final cash = await PersonRepository(db).cashCustomer(report.storeId);
      expect(cash, isNotNull);
      expect(cash!.personKind, 'cash_customer');

      // A schema guard must still reject through this engine.
      await expectLater(
        db.exec(
          'INSERT INTO persons (id, store_id, person_kind, display_name,'
          ' is_archived, created_at_utc_us, updated_at_utc_us)'
          ' VALUES (?, ?, \'normal\', ?, 0, 1, 1)',
          ['x', 'missing-store', 'رد باید بشه'],
        ),
        throwsA(isA<OnishopDbException>()),
      );
      await db.close();
    } finally {
      cleanupTempDb(tmp);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
