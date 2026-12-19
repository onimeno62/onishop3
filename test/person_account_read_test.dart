// Module 4 account-page read-side tests (Issue #30 M4-UI-01..05): the §4.4
// invoice view, §4.5 installment view, §4.6 cheque view, §4.7 info tab, the
// §10.7 reconciliation panel and the extended statement filters/drill-down.
// Every fixture is built from the authoritative tables only, mirroring the
// production write shapes (immutable payment_allocations, cheque event
// chains, D-127 transfer chain).
import 'package:flutter_test/flutter_test.dart';

import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/date_time/persian_date.dart';
import 'package:onishop/core/usecase/transactional_usecase.dart';
import 'package:onishop/features/people/data/opening_balance_usecases.dart';
import 'package:onishop/features/people/data/people_repositories.dart';
import 'package:onishop/features/people/data/person_account_repositories.dart';
import 'package:onishop/features/people/data/person_repository.dart';

import 'support/test_db.dart';

void main() {
  late TestDb tmp;
  late OpenedDatabase opened;
  late AppDatabase db;
  late String storeId;
  late String personId;

  setUp(() async {
    tmp = createTempDb(label: 'person-account-read');
    opened = await openBootstrappedApp(tmp);
    db = opened.database;
    storeId = (await db.queryOne('SELECT id FROM stores'))!['id'] as String;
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
    final person = await SavePersonUseCase(db,
        input: SavePersonInput(
          storeId: storeId,
          displayName: 'مشتری حساب',
          roles: const ['customer', 'supplier'],
          today: testToday,
        )).execute();
    personId = (person as UseCaseSuccess<SavePersonResult>).value.personId;
  });

  tearDown(() async {
    await opened.database.close();
    cleanupTempDb(tmp);
  });

  Future<void> insertEvent(
    String id, {
    String type = 'system_adjustment',
    String? documentId,
    String? reversesEventId,
    int jy = 1405,
    int jm = 1,
    int jd = 20,
  }) async {
    await db.exec(
      'INSERT INTO business_events(id, store_id, document_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      ' effective_jd, reverses_event_id, recorded_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, \'h\', ?, ?, ?, ?, 1)',
      [id, storeId, documentId, type, '$id-key', jy, jm, jd, reversesEventId],
    );
  }

  Future<void> insertLedgerEntry(
    String id, {
    required String eventId,
    String? obligationId,
    int debitRial = 0,
    int creditRial = 0,
    int jy = 1405,
    int jm = 1,
    int jd = 20,
  }) async {
    await db.exec(
      'INSERT INTO person_ledger_entries(id, store_id, person_id,'
      ' business_event_id, obligation_id, debit_rial, credit_rial,'
      ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)',
      [
        id,
        storeId,
        personId,
        eventId,
        obligationId,
        debitRial,
        creditRial,
        jy,
        jm,
        jd
      ],
    );
  }

  Future<void> insertDocument(
    String id, {
    String type = 'sale',
    String status = 'finalized',
    String? finalNumber,
    int totalRial = 0,
    String? notes,
    int jy = 1405,
    int jm = 1,
    int jd = 22,
    String? personOverride,
  }) async {
    await db.exec(
      'INSERT INTO documents(id, store_id, document_type, status,'
      ' final_number, document_jy, document_jm, document_jd, person_id,'
      ' total_rial, notes, created_at_utc_us, updated_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, 1)',
      [
        id,
        storeId,
        type,
        status,
        finalNumber,
        jy,
        jm,
        jd,
        personOverride ?? personId,
        totalRial,
        notes,
      ],
    );
  }

  Future<void> insertObligation(
    String id, {
    String kind = 'receivable',
    String direction = 'person_owes_store',
    required int originalRial,
    String status = 'open',
    String? documentId,
    int? dueJy,
    int? dueJm,
    int? dueJd,
  }) async {
    await db.exec(
      'INSERT INTO obligations(id, store_id, person_id, document_id,'
      ' obligation_kind, direction, original_amount_rial, due_jy, due_jm,'
      ' due_jd, status, created_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)',
      [
        id,
        storeId,
        personId,
        documentId,
        kind,
        direction,
        originalRial,
        dueJy,
        dueJm,
        dueJd,
        status
      ],
    );
  }

  /// A draft payment with one cash component and one allocation (the
  /// schema requires allocations to complete while the payment is still
  /// draft, and a cash component requires an active configured cashbox —
  /// the fixture mirrors both rules; read-side tests never need the
  /// confirmed state).
  Future<void> insertPaymentAllocation({
    required String componentId,
    required String allocationId,
    required String obligationId,
    String? installmentId,
    required int amountRial,
    String documentId = 'doc-payment',
  }) async {
    // The payment's document FK needs a real document row (a receipt is
    // the canonical payment carrier document).
    await db.exec(
      'INSERT OR IGNORE INTO documents(id, store_id, document_type, status,'
      ' final_number, document_jy, document_jm, document_jd, person_id,'
      ' total_rial, created_at_utc_us, updated_at_utc_us)'
      " VALUES (?, ?, 'receipt', 'finalized', NULL, 1405, 1, 23, ?, ?, 1, 1)",
      [documentId, storeId, personId, amountRial],
    );
    await db.exec(
      'INSERT OR IGNORE INTO financial_accounts'
      ' (id, store_id, account_code, display_name, account_kind,'
      '  created_at_utc_us, updated_at_utc_us)'
      " VALUES ('fa-cash', ?, 'CASH-READ', 'صندوق آزمون', 'cashbox', 1, 1)",
      [storeId],
    );
    await db.exec(
      'INSERT OR IGNORE INTO cashboxes'
      " (id, store_id, financial_account_id, name, is_default, is_active,"
      "  created_at_utc_us) VALUES ('cashbox-read', ?, 'fa-cash',"
      "  'صندوق آزمون', 1, 1, 1)",
      [storeId],
    );
    await db.exec(
      'INSERT INTO payments'
      ' (id, store_id, document_id, person_id, direction, payment_jy,'
      '  payment_jm, payment_jd, amount_rial, status, idempotency_key,'
      '  payload_hash, created_at_utc_us)'
      " VALUES ('payment-$componentId', ?, ?, ?, 'in', 1405, 1, 23, ?,"
      "  'draft', 'key-$componentId', 'h', 1)",
      [storeId, documentId, personId, amountRial],
    );
    await db.exec(
      'INSERT INTO payment_components'
      ' (id, store_id, payment_id, line_no, instrument_type,'
      '  financial_account_id, amount_rial, status, created_at_utc_us)'
      " VALUES (?, ?, 'payment-$componentId', 1, 'cash', 'fa-cash', ?,"
      "  'confirmed', 1)",
      [componentId, storeId, amountRial],
    );
    await db.exec(
      'INSERT INTO payment_allocations'
      ' (id, store_id, payment_component_id, obligation_id, installment_id,'
      '  amount_rial, allocation_order, created_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, ?, 1, 1)',
      [
        allocationId,
        storeId,
        componentId,
        obligationId,
        installmentId,
        amountRial
      ],
    );
  }

  group('§4.7 person details and period summary', () {
    test('details load contacts, credit limit and the primary phone', () async {
      final result = await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: 'مشتری تماس',
            roles: const ['customer'],
            today: testToday,
            companyName: 'شرکت آزمون',
            nationalId: '0012345678',
            notes: 'یادداشت آزمون',
            creditLimitRial: 5000000,
            defaultSalePriceKind: 'sale_2',
            contacts: const [
              PersonContactInput(
                  contactType: 'phone',
                  contactValue: '02112345678',
                  label: 'دفتر'),
              PersonContactInput(
                  contactType: 'mobile',
                  contactValue: '09121234567',
                  label: 'همراه',
                  isPrimary: true),
              PersonContactInput(
                  contactType: 'address', contactValue: 'تهران، خیابان آزمون'),
            ],
          )).execute();
      final secondId =
          (result as UseCaseSuccess<SavePersonResult>).value.personId;

      final details =
          await PersonAccountDetailsRepository(db).details(storeId, secondId);
      expect(details, isNotNull);
      expect(details!.companyName, 'شرکت آزمون');
      expect(details.nationalId, '0012345678');
      expect(details.notes, 'یادداشت آزمون');
      expect(details.creditLimitRial, 5000000);
      expect(details.defaultSalePriceKind, 'sale_2');
      expect(details.contacts, hasLength(3));
      expect(details.primaryPhone, '09121234567');
    });

    test('a person without contacts has no primary phone', () async {
      final details =
          await PersonAccountDetailsRepository(db).details(storeId, personId);
      expect(details, isNotNull);
      expect(details!.primaryPhone, isNull);
    });

    test('period summary aggregates finalized documents per role context',
        () async {
      await insertDocument('doc-sale-1',
          type: 'sale', totalRial: 300000, finalNumber: '1001');
      await insertDocument('doc-sale-2',
          type: 'sale', totalRial: 200000, finalNumber: '1002');
      await insertDocument('doc-sale-draft',
          type: 'sale', status: 'draft', totalRial: 999999);
      await insertDocument('doc-return',
          type: 'sales_return', totalRial: 50000, finalNumber: '1003');
      await insertDocument('doc-purchase',
          type: 'purchase', totalRial: 777777, finalNumber: '2001');

      final repo = PersonAccountDetailsRepository(db);
      final customer = await repo.periodSummary(
          storeId, personId, PersonStatementContext.customer);
      expect(customer.invoiceCount, 2);
      expect(customer.invoiceTotalRial, 500000);
      expect(customer.returnCount, 1);
      expect(customer.returnTotalRial, 50000);
      final supplier = await repo.periodSummary(
          storeId, personId, PersonStatementContext.supplier);
      expect(supplier.invoiceCount, 1);
      expect(supplier.invoiceTotalRial, 777777);
      expect(supplier.returnCount, 0);

      // Date-bounded period includes the third sale (Esfand 5 is inside
      // the 01/01..02/29 window? No — it is excluded; the bounded window
      // only covers Farvardin and Ordibehesht).
      await insertDocument('doc-sale-3',
          type: 'sale',
          totalRial: 111111,
          jy: 1405,
          jm: 2,
          jd: 5,
          finalNumber: '1004');
      final bounded = await repo.periodSummary(
          storeId, personId, PersonStatementContext.customer,
          fromJy: 1405, fromJm: 1, fromJd: 1, toJy: 1405, toJm: 2, toJd: 29);
      expect(bounded.invoiceCount, 3);
      expect(bounded.invoiceTotalRial, 611111);
    });
  });

  group('§4.1 credit limit usage', () {
    test('fraction comes from the authoritative limit and owed figure',
        () async {
      final event = 'credit-usage-event';
      await insertEvent(event);
      await insertObligation('credit-usage-obligation',
          kind: 'receivable', originalRial: 40000);
      await insertLedgerEntry('credit-usage-ledger',
          eventId: event,
          obligationId: 'credit-usage-obligation',
          debitRial: 40000);
      await db.exec(
        'UPDATE persons SET credit_limit_rial = 100000'
        ' WHERE store_id = ? AND id = ?',
        [storeId, personId],
      );
      final balance = await PersonBalancesRepository(db)
          .forStore(storeId)
          .then((rows) => rows.firstWhere((r) => r.personId == personId));
      final usage = await PersonAccountDetailsRepository(db)
          .creditLimitUsage(storeId, personId, balance: balance);
      expect(usage.applicable, true);
      expect(usage.usedRial, 40000);
      expect(usage.fraction, closeTo(0.4, 0.0001));

      // An incomplete ledger projection must not produce a usage figure.
      await insertEvent('credit-usage-orphan');
      await insertLedgerEntry('credit-usage-orphan-ledger',
          eventId: 'credit-usage-orphan', creditRial: 1);
      final brokenBalance = await PersonBalancesRepository(db)
          .forStore(storeId)
          .then((rows) => rows.firstWhere((r) => r.personId == personId));
      expect(brokenBalance.hasUnclassifiedEntries, true);
      final broken = await PersonAccountDetailsRepository(db)
          .creditLimitUsage(storeId, personId, balance: brokenBalance);
      expect(broken.applicable, false);
    });
  });

  group('§4.2/§4.3 statement filters and drill-down', () {
    test(
        'type, status, date and reference filters scope rows without '
        'touching the running balance or the unclassified count', () async {
      await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: personId,
            role: 'customer',
            amountRial: 500000,
            effectiveDate: PersianDate(1405, 1, 20),
            actorId: 'owner',
            idempotencyKey: 'read-opening',
          )).execute();
      // A synthetic classified ordinary entry with an OPEN obligation and
      // a documented source document.
      await insertDocument('doc-stmt',
          type: 'sale',
          totalRial: 100,
          notes: 'فاکتور فروش آزمون',
          finalNumber: '3001');
      await insertEvent('stmt-ordinary-event',
          type: 'document_finalized', documentId: 'doc-stmt', jd: 22);
      await insertObligation('stmt-ordinary-obligation',
          kind: 'receivable', originalRial: 1000, documentId: 'doc-stmt');
      await insertLedgerEntry('stmt-ordinary-ledger',
          eventId: 'stmt-ordinary-event',
          obligationId: 'stmt-ordinary-obligation',
          debitRial: 1000,
          jd: 22);
      // An unattributable entry keeps the projection incomplete.
      await insertEvent('stmt-orphan-event', jd: 23);
      await insertLedgerEntry('stmt-orphan-ledger',
          eventId: 'stmt-orphan-event', creditRial: 7, jd: 23);

      final repo = PersonStatementRepository(db);
      final all = await repo.statement(storeId, personId,
          context: PersonStatementContext.customer);
      expect(all.rows, hasLength(2));
      expect(all.isComplete, false);
      expect(all.unclassifiedEntryCount, 1);

      // Type filter: only the opening row.
      final openings = await repo.statement(storeId, personId,
          context: PersonStatementContext.customer,
          types: const {'opening_balance'});
      expect(openings.rows, hasLength(1));
      expect(openings.rows.first.isOpeningBalance, true);
      expect(openings.rows.first.runningBalanceRial, 500000);
      // The unclassified count is NEVER filtered away (§8).
      expect(openings.unclassifiedEntryCount, 1);

      // Status filter: BOTH the opening and the ordinary obligation are
      // authoritative 'open' rows.
      final openStatus = await repo.statement(storeId, personId,
          context: PersonStatementContext.customer, statuses: const {'open'});
      expect(openStatus.rows, hasLength(2));
      expect(openStatus.rows.every((r) => r.obligationStatus == 'open'), true);
      // No obligation carries 'settled' in this fixture.
      final settled = await repo.statement(storeId, personId,
          context: PersonStatementContext.customer,
          statuses: const {'settled'});
      expect(settled.rows, isEmpty);

      // Date range: exclude the opening (1405/01/20).
      final dated = await repo.statement(storeId, personId,
          context: PersonStatementContext.customer,
          fromJy: 1405,
          fromJm: 1,
          fromJd: 21);
      expect(dated.rows, hasLength(1));
      expect(dated.rows.first.runningBalanceRial, 501000);

      // Reference search over the final number and the notes.
      final byNumber = await repo.statement(storeId, personId,
          context: PersonStatementContext.customer, searchText: '3001');
      expect(byNumber.rows, hasLength(1));
      final byNote = await repo.statement(storeId, personId,
          context: PersonStatementContext.customer, searchText: 'آزمون');
      expect(byNote.rows, hasLength(1));
      final byNothing = await repo.statement(storeId, personId,
          context: PersonStatementContext.customer, searchText: 'ناهیچجا');
      expect(byNothing.rows, isEmpty);
    });

    test('allocation state and the correction chain are authoritative',
        () async {
      await insertDocument('doc-chain',
          type: 'sale', totalRial: 1000, finalNumber: '4001');
      await insertEvent('chain-finalized',
          type: 'document_finalized', documentId: 'doc-chain', jd: 22);
      await insertObligation('chain-obligation',
          kind: 'receivable', originalRial: 1000, documentId: 'doc-chain');
      await insertLedgerEntry('chain-ledger',
          eventId: 'chain-finalized',
          obligationId: 'chain-obligation',
          debitRial: 1000,
          jd: 22);
      await insertPaymentAllocation(
        componentId: 'chain-component',
        allocationId: 'chain-allocation',
        obligationId: 'chain-obligation',
        amountRial: 400,
      );
      // A later reversal event references the finalized event.
      await insertEvent('chain-reversal',
          type: 'document_reversed',
          jd: 25,
          reversesEventId: 'chain-finalized');
      await insertLedgerEntry('chain-reversal-ledger',
          eventId: 'chain-reversal',
          obligationId: 'chain-obligation',
          creditRial: 1000,
          jd: 25);

      final repo = PersonStatementRepository(db);
      final rows = await repo.statement(storeId, personId,
          context: PersonStatementContext.customer);
      final original =
          rows.rows.firstWhere((r) => r.eventType == 'document_finalized');
      expect(
          original.allocationState, PersonAllocationState.partiallyAllocated);
      expect(original.allocatedRial, 400);
      expect(original.obligationOriginalRial, 1000);
      final reversal =
          rows.rows.firstWhere((r) => r.eventType == 'document_reversed');
      expect(reversal.isReversal, true);
      expect(reversal.reversesEventId, 'chain-finalized');

      final detail = await repo.rowDetail(storeId, personId, original.entryId);
      expect(detail, isNotNull);
      expect(detail!.allocations, hasLength(1));
      expect(detail.allocations.first.amountRial, 400);
      expect(detail.reversedByEvents, hasLength(1));
      expect(detail.reversedByEvents.first.eventId, 'chain-reversal');
      expect(detail.reversedByEvents.first.finalNumber, isNull);

      final reversalDetail =
          await repo.rowDetail(storeId, personId, reversal.entryId);
      expect(reversalDetail, isNotNull);
      expect(reversalDetail!.reversesEvent, isNotNull);
      expect(reversalDetail.reversesEvent!.eventId, 'chain-finalized');
      expect(reversalDetail.reversesEvent!.finalNumber, '4001');

      // Unknown entries return null instead of a fabricated detail.
      expect(await repo.rowDetail(storeId, personId, 'no-such-entry'), isNull);
    });
  });

  group('§4.4/§5.1 invoice view', () {
    test('rows carry allocated/remaining figures and the reversal count',
        () async {
      await insertDocument('doc-inv',
          type: 'sale', totalRial: 1000, finalNumber: '5001');
      await insertObligation('inv-obligation',
          kind: 'receivable',
          originalRial: 1000,
          documentId: 'doc-inv',
          dueJy: 1405,
          dueJm: 3,
          dueJd: 1);
      await insertPaymentAllocation(
        componentId: 'inv-component',
        allocationId: 'inv-allocation',
        obligationId: 'inv-obligation',
        amountRial: 400,
        documentId: 'doc-inv',
      );

      final repo = PersonInvoiceRepository(db);
      final rows =
          await repo.rows(storeId, personId, PersonStatementContext.customer);
      expect(rows, hasLength(1));
      final row = rows.first;
      expect(row.totalRial, 1000);
      expect(row.allocatedRial, 400);
      expect(row.remainingRial, 600);
      expect(row.obligationStatus, 'open');
      expect(row.obligationCount, 1);
      expect(row.dueJy, 1405);
      expect(row.hasReversal, false);
      // Supplier context never shows the customer invoice.
      final supplierRows =
          await repo.rows(storeId, personId, PersonStatementContext.supplier);
      expect(supplierRows, isEmpty);

      // A reversal event linked to the invoice document surfaces (the
      // reverses_event_id FK needs a real original event).
      await insertEvent('inv-original',
          type: 'document_finalized', documentId: 'doc-inv', jd: 22);
      await insertEvent('inv-reversal',
          type: 'document_reversed',
          documentId: 'doc-inv',
          jd: 26,
          reversesEventId: 'inv-original');
      final after =
          await repo.rows(storeId, personId, PersonStatementContext.customer);
      expect(after.first.hasReversal, true);
      expect(after.first.reversalEventCount, 1);

      final detail = await repo.detail(
          storeId, 'doc-inv', PersonStatementContext.customer);
      expect(detail, isNotNull);
      expect(detail!.row.documentId, 'doc-inv');
      expect(detail.obligations, hasLength(1));
      expect(detail.obligations.first.remainingRial, 600);
      expect(detail.payments, hasLength(1));
      expect(detail.payments.first.components, hasLength(1));
      expect(detail.payments.first.components.first.$1, 'cash');
      expect(detail.payments.first.allocations, hasLength(1));
      expect(detail.reversals, hasLength(1));
      // A wrong-context lookup returns null instead of fabricated data.
      expect(
        await repo.detail(storeId, 'doc-inv', PersonStatementContext.supplier),
        isNull,
      );
    });
  });

  group('§4.5 installment view', () {
    test('paid/remaining, overdue derivation, summary and filters', () async {
      await insertObligation('inst-obligation',
          kind: 'installment', originalRial: 2000);
      await db.exec(
        'INSERT INTO installments(id, store_id, obligation_id,'
        ' installment_no, due_jy, due_jm, due_jd, amount_rial,'
        ' created_at_utc_us) VALUES'
        " ('inst-1', ?, 'inst-obligation', 1, 1405, 1, 10, 1000, 1),"
        " ('inst-2', ?, 'inst-obligation', 2, 1405, 3, 10, 1000, 1)",
        [storeId, storeId],
      );
      // A partial payment on the second installment.
      await insertPaymentAllocation(
        componentId: 'inst-component',
        allocationId: 'inst-allocation',
        obligationId: 'inst-obligation',
        installmentId: 'inst-2',
        amountRial: 300,
      );

      final repo = PersonInstallmentsRepository(db);
      final (rows, summary) = await repo.rows(storeId, personId,
          context: PersonStatementContext.customer,
          today: PersianDate(1405, 1, 15));
      expect(rows, hasLength(2));
      final first = rows.firstWhere((r) => r.installmentId == 'inst-1');
      final second = rows.firstWhere((r) => r.installmentId == 'inst-2');
      expect(first.status, PersonInstallmentStatus.overdue);
      expect(first.paidRial, 0);
      expect(first.remainingRial, 1000);
      expect(second.status, PersonInstallmentStatus.partial);
      expect(second.paidRial, 300);
      expect(second.remainingRial, 700);
      expect(summary.openCount, 2);
      expect(summary.openRemainingRial, 1700);
      expect(summary.overdueCount, 1);
      expect(summary.overdueRemainingRial, 1000);
      expect(summary.paidCount, 0);

      // Status filter.
      final overdueOnly = await repo.rows(storeId, personId,
          context: PersonStatementContext.customer,
          today: PersianDate(1405, 1, 15),
          status: PersonInstallmentStatus.overdue);
      expect(overdueOnly.$1, hasLength(1));
      expect(overdueOnly.$1.first.installmentId, 'inst-1');

      // Due-date range filter.
      final ranged = await repo.rows(storeId, personId,
          context: PersonStatementContext.customer,
          today: PersianDate(1405, 1, 15),
          dueFromJy: 1405,
          dueFromJm: 3,
          dueFromJd: 1);
      expect(ranged.$1, hasLength(1));
      expect(ranged.$1.first.installmentId, 'inst-2');

      // Paying an installment off moves it to paid and the paid summary.
      await insertPaymentAllocation(
        componentId: 'inst-component-2',
        allocationId: 'inst-allocation-2',
        obligationId: 'inst-obligation',
        installmentId: 'inst-1',
        amountRial: 1000,
      );
      final (paidRows, paidSummary) = await repo.rows(storeId, personId,
          context: PersonStatementContext.customer,
          today: PersianDate(1405, 1, 15));
      expect(paidRows.firstWhere((r) => r.installmentId == 'inst-1').status,
          PersonInstallmentStatus.paid);
      expect(paidSummary.paidCount, 1);
      expect(paidSummary.paidTotalRial, 1000);
      expect(paidSummary.overdueCount, 0);

      // The supplier context has no installment projection by definition.
      final supplier = await repo.rows(storeId, personId,
          context: PersonStatementContext.supplier,
          today: PersianDate(1405, 1, 15));
      expect(supplier.$1, isEmpty);
      expect(supplier.$2.openCount, 0);

      // A reversed obligation never turns overdue retroactively.
      await insertObligation('inst-reversed',
          kind: 'installment', originalRial: 500, status: 'reversed');
      await db.exec(
        'INSERT INTO installments(id, store_id, obligation_id,'
        ' installment_no, due_jy, due_jm, due_jd, amount_rial,'
        " created_at_utc_us) VALUES ('inst-3', ?, 'inst-reversed', 1,"
        ' 1405, 1, 5, 500, 1)',
        [storeId],
      );
      final (withReversed, reversedSummary) = await repo.rows(storeId, personId,
          context: PersonStatementContext.customer,
          today: PersianDate(1405, 1, 15));
      expect(withReversed.firstWhere((r) => r.installmentId == 'inst-3').status,
          isNot(PersonInstallmentStatus.overdue));
      expect(reversedSummary.openCount, 1); // only inst-2 remains open
    });
  });

  group('§4.6 cheque view', () {
    Future<void> insertCheque(
      String id, {
      required String direction,
      required String chequeNumber,
      required int amountRial,
      String status = 'pending',
      String? sourceComponentId,
      int dueJd = 20,
      String? personOverride,
    }) async {
      await db.exec(
        'INSERT INTO cheques(id, store_id, direction, person_id,'
        ' source_payment_component_id, cheque_number, bank_name,'
        ' amount_rial, due_jy, due_jm, due_jd, status, created_at_utc_us)'
        " VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1405, 2, ?, ?, 1)",
        [
          id,
          storeId,
          direction,
          personOverride ?? personId,
          sourceComponentId,
          chequeNumber,
          'بانک آزمون',
          amountRial,
          dueJd,
          status,
        ],
      );
    }

    test('direction separation, pending summary and related document',
        () async {
      await insertDocument('doc-cheque', type: 'sale', finalNumber: '6001');
      await insertObligation('cheque-obligation',
          kind: 'receivable', originalRial: 800);
      // A received cheque coming from a payment on the invoice document:
      // draft payment + component first, then the cheque record (whose
      // source component links back), then the component's cheque_id
      // update — the order the schema guards require.
      await insertPaymentAllocation(
        componentId: 'cheque-component',
        allocationId: 'cheque-allocation',
        obligationId: 'cheque-obligation',
        amountRial: 800,
        documentId: 'doc-cheque',
      );
      await insertCheque('chq-recv',
          direction: 'received',
          chequeNumber: 'R-100',
          amountRial: 800,
          sourceComponentId: 'cheque-component');
      // Migration 0008 order: mark the instrument, add the explicit
      // FK-backed link row, then set the component's cheque_id.
      await db.exec(
        "UPDATE payment_components SET instrument_type = 'cheque'"
        " WHERE id = 'cheque-component'",
      );
      await db.exec(
        'INSERT INTO payment_component_cheque_links'
        ' (id, store_id, payment_component_id, cheque_id, created_at_utc_us)'
        " VALUES ('link-recv', ?, 'cheque-component', 'chq-recv', 1)",
        [storeId],
      );
      await db.exec(
        "UPDATE payment_components SET cheque_id = 'chq-recv'"
        " WHERE id = 'cheque-component'",
      );
      // An issued cheque and an already-collected one stay out of the
      // pending-collection summary.
      await insertCheque('chq-issued',
          direction: 'issued', chequeNumber: 'I-200', amountRial: 500);
      await insertCheque('chq-collected',
          direction: 'received',
          chequeNumber: 'R-300',
          amountRial: 250,
          status: 'collected');

      final repo = PersonChequesRepository(db);
      final rows = await repo.rows(storeId, personId);
      expect(rows, hasLength(3));
      final received = rows.firstWhere((r) => r.chequeId == 'chq-recv');
      expect(received.isPendingCollection, true);
      expect(received.bankName, 'بانک آزمون');
      expect(received.documentNumber, '6001');
      expect(received.paymentId, 'payment-cheque-component');
      expect(received.currentHolderLabel, 'فروشگاه');
      final issued = rows.firstWhere((r) => r.chequeId == 'chq-issued');
      expect(issued.isPendingCollection, false);
      expect(issued.currentHolderLabel, 'مشتری حساب');
      final collected = rows.firstWhere((r) => r.chequeId == 'chq-collected');
      expect(collected.isPendingCollection, false);
      expect(collected.isCollected, true);

      final (count, total) =
          await repo.pendingCollectionSummary(storeId, personId);
      expect(count, 1);
      expect(total, 800);
    });

    test('history, transfer chain and the current holder', () async {
      await insertCheque('chq-chain',
          direction: 'received', chequeNumber: 'R-400', amountRial: 900);
      // The transfer's audit envelope must be a cheque_status_changed
      // event whose effective date and actor match the transfer row
      // (migration 0018 guard).
      await db.exec(
        'INSERT INTO business_events(id, store_id, event_type,'
        ' idempotency_key, payload_hash, effective_jy, effective_jm,'
        ' effective_jd, actor_id, recorded_at_utc_us)'
        " VALUES ('chq-transfer-event', ?, 'cheque_status_changed',"
        " 'chq-transfer-key', 'h', 1405, 2, 12, 'owner', 1)",
        [storeId],
      );
      await insertEvent('chq-created-event',
          type: 'cheque_status_changed', jd: 10);
      // The D-127 chain target must be a different person (schema CHECK)
      // and exist before the transfer row (FK + name lookup).
      await db.exec(
        'INSERT INTO persons(id, store_id, display_name,'
        ' created_at_utc_us, updated_at_utc_us)'
        " VALUES ('holder-target', ?, 'شخص منتقل', 1, 1)",
        [storeId],
      );
      await db.exec(
        'INSERT INTO cheque_events(id, store_id, cheque_id,'
        ' business_event_id, event_type, event_jy, event_jm, event_jd,'
        " reason, created_at_utc_us) VALUES"
        " ('ce-created', ?, 'chq-chain', 'chq-created-event', 'created',"
        "  1405, 2, 10, 'ثبت اولیه', 1),"
        " ('ce-deposited', ?, 'chq-chain', 'chq-created-event', 'deposited',"
        '  1405, 2, 11, NULL, 2)',
        [storeId, storeId],
      );
      await db.exec(
        'INSERT INTO cheque_transfer_events(id, store_id, cheque_id,'
        ' business_event_id, transfer_sequence, transfer_type,'
        ' from_holder_person_id, to_holder_person_id, transfer_jy,'
        ' transfer_jm, transfer_jd, amount_rial, actor_id,'
        " created_at_utc_us) VALUES ('ct-1', ?, 'chq-chain',"
        " 'chq-transfer-event', 1, 'transfer', ?, 'holder-target', 1405, 2,"
        " 12, 900, 'owner', 1)",
        [storeId, personId],
      );

      final repo = PersonChequesRepository(db);
      final rows = await repo.rows(storeId, personId);
      final row = rows.firstWhere((r) => r.chequeId == 'chq-chain');
      expect(row.transferCount, 1);
      expect(row.lastTransferJy, 1405);
      expect(row.lastTransferJd, 12);
      expect(row.currentHolderLabel, 'شخص منتقل');
      expect(row.eventCount, 2);

      final history = await repo.history(storeId, 'chq-chain');
      expect(history, hasLength(2));
      expect(history.first.eventType, 'created');
      expect(history.first.reason, 'ثبت اولیه');
      expect(history.last.eventType, 'deposited');

      final transfers = await repo.transfers(storeId, 'chq-chain');
      expect(transfers, hasLength(1));
      expect(transfers.first.fromHolderLabel, 'مشتری حساب');
      expect(transfers.first.toHolderLabel, 'شخص منتقل');
      final updatedRows = await repo.rows(storeId, personId);
      expect(
          updatedRows
              .firstWhere((r) => r.chequeId == 'chq-chain')
              .currentHolderLabel,
          'شخص منتقل');
    });
  });

  group('§10.7 reconciliation panel', () {
    test('figures reconcile from the authoritative sources', () async {
      await insertDocument('doc-recon',
          type: 'sale', totalRial: 1000, finalNumber: '7001');
      await insertObligation('recon-obligation',
          kind: 'receivable', originalRial: 1000, documentId: 'doc-recon');
      await insertEvent('recon-event',
          type: 'document_finalized', documentId: 'doc-recon');
      await insertLedgerEntry('recon-ledger',
          eventId: 'recon-event',
          obligationId: 'recon-obligation',
          debitRial: 1000);
      await insertPaymentAllocation(
        componentId: 'recon-component',
        allocationId: 'recon-allocation',
        obligationId: 'recon-obligation',
        amountRial: 400,
      );
      await db.exec(
        'INSERT INTO cheques(id, store_id, direction, person_id,'
        ' cheque_number, bank_name, amount_rial, due_jy, due_jm, due_jd,'
        " status, created_at_utc_us) VALUES ('chq-recon', ?, 'received',"
        " ?, 'R-900', 'بانک آزمون', 600, 1405, 2, 20, 'pending', 1)",
        [storeId, personId],
      );
      // The distinct approved classification: a customer credit row.
      await insertEvent('recon-credit-event');
      await insertObligation('recon-credit-obligation',
          kind: 'person_credit',
          direction: 'store_owes_person',
          originalRial: 0);
      await insertLedgerEntry('recon-credit-ledger',
          eventId: 'recon-credit-event',
          obligationId: 'recon-credit-obligation',
          creditRial: 150);

      final balance = await PersonBalancesRepository(db)
          .forStore(storeId)
          .then((rows) => rows.firstWhere((r) => r.personId == personId));
      final summary = await PersonReconciliationRepository(db).summary(
          storeId, personId, PersonStatementContext.customer,
          balance: balance);
      expect(summary.isComplete, true);
      expect(summary.invoiceCount, 1);
      expect(summary.invoiceTotalRial, 1000);
      expect(summary.allocatedRial, 400);
      // The ledger outstanding is the authoritative receivable (debit 1000
      // minus credit 0): the fixture's payment is still draft, so no
      // settlement ledger rows exist yet and allocations alone do not
      // reduce the receivable.
      expect(summary.outstandingRial, 1000);
      expect(summary.creditOrAdvanceRial, 150);
      expect(summary.overpaymentRial, 0);
      expect(summary.pendingChequeCount, 1);
      expect(summary.pendingChequeTotalRial, 600);

      // Incomplete ledger data suppresses the panel figures.
      await insertEvent('recon-orphan');
      await insertLedgerEntry('recon-orphan-ledger',
          eventId: 'recon-orphan', creditRial: 5);
      final brokenBalance = await PersonBalancesRepository(db)
          .forStore(storeId)
          .then((rows) => rows.firstWhere((r) => r.personId == personId));
      final broken = await PersonReconciliationRepository(db).summary(
          storeId, personId, PersonStatementContext.customer,
          balance: brokenBalance);
      expect(broken.isComplete, false);
      expect(broken.outstandingRial, 0);
      expect(broken.creditOrAdvanceRial, 0);
    });
  });
}
