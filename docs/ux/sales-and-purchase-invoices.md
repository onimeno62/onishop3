# UX specification: sales and purchase invoice workflows

**Status:** Approved UX baseline for Stage 1. Section 9 is read with owner decisions D-166/D-167: Stage 1 sales tax is disabled; correction, D-001/D-115 dates, discount, rounding, payment capture and physical-stock boundaries are defined. WAC recognition timing remains an explicit accounting/engineering gate.  
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.  
**Scope:** Sales and purchase invoice lifecycle, document linkage, line editing, totals, finalization, status presentation, and correction entry points. Visual styling, tax/legal compliance conclusions, accounting implementation, and database schema are out of scope.

## 1. Purpose and document boundaries

Invoices record the commercial transaction and its financial implications. They are distinct from orders, physical inventory movements, and payments.

- A sales order records requested goods/services and commercial intent; it does not itself issue stock or create a receivable merely by being confirmed.
- A purchase order records intended procurement; it does not itself receive stock or create a payable merely by being confirmed.
- A sales invoice records a sale and its financial effect. Physical handover follows the approved fulfillment/POS workflow.
- A purchase invoice records a supplier purchase and its financial effect. Physical stock receipt follows the approved purchase receipt workflow.
- Payments and receipts are separate financial documents linked to the relevant customer/supplier account and, where applicable, invoice/order.
- The interface must not imply that invoice finalization automatically means goods were received/delivered or money was paid.

## 2. Entry points and source linkage

### Sales invoice
- Create a direct sales invoice from the sales/POS area.
- Create an invoice from a confirmed sales order, with eligible outstanding lines prefilled.
- Open an existing invoice from customer account, sales list, or linked order.
- A sales invoice may be linked to an order, but order linkage must not silently duplicate quantities or prices.

### Purchase invoice
- Create a direct purchase invoice from the purchase area.
- Create an invoice from a confirmed purchase order, with eligible outstanding lines prefilled.
- Open an existing invoice from supplier account, purchase list, or linked order.
- Purchase invoice and stock receipt remain separate; one purchase may have multiple receipt documents.

### Linkage rules to resolve
- Whether Stage 1 permits multiple invoices against one order and whether one invoice may cover multiple orders.
- How invoice lines relate to order lines when quantities, prices, or descriptions differ.
- Whether invoice creation can precede or follow partial fulfillment/receipt. Existing order UX allows linked invoices before, during, or after fulfillment; purchase-side equivalent needs confirmation.
- How standalone/direct invoices behave when no order exists.

## 3. Invoice form structure

### Header
- Document type and unique human-readable reference.
- Customer or supplier, selected from existing people or created through the approved person flow.
- Document date using the app's Jalali display convention; exact backdating policy remains open.
- Optional linked order(s), delivery/receipt references, and internal note.
- Payment terms/due date only if the Stage 1 financial model supports them.
- Status is presented as two separate dimensions (per §6): document status (draft, finalized, cancelled/voided, corrected) and payment status (unpaid, partially paid, settled). Overdue appears only where its calculation and authoritative source are supported; list/filter surfaces must not mix the two dimensions into one group.

### Lines
- Product/service search by name, internal code, or barcode.
- Product/variant and unit selection; stock-managed goods and non-stock services are visibly distinguishable.
- Quantity, unit price, line discount, and line total.
- Product price and description are snapshotted on finalization; later product edits must not rewrite historical invoice content.
- For order-derived invoices, show ordered, previously invoiced, and remaining quantities where reliable.
- Purchase-side lines may include supplier cost details; landed-cost/transport allocation remains governed by the purchase-cost workflow, not silently embedded as an arbitrary invoice total.
- Duplicate product selection should follow a consistent line merge/focus rule.
- Quantity precision and monetary rounding must follow authoritative product/business rules.

### Totals and review
- Subtotal, discounts, tax/fees (only when configured and legally/domain-approved), rounding, and final payable/receivable amount.
- Show currency unit explicitly; app stores Rial and may display Toman according to settings.
- Review all adjustments before finalization.
- No UI-only calculation may become authoritative financial data; totals must be validated by domain logic.

## 4. Draft, finalization, and immutability

- Draft invoices are editable and do not create finalized account balances.
- Saving a draft must not issue or receive stock.
- Finalization validates party, lines, quantities, prices, discounts, totals, and applicable financial rules.
- Finalization is atomic: invoice and its authoritative financial effects are either committed together or not committed.
- Repeated submission must not create duplicate invoices or duplicate balance effects.
- Finalized invoice content is immutable; product edits do not rewrite its snapshots.
- A finalized invoice cannot be physically deleted. Cancellation, reversal, credit/debit adjustment, or correction must use an explicit linked workflow approved for the applicable legal/accounting model.
- Failed finalization preserves draft data where possible and explains which fields need correction.

## 5. Relationship to inventory and fulfillment

### Sales
- Finalizing a sales invoice does not automatically decrease stock unless the user is completing an explicitly approved POS immediate-handover flow.
- Immediate POS handover coordinates invoice finalization and stock issue without duplicate movement.
- A sale invoiced for later delivery remains unfulfilled until a separate fulfillment document is finalized.
- A customer return uses the approved sales return workflow and remains linked to the original sale/invoice.

### Purchases
- Finalizing a purchase invoice does not automatically increase stock.
- Stock enters only through a purchase receipt linked to the purchase/order according to the approved receipt rules.
- Multiple partial receipts are allowed; received and outstanding quantities remain visible.
- Purchase return uses the approved purchase return workflow and does not silently change supplier settlement.

## 6. Financial status and payments

- Invoice status and payment status must be separate.
- A finalized unpaid invoice remains unpaid/open; it must not be described as settled.
- Partial payments are recorded through the existing payment workflow and linked to the invoice/account as appropriate.
- Payment allocation across one or multiple invoices, unapplied advances, overpayments, and refunds require explicit financial-domain decisions.
- Customer/supplier account balances must come from authoritative financial records, not sums improvised in the UI.
- Invoice correction and payment reversal are distinct workflows; correcting an invoice must not silently erase or rewrite an actual payment.

## 7. Exceptional states

- **Empty draft:** cannot be finalized.
- **Missing party:** block finalization unless anonymous sale is explicitly allowed for that sales channel.
- **Archived product:** existing order-linked lines may remain visible; adding archived products to a new invoice is blocked.
- **Price changed after draft creation:** show the draft's current stored price and provide an explicit refresh/reprice action; never silently change the amount.
- **Order changed/cancelled:** revalidate source quantities and status before finalization.
- **Partial receipt/fulfillment:** show invoiced, received/fulfilled, and outstanding quantities separately.
- **Offline:** drafts may be saved locally; finalization requires authoritative local validation and safe transaction handling.
- **Duplicate submission:** idempotent.
- **Corrupt/missing linked data:** block unsafe finalization and preserve the draft.
- **Finalized document correction:** navigate to the approved linked correction/return process; do not offer edit/delete.

## 8. Acceptance criteria

- Sales and purchase invoices are distinct from orders, inventory movements, and payments.
- Drafts do not create finalized financial balances or stock movements.
- Finalization validates and atomically commits the invoice and its authoritative financial effects.
- Historical line descriptions, quantities, units, and prices remain stable after product edits.
- Invoice and payment statuses are independently visible.
- Sales fulfillment and purchase receipt remain explicit workflows except for the coordinated POS immediate-handover case.
- Partial order invoicing/receiving/fulfillment quantities cannot exceed their respective eligible balances.
- Finalized invoices are immutable and corrected only through linked, auditable workflows.
- Rial storage and configured Rial/Toman display are consistent.
- Totals and balances come from authoritative domain logic.

## 9. Approved product decisions and remaining domain clarifications

1. **Invoice-to-order cardinality:** Stage 1 supports multiple invoices against one order. Each order-linked invoice references one source order only. Combining multiple orders into one invoice is out of scope for Stage 1.
2. **Standalone invoices:** Direct sales and direct purchase invoices may be created without an order. Such invoices still require the applicable customer/supplier and normal validation.
3. **Invoice timing:** Sales invoices may be created before, during, or after fulfillment; purchase invoices may be created before, during, or after receipts. Invoice finalization does not itself change physical stock, except the explicitly coordinated POS immediate-handover flow.
4. **Quantity caps:** For order-linked invoices, invoiced quantities cannot exceed the remaining uninvoiced quantity. Changes to confirmed order quantities must use the controlled amendment workflow; over-invoicing is not silently allowed.
5. **Finalized invoice correction (D-167):** finalized invoices are immutable. Full correction uses a linked reversal/cancellation with reason and history, followed by a separate replacement when needed. Partial physical returns use Module 7. The UI does not claim a statutory document label.
6. **Tax and statutory fields (D-167):** Stage 1 sales tax is disabled. No VAT rate, statutory identifier, generic sales-tax toggle or compliance claim is exposed. Detailed jurisdiction-specific sales tax is deferred. Approved purchase-cost tax classification rules D-015/D-018/D-105 remain unchanged.
7. **Dates and backdating (D-001/D-115/D-167):** document date remains separate from immutable system timestamps. Backdating follows D-001 with impact preview and required authorization; closed periods follow D-115 and are corrected in the first open period through a linked document.
8. **Discounts and rounding (D-014/D-004/D-017/D-167):** line discount cannot exceed line gross; invoice discount cannot exceed subtotal after line discounts; negative totals are rejected. Calculation order and allocation trace follow the calculations reference; integer Rial and final-stage rounding follow D-014. Sales tax is zero in Stage 1.
9. **Payment allocation (D-110/D-126/D-167):** immediate split-payment components may be captured in the invoice flow through Module 9's canonical payment service and committed atomically with the invoice. Standalone receipts/payments, cross-invoice allocation, advances, overpayments and refunds remain Module 9 workflows; the invoice UI must not duplicate ledger logic.
10. **Price snapshots:** On finalization, each invoice line preserves the exact product/service name, code, variant, unit, quantity, unit price, discount, and applicable tax treatment used for that invoice. Later product or price-list edits never rewrite finalized invoice history.

### Domain clarifications that remain open

- Confirm statutory invoice fields, numbering, tax/VAT treatment, and any mandatory document types for the target market.
- Define the exact document taxonomy and accounting treatment for full and partial finalized-invoice corrections.
- Define invoice date bounds/backdating policy, discount limits, calculation order, rounding precision, and tax interaction in the authoritative financial rules.
- Define payment allocation edge cases, including unapplied advances, overpayments, and refunds.

## 10. Out of scope

- E-invoicing authority integrations, statutory submission, and claims of legal compliance before requirements are verified.
- Automated tax advice or inferred tax rates.
- Bank/payment gateway integrations.
- Multi-currency accounting and foreign exchange.
- Advanced recurring invoices, consolidated statements, and automated collection.
- Visual styling, implementation, and database schema.


## Owner disposition — D-150 (2026-11-29)

For the Sales Invoice List, present the three existing approved row actions — receipt, return, correction — in a trailing per-row overflow menu. Preserve the actions and their existing destinations; do not add swipe, long-press, gesture, or new action. The menu must use accessible touch targets and be checked at 320/360/400 dp. This resolves the presentation-trigger choice only; the visual specification and visual status remain Draft until the owning visual artifact is updated and reviewed. No invoice, tax, payment, correction, or accounting rule is changed.


## 11. Sales Invoice List — D-146 visual application (Approved under D-151, 2026-11-29)

- Preserve the already-approved list header, search/filter hierarchy, invoice identity and separate invoice/payment status fields.
- Each invoice row retains its existing trailing overflow trigger from D-150. The menu contains exactly the three existing actions: «دریافت»، «مرجوعی»، «اصلاح». Each item has a text label and a distinct, non-color-only icon; the full menu row has a minimum 48dp target.
- Anchor the menu to the trailing row action in RTL. It must not cover the invoice number or status, and opening/closing it must not navigate or mutate the invoice.
- Do not add swipe, long-press, row tap shortcuts, quick actions, or any fourth action. The existing row body retains its approved destination.
- At 320/360/400dp, menu labels remain readable; if the menu exceeds available height, use the platform's standard scrollable menu surface rather than reducing target size.
- Light/Dark/System use D-146 surfaces, text and semantic status tokens. Invoice status and payment status remain independent.

**Status:** Visual specification Approved under delegated D-151; D-7 responsive/accessibility verification remains. No invoice or payment rule is changed.


## 12. Owner disposition — D-166 and D-167 (2026-12-25)

- Sales invoice variant selection and barcode resolution follow D-166 and the exact behavior in product-categories-variants-warehouses.md §7. Variant identity is resolved before finalization; ambiguous/unknown scans preserve the draft and never guess.
- Sales tax is disabled in Stage 1; no VAT/statutory fields or generic tax toggle are shown (D-167).
- Full invoice correction uses linked reversal/cancellation and optional replacement; partial goods returns use Module 7. Payment reversal remains separate.
- Date behavior follows D-001/D-115; discounts and rounding follow D-004/D-014/D-017 and the calculations reference.
- Immediate payment components are created through the canonical Module 9 payment service. Payment and invoice statuses remain separate.
- Invoice finalization does not post physical stock, except the coordinated POS immediate-handover path; purchase receipt remains separate.
- WAC trigger remains unresolved and is a stop condition for implementation of purchase-cost recognition.

These decisions close C-12 within the listed scope and C-5 §7-4 behavior only. They do not approve visual UI, close C-5 §7-5 or authorize implementation/merge.
