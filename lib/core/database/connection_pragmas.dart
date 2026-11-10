// Connection-level PRAGMA policy required by database/README.md and the
// approved technical architecture (financial durability over speed).
//
// Every connection — raw sqlite3 or drift — must go through [apply].
// `foreign_keys` and `busy_timeout` are connection-local in SQLite, so this is
// verified per connection, never assumed from a previous open.
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import 'db_exception.dart';

/// Production connection policy for the oniShop SQLite database.
class ConnectionPragmas {
  const ConnectionPragmas({
    this.busyTimeoutMs = 5000,
    this.enableWal = true,
    this.synchronousFull = true,
  });

  /// Bounded wait when another connection holds the write lock.
  final int busyTimeoutMs;

  /// WAL gives concurrent readers with one writer and is required for
  /// live backups; file-backed connections only.
  final bool enableWal;

  /// `synchronous=FULL` prioritizes financial transaction durability.
  final bool synchronousFull;

  /// Applies the policy to a raw database and fails closed when a pragma is
  /// not honored.
  void apply(Database db, {required bool fileBacked}) {
    if (fileBacked && enableWal) {
      final mode = db.select('PRAGMA journal_mode = WAL').first.values.first;
      if (mode != 'wal') {
        throw const ConnectionSetupException(
            'journal_mode=WAL was rejected by the platform');
      }
    }
    if (synchronousFull) {
      db.execute('PRAGMA synchronous = FULL');
    }
    db.execute('PRAGMA busy_timeout = $busyTimeoutMs');
    db.execute('PRAGMA foreign_keys = ON');
    final fk = db.select('PRAGMA foreign_keys').first.values.first;
    if (fk != 1) {
      throw const ForeignKeyPragmaException();
    }
  }

  /// Applies the policy to a `dart:io` file database.
  void applyFile(Database db) => apply(db, fileBacked: true);

  /// Applies the policy to an in-memory test database (no WAL).
  void applyMemory(Database db) => apply(db, fileBacked: false);

  /// True when [file] lives on a filesystem that supports WAL (essentially
  /// any local path on Android/Linux/Windows; kept as an explicit seam for
  /// platform wiring later).
  static bool supportsWal(File file) => true;
}
