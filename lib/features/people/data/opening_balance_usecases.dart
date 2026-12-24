// Canonical D-165 opening-balance posting path for person accounts.
//
// D-165 (decisions.md): an opening balance is a ONE-TIME initial financial
// event — customer opening receivable or supplier opening payable only —
// recorded at person creation or through the one-time action while the
// corresponding role account has no financial activity. Every submission
// atomically creates the source document/event, the person ledger entry, the
// obligation and a balanced posted journal through the versioned account
// mapping (chart template v3, account 3010 «مانده افتتاحیه»), is idempotent
// under retries and concurrent duplicates, uses integer Rial only, and never
// posts into a closed financial period (D-115). Corrections go through the
// linked reversal use case below; posted openings are never edited or
// deleted through ordinary profile operations.
library;

import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../../../core/database/db_access.dart';
import '../../../core/database/db_exception.dart';
import '../../../core/database/idempotency_service.dart';
import '../../../core/date_time/persian_date.dart';
import '../../../core/ids/ids.dart';
import '../../../core/usecase/transactional_usecase.dart';

/// Cross-platform safe integer bound (D-121; migration 0012 guards).
const int kSafeIntegerMaxRial = 9007199254740991;

/// Authoritative result of one opening-balance command.
class OpeningBalanceResult {
  const OpeningBalanceResult({
    required this.posted,
    this.eventId,
    this.documentId,
    this.journalEntryId,
    this.obligationId,
    this.finalNumber,
  });

  /// False only for a zero amount: D-165 clause 8 — zero creates no
  /// financial posting and consumes none of the one-entry-per-role budget.
  final bool posted;
  final String? eventId;
  final String? documentId;
  final String? journalEntryId;
  final String? obligationId;
  final String? finalNumber;
}

/// Validates the amount once for both directions (D-165 clause 8).
void validateOpeningAmount(int amountRial) {
  if (amountRial < 0) {
    throw const OperationRejectedException(
        'مانده افتتاحیه نمی‌تواند منفی باشد');
  }
  if (amountRial > kSafeIntegerMaxRial) {
    throw const OperationRejectedException(
        'مبلغ از سقف عدد صحیح امن فراتر است');
  }
}

/// The canonical poster. One instance per transaction; the post/reverse use
/// cases and the person-creation flow share it so every opening entry is
/// written by exactly one code path.
class OpeningBalancePoster {
  OpeningBalancePoster(this._db, {this.debugFailurePoint});

  final AppDatabase _db;

  /// Test-only staged-failure injection for the atomic-rollback matrix: when
  /// set, it is awaited after the named write stage and may throw to abort
  /// the transaction. Production flows leave it null; stage names carry no
  /// behavior and no guard logic is skipped.
  final Future<void> Function(String stage)? debugFailurePoint;

  Future<void> _stage(String name) async {
    final hook = debugFailurePoint;
    if (hook != null) await hook(name);
  }

  /// Posts one opening balance. Must run inside a transaction: any failure
  /// rolls back the document, event, obligation, ledger entry and journal
  /// together (D-165 clause 9).
  Future<OpeningBalanceResult> post({
    required String storeId,
    required String personId,
    required String role,
    required int amountRial,
    required PersianDate effectiveDate,
    String? sourceReference,
    required String? actorId,
    required String idempotencyKey,
  }) async {
    if (role != 'customer' && role != 'supplier') {
      throw const OperationRejectedException(
          'مانده افتتاحیه فقط برای نقش مشتری یا تأمین‌کننده تعریف شده است (D-165)');
    }
    validateOpeningAmount(amountRial);
    // D-165 clause 8: zero amount creates no financial posting.
    if (amountRial == 0) return const OpeningBalanceResult(posted: false);

    final person = await _db.queryOne(
      'SELECT id, person_kind, is_archived FROM persons'
      ' WHERE store_id = ? AND id = ?',
      [storeId, personId],
    );
    if (person == null) {
      throw const OperationRejectedException('شخص یافت نشد');
    }
    if (person['person_kind'] == 'cash_customer') {
      throw const OperationRejectedException(
          'مشتری نقدی حساب شخص ندارد و مانده افتتاحیه نمی‌گیرد');
    }
    if ((person['is_archived'] as int) == 1) {
      throw const OperationRejectedException(
          'شخص آرشیو‌شده مانده افتتاحیه نمی‌گیرد');
    }
    final roleRow = await _db.queryOne(
      "SELECT 1 FROM person_roles WHERE store_id = ? AND person_id = ?"
      " AND role = ?",
      [storeId, personId, role],
    );
    if (roleRow == null) {
      throw OperationRejectedException('نقش «$role» برای این شخص ثبت نشده است');
    }

    // Idempotent retry: the same key with the same payload returns the
    // original authoritative result; a different payload is a conflict.
    final payload =
        _payload(personId, role, amountRial, effectiveDate, sourceReference);
    final existingEvent = await _db.queryOne(
      'SELECT id, payload_hash FROM business_events'
      ' WHERE store_id = ? AND idempotency_key = ?',
      [storeId, idempotencyKey],
    );
    if (existingEvent != null) {
      if (existingEvent['payload_hash'] !=
          IdempotencyService.payloadHash(payload)) {
        throw IdempotencyConflictException(idempotencyKey);
      }
      return _resultFor(existingEvent['id'] as String);
    }

    await _requireNoPriorOpening(storeId, personId, role);
    await _requireNoRoleActivity(storeId, personId, role);
    final period = await _requireOpenPeriod(storeId, effectiveDate);
    final mapping = await _requireActiveMapping(storeId, role);

    // Writes. business_events are append-only, so the draft document is
    // created first and the event references it; a losing concurrent
    // submission aborts here and rolls its draft back with the transaction.
    final documentId = newId();
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    await _db.exec(
      'INSERT INTO documents(id, store_id, document_type, status,'
      ' document_jy, document_jm, document_jd, effective_jy, effective_jm,'
      ' effective_jd, person_id, total_rial, notes, created_at_utc_us,'
      ' updated_at_utc_us, created_by, updated_by)'
      " VALUES (?, ?, 'opening_balance', 'draft', ?, ?, ?, ?, ?, ?, ?, ?,"
      ' ?, ?, ?, ?, ?)',
      [
        documentId,
        storeId,
        effectiveDate.year,
        effectiveDate.month,
        effectiveDate.day,
        effectiveDate.year,
        effectiveDate.month,
        effectiveDate.day,
        personId,
        amountRial,
        (sourceReference == null || sourceReference.trim().isEmpty)
            ? 'مانده افتتاحیه (D-165)'
            : 'مانده افتتاحیه (D-165) — مرجع: ${sourceReference.trim()}',
        now,
        now,
        actorId,
        actorId,
      ],
    );
    await _stage('document_created');
    final (eventId, alreadyRecorded) =
        await IdempotencyService(_db).recordEvent(
      storeId: storeId,
      eventType: 'opening_balance',
      idempotencyKey: idempotencyKey,
      payload: payload,
      effectiveDate: effectiveDate,
      documentId: documentId,
      actorId: actorId,
    );
    if (alreadyRecorded) {
      // A concurrent submission won the idempotency race; aborting rolls
      // back this transaction's draft so only the winner's records remain.
      throw OperationRejectedException(
          'ثبت مانده افتتاحیه هم‌زمان دیگری در جریان است؛ نتیجه ثبت‌شده مرجع است');
    }

    // The schema encodes a two-event protocol (migrations 0008/0009/0011):
    // the SOURCE event above carries event_type 'opening_balance' for
    // D-165 traceability, while the posted journal and the FK-backed
    // finalization link attach to the document's 'document_finalized'
    // lifecycle event. Both are created in this same transaction.
    final (finalizeEventId, finalizeDup) =
        await IdempotencyService(_db).recordEvent(
      storeId: storeId,
      eventType: 'document_finalized',
      idempotencyKey: '$idempotencyKey:finalize',
      payload: {
        ...payload,
        'document_id': documentId,
      },
      effectiveDate: effectiveDate,
      documentId: documentId,
      actorId: actorId,
    );
    if (finalizeDup) {
      throw OperationRejectedException(
          'ثبت مانده افتتاحیه هم‌زمان دیگری در جریان است؛ نتیجه ثبت‌شده مرجع است');
    }

    final isCustomer = role == 'customer';
    final obligationId = newId();
    await _db.exec(
      'INSERT INTO obligations(id, store_id, person_id, document_id,'
      ' obligation_kind, direction, original_amount_rial, status,'
      ' created_at_utc_us)'
      " VALUES (?, ?, ?, ?, ?, ?, ?, 'open', ?)",
      [
        obligationId,
        storeId,
        personId,
        documentId,
        isCustomer ? 'receivable' : 'payable',
        isCustomer ? 'person_owes_store' : 'store_owes_person',
        amountRial,
        now,
      ],
    );
    await _stage('obligation_created');
    await _db.exec(
      'INSERT INTO person_ledger_entries(id, store_id, person_id,'
      ' business_event_id, obligation_id, debit_rial, credit_rial,'
      ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        newId(),
        storeId,
        personId,
        eventId,
        obligationId,
        isCustomer ? amountRial : 0,
        isCustomer ? 0 : amountRial,
        effectiveDate.year,
        effectiveDate.month,
        effectiveDate.day,
        now,
      ],
    );
    await _stage('ledger_entry_created');

    final journalId = newId();
    await _db.exec(
      'INSERT INTO journal_entries(id, store_id, business_event_id,'
      ' financial_period_id, mapping_version_id, status, created_at_utc_us)'
      " VALUES (?, ?, ?, ?, ?, 'draft', ?)",
      [
        journalId,
        storeId,
        finalizeEventId,
        period['id'] as String,
        mapping['versionId'] as String,
        now
      ],
    );
    // D-165 clause 6 lines. Customer: debit 1100 / credit 3010.
    // Supplier: debit 3010 / credit 2000.
    if (isCustomer) {
      await _insertJournalLine(
        storeId: storeId,
        journalId: journalId,
        lineNo: 1,
        mappingRole: 'customer_opening_receivable',
        accountId: mapping['roleAccount'] as String,
        personId: personId,
        obligationId: obligationId,
        debit: amountRial,
        credit: 0,
        now: now,
      );
      await _insertJournalLine(
        storeId: storeId,
        journalId: journalId,
        lineNo: 2,
        mappingRole: 'opening_balance_equity_credit',
        accountId: mapping['equityAccount'] as String,
        personId: null,
        obligationId: null,
        debit: 0,
        credit: amountRial,
        now: now,
      );
    } else {
      await _insertJournalLine(
        storeId: storeId,
        journalId: journalId,
        lineNo: 1,
        mappingRole: 'opening_balance_equity_debit',
        accountId: mapping['equityAccount'] as String,
        personId: null,
        obligationId: null,
        debit: amountRial,
        credit: 0,
        now: now,
      );
      await _insertJournalLine(
        storeId: storeId,
        journalId: journalId,
        lineNo: 2,
        mappingRole: 'supplier_opening_payable',
        accountId: mapping['roleAccount'] as String,
        personId: personId,
        obligationId: obligationId,
        debit: 0,
        credit: amountRial,
        now: now,
      );
    }
    await _assertBalanced(storeId, journalId, amountRial);
    await _stage('journal_lines_created');

    // Schema guards (0019/0004) re-validate active mapping, effective date
    // and period containment at the draft→posted transition.
    await _db.exec(
      "UPDATE journal_entries SET status = 'posted', posted_at_utc_us = ?"
      ' WHERE store_id = ? AND id = ?',
      [now, storeId, journalId],
    );
    await _stage('journal_posted');
    final finalNumber =
        await _allocateFinalNumber(storeId, documentId, effectiveDate.year);

    // FK-backed finalization link (migration 0008): the lifecycle event must
    // point back at this exact draft document.
    await _db.exec(
      'INSERT INTO document_finalization_links(id, store_id, document_id,'
      ' business_event_id, created_at_utc_us) VALUES (?, ?, ?, ?, ?)',
      [newId(), storeId, documentId, finalizeEventId, now],
    );

    await _db.exec(
      "UPDATE documents SET status = 'finalized', final_number = ?,"
      ' finalized_event_id = ?, updated_at_utc_us = ?, version = version + 1'
      ' WHERE store_id = ? AND id = ?',
      [finalNumber, finalizeEventId, now, storeId, documentId],
    );
    await _stage('document_finalized');
    await _db.exec(
      'INSERT INTO audit_events(id, store_id, business_event_id, action,'
      ' actor_id, after_json, recorded_at_utc_us)'
      " VALUES (?, ?, ?, 'opening_balance_posted', ?, ?, ?)",
      [
        newId(),
        storeId,
        eventId,
        actorId,
        // M4-TECH-02: the audit payload is built with dart:convert so any
        // source reference stays valid, escapable JSON.
        jsonEncode(<String, Object?>{
          'document_id': documentId,
          'journal_entry_id': journalId,
          'obligation_id': obligationId,
          'person_id': personId,
          'role': role,
          'amount_rial': amountRial,
          'effective_jy': effectiveDate.year,
          'effective_jm': effectiveDate.month,
          'effective_jd': effectiveDate.day,
          'mapping_version_id': mapping['versionId'],
          'final_number': finalNumber,
          'source_reference': sourceReference ?? '',
        }),
        now,
      ],
    );
    return OpeningBalanceResult(
      posted: true,
      eventId: eventId,
      documentId: documentId,
      journalEntryId: journalId,
      obligationId: obligationId,
      finalNumber: finalNumber,
    );
  }

  /// Reverses a posted opening balance through the linked, auditable D-115
  /// path (PSL §6.3): a new `document_reversed` event with
  /// `reverses_event_id` set, the exact opposite journal lines, the opposite
  /// person ledger entry and the obligation marked reversed. The original
  /// event, document, ledger row and posted journal are never mutated.
  Future<OpeningBalanceResult> reverse({
    required String storeId,
    required String originalEventId,
    required PersianDate effectiveDate,
    required String reason,
    required String? actorId,
    required String idempotencyKey,
  }) async {
    if (reason.trim().isEmpty) {
      throw const OperationRejectedException(
          'دلیل اصلاح مانده افتتاحیه الزامی است');
    }
    final original = await _db.queryOne(
      "SELECT id, document_id, payload_hash FROM business_events"
      ' WHERE store_id = ? AND id = ? AND event_type = ?',
      [storeId, originalEventId, 'opening_balance'],
    );
    if (original == null) {
      throw const OperationRejectedException(
          'رویداد مانده افتتاحیه مرجع یافت نشد');
    }
    final postedJournal = await _db.queryOne(
      "SELECT je.id FROM journal_entries je"
      ' JOIN documents d ON d.store_id = je.store_id'
      '  AND d.finalized_event_id = je.business_event_id'
      ' WHERE je.store_id = ? AND d.id = ?'
      " AND je.status = 'posted'",
      [storeId, original['document_id'] as String?],
    );
    if (postedJournal == null) {
      throw const OperationRejectedException(
          'سند دفترکل قطعی برای مانده افتتاحیه مرجع یافت نشد');
    }
    final originalEntry = await _db.queryOne(
      'SELECT id, person_id, obligation_id, debit_rial, credit_rial,'
      ' effective_jy, effective_jm, effective_jd FROM person_ledger_entries'
      ' WHERE store_id = ? AND business_event_id = ?',
      [storeId, originalEventId],
    );
    if (originalEntry == null) {
      throw const OperationRejectedException(
          'ردیف دفتر شخص برای مانده افتتاحیه مرجع یافت نشد');
    }
    final amountRial = originalEntry['debit_rial'] as int;
    final isCustomer = amountRial > 0;
    final reversalAmount =
        isCustomer ? amountRial : originalEntry['credit_rial'] as int;
    final obligationId = originalEntry['obligation_id'] as String?;

    // Check an existing request BEFORE the one-reversal guard and period
    // validation. A retry with the same key/payload must return its original
    // result even after the period is closed or the original is already
    // reversed; a reused key with another payload/operation is a conflict.
    final payload = {
      'reverses_event_id': originalEventId,
      'amount_rial': reversalAmount,
      'effective_jy': effectiveDate.year,
      'effective_jm': effectiveDate.month,
      'effective_jd': effectiveDate.day,
    };
    final existingReversal = await _db.queryOne(
      'SELECT id, event_type, reverses_event_id, payload_hash'
      ' FROM business_events WHERE store_id = ? AND idempotency_key = ?',
      [storeId, idempotencyKey],
    );
    if (existingReversal != null) {
      if (existingReversal['event_type'] != 'document_reversed' ||
          existingReversal['reverses_event_id'] != originalEventId ||
          existingReversal['payload_hash'] !=
              IdempotencyService.payloadHash(payload)) {
        throw IdempotencyConflictException(idempotencyKey);
      }
      return _resultFor(existingReversal['id'] as String, reversed: true);
    }

    // One reversal per event (D-115; migration 0005 unique index backs this).
    final priorReversal = await _db.queryOne(
      "SELECT id FROM business_events WHERE store_id = ?"
      " AND reverses_event_id = ? AND event_type = 'document_reversed'",
      [storeId, originalEventId],
    );
    if (priorReversal != null) {
      throw const OperationRejectedException(
          'این مانده افتتاحیه قبلاً اصلاح شده است');
    }

    final period = await _requireOpenPeriod(storeId, effectiveDate);
    final mapping = await _requireActiveReversalMapping(storeId);
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    final documentId = original['document_id'] as String?;
    final (eventId, alreadyRecorded) =
        await IdempotencyService(_db).recordEvent(
      storeId: storeId,
      eventType: 'document_reversed',
      idempotencyKey: idempotencyKey,
      payload: payload,
      effectiveDate: effectiveDate,
      documentId: documentId,
      actorId: actorId,
      reversesEventId: originalEventId,
    );
    if (alreadyRecorded) {
      return _resultFor(eventId, reversed: true);
    }

    final journalId = newId();
    await _db.exec(
      'INSERT INTO journal_entries(id, store_id, business_event_id,'
      ' financial_period_id, mapping_version_id, status, created_at_utc_us)'
      " VALUES (?, ?, ?, ?, ?, 'draft', ?)",
      [
        journalId,
        storeId,
        eventId,
        period['id'] as String,
        mapping['versionId'] as String,
        now
      ],
    );
    // The exact opposite lines of the original posting (D-165 clause 13).
    // Customer reversal: credit 1100 / debit 3010. Supplier reversal:
    // credit 3010 / debit 2000.
    if (isCustomer) {
      await _insertJournalLine(
        storeId: storeId,
        journalId: journalId,
        lineNo: 1,
        mappingRole: 'customer_opening_receivable_reversal',
        accountId: mapping['customerReceivableAccount'] as String,
        personId: null,
        obligationId: obligationId,
        debit: 0,
        credit: reversalAmount,
        now: now,
      );
      await _insertJournalLine(
        storeId: storeId,
        journalId: journalId,
        lineNo: 2,
        mappingRole: 'opening_balance_equity_reversal_debit',
        accountId: mapping['equityDebitAccount'] as String,
        personId: null,
        obligationId: null,
        debit: reversalAmount,
        credit: 0,
        now: now,
      );
    } else {
      await _insertJournalLine(
        storeId: storeId,
        journalId: journalId,
        lineNo: 1,
        mappingRole: 'opening_balance_equity_reversal_credit',
        accountId: mapping['equityCreditAccount'] as String,
        personId: null,
        obligationId: null,
        debit: 0,
        credit: reversalAmount,
        now: now,
      );
      await _insertJournalLine(
        storeId: storeId,
        journalId: journalId,
        lineNo: 2,
        mappingRole: 'supplier_opening_payable_reversal',
        accountId: mapping['supplierPayableAccount'] as String,
        personId: null,
        obligationId: obligationId,
        debit: reversalAmount,
        credit: 0,
        now: now,
      );
    }
    await _assertBalanced(storeId, journalId, reversalAmount);
    await _db.exec(
      "UPDATE journal_entries SET status = 'posted', posted_at_utc_us = ?"
      ' WHERE store_id = ? AND id = ?',
      [now, storeId, journalId],
    );
    await _db.exec(
      'INSERT INTO person_ledger_entries(id, store_id, person_id,'
      ' business_event_id, obligation_id, debit_rial, credit_rial,'
      ' effective_jy, effective_jm, effective_jd, created_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        newId(),
        storeId,
        originalEntry['person_id'],
        eventId,
        obligationId,
        isCustomer ? 0 : reversalAmount,
        isCustomer ? reversalAmount : 0,
        effectiveDate.year,
        effectiveDate.month,
        effectiveDate.day,
        now,
      ],
    );
    if (obligationId != null) {
      await _db.exec(
        "UPDATE obligations SET status = 'reversed'"
        ' WHERE store_id = ? AND id = ?',
        [storeId, obligationId],
      );
    }
    await _db.exec(
      'INSERT INTO audit_events(id, store_id, business_event_id, action,'
      ' actor_id, reason, before_json, after_json, recorded_at_utc_us)'
      " VALUES (?, ?, ?, 'opening_balance_reversed', ?, ?, ?, ?, ?)",
      [
        newId(),
        storeId,
        eventId,
        actorId,
        reason.trim(),
        // M4-TECH-02: serialized with dart:convert, never interpolated.
        jsonEncode(<String, Object?>{
          'opening_event_id': originalEventId,
          'amount_rial': reversalAmount,
        }),
        jsonEncode(<String, Object?>{
          'reversal_journal_id': journalId,
          'reverses_event_id': originalEventId,
          'effective_jy': effectiveDate.year,
          'effective_jm': effectiveDate.month,
          'effective_jd': effectiveDate.day,
        }),
        now,
      ],
    );
    return OpeningBalanceResult(
      posted: true,
      eventId: eventId,
      documentId: documentId,
      journalEntryId: journalId,
      obligationId: obligationId,
    );
  }

  Map<String, Object?> _payload(
    String personId,
    String role,
    int amountRial,
    PersianDate effectiveDate,
    String? sourceReference,
  ) =>
      {
        'person_id': personId,
        'role': role,
        'amount_rial': amountRial,
        'effective_jy': effectiveDate.year,
        'effective_jm': effectiveDate.month,
        'effective_jd': effectiveDate.day,
        'source_reference': (sourceReference ?? '').trim(),
      };

  /// D-165 clause 8: one effective opening entry per person-role.
  Future<void> _requireNoPriorOpening(
      String storeId, String personId, String role) async {
    final direction =
        role == 'customer' ? 'person_owes_store' : 'store_owes_person';
    final row = await _db.queryOne(
      'SELECT 1 FROM person_ledger_entries le'
      ' JOIN business_events e ON e.store_id = le.store_id'
      '  AND e.id = le.business_event_id AND e.event_type = ?'
      ' LEFT JOIN obligations o ON o.store_id = le.store_id'
      '  AND o.id = le.obligation_id'
      ' WHERE le.store_id = ? AND le.person_id = ? AND o.direction = ?'
      ' AND NOT EXISTS (SELECT 1 FROM business_events rev'
      '  WHERE rev.store_id = e.store_id AND rev.reverses_event_id = e.id'
      "  AND rev.event_type = 'document_reversed')"
      ' LIMIT 1',
      ['opening_balance', storeId, personId, direction],
    );
    if (row != null) {
      throw const OperationRejectedException(
          'برای این شخص و نقش، یک مانده افتتاحیه مؤثر قبلاً ثبت شده است (D-165)');
    }
  }

  /// D-165 clause 7: the role account must have no financial activity before
  /// its first ordinary transaction. Entries of the OTHER role's opening
  /// balance do not count as ordinary activity, so a dual-role person can
  /// record each opening independently. Implemented fail-closed: ANY
  /// non-opening ledger entry blocks the one-time action.
  Future<void> _requireNoRoleActivity(
      String storeId, String personId, String role) async {
    // Installment debt is customer-role financial activity just like a
    // receivable; it must also block a late opening-balance insertion.
    final primaryKinds = role == 'customer'
        ? ['receivable', 'installment']
        : ['payable', 'payable'];
    final secondaryKind =
        role == 'customer' ? 'person_credit' : 'supplier_advance';
    final overpaymentDirection =
        role == 'customer' ? 'store_owes_person' : 'person_owes_store';
    final row = await _db.queryOne(
      'SELECT 1 FROM person_ledger_entries le'
      ' JOIN business_events e ON e.store_id = le.store_id'
      '  AND e.id = le.business_event_id'
      ' LEFT JOIN obligations o ON o.store_id = le.store_id'
      '  AND o.id = le.obligation_id'
      ' WHERE le.store_id = ? AND le.person_id = ?'
      " AND e.event_type <> 'opening_balance'"
      ' AND NOT (e.event_type = \'document_reversed\' AND EXISTS ('
      '  SELECT 1 FROM business_events original'
      '  WHERE original.store_id = e.store_id'
      '   AND original.id = e.reverses_event_id'
      "   AND original.event_type = 'opening_balance'))"
      ' AND (le.obligation_id IS NULL OR o.obligation_kind IN (?, ?)'
      '  OR o.obligation_kind = ? OR (o.obligation_kind = ?'
      '   AND o.direction = ?))'
      ' LIMIT 1',
      [
        storeId,
        personId,
        primaryKinds[0],
        primaryKinds[1],
        secondaryKind,
        'overpayment_pending',
        overpaymentDirection
      ],
    );
    if (row != null) {
      throw const OperationRejectedException(
          'ثبت مانده افتتاحیه پس از شروع فعالیت مالی حساب شخص مجاز نیست (D-165)');
    }
  }

  /// D-165 clause 14: a valid OPEN financial period containing the date.
  Future<Map<String, Object?>> _requireOpenPeriod(
      String storeId, PersianDate date) async {
    final row = await _db.queryOne(
      'SELECT id, status FROM financial_periods'
      ' WHERE store_id = ?'
      ' AND (start_jy, start_jm, start_jd) <= (?, ?, ?)'
      ' AND (?, ?, ?) <= (end_jy, end_jm, end_jd)',
      [
        storeId,
        date.year,
        date.month,
        date.day,
        date.year,
        date.month,
        date.day,
      ],
    );
    if (row == null) {
      throw const OperationRejectedException(
          'دوره مالی معتبری برای تاریخ سند یافت نشد');
    }
    if (row['status'] != 'open') {
      throw const OperationRejectedException(
          'ثبت در دوره مالی بسته‌شده مجاز نیست (D-115)');
    }
    return row;
  }

  /// D-165 clauses 6 and 14: the store's ACTIVE mapping version must carry
  /// the opening_balance roles for the requested direction (template v3).
  Future<Map<String, Object?>> _requireActiveMapping(
      String storeId, String role) async {
    final version = await _db.queryOne(
      "SELECT id FROM account_mapping_versions"
      " WHERE store_id = ? AND status = 'active'",
      [storeId],
    );
    if (version == null) {
      throw const OperationRejectedException(
          'نسخه نگاشت حساب فعال وجود ندارد؛ ثبت مالی مسدود است (D-123/D-165)');
    }
    final receivableRole = role == 'customer'
        ? 'customer_opening_receivable'
        : 'supplier_opening_payable';
    final equityRole = role == 'customer'
        ? 'opening_balance_equity_credit'
        : 'opening_balance_equity_debit';
    final rows = await _db.query(
      'SELECT line_role, ledger_account_id FROM account_mappings'
      ' WHERE store_id = ? AND mapping_version_id = ?'
      " AND event_type = 'document_finalized' AND line_role IN (?, ?)",
      [storeId, version['id'] as String, receivableRole, equityRole],
    );
    String? receivableAccount;
    String? equityAccount;
    for (final row in rows) {
      if (row['line_role'] == receivableRole) {
        receivableAccount = row['ledger_account_id'] as String;
      }
      if (row['line_role'] == equityRole) {
        equityAccount = row['ledger_account_id'] as String;
      }
    }
    if (receivableAccount == null || equityAccount == null) {
      throw const OperationRejectedException(
          'نگاشت رویداد مانده افتتاحیه در نسخه فعال موجود نیست (D-165)');
    }
    return {
      'versionId': version['id'] as String,
      'roleAccount': receivableAccount,
      'equityAccount': equityAccount,
    };
  }

  Future<Map<String, Object?>> _requireActiveReversalMapping(
      String storeId) async {
    final version = await _db.queryOne(
      "SELECT id FROM account_mapping_versions"
      " WHERE store_id = ? AND status = 'active'",
      [storeId],
    );
    if (version == null) {
      throw const OperationRejectedException(
          'نسخه نگاشت حساب فعال وجود ندارد؛ ثبت مالی مسدود است (D-123/D-165)');
    }
    final rows = await _db.query(
      "SELECT line_role, ledger_account_id FROM account_mappings"
      ' WHERE store_id = ? AND mapping_version_id = ?'
      " AND event_type = 'document_reversed'"
      " AND line_role IN ('customer_opening_receivable_reversal',"
      " 'opening_balance_equity_reversal_debit',"
      " 'opening_balance_equity_reversal_credit',"
      " 'supplier_opening_payable_reversal')",
      [storeId, version['id'] as String],
    );
    final byRole = {
      for (final row in rows)
        row['line_role'] as String: row['ledger_account_id'] as String,
    };
    final equityDebit = byRole['opening_balance_equity_reversal_debit'];
    final equityCredit = byRole['opening_balance_equity_reversal_credit'];
    final customerReceivable = byRole['customer_opening_receivable_reversal'];
    final supplierPayable = byRole['supplier_opening_payable_reversal'];
    if (equityDebit == null ||
        equityCredit == null ||
        customerReceivable == null ||
        supplierPayable == null) {
      throw const OperationRejectedException(
          'نگاشت اصلاح مانده افتتاحیه در نسخه فعال موجود نیست (D-165)');
    }
    return {
      'versionId': version['id'] as String,
      'equityAccount': equityCredit, // resolved per direction below
      'roleAccount': customerReceivable,
      'equityDebitAccount': equityDebit,
      'equityCreditAccount': equityCredit,
      'customerReceivableAccount': customerReceivable,
      'supplierPayableAccount': supplierPayable,
    };
  }

  Future<void> _insertJournalLine({
    required String storeId,
    required String journalId,
    required int lineNo,
    required String mappingRole,
    required String accountId,
    required String? personId,
    required String? obligationId,
    required int debit,
    required int credit,
    required int now,
  }) async {
    await _db.exec(
      'INSERT INTO journal_lines(id, store_id, journal_entry_id, line_no,'
      ' ledger_account_id, mapping_role, person_id, obligation_id,'
      ' debit_rial, credit_rial, created_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        newId(),
        storeId,
        journalId,
        lineNo,
        accountId,
        mappingRole,
        personId,
        obligationId,
        debit,
        credit,
        now,
      ],
    );
  }

  Future<void> _assertBalanced(
      String storeId, String journalId, int amountRial) async {
    final row = await _db.queryOne(
      'SELECT COALESCE(SUM(debit_rial), 0) AS dr,'
      ' COALESCE(SUM(credit_rial), 0) AS cr FROM journal_lines'
      ' WHERE store_id = ? AND journal_entry_id = ?',
      [storeId, journalId],
    );
    final dr = row?['dr'] as int? ?? 0;
    final cr = row?['cr'] as int? ?? 0;
    if (dr != cr || dr != amountRial || dr <= 0) {
      throw const OperationRejectedException(
          'سند دفترکل متوازن نیست؛ ثبت متوقف شد (D-114)');
    }
  }

  /// D-125: year-scoped sequence plus an immutable, audited number
  /// allocation row, consumed while the document is still a draft. The first
  /// allocation of a sequence whose prefix is empty stamps the approved
  /// «OB-» prefix so final numbers stay unique across document types.
  Future<String> _allocateFinalNumber(
      String storeId, String documentId, int jy) async {
    final scopeKey = 'jalali:$jy';
    final seq = await _db.queryOne(
      'SELECT id, prefix, next_number, padding_width FROM numbering_sequences'
      ' WHERE store_id = ? AND document_type = ? AND jalali_year = ?',
      [storeId, 'opening_balance', jy],
    );
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    String seqId;
    int number;
    String prefix;
    int padding;
    if (seq == null) {
      seqId = newId();
      prefix = 'OB-';
      number = 1;
      padding = 0;
      await _db.exec(
        'INSERT INTO numbering_sequences(id, store_id, document_type,'
        ' scope_key, prefix, next_number, padding_width, updated_at_utc_us,'
        ' jalali_year) VALUES (?, ?, ?, ?, ?, 1, ?, ?, ?)',
        [seqId, storeId, 'opening_balance', scopeKey, prefix, padding, now, jy],
      );
    } else {
      seqId = seq['id'] as String;
      number = seq['next_number'] as int;
      padding = seq['padding_width'] as int;
      prefix = seq['prefix'] as String;
      if (prefix.isEmpty) prefix = 'OB-';
    }
    // Consume the sequence atomically, then record the immutable allocation
    // (migration 0011 validates the draft document, the annual scope and
    // the strictly increasing consumption).
    await _db.exec(
      'UPDATE numbering_sequences SET next_number = ?, prefix = ?,'
      ' updated_at_utc_us = ? WHERE store_id = ? AND id = ?'
      ' AND next_number = ?',
      [number + 1, prefix, now, storeId, seqId, number],
    );
    final digits =
        padding > 0 ? number.toString().padLeft(padding, '0') : '$number';
    final finalNumber = '$prefix$digits';
    await _db.exec(
      'INSERT INTO document_number_allocations(id, store_id, document_id,'
      ' numbering_sequence_id, document_type, jalali_year, sequence_number,'
      ' final_number, allocated_at_utc_us)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        newId(),
        storeId,
        documentId,
        seqId,
        'opening_balance',
        jy,
        number,
        finalNumber,
        now,
      ],
    );
    return finalNumber;
  }

  Future<OpeningBalanceResult> _resultFor(String eventId,
      {bool reversed = false}) async {
    final event = await _db.queryOne(
      'SELECT document_id FROM business_events WHERE id = ?',
      [eventId],
    );
    String? journalId;
    String? finalNumber;
    final documentId = event?['document_id'] as String?;
    if (documentId != null) {
      final doc = await _db.queryOne(
        'SELECT final_number, finalized_event_id FROM documents WHERE id = ?',
        [documentId],
      );
      finalNumber = doc?['final_number'] as String?;
      if (reversed) {
        final journal = await _db.queryOne(
          'SELECT id FROM journal_entries WHERE business_event_id = ?',
          [eventId],
        );
        journalId = journal?['id'] as String?;
      } else {
        final finalizedEventId = doc?['finalized_event_id'] as String?;
        if (finalizedEventId != null) {
          final journal = await _db.queryOne(
            'SELECT id FROM journal_entries WHERE business_event_id = ?',
            [finalizedEventId],
          );
          journalId = journal?['id'] as String?;
        }
      }
    }
    final ledger = await _db.queryOne(
      'SELECT obligation_id FROM person_ledger_entries'
      ' WHERE business_event_id = ?',
      [eventId],
    );
    return OpeningBalanceResult(
      posted: true,
      eventId: eventId,
      documentId: documentId,
      journalEntryId: journalId,
      obligationId: ledger?['obligation_id'] as String?,
      finalNumber: finalNumber,
    );
  }
}

/// Command use case: post one opening balance (D-165 clauses 1–14).
class PostOpeningBalanceUseCase
    extends TransactionalUseCase<OpeningBalanceResult> {
  PostOpeningBalanceUseCase(
    super.db, {
    required this.input,
    this.debugFailurePoint,
  });

  final PostOpeningBalanceInput input;

  /// Test-only staged-failure hook (see [OpeningBalancePoster]).
  final Future<void> Function(String stage)? debugFailurePoint;

  @override
  Future<OpeningBalanceResult> action() =>
      OpeningBalancePoster(db, debugFailurePoint: debugFailurePoint).post(
        storeId: input.storeId,
        personId: input.personId,
        role: input.role,
        amountRial: input.amountRial,
        effectiveDate: input.effectiveDate,
        sourceReference: input.sourceReference,
        actorId: input.actorId,
        idempotencyKey: input.idempotencyKey,
      );
}

class PostOpeningBalanceInput {
  const PostOpeningBalanceInput({
    required this.storeId,
    required this.personId,
    required this.role,
    required this.amountRial,
    required this.effectiveDate,
    this.sourceReference,
    this.actorId,
    required this.idempotencyKey,
  });

  final String storeId;
  final String personId;

  /// 'customer' (opening receivable) or 'supplier' (opening payable).
  final String role;
  final int amountRial;
  final PersianDate effectiveDate;

  /// D-165 clause 11 source/setup reference, kept on the document and audit.
  final String? sourceReference;
  final String? actorId;
  final String idempotencyKey;
}

/// Command use case: reverse one posted opening balance through the linked,
/// auditable correction path (D-165 clause 13, D-115).
class ReverseOpeningBalanceUseCase
    extends TransactionalUseCase<OpeningBalanceResult> {
  ReverseOpeningBalanceUseCase(super.db, {required this.input});

  final ReverseOpeningBalanceInput input;

  @override
  Future<OpeningBalanceResult> action() => OpeningBalancePoster(db).reverse(
        storeId: input.storeId,
        originalEventId: input.originalEventId,
        effectiveDate: input.effectiveDate,
        reason: input.reason,
        actorId: input.actorId,
        idempotencyKey: input.idempotencyKey,
      );
}

class ReverseOpeningBalanceInput {
  const ReverseOpeningBalanceInput({
    required this.storeId,
    required this.originalEventId,
    required this.effectiveDate,
    required this.reason,
    this.actorId,
    required this.idempotencyKey,
  });

  final String storeId;
  final String originalEventId;
  final PersianDate effectiveDate;
  final String reason;
  final String? actorId;
  final String idempotencyKey;
}
