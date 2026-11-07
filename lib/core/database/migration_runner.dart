// Migration runner implementing the database/README.md application protocol
// exactly:
//   1. PRAGMA foreign_keys = ON, verified.
//   2. schema_migrations is created only by migration 0001.
//   3. Each unapplied migration runs in its own BEGIN IMMEDIATE / COMMIT.
//   4. The version/name row is inserted in the SAME transaction.
//   5. Any error rolls back that migration; shipped migrations are never edited.
//   6. Seeds apply in file order, each in its own transaction.
//   7. foreign_key_check + integrity_check run afterwards.
// A database newer than the bundled migrations is refused (fail-closed).
import 'package:sqlite3/sqlite3.dart';

import 'connection_pragmas.dart';
import 'db_exception.dart';
import 'migrations_source.dart';

/// Result of a [MigrationRunner.run] call.
class MigrationRunResult {
  const MigrationRunResult({
    required this.fromVersion,
    required this.toVersion,
    required this.appliedMigrations,
    required this.appliedSeeds,
  });

  final int fromVersion;
  final int toVersion;
  final List<int> appliedMigrations;
  final List<int> appliedSeeds;

  bool get changed => appliedMigrations.isNotEmpty || appliedSeeds.isNotEmpty;
}

class MigrationRunner {
  MigrationRunner({
    required MigrationsSource source,
    ConnectionPragmas pragmas = const ConnectionPragmas(),
    this.applySeeds = true,
  })  : _source = source,
        _pragmas = pragmas;

  final MigrationsSource _source;
  final ConnectionPragmas _pragmas;

  /// Seeds contain stable global reference data; the production flow applies
  /// them right after migrations on a fresh file. Tests may disable them.
  final bool applySeeds;

  /// Current schema version of [db], or 0 when it has none yet.
  int currentVersion(Database db) {
    final exists = db.select(
      "SELECT 1 FROM sqlite_master WHERE type='table' AND "
      "name='schema_migrations'",
    );
    if (exists.isEmpty) return 0;
    final row = db.select(
      'SELECT COALESCE(MAX(version), 0) AS v FROM schema_migrations',
    );
    return row.first.values.first as int;
  }

  /// Number of recorded rows (gaps indicate a tampered/incomplete file).
  int recordedRowCount(Database db) {
    final exists = db.select(
      "SELECT 1 FROM sqlite_master WHERE type='table' AND "
      "name='schema_migrations'",
    );
    if (exists.isEmpty) return 0;
    return db
        .select('SELECT COUNT(*) FROM schema_migrations')
        .first
        .values
        .first as int;
  }

  /// Applies pending migrations (and optionally seeds) on [db].
  ///
  /// Pass `fileBacked: false` for in-memory test databases (WAL does not
  /// apply there).
  MigrationRunResult run(Database db,
      {int? upToVersion, bool fileBacked = true}) {
    _pragmas.apply(db, fileBacked: fileBacked);

    final target = upToVersion ?? _source.latestSchemaVersion;
    final from = currentVersion(db);
    if (from > _source.latestSchemaVersion) {
      throw DatabaseTooNewException(from, _source.latestSchemaVersion);
    }
    final expectedRows =
        _source.migrations.where((m) => m.version <= from).length;
    final actualRows = recordedRowCount(db);
    if (actualRows != expectedRows) {
      throw MigrationFailedException(
        'schema_migrations has $actualRows rows for version $from; expected '
        '$expectedRows (file is incomplete or tampered)',
        version: from,
      );
    }

    final appliedMigrations = <int>[];
    for (final migration in _source.migrations) {
      if (migration.version <= from || migration.version > target) continue;
      _runScript(db, migration, recordVersion: true);
      appliedMigrations.add(migration.version);
    }

    final appliedSeeds = <int>[];
    final fullyMigrated = target == _source.latestSchemaVersion &&
        currentVersion(db) == _source.latestSchemaVersion;
    if (applySeeds && fullyMigrated) {
      // Seeds are written against the FINAL schema; partial upgrades apply
      // them on the run that completes the migration chain.
      for (final seed in _source.seeds) {
        // Seeds are INSERT-only reference data. Application is tracked with
        // markers in app_metadata (created by migration 0001), so reopening
        // the database never re-runs a seed and never violates its PKs.
        final marker = 'seed:${seed.version}:${seed.name}';
        final already = db.select(
          'SELECT 1 FROM app_metadata WHERE key = ?',
          [marker],
        );
        if (already.isNotEmpty) continue;
        _runScript(db, seed, recordVersion: false, seedMarker: marker);
        appliedSeeds.add(seed.version);
      }
    }

    _verifyIntegrity(db);
    final to = currentVersion(db);
    if (upToVersion == null && to != _source.latestSchemaVersion) {
      throw MigrationFailedException(
        'after applying everything the database is at version $to, expected '
        '${_source.latestSchemaVersion}',
        version: to,
      );
    }
    return MigrationRunResult(
      fromVersion: from,
      toVersion: to,
      appliedMigrations: appliedMigrations,
      appliedSeeds: appliedSeeds,
    );
  }

  void _runScript(
    Database db,
    SqlScript script, {
    required bool recordVersion,
    String? seedMarker,
  }) {
    db.execute('BEGIN IMMEDIATE');
    try {
      db.execute(script.sql);
      if (recordVersion) {
        db.execute(
          'INSERT INTO schema_migrations(version, name, applied_at_utc_us) '
          'VALUES (?, ?, ?)',
          [script.version, script.name, _nowEpochMicros()],
        );
      }
      if (seedMarker != null) {
        db.execute(
          'INSERT INTO app_metadata (key, value, updated_at_utc_us)'
          ' VALUES (?, ?, ?)',
          [seedMarker, '1', _nowEpochMicros()],
        );
      }
      db.execute('COMMIT');
    } catch (error) {
      try {
        db.execute('ROLLBACK');
      } catch (_) {
        // already rolled back by SQLite
      }
      if (recordVersion) {
        throw MigrationFailedException(
          'migration ${script.version}_${script.name} failed; transaction '
          'rolled back',
          version: script.version,
          cause: error,
        );
      }
      throw MigrationFailedException(
        'seed ${script.name} failed',
        version: script.version,
        cause: error,
      );
    }
  }

  void _verifyIntegrity(Database db) {
    final fkIssues = db
        .select('PRAGMA foreign_key_check')
        .map((row) => row.values.join(','))
        .toList();
    final integrity =
        db.select('PRAGMA integrity_check').first.values.first as String;
    final issues = [
      for (final issue in fkIssues) 'foreign_key_check: $issue',
      if (integrity != 'ok') 'integrity_check: $integrity',
    ];
    if (issues.isNotEmpty) {
      throw IntegrityCheckFailure(issues);
    }
  }
}

int _nowEpochMicros() => DateTime.now().toUtc().microsecondsSinceEpoch;
