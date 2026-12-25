# Stock, accounts, cheques, lifecycle

Source: design sections 5, 10, 11, 12, 14, 15, 16, 17, 20.

## Warehouses
- A warehouse can be a "warehouse" or a "shop"; the store itself exists by default and is the default warehouse.
- Each has name, address, phone, notes, status (active or archived). One is the default for sales and purchases.
- Product location inside a warehouse is **free text** with tappable helper words (shelf, level, row, aisle); the helper list is editable per warehouse.
- Location is stored **per product per warehouse**.

## Stock
- `onHand(product, warehouse) = sum(movements)`. Movement types: initial entry, purchase in, sale out, sale return in, supplier return out, transfer out, transfer in, adjustment.
- A transfer creates a **pair** of movements (out of A, into B) in one transaction.
- Adjustment (stock count) requires a reason.
- Archived products cannot be added to invoices. A product with any history cannot be deleted, only archived.
- Low-stock alert: default threshold in settings for new products; overridable per product.

## Products
- Required: name, unit, first sale price. Optional: category, brand, multiple barcodes, purchase price, second and third sale price, minimum stock, images (up to 5, one main), notes, serial/warranty (only if the module is on), status (active or archived).
- **Internal code** is generated from a formula in settings (fixed text, category code, sequential number with N digits), with a live example.
- Categories: tree stored with parent links; the UI shows two levels (group and subgroup) at first. Defaults come from the store-type template; all are editable and new ones can be created. Template data, not code.
- Optional specs are defined **per category**, inherited by subcategories, chosen with chips (single or multi select), and new values can be added on the spot.
- Units have conversion factors (carton to piece).

## Persons (customers and suppliers)
- One concept "person"; one person can be both. A built-in **cash customer** cannot be deleted and has no account.
- Fields: name (required), role, phones (several), address, notes, default sale price (one of the three), credit limit, opening balance with direction, company name and national id (optional), status.
- Opening balance is recorded like an initial entry and is not editable afterwards.
- A person with history is archived, never deleted.
- Balance is derived from ledger entries (debit and credit with running balance). Customer debt is shown red, credit green.
- Receiving or paying: amount, method, date, note. By default settles the oldest debts first; a specific invoice or installment can be chosen. If payment exceeds the amount being settled, the user chooses at that moment whether the excess becomes a credit balance on the person's account or a separate overpayment pending later settlement/refund (D-110). Record the choice and link the excess to its source payment. Paying by cheque creates a cheque record.
- Debt aging buckets: up to 30, 31 to 60, 61 to 90, over 90 days.

## Cheques (module can be off; D-006, D-007, D-122, D-123, D-127)
- Direction is received or issued. Retain amount in integer Rial, number, bank, Jalali due date, person/issuer, optional Sayad identifier and image, plus links to the originating receipt, invoice or installment where applicable.
- Keep cheque lifecycle and customer-debt settlement as separate state dimensions. The lifecycle and holder/location history are append-only; transfer is not collection, cash or supplier-payment settlement.
- For each newly received cheque, snapshot the effective settlement policy before finalization: **settle on receipt** or **settle only after actual collection**. Store the policy, whether it came from the store default or a per-cheque override, and the selection provenance. Later default changes affect only new cheques (D-006).
- Under **settle on receipt**, the allocated customer receivable is reduced when the cheque is finalized. A bounce reverses that exact settlement once and restores the allocated receivable (D-006/D-007).
- Under **settle after collection**, the customer receivable remains open on receipt. The cheque amount is held against the pending-customer-settlement clearing account; only confirmed collection settles the allocated receivable. A bounce before collection reverses the cheque asset and clearing entry without increasing customer debt a second time (D-006/D-007/D-114).
- If a previously collected cheque is later returned or its collection is reversed, reverse the bank/cheque collection and the customer settlement through linked, idempotent correction events. Do not infer the required customer-debt effect from the cheque's current status alone (D-007/D-122).
- A received cheque transferred to a supplier moves to a separately mapped transferred-cheque asset and records the actual holder, recipient, date, amount and source chain. Transfer alone does **not** reduce supplier payable; supplier payable is settled only after actual collection (D-122/D-127).
- If a transferred cheque bounces while still held by the supplier, do not reopen supplier payable and do not pretend the cheque returned to the store. The customer-receivable counter-account for this case depends on recourse/legal status and remains unresolved; keep the posting fail-closed until that mapping is approved. Reverse the asset transfer only when the cheque physically returns to the store (D-114/D-127).
- Issued cheques remain store obligations until actually cleared; retain payee, amount, issue/due dates, delivery, bounce, cancellation and replacement history. Never silently delete or reuse a cheque.
- Do not implement partial cheque clearance without a separate approved decision. Bank fees and customer recovery claims are separate entries; do not combine the store's actual bank cost with an amount claimed from the customer.
- Reminders before the due date appear in the home "needs attention" list. Optional photo of the cheque.

## Expenses (D-048, D-097)

### Stage 1 — minimum cash expense posting only (D-097)
- Stage 1 exposes only the minimum workflow for a simple, finalized expense that is actually paid from the available sales cashbox. Record the amount, Jalali document date, category/description, recipient or counterparty when applicable, receipt/attachment when applicable, payment method and explicitly selected cashbox.
- Before confirmation, show the amount, selected cashbox and resulting balance. Reject cash payment if the available cash balance is insufficient; do not silently create a negative cash balance or a fictitious funding source.
- Expense recognition, cash outflow and the balanced double-entry posting commit atomically. The expense and cash movement must be linked and reported once; do not create a parallel cashbox-only accounting path.
- Stage 1 does not include the comprehensive expense-management UI or workflows below.

### Stage 2 — comprehensive Expenses module (D-048)
- Configurable categories and recurring schedules (such as monthly rent). A recurring schedule creates due-date reminders; it does not automatically create a finalized expense or payment.
- Store amount, document date, due date where relevant, category, counterparty, payment method/source account or cashbox, payment status, attachments and notes as applicable.
- Support unpaid, partially paid, fully paid and overdue expenses. Each actual payment is a separate linked event; only the amount actually paid reduces the selected cashbox/bank balance.
- Issued cheque creates a cheque record; credit creates a payable to the counterparty. A cost-only record must not silently create a supplier debt.
- Support payments from cashbox, bank and other supported sources through the same expense domain and posting rules. Expense recognition and each actual payment must commit atomically; do not duplicate the same cost in expense reports and purchase landed cost.
- Cancel with reason and history; reverse prior effects rather than deleting a finalized expense.
- Full category management, recurring schedules, unpaid/partial/multi-stage settlement, advanced filters and analytics remain Stage 2 (D-048, development stages).
## Lifecycle of any document
1. Draft (autosaved) then 2. final. Proforma exists only for sales.
3. Cancel: status "cancelled", effects reversed, reason and history kept.
4. Edit after final: reverse previous effects, then register again; keep the change history.
5. Editing or cancelling a purchase whose goods were already sold shows a warning.
6. Several drafts can be open at once; one is the **default** that scanned items go to. Starting an add-to-invoice with no open invoice creates a new draft and makes it default.

## Inventory extensions and supply (D-019, D-031, D-032, D-035 to D-037, D-070, D-072 to D-075)
- Consignment stock is tracked separately from owned stock. Track received, sold, damaged, returned and remaining quantities by owner/consignment batch. Set responsibility for loss or damage from the applicable agreement. Settle with the owner only for quantities sold. Disabling the module hides its UI but preserves data and warns about open documents.
- A product may have multiple units and conversion factors. Store stock in the base unit; convert transaction quantities exactly and enforce the configured precision for the selected product/unit. Do not silently round excess fractional digits (D-104).
- Optional product variants that require separate tracking (such as color/size/capacity) have their own identity and, where needed, barcode and stock. Optional batch/lot tracking retains movement by batch and supports FEFO suggestions for expiry-controlled goods.
- Optional serial/IMEI tracking identifies each physical unit and links the identifier through purchase, sale and return. Warranty information follows the relevant unit and source document.
- Optional reservations reduce the quantity available for other orders without changing on-hand stock. Reservation, release, expiry and conversion to a sale must be traceable and must not reserve the same quantity twice.
- Maintain minimum-stock and out-of-stock alerts per product. Optional replenishment suggestions use a configurable target quantity and current available stock; they are suggestions, not automatic purchase orders.
- Support multiple suppliers per product and retain supplier-specific purchase references/terms where configured. Supplier recommendations are advisory and must not overwrite the supplier selected by the user.

## Person accounts, credit and settlement (D-005 to D-007, D-044 to D-047, D-083, D-084, D-110)
- Person balances are derived from ledger entries; never edit a balance directly. Customer and supplier roles may coexist on one person record.
- Support configurable payment methods and split payments. Store the method, destination account/cashbox, reference and status for each payment component. Cheque payments create or update a separate cheque record.
- Customer credit limits and supplier credit terms are configurable. Exceeding a limit triggers the configured warning/approval path; do not silently block or approve beyond the user's authority.
- Due-date reminders are tied to the actual outstanding balance. Stop or update reminders when the debt is paid, reversed or corrected.
- When payment exceeds the amount being settled, ask at payment time whether the excess becomes a credit balance on the person's account or a separate overpayment pending settlement/refund. Preserve the source payment, person, amount, choice, actor and timestamp. The separate-overpayment option must be settled through a distinct traceable financial operation (D-110).
- Optional customer advance credit/wallet and installment/credit-sale features must be represented by traceable ledger entries, not an editable wallet or balance field. Installment totals must reconcile exactly to the allocated invoice amount (D-107).

## Cheque and banking lifecycle (D-006, D-007, D-091, D-092, D-098, D-114, D-122, D-123, D-127)
- Apply the per-cheque settlement-policy snapshot and the corresponding posting rules described in the Cheques section; never assume that every received cheque settles customer debt at receipt.
- Cheque lifecycle, holder/location, customer receivable settlement and supplier payable settlement are distinct but linked ledgers/events. Transfer to a supplier is not collection or payment; supplier payable remains open until actual collection.
- A bounce reverses only the effects previously posted under the cheque's snapshotted policy. For a transferred cheque still held by the supplier, preserve the actual holder and fail closed on the unresolved customer-receivable counter-account; do not invent a return to store or a supplier-payable reopening.
- Issued cheques are tracked as store obligations with payee, amount, issue/due dates, delivery, clearance, bounce, cancellation and replacement history. A cheque must not be silently deleted or reused.
- Bank statement import/reconciliation is a matching workflow, not an automatic journal-entry generator. Preserve source rows, show exact/probable/unmatched cases, require review for ambiguous matches, and create a separate approved document for any financial adjustment. Reconciliation does not close a financial period.
- For card-reader payments, retain the selected terminal and non-sensitive transaction references. Never store full card numbers or PINs. Multiple terminals must remain distinguishable and reconcilable with their destination bank accounts.

## Document integrity, periods and audit (D-001, D-002, D-026 to D-029, D-038)
- Keep document date, effective date when applicable, system creation/update timestamps and actor identity distinct. Backdated documents require impact preview where later stock/cost/profit records may be affected.
- A finalized document is corrected by a linked reversal/correction and, when applicable, a replacement document. Never delete a finalized financial/stock document or mutate its history without an audit trail. Operations spanning stock, accounts and ledger must be atomic.
- Record important before/after values, actor, timestamp and reason where required. Do not generate audit noise for every UI interaction.
- Soft-delete or deactivate reusable master data. Hard deletion is allowed only when there is no history or dependency. Financial/operational records are reversed or corrected through documents.
- Financial periods may be monthly or custom. Normal edits to a closed period are blocked; reopening requires an authorized manager, reason and audit record. Corrections to a closed period use a controlled correction document.
- Document numbering is independently configurable by document type. Final numbers are unique and immutable; a voided number is retained and never reused.
- Drafts, proformas and orders do not affect stock or balances until finalization. Converting an order/proforma to a final document preserves source/destination links and must not duplicate financial or inventory effects.

## Branches, roles and cash operations (D-020, D-021, D-043, D-064 to D-066, D-095, D-097, D-099)
- The initial operating mode is a single branch and single user. Future branch-aware records must identify their branch; stock, cashboxes, sales and expenses remain branch-specific, with consolidated reporting and documented inter-branch transfers.
- Future multi-user support uses explicit roles and permissions, including branch scope and approval limits. The initial single-user version still records actor/system provenance where available.
- Optional shift/cashbox management tracks opening float, receipts, withdrawals/transfers, expected closing balance, counted cash and the resulting shortage/overage. Non-cash payments are not counted as physical cash.
- An expense paid from a cashbox must create the expense and reduce that cashbox in one atomic operation. Unpaid and partially paid expenses do not reduce cash by their unpaid amount.
- A petty-cash fund is distinct from the sales cashbox. Funding the petty cash is a transfer; the expense paid from it is a separate event. Never count the same payment as both a cashbox outflow and a second bank/cash expense.

## Accounting integration and fixed assets (D-066, D-093, D-097)
- Every finalized financial event must map to balanced double-entry ledger postings in the accounting core, even when the user sees a simplified interface. Operational documents and ledger postings must commit atomically and be reconcilable.
- Fixed assets are separate from merchandise stock. Acquisition, location/holder changes, maintenance, depreciation, impairment where applicable, disposal and gain/loss must have traceable events. Depreciation parameters and any retrospective changes require preview and controlled accounting adjustments; do not rewrite closed periods.

## Sales contacts (stage 2)
- Optional phone number of a walk-in customer at checkout, kept in a **separate list** from persons, with an optional advertising-consent checkbox that is **off by default**.
- Invoice sending: SMS opens the phone's SMS app with a text summary; the PDF goes through the system share sheet to any messenger.
- An advertising text from settings is appended to messages and can be switched off per send.
- Bulk ads: only to contacts who consented; manual sending in stage 2.


## Double-entry posting and closed periods (D-114, D-115)
- Every finalized financial event creates balanced debit/credit postings. The operational document, stock/account effects and journal entries commit atomically; no event may finalize without a valid, versioned account mapping.
- Sales post cash/bank or customer receivable against sales revenue and, when enabled, tax payable. Cost of goods sold debits COGS and credits inventory. Purchases debit inventory and applicable cost/tax accounts against cash/bank or supplier payable.
- Customer receipts debit cash/bank/cheques receivable and credit customer receivables. Supplier payments debit supplier payables and credit the payment source. Paid expenses debit expense/asset and credit payment source; unpaid expenses credit payable until payment.
- Discounts, returns, reversals and corrections use linked contra/adjustment entries. Never delete the original posted journal.
- Customer overpayments are either customer credit or a separate liability pending settlement/refund; supplier advances are receivables. A separate overpayment is not revenue and later allocation/refund is a distinct linked event (D-110, D-114).
- Financial periods default to monthly, with custom ranges allowed. Closing requires balanced journals, no unfinished financial operations and reviewed reconciliation exceptions. After close, ordinary posting/edit/delete/cancel is blocked.
- Correct a closed-period item by a linked correction/reversal in the first open period by default; preserve the closed period's reports. Reopening requires manager authorization, mandatory reason and audit trail; re-run close controls afterward (D-115).


## Supplier overpayment — D-169
- If a supplier payment exceeds eligible outstanding payables, require an explicit disposition for the excess before finalization.
- Supplier advance is a receivable/asset against the supplier and may be explicitly allocated to future purchase invoices.
- Independent supplier overpayment is a separate receivable/asset titled «مطالبه اضافه‌پرداخت مستقل از تأمین‌کننده»; do not auto-net it against future invoices. Allocation/refund requires a separate linked financial operation.
- Do not create an immediate refund in the same payment operation. The sum of payable allocation, supplier advance and independent overpayment must equal the payment total exactly.
- A cash component exceeding the selected cashbox's available balance blocks the entire payment finalization; never create a negative cashbox or silently cap the cash component. Revalidate inside the atomic posting transaction.
- Both paths require balanced, versioned mappings under D-114/D-123 and retain source-payment, actor, timestamp and audit links.
