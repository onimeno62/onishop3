import 'package:flutter/material.dart' show Key;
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
      'is incomplete',
      (tester) async {
    await pumpShellApp(tester, harness, const PeopleListPage());

    expect(find.byKey(const Key('people-summary')), findsNothing);
    expect(find.byKey(const Key('people-summary-incomplete')), findsOneWidget);
    expect(find.text('دریافتنی از مشتری'), findsNothing);
    expect(find.text('پرداختنی به تأمین‌کننده'), findsNothing);
    expect(find.textContaining('ردیف دفتر قابل انتساب'), findsOneWidget);
  });

  testWidgets(
      'person account suppresses header and running balances but keeps '
      'partial statement rows',
      (tester) async {
    await pumpShellApp(
        tester, harness, PersonAccountPage(personId: personId));

    expect(find.byKey(const Key('person-balance-customer')), findsNothing);
    expect(find.byKey(const Key('person-secondary-customer')), findsNothing);
    expect(find.textContaining('ردیف دفتر قابل انتساب'), findsNWidgets(2));
    expect(find.textContaining('مانده تجمعی'), findsNothing);
    expect(find.text('مانده افتتاحیه'), findsOneWidget);

    await tester.tap(find.text('حساب تأمین‌کننده'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('person-balance-supplier')), findsNothing);
    expect(find.textContaining('مانده تجمعی'), findsNothing);
  });
}
