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

  /// Validates the recorded migration history against the bundled chain,
  /// far beyond the MAX(version)/row-count probes:
  ///
  ///   1. every recorded version appears exactly once (no duplicates),
  ///   2. the versions form the exact bundled prefix 0001..k in order
  ///      (no gaps, no out-of-sequence or unknown versions),
  ///   3. each version carries the exact name of the bundled migration,
  ///   4. there are never more recorded rows than bundled migrations.
  ///
  /// A database newer than the bundle is rejected by the caller
  /// ([DatabaseTooNewException]) before this runs.
  ///
  /// Any inconsistency throws [HistoryInconsistencyException] — the history
  /// is fail-closed: the database is treated as tampered or foreign and is
  /// never "repaired" by re-running migrations over it.
  static void validateHistory(Database db, MigrationsSource source) {
    final exists = db.select(
      "SELECT 1 FROM sqlite_master WHERE type='table' AND "
      "name='schema_migrations'",
    );
    if (exists.isEmpty) return; // fresh file: nothing recorded yet

    final rows = db.select(
      'SELECT version, name FROM schema_migrations ORDER BY version',
    );
    if (rows.isEmpty) {
      // Migration 0001 creates this table and inserts its history row inside
      // the same BEGIN IMMEDIATE transaction. A crash cannot leave an empty
      // table behind; treat one as foreign/tampered rather than re-running 0001.
      throw const HistoryInconsistencyException([
        'schema_migrations exists but contains no migration rows',
      ]);
    }

    final bundled = source.migrations;
    final issues = <String>[];

    if (rows.length > bundled.length) {
      issues.add(
        'history has ${rows.length} rows but the bundle only contains '
        '${bundled.length} migrations',
      );
    }

    // Duplicate versions (count-based so ordering cannot hide them).
    final counts = <int, int>{};
    for (final row in rows) {
      final version = row.values.first as int;
      counts[version] = (counts[version] ?? 0) + 1;
    }
    for (final entry in counts.entries.where((e) => e.value > 1)) {
      issues.add(
        'version ${entry.key} is recorded ${entry.value} times '
        '(duplicated history row)',
      );
    }

    // Exact prefix match: version sequence and names.
    final bundledVersions = [for (final m in bundled) m.version];
    final bundledByName = {for (final m in bundled) m.version: m.name};
    for (var i = 0; i < rows.length && i < bundled.length; i++) {
      final version = rows[i].values.first as int;
      final name = rows[i].values.last as String;
      if (version != bundledVersions[i]) {
        issues.add(
          'history position ${i + 1} is version $version but the bundle '
          'expects version ${bundledVersions[i]} (gap, unknown or '
          'out-of-sequence version)',
        );
        continue;
      }
      final expectedName = bundledByName[version];
      if (name != expectedName) {
        issues.add(
          'version $version is recorded with name "$name" but the bundled '
          'migration is named "$expectedName"',
        );
      }
    }

    if (issues.isNotEmpty) {
      throw HistoryInconsistencyException(issues);
    }
  }

  /// Applies pending migrations (and optionally seeds) on [db].
  ///
  /// Pass `fileBacked: false` for in-memory test databases (WAL does not
  /// apply there).
  MigrationRunResult run(Database db,
      {int? upToVersion, bool fileBacked = true}) {
    _pragmas.apply(db, fileBacked: fileBacked);

    // Single source read for the whole target computation: the lifecycle
    // tests inject misbehavior by getter-read index, so the raw-phase read
    // count is a pinned contract — the range check must not add another.
    final latest = _source.latestSchemaVersion;
    final target = upToVersion ?? latest;
    if (target < 0 || target > latest) {
      throw RangeError.range(target, 0, latest, 'upToVersion');
    }

    final from = currentVersion(db);
    if (from > _source.latestSchemaVersion) {
      throw DatabaseTooNewException(from, _source.latestSchemaVersion);
    }
    // Full history validation before anything is applied or skipped: a
    // MAX(version)/row-count probe alone cannot see duplicates, renames or
    // gaps that leave both numbers plausible.
    validateHistory(db, _source);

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
