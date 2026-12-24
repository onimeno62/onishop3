// Module 4 account-page read side (Issue #30 M4-UI-01..05): the approved
// §4.4 invoice view, §4.5 installment view, §4.6 cheque view, §4.7 person
// info and the approved reconciliation panel (§10.7), all derived ONLY from
// the authoritative tables. The UI renders these models; it never computes
// a balance, an allocation or a settlement status of its own
// (person-account.md §3, person-account-ledger-and-reconciliation.md §4–8).
//
// Gaps that have NO authoritative source are deliberately not modeled
// here: the effective settlement-policy snapshot of received cheques (no
// schema storage exists) and the "receive installment" workflow (no
// approved receive capability exists in the app yet). Both are reported as
// owner-gated gaps in PR #29; nothing is fabricated for them.
library;

import '../../../core/database/app_database.dart';
import '../../../core/database/db_access.dart';
import '../../../core/date_time/persian_date.dart';

import 'people_repositories.dart'
    show
        kCustomerContextPredicate,
        kSupplierContextPredicate,
        PersonBalanceRow,
        PersonStatementContext;

/// Finalized invoice document types per role context (documents CHECK).
const String kCustomerInvoiceTypes = "('sale')";
const String kSupplierInvoiceTypes = "('purchase')";

/// Return/adjustment document types per role context.
const String kCustomerReturnTypes = "('sales_return')";
const String kSupplierReturnTypes = "('supplier_return')";

/// One contact row of the person (§4.7: phones, address, notes…).
class PersonAccountContact {
  const PersonAccountContact({
    required this.contactType,
    required this.contactValue,
    this.label,
    required this.isPrimary,
  });

  final String contactType;
  final String contactValue;
  final String? label;
  final bool isPrimary;
}

/// The §4.7 person info card data, read from persons/person_contacts.
class PersonAccountDetails {
  const PersonAccountDetails({
    required this.id,
    required this.displayName,
    required this.personKind,
    required this.isArchived,
    required this.roles,
    this.companyName,
    this.nationalId,
    this.notes,
    this.creditLimitRial,
    this.defaultSalePriceKind,
    this.contacts = const [],
  });

  final String id;
  final String displayName;
  final String personKind;
  final bool isArchived;
  final List<String> roles;
  final String? companyName;
  final String? nationalId;
  final String? notes;
  final int? creditLimitRial;
  final String? defaultSalePriceKind;
  final List<PersonAccountContact> contacts;

  /// The primary phone/mobile value, or the first phone/mobile when no
  /// contact is marked primary (§4.1 header "شماره تماس اصلی"). The call
  /// shortcut itself stays owner-gated (no approved dialer dependency).
  String? get primaryPhone {
    final phones = contacts
        .where((c) => c.contactType == 'phone' || c.contactType == 'mobile')
        .toList();
    if (phones.isEmpty) return null;
    for (final phone in phones) {
      if (phone.isPrimary) return phone.contactValue;
    }
    return phones.first.contactValue;
  }
}

/// Credit-limit usage for the §4.1 consumption bar. Both values come from
/// authoritative sources (persons.credit_limit_rial and the role-separated
/// balance projection); the fraction is derived here so the widget only
/// renders. Non-applicable whenever the limit is unset/zero or the balance
/// projection is incomplete (§8: an incomplete ledger must not be turned
/// into a consumption figure).
class CreditLimitUsage {
  const CreditLimitUsage(this.limitRial, this.usedRial);

  final int? limitRial;
  final int usedRial;

  bool get applicable => limitRial != null && limitRial! > 0;

  /// 0..1 when applicable; null otherwise.
  double? get fraction =>
      applicable ? (usedRial / limitRial!).clamp(0.0, 1.0) : null;
}

/// The §4.7 purchase/sales summary of one period, aggregated in SQL from
/// the finalized documents of the person, with the approved role-context
/// separation (returns stay distinct from gross invoices).
class PersonPeriodSummary {
  const PersonPeriodSummary({
    required this.invoiceCount,
    required this.invoiceTotalRial,
    required this.returnCount,
    required this.returnTotalRial,
  });

  /// Finalized sale (customer context) or purchase (supplier context)
  /// documents in the period.
  final int invoiceCount;
  final int invoiceTotalRial;

  /// Finalized sales_return / supplier_return documents in the period.
  final int returnCount;
  final int returnTotalRial;
}

/// Repository for the §4.7 info tab and §4.1 header extras.
class PersonAccountDetailsRepository {
  PersonAccountDetailsRepository(this._db);

  final AppDatabase _db;

  Future<PersonAccountDetails?> details(
    String storeId,
    String personId,
  ) async {
    final row = await _db.queryOne(
      'SELECT id, display_name, person_kind, is_archived, company_name,'
      ' national_id, notes, credit_limit_rial, default_sale_price_kind'
      ' FROM persons WHERE store_id = ? AND id = ?',
      [storeId, personId],
    );
    if (row == null) return null;
    final roleRows = await _db.query(
      'SELECT role FROM person_roles WHERE store_id = ? AND person_id = ?'
      ' ORDER BY role',
      [storeId, personId],
    );
    final contactRows = await _db.query(
      'SELECT contact_type, contact_value, label, is_primary'
      ' FROM person_contacts WHERE store_id = ? AND person_id = ?'
      ' ORDER BY is_primary DESC, contact_type, created_at_utc_us, id',
      [storeId, personId],
    );
    return PersonAccountDetails(
      id: row['id'] as String,
      displayName: row['display_name'] as String,
      personKind: row['person_kind'] as String,
      isArchived: (row['is_archived'] as int) == 1,
      roles: [for (final r in roleRows) r['role'] as String],
      companyName: row['company_name'] as String?,
      nationalId: row['national_id'] as String?,
      notes: row['notes'] as String?,
      creditLimitRial: row['credit_limit_rial'] as int?,
      defaultSalePriceKind: row['default_sale_price_kind'] as String?,
      contacts: [
        for (final c in contactRows)
          PersonAccountContact(
            contactType: c['contact_type'] as String,
            contactValue: c['contact_value'] as String,
            label: c['label'] as String?,
            isPrimary: (c['is_primary'] as int) == 1,
          ),
      ],
    );
  }

  /// The §4.7 period summary for the selected role context, over finalized
  /// documents dated [from]..[to] (inclusive, Jalali document date). When
  /// no bound is given, the whole history is aggregated.
  Future<PersonPeriodSummary> periodSummary(
    String storeId,
    String personId,
    PersonStatementContext context, {
    int? fromJy,
    int? fromJm,
    int? fromJd,
    int? toJy,
    int? toJm,
    int? toJd,
  }) async {
    final isCustomer = context == PersonStatementContext.customer;
    final invoiceTypes =
        isCustomer ? kCustomerInvoiceTypes : kSupplierInvoiceTypes;
    final returnTypes =
        isCustomer ? kCustomerReturnTypes : kSupplierReturnTypes;
    final fromKey = fromJy != null
        ? fromJy * 10000 + (fromJm ?? 1) * 100 + (fromJd ?? 1)
        : null;
    final toKey =
        toJy != null ? toJy * 10000 + (toJm ?? 12) * 100 + (toJd ?? 31) : null;
    final periodClause = (fromKey != null || toKey != null)
        ? ' AND (document_jy * 10000 + document_jm * 100 + document_jd)'
            '  BETWEEN ? AND ?'
        : '';
    final row = await _db.queryOne(
      'SELECT'
      " SUM(CASE WHEN document_type IN $invoiceTypes THEN 1 ELSE 0 END)"
      '  AS invoice_count,'
      " SUM(CASE WHEN document_type IN $invoiceTypes THEN total_rial ELSE 0 END)"
      '  AS invoice_total,'
      " SUM(CASE WHEN document_type IN $returnTypes THEN 1 ELSE 0 END)"
      '  AS return_count,'
      " SUM(CASE WHEN document_type IN $returnTypes THEN total_rial ELSE 0 END)"
      '  AS return_total'
      ' FROM documents'
      " WHERE store_id = ? AND person_id = ? AND status = 'finalized'"
      '$periodClause',
      [
        if (fromKey != null || toKey != null) ...[
          storeId,
          personId,
          fromKey ?? 0,
          toKey ?? 99999999,
        ] else ...[
          storeId,
          personId,
        ],
      ],
    );
    return PersonPeriodSummary(
      invoiceCount: (row?['invoice_count'] as int?) ?? 0,
      invoiceTotalRial: (row?['invoice_total'] as int?) ?? 0,
      returnCount: (row?['return_count'] as int?) ?? 0,
      returnTotalRial: (row?['return_total'] as int?) ?? 0,
    );
  }

  /// The §4.1 credit-limit consumption from authoritative values: the
  /// person's stored credit limit and the customer-context owed figure of
  /// the role-separated balance projection (the page already holds that
  /// row; it is passed in, never recomputed here).
  Future<CreditLimitUsage> creditLimitUsage(
    String storeId,
    String personId, {
    required PersonBalanceRow? balance,
  }) async {
    if (balance == null || balance.hasUnclassifiedEntries) {
      return CreditLimitUsage(null, 0);
    }
    final row = await _db.queryOne(
      'SELECT credit_limit_rial FROM persons WHERE store_id = ? AND id = ?',
      [storeId, personId],
    );
    return CreditLimitUsage(
      row?['credit_limit_rial'] as int?,
      balance.customerOwedRial,
    );
  }
}

/// One §4.4 invoice row: the finalized invoice document plus its
/// authoritative obligation and allocation figures. `remainingRial` is
/// obligation original − allocated, derived in this repository (never in
/// the UI); settlement status is the obligation's own authoritative status.
class PersonInvoiceRow {
  const PersonInvoiceRow({
    required this.documentId,
    required this.documentType,
    required this.finalNumber,
    required this.jy,
    required this.jm,
    required this.jd,
    required this.totalRial,
    this.notes,
    this.obligationId,
    required this.obligationCount,
    this.obligationStatus,
    this.dueJy,
    this.dueJm,
    this.dueJd,
    required this.obligationOriginalRial,
    required this.allocatedRial,
    required this.remainingRial,
    required this.reversalEventCount,
    required this.returnCount,
    required this.returnTotalRial,
  });

  final String documentId;
  final String documentType;
  final String? finalNumber;
  final int jy;
  final int jm;
  final int jd;
  final int totalRial;
  final String? notes;

  /// The invoice's receivable/payable obligations. When the document has
  /// exactly one context obligation its id is exposed; the drill-down
  /// always carries the full per-obligation lines.
  final String? obligationId;

  /// Count of context obligations behind this invoice.
  final int obligationCount;
  final String? obligationStatus;
  final int? dueJy;
  final int? dueJm;
  final int? dueJd;
  final int obligationOriginalRial;

  /// SUM(payment_allocations) against the invoice obligation (immutable
  /// rows, migration 0016).
  final int allocatedRial;

  /// obligationOriginal − allocated; can legitimately be negative when
  /// allocations exceeded the original (settlement plus credit use) — the
  /// exact value is shown, never clamped.
  final int remainingRial;

  /// Count of document_reversed events linked to this invoice.
  final int reversalEventCount;

  /// Return documents of this context in the person's scope are listed as
  /// separate adjustment rows; per-invoice linkage does not exist in the
  /// schema, so this aggregate stays on the list, not per invoice.
  final int returnCount;
  final int returnTotalRial;

  bool get hasReversal => reversalEventCount > 0;
}

/// One payment line of the invoice drill-down (§5.2): the payment, its
/// instrument breakdown and its allocation lines.
class PersonInvoicePaymentLine {
  const PersonInvoicePaymentLine({
    required this.paymentId,
    required this.direction,
    required this.status,
    required this.jy,
    required this.jm,
    required this.jd,
    required this.amountRial,
    required this.components,
    required this.allocations,
  });

  final String paymentId;
  final String direction;
  final String status;
  final int jy;
  final int jm;
  final int jd;
  final int amountRial;
  final List<(String instrumentType, int amountRial)> components;
  final List<StatementAllocationLineRef> allocations;
}

/// One allocation line of a drill-down (authoritative payment_allocations
/// row with its installment/payment linkage).
class StatementAllocationLineRef {
  const StatementAllocationLineRef({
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

/// One reversal event linked to an invoice (§5.1 adjustments).
class PersonInvoiceReversalEvent {
  const PersonInvoiceReversalEvent({
    required this.eventId,
    required this.jy,
    required this.jm,
    required this.jd,
    this.finalNumber,
  });

  final String eventId;
  final int jy;
  final int jm;
  final int jd;
  final String? finalNumber;
}

/// Full §4.4/§5.1 drill-down of one invoice.
class PersonInvoiceDetail {
  const PersonInvoiceDetail({
    required this.row,
    required this.obligations,
    required this.payments,
    required this.reversals,
  });

  final PersonInvoiceRow row;

  /// The per-obligation authoritative lines (status/amounts/due dates).
  final List<PersonInvoiceObligationLine> obligations;
  final List<PersonInvoicePaymentLine> payments;
  final List<PersonInvoiceReversalEvent> reversals;
}

/// The §4.4 invoice view with §5.1 reconciliation figures, scoped to the
/// approved role context (customer sales vs supplier purchases; the other
/// context's documents never appear).
class PersonInvoiceRepository {
  PersonInvoiceRepository(this._db);

  final AppDatabase _db;

  /// The context-scoped obligations of one document with their
  /// authoritative allocation totals (immutable payment_allocations rows).
  Future<List<_InvoiceObligation>> _documentObligations(
    String storeId,
    String documentId, {
    required bool isCustomer,
  }) async {
    final contextPredicate =
        isCustomer ? kCustomerContextPredicate : kSupplierContextPredicate;
    final rows = await _db.query(
      'SELECT o.id, o.status, o.original_amount_rial, o.due_jy, o.due_jm,'
      ' o.due_jd,'
      ' COALESCE(('
      '  SELECT SUM(pa.amount_rial) FROM payment_allocations pa'
      '  WHERE pa.store_id = o.store_id AND pa.obligation_id = o.id'
      ' ), 0) AS allocated_rial'
      ' FROM obligations o'
      ' WHERE o.store_id = ? AND o.document_id = ? AND $contextPredicate'
      ' ORDER BY o.created_at_utc_us, o.id',
      [storeId, documentId],
    );
    return [
      for (final row in rows)
        _InvoiceObligation(
          id: row['id'] as String,
          status: row['status'] as String,
          originalRial: row['original_amount_rial'] as int,
          dueJy: row['due_jy'] as int?,
          dueJm: row['due_jm'] as int?,
          dueJd: row['due_jd'] as int?,
          allocatedRial: row['allocated_rial'] as int,
        ),
    ];
  }

  Future<List<PersonInvoiceRow>> rows(
    String storeId,
    String personId,
    PersonStatementContext context,
  ) async {
    final isCustomer = context == PersonStatementContext.customer;
    final invoiceTypes =
        isCustomer ? kCustomerInvoiceTypes : kSupplierInvoiceTypes;
    final docRows = await _db.query(
      'SELECT d.id, d.document_type, d.final_number, d.document_jy,'
      ' d.document_jm, d.document_jd, d.total_rial, d.notes'
      ' FROM documents d'
      ' WHERE d.store_id = ? AND d.person_id = ?'
      "  AND d.status = 'finalized'"
      '  AND d.document_type IN $invoiceTypes'
      ' ORDER BY d.document_jy DESC, d.document_jm DESC, d.document_jd DESC,'
      ' d.id',
      [storeId, personId],
    );
    // Reversal events per invoice document of this person (authoritative
    // correction chain, §5.1).
    final reversalRows = await _db.query(
      "SELECT document_id, COUNT(*) AS cnt FROM business_events"
      ' WHERE store_id = ? AND document_id IN'
      '  (SELECT id FROM documents WHERE store_id = ? AND person_id = ?'
      '    AND document_type IN $invoiceTypes)'
      "  AND event_type = 'document_reversed'"
      ' GROUP BY document_id',
      [storeId, storeId, personId],
    );
    final reversalsByDocument = <String, int>{
      for (final row in reversalRows)
        row['document_id'] as String: row['cnt'] as int,
    };
    // Return documents of this context: listed on the tab as adjustments
    // (no schema link to a specific invoice exists — no fabricated one).
    final returnRow = await _db.queryOne(
      'SELECT COUNT(*) AS cnt, COALESCE(SUM(total_rial), 0) AS total'
      ' FROM documents'
      " WHERE store_id = ? AND person_id = ? AND status = 'finalized'"
      '  AND document_type IN ${isCustomer ? kCustomerReturnTypes : kSupplierReturnTypes}',
      [storeId, personId],
    );
    final returnCount = (returnRow?['cnt'] as int?) ?? 0;
    final returnTotal = (returnRow?['total'] as int?) ?? 0;

    final rows = <PersonInvoiceRow>[];
    for (final doc in docRows) {
      final documentId = doc['id'] as String;
      final obligations = await _documentObligations(storeId, documentId,
          isCustomer: isCustomer);
      // Aggregation discipline (§5.1): original/allocated/remaining sums
      // are pure arithmetic on authoritative values. A single common
      // obligation status is shown only when ALL context obligations agree;
      // otherwise no status is claimed instead of inventing a combined one.
      final original = obligations.fold<int>(0, (s, o) => s + o.originalRial);
      final allocated = obligations.fold<int>(0, (s, o) => s + o.allocatedRial);
      final statuses = obligations.map((o) => o.status).toSet();
      final commonStatus = statuses.length == 1 ? statuses.first : null;
      final dueDates = obligations.where((o) => o.dueJy != null).toList()
        ..sort((a, b) => (a.dueJy! * 10000 + a.dueJm! * 100 + a.dueJd!)
            .compareTo(b.dueJy! * 10000 + b.dueJm! * 100 + b.dueJd!));
      rows.add(PersonInvoiceRow(
        documentId: documentId,
        documentType: doc['document_type'] as String,
        finalNumber: doc['final_number'] as String?,
        jy: doc['document_jy'] as int,
        jm: doc['document_jm'] as int,
        jd: doc['document_jd'] as int,
        totalRial: doc['total_rial'] as int,
        notes: doc['notes'] as String?,
        obligationId: obligations.length == 1 ? obligations.first.id : null,
        obligationCount: obligations.length,
        obligationStatus: commonStatus,
        dueJy: dueDates.isEmpty ? null : dueDates.first.dueJy,
        dueJm: dueDates.isEmpty ? null : dueDates.first.dueJm,
        dueJd: dueDates.isEmpty ? null : dueDates.first.dueJd,
        obligationOriginalRial: original,
        allocatedRial: allocated,
        remainingRial: original - allocated,
        reversalEventCount: reversalsByDocument[documentId] ?? 0,
        returnCount: returnCount,
        returnTotalRial: returnTotal,
      ));
    }
    return rows;
  }

  /// The §4.4/§5.1 drill-down: invoice row + the document's context
  /// obligations + related payments (with instrument breakdown and their
  /// allocations) + linked reversal events. All authoritative.
  Future<PersonInvoiceDetail?> detail(
    String storeId,
    String documentId,
    PersonStatementContext context,
  ) async {
    final document = await _db.queryOne(
      'SELECT person_id, document_type FROM documents'
      ' WHERE store_id = ? AND id = ?',
      [storeId, documentId],
    );
    if (document == null) return null;
    final isCustomer = context == PersonStatementContext.customer;
    final invoiceTypes =
        isCustomer ? kCustomerInvoiceTypes : kSupplierInvoiceTypes;
    if (!(invoiceTypes).contains(document['document_type'] as String)) {
      // Not an invoice of the selected context — nothing is fabricated.
      return null;
    }
    final personId = document['person_id'] as String?;
    if (personId == null) return null;
    final invoiceRows = await rows(storeId, personId, context);
    PersonInvoiceRow? row;
    for (final candidate in invoiceRows) {
      if (candidate.documentId == documentId) {
        row = candidate;
        break;
      }
    }
    if (row == null) return null;
    final obligations = await _documentObligations(
      storeId,
      documentId,
      isCustomer: isCustomer,
    );

    final payments = <PersonInvoicePaymentLine>[];
    final paymentRows = await _db.query(
      'SELECT id, direction, status, payment_jy, payment_jm, payment_jd,'
      ' amount_rial FROM payments'
      ' WHERE store_id = ? AND document_id = ?'
      ' ORDER BY payment_jy, payment_jm, payment_jd, id',
      [storeId, documentId],
    );
    for (final payment in paymentRows) {
      final paymentId = payment['id'] as String;
      final componentRows = await _db.query(
        'SELECT instrument_type, amount_rial FROM payment_components'
        ' WHERE store_id = ? AND payment_id = ?'
        ' ORDER BY line_no',
        [storeId, paymentId],
      );
      // Allocation lines of this payment that hit this document's context
      // obligations (per §5.2: explicit allocation lines and targets).
      final allocationRows = await _db.query(
        'SELECT pa.amount_rial, pa.allocation_order, i.installment_no,'
        ' o.id AS obligation_id'
        ' FROM payment_allocations pa'
        ' JOIN payment_components pc ON pc.store_id = pa.store_id'
        '  AND pc.id = pa.payment_component_id'
        ' LEFT JOIN installments i ON i.store_id = pa.store_id'
        '  AND i.id = pa.installment_id'
        ' LEFT JOIN obligations o ON o.store_id = pa.store_id'
        '  AND o.id = pa.obligation_id'
        ' WHERE pc.payment_id = ? AND pa.store_id = ?'
        ' ORDER BY pa.allocation_order, pa.id',
        [paymentId, storeId],
      );
      final obligationIds = obligations.map((o) => o.id).toSet();
      payments.add(PersonInvoicePaymentLine(
        paymentId: paymentId,
        direction: payment['direction'] as String,
        status: payment['status'] as String,
        jy: payment['payment_jy'] as int,
        jm: payment['payment_jm'] as int,
        jd: payment['payment_jd'] as int,
        amountRial: payment['amount_rial'] as int,
        components: [
          for (final component in componentRows)
            (
              component['instrument_type'] as String,
              component['amount_rial'] as int,
            ),
        ],
        allocations: [
          for (final allocation in allocationRows)
            if (obligationIds.contains(allocation['obligation_id'] as String?))
              StatementAllocationLineRef(
                amountRial: allocation['amount_rial'] as int,
                allocationOrder: allocation['allocation_order'] as int,
                installmentNo: allocation['installment_no'] as int?,
              ),
        ],
      ));
    }
    final reversalRows = await _db.query(
      "SELECT id, effective_jy, effective_jm, effective_jd, document_id"
      ' FROM business_events'
      ' WHERE store_id = ? AND document_id = ?'
      "  AND event_type = 'document_reversed'"
      ' ORDER BY effective_jy, effective_jm, effective_jd, id',
      [storeId, documentId],
    );
    final reversals = <PersonInvoiceReversalEvent>[];
    for (final event in reversalRows) {
      String? finalNumber;
      final linkedDocument = event['document_id'] as String?;
      if (linkedDocument != null) {
        final documentRef = await _db.queryOne(
          'SELECT final_number FROM documents WHERE store_id = ? AND id = ?',
          [storeId, linkedDocument],
        );
        finalNumber = documentRef?['final_number'] as String?;
      }
      reversals.add(PersonInvoiceReversalEvent(
        eventId: event['id'] as String,
        jy: event['effective_jy'] as int,
        jm: event['effective_jm'] as int,
        jd: event['effective_jd'] as int,
        finalNumber: finalNumber,
      ));
    }
    return PersonInvoiceDetail(
      row: row,
      obligations: obligations
          .map((o) => PersonInvoiceObligationLine(
                obligationId: o.id,
                status: o.status,
                originalRial: o.originalRial,
                allocatedRial: o.allocatedRial,
                remainingRial: o.originalRial - o.allocatedRial,
                dueJy: o.dueJy,
                dueJm: o.dueJm,
                dueJd: o.dueJd,
              ))
          .toList(),
      payments: payments,
      reversals: reversals,
    );
  }
}

/// One context obligation of an invoice (internal aggregate).
class _InvoiceObligation {
  const _InvoiceObligation({
    required this.id,
    required this.status,
    required this.originalRial,
    this.dueJy,
    this.dueJm,
    this.dueJd,
    required this.allocatedRial,
  });

  final String id;
  final String status;
  final int originalRial;
  final int? dueJy;
  final int? dueJm;
  final int? dueJd;
  final int allocatedRial;
}

/// One authoritative obligation line of the invoice drill-down.
class PersonInvoiceObligationLine {
  const PersonInvoiceObligationLine({
    required this.obligationId,
    required this.status,
    required this.originalRial,
    required this.allocatedRial,
    required this.remainingRial,
    this.dueJy,
    this.dueJm,
    this.dueJd,
  });

  final String obligationId;
  final String status;
  final int originalRial;
  final int allocatedRial;
  final int remainingRial;
  final int? dueJy;
  final int? dueJm;
  final int? dueJd;
}

/// Derived §4.5 installment state, computed in this repository from the
/// authoritative installment amount and its immutable allocations. The
/// obligation's own status stays authoritative alongside.
enum PersonInstallmentStatus { unpaid, partial, paid, overdue }

/// One §4.5 installment row with its authoritative paid/remaining figures.
class PersonInstallmentRow {
  const PersonInstallmentRow({
    required this.installmentId,
    required this.obligationId,
    required this.obligationStatus,
    required this.installmentNo,
    required this.dueJy,
    required this.dueJm,
    required this.dueJd,
    required this.amountRial,
    required this.paidRial,
    required this.remainingRial,
    required this.status,
  });

  final String installmentId;
  final String obligationId;
  final String obligationStatus;
  final int installmentNo;
  final int dueJy;
  final int dueJm;
  final int dueJd;
  final int amountRial;
  final int paidRial;

  /// amount − paid, derived here (never in the UI); can be negative when
  /// allocations exceeded the installment (shown exactly, never clamped).
  final int remainingRial;
  final PersonInstallmentStatus status;

  bool get isOverdue => status == PersonInstallmentStatus.overdue;
}

/// The §4.5 summary line: open installments, overdue ones and the total
/// remaining amount, all scoped to the person's installment obligations.
class PersonInstallmentsSummary {
  const PersonInstallmentsSummary({
    required this.openCount,
    required this.openRemainingRial,
    required this.overdueCount,
    required this.overdueRemainingRial,
    required this.paidCount,
    required this.paidTotalRial,
  });

  final int openCount;
  final int openRemainingRial;
  final int overdueCount;
  final int overdueRemainingRial;
  final int paidCount;
  final int paidTotalRial;
}

/// The §4.5 installment view. Installment obligations exist only on the
/// customer side (installments are customer credit sales), so the supplier
/// context yields an empty projection by definition — never a fabricated
/// supplier-side equivalent.
class PersonInstallmentsRepository {
  PersonInstallmentsRepository(this._db);

  final AppDatabase _db;

  Future<(List<PersonInstallmentRow>, PersonInstallmentsSummary)> rows(
    String storeId,
    String personId, {
    required PersonStatementContext context,
    required PersianDate today,
    PersonInstallmentStatus? status,
    int? dueFromJy,
    int? dueFromJm,
    int? dueFromJd,
    int? dueToJy,
    int? dueToJm,
    int? dueToJd,
  }) async {
    if (context != PersonStatementContext.customer) {
      return (
        const <PersonInstallmentRow>[],
        PersonInstallmentsSummary(
          openCount: 0,
          openRemainingRial: 0,
          overdueCount: 0,
          overdueRemainingRial: 0,
          paidCount: 0,
          paidTotalRial: 0,
        ),
      );
    }
    final installmentRows = await _db.query(
      'SELECT i.id AS installment_id, i.installment_no, i.due_jy, i.due_jm,'
      ' i.due_jd, i.amount_rial, ob.id AS obligation_id,'
      ' ob.status AS obligation_status,'
      ' COALESCE(('
      '  SELECT SUM(pa.amount_rial) FROM payment_allocations pa'
      '  WHERE pa.store_id = i.store_id AND pa.installment_id = i.id'
      ' ), 0) AS paid_rial'
      ' FROM installments i'
      ' JOIN obligations ob ON ob.store_id = i.store_id'
      "  AND ob.id = i.obligation_id AND ob.obligation_kind = 'installment'"
      ' WHERE i.store_id = ? AND ob.person_id = ?'
      ' ORDER BY i.due_jy, i.due_jm, i.due_jd, i.installment_no, i.id',
      [storeId, personId],
    );
    final todayKey = today.year * 10000 + today.month * 100 + today.day;
    final all = <PersonInstallmentRow>[];
    for (final row in installmentRows) {
      final amount = row['amount_rial'] as int;
      final paid = row['paid_rial'] as int;
      final remaining = amount - paid;
      final dueKey = (row['due_jy'] as int) * 10000 +
          (row['due_jm'] as int) * 100 +
          (row['due_jd'] as int);
      final obligationStatus = row['obligation_status'] as String;
      // Derived lifecycle state: paid when allocations cover the amount;
      // overdue only while the obligation is still open (a settled or
      // reversed obligation never turns overdue retroactively).
      final PersonInstallmentStatus derived;
      if (remaining <= 0) {
        derived = PersonInstallmentStatus.paid;
      } else if (obligationStatus == 'open' && dueKey < todayKey) {
        derived = PersonInstallmentStatus.overdue;
      } else if (paid > 0) {
        derived = PersonInstallmentStatus.partial;
      } else {
        derived = PersonInstallmentStatus.unpaid;
      }
      all.add(PersonInstallmentRow(
        installmentId: row['installment_id'] as String,
        obligationId: row['obligation_id'] as String,
        obligationStatus: obligationStatus,
        installmentNo: row['installment_no'] as int,
        dueJy: row['due_jy'] as int,
        dueJm: row['due_jm'] as int,
        dueJd: row['due_jd'] as int,
        amountRial: amount,
        paidRial: paid,
        remainingRial: remaining,
        status: derived,
      ));
    }

    // Summary over ALL rows of the person (before the status filter — the
    // summary describes the account, not the current filter view).
    var openCount = 0;
    var openRemaining = 0;
    var overdueCount = 0;
    var overdueRemaining = 0;
    var paidCount = 0;
    var paidTotal = 0;
    for (final row in all) {
      if (row.status == PersonInstallmentStatus.paid) {
        paidCount++;
        paidTotal += row.paidRial;
        continue;
      }
      if (row.obligationStatus == 'open' || row.obligationStatus == 'settled') {
        // 'settled' with remaining > 0 is a settlement inconsistency the
        // obligation status itself exposes; counted in open figures.
        openCount++;
        openRemaining += row.remainingRial;
        if (row.isOverdue) {
          overdueCount++;
          overdueRemaining += row.remainingRial;
        }
      }
    }

    final filtered = status == null
        ? all
        : all.where((row) => row.status == status).toList();
    final fromKey = dueFromJy != null
        ? dueFromJy * 10000 + (dueFromJm ?? 1) * 100 + (dueFromJd ?? 1)
        : null;
    final toKey = dueToJy != null
        ? dueToJy * 10000 + (dueToJm ?? 12) * 100 + (dueToJd ?? 31)
        : null;
    final bounded = fromKey == null && toKey == null
        ? filtered
        : filtered
            .where((row) =>
                (fromKey == null ||
                    row.dueJy * 10000 + row.dueJm * 100 + row.dueJd >=
                        fromKey) &&
                (toKey == null ||
                    row.dueJy * 10000 + row.dueJm * 100 + row.dueJd <= toKey))
            .toList();
    return (
      bounded,
      PersonInstallmentsSummary(
        openCount: openCount,
        openRemainingRial: openRemaining,
        overdueCount: overdueCount,
        overdueRemainingRial: overdueRemaining,
        paidCount: paidCount,
        paidTotalRial: paidTotal,
      ),
    );
  }
}

/// One §4.6 cheque row: lifecycle status comes from cheques.status, the
/// related document/payment reference from the authoritative links, and
/// the current holder from the received-cheque transfer chain. The
/// effective settlement policy has NO schema storage and is deliberately
/// absent (documented owner-gated gap, PR #29 / Issue #30 section C).
class PersonChequeRow {
  const PersonChequeRow({
    required this.chequeId,
    required this.direction,
    required this.chequeNumber,
    required this.bankName,
    required this.amountRial,
    this.issueJy,
    this.issueJm,
    this.issueJd,
    required this.dueJy,
    required this.dueJm,
    required this.dueJd,
    required this.status,
    this.notes,
    this.paymentId,
    this.documentId,
    this.documentNumber,
    required this.transferCount,
    this.currentHolderLabel,
    this.lastTransferJy,
    this.lastTransferJm,
    this.lastTransferJd,
    required this.attachmentCount,
    required this.eventCount,
  });

  final String chequeId;
  final String direction;
  final String chequeNumber;
  final String bankName;
  final int amountRial;
  final int? issueJy;
  final int? issueJm;
  final int? issueJd;
  final int dueJy;
  final int dueJm;
  final int dueJd;
  final String status;
  final String? notes;

  /// The payment this cheque belongs to (via source_payment_component) and
  /// that payment's document, when one exists.
  final String? paymentId;
  final String? documentId;
  final String? documentNumber;

  /// Received-cheque transfer chain (D-127): count and the derived current
  /// holder label (last transfer's recipient, else the initial holder).
  final int transferCount;
  final String? currentHolderLabel;
  final int? lastTransferJy;
  final int? lastTransferJm;
  final int? lastTransferJd;

  final int attachmentCount;
  final int eventCount;

  /// A received cheque still awaiting actual collection (not yet
  /// collected/terminal). Never treated as cash (§6).
  bool get isPendingCollection =>
      direction == 'received' &&
      (status == 'pending' ||
          status == 'issued' ||
          status == 'delivered' ||
          status == 'deposited');

  bool get isCollected => status == 'collected';
}

/// One cheque event of the §4.6 status history.
class PersonChequeHistoryEntry {
  const PersonChequeHistoryEntry({
    required this.eventType,
    required this.jy,
    required this.jm,
    required this.jd,
    this.reason,
    required this.businessEventId,
  });

  final String eventType;
  final int jy;
  final int jm;
  final int jd;
  final String? reason;
  final String businessEventId;
}

/// One transfer of a received cheque (D-127 chain).
class PersonChequeTransferEntry {
  const PersonChequeTransferEntry({
    required this.transferSequence,
    required this.transferType,
    required this.fromHolderLabel,
    required this.toHolderLabel,
    required this.jy,
    required this.jm,
    required this.jd,
    required this.amountRial,
    this.reference,
  });

  final int transferSequence;
  final String transferType;
  final String fromHolderLabel;
  final String toHolderLabel;
  final int jy;
  final int jm;
  final int jd;
  final int amountRial;
  final String? reference;
}

/// The §4.6 cheque view with its history/holder drill-down and the
/// independent "pending collection" summary (§4.6: the pending amount is a
/// separate label, never subtracted from any balance).
class PersonChequesRepository {
  PersonChequesRepository(this._db);

  final AppDatabase _db;

  Future<List<PersonChequeRow>> rows(String storeId, String personId) async {
    final chequeRows = await _db.query(
      'SELECT c.id, c.direction, c.cheque_number, c.bank_name, c.amount_rial,'
      ' c.issue_jy, c.issue_jm, c.issue_jd, c.due_jy, c.due_jm, c.due_jd,'
      ' c.status, c.notes, c.source_payment_component_id,'
      ' pc.payment_id, p.document_id, d.final_number,'
      ' (SELECT COUNT(*) FROM cheque_transfer_events t'
      '   WHERE t.store_id = c.store_id AND t.cheque_id = c.id) AS transfer_count,'
      ' (SELECT t2.transfer_jy FROM cheque_transfer_events t2'
      '   WHERE t2.store_id = c.store_id AND t2.cheque_id = c.id'
      '   ORDER BY t2.transfer_sequence DESC LIMIT 1) AS last_transfer_jy,'
      ' (SELECT t3.transfer_jm FROM cheque_transfer_events t3'
      '   WHERE t3.store_id = c.store_id AND t3.cheque_id = c.id'
      '   ORDER BY t3.transfer_sequence DESC LIMIT 1) AS last_transfer_jm,'
      ' (SELECT t4.transfer_jd FROM cheque_transfer_events t4'
      '   WHERE t4.store_id = c.store_id AND t4.cheque_id = c.id'
      '   ORDER BY t4.transfer_sequence DESC LIMIT 1) AS last_transfer_jd,'
      ' (SELECT t5.to_holder_person_id FROM cheque_transfer_events t5'
      '   WHERE t5.store_id = c.store_id AND t5.cheque_id = c.id'
      '   ORDER BY t5.transfer_sequence DESC LIMIT 1) AS last_holder_id,'
      ' (SELECT COUNT(*) FROM cheque_attachments a'
      '   WHERE a.store_id = c.store_id AND a.cheque_id = c.id) AS attachment_count,'
      ' (SELECT COUNT(*) FROM cheque_events e'
      '   WHERE e.store_id = c.store_id AND e.cheque_id = c.id) AS event_count'
      ' FROM cheques c'
      ' LEFT JOIN payment_components pc ON pc.store_id = c.store_id'
      '  AND pc.id = c.source_payment_component_id'
      ' LEFT JOIN payments p ON p.store_id = pc.store_id'
      '  AND p.id = pc.payment_id'
      ' LEFT JOIN documents d ON d.store_id = p.store_id'
      '  AND d.id = p.document_id'
      ' WHERE c.store_id = ? AND c.person_id = ?'
      ' ORDER BY c.direction, c.due_jy, c.due_jm, c.due_jd, c.cheque_number,'
      ' c.id',
      [storeId, personId],
    );
    final holderNames = await _personNames(storeId, personId);
    return [
      for (final row in chequeRows)
        () {
          final lastHolderId = row['last_holder_id'] as String?;
          final direction = row['direction'] as String;
          // Current holder (authoritative transfer chain, D-127):
          // received cheques start at the store and move through the
          // chain; issued cheques are held by the counterparty (transfer
          // events exist for received cheques only, per schema CHECK).
          final holderLabel = direction == 'received'
              ? (lastHolderId == null
                  ? 'فروشگاه'
                  : (holderNames[lastHolderId] ?? 'شخص'))
              : (holderNames[personId] ?? 'شخص');
          return PersonChequeRow(
            chequeId: row['id'] as String,
            direction: direction,
            chequeNumber: row['cheque_number'] as String,
            bankName: row['bank_name'] as String,
            amountRial: row['amount_rial'] as int,
            issueJy: row['issue_jy'] as int?,
            issueJm: row['issue_jm'] as int?,
            issueJd: row['issue_jd'] as int?,
            dueJy: row['due_jy'] as int,
            dueJm: row['due_jm'] as int,
            dueJd: row['due_jd'] as int,
            status: row['status'] as String,
            notes: row['notes'] as String?,
            paymentId: row['payment_id'] as String?,
            documentId: row['document_id'] as String?,
            documentNumber: row['final_number'] as String?,
            transferCount: (row['transfer_count'] as int?) ?? 0,
            currentHolderLabel: holderLabel,
            lastTransferJy: row['last_transfer_jy'] as int?,
            lastTransferJm: row['last_transfer_jm'] as int?,
            lastTransferJd: row['last_transfer_jd'] as int?,
            attachmentCount: (row['attachment_count'] as int?) ?? 0,
            eventCount: (row['event_count'] as int?) ?? 0,
          );
        }(),
    ];
  }

  /// The independent §4.6 pending-collection label: received cheques not
  /// yet collected, count and total. Never folded into any balance.
  Future<(int, int)> pendingCollectionSummary(
    String storeId,
    String personId,
  ) async {
    final row = await _db.queryOne(
      'SELECT COUNT(*) AS cnt, COALESCE(SUM(amount_rial), 0) AS total'
      ' FROM cheques'
      ' WHERE store_id = ? AND person_id = ? AND direction = \'received\''
      "  AND status IN ('pending','issued','delivered','deposited')",
      [storeId, personId],
    );
    return ((row?['cnt'] as int?) ?? 0, (row?['total'] as int?) ?? 0);
  }

  /// The §4.6 chronological event history of one cheque.
  Future<List<PersonChequeHistoryEntry>> history(
    String storeId,
    String chequeId,
  ) async {
    final rows = await _db.query(
      'SELECT event_type, event_jy, event_jm, event_jd, reason,'
      ' business_event_id FROM cheque_events'
      ' WHERE store_id = ? AND cheque_id = ?'
      ' ORDER BY event_jy, event_jm, event_jd, created_at_utc_us, id',
      [storeId, chequeId],
    );
    return [
      for (final row in rows)
        PersonChequeHistoryEntry(
          eventType: row['event_type'] as String,
          jy: row['event_jy'] as int,
          jm: row['event_jm'] as int,
          jd: row['event_jd'] as int,
          reason: row['reason'] as String?,
          businessEventId: row['business_event_id'] as String,
        ),
    ];
  }

  /// The D-127 transfer chain of a received cheque with holder names.
  Future<List<PersonChequeTransferEntry>> transfers(
    String storeId,
    String chequeId,
  ) async {
    final rows = await _db.query(
      'SELECT transfer_sequence, transfer_type, from_holder_person_id,'
      ' to_holder_person_id, transfer_jy, transfer_jm, transfer_jd,'
      ' amount_rial, reference FROM cheque_transfer_events'
      ' WHERE store_id = ? AND cheque_id = ?'
      ' ORDER BY transfer_sequence',
      [storeId, chequeId],
    );
    if (rows.isEmpty) return const [];
    final names = <String, String>{};
    final personIds = <String>{
      for (final row in rows) ...[
        row['from_holder_person_id'] as String,
        row['to_holder_person_id'] as String,
      ],
    };
    for (final personId in personIds) {
      final row = await _db.queryOne(
        'SELECT display_name FROM persons WHERE store_id = ? AND id = ?',
        [storeId, personId],
      );
      if (row != null) names[personId] = row['display_name'] as String;
    }
    return [
      for (final row in rows)
        PersonChequeTransferEntry(
          transferSequence: row['transfer_sequence'] as int,
          transferType: row['transfer_type'] as String,
          fromHolderLabel:
              names[row['from_holder_person_id'] as String] ?? 'شخص',
          toHolderLabel: names[row['to_holder_person_id'] as String] ?? 'شخص',
          jy: row['transfer_jy'] as int,
          jm: row['transfer_jm'] as int,
          jd: row['transfer_jd'] as int,
          amountRial: row['amount_rial'] as int,
          reference: row['reference'] as String?,
        ),
    ];
  }

  Future<Map<String, String>> _personNames(
    String storeId,
    String personId,
  ) async {
    final rows = await _db.query(
      'SELECT id, display_name FROM persons WHERE store_id = ?'
      ' AND (id = ? OR id IN ('
      '  SELECT to_holder_person_id FROM cheque_transfer_events'
      '   WHERE store_id = ? AND cheque_id IN ('
      '    SELECT id FROM cheques WHERE store_id = ? AND person_id = ?)))',
      [storeId, personId, storeId, storeId, personId],
    );
    return {
      for (final row in rows)
        row['id'] as String: row['display_name'] as String,
    };
  }
}

/// The approved §10.7 reconciliation panel: compact, every figure from an
/// authoritative source and drillable (the tabs/sheets provide the drill).
/// Customer credit / supplier advance and the independent overpayment
/// figures stay distinct approved classifications — the panel carries them
/// as two separate lines and never merges them (§10.6).
class PersonReconciliationSummary {
  const PersonReconciliationSummary({
    required this.isComplete,
    required this.invoiceCount,
    required this.invoiceTotalRial,
    required this.allocatedRial,
    required this.outstandingRial,
    required this.creditOrAdvanceRial,
    required this.overpaymentRial,
    required this.pendingChequeCount,
    required this.pendingChequeTotalRial,
  });

  /// False when the balance projection is incomplete (§8): the UI then
  /// suppresses the whole panel instead of presenting partial aggregates.
  final bool isComplete;
  final int invoiceCount;
  final int invoiceTotalRial;
  final int allocatedRial;
  final int outstandingRial;

  /// Customer credit (customer context) or supplier advance (supplier
  /// context) — the distinct approved classification.
  final int creditOrAdvanceRial;

  /// The independent overpayment pending settlement of this context.
  final int overpaymentRial;
  final int pendingChequeCount;
  final int pendingChequeTotalRial;
}

/// Builds the §10.7 panel from the other authoritative repositories.
class PersonReconciliationRepository {
  PersonReconciliationRepository(this._db);

  final AppDatabase _db;

  Future<PersonReconciliationSummary> summary(
    String storeId,
    String personId,
    PersonStatementContext context, {
    required PersonBalanceRow? balance,
  }) async {
    final invoices =
        await PersonInvoiceRepository(_db).rows(storeId, personId, context);
    final invoiceTotal =
        invoices.fold<int>(0, (sum, row) => sum + row.totalRial);
    final allocated =
        invoices.fold<int>(0, (sum, row) => sum + row.allocatedRial);
    final pendingCheques = await PersonChequesRepository(_db)
        .pendingCollectionSummary(storeId, personId);
    final isCustomer = context == PersonStatementContext.customer;
    final isComplete = balance != null && !balance.hasUnclassifiedEntries;
    final outstanding = isComplete
        ? (isCustomer ? balance.customerOwedRial : balance.supplierPayableRial)
        : 0;
    // The two distinct approved unapplied classifications of the context
    // (§10.6); never merged into one figure and never into the gross debt.
    final creditOrAdvance = isComplete
        ? (isCustomer
            ? balance.customerCreditRial
            : balance.supplierAdvanceRial)
        : 0;
    final overpayment = isComplete
        ? (isCustomer
            ? balance.customerOverpaymentPendingRial
            : balance.supplierOverpaymentPendingRial)
        : 0;
    return PersonReconciliationSummary(
      isComplete: isComplete,
      invoiceCount: invoices.length,
      invoiceTotalRial: invoiceTotal,
      allocatedRial: allocated,
      outstandingRial: outstanding,
      creditOrAdvanceRial: creditOrAdvance,
      overpaymentRial: overpayment,
      pendingChequeCount: pendingCheques.$1,
      pendingChequeTotalRial: pendingCheques.$2,
    );
  }
}
