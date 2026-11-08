// Shared test support: opens a throwaway file-backed app database in a
// per-test temporary directory.
import 'dart:io';

import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/generated/migrations_bundle.dart'
    show kMigrations, kSeeds;
import 'package:onishop/core/database/migrations_source.dart';
import 'package:onishop/core/date_time/persian_date.dart';

/// The generated bundle built from database/migrations + database/seeds.
final GeneratedMigrationsSource testMigrationsSource =
    GeneratedMigrationsSource(kMigrations, kSeeds);

/// Deterministic "today" for tests (1405/01/15 Jalali).
final PersianDate testToday = PersianDate(1405, 1, 15);

class TestDb {
  TestDb._(this.directory, this.file);

  final Directory directory;
  final File file;

  String get path => file.path;
}

TestDb createTempDb({String label = 'db'}) {
  final dir = Directory.systemTemp.createTempSync('onishop_test_$label');
  return TestDb._(dir, File('${dir.path}/store.db'));
}

void cleanupTempDb(TestDb db) {
  if (db.directory.existsSync()) {
    db.directory.deleteSync(recursive: true);
  }
}

/// Opens a migrated (and bootstrapped) app database for integration tests.
Future<OpenedDatabase> openBootstrappedApp(
  TestDb tmp, {
  String storeName = 'فروشگاه آزمون',
}) async {
  final opened = await AppDatabase.open(
    tmp.file,
    source: testMigrationsSource,
  );
  final bootstrap = InitialStoreBootstrap(opened.database);
  await bootstrap.run(
    storeName: storeName,
    defaultWarehouseName: 'انبار مرکزی',
    today: testToday,
  );
  return opened;
}
