// Initial-store bootstrap, implementing the "Bootstrap responsibilities"
// section of database/README.md inside ONE atomic transaction:
//
//   - one store and one default warehouse;
//   - one built-in cash-customer person (no person-ledger entries are ever
//     created for it — the cash customer has no account);
//   - one active store-wide WAC pool (D-111 shared pool);
//   - the initial financial period and the year-scoped numbering sequence
//     rows (D-125: store + document type + Jalali year);
//   - store module rows (optional modules ship disabled; the owner enables
//     them in the app);
//   - the generic chart instantiated into store-owned ledger_accounts,
//     account_mapping_versions and account_mappings (D-123). The mapping
//     version stays DRAFT: activation is a separate, owner-approved action
//     and posting stays fail-closed until it exists.
//
// Re-running on an already-bootstrapped database is a no-op.
import 'dart:convert';

import 'package:drift/drift.dart';

import '../date_time/persian_date.dart';
import '../ids/ids.dart';
import 'app_database.dart';
import 'db_access.dart';
import 'db_exception.dart';
import 'idempotency_service.dart';

/// Document types that get a year-scoped numbering sequence row at
/// bootstrap. Mirrors the `documents.document_type` CHECK.
const List<String> kBootstrapDocumentTypes = <String>[
  'sale',
  'purchase',
  'sales_return',
  'supplier_return',
  'transfer',
  'stock_adjustment',
  'cash_expense',
  'receipt',
  'payment',
  'opening_balance',
  'proforma',
  'other',
];

class BootstrapReport {
  const BootstrapReport({
    required this.created,
    required this.storeId,
    this.warehouseId,
    this.cashCustomerId,
    this.financialPeriodId,
    this.mappingVersionId,
    this.ledgerAccountCount = 0,
    this.mappingCount = 0,
    this.numberingSequenceCount = 0,
  });

  final bool created;
  final String storeId;
  final String? warehouseId;
  final String? cashCustomerId;
  final String? financialPeriodId;
  final String? mappingVersionId;
  final int ledgerAccountCount;
  final int mappingCount;
  final int numberingSequenceCount;
}

class InitialStoreBootstrap {
  InitialStoreBootstrap(this._db);

  final AppDatabase _db;

  Future<BootstrapReport> run({
    required String storeName,
    required String defaultWarehouseName,
    required PersianDate today,
  }) {
    return _db
        .runInTransaction(() => _run(storeName, defaultWarehouseName, today));
  }

  Future<BootstrapReport> _run(
    String storeName,
    String defaultWarehouseName,
    PersianDate today,
  ) async {
    final existing = await _db
        .customSelect(
            'SELECT id FROM stores ORDER BY created_at_utc_us LIMIT 1')
        .get();
    if (existing.isNotEmpty) {
      return BootstrapReport(
          created: false, storeId: existing.first.data['id'] as String);
    }

    final now = _nowEpochMicros();
    final storeId = newId();
    final warehouseId = newId();
    final cashCustomerId = newId();

    await _db.customInsert(
      'INSERT INTO stores (id, name, default_currency_code, display_currency,'
      ' created_at_utc_us, updated_at_utc_us) VALUES (?, ?, ?, ?, ?, ?)',
      variables: [
        Variable(storeId),
        Variable(storeName),
        Variable.withString('IRR'),
        Variable.withString('TOMAN'),
        Variable(now),
        Variable(now),
      ],
    );
    await _db.customInsert(
      'INSERT INTO warehouses (id, store_id, name, is_default,'
      ' created_at_utc_us, updated_at_utc_us) VALUES (?, ?, ?, 1, ?, ?)',
      variables: [
        Variable(warehouseId),
        Variable(storeId),
        Variable(defaultWarehouseName),
        Variable(now),
        Variable(now)
      ],
    );

    // Built-in cash customer: cannot be deleted, has no account, no credit.
    await _db.customInsert(
      'INSERT INTO persons (id, store_id, person_kind, display_name,'
      ' is_archived, created_at_utc_us, updated_at_utc_us)'
      " VALUES (?, ?, 'cash_customer', ?, 0, ?, ?)",
      variables: [
        Variable(cashCustomerId),
        Variable(storeId),
        Variable.withString('مشتری نقدی'),
        Variable(now),
        Variable(now)
      ],
    );
    await _db.customInsert(
      "INSERT INTO person_roles (id, store_id, person_id, role,"
      ' created_at_utc_us) VALUES (?, ?, ?, ?, ?)',
      variables: [
        Variable(newId()),
        Variable(storeId),
        Variable(cashCustomerId),
        Variable.withString('customer'),
        Variable(now)
      ],
    );

    // Store-wide shared WAC pool (D-111), active.
    await _db.customInsert(
      "INSERT INTO stock_cost_pools (id, store_id, pool_key, is_active,"
      ' created_at_utc_us) VALUES (?, ?, ?, 1, ?)',
      variables: [
        Variable(newId()),
        Variable(storeId),
        Variable.withString('store-wide'),
        Variable(now)
      ],
    );

    // Current-Jalali-year financial period.
    final periodId = newId();
    final endMonthLength = PersianDate.monthLength(today.year, 12);
    await _db.customInsert(
      'INSERT INTO financial_periods (id, store_id, name, start_jy, start_jm,'
      ' start_jd, end_jy, end_jm, end_jd, status, created_at_utc_us)'
      " VALUES (?, ?, ?, ?, 1, 1, ?, 12, ?, 'open', ?)",
      variables: [
        Variable(periodId),
        Variable(storeId),
        Variable('سال مالی ${today.year}'),
        Variable(today.year),
        Variable(today.year),
        Variable(endMonthLength),
        Variable(now),
      ],
    );

    // Year-scoped numbering sequences (D-125): the schema (migration 0011)
    // requires scope_key to be exactly 'jalali:<year>'.
    for (final documentType in kBootstrapDocumentTypes) {
      await _db.customInsert(
        'INSERT INTO numbering_sequences (id, store_id, document_type,'
        ' scope_key, prefix, next_number, padding_width,'
        ' updated_at_utc_us, jalali_year)'
        ' VALUES (?, ?, ?, ?, \'\', 1, 0, ?, ?)',
        variables: [
          Variable(newId()),
          Variable(storeId),
          Variable.withString(documentType),
          Variable.withString('jalali:${today.year}'),
          Variable(now),
          Variable(today.year),
        ],
      );
    }

    // Optional modules ship disabled (skill rule 9: modules can be off).
    final modules = await _db.customSelect('SELECT id FROM modules').get();
    for (final module in modules) {
      await _db.customInsert(
        'INSERT INTO store_modules (id, store_id, module_id, is_enabled,'
        ' configuration_json, version, updated_at_utc_us)'
        " VALUES (?, ?, ?, 0, '{}', 1, ?)",
        variables: [
          Variable(newId()),
          Variable(storeId),
          Variable(module.data['id'] as String),
          Variable(now)
        ],
      );
    }

    final chart = await _instantiateChart(storeId, today, now);

    await _db.customInsert(
      'INSERT INTO app_metadata (key, value, updated_at_utc_us)'
      " VALUES ('bootstrap_version', '1', ?)",
      variables: [Variable(now)],
    );
    await _db.customInsert(
      'INSERT INTO app_metadata (key, value, updated_at_utc_us)'
      " VALUES ('store_id', ?, ?)",
      variables: [Variable(storeId), Variable(now)],
    );

    return BootstrapReport(
      created: true,
      storeId: storeId,
      warehouseId: warehouseId,
      cashCustomerId: cashCustomerId,
      financialPeriodId: periodId,
      mappingVersionId: chart.$1,
      ledgerAccountCount: chart.$2,
      mappingCount: chart.$3,
      numberingSequenceCount: kBootstrapDocumentTypes.length,
    );
  }

  /// Copies the latest generic chart template (D-123) into store-owned rows.
  /// Returns (mappingVersionId, accountCount, mappingCount).
  Future<(String, int, int)> _instantiateChart(
    String storeId,
    PersianDate today,
    int now,
  ) async {
    final versionRow = await _db
        .customSelect('SELECT COALESCE(MAX(template_version), 0) AS v FROM'
            ' chart_account_templates')
        .getSingle();
    final templateVersion = versionRow.data['v'] as int;
    if (templateVersion == 0) {
      throw StateError(
          'generic chart template seeds are missing; cannot bootstrap the chart');
    }

    final accounts = await _db.customSelect(
      'SELECT account_code, parent_account_code, name_fa, account_type,'
      ' normal_balance FROM chart_account_templates'
      ' WHERE template_version = ? ORDER BY account_code',
      variables: [Variable(templateVersion)],
    ).get();

    final idByCode = <String, String>{};
    for (final account in accounts) {
      final id = newId();
      idByCode[account.data['account_code'] as String] = id;
      await _db.customInsert(
        'INSERT INTO ledger_accounts (id, store_id, parent_account_id,'
        ' account_code, name, account_type, normal_balance, is_system,'
        ' is_active, created_at_utc_us, updated_at_utc_us)'
        ' VALUES (?, ?, ?, ?, ?, ?, ?, 0, 1, ?, ?)',
        variables: [
          Variable(id),
          Variable(storeId),
          Variable(_parentIdOrNull(
              account.data['parent_account_code'] as String?, idByCode)),
          Variable(account.data['account_code']),
          Variable(account.data['name_fa']),
          Variable(account.data['account_type']),
          Variable(account.data['normal_balance']),
          Variable(now),
          Variable(now),
        ],
      );
    }

    final mappingVersionId = newId();
    await _db.customInsert(
      'INSERT INTO account_mapping_versions (id, store_id, version_no,'
      ' effective_jy, effective_jm, effective_jd, status,'
      ' created_at_utc_us) VALUES (?, ?, 1, ?, ?, ?, ?, ?)',
      variables: [
        Variable(mappingVersionId),
        Variable(storeId),
        Variable(today.year),
        Variable(today.month),
        Variable(today.day),
        Variable.withString('draft'),
        Variable(now),
      ],
    );

    final mappings = await _db.customSelect(
      'SELECT event_type, line_role, account_code, debit_credit FROM'
      ' chart_mapping_templates WHERE template_version = ?',
      variables: [Variable(templateVersion)],
    ).get();
    for (final mapping in mappings) {
      await _db.customInsert(
        'INSERT INTO account_mappings (id, store_id, mapping_version_id,'
        ' event_type, line_role, ledger_account_id, debit_credit,'
        ' created_at_utc_us) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        variables: [
          Variable(newId()),
          Variable(storeId),
          Variable(mappingVersionId),
          Variable(mapping.data['event_type']),
          Variable(mapping.data['line_role']),
          Variable(idByCode[mapping.data['account_code'] as String]),
          Variable(mapping.data['debit_credit']),
          Variable(now),
        ],
      );
    }
    return (mappingVersionId, accounts.length, mappings.length);
  }

  String? _parentIdOrNull(String? parentCode, Map<String, String> idByCode) {
    if (parentCode == null) return null;
    final parent = idByCode[parentCode];
    if (parent == null) {
      throw StateError('chart template parent $parentCode not inserted yet');
    }
    return parent;
  }
}

int _nowEpochMicros() => DateTime.now().toUtc().microsecondsSinceEpoch;

/// Instantiates a NEW draft mapping version for an EXISTING store from a
/// complete chart-template version (the store-specific side of the D-123
/// versioning workflow; D-165 requires the template v3 opening-balance rows).
///
/// Adds any ledger accounts the template defines that the store chart does
/// not have yet (e.g. 3010 «مانده افتتاحیه» when upgrading a v2 store) and
/// copies every template mapping of that version into the new draft. Existing
/// store rows are never mutated, so historical journals keep their original
/// mapping references and reproducibility. Activation of the new draft —
/// after retiring the previously active version in the same transaction —
/// stays the explicit, audited owner action of [MappingActivationService].
class MappingVersionUpgradeService {
  MappingVersionUpgradeService(this._db, {this.debugFailurePoint});

  final AppDatabase _db;

  /// Test-only staged-failure injection for the atomic-rollback matrix: when
  /// set, it is awaited after the named write stage and may throw to abort
  /// the transaction. Production flows leave it null; stage names carry no
  /// behavior and no validation is skipped (same pattern as
  /// [OpeningBalancePoster]).
  final Future<void> Function(String stage)? debugFailurePoint;

  Future<void> _stage(String name) async {
    final hook = debugFailurePoint;
    if (hook != null) await hook(name);
  }

  /// Returns the new draft mapping version id.
  ///
  /// The whole operation — validation, account creation, the version insert
  /// and the mapping copy — runs inside ONE transaction (M4-TECH-01): a
  /// failure at any stage rolls back every row this attempt produced, and a
  /// retry afterwards builds exactly one complete draft with no orphan or
  /// duplicate records. Validation is fail-closed and finishes BEFORE the
  /// first write: the store and the template version must exist, every new
  /// account's parent must be resolvable from the store chart or from an
  /// earlier row of the template's account_code ordering, every template
  /// mapping must reference an account the resulting chart will contain,
  /// and the template version must define at least one mapping (an
  /// accounts-only version is rejected fail-closed, M4-TECH-01-R1).
  /// Existing store accounts are never rebuilt or mutated; previous
  /// versions, their mappings and the currently active version stay
  /// untouched — activation remains the separate, audited owner action of
  /// [MappingActivationService].
  Future<String> instantiateFromTemplate({
    required String storeId,
    required int templateVersion,
    required PersianDate effectiveDate,
  }) {
    return _db.runInTransaction(() async {
      final store = await _db.queryOne(
        'SELECT id FROM stores WHERE id = ?',
        [storeId],
      );
      if (store == null) {
        throw StateError(
            'store $storeId not found; cannot instantiate a mapping version');
      }

      final accounts = await _db.customSelect(
        'SELECT account_code, parent_account_code, name_fa, account_type,'
        ' normal_balance FROM chart_account_templates'
        ' WHERE template_version = ? ORDER BY account_code',
        variables: [Variable(templateVersion)],
      ).get();
      if (accounts.isEmpty) {
        throw StateError('chart template version $templateVersion is missing');
      }

      final existingAccounts = await _db.customSelect(
        'SELECT id, account_code FROM ledger_accounts WHERE store_id = ?',
        variables: [Variable(storeId)],
      ).get();
      final existingIds = <String, String>{
        for (final row in existingAccounts)
          row.data['account_code'] as String: row.data['id'] as String,
      };

      // Pre-write plan check: walk the template in its account_code order
      // and reject the whole call before the first write when a NEW account
      // has a parent that is neither an existing store account nor an
      // earlier row of this pass, or when a template mapping references an
      // account the final chart would not contain.
      final plannedNewCodes = <String>{};
      for (final account in accounts) {
        final code = account.data['account_code'] as String;
        if (existingIds.containsKey(code) || plannedNewCodes.contains(code)) {
          continue;
        }
        final parentCode = account.data['parent_account_code'] as String?;
        if (parentCode != null &&
            !existingIds.containsKey(parentCode) &&
            !plannedNewCodes.contains(parentCode)) {
          throw StateError('chart template parent $parentCode of account '
              '$code is not resolvable in the store chart');
        }
        plannedNewCodes.add(code);
      }

      final mappings = await _db.customSelect(
        'SELECT event_type, line_role, account_code, debit_credit FROM'
        ' chart_mapping_templates WHERE template_version = ?',
        variables: [Variable(templateVersion)],
      ).get();
      // M4-TECH-01-R1: an accounts-only template version (zero mappings)
      // is rejected fail-closed BEFORE the first write. No schema guard
      // stops an empty DRAFT from being written, and an empty draft is not
      // a valid D-123 instantiation of a complete template version.
      if (mappings.isEmpty) {
        throw StateError('chart template version $templateVersion defines '
            'no account mappings; an empty mapping set is rejected');
      }
      for (final mapping in mappings) {
        final code = mapping.data['account_code'] as String;
        if (!existingIds.containsKey(code) && !plannedNewCodes.contains(code)) {
          throw StateError('template account $code missing from store chart');
        }
      }

      // Writes. Any failure below rolls this attempt back in full.
      final now = _nowEpochMicros();
      final idByCode = <String, String>{...existingIds};
      // New store-owned accounts only; existing codes keep their identity.
      for (final account in accounts) {
        final code = account.data['account_code'] as String;
        if (idByCode.containsKey(code)) continue;
        final id = newId();
        idByCode[code] = id;
        await _db.customInsert(
          'INSERT INTO ledger_accounts (id, store_id, parent_account_id,'
          ' account_code, name, account_type, normal_balance, is_system,'
          ' is_active, created_at_utc_us, updated_at_utc_us)'
          ' VALUES (?, ?, ?, ?, ?, ?, ?, 0, 1, ?, ?)',
          variables: [
            Variable(id),
            Variable(storeId),
            Variable(_parentIdOrNull(
                account.data['parent_account_code'] as String?, idByCode)),
            Variable(code),
            Variable(account.data['name_fa']),
            Variable(account.data['account_type']),
            Variable(account.data['normal_balance']),
            Variable(now),
            Variable(now),
          ],
        );
      }
      await _stage('accounts_created');

      final versionRow = await _db.customSelect(
        'SELECT COALESCE(MAX(version_no), 0) AS v FROM'
        ' account_mapping_versions WHERE store_id = ?',
        variables: [Variable(storeId)],
      ).getSingle();
      final versionNo = (versionRow.data['v'] as int) + 1;
      final mappingVersionId = newId();
      await _db.customInsert(
        'INSERT INTO account_mapping_versions (id, store_id, version_no,'
        ' effective_jy, effective_jm, effective_jd, status,'
        ' created_at_utc_us) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        variables: [
          Variable(mappingVersionId),
          Variable(storeId),
          Variable(versionNo),
          Variable(effectiveDate.year),
          Variable(effectiveDate.month),
          Variable(effectiveDate.day),
          Variable.withString('draft'),
          Variable(now),
        ],
      );
      await _stage('mapping_version_created');

      for (final mapping in mappings) {
        final accountId = idByCode[mapping.data['account_code'] as String];
        if (accountId == null) {
          // Unreachable after the pre-write validation; kept fail-closed.
          throw StateError('template account '
              '${mapping.data['account_code']} missing from store chart');
        }
        await _db.customInsert(
          'INSERT INTO account_mappings (id, store_id, mapping_version_id,'
          ' event_type, line_role, ledger_account_id, debit_credit,'
          ' created_at_utc_us) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
          variables: [
            Variable(newId()),
            Variable(storeId),
            Variable(mappingVersionId),
            Variable(mapping.data['event_type']),
            Variable(mapping.data['line_role']),
            Variable(accountId),
            Variable(mapping.data['debit_credit']),
            Variable(now),
          ],
        );
      }
      await _stage('account_mappings_created');
      return mappingVersionId;
    });
  }

  /// Retires the store's currently active version and activates the given
  /// replacement in ONE transaction (migration 0019 allows only one active
  /// version per store), recording the audited activation event.
  Future<String> replaceActiveVersion({
    required String storeId,
    required String draftMappingVersionId,
    required String approvedByActorId,
    required DateTime today,
  }) {
    return _db.runInTransaction(() async {
      final active = await _db.customSelect(
        "SELECT id FROM account_mapping_versions"
        " WHERE store_id = ? AND status = 'active'",
        variables: [Variable(storeId)],
      ).get();
      for (final row in active) {
        await _db.exec(
          "UPDATE account_mapping_versions SET status = 'retired'"
          ' WHERE store_id = ? AND id = ?',
          [storeId, row.data['id'] as String],
        );
      }
      final activation = MappingActivationService(_db);
      return activation.activate(
        storeId: storeId,
        mappingVersionId: draftMappingVersionId,
        approvedByActorId: approvedByActorId,
        today: today,
      );
    });
  }

  String? _parentIdOrNull(String? parentCode, Map<String, String> idByCode) {
    if (parentCode == null) return null;
    final parent = idByCode[parentCode];
    if (parent == null) {
      throw StateError('chart template parent $parentCode not inserted yet');
    }
    return parent;
  }
}

/// Activates a reviewed mapping version (D-123).
///
/// Activation is an explicit owner-approved action: it records an
/// idempotent `master_data_changed` business event, stamps the approval
/// time and actor on the version, and writes an append-only audit event.
/// The schema guards (migration 0019) enforce one active version per store,
/// non-empty versions and approval-timestamp immutability. No accounting
/// event may be finalized until an active version exists.
class MappingActivationService {
  MappingActivationService(this._db);

  final AppDatabase _db;

  /// Returns the business event id of the activation record.
  Future<String> activate({
    required String storeId,
    required String mappingVersionId,
    required String approvedByActorId,
    required DateTime today,
  }) async {
    final version = await _db.queryOne(
      'SELECT status FROM account_mapping_versions'
      ' WHERE store_id = ? AND id = ?',
      [storeId, mappingVersionId],
    );
    if (version == null) {
      throw const ConstraintViolationException(
          'mapping version not found for store');
    }
    if (version['status'] != 'draft') {
      throw ConstraintViolationException(
          'only a draft mapping version can be activated (status: '
          '${version['status']})');
    }

    final now = _nowEpochMicros();
    final idempotency = IdempotencyService(_db);
    final (eventId, alreadyRecorded) = await idempotency.recordEvent(
      storeId: storeId,
      eventType: 'master_data_changed',
      idempotencyKey: 'mapping-version-activate:$mappingVersionId',
      payload: {
        'mapping_version_id': mappingVersionId,
        'approved_by': approvedByActorId,
      },
      effectiveDate: PersianDate.fromDateTime(today.toUtc()),
      actorId: approvedByActorId,
    );

    if (!alreadyRecorded) {
      // Schema guards (migration 0019) reject: another active version for
      // the store, an empty version, or a frozen approval timestamp.
      // Their rejection surfaces as a raw driver error (typed at the
      // use-case boundary); the read-back below keeps this fail-closed.
      await _db.exec(
        "UPDATE account_mapping_versions SET status = 'active',"
        ' approved_at_utc_us = ?'
        ' WHERE store_id = ? AND id = ?',
        [now, storeId, mappingVersionId],
      );
      final after = await _db.queryOne(
        'SELECT status FROM account_mapping_versions WHERE id = ?',
        [mappingVersionId],
      );
      if (after == null || after['status'] != 'active') {
        throw const ConstraintViolationException(
            'activation was rejected by a schema guard');
      }
      await _db.exec(
        'INSERT INTO audit_events (id, store_id, business_event_id, action,'
        ' actor_id, after_json, recorded_at_utc_us)'
        ' VALUES (?, ?, ?, ?, ?, ?, ?)',
        [
          newId(),
          storeId,
          eventId,
          'mapping_version_activated',
          approvedByActorId,
          // M4-TECH-02: serialized with dart:convert, never interpolated.
          jsonEncode(<String, String>{'mapping_version_id': mappingVersionId}),
          now,
        ],
      );
    }
    return eventId;
  }
}
