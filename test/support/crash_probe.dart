// Crash probe for the SIGKILL recovery test.
//
// Usage: dart run test/support/crash_probe.dart <database path>
// Opens the database, starts a write transaction, inserts a warehouse row,
// then writes the "armed" flag and idles until the test process kills it.
// It intentionally never commits.
import 'dart:async';
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

void main(List<String> args) {
  final dbPath = args.first;
  final flagPath = args.length > 1 ? args[1] : null;

  final db = sqlite3.open(dbPath);
  db.execute('PRAGMA foreign_keys = ON');
  db.execute('PRAGMA busy_timeout = 5000');
  final storeId =
      db.select('SELECT id FROM stores LIMIT 1').first.values.first as String;

  db.execute('BEGIN IMMEDIATE');
  db.execute(
    'INSERT INTO warehouses (id, store_id, name, is_default,'
    ' created_at_utc_us, updated_at_utc_us)'
    " VALUES ('crash-wh', ?, 'کرش', 0, 1, 1)",
    [storeId],
  );

  if (flagPath != null) {
    File(flagPath).writeAsStringSync('armed');
  }
  // Idle until killed; the transaction stays open and uncommitted.
  late Timer timer;
  timer = Timer.periodic(const Duration(seconds: 1), (_) {});
  // ignore: avoid_print
  print('probe armed; waiting to be killed');
  Timer(const Duration(minutes: 5), () {
    timer.cancel();
    db.dispose();
    exit(2);
  });
}
