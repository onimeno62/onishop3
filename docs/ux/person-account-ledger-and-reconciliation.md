# UX specification: person account ledger and financial reconciliation

**Status:** Approved UX for Stage 1. All eight product decisions in Section 10 are approved.  
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.  
**Scope:** Unified customer/supplier account statement, balance explanation, links between invoices and payments, unapplied amounts, and reconciliation-oriented review. This document complements `person-account.md`, `payment-dialogs.md`, and `sales-and-purchase-invoices.md`; it does not replace their approved rules or redefine accounting policy.

## 1. Purpose and boundaries

The person account page must provide one understandable, traceable view of the financial relationship with a customer or supplier.

- A person may have customer and supplier roles simultaneously, but receivable and payable relationships must remain separately identifiable.
- A customer receivable must never be silently offset against a supplier payable merely because both belong to the same person.
- The account statement is a presentation of authoritative financial records. The UI must not calculate or store an independent balance.
- Invoices, payments/receipts, credit balances, supplier advances, independent overpayments, checks, and linked correction documents retain their own document identity and lifecycle.
- Physical stock receipt, fulfillment, and returns remain separate from account settlement.
- The account view must make it possible to navigate from a balance or statement line to the exact source document and its related events.

## 2. Entry points and account context

- From People list, open the person's account.
- If the person has both roles, the account must expose clearly separated **Customer account** and **Supplier account** contexts, while keeping shared identity/contact details.
- From a sales invoice, open the customer's account at the related transaction.
- From a purchase invoice, open the supplier's account at the related transaction.
- From a payment/receipt, open the account and highlight the payment plus its allocations.
- From a check, open the account and show the related receipt/payment and check lifecycle separately.
- Returning from a source document should restore the prior account tab, filters, and approximate scroll position where practical.

## 3. Account header and balance explanation

### 3.1 Role-separated balance

- Customer context shows the amount owed by the customer (receivable) and any customer credit balance distinctly.
- Supplier context shows the amount owed to the supplier (payable) and any advance/claim against the supplier distinctly.
- A person with both roles must not see a single ambiguous net balance as the primary figure.
- If a combined overview is offered, it must show gross receivables and gross payables separately; any net figure is secondary, explicitly labeled, and never used as an automatic offset.

### 3.2 Balance composition

The account header should provide a tap-through explanation of the current balance:
- Opening balance, if any, with its source and direction.
- Finalized invoices and linked financial adjustments.
- Allocated receipts/payments.
- Customer credit balances or supplier advances.
- Independent overpayments or unapplied amounts, displayed separately from ordinary invoice settlement.
- Reversals/corrections and their source links.
- Checks pending collection/settlement, separately from cash/bank balances and according to the effective check policy snapshot.

The summary must distinguish **invoice balance**, **account balance**, **unapplied/advance balance**, and **pending check value** wherever these are not the same thing.

## 4. Unified statement

### 4.1 Statement row

Each row should show:
- Jalali document date and, when useful, system registration timestamp.
- Transaction type and concise description.
- Reference number and counterparty/source document.
- Debit/credit direction in the current role context.
- Amount and resulting authoritative running balance.
- Allocation state: fully allocated, partially allocated, unapplied, or not applicable.
- A visible indicator when the row is a correction/reversal or linked to another document.

### 4.2 Navigation and filters

- Filter by date range, transaction type, status, and linked document.
- Search by document reference or description.
- Opening a row shows transaction details, allocation breakdown, linked invoices/payments/checks, and correction chain.
- PDF export is available from the statement; exported values and ordering must match the selected filters and authoritative source.
- Empty, loading, offline, stale, and partial-data states must be explicit. If a reliable running balance cannot be obtained, do not fabricate one.

### 4.3 Chronology and running balance

- Display order must be deterministic when multiple events share a document date.
- Where the business rules distinguish document date, effective date, and system registration time, the UI must identify which date controls the selected report.
- Running balance must be supplied by the financial domain/query, not recomputed in the client.
- A correction must appear as a new traceable event; the original statement row remains visible.

## 5. Invoice and payment reconciliation

### 5.1 Invoice view

For each sales/purchase invoice, show:
- Original finalized amount.
- Amount allocated from receipts/payments.
- Remaining invoice balance.
- Any credit/debit adjustment or reversal linked to it.
- Due date and settlement status, if supported.
- Related fulfillment/receipt documents as physical events, not payment events.

### 5.2 Payment/receipt view

For each payment/receipt, show:
- Total payment amount and payment method breakdown.
- Explicit allocation lines and their target invoice/installment.
- Unapplied amount and its approved classification.
- Source invoice/order where relevant.
- Check reference and effective check policy, if paid by check.
- Any later allocation, refund, reversal, or correction as a linked event.

### 5.3 Allocation integrity

- Allocation is limited to the same person and same receivable/payable relationship.
- The sum of allocations cannot exceed the amount available for allocation.
- Allocation cannot exceed the target obligation's remaining balance.
- Default allocation order follows approved D-126; manual changes are explicit and previewed before finalization.
- Customer credit, independent customer overpayment, supplier advance, and independent supplier overpayment remain distinct classifications; their later use follows D-110 and D-115.
- No allocation or balance change is created merely by opening a screen, changing a filter, or viewing a preview.

## 6. Checks and non-cash instruments

- Check lifecycle status and settlement status remain separate.
- A check pending collection must not be presented as cash or bank balance.
- The effective policy snapshot for each received check determines when the linked receivable is settled; later store-default changes do not rewrite historical checks.
- A check transferred to a supplier does not settle the payable until actual collection is confirmed, consistent with D-127.
- Returned checks and reversals appear as linked financial events; the original receipt/payment is never erased.
- Check details should show current holder/location and full event history when transferred or returned.

## 7. Opening balances and historical data

- Opening balances must show their direction (receivable/payable), amount, effective/document date, and source/setup reference.
- Once posted, an opening balance cannot be changed through ordinary person-profile editing.
- Any correction must use an approved auditable financial adjustment workflow.
- Historical records remain visible when a person is archived; archival must not hide balances or source documents.
- If a person has both roles, opening receivable and opening payable are separately represented.

## 8. States and failure handling

- **No transactions:** show a clear empty state and the role-specific opening-balance action only where permitted.
- **Only unapplied credit/advance:** show it separately; do not label it as a settled invoice.
- **Pending check:** show check value and settlement policy separately from available funds.
- **Partially settled invoice:** show original amount, allocated amount, and remaining amount.
- **Correction/reversal:** preserve original and correction chain.
- **Closed financial period:** block ordinary posting/editing and direct the user to the approved controlled correction path.
- **Offline/stale data:** identify last reliable update; do not show stale totals as current without a warning.
- **Partial data failure:** preserve accessible records but suppress totals/running balance if the authoritative result is incomplete.
- **Duplicate submission:** financial actions remain idempotent; statement refresh must never create a transaction.

## 9. Acceptance criteria

- Customer receivable and supplier payable contexts remain separate for a person with both roles.
- The account balance is sourced from authoritative financial records.
- Every statement line opens its source document and linked events.
- Invoice amount, allocated amount, and remaining amount reconcile.
- Payment total equals method breakdown and the sum of allocations plus explicitly classified unapplied amount.
- Allocation follows D-126 by default and can be explicitly reviewed/changed before posting.
- Customer credit, independent overpayment, supplier advance, and independent overpayment are not conflated.
- Check lifecycle and debt settlement are displayed independently.
- Corrections never overwrite the original transaction history.
- Statement filters and PDF export preserve the selected report scope and authoritative values.
- Missing or stale financial data never produces a fabricated balance.

## 10. Approved product and UX decisions

All eight decisions below are approved for the Stage 1 UX baseline.

1. **Role presentation — approved:** A person who is both customer and supplier has separate customer and supplier account contexts under a shared identity header. Receivables and payables are never automatically netted.
2. **Combined overview — approved:** An optional overview may show gross receivables and gross payables side by side. A single net amount is not the primary balance and must not imply automatic offsetting.
3. **Statement date basis — approved:** Document date is the default statement date/filter basis. Effective date and system registration date may be offered as explicit alternatives where supported by the authoritative financial query.
4. **Running balance — approved:** Show a running balance on statement rows only when supplied by the authoritative financial source. If the result is unavailable or incomplete, suppress the running balance and explain why; never calculate a substitute in the UI.
5. **Opening balance visibility — approved:** Show opening balance as a distinct statement row with its source/setup reference; do not silently fold it into the first transaction.
6. **Unapplied amounts — approved:** Keep customer credit, independent customer overpayment, supplier advance, and independent supplier overpayment as separate classifications, each linked to its source payment and any later allocation/refund.
7. **Reconciliation summary — approved:** Include a compact reconciliation panel for invoice totals, allocated payments, outstanding balances, unapplied amounts, and pending checks. Every displayed figure must be drillable to its authoritative source records.
8. **Statement export — approved:** Support PDF statement export in Stage 1, preserving the selected date range, role context, and filters. Include opening/closing balances only where authoritative values are available, plus the generated timestamp.
## 11. Out of scope

- General ledger account screens, trial balance, journal entry editing, and accountant-only reconciliation tools.
- Automatic offsetting/netting between customer and supplier relationships.
- Bank statement import and automated bank reconciliation.
- Tax/legal advice or statutory statement formats.
- Multi-currency account statements.
- Visual styling, implementation, and database schema.
