// Ergonomic access helpers over the drift facade.
//
// Repositories and use cases write explicit SQL (guard triggers must run
// exactly as shipped); these helpers only remove binding boilerplate. Only
// String/int values are passed — never bool or double (money is integer
// Rial, flags are 0/1 integers).
//
// Failures from the background-isolate executor arrive wrapped in
// DriftRemoteException; every helper unwraps them and maps constraint
// rejections (guard triggers, CHECKs, FKs) to ConstraintViolationException
// so the rest of the app never parses SQLite messages.
import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

import 'app_database.dart';
import 'db_exception.dart';

/// Unwraps drift's remote-exception envelope (background-isolate executors
/// wrap driver errors) and maps SQLite constraint failures to the typed
/// taxonomy. Drift's `DriftRemoteException` type lives behind an
/// experimental export, so the envelope is probed structurally.
Object unwrapAndMap(Object error) {
  var cause = error;
  try {
    cause = (error as dynamic).remoteCause as Object;
  } catch (_) {
    // not a wrapped remote error
  }
  if (cause is sqlite3.SqliteException) {
    final primary = cause.extendedResultCode & 0xFF;
    if (primary == 19) {
      // SQLITE_CONSTRAINT (covers CHECK, FK, UNIQUE, trigger RAISE(ABORT)).
      throw ConstraintViolationException(
        'schema guard rejected the statement',
        sqliteMessage: cause.message,
      );
    }
  }
  return cause is OnishopDbException ? cause : error;
}

extension DatabaseAccess on AppDatabase {
  /// Executes a write statement with positional bindings.
  Future<int> exec(String sql, [List<Object?> values = const []]) async {
    try {
      return await customInsert(sql,
          variables: [for (final v in values) Variable(v)]);
    } catch (error) {
      throw unwrapAndMap(error);
    }
  }

  /// Runs a read query and returns raw row maps.
  Future<List<Map<String, Object?>>> query(
    String sql, [
    List<Object?> values = const [],
  ]) async {
    try {
      final rows = await customSelect(
        sql,
        variables: [for (final v in values) Variable(v)],
      ).get();
      return rows.map((row) => row.data).toList();
    } catch (error) {
      throw unwrapAndMap(error);
    }
  }

  /// First row of a read query, or null.
  Future<Map<String, Object?>?> queryOne(
    String sql, [
    List<Object?> values = const [],
  ]) async {
    final rows = await query(sql, values);
    return rows.isEmpty ? null : rows.first;
  }

  /// Scalar helper (COUNT, MAX, ...).
  Future<Object?> scalar(String sql, [List<Object?> values = const []]) async {
    final row = await queryOne(sql, values);
    return row?.values.first;
  }
}
