# UX specification: purchase returns and customer sales returns

**Status:** Approved UX for Stage 1. The six product decisions in Section 8 are approved.  
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.  
**Scope:** Physical goods return workflows linked to original purchase/sales documents, stock disposition, and financial-document boundaries. Visual styling, accounting journal implementation, and database schema are out of scope.

## 1. Purpose and boundaries

Purchase returns and customer sales returns are distinct business workflows. Both must preserve the original finalized document and create a linked return document.

- **Purchase return:** goods leave the store and are returned to the supplier.
- **Customer sales return:** goods physically come back from a customer and are inspected before any quantity is returned to saleable stock.
- A return document records physical goods and their disposition. Supplier credit, customer refund, account credit, and payment settlement belong to the financial workflow and must be linked without being duplicated by stock posting.
- Services and non-stock items do not create inventory movements. Their financial correction, if supported, belongs to the sales/purchase correction workflow.

## 2. Shared principles

1. A return must reference its original finalized purchase or sales document. Stage 1 does not provide an unrestricted standalone return.
2. The original document remains immutable. Return is a new linked document.
3. Only quantities originally recorded on eligible lines may be returned; cumulative returns cannot exceed the remaining returnable quantity.
4. Exact product, variant, unit, and original line identity are preserved.
5. Return quantity must be positive and respect configured unit precision.
6. Draft return does not change stock, customer/supplier balances, or payments.
7. Physical stock movement and financial settlement are separate, linked operations.
8. Finalization revalidates returnable quantity, original document state, current stock where relevant, and destination/source eligibility.
9. All lines in one return finalize atomically; failure posts none.
10. Finalized return documents are immutable. Corrections use the approved linked-correction model.
11. Return dates/timestamps are system-generated in Stage 1; no backdating.
12. Every return has a reason and optional note; audit context is retained.

## 3. Purchase return — supplier return

### 3.1 Entry points

- From finalized purchase details: **Return goods to supplier**.
- From eligible purchase line history, opening the source purchase first.

The source purchase must identify supplier, reference, original lines, quantities received, and quantities already returned. Do not allow return against quantities that were invoiced but never physically received.

### 3.2 Create purchase return

**Header**
- Original purchase reference and supplier (read-only).
- Return date/time (system-generated).
- Return reason (required) and optional note.
- Return destination/source stock context (the stock-holding context from which goods are leaving).

**Lines**
- Select only eligible received purchase lines.
- Show original received quantity, previously returned quantity, remaining returnable quantity, and this-return quantity.
- Require exact variant where applicable.
- If detailed locations are enabled, identify the actual source location for each line; do not silently withdraw from arbitrary locations.
- If no detailed locations are enabled, use the store/warehouse stock context.

### 3.3 Stock validation and finalization

- Return quantity cannot exceed remaining returnable quantity.
- Validate that the selected quantity is currently available at the selected stock context/location.
- If the goods have been sold, transferred, reserved, or otherwise are no longer available at that location, block the affected quantity until it is recovered or moved through a valid workflow. Do not create negative stock or rewrite downstream documents.
- Review supplier, original purchase, lines, quantities, stock source, and expected stock decrease.
- On finalization, atomically decrease stock and update the purchase's derived returned/remaining quantities.
- Do not automatically create a supplier payment or assume cash refund. Financial credit/settlement is a separate linked action.

## 4. Customer sales return

### 4.1 Entry points

- From finalized sales invoice/details: **Register customer return**.
- From customer account transaction history, opening the original sale first.

The source sale identifies customer (if any), invoice, sold lines, quantities, units, variants, and quantities already returned. Stage 1 should support a walk-in/anonymous customer sale only if the original invoice is available and can be referenced.

### 4.2 Create customer return

**Header**
- Original sales invoice and customer (read-only; anonymous if original sale was anonymous).
- Return date/time (system-generated).
- Return reason (required) and optional note.
- Receiving stock context and optional inspection location.

**Lines**
- Select only eligible sold stock-managed lines.
- Show sold quantity, previously returned quantity, remaining returnable quantity, and this-return quantity.
- Require exact variant and unit.
- Record received physical quantity separately from disposition quantities.

**Proposed disposition per line**
- **Saleable:** inspected and approved for sale; enters available stock.
- **Damaged / non-saleable:** physically received but excluded from saleable stock; held in a distinct pending-disposition state/location where supported.
- **Pending inspection:** received but not yet approved as saleable; not available for sale or reservation.

Do not silently classify all returned goods as saleable. If Stage 1 cannot support a distinct pending/damaged balance, block finalization for those dispositions rather than adding them to available stock.

### 4.3 Stock validation and finalization

- Total returned quantity cannot exceed remaining returnable quantity.
- For each line, saleable + damaged + pending-inspection quantities must equal the physical quantity received.
- Review original invoice, customer, quantities, disposition, stock destination, and expected saleable/non-saleable stock effects.
- On finalization, atomically record physical receipt and each disposition.
- Only saleable quantity increases available stock.
- Damaged and pending-inspection quantities remain unavailable for sale until a separate authorized disposition/reclassification workflow is completed.
- Do not automatically refund money, reverse a payment, or alter customer account balance. Create/offer a linked financial settlement action only after the return is finalized and financial rules are defined.

## 5. Financial boundary

The return document is not itself a cash movement.

- Purchase return may create a supplier credit/claim reference, but supplier balance changes only through the financial document/action defined by accounting rules.
- Customer sales return may create a customer credit/refund eligibility reference, but no cash refund or payment reversal occurs automatically.
- If a partial return is financially settled in multiple installments, the financial workflow tracks its own settled and outstanding amount.
- Inventory return quantity and financial credit/refund amount must not be assumed identical where price, discount, tax, or fees differ. The domain layer supplies the financial amount.

## 6. States and exceptional cases

- **No eligible original document:** explain that return requires a finalized source purchase/sale.
- **Fully returned:** show prior linked returns and disable further quantity entry.
- **Partially returned:** show original, already returned, and remaining quantities.
- **Original line not physically received (purchase):** not returnable.
- **Insufficient available stock (purchase return):** block; identify current location and available quantity.
- **Goods already moved or consumed:** require recovery through a valid workflow; do not force negative stock.
- **Variant/unit mismatch:** block and preserve original line identity.
- **Invalid disposition (sales return):** block finalization; no silent saleable default.
- **Inactive location:** retain historical visibility; require an eligible active destination/source or approved exception.
- **Offline/stale data:** draft may be retained locally where supported; finalization requires authoritative local validation.
- **Repeated submission:** idempotent finalization; no duplicate return.
- **Failure:** no partial stock posting; preserve entered data.
- **Correction of finalized return:** use linked correction document; original return remains immutable.

## 7. Acceptance criteria

- Purchase and sales returns are separate document types and workflows.
- Each return links to a finalized source document and exact original lines.
- Cumulative return quantity never exceeds eligible original quantity.
- Purchase returns cannot exceed physically received and currently available stock.
- Customer returns distinguish physical receipt from saleable/damaged/pending disposition.
- Only approved saleable quantity enters available stock.
- Drafts have no stock or financial effect.
- Stock finalization is atomic, retry-safe, and validated against authoritative inventory data.
- No automatic payment/refund/financial settlement is inferred from stock return.
- Finalized return documents are immutable and corrections are linked.
- Original and return documents link to each other from document and product movement history.
- Offline, stale, validation, loading, and failure states are distinguishable.

## 8. Approved product decisions

1. **Approved — Source requirement:** Stage 1 returns always require Stage 1 returns always require a reference to the original finalized purchase/sales document; no standalone return.
2. **Approved — Purchase return stock rule:** only only physically received and currently available quantities may be returned; quantities already consumed/moved must first be recovered through a valid workflow.
3. **Approved — Customer return inspection:** use three dispositions—saleable, damaged/non-saleable, and pending inspection—with only saleable quantity entering available stock.
4. **Approved — Financial separation:** stock return finalization does not automatically issue supplier payment, customer refund, payment reversal, or account settlement; those remain linked financial actions.
5. **Approved — Partial returns:** multiple partial returns against one source document, with cumulative quantity capped at the remaining returnable quantity.
6. **Approved — Stage 1 date and audit:** use system-generated non-backdatable return timestamps, required reason, optional note, and immutable finalized returns corrected only through linked correction documents.

## 9. Out of scope

- Sales/purchase invoice editing, credit-note tax rules, tax reporting, and general-ledger postings.
- Automatic refund/payment execution and supplier/customer settlement.
- Warranty, repair, exchange, replacement sale, and consignment return workflows.
- Multi-user inspection approvals and advanced quality-control processes.
- Visual styling and implementation/database schema.
