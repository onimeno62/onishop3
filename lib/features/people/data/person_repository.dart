// People feature data layer: the reference write path (registered person via
// the transactional use-case pattern), the Module 4 full person save with the
// D-165 creation-time opening balance, and derived person balances.
import '../../../core/database/app_database.dart';
import '../../../core/database/db_access.dart';
import '../../../core/database/db_exception.dart';
import '../../../core/date_time/persian_date.dart';
import '../../../core/ids/ids.dart';
import '../../../core/usecase/transactional_usecase.dart';

import 'opening_balance_usecases.dart';
import 'people_repositories.dart'
    show
        kCustomerContextPredicate,
        kUnclassifiedContextPredicate,
        PersonBalanceRow;

class PersonSummary {
  const PersonSummary({
    required this.id,
    required this.displayName,
    required this.personKind,
    required this.isArchived,
    required this.roles,
  });

  final String id;
  final String displayName;
  final String personKind;
  final bool isArchived;
  final List<String> roles;
}

class PersonRepository {
  PersonRepository(this._db);

  final AppDatabase _db;

  static const String cashCustomerKind = 'cash_customer';

  Future<PersonSummary?> byId(String storeId, String personId) async {
    final row = await _db.queryOne(
      'SELECT id, display_name, person_kind, is_archived FROM persons'
      ' WHERE store_id = ? AND id = ?',
      [storeId, personId],
    );
    if (row == null) return null;
    final roleRows = await _db.query(
      'SELECT role FROM person_roles WHERE store_id = ? AND person_id = ?'
      ' ORDER BY role',
      [storeId, personId],
    );
    return PersonSummary(
      id: row['id'] as String,
      displayName: row['display_name'] as String,
      personKind: row['person_kind'] as String,
      isArchived: (row['is_archived'] as int) == 1,
      roles: [for (final r in roleRows) r['role'] as String],
    );
  }

  Future<PersonSummary?> cashCustomer(String storeId) async {
    final row = await _db.queryOne(
      "SELECT id FROM persons WHERE store_id = ? AND person_kind = 'cash_customer'",
      [storeId],
    );
    if (row == null) return null;
    return byId(storeId, row['id'] as String);
  }

  Future<List<PersonSummary>> all(String storeId) async {
    final rows = await _db.query(
      'SELECT id FROM persons WHERE store_id = ?'
      ' ORDER BY display_name COLLATE NOCASE',
      [storeId],
    );
    return [
      for (final row in rows) (await byId(storeId, row['id'] as String))!,
    ];
  }
}

/// Registers a person with roles in one transaction.
///
/// Master data write: no business_event is created; archival, never delete
/// (skill rule 4). Role values are validated against the schema CHECK.
class CreatePersonUseCase extends TransactionalUseCase<String> {
  CreatePersonUseCase(
    super.db, {
    required this.storeId,
    required this.displayName,
    required this.roles,
    this.companyName,
    this.nationalId,
    this.notes,
  });

  final String storeId;
  final String displayName;
  final List<String> roles;
  final String? companyName;
  final String? nationalId;
  final String? notes;

  static const Set<String> _allowedRoles = {
    'customer',
    'supplier',
    'employee',
    'other',
  };

  @override
  Future<String> action() async {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) {
      throw const ConstraintViolationException('person name is empty');
    }
    if (roles.isEmpty) {
      throw const ConstraintViolationException(
          'person needs at least one role');
    }
    for (final role in roles) {
      if (!_allowedRoles.contains(role)) {
        throw ConstraintViolationException('unknown person role: $role');
      }
    }

    final personId = newId();
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    await db.exec(
      'INSERT INTO persons (id, store_id, person_kind, display_name,'
      ' company_name, national_id, notes, is_archived, created_at_utc_us,'
      ' updated_at_utc_us) VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?, ?)',
      [
        personId,
        storeId,
        'normal',
        trimmed,
        companyName,
        nationalId,
        notes,
        now,
        now,
      ],
    );
    for (final role in roles) {
      await db.exec(
        'INSERT INTO person_roles (id, store_id, person_id, role,'
        ' created_at_utc_us) VALUES (?, ?, ?, ?, ?)',
        [newId(), storeId, personId, role, now],
      );
    }
    return personId;
  }
}

/// Derived role-separated person balances (authoritative ledger projection;
/// the shipped v_person_balances view stays untouched for historical
/// reproducibility but its netted figure is no longer used by the app).
/// [PersonBalanceRow] is defined next to the shared role-context
/// classification in people_repositories.dart.
class PersonBalancesRepository {
  PersonBalancesRepository(this._db);

  final AppDatabase _db;

  Future<List<PersonBalanceRow>> forStore(String storeId) async {
    final rows = await _db.query(
      'SELECT le.person_id,'
      ' SUM(CASE WHEN $kCustomerContextPredicate'
      "   AND o.obligation_kind IN ('receivable','installment')"
      '   THEN le.debit_rial - le.credit_rial ELSE 0 END) AS customer_owed_rial,'
      "   SUM(CASE WHEN o.obligation_kind = 'person_credit'"
      '   THEN le.credit_rial - le.debit_rial ELSE 0 END) AS customer_credit_rial,'
      "   SUM(CASE WHEN o.obligation_kind = 'overpayment_pending'"
      "   AND o.direction = 'store_owes_person'"
      '   THEN le.credit_rial - le.debit_rial ELSE 0 END) AS customer_overpayment_rial,'
      "   SUM(CASE WHEN o.obligation_kind = 'payable'"
      '   THEN le.credit_rial - le.debit_rial ELSE 0 END) AS supplier_payable_rial,'
      "   SUM(CASE WHEN o.obligation_kind = 'supplier_advance'"
      '   THEN le.debit_rial - le.credit_rial ELSE 0 END) AS supplier_advance_rial,'
      "   SUM(CASE WHEN o.obligation_kind = 'overpayment_pending'"
      "   AND o.direction = 'person_owes_store'"
      '   THEN le.debit_rial - le.credit_rial ELSE 0 END) AS supplier_overpayment_rial,'
      '   SUM(CASE WHEN $kUnclassifiedContextPredicate THEN 1 ELSE 0 END)'
      '   AS unclassified_count'
      ' FROM person_ledger_entries le'
      ' LEFT JOIN obligations o ON o.store_id = le.store_id'
      '  AND o.id = le.obligation_id'
      ' WHERE le.store_id = ?'
      ' GROUP BY le.person_id',
      [storeId],
    );
    return [
      for (final row in rows)
        PersonBalanceRow(
          personId: row['person_id'] as String,
          customerOwedRial: row['customer_owed_rial'] as int,
          customerCreditRial: row['customer_credit_rial'] as int,
          customerOverpaymentPendingRial:
              row['customer_overpayment_rial'] as int,
          supplierPayableRial: row['supplier_payable_rial'] as int,
          supplierAdvanceRial: row['supplier_advance_rial'] as int,
          supplierOverpaymentPendingRial:
              row['supplier_overpayment_rial'] as int,
          unclassifiedEntryCount: row['unclassified_count'] as int,
        ),
    ];
  }
}

/// One contact entry of the person form (phones, address, email...).
class PersonContactInput {
  const PersonContactInput({
    required this.contactType,
    required this.contactValue,
    this.label,
    this.isPrimary = false,
  });

  /// One of the person_contacts.contact_type CHECK values.
  final String contactType;
  final String contactValue;
  final String? label;
  final bool isPrimary;
}

/// Optional D-165 opening balance captured at person creation.
class PersonOpeningBalanceInput {
  const PersonOpeningBalanceInput({
    required this.role,
    required this.amountRial,
    required this.effectiveDate,
    this.sourceReference,
  });

  /// 'customer' (opening receivable) or 'supplier' (opening payable).
  final String role;
  final int amountRial;
  final PersianDate effectiveDate;
  final String? sourceReference;
}

class SavePersonInput {
  const SavePersonInput({
    required this.storeId,
    required this.displayName,
    required this.roles,
    required this.today,
    this.personId,
    this.companyName,
    this.nationalId,
    this.notes,
    this.contacts = const [],
    this.creditLimitRial,
    this.defaultSalePriceKind,
    this.customerGroupId,
    this.openingBalances = const [],
    this.actorId,
    this.idempotencyKey,
  });

  final String storeId;

  /// null = create; an update keeps the identity and bumps the version.
  final String? personId;
  final String displayName;
  final List<String> roles;
  final PersianDate today;
  final String? companyName;
  final String? nationalId;
  final String? notes;
  final List<PersonContactInput> contacts;
  final int? creditLimitRial;
  final String? defaultSalePriceKind;
  final String? customerGroupId;

  /// Zero or one opening balance for each supported role. All entries are
  /// posted in the same transaction as person creation (D-165).
  final List<PersonOpeningBalanceInput> openingBalances;
  final String? actorId;
  final String? idempotencyKey;
}

class SavePersonResult {
  const SavePersonResult({
    required this.personId,
    this.openingBalances = const [],
    required this.duplicatePhoneWarnings,
  });

  final String personId;

  /// Results for the role-specific D-165 opening balances posted atomically
  /// with person creation.
  final List<OpeningBalanceResult> openingBalances;

  /// Phone values that already belong to ANOTHER person of the store. The
  /// approved rule (product design §14) warns without silently merging
  /// people; duplicates inside one person are rejected instead.
  final List<String> duplicatePhoneWarnings;
}

/// Full Module 4 person save (create), extending the reference write path
/// with the approved person-form fields, D-156 group assignment, phone
/// normalization/warnings and the optional D-165 opening balance posted
/// through the canonical path in the SAME transaction.
///
/// Person master data writes no business_event of its own; archival, never
/// delete (skill rule 4). A person with history is archived, never deleted.
class SavePersonUseCase extends TransactionalUseCase<SavePersonResult> {
  SavePersonUseCase(super.db, {required this.input});

  final SavePersonInput input;

  static const Set<String> _allowedRoles = {
    'customer',
    'supplier',
    'employee',
    'other',
  };

  static const Set<String> _allowedContactTypes = {
    'phone',
    'mobile',
    'email',
    'address',
    'website',
    'other',
  };

  /// Persian/Arabic digits normalize to ASCII; phone numbers are stored as
  /// ASCII per the persian-ui rules.
  static String normalizePhone(String raw) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    final buffer = StringBuffer();
    for (final codeUnit in raw.runes) {
      final ch = String.fromCharCode(codeUnit);
      final persianIndex = persian.indexOf(ch);
      final arabicIndex = arabic.indexOf(ch);
      if (persianIndex >= 0) {
        buffer.write('$persianIndex');
      } else if (arabicIndex >= 0) {
        buffer.write('$arabicIndex');
      } else if (codeUnit >= 0x2000 && codeUnit <= 0x206F) {
        continue; // strip bidi/format controls
      } else {
        buffer.write(ch);
      }
    }
    return buffer.toString().replaceAll(RegExp(r'[\s\-()]'), '');
  }

  @override
  Future<SavePersonResult> action() async {
    final trimmed = input.displayName.trim();
    if (trimmed.isEmpty) {
      throw const ConstraintViolationException('person name is empty');
    }
    final roles = input.roles.toSet().toList()..sort();
    if (roles.isEmpty) {
      throw const ConstraintViolationException(
          'person needs at least one role');
    }
    if (roles.length != input.roles.length) {
      throw const ConstraintViolationException(
          'duplicate person roles are rejected');
    }
    for (final role in roles) {
      if (!_allowedRoles.contains(role)) {
        throw ConstraintViolationException('unknown person role: $role');
      }
    }
    if (input.personId != null) {
      throw const ConstraintViolationException(
          'use the dedicated update/archive flows for an existing person');
    }
    for (final contact in input.contacts) {
      if (!_allowedContactTypes.contains(contact.contactType)) {
        throw ConstraintViolationException(
            'unknown contact type: ${contact.contactType}');
      }
      if (contact.contactValue.trim().isEmpty) {
        throw const ConstraintViolationException('contact value is empty');
      }
    }
    if (input.creditLimitRial != null &&
        (input.creditLimitRial! < 0 ||
            input.creditLimitRial! > kSafeIntegerMaxRial)) {
      throw const ConstraintViolationException('credit limit is out of range');
    }
    final priceKind = input.defaultSalePriceKind;
    if (priceKind != null &&
        !(priceKind == 'sale_1' ||
            priceKind == 'sale_2' ||
            priceKind == 'sale_3')) {
      throw ConstraintViolationException(
          'unknown default sale price kind: $priceKind');
    }

    // D-156: a customer group must belong to the same store, and an
    // assignment requires the customer role. Unassigned stays valid.
    final wantsCustomer = roles.contains('customer');
    String? customerGroupId;
    if (input.customerGroupId != null) {
      if (!wantsCustomer) {
        throw const ConstraintViolationException(
            'a customer group requires the customer role');
      }
      final group = await db.queryOne(
        'SELECT id FROM customer_groups WHERE store_id = ? AND id = ?',
        [input.storeId, input.customerGroupId],
      );
      if (group == null) {
        throw const ConstraintViolationException(
            'customer group does not belong to this store');
      }
      customerGroupId = input.customerGroupId;
    }

    // Phone normalization; duplicates INSIDE one person are rejected,
    // duplicates against other people surface as warnings.
    final normalizedContacts = <PersonContactInput>[];
    final seen = <String>{};
    for (final contact in input.contacts) {
      var value = contact.contactValue.trim();
      if (contact.contactType == 'phone' || contact.contactType == 'mobile') {
        value = normalizePhone(value);
      }
      if (!seen.add('${contact.contactType}:$value')) {
        throw ConstraintViolationException(
            'duplicate contact inside one person: $value');
      }
      normalizedContacts.add(PersonContactInput(
        contactType: contact.contactType,
        contactValue: value,
        label: contact.label,
        isPrimary: contact.isPrimary,
      ));
    }
    final duplicateWarnings = <String>[];
    for (final contact in normalizedContacts) {
      if (contact.contactType != 'phone' && contact.contactType != 'mobile') {
        continue;
      }
      final owner = await db.queryOne(
        'SELECT p.display_name FROM person_contacts c'
        ' JOIN persons p ON p.store_id = c.store_id AND p.id = c.person_id'
        ' WHERE c.store_id = ? AND c.contact_value = ?'
        " AND c.contact_type IN ('phone','mobile') LIMIT 1",
        [input.storeId, contact.contactValue],
      );
      if (owner != null) {
        duplicateWarnings.add(contact.contactValue);
      }
    }

    final personId = newId();
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    await db.exec(
      'INSERT INTO persons (id, store_id, person_kind, display_name,'
      ' company_name, national_id, credit_limit_rial,'
      ' default_sale_price_kind, customer_group_id, notes, is_archived,'
      ' created_at_utc_us, updated_at_utc_us)'
      " VALUES (?, ?, 'normal', ?, ?, ?, ?, ?, ?, ?, 0, ?, ?)",
      [
        personId,
        input.storeId,
        trimmed,
        input.companyName,
        input.nationalId,
        input.creditLimitRial,
        priceKind,
        customerGroupId,
        input.notes,
        now,
        now,
      ],
    );
    for (final role in roles) {
      await db.exec(
        'INSERT INTO person_roles (id, store_id, person_id, role,'
        ' created_at_utc_us) VALUES (?, ?, ?, ?, ?)',
        [newId(), input.storeId, personId, role, now],
      );
    }
    for (final contact in normalizedContacts) {
      await db.exec(
        'INSERT INTO person_contacts (id, store_id, person_id,'
        ' contact_type, contact_value, label, is_primary,'
        ' created_at_utc_us) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [
          newId(),
          input.storeId,
          personId,
          contact.contactType,
          contact.contactValue,
          contact.label,
          contact.isPrimary ? 1 : 0,
          now,
        ],
      );
    }

    final openingRoles = <String>{};
    for (final opening in input.openingBalances) {
      if (opening.role != 'customer' && opening.role != 'supplier') {
        throw const ConstraintViolationException(
            'opening balance role must be customer or supplier');
      }
      if (!openingRoles.add(opening.role)) {
        throw const ConstraintViolationException(
            'only one opening balance per person role is allowed');
      }
      validateOpeningAmount(opening.amountRial);
      if (opening.amountRial > 0 && !roles.contains(opening.role)) {
        throw const ConstraintViolationException(
            'opening balance requires the matching person role');
      }
    }

    // Every role-specific opening is posted inside this same SavePerson
    // transaction. If a later role fails its period/mapping/ledger checks,
    // the person and all earlier opening postings roll back together.
    final openingResults = <OpeningBalanceResult>[];
    for (final opening in input.openingBalances) {
      if (opening.amountRial == 0) continue;
      openingResults.add(await OpeningBalancePoster(db).post(
        storeId: input.storeId,
        personId: personId,
        role: opening.role,
        amountRial: opening.amountRial,
        effectiveDate: opening.effectiveDate,
        sourceReference: opening.sourceReference,
        actorId: input.actorId,
        idempotencyKey: input.idempotencyKey == null
            ? 'opening-balance:$personId:${opening.role}:'
                '${opening.effectiveDate.year}-${opening.effectiveDate.month}-'
                '${opening.effectiveDate.day}-${opening.amountRial}'
            : '${input.idempotencyKey}:${opening.role}',
      ));
    }

    return SavePersonResult(
      personId: personId,
      openingBalances: openingResults,
      duplicatePhoneWarnings: duplicateWarnings,
    );
  }
}

/// Updates the ordinary profile fields of an existing person.
///
/// D-165 clause 12: there is NO opening-balance field on this path — a
/// posted opening balance is a financial record and structurally cannot be
/// reached from profile editing. Group assignment changes affect only future
/// price resolution (D-156). Removing the customer role while a customer
/// group is assigned is rejected: D-156 leaves that case to the owner
/// (Module 4 handoff §3.B stop rule).
class UpdatePersonUseCase extends TransactionalUseCase<String> {
  UpdatePersonUseCase(super.db, {required this.input});

  final UpdatePersonInput input;

  @override
  Future<String> action() async {
    final trimmed = input.displayName.trim();
    if (trimmed.isEmpty) {
      throw const ConstraintViolationException('person name is empty');
    }
    final roles = input.roles.toSet().toList()..sort();
    if (roles.isEmpty) {
      throw const ConstraintViolationException(
          'person needs at least one role');
    }
    if (roles.length != input.roles.length) {
      throw const ConstraintViolationException(
          'duplicate person roles are rejected');
    }
    for (final role in roles) {
      if (!{'customer', 'supplier', 'employee', 'other'}.contains(role)) {
        throw ConstraintViolationException('unknown person role: $role');
      }
    }
    final existing = await db.queryOne(
      'SELECT id, person_kind, customer_group_id FROM persons'
      ' WHERE store_id = ? AND id = ?',
      [input.storeId, input.personId],
    );
    if (existing == null) {
      throw const OperationRejectedException('شخص یافت نشد');
    }
    if (existing['person_kind'] == 'cash_customer') {
      throw const OperationRejectedException('مشتری نقدی قابل ویرایش نیست');
    }
    if (input.creditLimitRial != null &&
        (input.creditLimitRial! < 0 ||
            input.creditLimitRial! > kSafeIntegerMaxRial)) {
      throw const ConstraintViolationException('credit limit is out of range');
    }
    final priceKind = input.defaultSalePriceKind;
    if (priceKind != null &&
        !(priceKind == 'sale_1' ||
            priceKind == 'sale_2' ||
            priceKind == 'sale_3')) {
      throw ConstraintViolationException(
          'unknown default sale price kind: $priceKind');
    }
    final currentGroup = existing['customer_group_id'] as String?;
    final keepsCustomerRole = roles.contains('customer');
    if (currentGroup != null && !keepsCustomerRole) {
      throw const OperationRejectedException(
          'حذف نقش مشتری در حالی که گروه مشتری منتسب است، نیازمند تصمیم مالک است (D-156)');
    }
    if (input.customerGroupId != null) {
      if (!keepsCustomerRole) {
        throw const ConstraintViolationException(
            'a customer group requires the customer role');
      }
      final group = await db.queryOne(
        'SELECT id FROM customer_groups WHERE store_id = ? AND id = ?',
        [input.storeId, input.customerGroupId],
      );
      if (group == null) {
        throw const ConstraintViolationException(
            'customer group does not belong to this store');
      }
    }
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    await db.exec(
      'UPDATE persons SET display_name = ?, company_name = ?, national_id = ?,'
      ' credit_limit_rial = ?, default_sale_price_kind = ?,'
      ' customer_group_id = ?, notes = ?, updated_at_utc_us = ?,'
      ' version = version + 1 WHERE store_id = ? AND id = ?',
      [
        trimmed,
        input.companyName,
        input.nationalId,
        input.creditLimitRial,
        priceKind,
        input.customerGroupId,
        input.notes,
        now,
        input.storeId,
        input.personId,
      ],
    );
    final currentRoles = await db.query(
      'SELECT role FROM person_roles WHERE store_id = ? AND person_id = ?',
      [input.storeId, input.personId],
    );
    final currentRoleSet = currentRoles.map((r) => r['role'] as String).toSet();
    final targetSet = roles.toSet();
    for (final role in currentRoleSet.difference(targetSet)) {
      await db.exec(
        'DELETE FROM person_roles WHERE store_id = ? AND person_id = ? AND role = ?',
        [input.storeId, input.personId, role],
      );
    }
    for (final role in targetSet.difference(currentRoleSet)) {
      await db.exec(
        'INSERT INTO person_roles (id, store_id, person_id, role,'
        ' created_at_utc_us) VALUES (?, ?, ?, ?, ?)',
        [newId(), input.storeId, input.personId, role, now],
      );
    }
    await db.exec(
      'DELETE FROM person_contacts WHERE store_id = ? AND person_id = ?',
      [input.storeId, input.personId],
    );
    for (final contact in input.contacts) {
      var value = contact.contactValue.trim();
      if (contact.contactType == 'phone' || contact.contactType == 'mobile') {
        value = SavePersonUseCase.normalizePhone(value);
      }
      await db.exec(
        'INSERT INTO person_contacts (id, store_id, person_id,'
        ' contact_type, contact_value, label, is_primary,'
        ' created_at_utc_us) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [
          newId(),
          input.storeId,
          input.personId,
          contact.contactType,
          value,
          contact.label,
          contact.isPrimary ? 1 : 0,
          now,
        ],
      );
    }
    return input.personId;
  }
}

class UpdatePersonInput {
  const UpdatePersonInput({
    required this.storeId,
    required this.personId,
    required this.displayName,
    required this.roles,
    this.companyName,
    this.nationalId,
    this.notes,
    this.contacts = const [],
    this.creditLimitRial,
    this.defaultSalePriceKind,
    this.customerGroupId,
    this.actorId,
  });

  final String storeId;
  final String personId;
  final String displayName;
  final List<String> roles;
  final String? companyName;
  final String? nationalId;
  final String? notes;
  final List<PersonContactInput> contacts;
  final int? creditLimitRial;
  final String? defaultSalePriceKind;
  final String? customerGroupId;
  final String? actorId;
}

/// Archives a person (skill rule 4: people are archived, never deleted).
class ArchivePersonUseCase extends TransactionalUseCase<String> {
  ArchivePersonUseCase(super.db, {required this.input});

  final ArchivePersonInput input;

  @override
  Future<String> action() async {
    final existing = await db.queryOne(
      'SELECT id, person_kind FROM persons WHERE store_id = ? AND id = ?',
      [input.storeId, input.personId],
    );
    if (existing == null) {
      throw const OperationRejectedException('شخص یافت نشد');
    }
    if (existing['person_kind'] == 'cash_customer') {
      throw const OperationRejectedException('مشتری نقدی قابل بایگانی نیست');
    }
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    await db.exec(
      'UPDATE persons SET is_archived = ?, updated_at_utc_us = ?,'
      ' version = version + 1 WHERE store_id = ? AND id = ?',
      [input.archive ? 1 : 0, now, input.storeId, input.personId],
    );
    return input.personId;
  }
}

class ArchivePersonInput {
  const ArchivePersonInput({
    required this.storeId,
    required this.personId,
    required this.archive,
    this.actorId,
  });

  final String storeId;
  final String personId;
  final bool archive;
  final String? actorId;
}
