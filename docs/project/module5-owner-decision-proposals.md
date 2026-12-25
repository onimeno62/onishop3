# Module 5 — Owner Decision Package (Proposed)

**Status:** Proposed for owner review — nothing in this document is Approved.  
**Date:** 2026-12-25  
**Baseline:** `main` at `a438b6a049bb89a29c760a6d8c1b2e5e76b4dab2`; Module 5 execution handoff: PR #36.  
**Purpose:** Consolidate the remaining owner decisions that block Module 5, with a recommended default where the existing approved rules support a safe, bounded proposal.

> This document is a decision aid, not a decision record. Do not implement these proposals, change the Screen Inventory, or edit the canonical decision log until the owner explicitly approves the relevant items. No decision IDs are assigned here.

## 1. Current gate position

Module 5 remains **Blocked / Prepared**. The following prerequisites remain independent:

1. Module 4 integration: PR #28 (D-165 record) must precede PR #29; both remain Draft/open and unmerged.
2. C-5 §7-4: exact-variant selection and barcode-scan UX for sales invoices.
3. C-12: invoice policy batch below.
4. Source reconciliation: sales invoice vs fulfillment; purchase invoice vs receipt; purchase cost/WAC recognition.
5. Post-integration verification of D-114/D-123 mappings and D-115 period controls.

This package addresses items 2–4 as proposals only. It does not authorize implementation.

## 2. C-5 §7-4 — variant selection and barcode scan

### Proposed behavior

**A. Product without variants**
- Selecting or scanning its unique product barcode adds the product as a normal invoice line.
- No variant picker is shown.
- The line retains the product identity, selected unit, quantity precision and price resolution supplied by Module 3.

**B. Product with variants**
- The invoice line must resolve to one exact active sellable variant before quantity, price, stock availability or finalization is evaluated.
- If exactly one active sellable variant exists, it may be preselected, but the resolved variant identity must remain visible and reviewable.
- If more than one active variant exists, open a variant picker; never infer a variant from the parent product.
- If no active sellable variant exists, block adding a new line and explain that no active variant is available.
- Variant-specific price and barcode take precedence only through Module 3's canonical resolver; Module 5 must not duplicate pricing or variant logic.

**C. Barcode resolution**
1. A unique product-level barcode on a product without variants resolves to that product.
2. A unique variant barcode resolves directly to that exact variant.
3. A product-level barcode on a multi-variant product opens the variant picker; it does not select an arbitrary variant.
4. Unknown barcode: keep the current invoice draft intact and offer ordinary product search/manual selection. Do not auto-create a product or variant.
5. Duplicate or ambiguous barcode matches: do not auto-add. Show the candidate identities and require explicit selection; if the candidates cannot be distinguished safely, block and require master-data correction.
6. A barcode mapped only to an archived/inactive variant must not add that variant to a new invoice. Historical documents continue to display their saved snapshots.
7. Scanning must target the current default draft as already specified by the approved document lifecycle. It must not create a second draft when a valid default draft exists.

**D. Failure and recovery**
- Preserve the draft, current cursor/context and already-entered lines for unknown, duplicate, archived or ambiguous scan outcomes.
- The user can cancel the picker without changing the invoice.
- No scan result bypasses product status, unit precision, price validity, negative-stock prohibition or finalization validation.
- No new gesture, row shortcut, barcode auto-generation, or stock-location selection is introduced by this UX.

### Acceptance checks
- Simple product; zero/one/multiple active variants; all variants archived.
- Product barcode vs variant barcode; unknown, duplicate and ambiguous barcode.
- Archived variant barcode and historical invoice snapshot.
- Repeated scans, scan into the default draft, picker cancel/retry, and preservation of draft state.
- RTL, LTR barcode isolation, 320/360/400dp and accessible 48dp picker actions.

**Coordinator recommendation:** approve this bounded behavior as the C-5 §7-4 default. It preserves exact variant identity and uses Module 3 as the single source of truth. This recommendation does not close C-5 §7-5 (location-based reporting/reservation scope), which remains outside Module 5 and Stage 1 unless separately approved.

## 3. C-12 — invoice policy batch

The proposals below are deliberately conservative. They avoid statutory claims and prevent Module 5 from duplicating Modules 7–9.

| Topic | Proposed Stage 1 disposition | Reason / boundary |
|---|---|---|
| Tax, VAT and statutory fields | No VAT rates, statutory identifiers, legal invoice fields, tax calculations or tax postings in Module 5 Stage 1. Do not expose a generic tax toggle unless the owner explicitly approves its exact behavior. | D-094 and the calculations reference defer detailed sales tax; C-12 states VAT/statutory fields are not approved. No legal compliance is inferred. |
| Finalized invoice correction | Finalized invoices remain immutable. For a full correction, use a linked, reasoned reversal/cancellation and a separately numbered replacement; never edit/delete the original. Partial physical returns use the linked Module 7 return flow. Do not create a partial credit/debit-note taxonomy in Stage 1 without a separate approved policy. | Preserves auditability, D-115 and the existing return boundary. Legal document naming/requirements remain unclaimed. |
| Document dates / backdating | Permit a document date within the currently open financial period, not later than the current business date. Block ordinary posting into a closed period. A correction for a closed-period document follows D-115 and is posted in the first open period by default, linked to the original. Keep document date separate from immutable system timestamps. | A bounded proposal based on D-106/D-115; owner must confirm the exact date window and any exception path. |
| Line and invoice discounts | Apply line discount to line gross first; subtotal is the sum after line discounts; apply invoice discount to that subtotal. A discount cannot exceed its applicable base or create a negative line/document total. Percentage input is bounded to 0–100%. Preserve D-004/D-017 allocation options and exact per-line allocation trace. | Matches the existing calculations order and approved discount allocation rules; no new discount-stacking policy is introduced. |
| Rounding | Keep integer Rial storage and exact arithmetic. Do not round individual lines or intermediate calculations. Apply the existing configured final-stage rounding only at the final recording boundary under D-014. Do not introduce a new tie-breaking mode or silently change the configured rounding unit. | D-014 is controlling. Any missing tie-breaking detail must be resolved in the owning calculation reference before implementation. |
| Payment and allocation | Invoice finalization records the invoice and its receivable/payable effect only. Actual receipts/payments and allocations remain Module 9 documents. Multiple payments per invoice and explicit allocation across invoices use the canonical payment service; preserve D-110 overpayment choices and D-126 allocation order. Never mutate cash, bank, cheque or person balances in invoice UI. | Keeps invoice and payment status separate and avoids duplicate payment logic. |
| Credit and installments | Credit requires a registered customer, due date and D-045 approval path when the configured credit limit is exceeded. Preserve D-107 exact installment allocation. Do not add financing markup, interest or a new installment pricing method in Stage 1 until its accounting/legal treatment is explicitly approved. | Preserves approved credit controls and prevents unapproved financing behavior. |
| Purchase extra costs | Preserve D-015/D-105: eligible costs may be linked to the supplier invoice, recorded as a separate linked expense, or recorded for costing only; allocation by line value (default), quantity or manual, with exact trace and no double count. | This is already approved; C-12 must not reopen it. |

### Specific questions requiring owner confirmation

1. Is Stage 1 tax entirely absent (recommended), including no generic tax toggle, or is a narrowly defined non-statutory generic tax capability explicitly required?
2. Is the proposed full reversal + replacement model acceptable for finalized invoice correction, with partial goods returns handled only by Module 7?
3. Is the proposed date window (current open period through current business date) acceptable, or should a different backdating window be allowed?
4. Are the proposed discount bounds (0–100%, never exceeding the applicable line/document base) acceptable?
5. Does the owner accept the D-014-only rounding boundary, with any unresolved tie rule documented before implementation?
6. Should all actual payment creation/allocation remain in Module 9, with Module 5 only invoking that canonical flow?
7. Should Stage 1 installment sales be limited to the approved zero-markup schedule unless a separate financing policy is approved?

## 4. Separate blocking conflict — physical stock and WAC

This is not safe to close by a UX-only decision. The approved sources currently disagree:

- Product design §§9/17 describe sales invoice finalization decreasing stock and purchase finalization increasing stock.
- The specialist invoice UX separates invoices from physical fulfillment/receipt.
- The fulfillment UX assigns physical sales stock issue to fulfillment (except the explicitly coordinated POS immediate-handover flow).
- The receipt UX assigns physical purchase quantity posting to purchase receipt.
- The calculations reference describes WAC using incoming quantity on purchase finalization.

### Required owner accounting disposition

The owner must explicitly select and document:
1. The sole event that issues sales stock (recommended source boundary: Module 7 fulfillment, with only the approved Module 6 POS immediate-handover exception).
2. The sole event that adds physical purchase quantity (recommended source boundary: Module 8 purchase receipt).
3. The WAC cost-recognition event and provisional-cost treatment for:
   - receipt before invoice;
   - invoice before receipt;
   - multiple partial receipts against one invoice;
   - multiple invoices against one receipt/order;
   - later freight/landed-cost adjustment;
   - purchase return after some received quantity has been sold.

**Coordinator position:** preserve the invoice/fulfillment/receipt separation for physical quantities. Do not choose a WAC algorithm until the owner approves the source of provisional cost, matching/allocation rules and adjustment behavior. The final choice must be reconciled in product design, invoice UX, receipt UX and calculations before code begins.

## 5. Explicitly unchanged

- D-003, D-004, D-014, D-015, D-017, D-045, D-067, D-094, D-103, D-105, D-106, D-107, D-110, D-114, D-115, D-116, D-126, D-150, D-156…D-164 remain unchanged.
- D-165 is present on the separate Module 4 decision PR #28 and is not copied into or treated as integrated on current main.
- C-5 §7-5 remains outside this proposal.
- No migration, dependency, code, UI, tax rule, accounting mapping, or product scope is authorized.
- The Screen Inventory remains unchanged.
- The canonical decision log remains unchanged. If the owner approves any item, reconcile the D-165 integration order and then assign the next available decision ID in the canonical log; update the owning references and indexes in the same approved change set.

## 6. Review and implementation gates

After owner disposition:
1. Record each approved/rejected/modified item in the canonical decision log with explicit scope and status.
2. Update only the owning specialist references and indexes; preserve historical wording and supersession links.
3. Reconcile the stock/WAC conflict across all four authoritative references.
4. Refresh the Module 5 handoff gates and acceptance criteria.
5. Only after PR #28 → PR #29 integration, current-main revalidation and closure of every Module 5 gate may a coding-agent implementation task be issued.

Until then, Module 5 remains **Blocked / Prepared**.
