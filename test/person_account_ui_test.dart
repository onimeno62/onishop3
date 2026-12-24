// Widget tests for the completed Module 4 account-page surfaces
// (Issue #30 M4-UI-01..05): the reconciliation panel, statement filters and
// drill-down, the invoice/installment/cheque views, the info tab and the
// §4.2 compact-on-scroll header. Partial-data suppression, dual-role
// context separation and the module-off rules keep their existing coverage
// in people_partial_data_ui_test.dart and people_repository_test.dart.
import 'package:flutter/material.dart' show Key;
import 'package:flutter/widgets.dart' show Text;
import 'package:flutter_test/flutter_test.dart';

import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/date_time/persian_date.dart';
import 'package:onishop/core/usecase/transactional_usecase.dart';
import 'package:onishop/features/people/data/opening_balance_usecases.dart';
import 'package:onishop/features/people/data/person_repository.dart';
import 'package:onishop/features/people/person_account_page.dart';

import 'support/shell_harness.dart';
import 'support/test_db.dart' show testToday;

void main() {
  late ShellHarness harness;
  late String storeId;
  late String personId;

  Future<void> enableModules() async {
    await harness.db.exec(
      'UPDATE store_modules SET is_enabled = 1'
      " WHERE module_id IN ('module-cheques','module-installments')"
      ' AND store_id = ?',
      [storeId],
    );
  }

  /// Finalized invoice with an open receivable obligation.
  Future<void> addInvoice({
    required String documentId,
    required String number,
    required int totalRial,
    required int obligationRial,
  }) async {
    await harness.db.exec(
      'INSERT INTO documents(id, store_id, document_type, status,'
      ' final_number, document_jy, document_jm, document_jd, person_id,'
      ' total_rial, created_at_utc_us, updated_at_utc_us)'
      " VALUES (?, ?, 'sale', 'finalized', ?, 1405, 1, 22, ?, ?, 1, 1)",
      [documentId, storeId, number, personId, totalRial],
    );
    await harness.db.exec(
      'INSERT INTO obligations(id, store_id, person_id, document_id,'
      ' obligation_kind, direction, original_amount_rial, status,'
      " created_at_utc_us) VALUES (?, ?, ?, ?, 'receivable',"
      " 'person_owes_store', ?, 'open', 1)",
      ['$documentId-obligation', storeId, personId, documentId, obligationRial],
    );
    await harness.db.exec(
      'INSERT INTO business_events(id, store_id, document_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      " effective_jd, recorded_at_utc_us) VALUES (?, ?, ?,"
      " 'document_finalized', ?, 'h', 1405, 1, 22, 1)",
      ['$documentId-event', storeId, documentId, '$documentId-key'],
    );
    await harness.db.exec(
      'INSERT INTO person_ledger_entries(id, store_id, person_id,'
      ' business_event_id, obligation_id, debit_rial, credit_rial,'
      ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, ?, 0, 1405, 1, 22, 1)',
      [
        '$documentId-ledger',
        storeId,
        personId,
        '$documentId-event',
        '$documentId-obligation',
        obligationRial
      ],
    );
  }

  /// An installment plan with one overdue and one future installment.
  Future<void> addInstallments() async {
    await harness.db.exec(
      'INSERT INTO obligations(id, store_id, person_id, obligation_kind,'
      ' direction, original_amount_rial, status, created_at_utc_us)'
      " VALUES ('ui-inst-obligation', ?, ?, 'installment',"
      " 'person_owes_store', 2000, 'open', 1)",
      [storeId, personId],
    );
    await harness.db.exec(
      'INSERT INTO installments(id, store_id, obligation_id, installment_no,'
      ' due_jy, due_jm, due_jd, amount_rial, created_at_utc_us) VALUES'
      " ('ui-inst-1', ?, 'ui-inst-obligation', 1, 1405, 1, 5, 1000, 1),"
      " ('ui-inst-2', ?, 'ui-inst-obligation', 2, 1405, 4, 5, 1000, 1)",
      [storeId, storeId],
    );
    await harness.db.exec(
      'INSERT INTO business_events(id, store_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      " effective_jd, recorded_at_utc_us) VALUES ('ui-inst-event', ?,"
      " 'system_adjustment', 'ui-inst-key', 'h', 1405, 1, 15, 1)",
      [storeId],
    );
    await harness.db.exec(
      'INSERT INTO person_ledger_entries(id, store_id, person_id,'
      ' business_event_id, obligation_id, debit_rial, credit_rial,'
      ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
      " VALUES ('ui-inst-ledger', ?, ?, 'ui-inst-event',"
      " 'ui-inst-obligation', 2000, 0, 1405, 1, 15, 1)",
      [storeId, personId],
    );
  }

  /// One pending received cheque.
  Future<void> addCheque() async {
    await harness.db.exec(
      'INSERT INTO cheques(id, store_id, direction, person_id,'
      ' cheque_number, bank_name, amount_rial, due_jy, due_jm, due_jd,'
      " status, created_at_utc_us) VALUES ('ui-chq', ?, 'received', ?,"
      " 'UI-100', 'بانک آزمون', 600, 1405, 2, 20, 'pending', 1)",
      [storeId, personId],
    );
    await harness.db.exec(
      'INSERT INTO business_events(id, store_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      " effective_jd, recorded_at_utc_us) VALUES ('ui-chq-event', ?,"
      " 'cheque_status_changed', 'ui-chq-key', 'h', 1405, 1, 5, 1)",
      [storeId],
    );
    await harness.db.exec(
      'INSERT INTO cheque_events(id, store_id, cheque_id,'
      ' business_event_id, event_type, event_jy, event_jm, event_jd,'
      " created_at_utc_us) VALUES ('ui-chq-ce', ?, 'ui-chq',"
      " 'ui-chq-event', 'created', 1405, 1, 5, 1)",
      [storeId],
    );
  }

  setUp(() async {
    harness = await ShellHarness.create();
    storeId = harness.settings.storeId;
    await enableModules();
    final mapping = await harness.db.queryOne(
      'SELECT id FROM account_mapping_versions WHERE store_id = ?'
      ' ORDER BY version_no DESC LIMIT 1',
      [storeId],
    );
    await MappingActivationService(harness.db).activate(
      storeId: storeId,
      mappingVersionId: mapping!['id'] as String,
      approvedByActorId: 'owner',
      today: DateTime.utc(2026, 12, 18),
    );
    final person = await SavePersonUseCase(harness.db,
        input: SavePersonInput(
          storeId: storeId,
          displayName: 'مشتری رابط',
          roles: const ['customer'],
          today: testToday,
          creditLimitRial: 500000,
          contacts: const [
            PersonContactInput(
                contactType: 'mobile',
                contactValue: '09120000000',
                isPrimary: true),
          ],
        )).execute();
    personId = (person as UseCaseSuccess<SavePersonResult>).value.personId;
    await PostOpeningBalanceUseCase(harness.db,
        input: PostOpeningBalanceInput(
          storeId: storeId,
          personId: personId,
          role: 'customer',
          amountRial: 125000,
          effectiveDate: PersianDate(1405, 1, 20),
          actorId: 'owner',
          idempotencyKey: 'ui-opening',
        )).execute();
    await addInvoice(
      documentId: 'ui-doc',
      number: '9001',
      totalRial: 1000,
      obligationRial: 1000,
    );
    await addInstallments();
    await addCheque();
  });

  tearDown(() async {
    await harness.dispose();
  });

  Future<void> openAccount(WidgetTester tester) async {
    await pumpShellApp(tester, harness, PersonAccountPage(personId: personId));
    for (var attempt = 0;
        attempt < 10 &&
            find.byKey(const Key('person-header')).evaluate().isEmpty;
        attempt++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
    }
  }

  /// Brings an off-viewport list item into view (the tab lists are lazy).
  /// Drags the list widget directly: the list children contain TextFields
  /// whose internal Scrollables would defeat a descendant-finder approach.
  Future<void> ensureVisible(
    WidgetTester tester,
    Finder finder,
    Key listKey,
  ) async {
    for (var i = 0; i < 12 && finder.evaluate().isEmpty; i++) {
      await tester.drag(find.byKey(listKey), const Offset(0, -120));
      await tester.pumpAndSettle();
    }
    if (finder.evaluate().isNotEmpty) {
      // Fully reveal the target: a half-clipped row would eat the tap.
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
    }
  }

  testWidgets('complete data renders the approved surfaces end to end',
      (tester) async {
    await openAccount(tester);

    // §4.1 header: name, phone, role balance and the credit-limit bar.
    expect(find.byKey(const Key('person-header')), findsOneWidget);
    expect(find.byKey(const Key('person-phone')), findsOneWidget);
    expect(find.text('09120000000'), findsOneWidget);
    expect(find.byKey(const Key('person-balance-customer')), findsOneWidget);
    expect(find.byKey(const Key('person-credit-bar')), findsOneWidget);
    // §10.7 reconciliation panel with authoritative figures.
    expect(
        find.byKey(const Key('person-reconciliation-panel')), findsOneWidget);
    expect(find.textContaining('چک‌های در انتظار وصول'), findsOneWidget);

    // §4.3 statement: the opening row and the invoice row with the
    // domain-supplied running balances (below the filter block — scroll).
    final openingRow = find.text('مانده افتتاحیه');
    await ensureVisible(tester, openingRow, const Key('statement-list'));
    expect(openingRow, findsOneWidget);
    expect(find.textContaining('مانده تجمعی'), findsWidgets);

    // §4.4 invoice card with allocated/remaining figures.
    await tester.tap(find.text('فاکتورها'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invoice-row-0')), findsOneWidget);
    expect(find.textContaining('تخصیص‌شده'), findsOneWidget);
    expect(find.textContaining('مانده فاکتور'), findsOneWidget);
    expect(find.textContaining('فاکتور فروش'), findsOneWidget);

    // §4.5 installment summary and rows with paid/remaining/status.
    await tester.tap(find.text('اقساط'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('installment-summary')), findsOneWidget);
    expect(find.textContaining('عقب‌افتاده'), findsWidgets);
    final installmentRow = find.byKey(const Key('installment-row-0'));
    await ensureVisible(tester, installmentRow, const Key('installments-list'));
    expect(installmentRow, findsOneWidget);
    expect(find.textContaining('پرداخت‌شده'), findsWidgets);
    expect(find.textContaining('مانده'), findsWidgets);

    // §4.6 cheques: direction sections, pending summary, bank and status.
    await tester.tap(find.text('چک‌ها'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cheque-pending-summary')), findsOneWidget);
    expect(find.text('چک‌های دریافتی'), findsOneWidget);
    expect(find.text('چک‌های پرداختی'), findsOneWidget);
    expect(find.byKey(const Key('cheque-row-received-0')), findsOneWidget);
    expect(find.textContaining('بانک آزمون'), findsOneWidget);

    // §4.7 info: contacts, credit limit, archived status, period summary.
    await tester.tap(find.text('اطلاعات'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('info-contacts')), findsOneWidget);
    expect(find.byKey(const Key('info-credit')), findsOneWidget);
    final periodCard = find.byKey(const Key('info-period-summary'));
    await ensureVisible(tester, periodCard, const Key('profile-list'));
    expect(periodCard, findsOneWidget);
    expect(find.textContaining('فروش'), findsWidgets);
    final openingNote = find.byKey(const Key('profile-opening-note'));
    await ensureVisible(tester, openingNote, const Key('profile-list'));
    expect(openingNote, findsOneWidget);
  });

  testWidgets(
      'the header collapses compact while the content is scrolled '
      'and keeps name, balance and direction', (tester) async {
    await openAccount(tester);
    expect(find.byKey(const Key('person-header-compact')), findsNothing);

    // The statement list holds the cards below the filter block; scrolling
    // it collapses the header (§4.2).
    final firstRow = find.byKey(const Key('statement-row-0'));
    await ensureVisible(tester, firstRow, const Key('statement-list'));
    await tester.drag(firstRow, const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('person-header-compact')), findsOneWidget);
    // The AppBar title also shows the name; the compact bar keeps its own.
    expect(
      find.descendant(
        of: find.byKey(const Key('person-header-compact')),
        matching: find.text('مشتری رابط'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('person-balance-customer')), findsOneWidget);

    // Scrolling back to the top restores the open header.
    for (var i = 0;
        i < 6 &&
            find
                .byKey(const Key('person-header-compact'))
                .evaluate()
                .isNotEmpty;
        i++) {
      await tester.drag(firstRow, const Offset(0, 300));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('person-header-compact')), findsNothing);
  });

  testWidgets(
      'statement filters scope the rows and the card opens the '
      'authoritative detail sheet', (tester) async {
    await openAccount(tester);

    // Type filter: only the opening row remains.
    await tester.tap(find.text('افتتاحیه'));
    await tester.pumpAndSettle();
    final openingRow = find.text('مانده افتتاحیه');
    await ensureVisible(tester, openingRow, const Key('statement-list'));
    expect(openingRow, findsOneWidget);
    expect(find.text('سند'), findsNothing);
    // The running balance of the row stays the context total, unchanged.
    expect(find.textContaining('مانده تجمعی'), findsOneWidget);

    // Clear the filters and open the invoice row's detail sheet.
    await tester.tap(find.byKey(const Key('statement-filter-clear')));
    await tester.pumpAndSettle();
    final invoiceCard = find.byKey(const Key('statement-row-1'));
    await ensureVisible(tester, invoiceCard, const Key('statement-list'));
    await tester.tap(invoiceCard);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('statement-detail-sheet')), findsOneWidget);
    expect(find.text('جزئیات تراکنش'), findsOneWidget);
    expect(find.textContaining('نوع سند'), findsOneWidget);
    expect(find.textContaining('وضعیت تخصیص'), findsOneWidget);
    // The close button sits at the sheet bottom — scroll the sheet first.
    await tester.drag(
        find.byKey(const Key('statement-detail-sheet')), const Offset(0, -800));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('statement-detail-sheet')), findsNothing);
  });

  testWidgets(
      'invoice and cheque drill-downs expose the authoritative '
      'details', (tester) async {
    await openAccount(tester);

    await tester.tap(find.text('فاکتورها'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('invoice-row-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invoice-detail-sheet')), findsOneWidget);
    expect(find.textContaining('تعهدها'), findsOneWidget);
    expect(find.textContaining('پرداخت‌های مرتبط'), findsOneWidget);
    // The close button sits at the sheet bottom — scroll the sheet first.
    await tester.drag(
        find.byKey(const Key('invoice-detail-sheet')), const Offset(0, -800));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('چک‌ها'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cheque-row-received-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cheque-detail-sheet')), findsOneWidget);
    expect(find.textContaining('دارنده/محل فعلی'), findsOneWidget);
    expect(find.textContaining('تاریخچه وضعیت'), findsOneWidget);
    await tester.drag(
        find.byKey(const Key('cheque-detail-sheet')), const Offset(0, -800));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();
  });

  testWidgets('module-off states stay explicit for installments and cheques',
      (tester) async {
    await harness.db.exec(
      'UPDATE store_modules SET is_enabled = 0'
      " WHERE module_id IN ('module-cheques','module-installments')"
      ' AND store_id = ?',
      [storeId],
    );
    await openAccount(tester);
    await tester.tap(find.text('اقساط'));
    await tester.pumpAndSettle();
    expect(find.text('ماژول اقساط خاموش است'), findsOneWidget);
    await tester.tap(find.text('چک‌ها'));
    await tester.pumpAndSettle();
    expect(find.text('ماژول چک خاموش است'), findsOneWidget);
  });

  testWidgets('a missing person shows the explicit error state',
      (tester) async {
    await pumpShellApp(
        tester, harness, PersonAccountPage(personId: 'no-such-person'));
    await tester.pumpAndSettle();
    expect(find.text('بارگذاری حساب ناموفق بود'), findsOneWidget);
    final rendered = tester
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data ?? '')
        .join(' | ');
    expect(rendered, isNot(contains('مشتری رابط')));
  });
}
