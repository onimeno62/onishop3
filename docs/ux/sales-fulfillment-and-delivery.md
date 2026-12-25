# UX specification: sales fulfillment and delivery

**Status:** Approved UX for Stage 1. All seven product decisions in Section 9 are approved.  
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.  
**Scope:** Physical fulfillment of customer sales, stock issue, partial handover, delivery evidence, and linkage to sales orders/invoices. Visual styling, accounting implementation, and database schema are out of scope.

## 1. Purpose and boundaries

Sales fulfillment records the physical handover or dispatch of goods to a customer. It is distinct from a sales order, sales invoice, and payment.

- A sales order records the customer's request/commitment; it does not decrease stock.
- A sales invoice records the commercial/financial transaction; it does not by itself prove physical handover unless an explicitly approved direct POS flow combines the actions.
- A fulfillment document records which stock-managed goods physically left the store and when.
- A payment records money received; it does not itself fulfill goods.
- The workflow must use the authoritative inventory movement rules. No direct stock edits or negative stock.

## 2. Entry points

- From a confirmed sales order: **Fulfill / deliver**.
- From an eligible sales invoice: **Record handover**, where invoice-linked fulfillment is supported.
- From POS checkout: direct-sale flow may combine invoice and immediate handover only under the approved POS policy; do not duplicate stock movements.
- From a customer account/order history: open the source order/invoice first, then start fulfillment.

## 3. Fulfillment document

### 3.1 Header

- Unique fulfillment reference and system timestamp.
- Linked sales order (required when fulfillment is for an order).
- Linked sales invoice (optional according to invoice timing policy).
- Customer snapshot from source document; anonymous customer allowed only when source sale was anonymous.
- Handover method: in-store pickup or delivery, if supported.
- Delivery address/contact and optional carrier/reference when applicable.
- Notes and handover evidence fields only if supported in Stage 1.
- Stock source context: store stock or selected warehouse; exact source location when detailed locations are enabled.

### 3.2 Lines

- Select only stock-managed products/variants from the linked order or eligible sale.
- Show ordered/sold quantity, previously fulfilled quantity, cancelled quantity, outstanding quantity, current transferable/available quantity, and this-fulfillment quantity.
- Exact variant and unit are required.
- For detailed locations, source location is explicit; no silent withdrawal from arbitrary locations.
- One document may contain multiple lines and source locations only if each line records its own source. If a shared-source form is simpler, enforce one source per document and split documents for other sources.
- Non-stock services do not create fulfillment stock movements.

## 4. Validation and stock posting

- Fulfillment quantity must be positive and respect unit precision.
- Cumulative fulfilled quantity cannot exceed eligible outstanding quantity on the source order/sale.
- Available stock is revalidated at finalization; stale availability displayed earlier is informational only.
- Negative stock is prohibited.
- A line with insufficient stock must be reduced, removed, or left outstanding; no forced override in Stage 1.
- Draft save does not change stock or order fulfillment status.
- Finalization atomically decreases stock for all lines and updates derived fulfilled/outstanding quantities; all lines post or none.
- Repeated finalization is idempotent.
- On failure, no partial stock movement is posted and entered data is preserved where possible.
- Finalized fulfillment is immutable; corrections use the approved linked inventory correction/return workflow.

## 5. Partial fulfillment and order lifecycle

- Multiple fulfillment documents may reference one sales order.
- Each fulfillment records actual quantities handed over in that event.
- Partial fulfillment leaves the remaining quantity open.
- The order becomes fulfilled only when all non-cancelled quantities have been fulfilled.
- Outstanding quantities may be cancelled through the approved order cancellation flow; completed fulfillment remains immutable.
- A customer return after handover uses the approved sales return workflow, not a negative fulfillment or order edit.
- If a sales order has no invoice yet, fulfillment may still be recorded if the approved invoice policy permits it; financial status remains distinct.

## 6. Direct POS sale boundary

The direct POS checkout path needs an explicit product-level rule:
- If goods are handed to the customer immediately at checkout, invoice finalization and stock issue may be one coordinated atomic business action while retaining distinct invoice and inventory movement records.
- If goods are not handed over immediately (e.g. delivery later), checkout must not imply fulfillment; create a pending fulfillment linked to the sale/order.
- A sale cannot decrease stock twice through both checkout and a later fulfillment.
- The UI must communicate whether the customer is taking goods now or receiving them later.

## 7. States and exceptional cases

- **Draft:** editable; no stock effect.
- **Finalized / handed over:** stock decrease posted; immutable.
- **Partially fulfilled order:** remaining quantity remains open.
- **Insufficient stock:** block affected quantity; offer partial quantity only, never negative stock.
- **Source order cancelled/closed:** no new fulfillment against cancelled quantity.
- **Archived product:** existing confirmed order lines remain fulfillable if valid; cannot add new archived products.
- **Inactive source location:** unavailable for new fulfillment; require valid active source or approved correction path.
- **Offline/stale data:** drafts may be retained locally; finalization requires authoritative local validation.
- **Duplicate submission:** idempotent; no duplicate stock issue.
- **Failure:** no partial posting; preserve entered data.
- **Correction:** finalized document remains visible and linked to its correction/return.

## 8. Acceptance criteria

- Fulfillment is distinct from order, invoice, and payment.
- Only stock-managed product/variant lines create stock movements.
- Fulfillment is linked to its source order and/or sale.
- Partial fulfillment is supported with cumulative quantity controls.
- Availability is revalidated at finalization and negative stock is impossible.
- Drafts do not affect stock.
- Finalization is atomic and retry-safe.
- Finalized fulfillment is immutable and corrected through linked workflows.
- Direct POS checkout cannot double-decrease stock.
- Order, invoice, fulfillment, and payment statuses are shown separately.
- Simple «موجودی فروشگاه» mode works without warehouse configuration.

## 9. Approved product decisions

D-167 confirms the physical-stock boundary below; invoice financial finalization remains separate from fulfillment except the coordinated POS immediate-handover path.

1. **Source document:** Order-based fulfillment must reference a confirmed sales order. Direct POS handover may reference the finalized sale/invoice. Standalone fulfillment without a source sale/order is not allowed.
2. **Partial fulfillment:** Multiple partial fulfillment documents are allowed per order/sale. Cumulative fulfilled quantities cannot exceed the eligible outstanding quantities.
3. **Stock source:** Each Stage 1 fulfillment document uses one stock source. If goods are drawn from multiple warehouses/locations, create separate fulfillment documents.
4. **POS immediate handover:** POS checkout must explicitly record whether goods are handed over immediately or delivered later. Immediate handover posts stock issue as part of the coordinated checkout; later delivery requires a separate fulfillment. The flow must prevent double stock deduction.
5. **Customer acknowledgment:** Stage 1 does not require customer signature, photo, or proof-of-delivery. Recipient name and note may be recorded optionally.
6. **Backdating:** Fulfillment timestamps are system-generated and cannot be backdated, consistent with other Stage 1 inventory documents.
7. **Corrections:** Finalized fulfillment documents are immutable. Mistakes are corrected only through linked return/correction workflows; the original document and stock movement are never edited or deleted.

## 10. Out of scope

- Carrier integrations, route optimization, GPS tracking, proof-of-delivery signatures/photos, and customer notifications.
- Multi-user picker/packer/driver roles and approval chains.
- Split shipment optimization and automatic warehouse allocation.
- Accounting journal, tax invoice policy, and payment collection integrations.
- Visual styling, implementation, and database schema.
