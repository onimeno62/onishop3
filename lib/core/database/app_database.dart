// Drift-based application database facade.
//
// Design (approved technical architecture + database/README.md contract):
//  - Drift is an executor and typed-read layer only. It never creates or
//    migrates schema; the repo's SQL files are the single source of truth.
//  - All writes go through explicit SQL in repositories/use cases so the 177
//    guard triggers execute exactly as shipped.
//  - beforeOpen re-verifies foreign_keys, WAL and the schema version, and
//    refuses databases newer than this build knows (fail-closed).
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

import 'connection_pragmas.dart';
import 'db_access.dart';
import 'db_exception.dart';
import 'generated/migrations_bundle.dart' show kMigrations, kSeeds;
import 'migration_runner.dart';
import 'migrations_source.dart';

/// Open result: the drift database plus whether migrations changed anything.
class OpenedDatabase {
  const OpenedDatabase({required this.database, required this.migrations});

  final AppDatabase database;
  final MigrationRunResult migrations;
}

class AppDatabase extends GeneratedDatabase {
  AppDatabase._(super.executor, {required MigrationsSource source})
      : _source = source;

  final MigrationsSource _source;

  /// Opens (and if needed migrates) the database at [file].
  ///
  /// Phase 1 runs migrations on a dedicated raw connection (README protocol).
  /// Phase 2 opens the drift executor in a background isolate with the same
  /// pragma policy and re-verifies the contract in beforeOpen.
  ///
  /// [backgroundIsolate]: production always keeps the default (true). Widget
  /// tests run inside the tester's fake-async zone, where background-isolate
  /// replies are never delivered; passing false selects the SAME sqlite file
  /// with a synchronous in-zone executor so queries resolve immediately.
  /// This changes nothing about the pragma policy, schema or guarantees.
  ///
  /// Resource guarantee: if any phase fails, the resources created so far
  /// (the raw migration connection, the drift executor) are released and the
  /// ORIGINAL error propagates — a cleanup failure never masks it.
  static Future<OpenedDatabase> open(
    File file, {
    MigrationsSource source = const BundledMigrationsSource(),
    ConnectionPragmas pragmas = const ConnectionPragmas(),
    bool applySeeds = true,
    bool backgroundIsolate = true,
  }) async {
    final runner = MigrationRunner(
        source: source, pragmas: pragmas, applySeeds: applySeeds);

    final raw = sqlite3.sqlite3.open(file.path);
    final MigrationRunResult runResult;
    try {
      runResult = runner.run(raw, fileBacked: true);
    } catch (_) {
      try {
        raw.dispose();
      } catch (_) {
        // releasing already failed once; never mask the original error
      }
      rethrow;
    }
    raw.dispose();

    final db = AppDatabase._(
      backgroundIsolate
          ? NativeDatabase.createInBackground(
              file,
              setup: (rawDb) => pragmas.apply(rawDb, fileBacked: true),
            )
          : _synchronousFileExecutor(file, pragmas),
      source: source,
    );
    try {
      await db._beforeOpen();
    } catch (_) {
      // _beforeOpen releases the executor itself (best-effort); a double
      // release is prevented because this path never returns the database.
      rethrow;
    }
    return OpenedDatabase(database: db, migrations: runResult);
  }

  /// Synchronous executor over the same file (widget-test mode only).
  static QueryExecutor _synchronousFileExecutor(
    File file,
    ConnectionPragmas pragmas,
  ) {
    final connection = sqlite3.sqlite3.open(file.path);
    pragmas.apply(connection, fileBacked: true);
    return NativeDatabase.opened(
      connection,
      setup: (rawDb) => pragmas.apply(rawDb, fileBacked: true),
    );
  }

  /// In-memory variant for tests (no WAL).
  ///
  /// Same resource guarantee as [open]: on any failure the in-memory
  /// connection is disposed so its memory is freed immediately.
  static Future<OpenedDatabase> openInMemory({
    MigrationsSource source = const BundledMigrationsSource(),
    ConnectionPragmas pragmas = const ConnectionPragmas(),
    bool applySeeds = true,
  }) async {
    final runner = MigrationRunner(
        source: source, pragmas: pragmas, applySeeds: applySeeds);

    final raw = sqlite3.sqlite3.openInMemory();
    final MigrationRunResult runResult;
    try {
      runResult = runner.run(raw, fileBacked: false);
    } catch (_) {
      try {
        raw.dispose();
      } catch (_) {
        // never mask the original error
      }
      rethrow;
    }
    // Ownership of [raw] moves to the executor on success.

    final db = AppDatabase._(
      NativeDatabase.opened(raw, setup: (rawDb) {
        pragmas.apply(rawDb, fileBacked: false);
      }),
      source: source,
    );
    try {
      await db._beforeOpen();
    } catch (_) {
      rethrow;
    }
    return OpenedDatabase(database: db, migrations: runResult);
  }

  /// Test-only seam for the queries [_beforeOpen] runs: when set, every
  /// query's SQL passes through this function first, so tests can point a
  /// query at a deliberately failing statement executed by the real
  /// executor (not a mocked error). Production code must never set it;
  /// tests reset it in a `finally` block.
  static String Function(String sql)? beforeOpenSqlRewrite;

  Future<QueryRow> _beforeOpenQuery(String sql) =>
      customSelect(AppDatabase.beforeOpenSqlRewrite?.call(sql) ?? sql)
          .getSingle();

  Future<void> _beforeOpen() async {
    try {
      final fk = await _beforeOpenQuery('PRAGMA foreign_keys');
      if (fk.data.values.first != 1) {
        throw const ForeignKeyPragmaException();
      }
      final version = await _beforeOpenQuery(
          'SELECT COALESCE(MAX(version), 0) AS v FROM schema_migrations');
      final dbVersion = version.data.values.first as int;
      if (dbVersion > _source.latestSchemaVersion) {
        throw DatabaseTooNewException(dbVersion, _source.latestSchemaVersion);
      }
      if (dbVersion != _source.latestSchemaVersion) {
        throw MigrationFailedException(
          'database opened at schema version $dbVersion while this build '
          'bundles ${_source.latestSchemaVersion}; migrations must complete '
          'before the app opens the database',
          version: dbVersion,
        );
      }
    } catch (_) {
      // ANY failure here — a typed contract violation above or an
      // unexpected error from the executor/queries themselves — must
      // release the executor before propagating, and the release must
      // never mask the original error.
      try {
        await close();
      } catch (_) {
        // cleanup already failed; the original error is what propagates
      }
      rethrow;
    }
  }

  /// Runs [action] inside a transaction with the use-case contract:
  /// any error rolls back everything; the transaction commits as a unit.
  Future<T> runInTransaction<T>(Future<T> Function() action) =>
      transaction(() async {
        try {
          return await action();
        } on OniShopDbException {
          rethrow; // typed failures already signal rollback semantics
        } catch (error) {
          final mapped = unwrapAndMap(error);
          if (identical(mapped, error)) rethrow;
          throw mapped; // ConstraintViolationException from a schema guard
        }
      });

  @override
  int get schemaVersion => _source.latestSchemaVersion;

  /// Drift's own create/migration machinery is unused: the repository's SQL
  /// files are the only schema source, applied by [MigrationRunner] before
  /// this facade ever opens (see [open]/[openInMemory]). The no-op strategy
  /// prevents drift's default onUpgrade handler from rejecting an upgrade
  /// between supported schema baselines — the runner owns every version step,
  /// including v20 → v21.
  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {},
        onUpgrade: (m, from, to) async {},
        beforeOpen: (details) async {},
      );

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];
}

/// Default source: the generated bundle built from database/migrations + seeds.
class BundledMigrationsSource extends GeneratedMigrationsSource {
  const BundledMigrationsSource() : super(kMigrations, kSeeds);
}
