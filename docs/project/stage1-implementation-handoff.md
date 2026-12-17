# Stage 1 Implementation Handoff — oniShop

**Status (2026-12-17):** D-130 audit v4 remains Conditional Go; D-155 closes C-A. Required PR content #13/#15/#17/#18/#19/#21/#23 is present on current `main` @ `670cf88d92d63412e11091d53c7dd773941c5389` (G-1), and the four required CI jobs are green on that exact `main` HEAD (G-2: SQLite run `49981360973`; Dart run `49981360806`). C-4 is closed by D-156…D-162; C-5 §7-1/§7-2 are closed by D-163/D-164. Therefore Module 3's owner-decision gate is closed; its task sheet is prepared in the execution package. This is task preparation only, not an instruction to start an agent, not a PR merge authorization, and not a claim that unfinished visual QA is complete. Other modules retain their independent gates.
**Sources of truth:** `AGENTS.md`; `docs/project/project-operating-instructions.md`; `docs/product/design.md`; `docs/development/stages.md`; `docs/decisions/decisions.md` (through D-164); `skills/store-business-rules/SKILL.md` + references; the owning UX artifact of each screen; the UX-06 package (`docs/ux/stage1-ux06-screen-compositions.md`) as owner-approved; the UX-06 open-items register (disposition authority for everything still open). This package summarizes; the cited documents govern.

## 1. Approved Stage 1 scope

From `docs/development/stages.md` (design §6) — build only this:

- Products and multiple warehouses (design §§10–12), categories/tags/attributes/variants per the approved rules.
- Sales and invoices, including installment sales (design §9); purchase invoices (§17).
- Persons and accounts, cheques and installments (design §§14–15).
- Purchases from suppliers (design §17) with order → receipt → invoice → payment flows.
- Basic reports: sales, stock, debtors (design §18) plus the approved purchase report baseline.
- Receipt printing and barcode scanning (design §22).
- Manual backup and app lock (design §21).
- Simple cash expense **only** under D-097.
- Orders, fulfillment/delivery, returns, stocktake, corrections, transfers, cash/bank control as specified by their owning UX documents.

## 2. Decision and UX reference map (do not reopen any of these)

- **Decisions:** D-001–D-164 in `docs/decisions/decisions.md` are approved within their recorded scopes (D-144–D-148 recorded under the owner's 2026-11-24 delegation; **D-149** = the owner's 2026-11-26 group approval of the 32 Class B D-146 visual drafts plus Product List §12, the two contrast dispositions — textPrimary on light surfaceSecondary, no normal-size text on dark accent fills — and the boundary that Sales Invoice List's three existing actions use the D-150 per-row overflow menu; no new action or gesture is introduced). Key implementation-facing clusters: D-006/D-007/D-122/D-127 (cheque lifecycle/policy snapshot), D-011/D-056/D-103/D-106 (Toman display, calendar, integer-Rial storage, Jalali), D-014/D-107 (rounding at final recording; installment remainder to the last installment), D-015/D-105 (cost allocation; no double counting), D-029/D-125 (numbering; finalized numbers never reused), D-055/D-057/D-109/D-112/D-113/D-023–D-025 (theme, app lock, SQLCipher, backup), D-097 (expense boundary), D-110/D-115 (overpayment/supplier-advance classification), D-128 (conditional profit in sales report), D-129–D-133 (reports/landing/More IA), D-133/D-146 (Design System), D-134–D-149 (product list/form/details, invoice-summary bar, aging, tokens, UX-06 closures, visual approvals), and D-156–D-164 (pricing and Module 3 category-attribute gates).
- **Per-module UX:** use each screen's owning artifact named in `docs/ux/ui-screen-inventory.md` §2/§7, plus the owner-approved UX-06 package sections: §2 (sales invoice), §3 (purchase invoice), §4 (sales order), §5 (fulfillment), §6/§7 (returns), §8 (category/tag/attribute/variant), §9 (people/person), §10 (POS flow), §11 (receipt), §12 (transfer), §17 (purchase order); visuals in §§2.6–2.8 and 18.1–18.12; product visuals in `product-list.md` §12 and the D-134–D-148 product documents.
- **Shared states:** Design System §6 state patterns (loading/empty/offline/error/success/disabled/duplicate-submission/unsaved-changes), §13 VS-rules and §18.12 QA checklist of the package, `persian-ui.md` RTL/digits/Jalali rules.

## 3. Module-by-module sequence and module-specific open dependencies

Implement in this order; a module starts only when its UX is approved (it is, except where noted) **and** its listed dependencies are resolved. "Open" items below are owner/financial/technical registers — resolve with the owner; never invent a policy.

| # | Module | Approved UX basis | Open dependencies at module gate |
|---|---|---|---|
| 1 | Core foundations (money, Jalali, IDs, DB bootstrap/migrations/idempotency/transactions) | existing `lib/core/*` groundwork; `docs/architecture/`; database docs | **C-C / D-1**: CI must run tests before anything else is built (currently no executed run). SQLCipher package verification per stages.md gate (D-10). |
| 2 | Onboarding, store profile, settings shell | `onboarding-stage1.md` §9 (WF/Beh approved under D-150; Visual Missing); `settings-stage1.md` §14 (B-3 partially approved under D-150; SKU limits Proposed and profile migration Draft/Blocked) | Visual design and QA remain outstanding; store-profile safe-change flow (§14.12) remains Draft/Implementation-Blocked; D-7 device QA and D-1 CI gates remain. |
| 3 | Products, categories, pricing | D-142/D-143/D-144/D-147; product-form D-134; product-details D-135–D-141 + D-148; Package §8 + §18.6; `product-pricing.md`; `product-list.md` §12 (visual approved D-149) | **No remaining Module 3 owner-decision gate:** C-4 closed by D-156…D-162; C-5 §7-1/§7-2 closed by D-163/D-164. C-5 §7-4 remains for Module 5; §7-5 is outside approved Stage 1 scope. Price Selection WF/Vis completion remains separate.
| 4 | People and person accounts | Package §9 + §18.7; `person-account.md` §2; ledger/reconciliation rules in `person-account-ledger-and-reconciliation.md` | Person-account §4 page composition is a **Proposed** wireframe — owner review (C-16) before building that page. Contact import/sync/reminders are proposals, **not** Stage 1. |
| 5 | Sales and purchase invoices | `sales-and-purchase-invoices.md` §9 (ten decisions); Package §§2–3 + visuals §§2.6–2.8, 18.1 | Invoices §9 clarifications as one batch (register C-12): statutory/tax fields (VAT **not** approved — only the optional generic tax setting of design §9/§20.2), correction-document taxonomy, backdating, discount/tax/rounding edge cases, payment edge cases. Sales Invoice List row-action trigger (C-2) must be decided before the list's visual completion. |
| 6 | POS / quick sale | `collapsible-checkout-bar.md`; Package §10 + §18.8; D-116; D-110 | payment-dialogs §9 cases (register C-3a insufficient cashbox / C-3b supplier overpayment naming+mapping / C-3c partial cheque collection). Unresolved ⇒ keep the capability unavailable; never fake it. |
| 7 | Orders, fulfillment, returns | Package §§4–7, §17; visuals §§18.2–18.5, 18.11; owning specs (orders, fulfillment, returns) | Order lifecycle labels remain **Proposed** (orders §3.3/§4.3) — render as neutral provisional labels; deposits/advances ride the payment workflow (§8.7). Customer-return disposition balance support is a domain question. |
| 8 | Inventory receipts, transfers, stocktake, corrections | `inventory-receipt-and-warehouse-transfer.md` (§§5, 11, 12 approved + visuals §18.9/18.10); `stocktake-and-adjustment.md`; `inventory-document-corrections.md`; `warehouse-details.md` §§10.1–10.2 approved under D-150; visual application §§12.1–12.3 approved under D-151 | Receipt §5.5.2 opening-inventory reason codes/audit metadata; receipt §2.1 partial-receipt document model; transfer §5.5.1 ledger representation; §5.5.3–4 permission/idempotency identifiers (register D-8). Warehouse overview metric-definition contract remains D-11; no warehouse-level overflow under D-150. |
| 9 | Payments, cash/bank, cheques | `payment-dialogs.md` §§2–8; `person-account-ledger-and-reconciliation.md`; `cash-bank-checks-and-reconciliation.md` (twelve decisions); D-006/007/122/127 | Same C-3a/b/c cases as module 6 (they gate the affected dialogs, not the whole module); bank-statement import format = technical dependency (D-9). |
| 10 | Reports | `sales-report.md` (owner-approved 2026-11-13); purchase/inventory baselines; D-131 landing; `financial-dashboard-and-reports.md`; route verification in reports-landing §9 (B-5) | Cash-flow choice (register C-9: dashboard drill-down only vs the approved design §18 «پایان روز»); saved-reports infrastructure verification (A-4 + D-4); **debtors report is Blocked** until the historical-balance source is resolved (D-3; aging settled by D-145). |
| 11 | D-097 simple cash expense | `simple-cash-expense-stage1.md` | §10 gates (register D-5): authoritative available-cash definition, balanced D-114 mapping, atomic/idempotent expense+payment+cash posting, approved Stage 1 categories, local attachment/backup handling, D-115 closed-period correction. **Blocked until resolved.** |
| 12 | Backup/restore, app lock, security | `backup-restore-stage1.md`; `app-lock-stage1.md`; `skills/store-business-rules/references/security.md`; D-023–D-025/D-057/D-109/D-112/D-113 | Backup §10 security/engineering gates (register D-2); app-lock failed-attempt/recovery policy and masking scope (owner decisions, register C-11); SQLCipher verification (D-10). **Blocked until resolved.** |
| 13 | Peripherals (barcode, receipt printing) | `barcode-and-receipt-device-states-stage1.md` | §9 real-device validation (register D-6): permissions, USB/Bluetooth, ESC/POS models, receipt content/layout, saved/default printer, unknown-print-result definition; scanner behavior across named flows. |

## 4. Financial and inventory invariants (non-negotiable, per `SKILL.md` and `ledger.md`)

1. Money is integer Rial internally (D-103); Toman display default (D-011); 1 Toman = 10 Rial exactly; no binary floating point anywhere in money paths; rounding only at final recording (D-014).
2. Stock is derived: `onHand = sum(movements)` per product per warehouse; movements are initial entry / purchase in / sale out / sale return in / supplier return out / transfer out+in (paired, one transaction) / adjustment (with reason). Never edit totals directly; never negative stock.
3. Only finalized documents affect stock/accounts/reports; drafts (including proformas) change nothing; cancelled documents are excluded from reports.
4. Nothing with history is deleted: cancel/archive with reason; edits/cancellations of finalized documents reverse prior effects atomically and keep reasons/history.
5. Balances are ledger-derived; UI never computes authoritative balances or totals independently.
6. Invoices: fixed calculation order (design §9 / `calculations.md`); final discount → taxBase → optional generic tax only if enabled → total; payment remainder activates credit fields with registered customer + due date; overpayment resolved at entry time per D-110/D-115.
7. Purchases: invoice finalization never adds stock — only a finalized inventory receipt does; ordered/received/invoiced/outstanding remain distinct measures; cost allocation never double counts (D-015/D-105).
8. Orders reserve nothing in Stage 1 (orders §8.1); fulfillment caps at remaining eligible quantities; returns cap at remaining returnable quantities and preserve original-line identity; saleable-only disposition may add stock; damaged/pending never auto-enters stock.
9. Transfers: dispatch → in-transit (not saleable) → destination receipt with good/damaged/shortage separated; excess confirmation blocked; discrepancy resolution is a distinct auditable step.
10. Cheques follow the approved lifecycle and policy snapshot (D-006/007/122/127); partial cheque collection stays unavailable until separately approved.
11. Idempotency: finalize/save/submit endpoints must be duplicate-submission resistant (existing `idempotency_service` pattern); every financial write is transactional (all-or-none).
12. No user formula is ever evaluated as code; internal codes come from the settings formula via a safe parser.

## 5. Architecture and database requirements

- Flutter, offline-first, Android first (Windows/web later); Persian RTL default with direction-aware mirroring; bundled Persian font (Vazirmatn per D-146); vetted Jalali package; Persian/English/Arabic-Indic digit input normalization; LTR isolation for codes/phones/barcodes.
- Business calculations live in pure Dart, tested independently of Flutter.
- SQLite with the existing migration/bootstrap framework (versioned seeds; current chart template v2); optional SQLCipher (D-109/D-112) with OS-keystore 256-bit random key; key independent of backup password; `connection_pragmas` and `transactional_usecase` patterns are the reference for every multi-write operation.
- Backup: manual Stage 1 file; optional per-file AES-256-GCM + Argon2id with versioned header (D-113/D-023–D-025 path doc); never reuse nonces; no secrets in logs; no personal data in logs/crash reports.
- UI: one skin (D-146), Light/Dark/System modes only; restrained elevation; no blur/glass; 48 dp targets; 320 dp layouts must not clip amounts/quantities; Jalali dates with Persian months; configured digit display.

## 6. Acceptance criteria (per screen and per module)

- Requirement/stage confirmed; structural wireframe, behavior and visual per the owner-approved references; DS-6 shared states implemented where applicable (loading, empty-first-use, empty-after-filter, offline/stale, validation error, save failure, retry, duplicate submission, permission/module-disabled, unsaved-changes, finalized read-only).
- Navigation in/out and source-record drill-down preserved (entry context, filters, scroll); success states show the reference number and link to the resulting record.
- RTL/Jalali/digits/accessibility (contrast, touch target, screen-reader labels, dynamic text) verified per §18.12.
- Every invariant in §4 has at least one automated test (§7).
- Module gate: the module's M-2 register resolved; owner's module-level approval recorded; then implementation may proceed.

## 7. Required automated and integration tests

1. **Pure-Dart calculation tests:** invoice totals (line discount, final discount, optional generic tax, rounding per D-014), installment allocation with D-107 remainder rule, weighted-average cost, aging per D-145 (due-date basis, per-installment, unpaid-only overdue), price-selection precedence, cost allocation (D-015/D-105) incl. no-double-count cases.
2. **Database tests (existing suites must pass first — C-C):** migration/bootstrap (v1→v2 seeds), invalid-target rejection, transaction/backup round-trip, SQLCipher spike, e2e scenarios (extend for: finalize-atomicity all-or-none, reversal of edits/cancellations, idempotent duplicate submission, transfer pair movements, receipt over-receipt block, return caps, cheque policy snapshot).
3. **Integration/device tests:** Android database testing guide path (emulator + device), backup/restore on-device incl. encrypted file, SQLCipher key loss/recovery behavior, barcode/printer §9 device matrix (module 13).
4. **RTL/UI tests:** widget tests for digit normalization, Jalali display, 320 dp layout of amount-bearing screens, dark-mode semantic parity (no color-only status).

## 8. Explicit Stage 2 exclusions (do not implement)

Multi-store, multi-user, cloud sync, Windows/web clients; full/unpaid/partial/recurring expenses and expense analytics; independent Profit & Loss report; advanced pricing formulas; PSP reconciliation and live POS integration; local LLM assistant dependency; product financial tab and product-level interactive charts; global search and standalone notifications inbox (unless a new approved scope adds them); real multi-skin customization; scheduled backups/cloud destinations; contact import/sync/reminders; stock reservation.

## 9. Usage rules for the implementing agent

- Work module by module behind its gate; report branch/SHA, files, tests actually run, and CI evidence at every phase; never claim unexecuted tests, approvals or merges.
- If a source conflicts or a case is not covered, stop and surface it to the owner instead of guessing; record answers in the decision log with the next unused ID.
- Preserve audit trails in the UI (reason prompts, history links); never weaken financial correctness, auditability, backup safety or security for performance.

## 10. Refresh record

- **2026-11-27 (Issue #16 Phase 3):** refreshed for D-149 and the UX-06 open-items register. Status/gate block now cites the D-130 v3 audit (`2026-11-27-stage1-d130-pre-implementation-design-audit-v3.md`, Conditional Go, conditions C-A…C-D) and the register's A/B/C/D dispositions; §2 records D-149 verbatim boundaries; §3 module gates now cite register IDs (C-1…C-16, D-1…D-11) so every block/unblock criterion traces to one artifact. Module 2's UX basis now includes the settings §14 group-detail drafts (B-3) and onboarding §9 (C-1); module 3 cites the four remaining categories items (C-5) after A-5/A-6 closures; module 8 cites the warehouse §10.1/§10.2 presentation drafts (B-2) and D-8/D-11. §1 scope, §4 invariants, §5 architecture, §6 acceptance, §7 tests and §8 exclusions are unchanged from the owner-reviewed package. Execution remains unauthorized until C-A…C-D are satisfied.

## 11. D-150 refresh — owner-delegated UX dispositions (2026-11-29)

- D-150 is recorded in the canonical decision log. It approves onboarding §9 structural/behavior scope; the per-row overflow-menu trigger for the three existing Sales Invoice List actions; no warehouse overflow; the reconciled More destinations; the approved «پایان روز» summary in Reports; a bounded local rule-based read-only Assistant; Settings search per product design §20; and person-account §4 structural composition.
- B-1 Home, B-2 warehouse presentation, B-4 More and B-5 report-route verification are approved within scope. B-3 Settings is only partially approved: SKU limits remain Proposed; profile migration remains Draft/Blocked. The owning specialist artifacts are canonical; the UX-06 Package is the cross-screen index/history.
- D-151 approves 11 Batch 2 visual specifications: Home, Warehouse inventory/tree/internal transfer, Sales Invoice List, five Person Account surfaces and Reports landing. Six visual applications remain Draft and five rows remain upstream-held. Visual totals are 60 Approved / 11 Draft / 23 Missing; no row is Implementation-ready.
- Remaining owner decisions: C-3a/b, C-4, C-5, C-11, C-12. C-15 remains open for review/disposition of the 11 remaining Visual-Draft rows. D-1…D-11 remain open until their exit criteria are evidenced. D-130 remains Conditional Go; no Go, implementation authorization, CI-green claim or merge is implied.

## 12. Batch 2 visual-review refresh — 2026-11-29

- All 22 Draft-Vis rows were individually reviewed in `docs/ux/stage1-visual-application-batch2.md`.
- Seventeen received bounded D-146 visual application drafts in their owning artifacts; five remain held at upstream WF/Beh or data/financial gates.
- Eleven visual specifications are Approved under delegated D-151; eleven remain Draft. Visual counts are 60/11/23; zero Implementation-ready rows.
- D-7 Android device/accessibility QA remains open. D-1 CI remains red/unexecuted at the runner level; no test assertion result is evidenced.
- D-130 v3 is preserved as the historical audit. A new read-only audit revision is required only after the remaining visual owner review and repository/CI evidence; implementation remains unauthorized.

## 13. D-152 visual-review refresh — 2026-11-29

- D-152 approves visual specifications for the five onboarding inventory surfaces and More/grouped destinations, based on the D-150 WF/Beh approvals.
- Current visual totals are **66 Approved / 11 Draft / 17 Missing** across 94 rows; zero Implementation-ready.
- The 11 Draft rows remain bounded by C-3a/b/c, C-4, D-6, D-9, D-11 and upstream behavior gaps. The 17 Missing rows retain their explicit upstream and dependency gates; global search/notifications remain outside confirmed Stage 1 scope.
- D-7 Android device/accessibility QA, D-1 real green CI, remaining owner decisions, D-130 owner approval and explicit PR integration remain mandatory gates. No implementation or merge is authorized.

## 14. D-153 Assistant UX refresh — 2026-11-29

- The four Assistant inventory rows (dashboard card/alerts, More destination, dedicated page, Settings controls) have approved Stage 1 scope, WF/Beh and D-146 visual specifications under D-153.
- Scope is limited to the four D-150 read-only local message classes. No LLM, forecast, free-form chat, natural-language command or write action.
- Technical message contract/persistence, battery/CPU scheduling and D-7 QA remain. This is not implementation authorization.
- Current Visual totals: **70 Approved / 11 Draft / 13 Missing**; zero Implementation-ready.

## 15. D-154 Settings visual refresh — 2026-11-29

- Four Settings rows are now Vis Approved: Regional display, optional module toggles, navigation/Home customization and Theme/appearance.
- Settings landing/groups has only a landing/index visual Draft; detailed group WF remains partial. SKU numeric limits remain Proposed; profile migration remains Draft/Blocked.
- Current Visual totals: **74 Approved / 12 Draft / 8 Missing**; zero Implementation-ready. D-7 QA, D-1 CI, D-130 owner approval and explicit integration remain gates.

## 16. D-154 current handoff status — 2026-11-29

- Current Visual totals: **74 Approved / 12 Draft / 8 Missing** across 94 rows; zero Implementation-ready.
- The 12 Draft rows are the six bounded Batch 2 applications still constrained by C-3a/b/c, D-6 or D-9; five upstream-held Batch 2 rows; and the Settings landing/index visual draft whose detailed group WF remains partial under B-3.
- The 8 Missing rows remain: Backup Center entry/destination (D-2), SKU custom-text limits (Proposed), Global search/notifications (not confirmed Stage 1), Debtors report (D-3 historical-balance source), Manual backup and Restore (D-2), App lock (C-11/security), and Store profile post-setup change (migration safety gate).
- C-15 remains open for the 12 Draft rows. D-7 device/accessibility QA, D-1 real green CI, D-130 owner approval and explicit PR integration remain mandatory gates. No implementation or merge is authorized.

## 17. Visual-Missing triage — 2026-11-29

The eight remaining Missing rows are individually triaged in docs/ux/stage1-visual-missing-triage.md. They remain gated by D-2, C-5, explicit Stage 1 scope, D-3, C-11 or B-3 profile-migration safety. No screen was promoted without its upstream contract. Current Visual totals remain 74 Approved / 12 Draft / 8 Missing; zero Implementation-ready.

## 18. 2026-12-12 readiness refresh — audit v4, CI recovery and D-1 evidence

- **Audit:** D-130 audit v4 (`docs/development/reports/2026-12-12-stage1-d130-pre-implementation-design-audit-v4.md`) re-verified this documentation state at `ed9fc108` end-to-end — including the full 320 KB decision log (v3's L-4″ gap closed) and a script re-parse of the 94-row Screen Inventory (Vis **74 Approved / 12 Draft / 8 Missing**, zero Implementation-ready) — plus the business-flow, architecture, financial-invariant, RTL/Jalali and security reviews. Verdict remains **Conditional Go** with conditions C-A (owner approval of audit v4 + C-15 disposition of the 12 Draft-Vis rows), C-B (C-3a/b, C-4, C-5, C-11, C-12 at their module gates), C-C residual and C-D.
- **CI evidence (supersedes the "D-1 remains red/unexecuted" notes above):** the hosted-runner failure pattern (`runner_id=0`, 1–4 s empty-step failures; last recorded 2026-11-30 on PR #18 head `ed9fc108`, runs `46289007436`/`46289007480`) no longer reproduces. Real green runs exist at PR #19 head `e649f7fa` (2026-12-05): run `47567495920` — `dart-tests` job `145822481691`, `android-compile` `145823345551`, `android-database-tests` `145823345555` — and run `47567495979` — `sqlite-schema-tests` `145822481640`; and at PR #20 head `3d11f8b0` (2026-12-11): runs `48895971032`/`48895971027`, same four jobs green. Both heads differ from `main` `fac024d` only by docs and a one-line workflow edit; `git diff` over `lib/`, `database/`, `test/`, `pubspec.yaml`, `android/`, `.github/` is empty. C-C's "at least one real green CI test run exists" is therefore evidenced at the integration base; re-verification on updated `main` after the owner-authorized merge remains part of C-D. These runs are **not** CI on the `main` ref itself.
- **Local test evidence (2026-12-12):** on a fresh anonymous clone of `origin/main` @ `fac024d`, `python3 -m unittest discover -s database/tests -v` passes **51/51** (Python 3.12.16, SQLite 3.54.1). `flutter format` / `flutter analyze` / `flutter test` and the Android-emulator path remain **NOT RUN locally** (no Flutter/Dart/Android SDK in the environment); their executed evidence is the CI jobs above. No unexecuted test is claimed as passing.
- **Pending one-line corrections (audit findings n-9/n-10):** `ui-screen-inventory.md` §7 lines 337/341/342 — Req value `Complete` → `Approved` (out-of-vocabulary, introduced by the D-153 update); `decisions.md` line 14 — progress header `D-150` → `D-154`. Neither changes any approval status; both are recorded verbatim in audit v4 §7.3 for the next doc pass.
- **Execution package:** the owner-mandated coding-agent package is `docs/project/stage1-execution-package-2026-12-12.md` (module order, per-module gates, allowed/forbidden scope, acceptance criteria, mandatory tests, delivery criteria and the prepared Module-1 prompt). It grants no authorization; execution remains unauthorized until C-A…C-D are satisfied with the owner's explicit approval.

## 19. 2026-12-12 delegated readiness disposition — D-155

- The owner delegated the decisions required to prepare Stage 1. D-155 records acceptance of audit v4 as **Conditional Go** and closes C-15 as a disposition round; all 12 Draft-Vis rows remain Draft, with no speculative visual promotion.
- The one-line audit findings n-9 and n-10 are corrected on the readiness-finalization branch: the three Assistant Req values are normalized from `Complete` to `Approved` (no approval status changed), and the decision-log progress header now names D-155.
- PR #21 contains audit v4 and the execution package; this follow-up documentation branch records D-155 and the live gate corrections. The required integration chain is #13 → #15 → #17 → #18 → #21 → #23, plus independent PR #19. PR #20 contains a byte-identical copy of the operating-instructions file already present in PR #13, so it is not a prerequisite; it may be closed as redundant after #13 is integrated. PR #22 is a historical environment-report record and is not required for Stage 1 readiness.
- **Still not authorized:** merge, implementation start, or any change to unresolved financial/accounting/tax/inventory/security/architecture rules. C-B remains module-scoped; C-C residual requires green CI on updated `main`; C-D requires the owner's explicit merge authorization.



## 12. Module 3 gate refresh (2026-12-17)

- C-4 is closed by D-156…D-162; specialist rules are synced in `product-pricing.md`.
- C-5 §7-1/§7-2 are closed by D-163/D-164; category/attribute rules are synced in `product-categories-variants-warehouses.md`.
- C-5 §7-4 remains open for Module 5's invoice variant selection/scanning UX. C-5 §7-5 is additional location-based reporting outside approved Stage 1 scope and is not included.
- The detailed Module 3 task sheet is in `stage1-execution-package-2026-12-12.md`. The task is prepared; no coding agent was started and no merge was performed.
