# Module 5 — Sales and Purchase Invoices: Execution Handoff

**Prepared:** 2026-12-25  
**Status:** Prepared, but **implementation blocked**. This document is a gated delegation package, not authorization to begin coding, merge, or release.  
**Repository baseline checked:** `main` at `a438b6a049bb89a29c760a6d8c1b2e5e76b4dab2`.  
**Related implementation baseline:** Module 4 PR #29 head `5f4c7627b140c8021bd51ccea6f7d1ef8bcc171d` (4/4 CI jobs green, still Draft/open); its prerequisite D-165 is in PR #28 (Draft/open), not in `main`.

---

## 1. Objective

Deliver the Stage 1 sales- and purchase-invoice domain and its approved Android-first, Persian RTL, offline-first user flows. Invoices must remain distinct from orders, physical fulfillment/receipt, and payment documents. Every final financial event must use the authoritative accounting/posting path; no UI calculation or local balance shortcut may become authoritative.

The module is **not startable** until all gates in §4 are evidenced as closed. A coding agent may use this document for planning only before then.

## 2. Live baseline and dependency facts

Verified against GitHub on 2026-12-25:

- `main` = `a438b6a049bb89a29c760a6d8c1b2e5e76b4dab2`; migrations on main currently end at `0021_module3_catalog_pricing.sql`.
- Module 1–3 code is on main. Module 4 is not integrated into main.
- PR #28 (`docs/module4-people-accounts-handoff`) is Draft/open and contains approved D-165. It is the prerequisite to PR #29.
- PR #29 (`feat/stage1-module4-people-accounts`) is Draft/open at `5f4c7627b140c8021bd51ccea6f7d1ef8bcc171d`; the four required CI jobs are green on that head. Its code and D-165 are not yet part of main.
- PR #32 release-signing, PR #33/#34 device/accessibility preparation, and documentation PRs are separate workstreams. They do not authorize or replace Module 5's gates. D-7 device/TalkBack QA remains a cross-cutting completion gate for approved UI surfaces.
- Current UX-06 register still marks Module 5 Blocked by C-12 and C-5 §7-4.

Do not use the historical main SHA or CI claims embedded in older handoff snapshots as current evidence. Re-check the exact live main head and its four required CI jobs immediately before any implementation start.

## 3. Scope and module boundaries

### 3.1 In scope after all gates close

1. Sales invoice list, draft creation/editing, details, and finalization.
2. Sales proforma creation and explicit conversion to a final invoice; proforma has no stock or account effect.
3. Purchase invoice list, draft creation/editing, details, and finalization.
4. Direct invoices and invoices created from a confirmed order:
   - multiple invoices may reference one order;
   - each order-linked invoice references exactly one source order;
   - one invoice combining multiple orders is out of Stage 1.
5. Product/variant, unit, quantity, selected price, discount, and line snapshot integration with Module 3. Manual price override follows D-160: permitted actor, explicit confirmation, mandatory reason, and audit history.
6. Customer/supplier identity and role-specific account context through the integrated Module 4 domain. Never net customer and supplier balances.
7. Sales and purchase totals through the pure-Dart financial calculation layer, using only the approved calculation order and owner-resolved C-12 outcomes.
8. Purchase invoice line discounts, invoice discount allocation, eligible additional costs, and the D-015/D-105 allocation choices (line value default, quantity, or manual) without double-counting costs.
9. Immutable finalized invoice snapshots and document numbering under D-029/D-125.
10. Financial finalization through a balanced, versioned account mapping and atomic posting path. Invoice payment status remains separate from document status.
11. Approved invoice list row behavior: preserve the existing trailing overflow menu and exactly the three existing actions «دریافت»، «مرجوعی»، «اصلاح»; do not add gestures or actions.
12. Error, stale-data, offline, empty, loading, validation, duplicate-submit, failed-save, and finalized read-only states from the owning UX specifications.

### 3.2 Explicitly outside Module 5

- POS quick-sale and immediate-handover orchestration (Module 6). Module 5 may expose a stable invoice-finalization contract, but must not duplicate POS or stock-issue logic.
- Physical sales fulfillment/delivery, purchase receipt, supplier/customer physical returns, stock transfers, stocktake, or direct stock balance writes (Modules 7–8).
- General customer receipts, supplier payments, cheque lifecycle, bank/cashbox operations, payment allocation UI, and refunds (Module 9). Do not build a parallel payment workflow inside invoice code.
- Statutory e-invoicing integration, tax authority submission, or claims of legal compliance.
- VAT rates, legal tax fields, statutory numbering/identifiers, or tax behavior not explicitly approved by the owner and applicable jurisdictional evidence.
- Multi-currency, advanced financing/interest methods, recurring invoices, cloud sync, and all Stage 2/3 features.
- C-5 §7-5 location-based stock reporting; it remains outside approved Stage 1 scope.

### 3.3 Cross-module contracts

- Module 3 supplies product, exact sellable-variant identity, units/precision, price selection, customer-group resolution, and approved price-override behavior. Module 5 must not reimplement or fork the pricing engine.
- Module 4 supplies person identity and separate customer/supplier account contexts. Do not copy its account-balance logic into invoice code.
- Module 7 owns fulfillment and physical returns; Module 8 owns purchase receipt and stock movements. Invoice records link to those documents without creating duplicate physical movements.
- Module 9 owns receipts/payments, allocation events, cheque records, and settlement. Invoice finalization must not fabricate a payment document or mutate a payment balance directly.
- Module 10 consumes finalized invoices and authoritative ledgers only; reports must not be implemented as invoice-side summary counters.

## 4. Mandatory start gates — all must be closed before coding

| Gate | Required evidence | Current status |
|---|---|---|
| G-1 — Module 4 integration | Owner-authorized merge of PR #28 first, then PR #29; verify both are integrated in main and re-run/check all required CI on the resulting main head. | **Open** — both PRs are Draft/open and unmerged. |
| G-2 — Current global baseline | Clean fresh topic branch from the updated main; four required CI jobs green on that exact main SHA; read all current governing docs and inspect current architecture/migrations. | **Must re-verify after G-1**. |
| G-3 — C-12 invoice policy batch | Owner-approved answers for all invoice §9 domain clarifications, recorded in the next available decision IDs and synced to the owning invoice/calculation references. | **Open**. |
| G-4 — C-5 §7-4 variant selection/scanning | Owner-approved sales-invoice variant-selection and barcode-scan wireframe + behavior + states; update owning UX artifact and Screen Inventory from evidence. | **Open**. |
| G-5 — Source conflict reconciliation | Resolve the explicit conflicts listed in §5. No implementation may choose one source silently. | **Open**. |
| G-6 — Module-level UX/implementation readiness | Reconcile every Module 5 screen against its owning artifact; only implement approved wireframe/behavior/visual scope. Record owner module approval and exact acceptance criteria. | **Not yet satisfied**. |
| G-7 — Financial posting readiness | Verify D-114/D-123 mappings for every sales/purchase event in the actual integrated chart version; no event finalizes without a valid balanced mapping. Verify D-115 period guard and transaction/idempotency patterns. | **Requires technical evidence on the post-M4 main**. |

**No coding, schema/migration changes, or implementation PR is authorized while any mandatory gate is open.** Preparation and documentation alignment are permitted; they must not be presented as implementation progress.

## 5. Conflicts and policy clarifications that must not be guessed

### 5.1 Sales invoice versus stock issue

- Product design §9 says a finalized sales invoice decreases stock.
- The approved specialist invoice UX `sales-and-purchase-invoices.md` §§1 and 5 distinguishes the invoice from physical fulfillment and says invoice finalization does not issue stock except the explicitly coordinated POS immediate-handover flow.
- `sales-fulfillment-and-delivery.md` also treats fulfillment as a separate physical event.

**Required disposition:** owner/decision-log reconciliation of the older product-design wording with the approved specialist workflow. Until then, Module 5 must not write stock movements or silently select either interpretation. POS immediate handover remains Module 6.

### 5.2 Purchase invoice versus physical receipt and weighted-average cost

- Product design §17 says purchase finalization increases stock.
- The approved invoice UX says purchase invoice finalization does not increase stock; purchase receipt is separate.
- `inventory-receipt-and-warehouse-transfer.md` assigns physical quantity posting to receipt and says purchase accounting/cost allocation must not be duplicated by receipt.
- `calculations.md` describes weighted-average cost using incoming quantity on purchase finalization.

**Required disposition:** specify the authoritative cost-recognition event and linkage for invoice-before-receipt, receipt-before-invoice, multiple partial receipts, multiple invoices, and supplier returns. No WAC update may be attached to a guessed quantity/event, and no receipt/invoice may double-count cost or stock.

### 5.3 Tax scope and generic tax setting

- Product design §§9, 17 and 20 describe an optional configurable tax setting.
- D-094 and `calculations.md` state that detailed sales tax is a later-stage capability and not a Stage 1 requirement.
- C-12 explicitly says VAT/statutory fields are not approved; the execution package refers to the optional generic tax setting only.

**Required disposition:** owner must state exactly whether any generic non-statutory tax calculation is in Module 5 Stage 1, and its permitted scope. VAT, rates, exemptions, statutory fields, and legal compliance must not be inferred. If not explicitly approved, tax amount is absent/zero and no tax UI or posting is fabricated.

### 5.4 Finalized invoice correction taxonomy

C-12 leaves open whether full/partial corrections use cancellation/reversal, credit/debit notes, or another linked document model. Until decided:
- finalized invoices remain immutable;
- no physical deletion or direct mutation;
- no speculative correction document type, partial-correction amount behavior, or tax reversal behavior;
- the existing list action may remain a navigation entry only if its destination is not falsely represented as an implemented correction flow.

### 5.5 Dates, discount, rounding, credit, and payment edge cases

C-12 must settle invoice document-date/backdating bounds, discount limits and precedence/interaction, tax-base interaction, rounding edge cases, and invoice payment edge cases. Preserve already-approved D-014, D-045, D-103, D-107, D-110, D-115, D-125, and D-126; do not reinterpret or replace them. The exact consumed-credit calculation and approval path must follow D-045's owning design gate. Installment financing/markup must not be invented beyond an explicitly approved rule.

## 6. Approved rules to preserve (not reopened by this handoff)

- D-029 and D-125: separate document-type numbering; finalized numbers are immutable and never reused, including voided/failed-after-allocation numbers; annual Jalali scope and allocation are atomic.
- D-103/D-011/D-014: integer Rial storage, exact Rial/Toman conversion, Toman default display, and final-stage rounding only.
- D-045: credit-limit check and explicit authorized approval when the limit is exceeded; exact consumed-credit calculation remains subject to its owning design gate.
- D-107: installment remainder goes to the final installment; sum must equal the allocated amount exactly.
- D-110: customer overpayment choice is explicit at payment time; independent overpayment is not revenue.
- D-114/D-123: every finalized financial event needs balanced double-entry postings and valid versioned mappings; operational and ledger writes are atomic.
- D-115: closed-period ordinary posting/edit/cancel is blocked; correction is linked and posted in the first open period by default; reopening requires authorized manager, reason, and audit history.
- D-126: default allocation order is oldest due date, then obligation creation/registration order, then stable ID; manual allocation is explicit and bounded.
- D-015/D-105: landed-cost allocation supports line-value (default), quantity, or manual allocation; retain exact allocation trace and prevent double-counting.
- D-156…D-162: customer group and deterministic pricing rules; manual invoice price override follows D-160; warnings follow D-161; positive price and valid threshold rules follow D-162.
- D-163/D-164: category migration and attribute validation remain Module 3 rules; invoice integration consumes their validated product/variant data and does not duplicate their logic.
- C-3c/D-150: partial cheque collection is unavailable in Stage 1.

## 7. Execution sequence after gates close

### Phase 0 — Revalidation and test-first contract
1. Confirm G-1…G-7 with live repository evidence.
2. Inspect the integrated Module 4 account/person APIs, chart version, migration generator, financial posting service, idempotency service, transaction wrapper, and existing tests. Do not rely on old paths or branch-only code.
3. Map every invoice event to a balanced D-123 mapping before writing implementation.
4. Write pure-Dart tests for totals, discount allocation, date/period rules, quantity caps, and purchase cost allocation before implementing calculations.
5. Record a module-specific file/architecture plan in the agent's first report; do not prescribe guessed file paths.

### Phase 1 — Domain and persistence
1. Implement sales and purchase invoice aggregates with distinct types/roles and immutable finalized snapshots.
2. Implement draft autosave/recovery without stock, ledger, or payment effects.
3. Implement sales proforma as a no-effect document and safe one-action conversion only if the C-12 correction/tax/date rules do not conflict.
4. Implement order linkage (one source order per invoice), outstanding uninvoiced quantity caps, and source revalidation at finalization.
5. Implement annual Jalali document numbering with concurrency/idempotency protections and no number reuse.
6. Implement purchase cost/discount allocation only after §5.2's cost-recognition event is approved and mapped.

### Phase 2 — Financial finalization
1. Validate party/role, active product and exact variant, unit precision, quantity, price, discounts, totals, period status, source links, and authoritative mappings.
2. Post invoice, account effect, and balanced journal in one transaction; all-or-none and idempotent.
3. Keep payment/receipt documents separate. Use only a stable integration contract for Module 9; no duplicate payment implementation.
4. Preserve source document, actor, timestamps, reason, policy/version snapshots, and correction links required by the approved rules.
5. On failure, preserve draft/input where possible and leave no partial account/journal/stock/cost effects.

### Phase 3 — Android UI
1. Implement list/create/details/review/finalized states exactly from the owning UX artifact and approved D-146 system.
2. Implement price selection through Module 3's canonical resolver; include customer group, quantity tier, and permissioned D-160 override only after C-12/C-5 integration is approved.
3. Implement exact-variant selection/scanning only per the owner-approved C-5 §7-4 UX; ambiguous parent products must never be treated as an exact variant.
4. Keep invoice status and payment status separate. Keep order quantities, invoiced quantities, physical received/fulfilled quantities, and outstanding quantities separate.
5. Preserve approved row menu actions exactly; no extra gestures or shortcuts.

### Phase 4 — Integration and delivery
1. Integrate with Module 4 people/accounts, Module 3 products/pricing, Module 7 orders/returns, Module 8 receipts/stock, and Module 9 payment services only through canonical contracts.
2. Add Android database E2E and widget tests for all supported flows and failure states.
3. Update the Screen Inventory only where the actual owning artifact and evidence justify it; never promote UX/visual/implementation status based on code presence.
4. Keep the implementation PR Draft/open until independently reviewed; no merge/release without explicit owner authorization.

## 8. Mandatory test matrix

### Pure Dart / domain tests
- Sales line gross, amount/percent line discounts, subtotal, invoice-level discount, approved tax treatment, final rounding under D-014.
- Purchase line and invoice discounts; proportional-by-value, quantity-based, and manual allocation; exact conservation of totals and deterministic residual allocation.
- Price resolution across three price levels, customer group, quantity tier, and D-160 manual override authorization/reason/audit; no duplicate or ambiguous rule selection.
- Product/unit precision and exact variant identity; C-5-approved scan/barcode resolution including unknown, duplicate, and ambiguous barcode outcomes.
- Order-linked invoice quantity caps, multiple invoices per order, one source order per invoice, source amendment/cancellation revalidation.
- Credit-limit behavior under D-045; registered customer and due date when remainder is credit; D-107 installment exact-sum/remainder behavior if installment invoicing is approved in C-12.
- Jalali document-date handling, annual numbering, concurrency, failed allocation, voided number retention, and no reuse.
- Purchase landed cost and WAC timing for partial/multiple receipts only after §5.2 is resolved; no duplicate cost recognition.
- Snapshot immutability after product, price list, customer group, unit, category, or tax-setting changes.

### Database / transaction tests
- Draft and proforma create/edit/reopen do not post stock, account, payment, or journal effects.
- Finalization creates one invoice and one balanced journal/account effect atomically; duplicate submissions are idempotent.
- Injected failure at each write boundary rolls back every related row and posting.
- Missing/inactive/unmapped account or invalid mapping version fails closed before any partial posting.
- Closed-period finalization is blocked; approved linked correction behavior is tested only after C-12 defines it.
- Order invoice caps are race-safe and cannot be exceeded by concurrent finalizations.
- Finalized invoice and journal snapshots are immutable; no hard-delete path exists.
- Purchase invoice, partial receipt, multiple invoice/receipt linkage and WAC events reconcile without duplicate stock or cost.
- Foreign keys, schema integrity, migration bundle synchronization, SQLCipher compatibility and upgrade/bootstrap regression suites remain green.

### UI / Android integration tests
- List, draft, create, review, details, proforma, conversion, finalized read-only, empty/loading/error/offline/stale states.
- RTL and Jalali input/display, Persian/Arabic/Latin digit normalization, LTR invoice numbers/barcodes, configured currency display.
- 320/360/400dp layouts; no clipped amount/quantity/reference; ≥48dp targets; semantic status not color-only; TalkBack labels.
- Separate document/payment status and separate order/invoice/receipt/fulfillment/payment quantities and references.
- Row overflow menu contains exactly «دریافت»، «مرجوعی»، «اصلاح» and does not mutate/navigate on open/close.
- Contact/customer context, archived person/product, archived variant, module-off behavior, and preservation of draft input after recoverable failure.

### Required suite and CI
- Dart format, analyzer, full Dart tests.
- Python SQLite suite and migration/schema/integrity checks.
- SQLite + SQLCipher build/tests.
- Android compile and Android database E2E.
- CI must be green on the exact final PR head; record run IDs and job conclusions.
- Local tests not executed must be listed as not run with the actual environment reason.

## 9. Acceptance criteria

Module 5 may be reported **technically complete** only when all of the following are evidenced:

1. All gates G-1…G-7 are closed and recorded.
2. Sales and purchase invoice lifecycle matches the approved owning UX and the resolved domain decisions.
3. Drafts/proformas have no financial or stock effects; finalized invoices create only their approved financial effects.
4. Every final posting is balanced, versioned, atomic, idempotent, auditable, and period-safe.
5. No invoice or purchase receipt double-counts stock, payable, cost, payment, or journal effects.
6. Invoice line snapshots and final document numbers remain immutable.
7. All domain, database, integration, and UI tests above pass; no existing test is removed or weakened.
8. CI is green on the exact final head.
9. Independent review finds no unresolved blocker; PR remains unmerged until explicit owner permission.
10. Product acceptance, main integration, D-7 device/TalkBack QA, and release readiness are reported as separate statuses.

## 10. Stop conditions

Stop the affected implementation slice and report; do not improvise if:
- any C-12 or C-5 decision is still open or its recorded scope does not cover the case;
- the product-design/owning-UX stock-effect conflict or purchase WAC timing remains unresolved;
- tax, legal fields, invoice correction, backdating, discount, credit, or payment behavior is not explicitly covered;
- a valid balanced D-123 mapping is missing;
- a required Module 4/3/7/8/9 contract is unavailable or inconsistent;
- source quantities, cost basis, person role, product variant, financial period, or authoritative ledger data are incomplete/stale;
- a finalized document would need direct mutation/deletion or an unlinked correction;
- a new migration, dependency, permission, screen, gesture, or product rule is required but not authorized.

## 11. Owner decision package to close before implementation

Use the canonical open-item register and record the answers in `docs/decisions/decisions.md` with the next unused IDs. Do not copy proposed options into approved rules before the owner confirms them.

1. **C-12 invoice batch:** confirm statutory/tax fields and whether the generic tax toggle has any Stage 1 behavior; correction document taxonomy for full/partial corrections; allowed document-date/backdating bounds; discount limits/interaction and rounding edge cases; credit/installment/payment edge cases and their boundary with Module 9.
2. **C-5 §7-4:** approve exact variant selection and barcode-scan UX for sales invoice, including products with no variants, one variant, multiple variants, missing/duplicate/ambiguous barcode, archived variants, and fallback manual selection.
3. **Stock/cost conflict:** reconcile product design §§9/17 with the approved invoice/fulfillment/receipt UX, including the precise event that issues stock and the event/quantity that updates WAC for partial receipts and invoice-before/after-receipt.
4. **Module 4 prerequisite:** authorize PR #28 → PR #29 integration in that order, then verify the resulting main and CI. This is a separate integration authorization; this handoff does not imply it.

**Recommended coordinator disposition:** keep Module 5 **Blocked / Prepared** until the four items above have documentary evidence. Do not start implementation on the strength of green CI on PR #29 or the existence of UX files alone.

## 12. Delivery report required from the coding agent

- Branch, base SHA, final head SHA, PR URL/state, changed files and exact scope.
- Gate evidence and decision IDs applied.
- Domain/database/UI changes, with mapping of each acceptance criterion to code/tests.
- Test commands/results and CI run IDs/jobs on the exact head.
- Explicit list of tests not run and reasons.
- Independent review findings and their resolution.
- Remaining product, financial, technical, UX, device QA, acceptance, merge and release gates.
- No merge, release, or change to approved decisions without explicit owner authorization.
