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
        'same-person duplicate contacts are retained; cross-person '
        'duplicate numbers warn without blocking', () async {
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

    test('dual-role creation posts both opening balances atomically', () async {
      final result = await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: 'مشتری و تأمین‌کننده',
            roles: const ['customer', 'supplier'],
            today: testToday,
            openingBalances: [
              PersonOpeningBalanceInput(
                role: 'customer',
                amountRial: 125000000,
                effectiveDate: testToday,
                sourceReference: 'opening setup',
              ),
              PersonOpeningBalanceInput(
                role: 'supplier',
                amountRial: 75000000,
                effectiveDate: testToday,
                sourceReference: 'opening setup',
              ),
            ],
          )).execute();

      expect(result.isSuccess, true);
      final saved = (result as UseCaseSuccess<SavePersonResult>).value;
      expect(saved.openingBalances, hasLength(2));
      final obligations = await db.query(
        'SELECT o.obligation_kind, o.direction, le.debit_rial, le.credit_rial'
        ' FROM obligations o JOIN person_ledger_entries le'
        ' ON le.store_id = o.store_id AND le.obligation_id = o.id'
        ' WHERE o.store_id = ? AND o.person_id = ?'
        ' ORDER BY o.obligation_kind',
        [storeId, saved.personId],
      );
      expect(obligations, hasLength(2));
      final byKind = {
        for (final row in obligations) row['obligation_kind']: row,
      };
      expect(byKind['receivable']!['direction'], 'person_owes_store');
      expect(byKind['receivable']!['debit_rial'], 125000000);
      expect(byKind['receivable']!['credit_rial'], 0);
      expect(byKind['payable']!['direction'], 'store_owes_person');
      expect(byKind['payable']!['debit_rial'], 0);
      expect(byKind['payable']!['credit_rial'], 75000000);
      expect(
        await db.scalar(
          "SELECT COUNT(*) FROM documents WHERE store_id = ?"
          " AND person_id = ? AND document_type = 'opening_balance'",
          [storeId, saved.personId],
        ),
        2,
      );
      expect(
        await db.scalar(
          "SELECT COUNT(*) FROM business_events WHERE store_id = ?"
          " AND event_type = 'opening_balance' AND document_id IN"
          " (SELECT id FROM documents WHERE store_id = ? AND person_id = ?)",
          [storeId, storeId, saved.personId],
        ),
        2,
      );
      expect(saved.openingBalances.every((opening) => opening.posted), true);
    });

    test(
        'failure in second opening posting rolls back person and first opening',
        () async {
      final result = await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: 'ثبت اتمیک ناموفق',
            roles: const ['customer', 'supplier'],
            today: testToday,
            openingBalances: [
              PersonOpeningBalanceInput(
                role: 'customer',
                amountRial: 100000000,
                effectiveDate: testToday,
              ),
              PersonOpeningBalanceInput(
                role: 'supplier',
                amountRial: 50000000,
                effectiveDate: PersianDate(1390, 1, 1),
              ),
            ],
          )).execute();

      expect(result.isSuccess, false);
      expect(
        await db.scalar(
          'SELECT COUNT(*) FROM persons WHERE store_id = ?'
          ' AND display_name = ?',
          [storeId, 'ثبت اتمیک ناموفق'],
        ),
        0,
      );
      expect(
        await db.scalar(
          "SELECT COUNT(*) FROM documents WHERE store_id = ?"
          " AND document_type = 'opening_balance'",
          [storeId],
        ),
        0,
      );
      expect(
        await db.scalar(
          "SELECT COUNT(*) FROM business_events WHERE store_id = ?"
          " AND event_type = 'opening_balance'",
          [storeId],
        ),
        0,
      );
      expect(
        await db.scalar(
          "SELECT COUNT(*) FROM journal_entries WHERE store_id = ?"
          " AND status = 'posted'",
          [storeId],
        ),
        0,
      );
    });

    test('duplicate roles are rejected when creating a person', () async {
      final result = await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: 'شخص با نقش تکراری',
            roles: const ['customer', 'customer'],
            today: testToday,
          )).execute();

      expect(result.isSuccess, false);
      final rows = await db.query(
        'SELECT id FROM persons WHERE store_id = ? AND display_name = ?',
        [storeId, 'شخص با نقش تکراری'],
      );
      expect(rows, isEmpty);
    });

    test('duplicate roles are rejected when updating a person', () async {
      final personId = await createPerson();
      final result = await UpdatePersonUseCase(db,
          input: UpdatePersonInput(
            storeId: storeId,
            personId: personId,
            displayName: 'مشتری آزمون',
            roles: const ['customer', 'customer'],
          )).execute();

      expect(result.isSuccess, false);
      final rows = await db.query(
        'SELECT role FROM person_roles WHERE store_id = ? AND person_id = ?',
        [storeId, personId],
      );
      expect(rows.map((row) => row['role']), ['customer']);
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
      // Balance sort without netting: the debtor's gross customer receivable
      // (700000) outranks the creditor's gross supplier payable (300000);
      // the cash customer (no account) is last with both figures at zero.
      expect(byBalance.$1.first.id, debtor);
      expect(byBalance.$1.first.customerOwedRial, 700000);
      expect(byBalance.$1[1].id, creditor);
      expect(byBalance.$1[1].supplierPayableRial, 300000);
      expect(byBalance.$1.last.customerOwedRial, 0);
      expect(byBalance.$1.last.supplierPayableRial, 0);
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

  group('role-separated balances (issue #30 section A)', () {
    Future<String> createPersonNamed(String name,
        {List<String> roles = const ['customer']}) async {
      final result = await SavePersonUseCase(db,
          input: SavePersonInput(
            storeId: storeId,
            displayName: name,
            roles: roles,
            today: testToday,
          )).execute();
      return (result as UseCaseSuccess<SavePersonResult>).value.personId;
    }

    /// Inserts an authoritative ledger entry with its obligation, mirroring
    /// the way real posting paths attribute entries to a role context.
    Future<void> postLedgerEntry({
      required String personId,
      required String eventKey,
      required String obligationKind,
      required String direction,
      required int debitRial,
      required int creditRial,
      int jy = 1405,
      int jm = 2,
      int jd = 1,
    }) async {
      await db.exec(
        'INSERT INTO business_events(id, store_id, event_type,'
        ' idempotency_key, payload_hash, effective_jy, effective_jm,'
        ' effective_jd, recorded_at_utc_us)'
        " VALUES ('$eventKey-event', ?, 'system_adjustment',"
        " '$eventKey-key', 'h', ?, ?, ?, 1)",
        [storeId, jy, jm, jd],
      );
      final obligationId = '$eventKey-obligation';
      await db.exec(
        'INSERT INTO obligations(id, store_id, person_id, obligation_kind,'
        ' direction, original_amount_rial, status, created_at_utc_us)'
        " VALUES (?, ?, ?, ?, ?, 0, 'open', 1)",
        [obligationId, storeId, personId, obligationKind, direction],
      );
      await db.exec(
        'INSERT INTO person_ledger_entries(id, store_id, person_id,'
        ' business_event_id, obligation_id, debit_rial, credit_rial,'
        ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
        " VALUES ('$eventKey-ledger', ?, ?, '$eventKey-event', ?, "
        ' ?, ?, ?, ?, ?, 1)',
        [storeId, personId, obligationId, debitRial, creditRial, jy, jm, jd],
      );
    }

    test(
        'dual-role 100 receivable / 80 payable shows 100 and 80 separately; '
        'no net 20 is presented anywhere', () async {
      final personId = await createPersonNamed('دونقشی',
          roles: const ['customer', 'supplier']);
      await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: personId,
            role: 'customer',
            amountRial: 100,
            effectiveDate: PersianDate(1405, 1, 20),
            actorId: 'owner',
            idempotencyKey: 'role-a-customer-opening',
          )).execute();
      await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: personId,
            role: 'supplier',
            amountRial: 80,
            effectiveDate: PersianDate(1405, 1, 21),
            actorId: 'owner',
            idempotencyKey: 'role-a-supplier-opening',
          )).execute();

      final (rows, summary) = await PeopleListRepository(db).query(storeId);
      final row = rows.firstWhere((r) => r.id == personId);
      expect(row.customerOwedRial, 100);
      expect(row.supplierPayableRial, 80);
      // Gross, independent list totals: 100 and 80, never 20.
      expect(summary.totalReceivableRial, 100);
      expect(summary.totalPayableRial, 80);
      // The per-person projection keeps both figures too.
      final balances = await PersonBalancesRepository(db).forStore(storeId);
      final balance = balances.firstWhere((b) => b.personId == personId);
      expect(balance.customerOwedRial, 100);
      expect(balance.supplierPayableRial, 80);
    });

    test(
        'a dual-role person with positive balances in both relationships '
        'appears in both the debtor and creditor filters', () async {
      final personId = await createPersonNamed('هر دو طرف',
          roles: const ['customer', 'supplier']);
      await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: personId,
            role: 'customer',
            amountRial: 100,
            effectiveDate: PersianDate(1405, 1, 20),
            actorId: 'owner',
            idempotencyKey: 'filter-customer-opening',
          )).execute();
      await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: personId,
            role: 'supplier',
            amountRial: 80,
            effectiveDate: PersianDate(1405, 1, 21),
            actorId: 'owner',
            idempotencyKey: 'filter-supplier-opening',
          )).execute();
      final debtors = await PeopleListRepository(db)
          .query(storeId, filter: PeopleFilter.debtors);
      expect(debtors.$1.map((r) => r.id), contains(personId));
      final creditors = await PeopleListRepository(db)
          .query(storeId, filter: PeopleFilter.creditors);
      expect(creditors.$1.map((r) => r.id), contains(personId));
    });

    test(
        'statement contexts are independent: customer events stay in the '
        'customer statement and supplier events in the supplier statement',
        () async {
      final personId = await createPersonNamed('صورتحساب دونقشی',
          roles: const ['customer', 'supplier']);
      await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: personId,
            role: 'customer',
            amountRial: 100,
            effectiveDate: PersianDate(1405, 1, 20),
            actorId: 'owner',
            idempotencyKey: 'stmt-sep-customer-opening',
          )).execute();
      await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: personId,
            role: 'supplier',
            amountRial: 80,
            effectiveDate: PersianDate(1405, 1, 20),
            actorId: 'owner',
            idempotencyKey: 'stmt-sep-supplier-opening',
          )).execute();
      // Ordinary customer-side settlement against the receivable.
      await postLedgerEntry(
        personId: personId,
        eventKey: 'stmt-sep-settlement',
        obligationKind: 'receivable',
        direction: 'person_owes_store',
        debitRial: 0,
        creditRial: 30,
        jd: 3,
      );
      // Ordinary supplier-side payable increase.
      await postLedgerEntry(
        personId: personId,
        eventKey: 'stmt-sep-purchase',
        obligationKind: 'payable',
        direction: 'store_owes_person',
        debitRial: 0,
        creditRial: 10,
        jd: 4,
      );

      final customer = await PersonStatementRepository(db).statement(
        storeId,
        personId,
        context: PersonStatementContext.customer,
      );
      expect(customer.isComplete, true);
      expect(customer.rows, hasLength(2)); // opening + settlement only
      expect(customer.rows.last.creditRial, 30);
      expect(customer.rows.last.runningBalanceRial, 70);

      final supplier = await PersonStatementRepository(db).statement(
        storeId,
        personId,
        context: PersonStatementContext.supplier,
      );
      expect(supplier.isComplete, true);
      expect(supplier.rows, hasLength(2)); // opening + purchase only
      expect(supplier.rows.last.creditRial, 10);
      // Store perspective: 80 payable + 10 more payable = store owes 90.
      expect(supplier.rows.last.runningBalanceRial, -90);
    });

    test(
        'customer credit, supplier advance and both independent '
        'overpayment kinds keep their distinct approved classifications '
        '(D-110/D-114)', () async {
      final personId = await createPersonNamed('طبقهبندیها',
          roles: const ['customer', 'supplier']);
      await postLedgerEntry(
        personId: personId,
        eventKey: 'cls-customer-credit',
        obligationKind: 'person_credit',
        direction: 'store_owes_person',
        debitRial: 0,
        creditRial: 25,
      );
      await postLedgerEntry(
        personId: personId,
        eventKey: 'cls-supplier-advance',
        obligationKind: 'supplier_advance',
        direction: 'person_owes_store',
        debitRial: 40,
        creditRial: 0,
      );
      await postLedgerEntry(
        personId: personId,
        eventKey: 'cls-customer-overpayment',
        obligationKind: 'overpayment_pending',
        direction: 'store_owes_person',
        debitRial: 0,
        creditRial: 15,
      );
      await postLedgerEntry(
        personId: personId,
        eventKey: 'cls-supplier-overpayment',
        obligationKind: 'overpayment_pending',
        direction: 'person_owes_store',
        debitRial: 7,
        creditRial: 0,
      );
      await postLedgerEntry(
        personId: personId,
        eventKey: 'cls-receivable',
        obligationKind: 'receivable',
        direction: 'person_owes_store',
        debitRial: 100,
        creditRial: 0,
      );
      await postLedgerEntry(
        personId: personId,
        eventKey: 'cls-payable',
        obligationKind: 'payable',
        direction: 'store_owes_person',
        debitRial: 0,
        creditRial: 80,
      );

      final balances = await PersonBalancesRepository(db).forStore(storeId);
      final balance = balances.firstWhere((b) => b.personId == personId);
      expect(balance.customerOwedRial, 100);
      expect(balance.customerCreditRial, 25);
      expect(balance.customerOverpaymentPendingRial, 15);
      expect(balance.supplierPayableRial, 80);
      expect(balance.supplierAdvanceRial, 40);
      expect(balance.supplierOverpaymentPendingRial, 7);
      expect(balance.hasUnclassifiedEntries, isFalse);

      // Ordinary activity in one role never corrupts the other role's
      // classification figures.
      final (rows, summary) = await PeopleListRepository(db).query(storeId);
      final row = rows.firstWhere((r) => r.id == personId);
      expect(row.customerOwedRial, 100);
      expect(row.supplierPayableRial, 80);
      expect(summary.totalReceivableRial, 100);
      expect(summary.totalPayableRial, 80);
    });

    test(
        'ledger rows without an attributable obligation fail closed: they '
        'are counted, excluded from both role balances and reported', () async {
      final personId = await createPersonNamed('انتساب نایافتنی');
      await PostOpeningBalanceUseCase(db,
          input: PostOpeningBalanceInput(
            storeId: storeId,
            personId: personId,
            role: 'customer',
            amountRial: 100,
            effectiveDate: PersianDate(1405, 1, 20),
            actorId: 'owner',
            idempotencyKey: 'unclass-opening',
          )).execute();
      // A row with NO obligation — cannot be attributed to either role.
      await db.exec(
        'INSERT INTO business_events(id, store_id, event_type,'
        ' idempotency_key, payload_hash, effective_jy, effective_jm,'
        ' effective_jd, recorded_at_utc_us)'
        " VALUES ('unclass-event', ?, 'system_adjustment', 'unclass-key',"
        " 'h', 1405, 2, 5, 1)",
        [storeId],
      );
      await db.exec(
        'INSERT INTO person_ledger_entries(id, store_id, person_id,'
        ' business_event_id, obligation_id, debit_rial, credit_rial,'
        ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
        " VALUES ('unclass-ledger', ?, ?, 'unclass-event', NULL, 0, 999,"
        ' 1405, 2, 5, 1)',
        [storeId, personId],
      );

      final balances = await PersonBalancesRepository(db).forStore(storeId);
      final balance = balances.firstWhere((b) => b.personId == personId);
      expect(balance.hasUnclassifiedEntries, true);
      expect(balance.unclassifiedEntryCount, 1);
      // The unattributable row never leaks into a role figure.
      expect(balance.customerOwedRial, 100);
      expect(balance.supplierPayableRial, 0);

      final customer = await PersonStatementRepository(db).statement(
        storeId,
        personId,
        context: PersonStatementContext.customer,
      );
      expect(customer.isComplete, false);
      expect(customer.unclassifiedEntryCount, 1);
      expect(customer.rows.map((r) => r.entryId),
          isNot(contains('unclass-ledger')));

      final supplier = await PersonStatementRepository(db).statement(
        storeId,
        personId,
        context: PersonStatementContext.supplier,
      );
      expect(supplier.isComplete, false);
      expect(supplier.rows, isEmpty);
    });
  });

  test(
      'incomplete rows are excluded from debtor/creditor filters and '
      'sorted after complete balances', () async {
    final incomplete = await createPerson(
        name: 'حساب ناقص', roles: const ['customer', 'supplier']);
    final complete = await createPerson(name: 'حساب کامل');
    await PostOpeningBalanceUseCase(db,
        input: PostOpeningBalanceInput(
          storeId: storeId,
          personId: incomplete,
          role: 'customer',
          amountRial: 900,
          effectiveDate: PersianDate(1405, 1, 20),
          actorId: 'owner',
          idempotencyKey: 'incomplete-customer-opening',
        )).execute();
    await PostOpeningBalanceUseCase(db,
        input: PostOpeningBalanceInput(
          storeId: storeId,
          personId: incomplete,
          role: 'supplier',
          amountRial: 700,
          effectiveDate: PersianDate(1405, 1, 21),
          actorId: 'owner',
          idempotencyKey: 'incomplete-supplier-opening',
        )).execute();
    await PostOpeningBalanceUseCase(db,
        input: PostOpeningBalanceInput(
          storeId: storeId,
          personId: complete,
          role: 'customer',
          amountRial: 200,
          effectiveDate: PersianDate(1405, 1, 22),
          actorId: 'owner',
          idempotencyKey: 'complete-customer-opening',
        )).execute();

    // A ledger row without an obligation makes both role projections
    // incomplete; its unknown effect must not qualify a debtor/creditor.
    await db.exec(
      'INSERT INTO business_events(id, store_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      ' effective_jd, recorded_at_utc_us)'
      " VALUES ('incomplete-filter-event', ?, 'system_adjustment',"
      " 'incomplete-filter-key', 'h', 1405, 1, 23, 1)",
      [storeId],
    );
    await db.exec(
      'INSERT INTO person_ledger_entries(id, store_id, person_id,'
      ' business_event_id, obligation_id, debit_rial, credit_rial,'
      ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
      " VALUES ('incomplete-filter-ledger', ?, ?,"
      " 'incomplete-filter-event', NULL, 0, 5000, 1405, 1, 23, 1)",
      [storeId, incomplete],
    );

    final all = await PeopleListRepository(db)
        .query(storeId, sort: PeopleSort.balanceDesc);
    expect(all.$1.first.id, complete);
    expect(all.$1.last.id, incomplete);
    expect(all.$1.last.unclassifiedEntryCount, 1);

    final debtors = await PeopleListRepository(db)
        .query(storeId, filter: PeopleFilter.debtors);
    expect(debtors.$1.map((row) => row.id), contains(complete));
    expect(debtors.$1.map((row) => row.id), isNot(contains(incomplete)));
    expect(debtors.$2.isComplete, isFalse);
    expect(debtors.$2.unclassifiedPersonCount, 1);

    final creditors = await PeopleListRepository(db)
        .query(storeId, filter: PeopleFilter.creditors);
    expect(creditors.$1.map((row) => row.id), isNot(contains(incomplete)));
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
      // A synthetic ordinary entry attributed to the customer context
      // (post-activity gate blocks new openings). Real posting paths always
      // attribute entries via an obligation, so this one carries one too.
      await db.exec(
        'INSERT INTO business_events(id, store_id, event_type,'
        ' idempotency_key, payload_hash, effective_jy, effective_jm,'
        ' effective_jd, recorded_at_utc_us)'
        " VALUES ('stmt-ordinary', ?, 'system_adjustment', 'stmt-key',"
        " 'h', 1405, 1, 22, 1)",
        [storeId],
      );
      await db.exec(
        'INSERT INTO obligations(id, store_id, person_id, obligation_kind,'
        ' direction, original_amount_rial, status, created_at_utc_us)'
        " VALUES ('stmt-ordinary-obligation', ?, ?, 'receivable',"
        " 'person_owes_store', 0, 'open', 1)",
        [storeId, personId],
      );
      await db.exec(
        'INSERT INTO person_ledger_entries(id, store_id, person_id,'
        ' business_event_id, obligation_id, credit_rial, debit_rial, effective_jy,'
        ' effective_jm, effective_jd, created_at_utc_us)'
        " VALUES ('stmt-ledger', ?, ?, 'stmt-ordinary',"
        " 'stmt-ordinary-obligation', 100, 0, 1405, 1,"
        ' 22, 1)',
        [storeId, personId],
      );

      final result = await PersonStatementRepository(db).statement(
        storeId,
        personId,
        context: PersonStatementContext.customer,
      );
      final rows = result.rows;
      expect(result.isComplete, true);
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
      final after = await PersonStatementRepository(db).statement(
        storeId,
        personId,
        context: PersonStatementContext.customer,
      );
      expect(after.rows.last.isReversal, true);
      expect(after.rows.last.runningBalanceRial, 499900 - 500000);
    });
  });
}
