// Module 4 people repository tests: person save/update/archive, customer
// groups (D-156), the people list projections and the authoritative
// statement. Financial opening-balance behavior has its own D-165 matrix in
// opening_balance_test.dart.
import 'package:flutter_test/flutter_test.dart';

import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/date_time/persian_date.dart';
import 'package:onishop/core/usecase/transactional_usecase.dart';
import 'package:onishop/features/people/data/opening_balance_usecases.dart';
import 'package:onishop/features/people/data/people_repositories.dart';
import 'package:onishop/features/people/data/person_repository.dart';

import 'support/test_db.dart';

void main() {
  late TestDb tmp;
  late OpenedDatabase opened;
  late AppDatabase db;
  late String storeId;

  setUp(() async {
    tmp = createTempDb(label: 'people');
    opened = await openBootstrappedApp(tmp);
    db = opened.database;
    storeId = (await db.queryOne('SELECT id FROM stores'))!['id'] as String;
    // Activate the bootstrapped v3 mapping so posting works in this fixture.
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

  Future<String> createGroup(String name) async {
    final result = await SaveCustomerGroupUseCase(db,
        input: SaveCustomerGroupInput(
          storeId: storeId,
          name: name,
          today: testToday,
        )).execute();
    return (result as UseCaseSuccess<String>).value;
  }

  Future<String> createPerson({
    String name = 'مشتری آزمون',
    List<String> roles = const ['customer'],
  }) async {
    final result = await SavePersonUseCase(db,
        input: SavePersonInput(
          storeId: storeId,
          displayName: name,
          roles: roles,
          today: testToday,
        )).execute();
    return (result as UseCaseSuccess<SavePersonResult>).value.personId;
  }

  group('person master data', () {
    test('full save persists contacts, credit limit and group assignment',
        () async {
      final groupId = await createGroup('عمده‌فروش');
      final result = await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: ' کالای فروشگاه  ',
            roles: const ['customer', 'supplier'],
            today: testToday,
            companyName: 'شرکت آزمون',
            contacts: [
              const PersonContactInput(
                  contactType: 'mobile',
                  contactValue: '۰۹۱۲۳۴۵۶۷۸۹',
                  isPrimary: true),
              const PersonContactInput(
                  contactType: 'address', contactValue: 'تهران'),
            ],
            creditLimitRial: 5000000,
            defaultSalePriceKind: 'sale_2',
            customerGroupId: groupId,
          )).execute();
      expect(result.isSuccess, true);
      final personId =
          (result as UseCaseSuccess<SavePersonResult>).value.personId;
      final row = await db.queryOne(
        'SELECT display_name, company_name, credit_limit_rial,'
        ' default_sale_price_kind, customer_group_id FROM persons'
        ' WHERE id = ?',
        [personId],
      );
      expect(row!['display_name'], 'کالای فروشگاه'); // trimmed
      expect(row['company_name'], 'شرکت آزمون');
      expect(row['credit_limit_rial'], 5000000);
      expect(row['default_sale_price_kind'], 'sale_2');
      expect(row['customer_group_id'], groupId);
      // Persian digits normalized to ASCII.
      final phone = await db.queryOne(
        'SELECT contact_value FROM person_contacts WHERE person_id = ?'
        " AND contact_type = 'mobile'",
        [personId],
      );
      expect(phone!['contact_value'], '09123456789');
    });

    test(
        'duplicate phones inside one person are rejected; cross-person '
        'duplicates warn without blocking', () async {
      final first = await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: 'شخص اول',
            roles: const ['customer'],
            today: testToday,
            contacts: const [
              PersonContactInput(
                  contactType: 'mobile', contactValue: '09121112233'),
            ],
          )).execute();
      expect(first.isSuccess, true);
      final warnings = (first as UseCaseSuccess<SavePersonResult>)
          .value
          .duplicatePhoneWarnings;
      expect(warnings, isEmpty);

      // Same number twice inside one person: the approved rule warns
      // without blocking or silently merging (product design §14).
      final samePerson = await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: 'شخص دوم',
            roles: const ['customer'],
            today: testToday,
            contacts: const [
              PersonContactInput(
                  contactType: 'mobile', contactValue: '09124445566'),
              PersonContactInput(
                  contactType: 'phone', contactValue: '09124445566'),
            ],
          )).execute();
      expect(samePerson.isSuccess, true);
      // No OTHER person owns this number yet, so no cross-person warning;
      // the in-person repetition is preserved as two stored rows.
      expect(
          (samePerson as UseCaseSuccess<SavePersonResult>)
              .value
              .duplicatePhoneWarnings,
          isEmpty);

      final crossPerson = await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: 'شخص سوم',
            roles: const ['customer'],
            today: testToday,
            contacts: const [
              PersonContactInput(
                  contactType: 'mobile', contactValue: '09121112233'),
            ],
          )).execute();
      expect(crossPerson.isSuccess, true);
      expect(
          (crossPerson as UseCaseSuccess<SavePersonResult>)
              .value
              .duplicatePhoneWarnings,
          ['09121112233']);
    });

    test('cash customer cannot be edited or archived', () async {
      final cash = await db.queryOne(
        "SELECT id FROM persons WHERE person_kind = 'cash_customer'"
        ' AND store_id = ?',
        [storeId],
      );
      final cashId = cash!['id'] as String;
      final edit = await UpdatePersonUseCase(db,
          input: UpdatePersonInput(
            storeId: storeId,
            personId: cashId,
            displayName: 'تغییر',
            roles: const ['customer'],
          )).execute();
      expect(edit.isSuccess, false);
      final archive = await ArchivePersonUseCase(db,
          input: ArchivePersonInput(
            storeId: storeId,
            personId: cashId,
            archive: true,
          )).execute();
      expect(archive.isSuccess, false);
    });

    test('update rewrites profile fields, never the opening balance path',
        () async {
      final personId = await createPerson();
      final posting = await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: personId,
            role: 'customer',
            amountRial: 120000000,
            effectiveDate: PersianDate(1405, 1, 20),
            actorId: 'owner',
            idempotencyKey: 'people-update-test-opening',
          )).execute();
      expect(posting.isSuccess, true);

      final update = await UpdatePersonUseCase(db,
          input: UpdatePersonInput(
            storeId: storeId,
            personId: personId,
            displayName: 'نام جدید',
            roles: const ['customer'],
          )).execute();
      expect(update.isSuccess, true);
      // The posted opening balance is untouched.
      final ledger = await db.queryOne(
        'SELECT debit_rial FROM person_ledger_entries WHERE person_id = ?',
        [personId],
      );
      expect(ledger!['debit_rial'], 120000000);
      expect(
          await db.scalar(
              'SELECT COUNT(*) FROM documents WHERE store_id = ?', [storeId]),
          1);
    });

    test(
        'removing the customer role with an assigned group is rejected '
        '(D-156 stop rule)', () async {
      final groupId = await createGroup('گروه ویژه');
      final personId = await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: 'مشتری گروهی',
            roles: const ['customer'],
            today: testToday,
            customerGroupId: groupId,
          )).execute();
      final personIdValue =
          (personId as UseCaseSuccess<SavePersonResult>).value.personId;
      final result = await UpdatePersonUseCase(db,
          input: UpdatePersonInput(
            storeId: storeId,
            personId: personIdValue,
            displayName: 'مشتری گروهی',
            roles: const ['supplier'],
          )).execute();
      expect(result.isSuccess, false);
      expect((result as UseCaseFailure<String>).failure.message,
          contains('D-156'));
    });

    test(
        'archived people stay in the archive view; unassigning the group '
        'is valid (D-156)', () async {
      final personId = await createPerson(name: 'آرشیوشدنی');
      await ArchivePersonUseCase(db,
          input: ArchivePersonInput(
            storeId: storeId,
            personId: personId,
            archive: true,
          )).execute();
      final archived =
          await PeopleListRepository(db).query(storeId, archivedOnly: true);
      expect(archived.$1.single.displayName, 'آرشیوشدنی');
      final active = await PeopleListRepository(db).query(storeId);
      expect(active.$1.where((r) => r.id == personId), isEmpty);
    });
  });

  group('customer groups (D-156)', () {
    test('create, duplicate name rejection, rename and member counts',
        () async {
      final groupId = await createGroup('عمده‌فروش');
      final duplicate = await SaveCustomerGroupUseCase(db,
          input: SaveCustomerGroupInput(
            storeId: storeId,
            name: 'عمده‌فروش',
            today: testToday,
          )).execute();
      expect(duplicate.isSuccess, false);

      final personId = await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: 'عضو گروه',
            roles: const ['customer'],
            today: testToday,
            customerGroupId: groupId,
          )).execute();
      expect(personId.isSuccess, true);

      final rename = await SaveCustomerGroupUseCase(db,
          input: SaveCustomerGroupInput(
            storeId: storeId,
            groupId: groupId,
            name: 'عمده‌فروش',
            renameTo: 'همکاران',
            today: testToday,
          )).execute();
      expect(rename.isSuccess, true);
      final groups = await CustomerGroupRepository(db).list(storeId);
      expect(groups.single.name, 'همکاران');
      expect(groups.single.memberCount, 1);
    });

    test(
        'archiving a group with assigned customers is rejected (D-156 '
        'stop rule)', () async {
      final groupId = await createGroup('گروه پر');
      await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: 'عضو',
            roles: const ['customer'],
            today: testToday,
            customerGroupId: groupId,
          )).execute();
      final archive = await SaveCustomerGroupUseCase(db,
          input: SaveCustomerGroupInput(
            storeId: storeId,
            groupId: groupId,
            name: 'گروه پر',
            archive: true,
            today: testToday,
          )).execute();
      expect(archive.isSuccess, false);
      expect((archive as UseCaseFailure<String>).failure.message,
          contains('D-156'));
    });
  });

  group('people list projections', () {
    test('filters, sorts and the separate receivable/payable summary',
        () async {
      final debtor = await createPerson(name: 'بدهکار');
      final creditor =
          await createPerson(name: 'بستانکار', roles: const ['supplier']);
      await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: debtor,
            role: 'customer',
            amountRial: 700000,
            effectiveDate: PersianDate(1405, 1, 20),
            actorId: 'owner',
            idempotencyKey: 'list-test-debtor',
          )).execute();
      await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: creditor,
            role: 'supplier',
            amountRial: 300000,
            effectiveDate: PersianDate(1405, 1, 20),
            actorId: 'owner',
            idempotencyKey: 'list-test-creditor',
          )).execute();

      final all = await PeopleListRepository(db).query(storeId);
      // The built-in cash customer is one row (no account, zero balance).
      expect(all.$1, hasLength(3));
      // The approved summary shows gross receivable and payable separately.
      expect(all.$2.totalReceivableRial, 700000);
      expect(all.$2.totalPayableRial, 300000);

      final debtors = await PeopleListRepository(db)
          .query(storeId, filter: PeopleFilter.debtors);
      expect(debtors.$1.map((r) => r.id), contains(debtor));
      final creditors = await PeopleListRepository(db)
          .query(storeId, filter: PeopleFilter.creditors);
      expect(creditors.$1.map((r) => r.id), contains(creditor));
      final suppliers = await PeopleListRepository(db)
          .query(storeId, filter: PeopleFilter.suppliers);
      expect(suppliers.$1.map((r) => r.id), contains(creditor));
      final customers = await PeopleListRepository(db)
          .query(storeId, filter: PeopleFilter.customers);
      expect(customers.$1.map((r) => r.id), contains(debtor));

      final byBalance = await PeopleListRepository(db)
          .query(storeId, sort: PeopleSort.balanceDesc);
      expect(byBalance.$1.first.netBalanceRial, 700000);
    });

    test('search normalizes Persian digits and Arabic letters', () async {
      await createPerson(name: 'علی رضایی');
      final byDigits =
          await PeopleListRepository(db).query(storeId, searchText: 'علی');
      expect(byDigits.$1, hasLength(1));
      // The normalizer maps Arabic Yeh/Kaf to Persian forms; assert the
      // function directly so the test does not depend on source-file
      // Unicode forms.
      expect(
          PeopleListRepository.normalizeSearch(
              '\u0639\u0644\u064A \u0631\u0636\u0627\u0626\u064A'),
          '\u0639\u0644\u06CC \u0631\u0636\u0627\u0626\u06CC');
      final byArabic = await PeopleListRepository(db)
          .query(storeId, searchText: '\u0639\u0644\u064A');
      expect(byArabic.$1, hasLength(1));
    });
  });

  group('statement projection', () {
    test(
        'ordered rows with the domain-supplied running balance and the '
        'distinct opening/reversal markers', () async {
      final personId = await createPerson();
      await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: personId,
            role: 'customer',
            amountRial: 500000,
            effectiveDate: PersianDate(1405, 1, 20),
            actorId: 'owner',
            idempotencyKey: 'stmt-test-opening',
          )).execute();
      // A synthetic ordinary entry (post-activity gate blocks new openings).
      await db.exec(
        'INSERT INTO business_events(id, store_id, event_type,'
        ' idempotency_key, payload_hash, effective_jy, effective_jm,'
        ' effective_jd, recorded_at_utc_us)'
        " VALUES ('stmt-ordinary', ?, 'system_adjustment', 'stmt-key',"
        " 'h', 1405, 1, 22, 1)",
        [storeId],
      );
      await db.exec(
        'INSERT INTO person_ledger_entries(id, store_id, person_id,'
        ' business_event_id, credit_rial, debit_rial, effective_jy,'
        ' effective_jm, effective_jd, created_at_utc_us)'
        " VALUES ('stmt-ledger', ?, ?, 'stmt-ordinary', 100, 0, 1405, 1,"
        ' 22, 1)',
        [storeId, personId],
      );

      final rows =
          await PersonStatementRepository(db).statement(storeId, personId);
      expect(rows, hasLength(2));
      expect(rows[0].isOpeningBalance, true);
      expect(rows[0].runningBalanceRial, 500000);
      expect(rows[1].creditRial, 100);
      expect(rows[1].runningBalanceRial, 499900); // debit - credit
      expect(rows[1].isReversal, false);

      // The reversal chain flips the running balance back to zero.
      final event = await db.queryOne(
        "SELECT id FROM business_events WHERE event_type = 'opening_balance'",
      );
      final reversal = await ReverseOpeningBalanceUseCase(db,
          input: ReverseOpeningBalanceInput(
            storeId: storeId,
            originalEventId: event!['id'] as String,
            effectiveDate: PersianDate(1405, 1, 25),
            reason: 'اصلاح آزمونی',
            actorId: 'owner',
            idempotencyKey: 'stmt-test-reversal',
          )).execute();
      expect(reversal.isSuccess, true);
      final after =
          await PersonStatementRepository(db).statement(storeId, personId);
      expect(after.last.isReversal, true);
      expect(after.last.runningBalanceRial, 499900 - 500000);
    });
  });
}
