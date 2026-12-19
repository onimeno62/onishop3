// Module 4 read side and customer-group management (D-156).
//
// Every balance, summary and statement value here is derived from the
// authoritative tables (person_ledger_entries, obligations, documents) via
// the shared role-context classification below. The UI never computes or
// stores a balance of its own (person-account.md §1, D-151). Customer
// receivable and supplier payable contexts stay separate for dual-role
// people and are never netted (person-account-ledger-and-reconciliation.md
// §§2–3 and its approved decision 1; D-165 clause 3).
//
// Role-context classification (single source of truth for the list query,
// the per-person balances and the statement projection): a person ledger
// entry belongs to the CUSTOMER context when its obligation carries the
// approved customer-side classifications (receivable and installment debt,
// person credit, customer overpayment pending refund), and to the SUPPLIER
// context for the supplier-side ones (payable, supplier advance, supplier
// overpayment pending recovery). Entries whose obligation cannot be
// attributed to either role are counted as unclassified and are never
// silently dropped: the repositories report them and the UI suppresses the
// affected totals (person-account-ledger-and-reconciliation.md §8).
library;

import '../../../core/database/app_database.dart';
import '../../../core/database/db_access.dart';
import '../../../core/database/db_exception.dart';
import '../../../core/date_time/persian_date.dart';
import '../../../core/ids/ids.dart';
import '../../../core/usecase/transactional_usecase.dart';

/// SQL predicate fragments classifying a person ledger entry (aliased as
/// `e`, its obligation as `o`) into the customer or supplier context.
///
/// They implement the approved classifications of D-110/D-114 and the
/// role separation of person-account-ledger-and-reconciliation.md §3.1:
/// customer-side obligation kinds are `receivable` and `installment` debt
/// (installments exist only for customer credit sales), `person_credit`,
/// and a `overpayment_pending` the store owes back to the customer;
/// supplier-side kinds are `payable`, `supplier_advance`, and a
/// `overpayment_pending` the supplier owes back to the store. Entries with
/// no attributable obligation are classified as NULL and surface as the
/// fail-closed unclassified counters.
const String kCustomerContextPredicate =
    "(o.obligation_kind IN ('receivable','installment','person_credit')"
    " OR (o.obligation_kind = 'overpayment_pending'"
    " AND o.direction = 'store_owes_person'))";

const String kSupplierContextPredicate =
    "(o.obligation_kind IN ('payable','supplier_advance')"
    " OR (o.obligation_kind = 'overpayment_pending'"
    " AND o.direction = 'person_owes_store'))";

/// NULL-safe complement of both approved role classifications. This counts
/// missing obligations and any future/unsupported obligation classification
/// without relying on SQL three-valued NOT semantics.
const String kUnclassifiedContextPredicate =
    'NOT COALESCE(($kCustomerContextPredicate) OR '
    '($kSupplierContextPredicate), 0)';

/// Per-role balance components for one person, all derived in SQL from the
/// authoritative ledger (the UI never computes a balance).
///
/// Signs follow the store's perspective: a positive `customerOwedRial` is
/// receivable the customer owes the store; a positive `supplierPayableRial`
/// is the payable the store owes the supplier. `customerCreditRial`,
/// `supplierAdvanceRial` and the two overpayment figures are the approved
/// distinct classifications (D-110/D-114) and are never merged into the
/// gross figures. `unclassifiedEntryCount` > 0 means ledger rows exist that
/// no role context can attribute; consumers must suppress the affected
/// totals and explain the incomplete state instead of presenting them.
class PersonBalanceRow {
  const PersonBalanceRow({
    required this.personId,
    required this.customerOwedRial,
    required this.customerCreditRial,
    required this.customerOverpaymentPendingRial,
    required this.supplierPayableRial,
    required this.supplierAdvanceRial,
    required this.supplierOverpaymentPendingRial,
    required this.unclassifiedEntryCount,
  });

  final String personId;

  /// Customer context: outstanding receivable (installment debt included).
  final int customerOwedRial;

  /// Customer context: credit balance the store owes the customer (D-110
  /// option 1); shown distinctly, never merged into the receivable.
  final int customerCreditRial;

  /// Customer context: independent overpayment pending settlement/refund
  /// (D-110 option 2).
  final int customerOverpaymentPendingRial;

  /// Supplier context: outstanding payable the store owes the supplier.
  final int supplierPayableRial;

  /// Supplier context: advance paid ahead of purchases (a store claim).
  final int supplierAdvanceRial;

  /// Supplier context: independent supplier overpayment pending recovery.
  final int supplierOverpaymentPendingRial;

  /// Fail-closed counter of ledger rows no role context can attribute.
  final int unclassifiedEntryCount;

  bool get hasUnclassifiedEntries => unclassifiedEntryCount > 0;
}

/// One people-list row with its authoritative, role-separated balances.
class PeopleListRow {
  const PeopleListRow({
    required this.id,
    required this.displayName,
    required this.personKind,
    required this.isArchived,
    required this.roles,
    required this.customerOwedRial,
    required this.customerCreditRial,
    required this.customerOverpaymentPendingRial,
    required this.supplierPayableRial,
    required this.supplierAdvanceRial,
    required this.supplierOverpaymentPendingRial,
    required this.unclassifiedEntryCount,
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

  /// Role-separated gross balances (see [PersonBalanceRow]); the two roles
  /// are never netted into one figure.
  final int customerOwedRial;
  final int customerCreditRial;
  final int customerOverpaymentPendingRial;
  final int supplierPayableRial;
  final int supplierAdvanceRial;
  final int supplierOverpaymentPendingRial;
  final int unclassifiedEntryCount;
  final int? lastTransactionJy;
  final int? lastTransactionJm;
  final int? lastTransactionJd;
  final String? customerGroupId;
  final String? customerGroupName;

  bool get hasUnclassifiedEntries => unclassifiedEntryCount > 0;
}

/// Approved people-list summary: gross customer receivables and gross
/// supplier payables shown separately, never netted.
class PeopleListSummary {
  const PeopleListSummary({
    required this.count,
    required this.totalReceivableRial,
    required this.totalPayableRial,
    this.unclassifiedPersonCount = 0,
  });

  final int count;

  /// Sum of the gross customer receivables of the listed rows.
  final int totalReceivableRial;

  /// Sum of the gross supplier payables of the listed rows.
  final int totalPayableRial;

  /// Search-scope people with ledger entries that cannot be assigned to
  /// either role. Their presence makes the summary incomplete even when a
  /// debtor/creditor filter omits them from the displayed rows.
  final int unclassifiedPersonCount;

  bool get isComplete => unclassifiedPersonCount == 0;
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
    // Role-separated balances are aggregated in SQL from the authoritative
    // ledger; the shipped v_person_balances view nets the two roles and is
    // deliberately NOT used as the primary balance source any more.
    final rows = await _db.query(
      'SELECT p.id, p.display_name, p.person_kind, p.is_archived,'
      ' p.customer_group_id, g.name AS group_name,'
      ' COALESCE(b.customer_owed_rial, 0) AS customer_owed_rial,'
      ' COALESCE(b.customer_credit_rial, 0) AS customer_credit_rial,'
      ' COALESCE(b.customer_overpayment_rial, 0) AS customer_overpayment_rial,'
      ' COALESCE(b.supplier_payable_rial, 0) AS supplier_payable_rial,'
      ' COALESCE(b.supplier_advance_rial, 0) AS supplier_advance_rial,'
      ' COALESCE(b.supplier_overpayment_rial, 0) AS supplier_overpayment_rial,'
      ' COALESCE(b.unclassified_count, 0) AS unclassified_count,'
      ' (SELECT MAX(e.effective_jy * 10000 + e.effective_jm * 100 + e.effective_jd)'
      "   FROM person_ledger_entries e WHERE e.store_id = p.store_id"
      '   AND e.person_id = p.id) AS last_txn_key,'
      ' (SELECT GROUP_CONCAT(r.role) FROM person_roles r'
      '   WHERE r.store_id = p.store_id AND r.person_id = p.id'
      '   ORDER BY r.role) AS roles_csv'
      ' FROM persons p'
      ' LEFT JOIN ('
      '  SELECT le.store_id, le.person_id,'
      '   SUM(CASE WHEN $kCustomerContextPredicate'
      "     AND o.obligation_kind IN ('receivable','installment')"
      '     THEN le.debit_rial - le.credit_rial ELSE 0 END) AS customer_owed_rial,'
      '   SUM(CASE WHEN o.obligation_kind = \'person_credit\''
      '     THEN le.credit_rial - le.debit_rial ELSE 0 END) AS customer_credit_rial,'
      '   SUM(CASE WHEN o.obligation_kind = \'overpayment_pending\''
      "     AND o.direction = 'store_owes_person'"
      '     THEN le.credit_rial - le.debit_rial ELSE 0 END) AS customer_overpayment_rial,'
      "   SUM(CASE WHEN o.obligation_kind = 'payable'"
      '     THEN le.credit_rial - le.debit_rial ELSE 0 END) AS supplier_payable_rial,'
      "   SUM(CASE WHEN o.obligation_kind = 'supplier_advance'"
      '     THEN le.debit_rial - le.credit_rial ELSE 0 END) AS supplier_advance_rial,'
      '   SUM(CASE WHEN o.obligation_kind = \'overpayment_pending\''
      "     AND o.direction = 'person_owes_store'"
      '     THEN le.debit_rial - le.credit_rial ELSE 0 END) AS supplier_overpayment_rial,'
      '   SUM(CASE WHEN $kUnclassifiedContextPredicate THEN 1 ELSE 0 END)'
      '     AS unclassified_count'
      '  FROM person_ledger_entries le'
      '  LEFT JOIN obligations o ON o.store_id = le.store_id'
      '   AND o.id = le.obligation_id'
      '  GROUP BY le.store_id, le.person_id'
      ' ) b ON b.store_id = p.store_id AND b.person_id = p.id'
      ' LEFT JOIN customer_groups g ON g.store_id = p.store_id'
      '  AND g.id = p.customer_group_id'
      ' WHERE p.store_id = ? AND p.is_archived = ?',
      [storeId, archivedOnly ? 1 : 0],
    );

    var list = <PeopleListRow>[];
    var unclassifiedPersonCount = 0;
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
        customerOwedRial: row['customer_owed_rial'] as int,
        customerCreditRial: row['customer_credit_rial'] as int,
        customerOverpaymentPendingRial: row['customer_overpayment_rial'] as int,
        supplierPayableRial: row['supplier_payable_rial'] as int,
        supplierAdvanceRial: row['supplier_advance_rial'] as int,
        supplierOverpaymentPendingRial: row['supplier_overpayment_rial'] as int,
        unclassifiedEntryCount: row['unclassified_count'] as int,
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
      if (item.hasUnclassifiedEntries) unclassifiedPersonCount++;
      switch (filter) {
        case PeopleFilter.all:
          break;
        case PeopleFilter.customers:
          if (!item.roles.contains('customer')) continue;
        case PeopleFilter.suppliers:
          if (!item.roles.contains('supplier')) continue;
        case PeopleFilter.debtors:
          // Incomplete ledger data cannot prove debtor status: an
          // unattributed row may change the authoritative customer balance.
          if (item.hasUnclassifiedEntries || item.customerOwedRial <= 0) {
            continue;
          }
        case PeopleFilter.creditors:
          // Incomplete ledger data cannot prove creditor status either.
          if (item.hasUnclassifiedEntries || item.supplierPayableRial <= 0) {
            continue;
          }
      }
      list.add(item);
    }

    // Balance sort WITHOUT netting: the larger of the two gross role
    // balances orders the row; ties break on the other role, then the name,
    // so dual-role people keep both figures intact and the order stays
    // deterministic (D-117 determinism discipline).
    int balanceKey(PeopleListRow r) =>
        r.customerOwedRial >= r.supplierPayableRial
            ? r.customerOwedRial
            : r.supplierPayableRial;
    int secondaryKey(PeopleListRow r) =>
        r.customerOwedRial >= r.supplierPayableRial
            ? r.supplierPayableRial
            : r.customerOwedRial;
    int txnKey(PeopleListRow r) =>
        (r.lastTransactionJy ?? 0) * 10000 +
        (r.lastTransactionJm ?? 0) * 100 +
        (r.lastTransactionJd ?? 0);
    switch (sort) {
      case PeopleSort.nameAsc:
        list.sort((a, b) => a.displayName.compareTo(b.displayName));
      case PeopleSort.balanceDesc:
        list.sort((a, b) {
          // Never rank a partial balance against a complete one. Incomplete
          // rows are grouped last and ordered by name without using figures.
          if (a.hasUnclassifiedEntries != b.hasUnclassifiedEntries) {
            return a.hasUnclassifiedEntries ? 1 : -1;
          }
          if (a.hasUnclassifiedEntries) {
            return a.displayName.compareTo(b.displayName);
          }
          final byPrimary = balanceKey(b).compareTo(balanceKey(a));
          if (byPrimary != 0) return byPrimary;
          final bySecondary = secondaryKey(b).compareTo(secondaryKey(a));
          if (bySecondary != 0) return bySecondary;
          return a.displayName.compareTo(b.displayName);
        });
      case PeopleSort.lastTransactionDesc:
        list.sort((a, b) => txnKey(b).compareTo(txnKey(a)));
    }

    // Gross, role-independent list totals (product design §14): customer
    // credits, supplier advances and overpayments are distinct approved
    // classifications and are never folded into these figures.
    final receivable = list.fold<int>(
        0, (sum, r) => sum + (r.customerOwedRial > 0 ? r.customerOwedRial : 0));
    final payable = list.fold<int>(
        0,
        (sum, r) =>
            sum + (r.supplierPayableRial > 0 ? r.supplierPayableRial : 0));
    return (
      list,
      PeopleListSummary(
        count: list.length,
        totalReceivableRial: receivable,
        totalPayableRial: payable,
        unclassifiedPersonCount: unclassifiedPersonCount,
      ),
    );
  }
}

/// The account context of a statement/person-balance projection. A person
/// with both roles has two independent contexts (approved UX decision §10.1
/// of person-account-ledger-and-reconciliation.md); receivables and payables
/// are never netted across them.
enum PersonStatementContext { customer, supplier }

/// Authoritative allocation state of one statement row's underlying
/// obligation, derived in the data layer from the immutable
/// payment_allocations rows and the obligation's original amount
/// (person-account-ledger-and-reconciliation.md §4.1). The UI never
/// derives this itself.
enum PersonAllocationState {
  /// No attributable obligation (or a zero-amount synthetic one): the
  /// allocation view is not applicable to this row.
  notApplicable,

  /// No allocation row points at the row's obligation yet.
  unapplied,

  /// Allocated amount is below the obligation's original amount.
  partiallyAllocated,

  /// Allocated amount covers the obligation's original amount.
  fullyAllocated,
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
    this.businessEventId,
    this.reversesEventId,
    this.documentType,
    this.documentNotes,
    this.obligationId,
    this.obligationKind,
    this.obligationStatus,
    this.obligationOriginalRial,
    this.allocatedRial = 0,
    this.allocationState = PersonAllocationState.notApplicable,
  });

  final String entryId;
  final String eventType;
  final int effectiveJy;
  final int effectiveJm;
  final int effectiveJd;
  final int debitRial;
  final int creditRial;

  /// Running balance in the selected role context only (debit − credit of
  /// the context's rows so far; positive = the person owes the store).
  /// Always computed over ALL classified rows of the context — filtering a
  /// view (date/type/status/search) never recomputes or rescales it.
  final int runningBalanceRial;
  final bool isOpeningBalance;
  final bool isReversal;
  final String? documentId;
  final String? finalNumber;
  final String? obligationDirection;

  /// Drill-down identity: the row's source event and, when present, the
  /// event it reverses (the visible correction chain — §4.1/§4.2).
  final String? businessEventId;
  final String? reversesEventId;

  /// Source document type/notes for the reference link and reference
  /// search (§4.1 "reference number and counterparty/source document").
  final String? documentType;
  final String? documentNotes;

  /// Underlying obligation (kind/status/amount) and its authoritative
  /// allocation state, all read-side derived (§4.1 allocation state).
  final String? obligationId;
  final String? obligationKind;
  final String? obligationStatus;
  final int? obligationOriginalRial;
  final int allocatedRial;
  final PersonAllocationState allocationState;

  /// True when the row's event reverses another event (a visible
  /// correction) — same as [isReversal], kept alongside the chain id.
  bool get hasCorrectionChain => isReversal || reversesEventId != null;
}

/// The role-scoped statement projection: deterministic order (effective
/// date, then the stable posting sequence, then the id — D-117), running
/// balance derived here from the authoritative rows only, and the
/// fail-closed counters for ledger rows that no role context can attribute
/// (person-account-ledger-and-reconciliation.md §8: incomplete results
/// suppress the affected figures and explain why instead of fabricating
/// them).
class PersonStatementResult {
  const PersonStatementResult({
    required this.rows,
    required this.unclassifiedEntryCount,
  });

  final List<PersonStatementRow> rows;

  /// Ledger rows of this person that neither role context can attribute
  /// (no attributable obligation). > 0 means the projection is incomplete:
  /// the UI must mark the stale/incomplete state and must not present the
  /// running balance as the authoritative total.
  final int unclassifiedEntryCount;

  bool get isComplete => unclassifiedEntryCount == 0;
}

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
      '    OR (pr.role = \'customer\' AND o.obligation_kind IN (\'receivable\',\'installment\',\'person_credit\'))'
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

  /// The role-scoped statement of one person. Only ledger entries whose
  /// obligation belongs to [context]'s classification are included; events
  /// of the other role never enter this statement or its running balance.
  /// Entries without an attributable obligation are excluded and reported
  /// through [PersonStatementResult.unclassifiedEntryCount] so the UI can
  /// mark the incomplete state instead of silently hiding ledger rows.
  ///
  /// The optional filters ([types], [statuses], [documentId], [searchText]
  /// and the date range) scope the DISPLAYED rows only. They never change
  /// the running balance (always the context-total after each transaction)
  /// and never change [PersonStatementResult.unclassifiedEntryCount], which
  /// stays the unfiltered fail-closed count (§8 partial-data discipline).
  Future<PersonStatementResult> statement(
    String storeId,
    String personId, {
    required PersonStatementContext context,
    int? fromJy,
    int? fromJm,
    int? fromJd,
    int? toJy,
    int? toJm,
    int? toJd,
    Set<String> types = const {},
    Set<String> statuses = const {},
    String? documentId,
    String searchText = '',
  }) async {
    final contextPredicate = context == PersonStatementContext.customer
        ? kCustomerContextPredicate
        : kSupplierContextPredicate;
    final classifiedRows = await _db.query(
      'SELECT e.id AS entry_id, e.debit_rial, e.credit_rial,'
      ' e.effective_jy, e.effective_jm, e.effective_jd,'
      ' ev.id AS event_id, ev.event_type, ev.reverses_event_id,'
      ' d.id AS document_id, d.final_number, d.document_type,'
      ' d.notes AS document_notes,'
      ' o.id AS obligation_id, o.obligation_kind,'
      ' o.direction AS obligation_direction,'
      ' o.status AS obligation_status, o.original_amount_rial,'
      ' COALESCE(ev.stable_posting_sequence, 0) AS stable_seq'
      ' FROM person_ledger_entries e'
      ' JOIN business_events ev ON ev.store_id = e.store_id'
      '  AND ev.id = e.business_event_id'
      ' LEFT JOIN documents d ON d.store_id = ev.store_id'
      '  AND d.id = ev.document_id'
      ' LEFT JOIN obligations o ON o.store_id = e.store_id'
      '  AND o.id = e.obligation_id'
      ' WHERE e.store_id = ? AND e.person_id = ? AND $contextPredicate'
      ' ORDER BY e.effective_jy, e.effective_jm, e.effective_jd, stable_seq,'
      ' e.id',
      [storeId, personId],
    );
    final unclassified = await _db.scalar(
      'SELECT COUNT(*) FROM person_ledger_entries e'
      ' LEFT JOIN obligations o ON o.store_id = e.store_id'
      '  AND o.id = e.obligation_id'
      ' WHERE e.store_id = ? AND e.person_id = ?'
      '  AND $kUnclassifiedContextPredicate',
      [storeId, personId],
    ) as int;
    final all = <PersonStatementRow>[];
    var running = 0;
    // Authoritative allocation totals per obligation (immutable rows,
    // migration 0016): one grouped query for the whole projection.
    final allocationRows = await _db.query(
      'SELECT pa.obligation_id, SUM(pa.amount_rial) AS allocated_rial'
      ' FROM payment_allocations pa'
      ' JOIN obligations o ON o.store_id = pa.store_id'
      '  AND o.id = pa.obligation_id'
      ' WHERE pa.store_id = ? AND o.person_id = ?'
      ' GROUP BY pa.obligation_id',
      [storeId, personId],
    );
    final allocatedByObligation = <String, int>{
      for (final row in allocationRows)
        row['obligation_id'] as String: row['allocated_rial'] as int,
    };
    final normalizedSearch = searchText.trim().isEmpty
        ? ''
        : PeopleListRepository.normalizeSearch(searchText);
    for (final row in classifiedRows) {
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
      final eventType = row['event_type'] as String;
      if (types.isNotEmpty && !types.contains(eventType)) {
        continue;
      }
      final obligationStatus = row['obligation_status'] as String?;
      if (statuses.isNotEmpty &&
          (obligationStatus == null || !statuses.contains(obligationStatus))) {
        continue;
      }
      final rowDocumentId = row['document_id'] as String?;
      if (documentId != null && rowDocumentId != documentId) {
        continue;
      }
      final finalNumber = row['final_number'] as String?;
      if (normalizedSearch.isNotEmpty) {
        final reference = normalizeTextForMatch([
          finalNumber,
          row['document_type'] as String?,
          row['document_notes'] as String?,
        ]);
        if (!reference.contains(normalizedSearch)) {
          continue;
        }
      }
      final obligationId = row['obligation_id'] as String?;
      final allocated =
          obligationId == null ? 0 : (allocatedByObligation[obligationId] ?? 0);
      final original = row['original_amount_rial'] as int?;
      final allocationState = obligationId == null
          ? PersonAllocationState.notApplicable
          : allocated == 0
              ? PersonAllocationState.unapplied
              : (original != null && original > 0 && allocated >= original)
                  ? PersonAllocationState.fullyAllocated
                  : PersonAllocationState.partiallyAllocated;
      all.add(PersonStatementRow(
        entryId: row['entry_id'] as String,
        eventType: eventType,
        effectiveJy: jy,
        effectiveJm: jm,
        effectiveJd: jd,
        debitRial: debit,
        creditRial: credit,
        runningBalanceRial: running,
        isOpeningBalance: eventType == 'opening_balance',
        isReversal: row['reverses_event_id'] != null,
        documentId: rowDocumentId,
        finalNumber: finalNumber,
        obligationDirection: row['obligation_direction'] as String?,
        businessEventId: row['event_id'] as String,
        reversesEventId: row['reverses_event_id'] as String?,
        documentType: row['document_type'] as String?,
        documentNotes: row['document_notes'] as String?,
        obligationId: obligationId,
        obligationKind: row['obligation_kind'] as String?,
        obligationStatus: obligationStatus,
        obligationOriginalRial: original,
        allocatedRial: allocated,
        allocationState: allocationState,
      ));
    }
    return PersonStatementResult(
      rows: all,
      unclassifiedEntryCount: unclassified,
    );
  }

  /// Joins the given text fragments into one normalized haystack for the
  /// reference search (§4.2). NULL fragments contribute nothing; Persian/
  /// Arabic digits and letters are normalized like the people-list search.
  static String normalizeTextForMatch(List<String?> fragments) {
    final haystack = fragments
        .whereType<String>()
        .where((f) => f.isNotEmpty)
        .join(' \u2014 ');
    return PeopleListRepository.normalizeSearch(haystack);
  }

  /// Authoritative drill-down for one statement row (§4.2: transaction
  /// details, allocation breakdown, linked payments and the correction
  /// chain). Everything is read from the authoritative tables; nothing is
  /// recomputed by the UI.
  Future<PersonStatementRowDetail?> rowDetail(
    String storeId,
    String personId,
    String entryId,
  ) async {
    final row = await _db.queryOne(
      'SELECT e.id AS entry_id, e.debit_rial, e.credit_rial,'
      ' e.effective_jy, e.effective_jm, e.effective_jd,'
      ' ev.id AS event_id, ev.event_type, ev.reverses_event_id,'
      ' d.id AS document_id, d.final_number, d.document_type,'
      ' d.notes AS document_notes,'
      ' o.id AS obligation_id, o.obligation_kind,'
      ' o.direction AS obligation_direction, o.status AS obligation_status,'
      ' o.original_amount_rial'
      ' FROM person_ledger_entries e'
      ' JOIN business_events ev ON ev.store_id = e.store_id'
      '  AND ev.id = e.business_event_id'
      ' LEFT JOIN documents d ON d.store_id = ev.store_id'
      '  AND d.id = ev.document_id'
      ' LEFT JOIN obligations o ON o.store_id = e.store_id'
      '  AND o.id = e.obligation_id'
      ' WHERE e.store_id = ? AND e.person_id = ? AND e.id = ?',
      [storeId, personId, entryId],
    );
    if (row == null) return null;

    final allocationLines = <StatementAllocationLine>[];
    final obligationId = row['obligation_id'] as String?;
    if (obligationId != null) {
      final lines = await _db.query(
        'SELECT pa.amount_rial, pa.allocation_order, pa.installment_id,'
        ' i.installment_no, pc.payment_id, p.status AS payment_status'
        ' FROM payment_allocations pa'
        ' LEFT JOIN installments i ON i.store_id = pa.store_id'
        '  AND i.id = pa.installment_id'
        ' LEFT JOIN payment_components pc ON pc.store_id = pa.store_id'
        '  AND pc.id = pa.payment_component_id'
        ' LEFT JOIN payments p ON p.store_id = pc.store_id'
        '  AND p.id = pc.payment_id'
        ' WHERE pa.store_id = ? AND pa.obligation_id = ?'
        ' ORDER BY pa.allocation_order, pa.id',
        [storeId, obligationId],
      );
      allocationLines.addAll([
        for (final line in lines)
          StatementAllocationLine(
            amountRial: line['amount_rial'] as int,
            allocationOrder: line['allocation_order'] as int,
            installmentNo: line['installment_no'] as int?,
            paymentId: line['payment_id'] as String?,
            paymentStatus: line['payment_status'] as String?,
          ),
      ]);
    }

    final reversesEventId = row['reverses_event_id'] as String?;
    StatementChainLink? reverses;
    if (reversesEventId != null) {
      reverses = await _chainLink(storeId, reversesEventId);
    }
    final reversedByRows = await _db.query(
      'SELECT id, event_type, effective_jy, effective_jm, effective_jd,'
      ' document_id FROM business_events'
      ' WHERE store_id = ? AND reverses_event_id = ?'
      ' ORDER BY effective_jy, effective_jm, effective_jd, id',
      [storeId, row['event_id'] as String],
    );
    final reversedBy = <StatementChainLink>[];
    for (final event in reversedByRows) {
      final link = await _chainLink(
        storeId,
        event['id'] as String,
        documentId: event['document_id'] as String?,
        eventType: event['event_type'] as String,
        jy: event['effective_jy'] as int,
        jm: event['effective_jm'] as int,
        jd: event['effective_jd'] as int,
      );
      reversedBy.add(link);
    }

    // The detail carries the row's own authoritative allocation state,
    // derived from the same immutable allocation lines (mirroring the
    // statement projection's classification).
    final allocatedTotal =
        allocationLines.fold<int>(0, (sum, line) => sum + line.amountRial);
    final detailOriginal = row['original_amount_rial'] as int?;
    final detailAllocationState = obligationId == null
        ? PersonAllocationState.notApplicable
        : allocatedTotal == 0
            ? PersonAllocationState.unapplied
            : (detailOriginal != null &&
                    detailOriginal > 0 &&
                    allocatedTotal >= detailOriginal)
                ? PersonAllocationState.fullyAllocated
                : PersonAllocationState.partiallyAllocated;
    return PersonStatementRowDetail(
      row: PersonStatementRow(
        entryId: row['entry_id'] as String,
        eventType: row['event_type'] as String,
        effectiveJy: row['effective_jy'] as int,
        effectiveJm: row['effective_jm'] as int,
        effectiveJd: row['effective_jd'] as int,
        debitRial: row['debit_rial'] as int,
        creditRial: row['credit_rial'] as int,
        // Running balance is not part of the single-row detail; the list
        // view remains the only place where the context running balance is
        // presented (it is computed over the full context there).
        runningBalanceRial: 0,
        isOpeningBalance: row['event_type'] == 'opening_balance',
        isReversal: reversesEventId != null,
        documentId: row['document_id'] as String?,
        finalNumber: row['final_number'] as String?,
        obligationDirection: row['obligation_direction'] as String?,
        businessEventId: row['event_id'] as String,
        reversesEventId: reversesEventId,
        documentType: row['document_type'] as String?,
        documentNotes: row['document_notes'] as String?,
        obligationId: obligationId,
        obligationKind: row['obligation_kind'] as String?,
        obligationStatus: row['obligation_status'] as String?,
        obligationOriginalRial: detailOriginal,
        allocatedRial: allocatedTotal,
        allocationState: detailAllocationState,
      ),
      allocations: allocationLines,
      reversesEvent: reverses,
      reversedByEvents: reversedBy,
    );
  }

  Future<StatementChainLink> _chainLink(
    String storeId,
    String eventId, {
    String? documentId,
    String? eventType,
    int? jy,
    int? jm,
    int? jd,
  }) async {
    String? type = eventType;
    int? year = jy;
    int? month = jm;
    int? day = jd;
    if (documentId == null || type == null || year == null) {
      final event = await _db.queryOne(
        'SELECT event_type, effective_jy, effective_jm, effective_jd,'
        ' document_id FROM business_events'
        ' WHERE store_id = ? AND id = ?',
        [storeId, eventId],
      );
      if (event != null) {
        type ??= event['event_type'] as String?;
        year ??= event['effective_jy'] as int?;
        month ??= event['effective_jm'] as int?;
        day ??= event['effective_jd'] as int?;
        documentId ??= event['document_id'] as String?;
      }
    }
    String? finalNumber;
    if (documentId != null) {
      final document = await _db.queryOne(
        'SELECT final_number FROM documents WHERE store_id = ? AND id = ?',
        [storeId, documentId],
      );
      finalNumber = document?['final_number'] as String?;
    }
    return StatementChainLink(
      eventId: eventId,
      eventType: type ?? 'unknown',
      effectiveJy: year ?? 0,
      effectiveJm: month ?? 0,
      effectiveJd: day ?? 0,
      documentId: documentId,
      finalNumber: finalNumber,
    );
  }
}

/// One allocation line of the statement/invoice drill-down (authoritative
/// payment_allocations row plus its payment linkage).
class StatementAllocationLine {
  const StatementAllocationLine({
    required this.amountRial,
    required this.allocationOrder,
    this.installmentNo,
    this.paymentId,
    this.paymentStatus,
  });

  final int amountRial;
  final int allocationOrder;
  final int? installmentNo;
  final String? paymentId;
  final String? paymentStatus;
}

/// One event of a correction chain (the reversed original or the later
/// reversal) with its document reference when one exists.
class StatementChainLink {
  const StatementChainLink({
    required this.eventId,
    required this.eventType,
    required this.effectiveJy,
    required this.effectiveJm,
    required this.effectiveJd,
    this.documentId,
    this.finalNumber,
  });

  final String eventId;
  final String eventType;
  final int effectiveJy;
  final int effectiveJm;
  final int effectiveJd;
  final String? documentId;
  final String? finalNumber;
}

/// Full authoritative detail behind one statement row (§4.2 drill-down).
class PersonStatementRowDetail {
  const PersonStatementRowDetail({
    required this.row,
    required this.allocations,
    this.reversesEvent,
    this.reversedByEvents = const [],
  });

  final PersonStatementRow row;
  final List<StatementAllocationLine> allocations;

  /// The original event this row reverses, when the row IS a reversal.
  final StatementChainLink? reversesEvent;

  /// Later reversal events that reverse this row's event (visible
  /// corrections onward in the chain).
  final List<StatementChainLink> reversedByEvents;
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
