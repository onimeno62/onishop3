// Error-handling contract of the ShellHarness cleanup:
//
//  1. the temporary directory is deleted ONLY after the database close()
//     succeeded — an open sqlite connection holds handles to store.db and
//     its WAL/-shm siblings, so deleting without a successful close would
//     race the connection;
//  2. dispose() never hides a failed close or delete — the error surfaces
//     to the tear-down and fails the owning test loudly;
//  3. on the create() failure path the ORIGINAL error is preserved and a
//     cleanup failure is recorded (debugPrint) without replacing it.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/shell_harness.dart';

void main() {
  group('cleanupSequence (close → delete contract)', () {
    test('runs close first, deletes the directory second, on success',
        () async {
      final calls = <String>[];
      await ShellHarness.cleanupSequence(
        closeDatabase: () async => calls.add('close'),
        deleteDirectory: () async => calls.add('delete'),
      );
      expect(calls, ['close', 'delete']);
    });

    test('does NOT delete the directory when the database close fails',
        () async {
      final boom = StateError('close failed');
      var deleteCalls = 0;
      Object? caught;
      try {
        await ShellHarness.cleanupSequence(
          closeDatabase: () async => throw boom,
          deleteDirectory: () async => deleteCalls++,
        );
      } catch (error) {
        caught = error;
      }
      expect(caught, same(boom));
      expect(deleteCalls, 0);
    });

    test('propagates a delete failure after a successful close', () async {
      final boom = StateError('delete failed');
      var closeCalls = 0;
      Object? caught;
      try {
        await ShellHarness.cleanupSequence(
          closeDatabase: () async => closeCalls++,
          deleteDirectory: () async => throw boom,
        );
      } catch (error) {
        caught = error;
      }
      expect(caught, same(boom));
      expect(closeCalls, 1);
    });
  });

  group('cleanupAfterFailure (create() failure path)', () {
    test('runs the cleanup and completes when it succeeds', () async {
      var cleanups = 0;
      await ShellHarness.cleanupAfterFailure(
        () async => cleanups++,
        StateError('original failure'),
      );
      expect(cleanups, 1);
    });

    test('records a cleanup failure without replacing the original error',
        () async {
      final original = StateError('original failure');
      final records = <String>[];
      final realDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) records.add(message);
      };
      addTearDown(() => debugPrint = realDebugPrint);

      await ShellHarness.cleanupAfterFailure(
        () async => throw StateError('cleanup failure'),
        original,
        StackTrace.current,
      );

      final log = records.join('\n');
      expect(log, contains('cleanup failure'),
          reason: 'the cleanup error itself must be recorded');
      expect(log, contains('original failure'),
          reason: 'the record must identify the error being handled');
    });
  });

  group('real harness lifecycle (real IO)', () {
    test('dispose closes the database and removes the temp directory',
        () async {
      final harness = await ShellHarness.create(bootstrapped: false);
      final dirPath = harness.directory.path;
      final dbFile = harness.file;
      expect(dbFile.existsSync(), isTrue);
      await harness.dispose();
      expect(dbFile.existsSync(), isFalse,
          reason: 'store.db must be gone with the directory');
      expect(Directory(dirPath).existsSync(), isFalse,
          reason: 'the temp directory must be removed after a real dispose');
    });
  });
}
