# UX specification: expense management and recurring expenses

**Status:** Approved future-stage UX baseline. All eleven product and UX decisions in Section 10 are approved; approval of these UX rules does not move the full expense module into Stage 1.  
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.  
**Implementation stage:** Stage 2 for the full expense module, recurring schedules, expense review, and expense reporting. Stage 1 is limited to the simple cash-paid expense flow defined by D-097 and the development-stage plan; it does not include unpaid/partially paid expense lifecycle, recurring schedules, or the reporting scope below.  
**Scope:** This document specifies the future full operating-expense experience, including categories, payment linkage, attachments, recurring expense schedules, review, and reporting. It complements the approved payment, invoice, person-account, and inventory-cost workflows; it does not replace or redefine them.

## 1. Purpose and boundaries

The expense module records costs incurred to operate the store and makes their payment state and supporting evidence traceable.

Core principles:

- An operating expense is not automatically a purchase invoice, inventory receipt, supplier payable, or inventory cost.
- A cost directly attributable to acquiring or bringing inventory to its usable/saleable condition must follow the approved purchase-cost allocation workflow when it is intended to affect inventory valuation.
- The same real-world cost must not be recorded twice as both an operating expense and an inventory purchase cost.
- Expense recognition and cash/bank settlement are separate events. Recording an expense does not imply that it has been paid.
- Payments use the existing payment workflow and payment-method lifecycle; the expense module must not create a parallel payment engine.
- Expense totals, outstanding amounts, and financial effects must come from authoritative financial records, not calculations owned by the UI.
- Stage 1 remains single-user and offline-first.

## 2. Expense types and classification

### 2.1 Operating expenses

Examples include rent, utilities, communications, salaries/contractor costs, maintenance, advertising, office supplies, subscriptions, and bank/service fees.

The category list should be configurable by the store. A starter set may be offered during setup, but users can add, rename, reorder, deactivate, and optionally assign a parent category.

### 2.2 Inventory-related costs

Costs attributable to a purchase or inventory batch—such as inbound freight, insurance, customs or handling where applicable—must be entered through the purchase-cost workflow and allocated according to its approved rules.

If a user starts an ordinary expense and chooses an inventory-related classification, the UI should explain the distinction and offer navigation to the relevant purchase-cost workflow. It must not silently convert or duplicate the record.

### 2.3 Other financial events

- Supplier invoice and purchase invoice amounts remain in purchase workflows.
- Loan principal, owner capital movements, transfers between cash/bank accounts, and personal withdrawals are not ordinary operating expenses.
- A tax, payroll, or statutory obligation must not be assigned an invented accounting treatment. Specialized tax/payroll compliance is outside this UX proposal unless separately specified.

## 3. Expense list and entry points

Entry points:

- Main navigation > Expenses.
- Dashboard quick action.
- Expense category/report drill-down.
- Recurring expense schedule and due reminder.
- Relevant cash/bank/payment context, where a permitted action exists.

Expense list should support:

- Search by title, reference, payee, and note.
- Filters for date range, category, payment state, recurring/non-recurring, and status.
- Sorting by date, amount, category, or due date where applicable.
- Clear separation of recorded amount, paid amount, and remaining amount where authoritative data supports them.
- Quick access to add expense and recurring schedule.
- Export of a filtered expense report in the supported Stage 1 format.

List rows should identify the expense, category, date, amount, and payment state without presenting an unpaid expense as paid.

## 4. Create and edit expense

### 4.1 Required information

- Expense title/description.
- Category.
- Amount, stored in integer Rial and displayed using the store's configured money display (Toman by default).
- Expense/document date, subject to the approved date and financial-period rules.
- Payee/person, optional unless required by the selected workflow.
- Note, optional.
- Supporting attachment, optional.
- Payment state is derived from linked payment records; it is not a freely editable label.

### 4.2 Optional details

- Due date, where the expense is payable later.
- Reference number or external document number.
- Cost center/project/tag, only if enabled and supported.
- Tax/fee details only when the applicable financial rules are defined and approved.
- Internal note distinct from the document description.

### 4.3 Save and finalization

The UX must clearly distinguish an editable draft from a recorded/finalized expense if the domain workflow supports drafts.

- Draft save does not create a payment or cash/bank movement.
- Finalization records the expense event through the authoritative financial workflow.
- Finalized records are not silently overwritten; corrections follow a linked, auditable financial correction workflow.
- The form must preview the amount, date, category, payee, and any linked payment before finalization.
- Duplicate submission/retry must not create duplicate expense records.

## 5. Payment and settlement

- An expense may be recorded as unpaid and settled later.
- Payment may be initiated from expense details or from an eligible expense review action.
- Payment uses the existing payment dialogs and payment methods, including their check lifecycle and allocation rules.
- A single expense may support partial payments if the financial domain supports them; paid and remaining amounts must be authoritative.
- A payment may settle multiple expenses only through explicit allocation in the shared payment workflow; no implicit cross-expense allocation is introduced by this screen.
- A payment record must link back to the expense and appear in relevant cash/bank and financial histories.
- Editing the expense amount after a payment exists must use a controlled correction path and show the effect on linked settlement.
- A pending check must not be presented as cash/bank settlement unless the effective check policy and authoritative financial state say the payable has been settled.

## 6. Recurring expenses

### 6.1 Schedule setup

A recurring expense template should capture:

- Title and category.
- Expected amount or an explicitly variable amount.
- Frequency: weekly, monthly, quarterly, yearly, or a supported custom interval.
- Start date and optional end date.
- Next due date.
- Optional payee, note, and attachment/reference guidance.
- Reminder preference.
- Whether each occurrence requires user review before it becomes a finalized expense.

### 6.2 Occurrence generation

A recurring template is a schedule, not itself a posted expense or payment.

Each due occurrence must have its own identity and traceability to the template. The system must not silently create a cash/bank movement merely because a schedule date arrives.

The UX should support a review queue where the user can confirm the occurrence, update its actual amount/date/details, skip it with a reason, or mark it not applicable. The exact generation and auto-post policy is a decision requested in Section 10.

### 6.3 Schedule changes

- Editing a template affects future occurrences only by default.
- Previously generated or finalized expenses retain their historical values.
- Pausing a schedule stops future reminders/generation without deleting its history.
- Resuming requires an explicit next due date or a clearly previewed catch-up rule.
- Deleting a template with historical occurrences must be replaced by deactivation; historical links remain intact.
- Changing frequency or amount must show the effective-from date and whether an already generated next occurrence is affected.

### 6.4 Missed and overdue occurrences

- Overdue items must be visibly distinguished from upcoming items.
- The app must not generate an uncontrolled backlog of duplicate expenses after a long period offline.
- On reopening after offline time, show due occurrences for review and apply the approved catch-up rule.
- Skipped occurrences remain auditable and must not be silently recreated.

## 7. Attachments and evidence

- Support optional photo/PDF evidence where device capability permits.
- Attachments belong to the expense record and remain available from its details.
- The user can add, preview, and remove an attachment while the record is still editable.
- After finalization, evidence changes must be traceable; do not silently replace historical evidence.
- Attachment failure must not create a partially finalized expense. The UI must clearly state whether the expense was saved and whether the attachment was not.
- Offline attachment storage and backup/export behavior must follow the app's approved file and backup policies.

## 8. Expense details and history

Expense details should show:

- Description, category, amount, date, payee, reference, and note.
- Current status and authoritative paid/remaining amounts where available.
- Linked payments and their method/status breakdown.
- Attachment previews.
- Recurring template/source link, if generated from a schedule.
- Creation/registration timestamp and correction history.
- Links to relevant financial records.

Actions are capability- and state-dependent: edit draft, finalize draft, record payment, add evidence, correct through an approved workflow, deactivate category/template where permitted, or export/share details.

## 9. Reporting and dashboard integration

**Stage 2 expense reporting** should support:

- Expense totals by date range.
- Breakdown by category.
- Paid versus unpaid/partially paid amounts.
- Recurring versus one-time expenses.
- Comparison with a previous period where the reporting source supports it.
- Drill-down from each total to the underlying expense records.
- Export that preserves selected date range and filters.

Reports must distinguish expense recognition date from payment date. A report must identify which date basis it uses. Expense totals must not include inventory costs already included in cost of goods sold unless the report explicitly presents a separate inventory-cost view; prevent double counting in profit reporting.

Dashboard summaries should be concise: current-period expense total, unpaid/overdue expenses, and upcoming recurring items. Each summary must open the filtered source list.

## 10. Approved product and UX decisions

1. **Expense lifecycle — approved:** Support both draft saving and explicit finalization. Drafts do not affect finalized financial balances.
2. **Payment separation — approved:** Recording an expense does not imply payment. Payment is a separate linked operation using the existing payment workflow.
3. **Partial settlement — approved:** One expense may be settled through multiple partial payments, subject to authoritative financial allocation rules.
4. **Recurring generation — approved:** A due schedule creates a draft/review item only; it never automatically posts a payment.
5. **Variable recurring amount — approved:** Recurring templates may use variable amounts; actual amount confirmation is required before finalization when marked variable.
6. **Missed schedule behavior — approved:** After offline periods, present individual missed occurrences with a safe catch-up preview; do not automatically bulk-post them.
7. **Categories — approved:** Use editable hierarchical categories with a starter list. Deactivate rather than hard-delete categories used historically, and preserve historical category labels on finalized expenses.
8. **Attachments — approved:** Support optional photo/PDF evidence. Changes after finalization must be traceable, and file-storage failure must not cause partial finalization.
9. **Expense date and reporting — approved:** Keep expense/document date separate from payment date. Default expense reports to expense/document date and provide an explicit payment-date view/filter.
10. **Stage 2 reports — approved UX:** Support category breakdown, paid/unpaid status, recurring/one-time distinction, drill-down, and filtered export. These reporting capabilities are not part of Stage 1. Accounting and profit formulas remain governed by finance-domain rules.
11. **Inventory-cost boundary — approved:** Inventory-attributable purchase costs remain in the purchase-cost workflow and are excluded from ordinary operating expense totals to prevent double counting.

## 11. Acceptance criteria

These criteria apply when the full Stage 2 expense module is implemented. They are not Stage 1 acceptance criteria; Stage 1 remains limited to the simple cash-paid expense flow defined by D-097 and `docs/development/stages.md`.

- An operating expense can be recorded without creating a payment or stock movement.
- An expense cannot be confused with a purchase invoice, inventory receipt, or inventory cost.
- Inventory-attributable costs route to the purchase-cost workflow and are not duplicated as operating expenses.
- Amounts use integer Rial storage and the configured display unit.
- Expense/document date and payment date remain distinct.
- Drafts do not affect finalized financial balances.
- Finalized expense corrections preserve the original record and linked history.
- Payment records link to the expense and reuse existing payment/check rules.
- Partial settlement, if enabled, reconciles paid amount and remaining amount from authoritative records.
- Recurring templates create traceable individual occurrences and do not create payments automatically.
- Offline catch-up does not duplicate or silently bulk-post occurrences.
- Historical occurrences are not rewritten by template changes.
- Attachment failure is reported separately and cannot leave a misleading partial finalization.
- Reports distinguish expense date from payment date and drill down to source records.
- Expense totals do not double-count inventory costs.

## 12. Out of scope

- Full general ledger, journal entry editor, chart-of-accounts configuration, and statutory financial statements.
- Payroll calculation, tax filing, VAT/legal compliance, and jurisdiction-specific statutory expense documentation.
- Bank feed import and automated bank reconciliation.
- Automatic payment execution or bank transfer initiation.
- Inventory purchase-cost allocation details, which remain governed by the purchase-cost workflow.
- Multi-user approvals and role-based authorization workflows beyond Stage 1.
- Visual styling, implementation, and database schema.
