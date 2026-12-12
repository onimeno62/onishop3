// SQLCipher compatibility spike (Package 3 — D-112/D-113 investigation).
//
// Proves, against the REAL SQLCipher engine built from source
// (sqlcipher/sqlcipher v4.20.0, SQLite core 3.54.1):
//   1. PRAGMA key activates encryption on a fresh onishop file,
//   2. the full 0001..0020 migration chain + seeds run on the encrypted file,
//   3. STRICT tables are honored by SQLCipher,
//   4. reopening with the correct key reads the data; a wrong key is
//      rejected (fail-closed, no silent empty database),
//   5. guard triggers still reject through SQLCipher,
//   6. D-10 key behaviors: creation (fresh file), rotation (PRAGMA rekey
//      re-encrypts, new key reads, old key fails closed), and unavailable
//      key (no key / empty key fails closed),
//   7. encryption stays opt-in: a keyless fresh file remains plaintext.
//
// NOT production code: the Dart/Flutter key-management path (Android
// Keystore via flutter_secure_storage) and cipher configuration remain the
// owner-approved D-112 workstream. Encryption ships OFF by default.
//
// Requires ONISHOP_SQLCIPHER_LIB pointing at the built libsqlcipher.so
// (tool/build_sqlcipher_spike.sh); the test fails with build instructions
// otherwise so the main suite stays meaningful.
import 'dart:ffi';
import 'dart:io';

import 'package:sqlite3/open.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:test/test.dart';

import 'support/test_db.dart';

DynamicLibrary _openSqlCipher() {
  final path = Platform.environment['ONISHOP_SQLCIPHER_LIB'];
  if (path == null || path.isEmpty || !File(path).existsSync()) {
    throw StateError('ONISHOP_SQLCIPHER_LIB is not set');
  }
  return DynamicLibrary.open(path);
}

/// Fails the test with build instructions when the SQLCipher engine is
/// missing, then pins the isolate to the SQLCipher engine (idempotent).
void _requireSqlCipher() {
  final libPath = Platform.environment['ONISHOP_SQLCIPHER_LIB'];
  final available =
      libPath != null && libPath.isNotEmpty && File(libPath).existsSync();
  expect(available, isTrue,
      reason: 'build SQLCipher first: tool/build_sqlcipher_spike.sh, then '
          'set ONISHOP_SQLCIPHER_LIB');
  open.overrideFor(OperatingSystem.linux, _openSqlCipher);
}

void main() {
  test('SQLCipher spike: full schema, STRICT and key handling', () {
    final libPath = Platform.environment['ONISHOP_SQLCIPHER_LIB'];
    final available =
        libPath != null && libPath.isNotEmpty && File(libPath).existsSync();
    expect(available, isTrue,
        reason: 'build SQLCipher first: tool/build_sqlcipher_spike.sh, then '
            'set ONISHOP_SQLCIPHER_LIB');

    // Every sqlite3 call in this isolate now uses the SQLCipher engine.
    open.overrideFor(OperatingSystem.linux, _openSqlCipher);
    final cipherVersion =
        _pragmaScalar(':memory:', "PRAGMA key = 'k'", 'cipher_version')
            as String?;
    expect(cipherVersion, isNotNull,
        reason: 'engine must report a cipher_version (SQLCipher)');

    final tmp = createTempDb(label: 'sqlcipher');
    const key = 'spike-key-do-not-use-in-production';
    try {
      // 1+2: fresh encrypted file, full migration chain + seeds.
      final db = sqlite3.sqlite3.open(tmp.path);
      db.execute("PRAGMA key = '$key'");
      // foreign_keys is connection-local and must be re-enabled (the
      // production policy does this in ConnectionPragmas).
      db.execute('PRAGMA foreign_keys = ON');
      final runner = _SpikeRunner(db);
      final appliedVersion = runner.runAll();
      expect(appliedVersion, 20);
      expect(
        db.select('SELECT COUNT(*) FROM schema_migrations').first.values.first,
        20,
      );

      // 3: STRICT honored through SQLCipher.
      db.execute('CREATE TABLE strict_probe(a INTEGER) STRICT');
      expect(
        () => db.execute("INSERT INTO strict_probe VALUES ('oops')"),
        throwsA(anything),
      );

      // Seeds applied once; FK guard still active on the encrypted store.
      expect(
        db
            .select('SELECT COUNT(*) FROM chart_account_templates')
            .first
            .values
            .first,
        38,
      );
      expect(
        () => db.execute(
            "INSERT INTO persons (id, store_id, person_kind, display_name,"
            " is_archived, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('x', 'missing-store', 'normal', 'رد', 0, 1, 1)"),
        throwsA(anything),
        reason: 'FK guard must reject through SQLCipher too',
      );
      db.dispose();

      // 4a: correct key reads the data.
      final reopen = sqlite3.sqlite3.open(tmp.path);
      reopen.execute("PRAGMA key = '$key'");
      expect(
        reopen
            .select('SELECT COUNT(*) FROM chart_account_templates')
            .first
            .values
            .first,
        38,
      );
      reopen.dispose();

      // 4b: wrong key must NOT silently open an empty database.
      final wrong = sqlite3.sqlite3.open(tmp.path);
      wrong.execute("PRAGMA key = 'wrong-key'");
      expect(
        () => wrong.select('SELECT COUNT(*) FROM sqlite_master').first,
        throwsA(anything),
        reason: 'SQLCipher must fail closed on a wrong key',
      );
      wrong.dispose();
    } finally {
      cleanupTempDb(tmp);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('SQLCipher D-10: rekey rotation keeps data and kills the old key', () {
    _requireSqlCipher();
    final tmp = createTempDb(label: 'sqlcipher-rekey');
    const firstKey = 'rotate-key-1-do-not-use-in-production';
    const secondKey = 'rotate-key-2-do-not-use-in-production';
    try {
      // Key creation: a fresh file encrypted with the first key.
      final created = sqlite3.sqlite3.open(tmp.path);
      created.execute("PRAGMA key = '$firstKey'");
      created.execute('PRAGMA foreign_keys = ON');
      created.execute('CREATE TABLE rotate_probe(a INTEGER NOT NULL)');
      created.execute('INSERT INTO rotate_probe VALUES (7)');
      created.dispose();

      // Rotation: PRAGMA rekey on an authenticated connection. Reads keep
      // working on the rotating connection itself, and writes after the
      // rotation land in the re-encrypted store.
      final rotating = sqlite3.sqlite3.open(tmp.path);
      rotating.execute("PRAGMA key = '$firstKey'");
      expect(
        rotating.select('SELECT a FROM rotate_probe').first.values.first,
        7,
      );
      rotating.execute("PRAGMA rekey = '$secondKey'");
      expect(
        rotating.select('SELECT a FROM rotate_probe').first.values.first,
        7,
        reason: 'reads must keep working on the rotating connection',
      );
      rotating.execute('INSERT INTO rotate_probe VALUES (8)');
      expect(
        rotating.select('SELECT COUNT(*) FROM rotate_probe').first.values.first,
        2,
      );
      rotating.dispose();

      // Post-rotation validation: the new key reads the data.
      final reopened = sqlite3.sqlite3.open(tmp.path);
      reopened.execute("PRAGMA key = '$secondKey'");
      expect(
        reopened.select('SELECT COUNT(*) FROM rotate_probe').first.values.first,
        2,
      );
      reopened.dispose();

      // The pre-rotation key must fail closed after rekey.
      final stale = sqlite3.sqlite3.open(tmp.path);
      stale.execute("PRAGMA key = '$firstKey'");
      expect(
        () => stale.select('SELECT COUNT(*) FROM sqlite_master').first,
        throwsA(anything),
        reason: 'the old key must not decrypt the rotated store',
      );
      stale.dispose();
    } finally {
      cleanupTempDb(tmp);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('SQLCipher D-10: a missing or empty key fails closed', () {
    _requireSqlCipher();
    final tmp = createTempDb(label: 'sqlcipher-nokey');
    const key = 'unavailable-key-scenario-do-not-use';
    try {
      final encrypted = sqlite3.sqlite3.open(tmp.path);
      encrypted.execute("PRAGMA key = '$key'");
      encrypted.execute('CREATE TABLE locked_probe(a INTEGER NOT NULL)');
      encrypted.execute('INSERT INTO locked_probe VALUES (3)');
      encrypted.dispose();

      // Opening an encrypted store WITHOUT providing a key must fail closed
      // on the first read and never fabricate an empty database (the D-112
      // key-loss rule: no key, no data, no silent reset).
      final keyless = sqlite3.sqlite3.open(tmp.path);
      expect(
        () => keyless.select('SELECT COUNT(*) FROM sqlite_master').first,
        throwsA(anything),
        reason: 'an encrypted file without a key must fail closed',
      );
      keyless.dispose();

      // An empty PRAGMA key is not a valid unlock either: SQLCipher rejects
      // the empty key outright, and any version that accepts the statement
      // must still fail closed on the first read.
      final emptyKey = sqlite3.sqlite3.open(tmp.path);
      expect(
        () {
          emptyKey.execute("PRAGMA key = ''");
          emptyKey.select('SELECT COUNT(*) FROM sqlite_master').first;
        },
        throwsA(anything),
        reason: 'an empty key must not unlock the encrypted store',
      );
      emptyKey.dispose();
    } finally {
      cleanupTempDb(tmp);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('SQLCipher D-10: keyless files stay plaintext (opt-in only)', () {
    _requireSqlCipher();
    final tmp = createTempDb(label: 'sqlcipher-plaintext');
    try {
      // D-112: encryption ships OFF by default. A store created without a
      // key is an ordinary SQLite database, readable without any key —
      // enabling encryption must remain an explicit user decision.
      final plain = sqlite3.sqlite3.open(tmp.path);
      plain.execute('CREATE TABLE plain_probe(a INTEGER NOT NULL)');
      plain.execute('INSERT INTO plain_probe VALUES (11)');
      plain.dispose();

      final reread = sqlite3.sqlite3.open(tmp.path);
      expect(
        reread.select('SELECT a FROM plain_probe').first.values.first,
        11,
        reason: 'a file created without a key stays readable plaintext',
      );
      reread.dispose();
    } finally {
      cleanupTempDb(tmp);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}

Object? _pragmaScalar(String path, String keyStatement, String pragma) {
  final db = sqlite3.sqlite3.open(path);
  try {
    db.execute(keyStatement);
    final row = db.select('PRAGMA $pragma');
    return row.isEmpty ? null : row.first.values.first;
  } finally {
    db.dispose();
  }
}

/// Minimal runner over the real repo SQL for the spike (no drift involved).
class _SpikeRunner {
  _SpikeRunner(this._db);

  final sqlite3.Database _db;

  int runAll() {
    var version = 0;
    for (final script in _migrationScripts) {
      _db.execute('BEGIN IMMEDIATE');
      _db.execute(script.$2);
      _db.execute(
        'INSERT INTO schema_migrations(version, name, applied_at_utc_us)'
        ' VALUES (?, ?, ?)',
        [script.$1, script.$3, 0],
      );
      _db.execute('COMMIT');
      version = script.$1;
    }
    for (final seed in _seedScripts) {
      final marker = 'seed:${seed.name}';
      final already =
          _db.select('SELECT 1 FROM app_metadata WHERE key = ?', [marker]);
      if (already.isNotEmpty) continue;
      _db.execute('BEGIN IMMEDIATE');
      _db.execute(seed.sql);
      _db.execute(
        'INSERT INTO app_metadata (key, value, updated_at_utc_us)'
        " VALUES (?, '1', 0)",
        [marker],
      );
      _db.execute('COMMIT');
    }
    return version;
  }
}

class SqlSeedRef {
  const SqlSeedRef(this.name, this.sql);
  final String name;
  final String sql;
}

// The spike intentionally reads the REAL SQL files from the repo checkout so
// it can never drift from the database package.
final List<(int, String, String)> _migrationScripts = _loadScripts();
final List<SqlSeedRef> _seedScripts = _loadSeeds();

List<(int, String, String)> _loadScripts() {
  final dir = Directory('database/migrations');
  final scripts = <(int, String, String)>[];
  final files = dir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.sql'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final name = file.uri.pathSegments.last;
    final base = name.replaceAll('.sql', '');
    final version = int.parse(base.substring(0, 4));
    final scriptName = base.substring(5);
    scripts.add((version, file.readAsStringSync(), scriptName));
  }
  return scripts;
}

List<SqlSeedRef> _loadSeeds() {
  final dir = Directory('database/seeds');
  final files = dir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.sql'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final file in files)
      SqlSeedRef(file.uri.pathSegments.last.replaceAll('.sql', ''),
          file.readAsStringSync()),
  ];
}
