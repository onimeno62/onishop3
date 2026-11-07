// Backup and restore primitives (Stage 1: manual, unencrypted file backup;
// D-113 encryption is a separate owner-approved workstream and is NOT
// implemented here).
//
// Rules implemented from the approved docs (D-022..D-025, security.md):
//  - Backup is a consistent snapshot via `VACUUM INTO` (works while the
//    database is in use under WAL; the snapshot is a single committed state).
//  - Every backup is validated by opening it read-only and running
//    foreign_key_check, integrity_check and a schema-version comparison
//    before it can be trusted.
//  - Restore only ever writes to a NEW file; existing destinations are
//    refused. Replacing a live database is a user-confirmed flow with an
//    emergency backup of the current data and is NOT implemented yet.
import 'dart:io';

import 'package:sqlite3/sqlite3.dart' as sqlite3;

import 'connection_pragmas.dart';
import 'app_database.dart' show BundledMigrationsSource;
import 'db_exception.dart';
import 'migrations_source.dart';

class BackupService {
  BackupService({
    required this.sourceFile,
    MigrationsSource source = const BundledMigrationsSource(),
    ConnectionPragmas pragmas = const ConnectionPragmas(),
  })  : _source = source,
        _pragmas = pragmas;

  final File sourceFile;
  final MigrationsSource _source;
  final ConnectionPragmas _pragmas;

  /// Writes a consistent snapshot to [destination] (must not exist) and
  /// validates it before returning its path.
  File createBackup(File destination) {
    if (destination.existsSync()) {
      throw RestoreDestinationExistsException(destination.path);
    }
    destination.parent.createSync(recursive: true);

    final db = sqlite3.sqlite3.open(sourceFile.path);
    try {
      _pragmas.apply(db, fileBacked: true);
      // VACUUM INTO fails if the target exists, but check anyway for a
      // clearer error.
      db.execute("VACUUM INTO '${_escape(destination.path)}'");
    } finally {
      db.dispose();
    }

    BackupValidation.validate(
      file: destination,
      source: _source,
      pragmas: _pragmas,
    );
    return destination;
  }
}

class BackupValidation {
  const BackupValidation._();

  /// Opens [file] read-only and validates integrity, FK consistency and the
  /// schema version against [source]. Throws [BackupValidationException] or
  /// [IntegrityCheckFailure] on any problem.
  static void validate({
    required File file,
    required MigrationsSource source,
    required ConnectionPragmas pragmas,
  }) {
    if (!file.existsSync() || file.lengthSync() == 0) {
      throw const BackupValidationException('backup file is missing or empty');
    }
    sqlite3.Database db;
    try {
      db = sqlite3.sqlite3.open(file.path, mode: sqlite3.OpenMode.readOnly);
    } catch (error) {
      throw BackupValidationException('backup file is not a valid SQLite '
          'database: $error');
    }
    try {
      int backupVersion;
      var fk = const <dynamic>[];
      var integrity = 'ok';
      try {
        backupVersion = db
            .select(
                'SELECT COALESCE(MAX(version), 0) AS v FROM schema_migrations')
            .first
            .values
            .first as int;
        fk = db.select('PRAGMA foreign_key_check');
        integrity =
            db.select('PRAGMA integrity_check').first.values.first as String;
      } on sqlite3.SqliteException catch (error) {
        // A file that is not a database (or is encrypted with another key)
        // fails at query time, not at open time.
        throw BackupValidationException('backup file is not a readable '
            'onishop database: ${error.message}');
      }
      if (backupVersion > source.latestSchemaVersion) {
        throw DatabaseTooNewException(
            backupVersion, source.latestSchemaVersion);
      }
      if (backupVersion < source.latestSchemaVersion) {
        throw BackupValidationException(
            'backup is at schema version $backupVersion; expected '
            '${source.latestSchemaVersion}');
      }
      if (fk.isNotEmpty) {
        throw IntegrityCheckFailure([
          for (final row in fk)
            'foreign_key_check: '
                '${(row as dynamic).values.join(',')}',
        ]);
      }
      if (integrity != 'ok') {
        throw IntegrityCheckFailure(['integrity_check: $integrity']);
      }
    } finally {
      db.dispose();
    }
  }
}

class RestoreService {
  RestoreService({required this.source});

  final MigrationsSource source;

  /// Restores [backupFile] into [newDatabasePath] — a path that must not
  /// exist. The restored file is validated before this returns; the caller
  /// decides what to do with the current live file (user-confirmed swap is a
  /// later, UI-level flow).
  File restoreToNewFile(File backupFile, File newDatabasePath) {
    if (newDatabasePath.existsSync()) {
      throw RestoreDestinationExistsException(newDatabasePath.path);
    }
    BackupValidation.validate(
      file: backupFile,
      source: source,
      pragmas: const ConnectionPragmas(),
    );
    newDatabasePath.parent.createSync(recursive: true);
    final tmp = File('${newDatabasePath.path}.restoring');
    try {
      backupFile.copySync(tmp.path);
      // Validate the COPY (guards against truncated mid-copy files too).
      BackupValidation.validate(
        file: tmp,
        source: source,
        pragmas: const ConnectionPragmas(),
      );
      tmp.renameSync(newDatabasePath.path);
    } finally {
      if (tmp.existsSync()) tmp.deleteSync();
    }
    return newDatabasePath;
  }
}

String _escape(String path) => path.replaceAll("'", "''");
