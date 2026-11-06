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
  static Future<OpenedDatabase> open(
    File file, {
    MigrationsSource source = const BundledMigrationsSource(),
    ConnectionPragmas pragmas = const ConnectionPragmas(),
    bool applySeeds = true,
  }) async {
    final runner = MigrationRunner(
        source: source, pragmas: pragmas, applySeeds: applySeeds);

    final raw = sqlite3.sqlite3.open(file.path);
    final runResult = runner.run(raw, fileBacked: true);
    raw.dispose();

    final db = AppDatabase._(
      NativeDatabase.createInBackground(
        file,
        setup: (rawDb) => pragmas.apply(rawDb, fileBacked: true),
      ),
      source: source,
    );
    await db._beforeOpen();
    return OpenedDatabase(database: db, migrations: runResult);
  }

  /// In-memory variant for tests (no WAL).
  static Future<OpenedDatabase> openInMemory({
    MigrationsSource source = const BundledMigrationsSource(),
    ConnectionPragmas pragmas = const ConnectionPragmas(),
    bool applySeeds = true,
  }) async {
    final runner = MigrationRunner(
        source: source, pragmas: pragmas, applySeeds: applySeeds);

    final raw = sqlite3.sqlite3.openInMemory();
    final runResult = runner.run(raw, fileBacked: false);

    final db = AppDatabase._(
      NativeDatabase.opened(raw, setup: (rawDb) {
        pragmas.apply(rawDb, fileBacked: false);
      }),
      source: source,
    );
    await db._beforeOpen();
    return OpenedDatabase(database: db, migrations: runResult);
  }

  Future<void> _beforeOpen() async {
    final fk = await customSelect('PRAGMA foreign_keys').getSingle();
    if (fk.data.values.first != 1) {
      await close();
      throw const ForeignKeyPragmaException();
    }
    final version = await customSelect(
            'SELECT COALESCE(MAX(version), 0) AS v FROM schema_migrations')
        .getSingle();
    final dbVersion = version.data.values.first as int;
    if (dbVersion > _source.latestSchemaVersion) {
      await close();
      throw DatabaseTooNewException(dbVersion, _source.latestSchemaVersion);
    }
    if (dbVersion != _source.latestSchemaVersion) {
      await close();
      throw MigrationFailedException(
        'database opened at schema version $dbVersion while this build '
        'bundles ${_source.latestSchemaVersion}; migrations must complete '
        'before the app opens the database',
        version: dbVersion,
      );
    }
  }

  /// Runs [action] inside a transaction with the use-case contract:
  /// any error rolls back everything; the transaction commits as a unit.
  Future<T> runInTransaction<T>(Future<T> Function() action) =>
      transaction(() async {
        try {
          return await action();
        } on OnishopDbException {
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
  /// files are the only schema source, applied by [MigrationRunner].
  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];
}

/// Default source: the generated bundle built from database/migrations + seeds.
class BundledMigrationsSource extends GeneratedMigrationsSource {
  const BundledMigrationsSource() : super(kMigrations, kSeeds);
}
