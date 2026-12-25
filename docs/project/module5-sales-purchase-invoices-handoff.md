# Module 5 — Sales and Purchase Invoices: Execution Handoff

**Prepared:** 2026-12-25  
**Status:** Prepared, but **implementation blocked**. D-166…D-169 are recorded in stacked PR #38 (based on PR #28's D-165 branch) and are not yet integrated into main. This document is a gated delegation package, not authorization to begin coding, merge, or release.  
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
- D-166 closes C-5 §7-4 behavior; D-167 closes the bounded C-12 invoice policy batch; D-168 defines the WAC trigger; D-169 closes C-3a/C-3b payment behavior. All are pending integration through PR #38 and are not yet in main.
- C-5 §7-5 remains outside Stage 1. C-3c (partial cheque collection) remains unavailable. D-7 visual/device QA remains separate.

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
- General customer receipts, supplier payments, cheque lifecycle, bank/cashbox operations, cross-invoice allocation UI, and refunds (Module 9). Module 5 may collect immediate payment components during invoice finalization only through Module 9's canonical payment service and linked payment records; do not build a parallel payment workflow.
- Statutory e-invoicing integration, tax authority submission, or claims of legal compliance.
- VAT rates, legal tax fields, statutory numbering/identifiers, or tax behavior not explicitly approved by the owner and applicable jurisdictional evidence.
- Multi-currency, advanced financing/interest methods, recurring invoices, cloud sync, and all Stage 2/3 features.
- C-5 §7-5 location-based stock reporting; it remains outside approved Stage 1 scope.

### 3.3 Cross-module contracts

- Module 3 supplies product, exact sellable-variant identity, units/precision, price selection, customer-group resolution, and approved price-override behavior. Module 5 must not reimplement or fork the pricing engine.
- Module 4 supplies person identity and separate customer/supplier account contexts. Do not copy its account-balance logic into invoice code.
- Module 7 owns fulfillment and physical returns; Module 8 owns purchase receipt and stock movements. Invoice records link to those documents without creating duplicate physical movements.
- Module 9 owns canonical receipts/payments, allocation events, cheque records, and settlement. If the invoice flow captures immediate payment components, it must create linked Module 9 payment records through the canonical service in the same atomic finalization; the invoice UI must not mutate payment balances or duplicate posting logic.
- Module 10 consumes finalized invoices and authoritative ledgers only; reports must not be implemented as invoice-side summary counters.

## 4. Mandatory start gates — all must be closed before coding

| Gate | Required evidence | Current status |
|---|---|---|
| G-1 — Module 4 and decision integration | Owner-authorized integration in dependency order: PR #28 (D-165), PR #38 (D-166…D-169, stacked on #28), then PR #29; verify the resulting main head and all required CI. | **Open** — all are Draft/open and unmerged. |
| G-2 — Current global baseline | Clean fresh topic branch from the updated main; four required CI jobs green on that exact main SHA; read all current governing docs and inspect current architecture/migrations. | **Must re-verify after G-1**. |
| G-3 — C-12 invoice policy batch | D-167 records the bounded decisions and is synchronized to invoice/calculation references; D-169 closes invoice payment/cashbox behavior where applicable. Integrate PR #38 and verify the owning references on main. | **Decision recorded; integration pending** — PR #38 is stacked on PR #28. |
| G-4 — C-5 §7-4 variant selection/scanning | D-166 records exact-variant selection, product/variant barcode resolution and fail-closed scan behavior. Integrate PR #38; visual UI approval and Screen Inventory status remain separate. | **Behavior decision recorded; integration pending** — no visual approval inferred. |
| G-5 — Source conflict reconciliation | D-167 resolves invoice-vs-physical-stock boundaries; D-168 defines the WAC trigger and receipt prerequisite. Integrate PR #38 and implement the full D-168 regression matrix before technical closure. | **Policy recorded; integration and implementation evidence pending**. |
| G-6 — Module-level UX/implementation readiness | Reconcile every Module 5 screen against its owning artifact; only implement approved wireframe/behavior/visual scope. Record owner module approval and exact acceptance criteria. | **Not yet satisfied**. |
| G-7 — Financial posting readiness | Verify D-114/D-123 mappings for every sales/purchase event in the actual integrated chart version; no event finalizes without a valid balanced mapping. Verify D-115 period guard and transaction/idempotency patterns. | **Requires technical evidence on the post-M4 main**. |

**No coding, schema/migration changes, or implementation PR is authorized while any mandatory gate is open.** Preparation and documentation alignment are permitted; they must not be presented as implementation progress.

## 5. Approved policy dispositions — D-166…D-169

The former conflicts in this section are resolved by the decisions below. They remain unavailable to implementation until PR #38 is integrated through its dependency chain.

### 5.1 Sales invoice versus stock issue — D-167

- Sales invoice finalization records financial effects and linked immediate payment components; it does not decrease physical stock.
- Physical sales stock issue belongs to Module 7 fulfillment.
- The only exception is Module 6 POS immediate handover, where invoice finalization and the stock issue are coordinated atomically but remain distinct linked records. Duplicate stock issue is prohibited.
- A later delivery requires a separate fulfillment document.

### 5.2 Purchase invoice, receipt and weighted-average cost — D-167/D-168

- Purchase invoice finalization records financial effects only; it does not increase stock or update WAC.
- A Stage 1 receipt may be finalized only against a finalized purchase invoice with outstanding eligible quantities. Receipt-before-invoice finalization is blocked; provisional/uncosted saleable stock is not created.
- Each finalized receipt posts only the physically received quantity and updates store-wide WAC using the landed unit cost from the finalized invoice and D-015/D-105 cost allocations.
- Partial receipts update WAC independently for each actual received quantity. Unreceived invoice quantities are excluded.
- Late eligible landed costs use controlled adjustments under D-015/D-105; do not silently rewrite original costAtSale snapshots. Closed-period effects follow D-115.
- Mandatory tests are listed in §8. The policy is recorded; technical implementation is not yet verified.

### 5.3 Tax scope — D-167

- Stage 1 sales tax is disabled. Do not expose VAT rates, statutory fields, a generic sales-tax toggle or legal-compliance claims.
- Detailed jurisdiction-specific sales tax is deferred to a separate decision and evidence.
- Approved purchase-cost tax classification rules D-015/D-018/D-105 remain unchanged.

### 5.4 Finalized invoice correction — D-167

- Finalized invoices are immutable and cannot be physically deleted.
- Full correction uses a linked reversal/cancellation with reason and audit history; a replacement invoice, when required, is a separate document.
- Partial physical returns use Module 7. Payment reversals remain separate linked financial operations.
- Do not claim statutory document naming or legal compliance.

### 5.5 Dates, discounts, rounding, credit and payment — D-001/D-014/D-045/D-110/D-115/D-126/D-167/D-169

- Document date and system timestamps remain separate. Backdating follows D-001 with impact preview and required authorization; closed periods follow D-115.
- Line discount cannot exceed line gross; invoice discount cannot exceed subtotal after line discounts; negative totals are rejected.
- Exact arithmetic and integer Rial are mandatory; final-stage rounding follows D-014.
- Credit-limit approval follows D-045. Stage 1 installments are principal-only; financing markup/interest/fees are disabled.
- Immediate payment components captured in the invoice flow use Module 9's canonical payment service and are linked/atomic with invoice finalization.
- Cash payment exceeding the selected cashbox's available balance blocks the entire payment finalization; no negative cashbox or silent cap (D-169).
- Supplier overpayment requires an explicit choice between supplier advance (receivable) and a separate supplier-overpayment receivable; no automatic netting and no same-operation refund (D-169).
- D-110 customer overpayment, D-126 allocation order, D-114 balanced posting and D-123 versioned mappings remain unchanged. C-3c partial cheque collection remains unavailable.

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
- Sales line gross, amount/percent line discounts, subtotal, invoice-level discount, Stage 1 sales tax fixed at zero (no tax toggle), and final rounding under D-014. Purchase-cost tax classification remains under D-015/D-018/D-105.
- Purchase line and invoice discounts; proportional-by-value, quantity-based, and manual allocation; exact conservation of totals and deterministic residual allocation.
- Price resolution across three price levels, customer group, quantity tier, and D-160 manual override authorization/reason/audit; no duplicate or ambiguous rule selection.
- Product/unit precision and exact variant identity; C-5-approved scan/barcode resolution including unknown, duplicate, and ambiguous barcode outcomes.
- Order-linked invoice quantity caps, multiple invoices per order, one source order per invoice, source amendment/cancellation revalidation.
- Credit-limit behavior under D-045; registered customer and due date when remainder is credit; principal-only installment schedule exact-sum/remainder behavior under D-107 (no financing markup/interest in Stage 1).
- Jalali document-date handling, annual numbering, concurrency, failed allocation, voided number retention, and no reuse.
- D-168 WAC: purchase invoice finalization alone does not update stock/WAC; receipt against a finalized invoice updates only actual received quantity; partial receipts update separately; receipt against draft invoice is rejected; late landed-cost adjustments preserve costAtSale and use controlled adjustment events.
- Snapshot immutability after product, price list, customer group, unit, category, or tax-setting changes.

### D-168 WAC and D-169 payment-policy regression tests

- Invoice finalized before receipt: payable/cost snapshot exists, but on-hand quantity and WAC remain unchanged.
- Receipt finalization against draft/unfinalized purchase invoice is rejected before any write.
- One full receipt and multiple partial receipts: only actual received quantity enters stock and WAC; unreceived invoice quantity is excluded. With zero prior on-hand quantity, the new average equals the received landed unit cost.
- Repeated receipt finalization is idempotent; concurrent receipts cannot exceed the remaining invoice quantity.
- WAC uses exact integer/rational arithmetic and eligible landed unit cost after D-015/D-105 allocations; D-014 rounding occurs only at the final recording boundary.
- Late freight/landed cost adjusts remaining inventory and historical profit through linked controlled adjustments; original invoice and costAtSale snapshots remain immutable.
- Purchase correction after partial receipt/sale, supplier return, sales return at original costAtSale, and D-115 closed-period adjustment are covered.
- Cashbox balance revalidation blocks a cash component above available funds atomically; no negative balance or partial payment posting.
- Supplier excess requires explicit advance vs independent-overpayment selection; both map to distinct receivable treatments and reconcile exactly to the payment source.

### Database / transaction tests
- Draft and proforma create/edit/reopen do not post stock, account, payment, or journal effects.
- Finalization creates one invoice and one balanced journal/account effect atomically; duplicate submissions are idempotent.
- Injected failure at each write boundary rolls back every related row and posting.
- Missing/inactive/unmapped account or invalid mapping version fails closed before any partial posting.
- Closed-period finalization is blocked; full invoice correction uses linked reversal/cancellation and optional replacement; closed-period corrections post in the first open period under D-115.
- Order invoice caps are race-safe and cannot be exceeded by concurrent finalizations.
- Finalized invoice and journal snapshots are immutable; no hard-delete path exists.
- Purchase invoice, partial receipt, multiple receipt linkage and WAC events reconcile without duplicate stock or cost; WAC changes only on finalized receipt under D-168.
- D-169 cashbox overdraw: cash component above available balance fails atomically with no cash or journal write; method split can be revised and finalization retried.
- D-169 supplier overpayment: require explicit supplier-advance vs independent-overpayment disposition; ledger category, source link and exact amount conservation are verified; no automatic netting or same-operation refund.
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
- a case falls outside D-166…D-169 or the approved scope and no later decision covers it;
- D-166…D-169 are not integrated into main or their required implementation tests fail;
- tax, legal fields, invoice correction, backdating, discount, credit, or payment behavior is not explicitly covered by D-001/D-014/D-045/D-110/D-115/D-126/D-167/D-169;
- a valid balanced D-123 mapping is missing;
- a required Module 4/3/7/8/9 contract is unavailable or inconsistent;
- source quantities, cost basis, person role, product variant, financial period, or authoritative ledger data are incomplete/stale;
- a finalized document would need direct mutation/deletion or an unlinked correction;
- a new migration, dependency, permission, screen, gesture, or product rule is required but not authorized.

## 11. Remaining gates before implementation

D-166…D-169 have been recorded in PR #38 and synchronized to their owning references. No further owner policy choice is currently required for C-5 §7-4, C-12, C-3a/C-3b or the WAC trigger. PR #38 is stacked on PR #28 and is not yet integrated into main.

1. **Integration order:** owner-authorized PR #28 → PR #38 → PR #29; then revalidate the updated main head and all required CI. No merge is implied by this handoff.
2. **C-3c:** partial cheque collection remains unavailable in Stage 1; do not implement or present it.
3. **C-5 §7-5:** location-based stock reporting/reservation beyond already-approved warehouse views remains outside Stage 1.
4. **UX/visual readiness:** confirm each Module 5 screen's approved wireframe, behavior and visual state independently. D-166 does not approve visual UI. D-7 real-device/TalkBack QA remains separate.
5. **Financial posting:** after Module 4 integration, verify D-114/D-123 mappings for each sales/purchase event and D-115 period controls on the actual current main.
6. **WAC implementation evidence:** implement and test the D-168 receipt trigger and all §8 cases; no code has been authorized or verified by these documentation decisions.

Until these gates close, Module 5 remains **Blocked / Prepared**. No coding, schema/migration change, merge or release is authorized by this handoff.

## 12. Delivery report required from the coding agent

- Branch, base SHA, final head SHA, PR URL/state, changed files and exact scope.
- Gate evidence and decision IDs applied.
- Domain/database/UI changes, with mapping of each acceptance criterion to code/tests.
- Test commands/results and CI run IDs/jobs on the exact head.
- Explicit list of tests not run and reasons.
- Independent review findings and their resolution.
- Remaining product, financial, technical, UX, device QA, acceptance, merge and release gates.
- No merge, release, or change to approved decisions without explicit owner authorization.
