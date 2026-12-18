// Module 4 read side and customer-group management (D-156).
//
// Every balance, summary and statement value here is derived from the
// authoritative tables/views (v_person_balances, person_ledger_entries,
// documents, obligations). The UI never computes or stores a balance of its
// own (person-account.md §1, D-151): customer receivable and supplier
// payable contexts stay separate for dual-role people and are never netted.
library;

import '../../../core/database/app_database.dart';
import '../../../core/database/db_access.dart';
import '../../../core/database/db_exception.dart';
import '../../../core/date_time/persian_date.dart';
import '../../../core/ids/ids.dart';
import '../../../core/usecase/transactional_usecase.dart';

/// One people-list row with its authoritative balance context.
class PeopleListRow {
  const PeopleListRow({
    required this.id,
    required this.displayName,
    required this.personKind,
    required this.isArchived,
    required this.roles,
    required this.debitRial,
    required this.creditRial,
    required this.netBalanceRial,
    this.lastTransactionJy,
    this.lastTransactionJm,
    this.lastTransactionJd,
    this.customerGroupId,
    this.customerGroupName,
  });

  final String id;
  final String displayName;
  final String personKind;
  final bool isArchived;
  final List<String> roles;
  final int debitRial;
  final int creditRial;
  final int netBalanceRial;
  final int? lastTransactionJy;
  final int? lastTransactionJm;
  final int? lastTransactionJd;
  final String? customerGroupId;
  final String? customerGroupName;
}

/// Approved people-list summary: gross customer receivables and gross
/// supplier payables shown separately, never netted.
class PeopleListSummary {
  const PeopleListSummary({
    required this.count,
    required this.totalReceivableRial,
    required this.totalPayableRial,
  });

  final int count;

  /// Sum of positive net balances (the person owes the store).
  final int totalReceivableRial;

  /// Sum of negative net balances magnitudes (the store owes the person).
  final int totalPayableRial;
}

enum PeopleFilter { all, customers, suppliers, debtors, creditors }

enum PeopleSort { nameAsc, balanceDesc, lastTransactionDesc }

/// The people list with Persian/Arabic-normalized search over name and
/// phone, the approved filters, sorts and the authoritative balance row.
class PeopleListRepository {
  PeopleListRepository(this._db);

  final AppDatabase _db;

  /// Persian/Arabic digit + letter normalization for search (persian-ui).
  static String normalizeSearch(String raw) {
    final String arabicYeh = String.fromCharCode(0x064A); // ي
    final String arabicKaf = String.fromCharCode(0x0643); // ك
    final String persianYeh = String.fromCharCode(0x06CC); // ی
    final String persianKaf = String.fromCharCode(0x06A9); // ک
    final buffer = StringBuffer();
    for (final codeUnit in raw.runes) {
      final ch = String.fromCharCode(codeUnit);
      final persianIndex = '۰۱۲۳۴۵۶۷۸۹'.indexOf(ch);
      final arabicIndex = '٠١٢٣٤٥٦٧٨٩'.indexOf(ch);
      if (persianIndex >= 0) {
        buffer.write('$persianIndex');
      } else if (arabicIndex >= 0) {
        buffer.write('$arabicIndex');
      } else if (ch == arabicYeh) {
        buffer.write(persianYeh);
      } else if (ch == arabicKaf) {
        buffer.write(persianKaf);
      } else if (codeUnit >= 0x2000 && codeUnit <= 0x206F) {
        continue;
      } else {
        buffer.write(ch);
      }
    }
    return buffer.toString().trim();
  }

  Future<(List<PeopleListRow>, PeopleListSummary)> query(
    String storeId, {
    String searchText = '',
    PeopleFilter filter = PeopleFilter.all,
    PeopleSort sort = PeopleSort.nameAsc,
    bool archivedOnly = false,
  }) async {
    final normalized = normalizeSearch(searchText);
    final rows = await _db.query(
      'SELECT p.id, p.display_name, p.person_kind, p.is_archived,'
      ' p.customer_group_id, g.name AS group_name,'
      ' COALESCE(b.debit_rial, 0) AS debit_rial,'
      ' COALESCE(b.credit_rial, 0) AS credit_rial,'
      ' COALESCE(b.net_balance_rial, 0) AS net_balance_rial,'
      ' (SELECT MAX(e.effective_jy * 10000 + e.effective_jm * 100 + e.effective_jd)'
      "   FROM person_ledger_entries e WHERE e.store_id = p.store_id"
      '   AND e.person_id = p.id) AS last_txn_key,'
      ' (SELECT GROUP_CONCAT(r.role) FROM person_roles r'
      '   WHERE r.store_id = p.store_id AND r.person_id = p.id'
      '   ORDER BY r.role) AS roles_csv'
      ' FROM persons p'
      ' LEFT JOIN v_person_balances b ON b.store_id = p.store_id'
      '  AND b.person_id = p.id'
      ' LEFT JOIN customer_groups g ON g.store_id = p.store_id'
      '  AND g.id = p.customer_group_id'
      ' WHERE p.store_id = ? AND p.is_archived = ?',
      [storeId, archivedOnly ? 1 : 0],
    );

    var list = <PeopleListRow>[];
    for (final row in rows) {
      final rolesCsv = (row['roles_csv'] as String?) ?? '';
      final roles = rolesCsv.split(',').where((r) => r.isNotEmpty).toList();
      final txnKey = row['last_txn_key'] as int?;
      final item = PeopleListRow(
        id: row['id'] as String,
        displayName: row['display_name'] as String,
        personKind: row['person_kind'] as String,
        isArchived: (row['is_archived'] as int) == 1,
        roles: roles,
        debitRial: row['debit_rial'] as int,
        creditRial: row['credit_rial'] as int,
        netBalanceRial: row['net_balance_rial'] as int,
        lastTransactionJy: txnKey == null ? null : txnKey ~/ 10000,
        lastTransactionJm: txnKey == null ? null : (txnKey ~/ 100) % 100,
        lastTransactionJd: txnKey == null ? null : txnKey % 100,
        customerGroupId: row['customer_group_id'] as String?,
        customerGroupName: row['group_name'] as String?,
      );
      // Search: name or any phone, normalized on the Dart side.
      if (normalized.isNotEmpty) {
        final nameMatch =
            normalizeSearch(item.displayName).contains(normalized);
        var phoneMatch = false;
        if (!nameMatch) {
          final contacts = await _db.query(
            "SELECT contact_value FROM person_contacts WHERE store_id = ?"
            " AND person_id = ? AND contact_type IN ('phone','mobile')",
            [storeId, item.id],
          );
          phoneMatch = contacts.any((c) =>
              normalizeSearch((c['contact_value'] as String?) ?? '')
                  .contains(normalized));
        }
        if (!nameMatch && !phoneMatch) continue;
      }
      switch (filter) {
        case PeopleFilter.all:
          break;
        case PeopleFilter.customers:
          if (!item.roles.contains('customer')) continue;
        case PeopleFilter.suppliers:
          if (!item.roles.contains('supplier')) continue;
        case PeopleFilter.debtors:
          if (item.netBalanceRial <= 0) continue;
        case PeopleFilter.creditors:
          if (item.netBalanceRial >= 0) continue;
      }
      list.add(item);
    }

    int balanceKey(PeopleListRow r) => r.netBalanceRial;
    int txnKey(PeopleListRow r) =>
        (r.lastTransactionJy ?? 0) * 10000 +
        (r.lastTransactionJm ?? 0) * 100 +
        (r.lastTransactionJd ?? 0);
    switch (sort) {
      case PeopleSort.nameAsc:
        list.sort((a, b) => a.displayName.compareTo(b.displayName));
      case PeopleSort.balanceDesc:
        list.sort((a, b) => balanceKey(b).compareTo(balanceKey(a)));
      case PeopleSort.lastTransactionDesc:
        list.sort((a, b) => txnKey(b).compareTo(txnKey(a)));
    }

    final receivable = list.fold<int>(
        0, (sum, r) => sum + (r.netBalanceRial > 0 ? r.netBalanceRial : 0));
    final payable = list.fold<int>(
        0, (sum, r) => sum + (r.netBalanceRial < 0 ? -r.netBalanceRial : 0));
    return (
      list,
      PeopleListSummary(
        count: list.length,
        totalReceivableRial: receivable,
        totalPayableRial: payable,
      ),
    );
  }
}

/// One authoritative statement row with the domain-supplied running balance.
class PersonStatementRow {
  const PersonStatementRow({
    required this.entryId,
    required this.eventType,
    required this.effectiveJy,
    required this.effectiveJm,
    required this.effectiveJd,
    required this.debitRial,
    required this.creditRial,
    required this.runningBalanceRial,
    required this.isOpeningBalance,
    required this.isReversal,
    this.documentId,
    this.finalNumber,
    this.obligationDirection,
  });

  final String entryId;
  final String eventType;
  final int effectiveJy;
  final int effectiveJm;
  final int effectiveJd;
  final int debitRial;
  final int creditRial;
  final int runningBalanceRial;
  final bool isOpeningBalance;
  final bool isReversal;
  final String? documentId;
  final String? finalNumber;
  final String? obligationDirection;
}

/// The person statement projection: deterministic order (effective date,
/// then the stable posting sequence, then the id — D-117) with the running
/// balance derived here from the authoritative rows only.
class PersonStatementRepository {
  PersonStatementRepository(this._db);

  final AppDatabase _db;

  Future<Set<String>> openingBalanceEligibleRoles(
      String storeId, String personId) async {
    final rows = await _db.query(
      'SELECT pr.role FROM person_roles pr'
      ' WHERE pr.store_id = ? AND pr.person_id = ?'
      " AND pr.role IN ('customer','supplier')"
      ' AND NOT EXISTS ('
      '  SELECT 1 FROM person_ledger_entries le'
      '  JOIN business_events ev ON ev.store_id = le.store_id'
      '   AND ev.id = le.business_event_id'
      '  LEFT JOIN obligations o ON o.store_id = le.store_id'
      '   AND o.id = le.obligation_id'
      '  WHERE le.store_id = pr.store_id AND le.person_id = pr.person_id'
      "   AND ev.event_type <> 'opening_balance'"
      '   AND NOT (ev.event_type = \'document_reversed\' AND EXISTS ('
      '    SELECT 1 FROM business_events original'
      '    WHERE original.store_id = ev.store_id'
      '     AND original.id = ev.reverses_event_id'
      "     AND original.event_type = 'opening_balance'))"
      '   AND (le.obligation_id IS NULL'
      '    OR (pr.role = \'customer\' AND o.obligation_kind IN (\'receivable\',\'person_credit\'))'
      '    OR (pr.role = \'supplier\' AND o.obligation_kind IN (\'payable\',\'supplier_advance\'))'
      '    OR (pr.role = \'customer\' AND o.obligation_kind = \'overpayment_pending\''
      '     AND o.direction = \'store_owes_person\')'
      '    OR (pr.role = \'supplier\' AND o.obligation_kind = \'overpayment_pending\''
      '     AND o.direction = \'person_owes_store\'))'
      ' )'
      ' AND NOT EXISTS ('
      '  SELECT 1 FROM person_ledger_entries opening'
      '  JOIN business_events opening_event'
      '   ON opening_event.store_id = opening.store_id'
      '   AND opening_event.id = opening.business_event_id'
      '  LEFT JOIN obligations opening_obligation'
      '   ON opening_obligation.store_id = opening.store_id'
      '   AND opening_obligation.id = opening.obligation_id'
      "  WHERE opening.store_id = pr.store_id AND opening.person_id = pr.person_id"
      "   AND opening_event.event_type = 'opening_balance'"
      '   AND ((pr.role = \'customer\' AND opening_obligation.direction = \'person_owes_store\')'
      '    OR (pr.role = \'supplier\' AND opening_obligation.direction = \'store_owes_person\'))'
      '   AND NOT EXISTS (SELECT 1 FROM business_events rev'
      '    WHERE rev.store_id = opening_event.store_id'
      '     AND rev.reverses_event_id = opening_event.id'
      "     AND rev.event_type = 'document_reversed')"
      ' )',
      [storeId, personId],
    );
    return rows.map((row) => row['role'] as String).toSet();
  }

  Future<List<PersonStatementRow>> statement(
    String storeId,
    String personId, {
    int? fromJy,
    int? fromJm,
    int? fromJd,
    int? toJy,
    int? toJm,
    int? toJd,
  }) async {
    final rows = await _db.query(
      'SELECT e.id AS entry_id, e.debit_rial, e.credit_rial,'
      ' e.effective_jy, e.effective_jm, e.effective_jd,'
      ' ev.event_type, ev.reverses_event_id,'
      ' d.id AS document_id, d.final_number, o.direction AS obligation_direction,'
      ' COALESCE(ev.stable_posting_sequence, 0) AS stable_seq'
      ' FROM person_ledger_entries e'
      ' JOIN business_events ev ON ev.store_id = e.store_id'
      '  AND ev.id = e.business_event_id'
      ' LEFT JOIN documents d ON d.store_id = ev.store_id'
      '  AND d.id = ev.document_id'
      ' LEFT JOIN obligations o ON o.store_id = e.store_id'
      '  AND o.id = e.obligation_id'
      ' WHERE e.store_id = ? AND e.person_id = ?'
      ' ORDER BY e.effective_jy, e.effective_jm, e.effective_jd, stable_seq,'
      ' e.id',
      [storeId, personId],
    );
    final all = <PersonStatementRow>[];
    var running = 0;
    for (final row in rows) {
      final debit = row['debit_rial'] as int;
      final credit = row['credit_rial'] as int;
      running += debit - credit;
      final jy = row['effective_jy'] as int;
      final jm = row['effective_jm'] as int;
      final jd = row['effective_jd'] as int;
      if (fromJy != null &&
          (jy * 10000 + jm * 100 + jd) <
              (fromJy * 10000 + fromJm! * 100 + fromJd!)) {
        continue;
      }
      if (toJy != null &&
          (jy * 10000 + jm * 100 + jd) > (toJy * 10000 + toJm! * 100 + toJd!)) {
        continue;
      }
      all.add(PersonStatementRow(
        entryId: row['entry_id'] as String,
        eventType: row['event_type'] as String,
        effectiveJy: jy,
        effectiveJm: jm,
        effectiveJd: jd,
        debitRial: debit,
        creditRial: credit,
        runningBalanceRial: running,
        isOpeningBalance: row['event_type'] == 'opening_balance',
        isReversal: row['reverses_event_id'] != null,
        documentId: row['document_id'] as String?,
        finalNumber: row['final_number'] as String?,
        obligationDirection: row['obligation_direction'] as String?,
      ));
    }
    return all;
  }
}

/// One customer group (D-156: store-defined names, no fixed system enums).
class CustomerGroupRow {
  const CustomerGroupRow({
    required this.id,
    required this.name,
    required this.isArchived,
    required this.memberCount,
  });

  final String id;
  final String name;
  final bool isArchived;
  final int memberCount;
}

class CustomerGroupRepository {
  CustomerGroupRepository(this._db);

  final AppDatabase _db;

  Future<List<CustomerGroupRow>> list(String storeId) async {
    final rows = await _db.query(
      'SELECT g.id, g.name, g.is_archived,'
      ' (SELECT COUNT(*) FROM persons p WHERE p.store_id = g.store_id'
      '  AND p.customer_group_id = g.id) AS member_count'
      ' FROM customer_groups g WHERE g.store_id = ? ORDER BY g.name',
      [storeId],
    );
    return [
      for (final row in rows)
        CustomerGroupRow(
          id: row['id'] as String,
          name: row['name'] as String,
          isArchived: (row['is_archived'] as int) == 1,
          memberCount: row['member_count'] as int,
        ),
    ];
  }
}

class SaveCustomerGroupInput {
  const SaveCustomerGroupInput({
    required this.storeId,
    required this.name,
    required this.today,
    this.groupId,
    this.renameTo,
    this.archive = false,
    this.actorId,
  });

  final String storeId;

  /// null = create.
  final String? groupId;
  final String name;
  final String? renameTo;
  final bool archive;
  final PersianDate today;
  final String? actorId;
}

/// Creates, renames or archives a store-defined customer group (D-156).
///
/// Archiving a group that still has assigned customers is REJECTED: D-156
/// does not settle the fate of the assignment and the implementation must
/// not infer a policy (Module 4 handoff §3.B stop rule). The owner decision
/// is reported as an open item instead.
class SaveCustomerGroupUseCase extends TransactionalUseCase<String> {
  SaveCustomerGroupUseCase(super.db, {required this.input});

  final SaveCustomerGroupInput input;

  @override
  Future<String> action() async {
    final name = input.name.trim();
    if (name.isEmpty && input.groupId == null) {
      throw const OperationRejectedException('نام گروه مشتری الزامی است');
    }
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    if (input.groupId == null) {
      final duplicate = await db.queryOne(
        'SELECT id FROM customer_groups WHERE store_id = ? AND name = ?',
        [input.storeId, name],
      );
      if (duplicate != null) {
        throw OperationRejectedException(
            'گروه مشتری با این نام از قبل وجود دارد');
      }
      final groupId = newId();
      await db.exec(
        'INSERT INTO customer_groups(id, store_id, name, is_archived,'
        ' created_at_utc_us, updated_at_utc_us) VALUES (?, ?, ?, 0, ?, ?)',
        [groupId, input.storeId, name, now, now],
      );
      return groupId;
    }
    final existing = await db.queryOne(
      'SELECT id, is_archived FROM customer_groups'
      ' WHERE store_id = ? AND id = ?',
      [input.storeId, input.groupId],
    );
    if (existing == null) {
      throw const OperationRejectedException('گروه مشتری یافت نشد');
    }
    if (input.archive) {
      final members = await db.scalar(
        'SELECT COUNT(*) FROM persons WHERE store_id = ?'
        ' AND customer_group_id = ?',
        [input.storeId, input.groupId],
      ) as int;
      if (members > 0) {
        throw OperationRejectedException(
            'بایگانی گروه با $members مشتری منتسب، بدون تصمیم مالک مجاز نیست (D-156)');
      }
      await db.exec(
        'UPDATE customer_groups SET is_archived = 1, updated_at_utc_us = ?'
        ' WHERE store_id = ? AND id = ?',
        [now, input.storeId, input.groupId],
      );
      return input.groupId!;
    }
    final renameTo = input.renameTo?.trim() ?? '';
    if (renameTo.isEmpty) {
      throw const OperationRejectedException('نام جدید گروه الزامی است');
    }
    final duplicate = await db.queryOne(
      'SELECT id FROM customer_groups WHERE store_id = ? AND name = ?'
      ' AND id <> ?',
      [input.storeId, renameTo, input.groupId],
    );
    if (duplicate != null) {
      throw OperationRejectedException(
          'گروه مشتری با این نام از قبل وجود دارد');
    }
    await db.exec(
      'UPDATE customer_groups SET name = ?, updated_at_utc_us = ?'
      ' WHERE store_id = ? AND id = ?',
      [renameTo, now, input.storeId, input.groupId],
    );
    return input.groupId!;
  }
}
