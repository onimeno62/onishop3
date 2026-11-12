# UX proposal: sales and purchase invoice workflows

**Status:** UX proposal — Stage 1 product and financial-domain decisions pending approval.  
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
- Status clearly distinguishes draft, finalized, partially settled, settled, overdue (if supported), and cancelled/corrected states.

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

## 9. Product and domain decisions required

1. **Invoice-to-order cardinality:** Should Stage 1 allow multiple invoices for one order, one invoice for multiple orders, or only one order per invoice? Proposal: multiple invoices per order; one source order per invoice for simpler traceability.
2. **Standalone invoices:** Confirm direct sales and direct purchase invoices may be created without an order.
3. **Invoice timing:** Confirm sales invoices may be created before, during, or after fulfillment, and purchase invoices before, during, or after receipts, without automatically changing physical stock.
4. **Quantity caps:** Should order-linked invoice quantities be capped at remaining uninvoiced order quantity? Proposal: yes, with explicit amendment/correction rather than silent over-invoicing.
5. **Finalized invoice correction:** Which Stage 1 model is required: full cancellation/reversal only, or also partial credit/debit adjustment documents? Do not assume local legal/tax treatment.
6. **Tax and statutory fields:** Which tax/VAT fields, identifiers, and invoice numbering requirements are in scope for the initial Iranian market? Requires domain/legal confirmation before specification.
7. **Dates and backdating:** Should invoice dates be editable/backdatable independently of system-created audit timestamps? Proposal: preserve both document date and immutable system creation/finalization timestamps.
8. **Discounts and rounding:** Confirm allowed invoice-level and line-level discounts, rounding precision, and whether tax is calculated before or after discounts. Must align with authoritative financial rules.
9. **Payment allocation:** Should Stage 1 support explicit allocation of one payment across multiple invoices and one invoice settled by multiple payments? Proposal: yes for partial payments; exact allocation UX to be specified with the financial workflow.
10. **Price snapshots:** Confirm finalized invoice lines preserve the exact product name, code, unit, quantity, unit price, discount, and tax treatment used at finalization.

## 10. Out of scope

- E-invoicing authority integrations, statutory submission, and claims of legal compliance before requirements are verified.
- Automated tax advice or inferred tax rates.
- Bank/payment gateway integrations.
- Multi-currency accounting and foreign exchange.
- Advanced recurring invoices, consolidated statements, and automated collection.
- Visual styling, implementation, and database schema.
