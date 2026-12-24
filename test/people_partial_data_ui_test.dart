import 'package:flutter/material.dart' show Key;
import 'package:flutter/widgets.dart' show Text;
import 'package:flutter_test/flutter_test.dart';

import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/date_time/persian_date.dart';
import 'package:onishop/core/usecase/transactional_usecase.dart';
import 'package:onishop/features/people/data/opening_balance_usecases.dart';
import 'package:onishop/features/people/data/person_repository.dart';
import 'package:onishop/features/people/people_list_page.dart';
import 'package:onishop/features/people/person_account_page.dart';

import 'support/shell_harness.dart';
import 'support/test_db.dart' show testToday;

void main() {
  late ShellHarness harness;
  late String storeId;
  late String personId;

  Future<void> addClassifiedEntry(
    String eventKey,
    String obligationKind,
    String direction, {
    int debitRial = 0,
    int creditRial = 0,
  }) async {
    await harness.db.exec(
      'INSERT INTO business_events(id, store_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      ' effective_jd, recorded_at_utc_us)'
      " VALUES (?, ?, 'system_adjustment', ?, 'h', 1405, 1, 21, 1)",
      ['$eventKey-event', storeId, '$eventKey-key'],
    );
    await harness.db.exec(
      'INSERT INTO obligations(id, store_id, person_id, obligation_kind,'
      ' direction, original_amount_rial, status, created_at_utc_us)'
      " VALUES (?, ?, ?, ?, ?, 0, 'open', 1)",
      ['$eventKey-obligation', storeId, personId, obligationKind, direction],
    );
    await harness.db.exec(
      'INSERT INTO person_ledger_entries(id, store_id, person_id,'
      ' business_event_id, obligation_id, debit_rial, credit_rial,'
      ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, 1405, 1, 21, 1)',
      [
        '$eventKey-ledger',
        storeId,
        personId,
        '$eventKey-event',
        '$eventKey-obligation',
        debitRial,
        creditRial,
      ],
    );
  }

  setUp(() async {
    harness = await ShellHarness.create();
    storeId = harness.settings.storeId;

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
          displayName: 'حساب ناقص آزمون',
          roles: const ['customer', 'supplier'],
          today: testToday,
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
          idempotencyKey: 'partial-ui-opening',
        )).execute();

    await addClassifiedEntry(
      'partial-ui-credit',
      'person_credit',
      'store_owes_person',
      creditRial: 20000,
    );
    await addClassifiedEntry(
      'partial-ui-customer-overpayment',
      'overpayment_pending',
      'store_owes_person',
      creditRial: 10000,
    );
    await addClassifiedEntry(
      'partial-ui-payable',
      'payable',
      'store_owes_person',
      creditRial: 50000,
    );
    await addClassifiedEntry(
      'partial-ui-advance',
      'supplier_advance',
      'person_owes_store',
      debitRial: 30000,
    );
    await addClassifiedEntry(
      'partial-ui-supplier-overpayment',
      'overpayment_pending',
      'person_owes_store',
      debitRial: 15000,
    );

    // Deliberately unattributable legacy/corrupt ledger row. The UI must
    // preserve accessible rows but suppress all authoritative totals.
    await harness.db.exec(
      'INSERT INTO business_events(id, store_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      ' effective_jd, recorded_at_utc_us)'
      " VALUES ('partial-ui-event', ?, 'system_adjustment',"
      " 'partial-ui-key', 'h', 1405, 1, 21, 1)",
      [storeId],
    );
    await harness.db.exec(
      'INSERT INTO person_ledger_entries(id, store_id, person_id,'
      ' business_event_id, obligation_id, debit_rial, credit_rial,'
      ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
      " VALUES ('partial-ui-ledger', ?, ?, 'partial-ui-event',"
      ' NULL, 0, 90000, 1405, 1, 21, 1)',
      [storeId, personId],
    );
  });

  tearDown(() async {
    await harness.dispose();
  });

  testWidgets(
      'people list suppresses summary and role balances when ledger data '
      'is incomplete', (tester) async {
    await pumpShellApp(tester, harness, const PeopleListPage());

    expect(find.byKey(const Key('people-summary')), findsNothing);
    expect(find.byKey(const Key('people-summary-incomplete')), findsOneWidget);
    final incompleteRow = find.byKey(Key('person-row-$personId'));
    expect(incompleteRow, findsOneWidget);
    expect(
        find.descendant(
            of: incompleteRow, matching: find.text('دریافتنی از مشتری')),
        findsNothing);
    expect(
        find.descendant(of: incompleteRow, matching: find.text('اعتبار مشتری')),
        findsNothing);
    expect(
        find.descendant(
            of: incompleteRow,
            matching: find.textContaining('اضافه‌دریافت مستقل')),
        findsNothing);
    expect(
        find.descendant(
            of: incompleteRow, matching: find.text('پرداختنی به تأمین‌کننده')),
        findsNothing);
    expect(
        find.descendant(
            of: incompleteRow,
            matching: find.textContaining('پیش‌پرداخت تأمین‌کننده')),
        findsNothing);
    expect(
        find.descendant(
            of: incompleteRow,
            matching: find.textContaining('اضافه‌پرداخت مستقل')),
        findsNothing);
    expect(find.textContaining('ردیف دفتر قابل انتساب'), findsOneWidget);
  });

  testWidgets(
      'person account suppresses header and running balances but keeps '
      'partial statement rows', (tester) async {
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

    expect(
      find.byKey(const Key('person-header')),
      findsOneWidget,
      reason:
          'Rendered text: ${tester.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? '').join(' | ')}',
    );
    expect(find.byKey(const Key('person-balance-customer')), findsNothing);
    expect(find.byKey(const Key('person-secondary-customer')), findsNothing);
    expect(find.textContaining('اعتبار مشتری'), findsNothing);
    expect(find.textContaining('اضافه‌دریافت مستقل'), findsNothing);
    expect(
        find.byKey(const Key('person-unclassified-warning')), findsOneWidget);
    expect(
        find.byKey(const Key('statement-unclassified-banner')), findsOneWidget);
    expect(find.textContaining('مانده تجمعی'), findsNothing);
    expect(find.text('مانده افتتاحیه'), findsOneWidget);

    await tester.tap(find.text('حساب تأمین‌کننده'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('person-balance-supplier')), findsNothing);
    expect(find.textContaining('پیش‌پرداخت تأمین‌کننده'), findsNothing);
    expect(find.textContaining('اضافه‌پرداخت مستقل'), findsNothing);
    expect(find.textContaining('مانده تجمعی'), findsNothing);
  });
}
