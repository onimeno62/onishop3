# UX proposal: purchase and sales orders

**Status:** UX proposal — Stage 1 product decisions pending approval.  
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.  
**Scope:** Order intake, fulfillment lifecycle, conversion to operational documents, and boundaries between orders, invoices, stock receipts, delivery, and payment. Visual styling, accounting implementation, and database schema are out of scope.

## 1. Purpose and document boundaries

An order records an agreement or request; it is not itself proof that goods were received, sold, or paid for.

- **Purchase order:** request/commitment sent to a supplier. It does not increase stock or create a supplier payment by itself.
- **Sales order:** customer request/commitment to supply goods. It does not itself reduce stock or create a payment.
- **Purchase receipt:** records goods physically received against a purchase order and/or eligible purchase document, using the approved inventory receipt workflow.
- **Sales fulfillment/delivery:** records goods physically handed over or dispatched to a customer. It must use an auditable stock-out workflow; an order alone must not reduce stock.
- **Purchase/sales invoice:** financial/commercial document with its own lifecycle. Creating or finalizing an order must not silently create or finalize an invoice.
- **Payment:** separate receipt/payment workflow linked to the relevant financial document or customer/supplier account.

The order workflow must reuse the approved inventory and correction rules. It must not introduce direct stock mutation.

## 2. Shared order principles

1. Orders have unique references, creation timestamps, editable drafts, and explicit statuses.
2. Draft orders have no stock or financial effect.
3. Finalized/confirmed orders preserve an audit trail; changes after confirmation are recorded as revisions or controlled amendments, not silent history rewriting.
4. Product/variant identity, unit, agreed quantity, and price snapshot are preserved on each line.
5. Product catalogue changes must not silently rewrite an existing order's agreed line description or price.
6. Quantities and amounts use configured precision and Rial-based storage; display follows store currency settings.
7. Orders may contain multiple lines; each line has its own ordered, fulfilled/received, cancelled, and outstanding quantities.
8. Partial fulfillment/receipt must be traceable and cumulative quantities cannot exceed the order's remaining quantity.
9. Order cancellation must not erase already fulfilled/received quantities or their source documents.
10. Offline operation must clearly distinguish locally saved drafts from confirmed state; finalization must validate against authoritative local data.
11. Financial settlement is separate; deposits/advances, if supported, are recorded through payment documents and linked to the order.
12. Order workflows must remain usable in the simple «موجودی فروشگاه» mode without requiring warehouse/location complexity.

## 3. Purchase order workflow

### 3.1 Entry points

- Purchase module: create purchase order.
- Supplier details: create order with supplier preselected.
- Reorder/low-stock suggestion: create a draft order with suggested lines, never auto-submit it.

### 3.2 Purchase order form

**Header**
- Supplier (required before confirmation).
- Order reference and creation timestamp.
- Expected delivery date (optional estimate, not a receipt date).
- Supplier reference (optional).
- Notes and internal memo.
- Status and outstanding amount/quantity summaries where applicable.

**Lines**
- Search stock-managed products by name, internal code, or barcode.
- Select exact sellable variant where applicable.
- Ordered quantity, unit, agreed purchase price, discount/tax fields only where supported by product financial rules.
- Optional expected delivery date per line only if needed; avoid unnecessary complexity in Stage 1.
- Show previously received, cancelled, and outstanding quantity.
- Preserve line-level price snapshot.

### 3.3 Lifecycle and receiving

Proposed statuses:
- **Draft:** editable; no stock/financial effect.
- **Confirmed / sent:** supplier order has been committed; editable only through a controlled amendment.
- **Partially received:** one or more receipt documents posted, with outstanding quantities remaining.
- **Fully received:** all non-cancelled ordered quantities received.
- **Partially cancelled / closed:** remaining quantity explicitly cancelled after any receipts.
- **Cancelled:** allowed only before any receipt; otherwise close/cancel only the outstanding balance.

Physical receipt is a separate linked inventory receipt document. One purchase order can have multiple receipts. The approved receipt workflow governs actual quantities, over-receipt prevention, warehouse/location assignment, atomic posting, and stock movements.

A supplier invoice may be linked independently. The UX must show ordered, received, invoiced (if tracked), and outstanding quantities as distinct measures; never assume these are equal.

## 4. Sales order workflow

### 4.1 Entry points

- Sales module: create sales order.
- Customer details: create with customer preselected.
- Product details/list: add selected product/variant to a draft order.
- POS checkout may remain a direct sale path; do not force every walk-in sale through an order.

### 4.2 Sales order form

**Header**
- Customer (optional only where anonymous orders are explicitly supported).
- Order reference and creation timestamp.
- Requested fulfillment/delivery date (optional).
- Delivery method/address/contact where applicable and supported.
- Notes and internal memo.
- Status, fulfillment progress, and outstanding quantity.

**Lines**
- Search product and select exact variant.
- Ordered quantity, unit, price selection/snapshot, and allowed discount.
- Display current available quantity as an informational, time-sensitive value.
- Clearly distinguish ordered, reserved (only if reservation is approved), fulfilled, cancelled, and outstanding quantities.
- Do not promise stock availability based solely on a stale screen value.

### 4.3 Lifecycle and fulfillment

Proposed statuses:
- **Draft:** editable; no stock/financial effect.
- **Confirmed:** customer order accepted.
- **Partially fulfilled:** one or more linked fulfillment/delivery documents completed.
- **Fulfilled:** all non-cancelled quantities handed over.
- **Partially cancelled / closed:** remaining quantity explicitly cancelled.
- **Cancelled:** only when no quantity has been fulfilled; otherwise only outstanding quantity can be cancelled.

Each physical handover/dispatch is recorded through a linked sales fulfillment document that posts the applicable stock decrease atomically. Multiple partial fulfillments are supported. Finalizing a sales invoice alone must not be treated as proof of physical delivery unless the product's explicitly approved direct-sale flow defines both together.

A sales invoice may be created from the order before, during, or after fulfillment only according to the approved invoicing policy. The order must show invoice links and quantities without duplicating stock movements.

## 5. Amendments, cancellation, and exceptions

- Before confirmation, draft lines and header fields are editable.
- After confirmation, amendments must preserve prior values and identify changed quantities/prices and reason.
- An amendment cannot reduce ordered quantity below quantities already received/fulfilled.
- Cancellation before any receipt/fulfillment may cancel the order.
- After partial receipt/fulfillment, only the outstanding balance may be cancelled; completed movements remain intact.
- If supplier/customer changes after confirmation, use a controlled amendment and preserve the original party in history; if legally/commercially invalid, cancel outstanding quantity and create a new order.
- Product archived after order confirmation remains visible on the order; it cannot be newly added to a new order.
- Insufficient stock at fulfillment must block or require an explicit partial fulfillment; never create negative stock.
- Over-receipt/over-fulfillment is blocked unless a separately approved exception policy exists.
- Repeated submit/finalize actions must be idempotent.
- Failure must not partially post stock or lose entered draft data.

## 6. Order and financial boundaries

- Order confirmation does not automatically create a payable/receivable balance unless a separately approved financial document is created.
- Deposits, advances, and partial payments are recorded by existing payment workflows and linked to the order/customer/supplier; they do not change stock.
- Invoice totals, taxes, discounts, and credit rules are determined by the financial document, not recalculated ad hoc in the order list.
- A purchase order can have multiple receipts and potentially multiple supplier invoices; the UX must not assume one-to-one mapping.
- A sales order can have multiple fulfillment documents and potentially multiple invoices; the UX must not assume one-to-one mapping.
- Return workflows remain separate and use the approved purchase/sales return rules.

## 7. Acceptance criteria

- Purchase and sales orders are separate from invoices, payments, receipts, and fulfillment documents.
- Draft orders do not change stock or account balances.
- Confirmed orders retain line-level product/variant, unit, quantity, and price snapshots.
- Partial receipts and fulfillments are supported and cumulatively constrained.
- Purchase receipt uses the approved linked receipt workflow; sales fulfillment uses a traceable stock-out workflow.
- Ordered, received/fulfilled, invoiced, paid, cancelled, and outstanding quantities/amounts are not conflated.
- Cancellation never erases completed movements.
- Amendments after confirmation preserve an audit trail.
- Archived products remain visible on historical orders but cannot be newly selected.
- Stock validation, offline state, failure handling, and idempotent finalization are explicit.
- The simple store stock context works without requiring warehouse setup.

## 8. Product decisions required

1. **Sales stock reservation:** should confirming a sales order reserve available stock (making it unavailable to other orders/sales), or should it only show a live availability warning and allocate stock at fulfillment? Proposed simpler Stage 1 default: no reservation.
2. **Partial fulfillment:** approve multiple partial deliveries/fulfillments against one sales order, with cumulative quantity capped at outstanding quantity.
3. **Purchase receiving:** approve multiple partial receipts against one purchase order, governed by the already-approved purchase receipt workflow; over-receipt remains blocked.
4. **Post-confirmation edits:** approve controlled amendments with a reason and history snapshot; never silently rewrite confirmed order lines.
5. **Cancellation:** approve cancellation of the whole order only before any physical receipt/fulfillment; after that, only the outstanding balance can be cancelled.
6. **Invoice timing:** should Stage 1 allow invoices independently before/during/after fulfillment (linked to order), or require invoice creation at fulfillment/checkout? Proposed default: allow linked invoice creation independently, while keeping invoice and physical fulfillment statuses separate.
7. **Advances/deposits:** approve recording partial advance payments through the existing payment workflow linked to the order, without treating the order itself as a financial document.

## 9. Out of scope

- Supplier/customer portals, online ordering, multi-user approval chains, and automatic supplier transmission.
- Automatic stock reservation expiry, allocation optimization, and backorder automation.
- Complex shipment carriers, route planning, proof-of-delivery integrations, and returns/exchanges.
- Tax/legal invoice policy beyond the existing financial-document requirements.
- Visual styling, implementation, database schema, and accounting journal design.
