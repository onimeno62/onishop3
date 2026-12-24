// D-165 opening-balance mandatory test matrix.
//
// Covers: both balanced journal mappings, dual-role independence, zero
// amount, amount validation, one effective entry per person-role, retry and
// concurrent duplicate idempotency, rejection after ordinary financial
// activity, closed-period rejection, missing/inactive mapping rejection,
// atomic rollback at every write stage, traceability metadata, the
// no-ordinary-edit rule and the linked reversal path (D-115).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/database/db_exception.dart';
import 'package:onishop/core/database/idempotency_service.dart';
import 'package:onishop/core/date_time/persian_date.dart';
import 'package:onishop/core/usecase/transactional_usecase.dart';
import 'package:onishop/features/people/data/opening_balance_usecases.dart';
import 'package:onishop/features/people/data/person_repository.dart';
import 'package:onishop/features/people/data/people_repositories.dart';

import 'support/test_db.dart';

void main() {
  late TestDb tmp;
  late OpenedDatabase opened;
  late AppDatabase db;
  late String storeId;

  final postDate = PersianDate(1405, 1, 20);

  setUp(() async {
    tmp = createTempDb(label: 'opening');
    opened = await openBootstrappedApp(tmp);
    db = opened.database;
    storeId = (await db.queryOne('SELECT id FROM stores'))!['id'] as String;
    // The bootstrap draft is copied from the LATEST template (v3, D-165);
    // activation is the explicit owner-approved action.
    final version = await db.queryOne(
      'SELECT id FROM account_mapping_versions WHERE store_id = ?'
      ' ORDER BY version_no DESC LIMIT 1',
      [storeId],
    );
    await MappingActivationService(db).activate(
      storeId: storeId,
      mappingVersionId: version!['id'] as String,
      approvedByActorId: 'owner',
      today: DateTime.utc(2026, 12, 18),
    );
  });

  tearDown(() async {
    await opened.database.close();
    cleanupTempDb(tmp);
  });

  Future<String> createPerson({
    List<String> roles = const ['customer'],
  }) async {
    final result = await SavePersonUseCase(
      db,
      input: SavePersonInput(
        storeId: storeId,
        displayName: 'شخص آزمون ${DateTime.now().microsecondsSinceEpoch}',
        roles: roles,
        today: testToday,
      ),
    ).execute();
    return (result as UseCaseSuccess<SavePersonResult>).value.personId;
  }

  PostOpeningBalanceInput postInput(
    String personId,
    String role,
    int amount, {
    String? key,
    String? source,
    PersianDate? date,
  }) =>
      PostOpeningBalanceInput(
        storeId: storeId,
        personId: personId,
        role: role,
        amountRial: amount,
        effectiveDate: date ?? postDate,
        sourceReference: source,
        actorId: 'owner',
        idempotencyKey: key ??
            'opening-test:$personId:$role:$amount:${(date ?? postDate).day}',
      );

  Future<OpeningBalanceResult> postOk(
    String personId,
    String role,
    int amount, {
    String? key,
    String? source,
  }) async {
    final result = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, role, amount, key: key, source: source),
    ).execute();
    expect(result.isSuccess, true, reason: () {
      if (result.isSuccess) return 'expected failure-free posting';
      final f = result as UseCaseFailure<OpeningBalanceResult>;
      final detail = f.failure is ConstraintViolationException
          ? (f.failure as ConstraintViolationException).sqliteMessage
          : null;
      return '${f.failure.message} / sqlite: $detail';
    }());
    return (result as UseCaseSuccess<OpeningBalanceResult>).value;
  }

  /// Store-scoped count; the mapping-activation event of the fixture is
  /// excluded so assertions measure only opening-balance activity.
  Future<int> countOf(String table,
      {String? where, List<Object?> args = const []}) async {
    final sql = where == null
        ? 'SELECT COUNT(*) AS c FROM $table WHERE store_id = ?'
        : 'SELECT COUNT(*) AS c FROM $table WHERE store_id = ? AND $where';
    return (await db.queryOne(sql, [storeId, ...args]))!['c'] as int;
  }

  /// Rows produced by opening-balance postings only (the fixture's
  /// mapping-activation event and its audit row are excluded).
  Future<int> financialCountOf(String table) async => switch (table) {
        'business_events' => await countOf(table,
            where: "event_type IN ('opening_balance','document_finalized',"
                "'document_reversed')"),
        'audit_events' =>
          await countOf(table, where: "action LIKE 'opening_balance_%'"),
        _ => await countOf(table),
      };

  group('balanced journal mappings (D-165 clause 6)', () {
    test('customer opening receivable: debit 1100 / credit 3010', () async {
      final personId = await createPerson();
      final result =
          await postOk(personId, 'customer', 500000000, source: 'دفتر قبلی');
      expect(result.posted, true);
      expect(result.finalNumber, 'OB-1');

      final lines = await db.query(
        'SELECT la.account_code, jl.debit_rial, jl.credit_rial, jl.mapping_role,'
        ' jl.person_id, jl.obligation_id FROM journal_lines jl'
        ' JOIN ledger_accounts la ON la.store_id = jl.store_id'
        '  AND la.id = jl.ledger_account_id'
        ' WHERE jl.store_id = ? ORDER BY jl.line_no',
        [storeId],
      );
      expect(lines, hasLength(2));
      expect(lines[0]['account_code'], '1100');
      expect(lines[0]['debit_rial'], 500000000);
      expect(lines[0]['credit_rial'], 0);
      expect(lines[0]['mapping_role'], 'customer_opening_receivable');
      expect(lines[0]['person_id'], personId);
      expect(lines[0]['obligation_id'], result.obligationId);
      expect(lines[1]['account_code'], '3010');
      expect(lines[1]['debit_rial'], 0);
      expect(lines[1]['credit_rial'], 500000000);
      expect(lines[1]['mapping_role'], 'opening_balance_equity_credit');
      expect(lines[1]['person_id'], isNull);

      final journal = await db.queryOne(
          'SELECT status FROM journal_entries WHERE store_id = ?', [storeId]);
      expect(journal!['status'], 'posted');

      final document = await db.queryOne(
        'SELECT status, document_type, total_rial, person_id, notes'
        ' FROM documents WHERE store_id = ?',
        [storeId],
      );
      expect(document!['status'], 'finalized');
      expect(document['document_type'], 'opening_balance');
      expect(document['total_rial'], 500000000);
      expect(document['person_id'], personId);
      expect(document['notes'], contains('دفتر قبلی'));

      final obligation = await db.queryOne(
        'SELECT obligation_kind, direction, original_amount_rial, status'
        ' FROM obligations WHERE store_id = ?',
        [storeId],
      );
      expect(obligation!['obligation_kind'], 'receivable');
      expect(obligation['direction'], 'person_owes_store');
      expect(obligation['original_amount_rial'], 500000000);
      expect(obligation['status'], 'open');

      final ledger = await db.queryOne(
        'SELECT debit_rial, credit_rial FROM person_ledger_entries'
        ' WHERE store_id = ?',
        [storeId],
      );
      expect(ledger!['debit_rial'], 500000000);
      expect(ledger['credit_rial'], 0);
    });

    test('supplier opening payable: debit 3010 / credit 2000', () async {
      final personId = await createPerson(roles: ['supplier']);
      final result = await postOk(personId, 'supplier', 250000000);
      final lines = await db.query(
        'SELECT la.account_code, jl.debit_rial, jl.credit_rial, jl.mapping_role,'
        ' jl.person_id'
        ' FROM journal_lines jl JOIN ledger_accounts la'
        '  ON la.store_id = jl.store_id AND la.id = jl.ledger_account_id'
        ' WHERE jl.store_id = ? ORDER BY jl.line_no',
        [storeId],
      );
      expect(lines[0]['account_code'], '3010');
      expect(lines[0]['debit_rial'], 250000000);
      expect(lines[0]['mapping_role'], 'opening_balance_equity_debit');
      expect(lines[1]['account_code'], '2000');
      expect(lines[1]['credit_rial'], 250000000);
      expect(lines[1]['mapping_role'], 'supplier_opening_payable');
      expect(lines[1]['person_id'], personId);
      expect(result.obligationId, isNotNull);
      final obligation = await db.queryOne(
        'SELECT obligation_kind, direction FROM obligations WHERE store_id = ?',
        [storeId],
      );
      expect(obligation!['obligation_kind'], 'payable');
      expect(obligation['direction'], 'store_owes_person');
    });
  });

  test('dual-role person records independent openings, never netted', () async {
    final personId = await createPerson(roles: ['customer', 'supplier']);
    expect(
        await PersonStatementRepository(db)
            .openingBalanceEligibleRoles(storeId, personId),
        {'customer', 'supplier'});
    await postOk(personId, 'customer', 300000000);
    expect(
        await PersonStatementRepository(db)
            .openingBalanceEligibleRoles(storeId, personId),
        {'supplier'});
    await postOk(personId, 'supplier', 200000000);
    expect(
        await PersonStatementRepository(db)
            .openingBalanceEligibleRoles(storeId, personId),
        isEmpty);
    expect(await countOf('documents'), 2);
    expect(await countOf('obligations'), 2);
    final balance = await db.queryOne(
      'SELECT debit_rial, credit_rial, net_balance_rial FROM v_person_balances'
      ' WHERE store_id = ? AND person_id = ?',
      [storeId, personId],
    );
    expect(balance!['debit_rial'], 300000000);
    expect(balance['credit_rial'], 200000000);
    // The shipped v_person_balances view keeps its historical netted
    // arithmetic (debit − credit across both roles). It is NOT the primary
    // balance source any more: the app layer reads the role-separated
    // projections (PersonBalancesRepository / PersonStatementRepository),
    // which keep customer receivable and supplier payable distinct.
    expect(balance['net_balance_rial'], 100000000);
    // The role-separated projections stay independent: no netting.
    final balances = await PersonBalancesRepository(db).forStore(storeId);
    final roleBalance = balances.firstWhere((b) => b.personId == personId);
    expect(roleBalance.customerOwedRial, 300000000);
    expect(roleBalance.supplierPayableRial, 200000000);
    final customerStatement = await PersonStatementRepository(db).statement(
      storeId,
      personId,
      context: PersonStatementContext.customer,
    );
    final supplierStatement = await PersonStatementRepository(db).statement(
      storeId,
      personId,
      context: PersonStatementContext.supplier,
    );
    expect(customerStatement.rows.single.debitRial, 300000000);
    expect(customerStatement.rows.single.runningBalanceRial, 300000000);
    expect(supplierStatement.rows.single.creditRial, 200000000);
    expect(supplierStatement.rows.single.runningBalanceRial, -200000000);
  });

  test('zero amount creates no financial event (D-165 clause 8)', () async {
    final personId = await createPerson();
    final result = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 0),
    ).execute();
    expect(result.isSuccess, true);
    expect(
        (result as UseCaseSuccess<OpeningBalanceResult>).value.posted, false);
    expect(await financialCountOf('business_events'), 0);
    expect(await financialCountOf('audit_events'), 0);
    expect(await countOf('documents'), 0);
    expect(await countOf('obligations'), 0);
    expect(await countOf('person_ledger_entries'), 0);
    expect(await countOf('journal_entries'), 0);
    // Zero does not consume the one-entry budget.
    final later = await postOk(personId, 'customer', 1000);
    expect(later.posted, true);
  });

  test('positive integer Rial validation', () async {
    final personId = await createPerson();
    Future<UseCaseResult<OpeningBalanceResult>> attempt(int amount) =>
        PostOpeningBalanceUseCase(
          db,
          input: postInput(personId, 'customer', amount),
        ).execute();
    final negative = await attempt(-1);
    expect(negative.isSuccess, false);
    expect((negative as UseCaseFailure<OpeningBalanceResult>).failure,
        isA<OperationRejectedException>());
    final overflow = await attempt(9007199254740992);
    expect(overflow.isSuccess, false);
  });

  test('one effective opening entry per person-role (D-165 clause 8)',
      () async {
    final personId = await createPerson(roles: ['customer', 'supplier']);
    await postOk(personId, 'customer', 1000);
    final second = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 2000, key: 'second-customer'),
    ).execute();
    expect(second.isSuccess, false);
    expect((second as UseCaseFailure<OpeningBalanceResult>).failure.message,
        contains('مانده افتتاحیه مؤثر'));
    // The other role still has its own independent budget.
    await postOk(personId, 'supplier', 3000);
    expect(await countOf('documents'), 2);
  });

  test(
      'retry with the same key and payload is idempotent; different '
      'payload conflicts', () async {
    final personId = await createPerson();
    final key = 'opening-retry-test';
    final first = await postOk(personId, 'customer', 700000000, key: key);
    final retry = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 700000000, key: key),
    ).execute();
    expect(retry.isSuccess, true);
    final retried = (retry as UseCaseSuccess<OpeningBalanceResult>).value;
    expect(retried.eventId, first.eventId);
    expect(retried.documentId, first.documentId);
    expect(await financialCountOf('business_events'), 2); // source + finalize
    expect(await countOf('documents'), 1);
    expect(await countOf('journal_entries'), 1);
    expect(await countOf('person_ledger_entries'), 1);

    final conflict = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 800000000, key: key),
    ).execute();
    expect(conflict.isSuccess, false);
    expect((conflict as UseCaseFailure<OpeningBalanceResult>).failure,
        isA<IdempotencyConflictException>());
  });

  test('a losing concurrent duplicate rolls back and leaves no draft',
      () async {
    final personId = await createPerson();
    final key = 'concurrent-key';
    final payload = {
      'person_id': personId,
      'role': 'customer',
      'amount_rial': 900000000,
      'effective_jy': postDate.year,
      'effective_jm': postDate.month,
      'effective_jd': postDate.day,
      'source_reference': '',
    };
    final result = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 900000000, key: key),
      debugFailurePoint: (stage) async {
        if (stage == 'document_created') {
          // Simulate the concurrent winner committing its event first: the
          // current transaction must abort and roll its draft back.
          await db.exec(
            'INSERT INTO business_events(id, store_id, event_type,'
            ' idempotency_key, payload_hash, effective_jy, effective_jm,'
            ' effective_jd, recorded_at_utc_us)'
            " VALUES ('winner-event', ?, 'opening_balance', ?, ?, ?, ?, ?, 1)",
            [
              storeId,
              key,
              IdempotencyService.payloadHash(payload),
              postDate.year,
              postDate.month,
              postDate.day,
            ],
          );
        }
      },
    ).execute();
    expect(result.isSuccess, false);
    // Nothing from the losing transaction survives.
    expect(await countOf('documents'), 0);
    expect(await countOf('obligations'), 0);
    expect(await countOf('person_ledger_entries'), 0);
    expect(await countOf('journal_entries'), 0);
    // A retry afterwards posts exactly once and owns the only records.
    final retry = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 900000000, key: key),
    ).execute();
    expect(retry.isSuccess, true);
    expect(await countOf('documents'), 1);
    expect(await financialCountOf('business_events'), 2); // source + finalize
    expect(await countOf('obligations'), 1);
    expect(await countOf('journal_entries'), 1);
  });

  test(
      'opening rejected after ordinary financial activity exists (D-165 '
      'clause 7)', () async {
    final personId = await createPerson();
    await db.exec(
      'INSERT INTO business_events(id, store_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      ' effective_jd, recorded_at_utc_us)'
      " VALUES ('ordinary-1', ?, 'system_adjustment', 'ordinary-key-1',"
      " 'hash', 1405, 1, 16, 1)",
      [storeId],
    );
    await db.exec(
      'INSERT INTO person_ledger_entries(id, store_id, person_id,'
      ' business_event_id, debit_rial, credit_rial, effective_jy,'
      ' effective_jm, effective_jd, created_at_utc_us)'
      " VALUES ('ordinary-ledger-1', ?, ?, 'ordinary-1', 100, 0, 1405, 1,"
      ' 16, 1)',
      [storeId, personId],
    );
    final result = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 5000),
    ).execute();
    expect(result.isSuccess, false);
    expect((result as UseCaseFailure<OpeningBalanceResult>).failure.message,
        contains('فعالیت مالی'));
  });

  test('customer installment activity blocks a later opening balance',
      () async {
    final personId = await createPerson();
    await db.exec(
      'INSERT INTO business_events(id, store_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      ' effective_jd, recorded_at_utc_us)'
      " VALUES ('installment-ordinary', ?, 'system_adjustment',"
      " 'installment-ordinary-key', 'hash', 1405, 1, 16, 1)",
      [storeId],
    );
    await db.exec(
      'INSERT INTO obligations(id, store_id, person_id, obligation_kind,'
      ' direction, original_amount_rial, status, created_at_utc_us)'
      " VALUES ('customer-installment', ?, ?, 'installment',"
      " 'person_owes_store', 100, 'open', 1)",
      [storeId, personId],
    );
    await db.exec(
      'INSERT INTO person_ledger_entries(id, store_id, person_id,'
      ' business_event_id, obligation_id, debit_rial, credit_rial,'
      ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
      " VALUES ('customer-installment-ledger', ?, ?, 'installment-ordinary',"
      " 'customer-installment', 100, 0, 1405, 1, 16, 1)",
      [storeId, personId],
    );

    final result = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 5000),
    ).execute();
    expect(result.isSuccess, false);
    expect(
      (result as UseCaseFailure<OpeningBalanceResult>).failure.message,
      contains('فعالیت مالی'),
    );
    final eligibleRoles = await PersonStatementRepository(db)
        .openingBalanceEligibleRoles(storeId, personId);
    expect(eligibleRoles, isNot(contains('customer')));
  });

  test(
      'ordinary customer activity does not block the independent supplier '
      'opening (D-165 clause 7)', () async {
    final personId = await createPerson(roles: ['customer', 'supplier']);
    await db.exec(
      'INSERT INTO business_events(id, store_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      ' effective_jd, recorded_at_utc_us)'
      " VALUES ('customer-ordinary', ?, 'system_adjustment',"
      " 'customer-ordinary-key', 'hash', 1405, 1, 16, 1)",
      [storeId],
    );
    await db.exec(
      'INSERT INTO obligations(id, store_id, person_id, obligation_kind,'
      ' direction, original_amount_rial, status, created_at_utc_us)'
      " VALUES ('customer-receivable', ?, ?, 'receivable',"
      " 'person_owes_store', 100, 'open', 1)",
      [storeId, personId],
    );
    await db.exec(
      'INSERT INTO person_ledger_entries(id, store_id, person_id,'
      ' business_event_id, obligation_id, debit_rial, credit_rial,'
      ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
      " VALUES ('customer-ordinary-ledger', ?, ?, 'customer-ordinary',"
      " 'customer-receivable', 100, 0, 1405, 1, 16, 1)",
      [storeId, personId],
    );

    expect(
        await PersonStatementRepository(db)
            .openingBalanceEligibleRoles(storeId, personId),
        {'supplier'});

    final supplier = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'supplier', 7000),
    ).execute();
    expect(supplier.isSuccess, true);

    final customer = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 5000),
    ).execute();
    expect(customer.isSuccess, false);
    expect((customer as UseCaseFailure<OpeningBalanceResult>).failure.message,
        contains('فعالیت مالی'));
  });

  test('closed-period effective date is rejected (D-115)', () async {
    final personId = await createPerson();
    await db.exec(
      'INSERT INTO business_events(id, store_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      ' effective_jd, recorded_at_utc_us)'
      " VALUES ('close-period-event', ?, 'period_closed', 'close-key',"
      " 'hash', 1405, 1, 25, 1)",
      [storeId],
    );
    await db.exec(
      "UPDATE financial_periods SET status = 'closed',"
      ' closed_event_id = ? WHERE store_id = ?',
      ['close-period-event', storeId],
    );
    final result = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 5000),
    ).execute();
    expect(result.isSuccess, false);
    expect((result as UseCaseFailure<OpeningBalanceResult>).failure.message,
        contains('بسته'));
  });

  test('missing or role-less mapping version is rejected (D-165 clause 14)',
      () async {
    // (a) no active version at all
    final personId = await createPerson();
    await db.exec(
      "UPDATE account_mapping_versions SET status = 'retired'"
      ' WHERE store_id = ?',
      [storeId],
    );
    final noMapping = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 5000, key: 'no-mapping'),
    ).execute();
    expect(noMapping.isSuccess, false);
    expect((noMapping as UseCaseFailure<OpeningBalanceResult>).failure.message,
        contains('نسخه نگاشت'));

    // (b) active version without the opening_balance roles: a store still
    // mapping from the v2 template has no D-165 roles, so posting stays
    // fail-closed until it upgrades and activates a v3-based version.
    final v2Draft =
        await MappingVersionUpgradeService(db).instantiateFromTemplate(
      storeId: storeId,
      templateVersion: 2,
      effectiveDate: postDate,
    );
    await MappingActivationService(db).activate(
      storeId: storeId,
      mappingVersionId: v2Draft,
      approvedByActorId: 'owner',
      today: DateTime.utc(2026, 12, 18),
    );
    final roleless = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 5000, key: 'roleless'),
    ).execute();
    expect(roleless.isSuccess, false);
    expect((roleless as UseCaseFailure<OpeningBalanceResult>).failure.message,
        contains('نگاشت رویداد مانده افتتاحیه'));
  });

  test('atomic rollback on failure at every write stage', () async {
    final stages = [
      'document_created',
      'obligation_created',
      'ledger_entry_created',
      'journal_lines_created',
      'journal_posted',
      'document_finalized',
    ];
    for (final stage in stages) {
      final personId = await createPerson();
      final result = await PostOpeningBalanceUseCase(
        db,
        input:
            postInput(personId, 'customer', 123000000, key: 'rollback:$stage'),
        debugFailurePoint: (s) async {
          if (s == stage) {
            throw const OperationRejectedException('staged failure');
          }
        },
      ).execute();
      expect(result.isSuccess, false, reason: stage);
      expect(await financialCountOf('business_events'), 0, reason: stage);
      expect(await countOf('documents'), 0, reason: stage);
      expect(await countOf('obligations'), 0, reason: stage);
      expect(await countOf('person_ledger_entries'), 0, reason: stage);
      expect(await countOf('journal_entries'), 0, reason: stage);
      expect(await countOf('journal_lines'), 0, reason: stage);
      expect(await financialCountOf('audit_events'), 0, reason: stage);
    }
  });

  test(
      'source, actor, timestamp and effective date are traceable (D-165 '
      'clause 11)', () async {
    final personId = await createPerson();
    final result = await postOk(personId, 'customer', 450000000,
        source: 'تراز دفتری سال قبل');
    final event = await db.queryOne(
      'SELECT event_type, effective_jy, effective_jm, effective_jd, actor_id,'
      ' document_id FROM business_events WHERE id = ?',
      [result.eventId],
    );
    expect(event!['event_type'], 'opening_balance');
    expect(event['effective_jy'], postDate.year);
    expect(event['effective_jm'], postDate.month);
    expect(event['effective_jd'], postDate.day);
    expect(event['actor_id'], 'owner');
    expect(event['document_id'], result.documentId);

    final audit = await db.queryOne(
      "SELECT actor_id, after_json FROM audit_events WHERE action ="
      " 'opening_balance_posted'",
    );
    expect(audit!['actor_id'], 'owner');
    final after = audit['after_json'] as String;
    expect(after, contains(result.documentId!));
    expect(after, contains(result.journalEntryId!));
    expect(after, contains(result.obligationId!));
    expect(after, contains('تراز دفتری سال قبل'));

    final ledger = await db.queryOne(
      'SELECT effective_jy, effective_jm, effective_jd'
      ' FROM person_ledger_entries WHERE business_event_id = ?',
      [result.eventId],
    );
    expect(ledger!['effective_jy'], postDate.year);
  });

  test(
      'ordinary profile operations cannot modify a posted opening balance '
      '(D-165 clause 12)', () async {
    final personId = await createPerson();
    final result = await postOk(personId, 'customer', 600000000);
    // No ordinary person-save/edit path exists for an existing person.
    final profileEdit = await SavePersonUseCase(
      db,
      input: SavePersonInput(
        storeId: storeId,
        personId: personId,
        displayName: 'نام تغییر یافته',
        roles: const ['customer'],
        today: testToday,
      ),
    ).execute();
    expect(profileEdit.isSuccess, false);
    // A second opening post is rejected and the original rows are intact.
    final second = await PostOpeningBalanceUseCase(
      db,
      input: postInput(personId, 'customer', 111, key: 'post-twice'),
    ).execute();
    expect(second.isSuccess, false);
    final document = await db.queryOne(
      'SELECT status, total_rial FROM documents WHERE id = ?',
      [result.documentId],
    );
    expect(document!['status'], 'finalized');
    expect(document['total_rial'], 600000000);
    expect(await countOf('documents'), 1);
  });

  test('linked reversal preserves original history (D-165 clause 13, D-115)',
      () async {
    final personId = await createPerson();
    final original = await postOk(personId, 'customer', 400000000);
    final originalLedger = await db.queryOne(
      'SELECT id, debit_rial FROM person_ledger_entries'
      ' WHERE business_event_id = ?',
      [original.eventId],
    );

    final reversal = await ReverseOpeningBalanceUseCase(
      db,
      input: ReverseOpeningBalanceInput(
        storeId: storeId,
        originalEventId: original.eventId!,
        effectiveDate: PersianDate(1405, 2, 5),
        reason: 'اصلاح مانده افتتاحیه اظهاری',
        actorId: 'owner',
        idempotencyKey: 'reversal-test-1',
      ),
    ).execute();
    expect(reversal.isSuccess, true,
        reason: reversal.isSuccess
            ? ''
            : (reversal as UseCaseFailure<OpeningBalanceResult>)
                .failure
                .message);

    // Original records unchanged and still traceable.
    final originalJournal = await db.queryOne(
      'SELECT je.status FROM journal_entries je'
      ' JOIN documents d ON d.store_id = je.store_id'
      '  AND d.finalized_event_id = je.business_event_id'
      ' WHERE d.id = ?',
      [original.documentId],
    );
    expect(originalJournal!['status'], 'posted');
    final originalLedgerAfter = await db.queryOne(
      'SELECT debit_rial, credit_rial FROM person_ledger_entries'
      ' WHERE id = ?',
      [originalLedger!['id']],
    );
    expect(originalLedgerAfter!['debit_rial'], 400000000);

    // Reversal chain: document_reversed event with reverses_event_id.
    final reversalEvent = await db.queryOne(
      'SELECT event_type, reverses_event_id FROM business_events WHERE id = ?',
      [(reversal as UseCaseSuccess<OpeningBalanceResult>).value.eventId],
    );
    expect(reversalEvent!['event_type'], 'document_reversed');
    expect(reversalEvent['reverses_event_id'], original.eventId);

    // Opposite ledger entry against the same obligation.
    final reversalLedger = await db.queryOne(
      'SELECT credit_rial, debit_rial, obligation_id'
      ' FROM person_ledger_entries WHERE business_event_id = ?',
      [reversal.value.eventId],
    );
    expect(reversalLedger!['credit_rial'], 400000000);
    expect(reversalLedger['debit_rial'], 0);
    expect(reversalLedger['obligation_id'], original.obligationId);

    // Obligation reversed; role balance back to zero.
    final obligation = await db.queryOne(
      'SELECT status FROM obligations WHERE id = ?',
      [original.obligationId],
    );
    expect(obligation!['status'], 'reversed');
    final balance = await db.queryOne(
      'SELECT net_balance_rial FROM v_person_balances'
      ' WHERE store_id = ? AND person_id = ?',
      [storeId, personId],
    );
    expect(balance!['net_balance_rial'], 0);

    // Retrying the identical request returns the same reversal and its
    // own journal; it must not be rejected by the one-reversal guard.
    final retry = await ReverseOpeningBalanceUseCase(
      db,
      input: ReverseOpeningBalanceInput(
        storeId: storeId,
        originalEventId: original.eventId!,
        effectiveDate: PersianDate(1405, 2, 5),
        reason: 'اصلاح مانده افتتاحیه اظهاری',
        actorId: 'owner',
        idempotencyKey: 'reversal-test-1',
      ),
    ).execute();
    expect(retry.isSuccess, true);
    final retryResult = (retry as UseCaseSuccess<OpeningBalanceResult>).value;
    final originalReversalResult = reversal.value;
    expect(retryResult.eventId, originalReversalResult.eventId);
    expect(retryResult.journalEntryId, originalReversalResult.journalEntryId);
    expect(
      await db.scalar(
        "SELECT COUNT(*) FROM business_events WHERE store_id = ?"
        " AND reverses_event_id = ? AND event_type = 'document_reversed'",
        [storeId, original.eventId],
      ),
      1,
    );
    expect(
      await db.scalar(
        'SELECT COUNT(*) FROM journal_entries WHERE business_event_id = ?',
        [originalReversalResult.eventId],
      ),
      1,
    );

    // A second reversal of the same opening is rejected.
    final secondReversal = await ReverseOpeningBalanceUseCase(
      db,
      input: ReverseOpeningBalanceInput(
        storeId: storeId,
        originalEventId: original.eventId!,
        effectiveDate: PersianDate(1405, 2, 6),
        reason: 'دوم',
        actorId: 'owner',
        idempotencyKey: 'reversal-test-2',
      ),
    ).execute();
    expect(secondReversal.isSuccess, false);
    expect(
      (secondReversal as UseCaseFailure<OpeningBalanceResult>).failure.message,
      contains('قبلاً اصلاح شده'),
    );
  });

  test(
      'mapping version upgrade for an existing store keeps one active '
      'version and supports D-165 posting', () async {
    final service = MappingVersionUpgradeService(db);
    final newDraft = await service.instantiateFromTemplate(
      storeId: storeId,
      templateVersion: 3,
      effectiveDate: postDate,
    );
    final activation = await service.replaceActiveVersion(
      storeId: storeId,
      draftMappingVersionId: newDraft,
      approvedByActorId: 'owner',
      today: DateTime.utc(2026, 12, 19),
    );
    expect(activation, isNotEmpty);
    final versions = await db.query(
      'SELECT status FROM account_mapping_versions WHERE store_id = ?'
      ' ORDER BY version_no',
      [storeId],
    );
    expect(versions.map((v) => v['status']), ['retired', 'active']);
    expect(
      await db.scalar(
        "SELECT COUNT(*) FROM account_mapping_versions"
        " WHERE store_id = ? AND status = 'active'",
        [storeId],
      ),
      1,
    );
    // The upgraded store posts through the new version's mappings.
    final personId = await createPerson();
    final result = await postOk(personId, 'customer', 100000000);
    final journal = await db.queryOne(
      'SELECT je.mapping_version_id FROM journal_entries je'
      ' JOIN documents d ON d.store_id = je.store_id'
      '  AND d.finalized_event_id = je.business_event_id'
      ' WHERE d.id = ?',
      [result.documentId],
    );
    expect(journal!['mapping_version_id'], newDraft);
  });

  group('audit JSON is serializer-built (M4-TECH-02)', () {
    test(
        'posting audit after_json parses and round-trips a hostile '
        'source reference', () async {
      final personId = await createPerson();
      const hostileSource =
          'تراز «دفتری» با "نقل قول" \\ بک‌اسلش\nخط جدید\tتب عربي مرجع';
      final result = await postOk(personId, 'customer', 750000000,
          key: 'audit-json-hostile', source: hostileSource);

      final audit = await db.queryOne(
        "SELECT after_json FROM audit_events WHERE action ="
        " 'opening_balance_posted'",
      );
      expect(audit, isNotNull);
      final decoded =
          jsonDecode(audit!['after_json'] as String) as Map<String, Object?>;
      expect(decoded['document_id'], result.documentId);
      expect(decoded['journal_entry_id'], result.journalEntryId);
      expect(decoded['obligation_id'], result.obligationId);
      expect(decoded['person_id'], personId);
      expect(decoded['role'], 'customer');
      expect(decoded['amount_rial'], 750000000);
      expect(decoded['effective_jy'], postDate.year);
      expect(decoded['effective_jm'], postDate.month);
      expect(decoded['effective_jd'], postDate.day);
      expect(decoded['final_number'], result.finalNumber);
      final activeVersion = await db.queryOne(
        "SELECT id FROM account_mapping_versions WHERE store_id = ?"
        " AND status = 'active'",
        [storeId],
      );
      expect(decoded['mapping_version_id'], activeVersion!['id']);
      // Nothing was stripped or corrupted: the exact input round-trips.
      expect(decoded['source_reference'], hostileSource);
    });

    test(
        'reversal audit before_json/after_json parse and keep the '
        'correction chain', () async {
      final personId = await createPerson();
      final original = await postOk(personId, 'customer', 400000000,
          key: 'audit-json-reversal-source');
      final reversal = await ReverseOpeningBalanceUseCase(
        db,
        input: ReverseOpeningBalanceInput(
          storeId: storeId,
          originalEventId: original.eventId!,
          effectiveDate: PersianDate(1405, 2, 5),
          reason: 'اصلاح با "نقل قول" و \\ بک‌اسلش',
          actorId: 'owner',
          idempotencyKey: 'audit-json-reversal',
        ),
      ).execute();
      expect(reversal.isSuccess, true,
          reason: reversal.isSuccess
              ? ''
              : (reversal as UseCaseFailure<OpeningBalanceResult>)
                  .failure
                  .message);
      final audit = await db.queryOne(
        "SELECT before_json, after_json FROM audit_events WHERE action ="
        " 'opening_balance_reversed'",
      );
      expect(audit, isNotNull);
      final before =
          jsonDecode(audit!['before_json'] as String) as Map<String, Object?>;
      expect(before['opening_event_id'], original.eventId);
      expect(before['amount_rial'], 400000000);
      final after =
          jsonDecode(audit['after_json'] as String) as Map<String, Object?>;
      expect(
        after['reversal_journal_id'],
        (reversal as UseCaseSuccess<OpeningBalanceResult>).value.journalEntryId,
      );
      expect(after['reverses_event_id'], original.eventId);
      expect(after['effective_jy'], 1405);
      expect(after['effective_jm'], 2);
      expect(after['effective_jd'], 5);
    });
  });
}
