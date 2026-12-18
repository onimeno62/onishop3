// Package 2 tests: transactional use cases, idempotency, rollback, crash
// recovery, multi-connection concurrency, backup/restore.
import 'dart:io';

import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/backup_service.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/database/db_exception.dart';
import 'package:onishop/core/database/connection_pragmas.dart';
import 'package:onishop/core/database/idempotency_service.dart';
import 'package:onishop/core/usecase/transactional_usecase.dart';
import 'package:onishop/features/accounting/data/ledger_repositories.dart';
import 'package:onishop/features/inventory/data/inventory_repositories.dart';
import 'package:onishop/features/people/data/person_repository.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:test/test.dart';

import 'support/test_db.dart';

/// Use case that inserts a warehouse and then fails: proves atomic rollback.
class _FailingUseCase extends TransactionalUseCase<String> {
  _FailingUseCase(super.db, {required this.storeId, required this.name});

  final String storeId;
  final String name;

  @override
  Future<String> action() async {
    await db.exec(
      'INSERT INTO warehouses (id, store_id, name, is_default,'
      ' created_at_utc_us, updated_at_utc_us) VALUES (?, ?, ?, 0, 1, 1)',
      ['wh-fail', storeId, name],
    );
    throw const OperationRejectedException(
        'injected failure after first write');
  }
}

/// Probe use case for the duplicate-submission contract (handoff §4.11):
/// records one idempotent event and, only when the event is fresh, applies
/// one effect row — mirroring the MappingActivationService reference
/// pattern. A retried submission re-returns the original event id without
/// re-applying the effect; the event and the effect commit or roll back
/// together inside the use-case transaction.
class _IdempotentProbeUseCase extends TransactionalUseCase<String> {
  _IdempotentProbeUseCase(
    super.db, {
    required this.storeId,
    required this.idempotencyKey,
    required this.amountRial,
    this.throwAfterWrite = false,
  });

  final String storeId;
  final String idempotencyKey;
  final int amountRial;
  final bool throwAfterWrite;

  @override
  Future<String> action() async {
    final idempotency = IdempotencyService(db);
    final (eventId, alreadyRecorded) = await idempotency.recordEvent(
      storeId: storeId,
      eventType: 'financial_transfer',
      idempotencyKey: idempotencyKey,
      payload: {'amount_rial': amountRial},
      effectiveDate: testToday,
    );
    if (!alreadyRecorded) {
      await db.exec(
        'INSERT INTO warehouses (id, store_id, name, is_default,'
        ' created_at_utc_us, updated_at_utc_us) VALUES (?, ?, ?, 0, 1, 1)',
        [
          'wh-probe-$storeId-$idempotencyKey',
          storeId,
          'پروب $idempotencyKey',
        ],
      );
    }
    if (throwAfterWrite) {
      throw const OperationRejectedException(
          'injected failure after event and effect');
    }
    return eventId;
  }
}

void main() {
  late TestDb tmp;
  late OpenedDatabase opened;
  late AppDatabase db;
  late String storeId;

  setUp(() async {
    tmp = createTempDb(label: 'pkg2');
    opened = await openBootstrappedApp(tmp);
    db = opened.database;
    storeId =
        (await db.queryOne('SELECT id FROM stores LIMIT 1'))!['id'] as String;
  });

  tearDown(() async {
    await db.close();
    cleanupTempDb(tmp);
  });

  group('idempotency contract', () {
    test('same key + same payload returns the original event', () async {
      final service = IdempotencyService(db);
      final payload = {'amount': 15000, 'person': 'p1'};
      final first = await service.recordEvent(
        storeId: storeId,
        eventType: 'financial_transfer',
        idempotencyKey: 'transfer-1',
        payload: payload,
        effectiveDate: testToday,
      );
      final second = await service.recordEvent(
        storeId: storeId,
        eventType: 'financial_transfer',
        idempotencyKey: 'transfer-1',
        payload: payload,
        effectiveDate: testToday,
      );
      expect(first.$2, isFalse);
      expect(second.$2, isTrue);
      expect(second.$1, first.$1);
      expect(
        await db.scalar(
            'SELECT COUNT(*) FROM business_events'
            ' WHERE idempotency_key = ?',
            ['transfer-1']),
        1,
      );
    });

    test('same key + different payload is a conflict', () async {
      final service = IdempotencyService(db);
      await service.recordEvent(
        storeId: storeId,
        eventType: 'financial_transfer',
        idempotencyKey: 'transfer-2',
        payload: {'amount': 100},
        effectiveDate: testToday,
      );
      expect(
        () => service.recordEvent(
          storeId: storeId,
          eventType: 'financial_transfer',
          idempotencyKey: 'transfer-2',
          payload: {'amount': 200},
          effectiveDate: testToday,
        ),
        throwsA(isA<IdempotencyConflictException>()),
      );
    });

    test('payload hash ignores key order', () {
      expect(
        IdempotencyService.payloadHash({'a': 1, 'b': 2}),
        IdempotencyService.payloadHash({'b': 2, 'a': 1}),
      );
      expect(
        IdempotencyService.payloadHash({'a': 1}),
        isNot(IdempotencyService.payloadHash({'a': 2})),
      );
    });
  });

  group('duplicate submission through a use case (handoff §4.11)', () {
    test('a retried submission re-returns the event, applies it once',
        () async {
      final first = await _IdempotentProbeUseCase(
        db,
        storeId: storeId,
        idempotencyKey: 'finalize-42',
        amountRial: 250000,
      ).execute();
      expect(first.isSuccess, isTrue);
      final eventId = first.valueOrThrow;

      final retry = await _IdempotentProbeUseCase(
        db,
        storeId: storeId,
        idempotencyKey: 'finalize-42',
        amountRial: 250000,
      ).execute();
      expect(retry.isSuccess, isTrue);
      expect(
        retry.valueOrThrow,
        eventId,
        reason: 'the retry must re-return the original event id',
      );

      expect(
        await db.scalar("SELECT COUNT(*) FROM business_events"
            " WHERE idempotency_key = 'finalize-42'"),
        1,
      );
      expect(
        await db.scalar("SELECT COUNT(*) FROM warehouses"
            " WHERE id = 'wh-probe-$storeId-finalize-42'"),
        1,
        reason: 'the retried submission must not re-apply the effect',
      );
    });

    test('a payload conflict applies no partial effects', () async {
      final first = await _IdempotentProbeUseCase(
        db,
        storeId: storeId,
        idempotencyKey: 'finalize-43',
        amountRial: 1000,
      ).execute();
      expect(first.isSuccess, isTrue);

      final conflict = await _IdempotentProbeUseCase(
        db,
        storeId: storeId,
        idempotencyKey: 'finalize-43',
        amountRial: 2000,
      ).execute();
      expect(conflict.isSuccess, isFalse);
      expect(
        () => conflict.valueOrThrow,
        throwsA(isA<IdempotencyConflictException>()),
      );

      expect(
        await db.scalar("SELECT COUNT(*) FROM business_events"
            " WHERE idempotency_key = 'finalize-43'"),
        1,
      );
      expect(
        await db.scalar("SELECT COUNT(*) FROM warehouses"
            " WHERE id = 'wh-probe-$storeId-finalize-43'"),
        1,
        reason: 'the conflicting retry must leave the original effect alone',
      );
    });

    test('event and effect commit or roll back together', () async {
      final result = await _IdempotentProbeUseCase(
        db,
        storeId: storeId,
        idempotencyKey: 'finalize-44',
        amountRial: 5000,
        throwAfterWrite: true,
      ).execute();
      expect(result.isSuccess, isFalse);
      expect(
        await db.scalar("SELECT COUNT(*) FROM business_events"
            " WHERE idempotency_key = 'finalize-44'"),
        0,
        reason: 'the recorded event must roll back with the effect',
      );
      expect(
        await db.scalar("SELECT COUNT(*) FROM warehouses"
            " WHERE id = 'wh-probe-$storeId-finalize-44'"),
        0,
      );
    });

    test('the same key is usable per store (scoped uniqueness)', () async {
      await db.exec(
        'INSERT INTO stores (id, name, created_at_utc_us,'
        ' updated_at_utc_us) VALUES (?, ?, 1, 1)',
        ['store-2', 'فروشگاه دوم'],
      );

      final first = await _IdempotentProbeUseCase(
        db,
        storeId: storeId,
        idempotencyKey: 'finalize-45',
        amountRial: 700,
      ).execute();
      expect(first.isSuccess, isTrue);

      final secondStore = await _IdempotentProbeUseCase(
        db,
        storeId: 'store-2',
        idempotencyKey: 'finalize-45',
        amountRial: 700,
      ).execute();
      expect(secondStore.isSuccess, isTrue);
      expect(secondStore.valueOrThrow, isNot(first.valueOrThrow));
      expect(
        await db.scalar("SELECT COUNT(*) FROM business_events"
            " WHERE idempotency_key = 'finalize-45'"),
        2,
        reason: 'UNIQUE(store_id, idempotency_key) is scoped per store',
      );
    });
  });

  group('transactional use cases', () {
    test('CreatePersonUseCase persists person with roles', () async {
      final useCase = CreatePersonUseCase(
        db,
        storeId: storeId,
        displayName: ' تأمین‌کننده نمونه ',
        roles: ['supplier', 'customer'],
      );
      final result = await useCase.execute();
      expect(result.isSuccess, isTrue);
      final personId = result.valueOrThrow;

      final person = await db.queryOne(
          'SELECT display_name FROM persons WHERE id = ?', [personId]);
      expect(person!['display_name'], 'تأمین‌کننده نمونه');
      final roles = await db.query(
          'SELECT role FROM person_roles WHERE person_id = ?'
          ' ORDER BY role',
          [personId]);
      expect(roles.map((r) => r['role']), ['customer', 'supplier']);
    });

    test('validation failure rolls the whole use case back', () async {
      final useCase = CreatePersonUseCase(
        db,
        storeId: storeId,
        displayName: '',
        roles: ['customer'],
      );
      final result = await useCase.execute();
      expect(result.isSuccess, isFalse);
      expect(() => result.valueOrThrow, throwsA(isA<OniShopDbException>()));
    });

    test('a failure after the first write rolls back everything', () async {
      final before = await db.scalar('SELECT COUNT(*) FROM warehouses');
      final useCase = _FailingUseCase(db, storeId: storeId, name: 'ناموفق');
      final result = await useCase.execute();

      expect(result.isSuccess, isFalse);
      expect(
        await db.scalar('SELECT COUNT(*) FROM warehouses'),
        before,
        reason: 'the warehouse insert must be rolled back with the failure',
      );
      expect(
        await db.scalar("SELECT COUNT(*) FROM warehouses WHERE"
            " name = 'ناموفق'"),
        0,
      );
    });
  });

  group('multi-connection concurrency (WAL)', () {
    test('writer lock blocks the second writer, busy_timeout bounds it',
        () async {
      final other = sqlite3.sqlite3.open(tmp.path);
      final pragmas = const ConnectionPragmas(busyTimeoutMs: 200);
      pragmas.apply(other, fileBacked: true);

      final raw = sqlite3.sqlite3.open(tmp.path);
      pragmas.apply(raw, fileBacked: true);
      raw.execute('BEGIN IMMEDIATE');
      raw.execute(
        'INSERT INTO warehouses (id, store_id, name, is_default,'
        ' created_at_utc_us, updated_at_utc_us)'
        " VALUES ('wh-lock', ?, 'قفل', 0, 1, 1)",
        [storeId],
      );

      void secondWriter() {
        other.execute('BEGIN IMMEDIATE');
      }

      expect(secondWriter, throwsA(anything),
          reason:
              'busy_timeout(200ms) expires while the writer holds the lock');
      raw.execute('COMMIT');
      raw.dispose();

      // After commit the second writer proceeds.
      other.execute('BEGIN IMMEDIATE');
      other.execute('ROLLBACK');
      other.dispose();
    });

    test('reader sees the last committed snapshot during a write', () async {
      final reader = sqlite3.sqlite3.open(tmp.path);
      const ConnectionPragmas(busyTimeoutMs: 500)
          .apply(reader, fileBacked: true);

      final before =
          reader.select('SELECT COUNT(*) FROM warehouses').first.values.first;

      final writer = sqlite3.sqlite3.open(tmp.path);
      const ConnectionPragmas(busyTimeoutMs: 500)
          .apply(writer, fileBacked: true);
      writer.execute('BEGIN IMMEDIATE');
      writer.execute(
        'INSERT INTO warehouses (id, store_id, name, is_default,'
        ' created_at_utc_us, updated_at_utc_us)'
        " VALUES ('wal-1', ?, 'وال', 0, 1, 1)",
        [storeId],
      );
      // WAL snapshot isolation: the uncommitted insert is invisible.
      expect(
        reader.select('SELECT COUNT(*) FROM warehouses').first.values.first,
        before,
      );
      writer.execute('COMMIT');
      writer.dispose();

      expect(
        reader.select('SELECT COUNT(*) FROM warehouses').first.values.first,
        (before as int) + 1,
      );
      reader.dispose();
    });
  });

  group('crash recovery', () {
    test('SIGKILL with an open transaction leaves no partial rows', () async {
      final crashDb = createTempDb(label: 'crash');
      try {
        final pre =
            await AppDatabase.open(crashDb.file, source: testMigrationsSource);
        await InitialStoreBootstrap(pre.database).run(
          storeName: 'پیش از کرش',
          defaultWarehouseName: 'انبار',
          today: testToday,
        );
        await pre.database.close();

        // Spawn the probe: it opens the database, starts a write
        // transaction, inserts a warehouse, then gets SIGKILLed.
        final probeFlag = File('${crashDb.directory.path}/armed');
        final process = await Process.start(
          _dartBinary(),
          [
            'run',
            'test/support/crash_probe.dart',
            crashDb.path,
            probeFlag.path,
          ],
          workingDirectory: Directory.current.path,
        );
        final stderrBuffer = StringBuffer();
        process.stderr.cast<List<int>>().listen(stderrBuffer.write);
        final armed = probeFlag.existsSync()
            ? true
            : await _waitFor(probeFlag, const Duration(seconds: 30));
        expect(armed, isTrue,
            reason: 'crash probe did not reach its armed state; probe output: '
                '$stderrBuffer');
        process.kill(ProcessSignal.sigkill);
        await process.exitCode.timeout(const Duration(seconds: 30));

        final after =
            await AppDatabase.open(crashDb.file, source: testMigrationsSource);
        final adb = after.database;
        expect(
          await adb
              .scalar("SELECT COUNT(*) FROM warehouses WHERE name = 'کرش'"),
          0,
          reason: 'the uncommitted transaction must have rolled back',
        );
        expect(
          await adb.scalar('SELECT COUNT(*) FROM stores'),
          1,
        );
        expect(
          await adb.scalar(
              'SELECT COALESCE(MAX(version), 0) FROM schema_migrations'),
          21,
        );
        await adb.close();
      } finally {
        cleanupTempDb(crashDb);
      }
    }, timeout: const Timeout(Duration(minutes: 3)));
  });

  group('backup and restore', () {
    test('backup validates and restore reproduces the data', () async {
      final backupFile = File('${tmp.directory.path}/backup/store-backup.db');
      final service =
          BackupService(sourceFile: tmp.file, source: testMigrationsSource);
      final created = service.createBackup(backupFile);
      expect(created.existsSync(), isTrue);
      expect(created.lengthSync(), greaterThan(0));

      final restoreTarget =
          File('${tmp.directory.path}/restored/store-restored.db');
      final restored = RestoreService(source: testMigrationsSource)
          .restoreToNewFile(backupFile, restoreTarget);

      final reopened =
          await AppDatabase.open(restored, source: testMigrationsSource);
      expect(
        await reopened.database.scalar('SELECT COUNT(*) FROM stores'),
        1,
      );
      expect(
        await reopened.database
            .scalar('SELECT COUNT(*) FROM chart_account_templates'),
        59, // v1:18 + v2:20 + v3:21 (D-165 adds account 3010)
      );
      await reopened.database.close();
    });

    test('refuses an existing restore destination', () async {
      final backupFile = File('${tmp.directory.path}/b2.db');
      final service =
          BackupService(sourceFile: tmp.file, source: testMigrationsSource);
      service.createBackup(backupFile);

      final existing = File('${tmp.directory.path}/target.db');
      existing.writeAsStringSync('x');
      expect(
        () => RestoreService(source: testMigrationsSource)
            .restoreToNewFile(backupFile, existing),
        throwsA(isA<RestoreDestinationExistsException>()),
      );
    });

    test('refuses a corrupted backup file', () async {
      final corrupt = File('${tmp.directory.path}/corrupt.db');
      corrupt.writeAsBytesSync(
          List.generate(4096, (i) => i % 251, growable: false));
      expect(
        () => BackupValidation.validate(
          file: corrupt,
          source: testMigrationsSource,
          pragmas: const ConnectionPragmas(),
        ),
        throwsA(isA<OniShopDbException>()),
      );
    });

    test('backup of a pre-bootstrap file is valid and bootstrappable',
        () async {
      final fresh = createTempDb(label: 'preboot');
      try {
        final migrated =
            await AppDatabase.open(fresh.file, source: testMigrationsSource);
        await migrated.database.close();

        final backupFile = File('${fresh.directory.path}/b.db');
        BackupService(sourceFile: fresh.file, source: testMigrationsSource)
            .createBackup(backupFile);

        final restoredFile = File('${fresh.directory.path}/r.db');
        final restored = RestoreService(source: testMigrationsSource)
            .restoreToNewFile(backupFile, restoredFile);

        final bootstrapped =
            await AppDatabase.open(restored, source: testMigrationsSource);
        final report = await InitialStoreBootstrap(bootstrapped.database).run(
          storeName: 'روی نسخه بازگردانی‌شده',
          defaultWarehouseName: 'انبار',
          today: testToday,
        );
        expect(report.created, isTrue);
        await bootstrapped.database.close();
      } finally {
        cleanupTempDb(fresh);
      }
    });
  });

  group('derived-view repositories', () {
    test('balances and stock views return typed rows', () async {
      final balances = PersonBalancesRepository(db).forStore(storeId);
      await expectLater(balances, completion(isEmpty));

      final stock = await StockOnHandRepository(db).forStore(storeId);
      expect(stock, isEmpty);

      final accounts =
          await FinancialAccountBalancesRepository(db).forStore(storeId);
      expect(accounts, isEmpty);

      final obligations =
          await ObligationBalancesRepository(db).forStore(storeId);
      expect(obligations, isEmpty);

      final settlements =
          await CardSettlementStatusRepository(db).forStore(storeId);
      expect(settlements, isEmpty);

      final cost =
          await ProductCostRepository(db).latest(storeId, 'no-such-product');
      expect(cost, isNull);

      final cash = await PersonRepository(db).cashCustomer(storeId);
      expect(cash, isNotNull);
      expect(cash!.personKind, 'cash_customer');
      expect(cash.roles, ['customer']);
    });
  });
}

Future<bool> _waitFor(File flag, Duration limit) async {
  final end = DateTime.now().add(limit);
  while (DateTime.now().isBefore(end)) {
    if (flag.existsSync()) return true;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  return flag.existsSync();
}

/// `flutter test` runs under the flutter_tester binary, so resolve the real
/// Dart VM from the environment (CI and local setups both export it).
String _dartBinary() {
  final override = Platform.environment['ONISHOP_DART_BIN'];
  if (override != null && override.isNotEmpty) return override;
  return 'dart';
}
