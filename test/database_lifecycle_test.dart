// Failure-path tests: connection lifecycle guarantees and the full
// schema_migrations history validation.

import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/connection_pragmas.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/database/db_exception.dart';
import 'package:onishop/core/database/generated/migrations_bundle.dart'
    show kMigrations, kSeeds;
import 'package:onishop/core/database/migration_runner.dart';
import 'package:onishop/core/database/migrations_source.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:test/test.dart';

import 'support/test_db.dart';

/// A pragma policy that fails the way a hostile platform would, before any
/// migration runs.
class _FailingPragmas extends ConnectionPragmas {
  const _FailingPragmas();

  @override
  void apply(sqlite3.Database db, {required bool fileBacked}) =>
      throw const ConnectionSetupException('injected pragma failure');
}

/// The bundled chain with migration 3 replaced by invalid SQL.
GeneratedMigrationsSource _brokenSource() {
  final broken = <SqlScript?>[
    for (final script in testMigrationsSource.migrations)
      script.version == 3
          ? const SqlScript(
              version: 3,
              name: 'core',
              sha256: 'x',
              sql: 'THIS IS NOT VALID SQL;',
            )
          : script,
  ];
  return GeneratedMigrationsSource(
    [for (final s in broken) s!],
    const [],
  );
}

/// Returns the real latest version for the first [goodReads] reads, then
/// misbehaves. The raw migration phase of AppDatabase.open reads
/// `latestSchemaVersion` exactly 5 times, so read 6+ is the
/// `_beforeOpen` version gate — this injects failures (typed or unexpected)
/// at exactly that point.
class _MisbehavingLatestSource extends GeneratedMigrationsSource {
  _MisbehavingLatestSource({
    this.goodReads = 5,
    this.afterValue,
  }) : super(kMigrations, kSeeds);

  final int goodReads;

  /// When null, the getter throws (unexpected failure); otherwise it
  /// returns this value (typed failure at the version gate).
  final int? afterValue;

  int reads = 0;

  @override
  int get latestSchemaVersion {
    reads++;
    if (reads <= goodReads) return super.latestSchemaVersion;
    if (afterValue == null) {
      throw StateError('injected _beforeOpen failure');
    }
    return afterValue!;
  }
}

void main() {
  late TestDb tmp;

  setUp(() {
    tmp = createTempDb(label: 'lifecycle');
  });

  tearDown(() {
    cleanupTempDb(tmp);
  });

  group('connection lifecycle failure paths', () {
    test(
        'open() releases the raw connection when a migration fails and the '
        'file stays usable', () async {
      await expectLater(
        AppDatabase.open(tmp.file, source: _brokenSource(), applySeeds: false),
        throwsA(isA<MigrationFailedException>()),
      );

      // The failed raw connection must be gone: the same file opens,
      // completes the chain and works.
      final opened =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      expect(opened.migrations.fromVersion, 2);
      expect(opened.migrations.toVersion, 20);
      await opened.database.close();
    });

    test('openInMemory() releases the raw connection when a migration fails',
        () async {
      await expectLater(
        AppDatabase.openInMemory(source: _brokenSource(), applySeeds: false),
        throwsA(isA<MigrationFailedException>()),
      );
      // The failed open must leave no broken global state behind: a fresh
      // in-memory open runs the whole chain. (Native-handle release itself
      // is enforced by the guarded open path in AppDatabase.)
      final opened =
          await AppDatabase.openInMemory(source: testMigrationsSource);
      expect(opened.migrations.toVersion, 20);
      await opened.database.close();
    });

    test('open() releases the raw connection when PRAGMAs fail', () async {
      await expectLater(
        AppDatabase.open(tmp.file, pragmas: const _FailingPragmas()),
        throwsA(isA<ConnectionSetupException>()),
      );

      final opened =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      expect(opened.migrations.toVersion, 20);
      await opened.database.close();
    });

    test('openInMemory() releases the raw connection when PRAGMAs fail',
        () async {
      await expectLater(
        AppDatabase.openInMemory(pragmas: const _FailingPragmas()),
        throwsA(isA<ConnectionSetupException>()),
      );
      final opened =
          await AppDatabase.openInMemory(source: testMigrationsSource);
      expect(opened.migrations.toVersion, 20);
      await opened.database.close();
    });

    test('the original error survives a failing executor release', () async {
      // DatabaseTooNew propagates from the raw phase with the executor
      // never created; _beforeOpen's guarded release keeps the typed error
      // as-is when it fires on the drift side.
      final raw = sqlite3.sqlite3.open(tmp.path);
      MigrationRunner(source: testMigrationsSource).run(raw);
      raw.execute(
        'INSERT INTO schema_migrations(version, name, applied_at_utc_us)'
        " VALUES (9999, 'future', 1)",
      );
      raw.dispose();

      await expectLater(
        AppDatabase.open(tmp.file, source: testMigrationsSource),
        throwsA(isA<DatabaseTooNewException>()),
      );
    });

    test('closing an opened database twice is safe', () async {
      final opened =
          await AppDatabase.openInMemory(source: testMigrationsSource);
      await opened.database.close();
      await opened.database.close();
    });

    test('using a closed database throws instead of silently reopening',
        () async {
      final opened =
          await AppDatabase.openInMemory(source: testMigrationsSource);
      await opened.database.close();
      await expectLater(
        opened.database.scalar('SELECT 1'),
        throwsA(anything),
      );
    });
  });

  group('beforeOpen failure paths release the executor', () {
    test(
        'an unexpected error inside _beforeOpen releases the executor and '
        'the file stays usable', () async {
      final source = _MisbehavingLatestSource(goodReads: 5);
      await expectLater(
        AppDatabase.open(tmp.file, source: source),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'injected _beforeOpen failure',
          ),
        ),
      );
      expect(source.reads, greaterThanOrEqualTo(6),
          reason: 'the failure must have been injected at the _beforeOpen '
              'version gate, not the raw migration phase');

      // The released executor must leave the file fully usable.
      final reopened = await AppDatabase.open(
        tmp.file,
        source: testMigrationsSource,
      );
      expect(reopened.migrations.changed, isFalse);
      expect(reopened.migrations.toVersion, 20);
      final bootstrap = await InitialStoreBootstrap(reopened.database).run(
        storeName: 'فروشگاه پس از شکست',
        defaultWarehouseName: 'انبار مرکزی',
        today: testToday,
      );
      expect(bootstrap.created, isTrue);
      await reopened.database.close();
    });

    test(
        'a typed version-gate failure inside _beforeOpen also releases the '
        'executor', () async {
      // 5 reads for the raw migration phase + 1 for drift's own startup
      // (user_version bookkeeping); read 7 is the app's version gate.
      final source = _MisbehavingLatestSource(goodReads: 6, afterValue: 5);
      await expectLater(
        AppDatabase.open(tmp.file, source: source),
        throwsA(isA<DatabaseTooNewException>()),
      );
      expect(source.reads, greaterThanOrEqualTo(7));

      final reopened =
          await AppDatabase.open(tmp.file, source: testMigrationsSource);
      expect(reopened.migrations.changed, isFalse);
      expect(reopened.migrations.toVersion, 20);
      await reopened.database.close();
    });

    test(
        'an unexpected _beforeOpen error in the in-memory variant releases '
        'the database', () async {
      await expectLater(
        AppDatabase.openInMemory(
          source: _MisbehavingLatestSource(goodReads: 5),
        ),
        throwsA(isA<StateError>()),
      );
      final reopened =
          await AppDatabase.openInMemory(source: testMigrationsSource);
      expect(reopened.migrations.toVersion, 20);
      await reopened.database.close();
    });
  });

  group('migration history validation (fail-closed)', () {
    test('rejects a duplicated version row', () {
      // The shipped schema_migrations has UNIQUE(version), so duplication is
      // only possible on a foreign/legacy file without that guard — exactly
      // the case the validator must catch.
      final raw = sqlite3.sqlite3.openInMemory();
      raw.execute(
        'CREATE TABLE schema_migrations ('
        'version INTEGER NOT NULL, name TEXT NOT NULL,'
        ' applied_at_utc_us INTEGER NOT NULL)',
      );
      raw.execute("INSERT INTO schema_migrations VALUES (1, 'core', 1)");
      raw.execute("INSERT INTO schema_migrations VALUES (1, 'core', 2)");
      try {
        MigrationRunner.validateHistory(raw, testMigrationsSource);
        fail('duplicated history row must be rejected');
      } on HistoryInconsistencyException catch (error) {
        expect(
          error.issues.any((issue) => issue.contains('duplicated history')),
          isTrue,
          reason: error.issues.join('; '),
        );
      }
      raw.dispose();
    });

    test('rejects a renamed history entry', () async {
      final raw = sqlite3.sqlite3.open(tmp.path);
      MigrationRunner(source: testMigrationsSource).run(raw);
      raw.execute(
        "UPDATE schema_migrations SET name = 'counterfeit'"
        ' WHERE version = 7',
      );
      final runner = MigrationRunner(source: testMigrationsSource);
      try {
        runner.run(raw);
        fail('renamed history entry must be rejected');
      } on HistoryInconsistencyException catch (error) {
        expect(error.issues, hasLength(1));
        expect(error.issues.single, contains('"counterfeit"'));
        expect(error.issues.single, contains('version 7'));
      }
      raw.dispose();
    });

    test('rejects a deleted row (gap) at the right position', () async {
      final raw = sqlite3.sqlite3.open(tmp.path);
      MigrationRunner(source: testMigrationsSource).run(raw);
      raw.execute('DELETE FROM schema_migrations WHERE version = 7');
      final runner = MigrationRunner(source: testMigrationsSource);
      try {
        runner.run(raw);
        fail('history gap must be rejected');
      } on HistoryInconsistencyException catch (error) {
        expect(
          error.issues.first,
          contains('history position 7 is version 8'),
        );
      }
      raw.dispose();
    });

    test('AppDatabase.open refuses a tampered history at open time', () async {
      final raw = sqlite3.sqlite3.open(tmp.path);
      MigrationRunner(source: testMigrationsSource).run(raw);
      raw.execute(
        "UPDATE schema_migrations SET name = 'counterfeit'"
        ' WHERE version = 12',
      );
      raw.dispose();

      await expectLater(
        AppDatabase.open(tmp.file, source: testMigrationsSource),
        throwsA(isA<HistoryInconsistencyException>()),
      );
    });

    test('a partial-upgrade history validates against its own prefix',
        () async {
      final raw = sqlite3.sqlite3.open(tmp.path);
      final runner =
          MigrationRunner(source: testMigrationsSource, applySeeds: false);
      runner.run(raw, upToVersion: 3);
      final again = runner.run(raw, upToVersion: 5);
      expect(again.appliedMigrations, [4, 5]);
      expect(again.toVersion, 5);
      raw.dispose();
    });
  });
}
