# Stage 1 Execution Package — oniShop (2026-12-12)

**Status (refreshed 2026-12-25):** Preparation deliverable required by the Stage-1-readiness mission and audit v4 §9.5. **This package authorizes nothing.** Current main is `a438b6a049bb89a29c760a6d8c1b2e5e76b4dab2); Modules 1–3 are integrated. Module 4 PR #28 (D-165) and PR #29 remain Draft/open and unmerged; PR #38 (D-166…D-169) is stacked on PR #28 and also unmerged. Therefore G-1 is not satisfied and G-2 must be re-verified after authorized integration. D-155 records the prior G-3 disposition; Module 3 decision gates C-4 and C-5 §7-1/§7-2 are closed by D-156…D-164. The bounded Module 5 decisions D-166…D-169 are recorded but not yet integrated; their implementation tests, visual QA and unrelated module gates remain separate. No coding agent is started by this document. The owner must explicitly authorize any implementation start after all gates close. The [implementation handoff](stage1-implementation-handoff.md) remains the summary of record; this package operationalizes it into an ordered, gated task list for the coding agent.

**Evidence basis:** D-130 audit v4 (`docs/development/reports/2026-12-12-stage1-d130-pre-implementation-design-audit-v4.md`, Conditional Go) plus live repository refresh 2026-12-25. Current `main` HEAD: `a438b6a049bb89a29c760a6d8c1b2e5e76b4dab2`. On that exact SHA, all four required checks are green: `sqlite-schema-tests`, `dart-tests`, `android-compile`, and `android-database-tests` (workflow run 50365680722; SQLite run 50365680719). Screen Inventory totals remain 94 rows; 74 Approved / 12 Draft / 8 Missing; zero Implementation-ready. D-156…D-164 close Module 3's C-4 and C-5 §7-1/§7-2 owner decisions; D-166…D-169 are in the stacked PR #38 and are not yet part of main.

---

## 1. Purpose

Give the coding agent one canonical, ordered execution plan for Stage 1 in which every module states its UX, financial, database and security prerequisites, its open owner/technical gates, its mandatory tests and its acceptance criteria — and in which any module with an open gate is **not started** until that gate is resolved by the owner. No feature outside `docs/development/stages.md` Stage 1 is implemented at any point.

## 2. Global start gate — verify all of this before Module 1

The agent must verify each item against the live repository and record the evidence in its first report. If any check fails, **stop and report**; do not proceed.

| # | Check | How to verify |
|---|---|---|
| G-1 (C-D) | **Verified 2026-12-17** `main` @ `670cf88d` contains PR #13, #15, #17, #18, #19, #21 and #23 content. PR #20 is a duplicate operating-instructions file and PR #22 is a historical environment report; neither is a prerequisite. | Confirm required content and merge history on live `main`; no direct changes to `main` are permitted. |
| G-2 (C-C residual) | **Verified 2026-12-17** All four required jobs are green on `main` HEAD `670cf88d`: `sqlite-schema-tests` (run `49981360973`), `dart-tests`, `android-compile`, `android-database-tests` (run `49981360806`). | Re-check Actions against the exact current `main` HEAD before starting any new module. |
| G-3 (C-A) | Audit v4 and the C-15 disposition round for the 12 Draft-Vis rows are recorded under D-155; the rows remain Draft pending their exact upstream gates | Decision log entry after D-154; register C-15 status |
| G-4 (C-B, module-scoped) | For the module about to start, its register gates (§5/§6 of the UX-06 open-items register) are recorded as resolved | Register rows C-3a, C-3b, C-4, C-5, C-11, C-12 and D-2…D-11 as applicable |
| G-5 | Working tree clean; topic branch cut fresh from updated `main`; `docs/project/project-operating-instructions.md`, `AGENTS.md`, `SKILL.md` + references, handoff, register and the owning UX artifact of the module read in full | Agent report checklist |

Implementation of a module with an unresolved gate is forbidden even if the global gate has passed: **open gates stop only their own module, and only the owner resolves them.**

## 3. Universal execution rules (every module, every commit)

1. Sources of truth and their precedence are `AGENTS.md` §Sources + `project-operating-instructions.md` §3; `SKILL.md` business rules govern every domain touch; the owning UX artifact governs every screen. Never copy business rules into task text — cite them.
2. Never create a new financial/accounting/tax/security/engineering decision, and never modify an approved one. If a case is uncovered, stop and surface it with options; the owner records the answer as the next decision ID.
3. Every financial write is transactional (all-or-none) and duplicate-submission resistant (`transactional_usecase` / `idempotency_service` patterns are the reference). Multi-write operations reuse these patterns; no bespoke transaction handling.
4. Money is integer Rial internally (D-103), Toman display default (D-011), no binary floating point in money paths, rounding only at final recording (D-014). Stock is derived from movements; nothing with history is deleted (cancel/archive with reason).
5. Tests precede calculation implementation; existing tests are never deleted or weakened. `flutter format`, `flutter analyze`, `flutter test` and the Python SQLite suite must pass before every delivery; CI evidence links are mandatory in every report.
6. UI: single D-146 skin (Light/Dark/System), RTL default, Vazirmatn, 48 dp targets, 320 dp no-clip, Jalali + configured digit display, DS-6 shared states. No blur/glass, no extra skins, no token-value changes.
7. Stage 2 exclusions (handoff §8) and module-off behavior (SKILL rule 9) are absolute. Nothing is presented as supported that a gate keeps unavailable (e.g., partial cheque collection — C-3c/D-150).
8. Work module by module on a fresh topic branch from updated `main`; one coherent changeset per PR; never touch `main` directly; merge only with the owner's explicit authorization; never rewrite an existing PR.
9. Report honestly: files changed, decisions applied, tests actually executed (with output), tests not executed (with reason), open items, next step. No claim without evidence (project-operating-instructions §1.8).
10. Screen Inventory, register and decision-log updates are made **only** from owning-artifact evidence and only where a gate's exit criteria are met; every status change cites its decision.

## 4. Module order and dependency map

Status key: **Ready** = startable once the global gate (§2) passes; **Blocked** = has at least one open register gate that must be resolved first; **Partial** = startable subset exists, blocked subset listed. UX/Fin/DB/Sec columns give the prerequisite class that dominates the gate.

| # | Module | UX prerequisite | Financial prerequisite | Database prerequisite | Security prerequisite | Open gates at module start | Status |
|---|---|---|---|---|---|---|---|
| 1 | Core foundations: money, Jalali, IDs, DB bootstrap/migrations/idempotency/transactions | — (no new UX) | D-103/D-011/D-014 applied in money layer | Migration/bootstrap framework (0001–0020, chart v2) as the base for all later modules | **D-10**: SQLCipher package verification (key creation/rotation/unavailable-key) — in-module task | C-C residual (G-2) only | **Ready** |
| 2 | App shell: onboarding §9, app launch, bottom navigation, Home, More, settings shell, Assistant surfaces | Visuals approved: onboarding 5 rows + More (D-152), Home (D-151), Assistant 4 rows (D-153), 4 Settings control rows (D-154); assistant technical message contract/persistence + battery/CPU scheduling must be engineered and recorded first | none (read-only shell) | none beyond M1 | App-lock policy **C-11** gates any app-lock UI; notification permission per D-153 bounds | Settings landing/groups visual Draft (C-15); store-profile safe-change row HO=Blocked; SKU custom-text limits Proposed (excluded); **C-11** for app-lock surfaces | **Partial — Ready** (approved surfaces) |
| 3 | Products, categories, pricing | product-list §12 (D-149), product-form D-134, product-details D-135–D-141/D-147/D-148, Package §8/§18.6 | Pricing engine per `product-pricing.md`; safe-parser only | Product/category/attribute/variant schema per approved docs | — | **No remaining C-B owner decision gate for Module 3:** C-4 closed by D-156…D-162; C-5 §7-1/§7-2 closed by D-163/D-164 | **Ready after global gate (§2)** |
| 4 | People and person accounts | Package §9 + §18.7; person-account §2/§4 (composition approved, C-16/D-150); 5 surfaces visual-approved D-151 | Ledger/reconciliation per `person-account-ledger-and-reconciliation.md`; D-110/D-115 restatements | person/account tables per approved schema | — | Contact import/sync/reminders are §5 proposals — Stage 2, excluded | **Ready** |
| 5 | Sales and purchase invoices | `sales-and-purchase-invoices.md` §9; [Module 5 execution handoff](module5-sales-purchase-invoices-handoff.md); approved invoice-list menu D-150/D-151 | D-103/D-014, D-107, D-015/D-105, D-029/D-125, D-045, D-110, D-114/D-123, D-115/D-126, D-166…D-169 | Invoice/stock and purchase/receipt boundaries are resolved by D-167/D-168; WAC and payment acceptance tests remain mandatory | — | PR #28 → PR #38 → PR #29 integration; fresh-main/mapping evidence; Module 5 screen UX readiness; D-168/D-169 regression matrix | **Blocked — decisions recorded; integration and implementation readiness pending** |
| 6 | POS / quick sale | `collapsible-checkout-bar.md`; Package §10 + §18.8; D-116 | D-110 overpayment; **C-3a/C-3b** financial branches of payment-dialogs §9 (C-3c closed: unavailable) | payment/allocation immutability patterns | — | **C-3a**, **C-3b**; POS search/scan visual Draft gated by **D-6** scanner validation + C-15 | **Blocked** |
| 7 | Orders, fulfillment, returns | Package §§4–7, §17; visuals §§18.2–18.5/18.11; owning specs | Orders reserve nothing (§8.1); return caps preserve original-line identity | order/fulfillment/return schema per approved docs | — | Order lifecycle labels are Proposed → render as neutral provisional labels; customer-return disposition-balance support is a domain question → stop & ask owner if encountered | **Ready** |
| 8 | Inventory receipts, transfers, stocktake, corrections | receipt §§5/11, transfer §12, stocktake/corrections docs; warehouse §§10.1–10.2 (D-150) + visuals §§12.1–12.3 (D-151) | Stock invariants (§4.2, §4.7–§4.9); WAC formula per D-117 and receipt trigger per D-168 | **D-8**: receipt §5.5.2 reason codes/audit metadata, §2.1 partial-receipt model, transfer §5.5.1 in-transit ledger representation, §5.5.3–4 permission/idempotency identifiers; **D-11**: warehouse overview metric contract | — | **D-8**, **D-11** | **Blocked** |
| 9 | Payments, cash/bank, cheques | `payment-dialogs.md` §§2–8; `cash-bank-checks-and-reconciliation.md` (12 decisions); person-ledger doc | D-006/007/122/127 cheque lifecycle + policy snapshot; D-114 clearing accounts; C-3a/b branches | card-settlement atomic posting; payment-allocation immutability | — | **C-3a/C-3b** (affected dialogs only); **D-9** (bank-import format) for the bank-reconciliation row; cheque lifecycle and core payment flows otherwise **Ready** | **Partial — Blocked** |
| 10 | Reports | `sales-report.md` (approved); purchase/inventory baselines; D-131 landing + D-151 landing visual; «پایان روز» summary approved (D-150/C-9); D-128 conditional profit | Report figures derived from ledger only (§4.5) | saved-reports shared-infrastructure verification (**D-4**, in-module) | — | **D-3** (debtors historical-balance source) blocks the debtors row only | **Partial — Ready** (sales, purchase, stock, dashboard, «پایان روز») |
| 11 | D-097 simple cash expense | `simple-cash-expense-stage1.md` | **D-5** §10: available-cash definition, balanced D-114 mapping, atomic/idempotent posting, approved categories, D-115 closed-period correction | expense+payment+cash posting atomicity | — | **D-5** (all six sub-gates) | **Blocked** |
| 12 | Backup/restore, app lock, security | `backup-restore-stage1.md`; `app-lock-stage1.md`; security.md | — | backup format/restore path per D-023–D-025 | **D-2** (backup §10: versioned format, Argon2id benchmark, AES-GCM nonce management, validation, temporary-restore environment, atomic replacement, selective-restore conflicts, key-missing behavior); **C-11** (app-lock policy/recovery/masking); **D-10** (shared with M1) | **D-2**, **C-11**, **D-10** | **Blocked** |
| 13 | Peripherals (barcode, receipt printing) | `barcode-and-receipt-device-states-stage1.md`; receipt-preview/print and scan-interaction rows are Visual Draft (D-6 inputs) | — | — | — | **D-6** (device matrix, permissions, ESC/POS models, printer policy, unknown-print-result, scanner flows) | **Blocked** |

**Cross-cutting exit conditions:** D-7 Android device/accessibility QA (Package §18.12) gates the *completion claim* of every Vis=Approved surface — it does not block implementation start but blocks declaring a UI module "done". The C-15 owner round (12 Draft-Vis rows) gates the visual completion of: payment/purchase-payment/general-receipt/installment-receipt/supplier-payment dialogs, price selection, warehouse overview, POS search/scan, bank reconciliation, Settings landing, barcode scan interaction, receipt preview/print.

## 5. Per-module task sheets

Each module task given to the coding agent must repeat this sheet verbatim with the module number filled in. "AC" = acceptance criteria.

### Module 1 — Core foundations (Ready after §2)
- **Objective:** verify and (where needed) complete the money/Jalali/ID/idempotency/transaction core and produce the D-10 SQLCipher verification evidence. No new business features.
- **References:** `lib/core/*` (existing), `database/` (migrations 0001–0020, `bootstrap_service.dart`, `transactional_usecase`, `idempotency_service`), `docs/architecture/`, `SKILL.md`, handoff §4/§5/§7, stages.md implementation gates, `test/sqlcipher_spike_test.dart`.
- **In scope:** baseline test verification (G-2); D-10 package verification — extend the SQLCipher spike to cover key creation, rotation and unavailable-key behavior on Android; document the verified package + behaviors with test evidence; gap tests for §4 invariants not yet covered by the existing suites.
- **Out of scope:** any UI, any business module, schema changes beyond fixing what existing tests require, workflow-file edits (PR #19 owns those), decision-log edits.
- **Mandatory tests:** Python SQLite suite (51/51 baseline); full `flutter test` (54/54 baseline per the 2026-12-03 revalidation record); `flutter format`/`analyze` clean; new D-10 behavior tests; CI green on the PR head and then on updated `main`.
- **AC:** all invariants of handoff §4 have at least one automated test; D-10 exit criteria (register §6) evidenced; no regression in existing suites; report lists every executed and skipped test.

### Module 2 — App shell (Partial — Ready)
- **Objective:** implement the approved shell surfaces: app launch/recovery, onboarding §9 (D-062/D-063, demo path isolated and skippable), bottom navigation (3 fixed + configurable fourth slot), Home per B-1/D-151 (2×2 cards + quick actions + assistant summary + below-fold chart with data-validity guardrails), More per §9/D-152 (no local search; destinations respect product §19 + D-150 clarification), settings shell + search (D-150 C-13) + the four D-154 control groups, Assistant surfaces per D-153 bounds.
- **References:** onboarding-stage1.md §§4/9/10, home-dashboard-stage1.md §§11–12, dashboard-and-navigation.md §7, more-menu-stage1.md §§9–10, settings-stage1.md §§14.10–14.18, smart-assistant-stage1.md §§13–14, DS §6/§9, persian-ui.md, Package §§18.1–18.12.
- **In scope:** engineering design note for assistant message contract/persistence + battery/CPU scheduling **before** assistant logic (D-153 boundary); DS-6 shared states; RTL/Jalali/digit handling via M1 core.
- **Out of scope:** app-lock UI (**C-11** open — render entry points per approved scope only, never fake unlock flows), store-profile safe-change flow (HO=Blocked), SKU custom-text limits (Proposed), settings group details beyond approved controls, any assistant capability beyond the four D-150 message classes, global search/notifications (Stage 2).
- **Mandatory tests:** widget tests for digit normalization, Jalali display, 320 dp layouts of amount-bearing shell screens, dark-mode semantic parity; module-off hiding (SKILL rule 9) for each module-dependent destination; onboarding skip/resume and demo-isolation tests.
- **AC:** every implemented row matches its owning artifact + D-146 tokens; D-7 QA pending recorded as open; no row's inventory status changed without a recorded decision.


### Module 3 — Products, categories and pricing (Ready after global gate)
- **Objective:** implement the approved Stage 1 product domain: product list/form/details, category and tag management, descriptive attributes, optional sellable variants, and the approved three-price/customer-group/quantity-tier pricing behavior. Preserve all previously approved screen compositions and D-146 visual specifications; do not infer new visual approval from C-4/C-5 closure.
- **References (read in full before coding):** `docs/product/design.md` §§10–12 and §20 (only Stage 1 scope); `docs/development/stages.md`; `skills/store-business-rules/SKILL.md` plus `references/calculations.md`, `references/ledger.md`, `references/persian-ui.md`; `docs/decisions/decisions.md` D-103, D-104, D-108, D-134–D-149 and D-156–D-164; `docs/ux/product-list.md`; `docs/ux/product-form.md`; `docs/ux/product-details.md`; `docs/ux/product-pricing.md`; `docs/ux/product-categories-variants-warehouses.md`; `docs/ux/ui-screen-inventory.md` §7.B; this package §§4–6; architecture/database schema and migrations 0001–0020.
- **Approved decisions:** three configurable price levels and precedence/quantity-tier behavior in product-pricing.md; customer groups per D-156; deterministic conflict handling D-157; temporary price recalculation/constant amount D-158/D-159; permissioned invoice override D-160 (invoice integration is only a contract/handoff to Module 5); warning scope D-161; positive price and threshold validation D-162; category migration D-163; typed attribute validation D-164; variants remain optional and inventory is tracked per actual sellable variant as already approved in the owning document.
- **In scope:** product/category/tag/attribute/variant data model and repositories; product list/create/edit/details; three sale prices and their approved methods; customer-group and quantity-tier rule resolution; temporary price lifecycle; warnings; category-move preview and atomic resolution of incompatible attributes; attribute value validation; safe formula parsing only for already-approved formula capabilities; data migration only when required by the approved schema and with backward-safe evidence. Keep money integer Rial, quantity precision per D-104, stock derived from movements, UUID/audit fields and transaction/idempotency patterns.
- **Out of scope:** sales invoice price-selector UI and invoice-level override integration beyond a stable domain/API contract (Module 5); variant selection/scanning inside sales invoices (C-5 §7-4 remains open for Module 5); location-based stock reports/reservation/picking across multiple locations (C-5 §7-5 remains open and is not Stage 1 scope); advanced pricing formulas or new formula variables/operations beyond the approved Stage 1 subset; customer-specific price lists; multi-currency; inventory balance editing; changes to finalized invoices; any Stage 2 feature.
- **Mandatory domain tests before implementation:** exact integer-Rial percentage/formula calculation and D-014 final rounding; price-level precedence; customer group resolution; combined/type/quantity priority; sum quantity across invoice lines and unit conversion to base unit; highest eligible threshold applies to all units; tie/duplicate conflict rejected deterministically; temporary formula recalculation vs fixed temporary amount; end-of-period restoration from snapshot; manual price override authorization/reason/audit; warning visibility/source; zero/negative price rejection; positive, ascending, unique thresholds; category migration compatibility mapping/legacy retention/explicit clear and all-or-none rollback; required text, numeric optional bounds, active unique select options and valid dates; historical attribute values remain intact when definitions/options are disabled or changed.
- **Mandatory UI/DB tests:** product list/form/details states (empty/loading/error/validation/success); 320/360/400 dp RTL and large text; module-off behavior; variants on/off and historical record visibility; persistence/reopen; transaction rollback and duplicate submission; migration from every supported schema baseline; no mutation of finalized documents or derived stock; accessibility and TalkBack coverage per D-7 before claiming visual QA complete.
- **Acceptance criteria:** every in-scope screen matches its owning artifact and approved composition/behavior; all domain tests pass; no binary floating point in money paths; no unsafe eval; no direct stock/balance writes; category migration is atomic and preserves history; all price selection outcomes are deterministic and auditable; all snapshots remain immutable after document finalization; no unapproved C-5 §7-4/§7-5 behavior is introduced; Screen Inventory statuses change only with evidence and explicit approval.
- **Stop boundaries:** if schema conflicts with the approved model, if a formula behavior falls outside the approved subset, if the UI needs a new gesture/screen/price action, if a C-5 remaining item is needed to finish the current work, or if any accounting/tax/stock/document-lifecycle ambiguity appears, stop the affected slice and report options. Do not invent a decision or silently expand Module 3.

### Modules 3–13
Use the dependency-map row of §4 as the gate contract, and the handoff §3 row as the approved-UX basis. Standard sheet template per module:
- **Objective:** implement the module's surfaces exactly within the approved UX basis of the corresponding handoff §3 row.
- **Gates:** resolve the module's C/D IDs (§4) with the owner **before** starting; a gate that closes mid-module unblocks only the specific surfaces the owner's recorded decision covers.
- **In scope / Out of scope:** per the owning artifact and handoff §8 exclusions; nothing beyond it.
- **Mandatory tests:** handoff §7 items 1–4 mapped to the module (pure-Dart calc tests for modules 3/5/6/7/9/10/11 math; DB suites + e2e extensions for 5/6/8/9/11/12; device tests for 12/13; RTL/UI tests for all UI surfaces).
- **AC:** handoff §6 acceptance criteria + module gate (the module's register items resolved; owner's module-level approval recorded); every finalized financial event has balanced double-entry postings and an idempotent, transactional finalize path.

Module-specific reminders that are easy to get wrong:
- **M5:** Use [the dedicated Module 5 handoff](module5-sales-purchase-invoices-handoff.md). D-167 disables Stage 1 sales tax and resolves invoice/fulfillment boundaries; D-168 defines receipt-triggered WAC; D-169 closes C-3a/C-3b. PR #38 contains D-166…D-169 but is stacked on PR #28 and not yet integrated. Run the required WAC/payment regression matrix before implementation. C-5 §7-5 remains outside Stage 1; visual and D-7 QA gates remain separate.
- **M6/M9:** if C-3a/C-3b are unresolved, keep the affected capability unavailable — never fake or pre-fill it; partial cheque collection stays unavailable (C-3c/D-150).
- **M7:** orders reserve nothing; fulfillment and returns cap at remaining eligible/returnable quantities; damaged/pending never auto-enters stock.
- **M8:** invoice finalization never adds stock — only a finalized inventory receipt does; transfers post paired out/in movements in one transaction.
- **M9:** cheque policy snapshot (D-006) is immutable with source/actor/timestamp; default changes affect new cheques only.
- **M10:** never conflate cash flow («پایان روز») with profit; debtors stays unimplemented while D-3 is open.
- **M12:** DB encryption (SQLCipher) and backup encryption (per-file AES-256-GCM + Argon2id) are independent features; unencrypted backup requires a clear warning before file creation (D-113); never reuse nonces; no secrets or personal data in logs.

## 6. Open owner decisions carried inside modules — never invent

| Register ID | Lives in module | Single question (register §5) | Rule until resolved |
|---|---|---|---|
| C-3a | 6, 9 | cash payment exceeding available cashbox: block / allow with confirmation / cap the component | affected payment dialogs stay unimplemented; never default to an option |
| C-3b | 6, 9 | naming + accounting mapping of independent supplier overpayment | same |
| C-5 | 5 only | §7-4 variant select/scan behavior; §7-5 location-report/reservation scope remains outside Stage 1 | §7-4 behavior is closed by D-166 (visual approval remains separate); §7-5 remains outside Stage 1; see [Module 5 handoff](module5-sales-purchase-invoices-handoff.md) |
| C-11 | 2, 12 | app-lock failed-attempt/recovery/masking policy | no app-lock UI is implemented |
| C-12 | 5 | invoice §9 clarifications (tax/statutory scope, correction taxonomy, backdating, discount/tax/rounding and payment edge cases) | Bounded policy batch is closed by D-167; WAC trigger by D-168; cashbox/supplier-overpayment behavior by D-169. Implementation and regression evidence remain required; see [Module 5 handoff](module5-sales-purchase-invoices-handoff.md) |
| C-15 | visual closure of the 12 Draft-Vis rows (§4) | per-family owner disposition | affected surfaces' visual completion claims blocked; logic may proceed only where WF/Beh/AC are approved and the module's other gates are closed |

D-2…D-11 stay open per register §6 until their exit criteria are evidenced; they are attached to their modules in §4 and are resolved by evidence, not by declaration.

## 7. Prepared Module-1 prompt (paste-ready — run only after §2 verification passes)

```
ROLE
You are the implementation agent for oniShop Stage 1, Module 1 (Core foundations),
working in https://github.com/onimeno62/onishop3 under AGENTS.md and
docs/project/project-operating-instructions.md.

PRECONDITIONS — verify first, in order, and include the evidence in your first report:
1. git fetch; confirm main HEAD is newer than fac024d13e057f71c71cd7eaa6a45ef96ae44d0d
   and contains the merged PR #13/#15/#17/#18/#19/#21/#23 content, merged with the owner's
   recorded authorization.
2. Confirm at least one real green CI run on that main HEAD (all four jobs:
   dart-tests, android-compile, android-database-tests, sqlite-schema-tests).
3. Read in full: AGENTS.md; docs/project/project-operating-instructions.md;
   docs/development/stages.md; docs/decisions/decisions.md (through the latest D-ID,
   verifying the progress header); skills/store-business-rules/SKILL.md + references
   (calculations.md, ledger.md, persian-ui.md, security.md);
   docs/project/stage1-implementation-handoff.md;
   docs/ux/stage1-ux06-open-items-register.md;
   docs/project/stage1-execution-package-2026-12-12.md.
4. Confirm D-155 records delegated acceptance of audit v4 and C-15 disposition, then verify the C-A…C-D gate record. If ANY
   check fails: STOP, report what is missing, start nothing.

TASK — Module 1 only:
A. Baseline: on a fresh branch cut from main, run python3 -m unittest discover
   -s database/tests -v, flutter format, flutter analyze, flutter test. Record actual
   outputs. Do not modify tests to make them pass.
B. D-10 (SQLCipher) verification: extend test/sqlcipher_spike_test.dart to evidence
   key creation, key rotation and unavailable-key behavior per D-109/D-112 and
   stages.md's implementation gate. Document the verified package and behaviors.
   Record results; do not enable encryption by default anywhere.
C. Gap tests: for every handoff §4 invariant not already covered by the existing
   suites, add one focused automated test (pure Dart or database layer).
D. Keep business calculations in pure Dart, independent of Flutter.

FORBIDDEN: business modules or UI of any kind; schema changes beyond what new tests
require; edits to decisions.md, the register, the Screen Inventory or any approval
status; workflow-file changes; touching main; merging anything; new financial/
security decisions; implementing any surface whose register gate is open.

TESTS REQUIRED BEFORE DELIVERY: python suite green; full flutter test green;
format/analyze clean; CI green on your PR head. Paste real command outputs.

DELIVERABLES: (1) PR from your topic branch to main with a scope-clean diff;
(2) report: files changed, decisions applied (by ID), tests executed with results,
tests not executed with reasons, D-10 evidence summary, open items, next step.
If a source conflicts or a case is uncovered: stop and ask the owner — one question,
with options and consequences. Never invent a policy.
```

## 8. Delivery and review protocol

- One topic branch + one PR per module phase; the PR description lists decisions applied (IDs), tests run, and CI links; requested reviewer: the owner.
- Review criteria for every PR: scope cleanliness (no unrelated changes), zero edits to approved decisions/statuses, all invariants tested, evidence completeness, honest open-items list.
- A module is "delivered" only when its AC (handoff §6 + §5 sheet) is met, its gates' exit criteria are evidenced, and the module-level owner approval is recorded — then, and only then, the next module starts.
- This package is a planning artifact: any conflict between it and an owner-approved document is resolved in favor of the approved document, and the conflict is reported.


## 12. Module 3 gate and task refresh (2026-12-17)

- **G-1:** verified against current main @ `670cf88d92d63412e11091d53c7dd773941c5389`; required PR content is present.
- **G-2:** verified on that exact main SHA: `sqlite-schema-tests`, `dart-tests`, `android-compile`, `android-database-tests` all succeeded.
- **G-3:** D-155 remains the accepted C-A disposition; no Draft-Vis row was promoted by this refresh.
- **G-4 / Module 3/5:** C-4 is closed by D-156…D-162; C-5 §7-1/§7-2 by D-163/D-164; C-5 §7-4 behavior by D-166. C-5 §7-5 is not added to Stage 1. D-166 does not approve visual UI.
- **G-5:** the documentation branch was cut fresh from the then-current main and each changed artifact was fetched from that branch before update. Before agent execution, the agent must independently re-fetch main, confirm clean working tree, cut a fresh implementation branch, and re-read all references listed in the Module 3 task sheet.
- **Execution status:** task prepared only. No coding agent was started, no application code changed, no implementation PR created, and no merge authorization is granted here.


## 14. Module 5 execution handoff prepared — 2026-12-25

- Added the dedicated [Module 5 — Sales and Purchase Invoices execution handoff](module5-sales-purchase-invoices-handoff.md). It contains scope boundaries, cross-module contracts, live baseline evidence, mandatory gates, approved invariants, execution phases, acceptance criteria, test matrix, stop conditions, and the owner decision batch.
- Module 5 remains **Blocked / Prepared**, not implementation-ready. D-166…D-169 are recorded in PR #38 but not yet integrated; Module 4 PR #28/#29 remains unmerged; the D-168/D-169 regression matrix, module UX readiness and financial mapping evidence remain outstanding.
- Live baseline checked 2026-12-25: `main` @ `a438b6a049bb89a29c760a6d8c1b2e5e76b4dab2`; PR #28 and #29 remain Draft/open. PR #29 head `5f4c7627b140c8021bd51ccea6f7d1ef8bcc171d` has four successful CI jobs, but branch CI does not replace integration into main.
- This is documentation preparation only: no code, schema, migration, business rule, owner decision, merge, or release was changed or authorized.


### 14.1 Module 5 decision update — 2026-12-25

- D-166 closes C-5 §7-4 exact-variant selection and barcode behavior. Visual approval is not inferred; C-5 §7-5 remains outside Stage 1.
- D-167 closes the bounded C-12 invoice policy batch: Stage 1 sales tax disabled; linked reversal/replacement for full invoice correction; D-001/D-115 dates; discount bounds; D-014 rounding; canonical Module 9 payment service; principal-only installments; sales stock through fulfillment/POS immediate handover; purchase stock through receipt.
- D-168 defines WAC: only actual received quantities against a finalized purchase invoice update WAC; receipt-before-invoice finalization is blocked; partial receipts update separately; late landed costs use controlled adjustments.
- D-169 closes C-3a/C-3b: cashbox overdraw blocks the whole payment finalization; supplier excess requires an explicit supplier-advance or independent-overpayment receivable disposition.
- These decisions are synchronized in PR #38, stacked on PR #28's D-165 branch. They are not yet in main. Integration order for this workstream is #28 → #38 → #29, followed by updated-main and CI verification.
- No implementation, visual acceptance, merge or release status is advanced by this documentation update.
