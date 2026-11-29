# Stage 1 UX Completion Backlog — Fast Track

**Status:** Working execution baseline; derived from the existing approved decisions and UX inventory. This document does not create or reopen product decisions.
**Purpose:** Finish only missing screen-level UX/UI work, prevent duplicate design discussions, and prepare the Stage 1 package for the D-130 audit and agent handoff.

## 1. Non-negotiable working rules

1. Approved decisions and approved UX patterns are source constraints. Do not ask the owner to approve them again or redesign them.
2. Existing domain specifications remain authoritative for business behavior. UX work may expose gaps but must not silently change domain rules.
3. Distinguish four states: approved behavior, documented but incomplete UX, missing screen-level design, and implementation dependency.
4. Do not create another wireframe for a screen whose structural design is already approved. Complete only missing states, connections, visual treatment, or acceptance criteria.
5. Do not add Stage 2 features to Stage 1.
6. Update the screen inventory as each package is completed. Do not mark a screen approved without explicit owner approval.
7. No main implementation handoff before the D-130 audit and owner approval.

## 1.1 Approval lock and anti-loop rule

The following status rules are mandatory for every subsequent pass:

1. An owner-approved decision, wireframe, behavior package, or visual composition is **closed for its approved scope**. It is not a remaining task and must not be presented with a low completion percentage.
2. Approval is not requested again for the same scope. The approved artifact is reused as a constraint in downstream work.
3. A remaining item may be listed only when the owning source document identifies a concrete gap, dependency, contradiction, or acceptance check. Every item must link to that source and state exactly what output closes it.
4. “Exceptional states”, “responsive refinement”, “consistency”, and “acceptance coverage” are not open-ended invitations to redesign. They are limited to the states and constraints already required by the approved product scope and the owning UX/domain documents. Do not invent additional states or features.
5. A verification task is not a new product decision. If it passes, mark it complete and do not reopen it unless new evidence demonstrates a regression or contradiction.
6. When an approved scope is reused successfully by another screen, record reuse/traceability; do not copy the same work into another backlog item.
7. If no concrete blocker or required artifact is missing, mark the area **Ready / Closed**, not “in progress”.

## 2. Do not redesign / reopen

Reuse the existing specifications and decisions for:
- Sales, purchase, and inventory report business rules; the six approved sales overview metrics and D-129 date bases.
- Person account ledger, cash/bank/check rules, payment allocation, cheque lifecycle and reconciliation rules.
- Sales/purchase orders, fulfillment/receipts, returns, inventory corrections, stocktake, internal transfers and their audit history.
- Simple-store inventory model: system «موجودی فروشگاه» by default; separate warehouses/locations optional; hierarchical locations and traceable two-sided internal transfers.
- Weighted-average cost direction and the existing inventory/domain foundations.
- Smart input, collapsible checkout bar, D-131 Settings/Reports landing IA approval, D-132 More/Backup Center/Assistant direction.
- Stage boundaries and D-097 simple cash expense limitation.

These may receive screen-level completion where the inventory says incomplete, but their approved rules must not be reconsidered.

## 3. Evidence-based remaining work register

This register replaces broad module-level estimates. It lists only gaps explicitly present in an owning source. It is not a license to expand scope.

### 3.1 Owner decisions — resolved under delegated authority

| ID | Source | Disposition | Record |
|---|---|---|---|
| UX-01 | `docs/ux/product-list.md` §10.4; `docs/product/design.md` §12; D-142 | Add the fixed active-invoice summary bar above bottom navigation; show item count and authoritative draft total; tap opens that draft; hide when no active draft. | D-144 |
| UX-02 | `docs/ux/debtors-report-stage1.md` §§2, 7–10; `docs/product/design.md` §18 | Age by due date; age each installment separately; only unpaid remainder enters the overdue bucket; undated obligations remain unclassified. | D-145 |

The owner explicitly delegated these decisions to the assistant on 2026-11-24. The log records delegated decisions, not direct prior owner approval.

### 3.2 UX coordinator deliverables — no reopening of approved compositions

| ID | Exact source | Exact closure output | Dependency / handoff effect |
|---|---|---|---|
| UX-03 | `docs/ux/product-list.md` §§10–11 | **Closed:** sort defaults, invalid category-chip behavior, multi-select, multi-add, atomic bulk operations, manual-only bulk price change, Excel preview/recovery, scroll thresholds, responsive text and explicit variant/serial selection are specified. | D-147; approved D-142/D-143 structure and behavior preserved. |
| UX-04 | `docs/ux/product-details.md` §§20.3–20.5 | **Interaction decisions closed:** one history destination, Jalali date range, 50-row incremental loading, paired-transfer metadata under single-warehouse filter. Existing §20.3–20.5 acceptance coverage retained. | D-148; D-135–D-141 compositions remain approved and closed. |
| UX-05 | `docs/ux/design-system-stage1.md` and D-133 | **Shared system approved:** exact light/dark palette, Vazirmatn/fallback, type hierarchy, spacing, shape, touch-target and restrained elevation tokens. Per-screen application and device verification remain in UX-06. | D-146; one skin, Light/Dark/System only. |
| UX-06 | `docs/ux/ui-screen-inventory.md`, `docs/ux/README.md`, and each linked screen artifact | Perform a one-to-one reconciliation: for every in-scope screen, record the actual requirement, UX spec, wireframe, behavior/states, visual status, acceptance evidence and handoff status. Correct stale rows from the source artifact; do not infer completion from a module document or infer incompleteness from an old baseline label. | Required before the D-130 audit. This is an inventory verification task, not a request to redesign every screen. |
| UX-07 | `docs/ux/stage1-end-to-end-workflow-map.md` §10–11 and owning domain references | **Closed for reconciliation.** All seven prior questions are classified in the flow map: invoice/order cardinality and POS handover are resolved by approved UX; receipt-without-purchase is restricted to guided opening inventory; peripheral compatibility and ledger/atomicity are engineering/QA dependencies; the source-precedence rule is already established. Debtor aging is now resolved under D-145. | No separate cross-module decision backlog remains. The connected wireframes themselves are still tracked per screen in UX-06. |

### 3.3 Mandatory gate — run after the design package is genuinely ready

| ID | Exact source | Required output | Gate |
|---|---|---|---|
| UX-08 | D-130; `docs/ux/pre-implementation-design-audit.md` §§2–8 | Independent, read-only Stage 1 audit with evidence, installed/used skills, Blocker/Major/Minor classification, exact source references, limitations, and Go / Conditional Go / No-Go result. | The coding agent may not start main implementation until all Blockers are resolved/dispositioned and the owner explicitly approves the final audit report. |

### 3.4 Not UX backlog items — track separately

- **Implementation readiness/dependencies:** `docs/development/stages.md` §Implementation gates and the relevant specialist references. These include financial event mappings, closed-period corrections, cheque lifecycle tests, SQLCipher/backup-encryption validation, and hardware compatibility. They are implementation/domain gates, not reasons to mark already-approved UX screens incomplete.
- **Implementation work:** existing Flutter/database foundations, remaining application flows, domain use cases, production backup/restore, and Android validation. These are post-handoff engineering tasks and must not be counted as unfinished UX.
- **Repository/CI hygiene:** PR checks and branch integration are tracked separately below. CI failures do not create new product requirements.

### 3.5 Approval lock — closed scopes

The approved scopes D-131 through D-148 are closed for the scope recorded in each decision. In particular, D-142 structural wireframe and D-143 behavior for Product List are approved; D-135 through D-141 approved Product Details compositions remain approved. Their open, explicitly enumerated details above do not reopen their approved scope. No re-approval is requested for the same decision or composition.

## 4. Explicit Stage 1 exclusions

Do not design or hand off as Stage 1:
- Multi-store, multi-user, cloud synchronization, web/Windows clients.
- Full expenses, unpaid/partial/recurring expenses and expense analytics.
- Independent full Profit & Loss report.
- Advanced pricing formulas.
- PSP reconciliation and live POS integration.
- Local LLM dependency for the assistant.
- Product financial tab and product-level interactive charts where Stage 2 scope says excluded.
- Global search or a standalone notifications inbox unless an approved scope decision adds them.

## 5. Definition of done for each screen

A screen is complete only when:
- Stage and requirement are identified and do not conflict with approved decisions.
- Structural wireframe is present and explicitly approved where required.
- Normal, empty, loading, validation, failure, offline/stale, permission/disabled, duplicate and recovery states are covered as applicable.
- Navigation in/out and source-record drill-down are explicit.
- RTL, Jalali date, Persian/Latin digits, Rial display, keyboard/focus, accessibility and small-screen constraints are addressed where applicable.
- Acceptance criteria and test scenarios are traceable.
- Visual design follows the approved shared Design System.
- Owner approval is recorded; otherwise it remains Draft/Review.

## 6. Execution order

1. UX-01/02 are closed by D-144/D-145; UX-03/04 by D-147/D-148; shared UX-05 tokens by D-146. Do not reopen them.
2. Complete only the remaining source-backed screen composition, behavior-to-screen mapping, per-screen visual application, owner-review traceability and acceptance status in UX-06.
3. UX-07 cross-module question reconciliation is closed; connected screen paths remain in UX-06.
4. Run the D-130 audit only after its entry criteria are actually met; the audit is read-only and must report evidence/limitations.
5. Present the audit result to the owner. Main implementation remains blocked until all Blockers are resolved/dispositioned and the owner explicitly approves the report.
6. Keep technical implementation dependencies and CI/repository hygiene separate from UX completion.

**Anti-loop rule:** a closed item stays closed. Reopen it only when new evidence identifies a regression, contradiction, or a previously undiscovered requirement in an authoritative source. A generic wish for more polish is not sufficient.

## 7. Verified progress and repository state

- **Approved and closed:** D-131 through D-148, within each decision's explicit scope; D-144–D-148 were recorded under the owner's explicit decision delegation on 2026-11-24. These approvals are not outstanding work.
- **Product List:** D-142/D-143 remain approved; D-144 adds the required invoice-summary bar; D-147 closes the exact interaction details in §11.4. No product-list open item remains in UX-03.
- **Product Details:** D-135–D-141 compositions remain closed; D-148 resolves the §20.4 interaction choices. Screen-level state/visual application and acceptance verification remain tracked in UX-06.
- **Cross-module workflow reconciliation:** UX-07 is closed. Debtor aging is resolved by D-145; remaining engineering/QA dependencies are not new UX decisions. See `stage1-end-to-end-workflow-map.md` §10.
- **Screen inventory (2026-11-16 pass):** reconciled the end-to-end workflow matrix against owning UX artifacts and corrected 22 workflow rows plus 61 screen-row status descriptions across app shell/navigation, products, inventory, POS/invoices, orders/fulfillment/returns, payment/account contexts, reports, backup/security, settings and peripherals. Approved UX patterns and lifecycle decisions remain closed.
- **Screen inventory (2026-11-20 pass — warehouse surfaces):** checked the warehouse-related rows against `warehouse-details.md`, `product-inventory-entry-points.md`, and `inventory-receipt-and-warehouse-transfer.md`. Removed the standalone warehouse list/create/edit screen from the Stage 1 missing-work list because full warehouse-management navigation and warehouse-list UX are explicitly out of scope in `product-inventory-entry-points.md` §10; replaced it with the already-specified embedded warehouse-context selection. Corrected the exact remaining gaps for warehouse overview metrics/overflow actions, inventory row density/advanced filters, location-tree expand/search/node presentation, and internal-location transfer field order/confirmation/error presentation. Approved warehouse context, lifecycle and stock-integrity rules remain closed.
- **Screen inventory (2026-11-20 pass — supplemental workflow index):** reconciled §6.2 paths against the owning specs after the screen-family pass. Updated only existing workflows whose summaries overstated missing UX or omitted exact source-listed blockers: customer receipt, supplier payment, cash/bank, reports, D-097 expense, backup/restore, app protection and peripherals. Approved rules and Stage boundaries remain unchanged; no new workflow or feature was added.
- **Screen inventory (2026-11-20 pass — minimal expense/peripherals):** reconciled D-097 simple cash expense and scanner/receipt-printer rows against their complete owning specifications. Replaced broad follow-ups with the exact §10 financial dependencies for the single Stage 1 cash-expense flow and the exact §9 device/content/protocol validation items; preserved the Stage 2 full-expense exclusion and the no-live-POS/PSP boundary.
- **Screen inventory (2026-11-20 pass — reports/backup/settings):** reconciled report landing and backup/restore/settings rows against their owning UX specs. Removed duplicated report-view design work already specified by the sales/purchase/inventory reports; retained only the report-landing questions explicitly listed in §8. Clarified that backup/restore flows already have wireframes and failure-state/acceptance coverage, while owner review and the exact §10 engineering/security gates remain. Replaced the broad Settings follow-up with the seven bounded items explicitly listed in `settings-stage1.md` §13; no new setting or module was introduced.
- **Screen inventory (2026-11-20 pass — people/accounts/payments):** reconciled person list/form/account-tab rows against `person-account.md` §§2–9 and `person-account-ledger-and-reconciliation.md` §§2–10; reconciled receipt/installment/supplier-payment rows against `payment-dialogs.md` §§2–10. Corrected the distinction between approved ledger rules and the proposed account-page wireframe, removed stale D-110/D-115 review tasks where later decisions already govern, and kept only the three explicit payment-dialog questions scoped to their relevant surfaces. Contact sync/reminders remain proposals; no new product scope was added.
- **Screen inventory (2026-11-20 pass — orders/fulfillment/returns):** reconciled sales/purchase order, fulfillment/history and supplier/customer return rows against their owning UX specifications. Corrected stale wording: field-level forms, lifecycle, validation, exceptional states and acceptance criteria are already documented; the remaining UX-06 work is limited to screen compositions/wireframes, visual mapping and source/history navigation. Approved quantity, stock, immutability and financial-separation rules remain closed.
- **Screen inventory (2026-11-20 pass — sales/purchase invoices):** reconciled invoice list/create/detail rows against `sales-and-purchase-invoices.md` §§2–9. Recorded the approved §9 decisions as authoritative where they resolve legacy questions in §2; kept only the screen-level editor/list/detail composition and route mapping plus the explicit statutory/financial-domain clarifications open. No invoice, tax or payment rule was changed.
- **Screen inventory (2026-11-20 pass — categories/tags/attributes):** reconciled the combined management row against `product-categories-variants-warehouses.md` §§1–7. Clarified that the source approves domain rules but does not approve management-screen compositions; retained only the six source-listed unresolved areas and did not add product requirements or reopen approved category/tag/attribute/variant rules.
- **Screen inventory (2026-11-20 pass — closeout status):** the current family-by-family reconciliation now covers app launch, warehouse, categories/tags/attributes, products, sales/purchase invoices, orders/fulfillment/returns, people/accounts/payments, reports, backup/restore, settings, D-097 expense, peripherals and the §6.2 supplemental workflow index. UX-06 remains Partial because several rows still have source-listed screen-composition/owner-review/visual gaps or technical handoff dependencies; those remain explicitly bounded in the inventory rather than being marked complete from the existence of a domain spec.
- **Current UX status (2026-11-24):** the delegated decisions D-144–D-148 and UX-03/UX-04 are closed; shared Design System tokens under UX-05 are approved. UX-06 remains the only open UX-coordinator deliverable. UX-01/UX-02 are also closed by D-144/D-145. UX-07 reconciliation is closed. The next gate is D-130, not another owner-decision round.
- **Repository snapshot checked 2026-11-24:** PR #13 is open against `main` with head branch `docs/ux-product-inventory-continuation`; PR #10 and PR #12 are closed as superseded. The current compare reports 368 commits ahead and 1 behind (the `main` reference-image commit); GitHub reports the PR mergeable. No rebase or merge was performed.
- **Latest CI snapshot checked 2026-11-20 on PR #13 head `c93f3b070d23cfdd51257b7d55cadded9cc7d4eb`:** `dart-tests` failed (workflow run `44755104213`, job `136352641661`); `sqlite-schema-tests` failed (workflow run `44755104389`, job `136352643532`); `android-compile` (job `136352660578`) and `android-database-tests` (job `136352660702`) were skipped. Raw GitHub Actions job payloads show both failed jobs had `runner_id: 0`, empty `runner_name`, `steps: []`, and completed about one second after creation; no runner was assigned and no test command executed.
- **Isolation evidence:** temporary PR #14 (closed without merge; its branch reset to `main`) ran a bare `echo` job with no checkout/tests on both `ubuntu-latest` and `ubuntu-24.04`. Both failed with `runner_id: 0`, empty runner name and zero steps; logs returned `404 BlobNotFound` and no artifacts were created. Therefore the reported CI failure is a hosted-runner assignment/startup failure, not a Dart/SQLite assertion failure or PR #13 documentation regression. Temporary workflow instrumentation was not retained in PR #13; its two workflow files were restored byte-for-byte from `main`.
- GitHub Status showed **All Systems Operational** and no incidents reported on 2026-11-20 (<https://www.githubstatus.com/>). The repository is private; GitHub documents that private-repository hosted-runner usage draws on the owner account's included compute allowance and may be billed after that allowance (<https://docs.github.com/en/billing/concepts/product-billing/github-actions>). Account/repository-level cause is not exposed through the available API. Owner-side checks remain: Actions usage/billing and spending limit, then repository Settings → Actions → General / runner availability. No source-code or test changes were made to bypass the issue; local tests were not run. A rerun of both failed workflow runs was triggered on 2026-11-24 (attempt 2). Both again terminated before runner assignment: `dart-tests` job `138351405784` and `sqlite-schema-tests` job `138351418615` had empty steps and no downloadable logs (`404 BlobNotFound`). The hosted-runner assignment failure therefore persists; the actual Dart/SQLite tests remain unexecuted.
- **Runner isolation check:** a temporary diagnostic PR (#14, now closed without merge) ran bare `echo` jobs with no checkout, dependencies, or tests on both `ubuntu-latest` and `ubuntu-24.04`; both jobs failed before any step was exposed. The Actions API returned empty step lists, `404 BlobNotFound` for logs, and no artifacts. This shows the failure is not isolated to Dart/SQLite tests or the PR #13 documentation diff. GitHub Status on 2026-11-20 showed Actions Operational and no incidents reported that day (<https://www.githubstatus.com/>). The evidence is consistent with a repository/account-level hosted-runner execution/permission/quota issue, but the exact cause is not visible through the available API. No source-code or test changes were made to mask the failure; local tests were not run.
- **No local test run or merge is claimed.** CI/repository issues are separate from UX completion and do not reopen approved product decisions.
- **Progress percentage:** intentionally not reported. UX-06 has not yet established a verified denominator across every in-scope screen.


- **Delegated decisions (2026-11-24):** D-144–D-148 close the two prior owner-decision items, Product List §11.4, Product Details §20.4, and the shared Stage 1 Design System token review. The decisions preserve the previously approved structures, behaviors, domain rules and Stage boundaries.
- **UX-06 execution pass (2026-11-25, chat.z.ai agent):** performed the one-to-one reconciliation against the owning artifacts read on this branch. Outputs: (1) [Stage 1 UX-06 Screen Compositions](stage1-ux06-screen-compositions.md) — new Draft screen-level structural wireframes, behavior/state mappings, and D-146 visual application for exactly the source-listed missing compositions: sales/purchase invoice list/editor/details, sales/purchase order list/create/details, sales fulfillment form + partial/history, customer sales return and supplier return compositions, category/tag/attribute/variant management surfaces, people list and person form, the connected POS quick-sale flow mapping, inventory receipt form, and inter-warehouse transfer dispatch/destination-receipt/discrepancy screens; (2) `ui-screen-inventory.md` §7 — a per-row, per-dimension register (§1 vocabulary) covering 96 screen rows with evidence references and the remaining gap of each row; (3) this §7 update. All previously approved decisions, compositions and behaviors are preserved; no new product decision, feature, screen family or Stage 2 scope was introduced; every source-listed unresolved dependency stays explicit (see the Package §14 open register).
- **UX-06 status after the 2026-11-25 pass:** the reconciliation register is in place and the designable source-backed gaps for the touched families are drafted; UX-06 output is now a complete, evidence-backed register whose remaining work is **owner review/approval of the new Draft package** plus the explicitly bounded owner-decision and engineering/security items (warehouse §10, more-menu §8, settings §13, home §8, reports-landing §8, pricing §7, categories §7, assistant scope, debtors balance source, backup §10, app-lock policy, D-097 §10 gates, peripherals §9). Per backlog rule 6, no row is Approved or Ready without a recorded owner approval, so UX-06 is **Draft-complete, pending owner review** — the D-130 audit has been executed against this state and its report is at `docs/development/reports/2026-11-25-stage1-d130-pre-implementation-design-audit.md`; the audit recommendation (Conditional Go) and its bounded conditions must be reviewed by the owner together with the Draft package.
- **UX-06 delegated review pass (2026-11-25, chat.z.ai agent):** applied the owner-delegated outcomes for the original 22 package surfaces; the per-surface matrix, the changes applied, and the preserved open items are recorded in `stage1-ux06-screen-compositions.md` §16. Corrections made: invoice list/detail status model split into document-status and payment-status dimensions with bounded overdue display (applying invoices spec §6; the owning spec §3 wording was aligned in the same pass), draft-vs-final invoice numbering stated per D-029/D-125, the Stage 1 tax row aligned with the approved optional general tax setting of design §9/§20.2 while statutory/VAT fields remain unapproved per invoices §9.6, purchase-cost allocation and no-double-counting boundary restated (D-015/D-105), customer-return historical-cost valuation bullet added (D-003/D-004), and all Stage 1 reservation wording removed from the order and supplier-return surfaces (orders §8.1). The six categories §7 items and the three payment-dialogs §9 cases stay open; no new decision ID was required because every outcome applies already-approved rules. The `persian-ui.md` navigation section was aligned with the approved five-slot model (audit m-1), and `docs/decisions/README.md` records the pending one-line correction of the decisions.md progress header (still names D-143 while the log records through D-148; verified 2026-11-25). The purchase-order inventory row's `Pkg §4` label was corrected: the package drafts the sales order only. Purchase-order list/create/details were subsequently drafted as three additional surfaces in Package §17; the original §16 delegated review matrix remains limited to its 22 surfaces. Structural wireframes and behavior/state mappings for all 25 UX-06 surfaces are now owner-approved (2026-11-25); per-screen visual application and the bounded owner-decision items remain open; CI was not run and no tests were executed.
- **UX-06 purchase-order composition addendum (2026-11-25):** Package §17 contains list/create/details compositions derived from `purchase-and-sales-orders.md` §§1–3, 5–7. The three lifecycle status labels remain explicitly Proposed in the owning specification and are not approved. No stock, payable, invoice, tax, or payment behavior was added.
- **Owner approval of UX-06 structure and behavior (2026-11-25):** the owner explicitly approved the structural wireframes and behavior/state mappings for all 25 package surfaces (§§2–12 and §17). `ui-screen-inventory.md` §7 now records WF=Approved and Beh=Approved for the 20 corresponding inventory rows; Vis remains Draft. This is not visual UI approval or implementation readiness.
- **Visual UI first pass (2026-11-25):** Package §2.6 now contains the first screen-specific visual draft for the sales-invoice list, using D-146 tokens in Light/Dark/System and covering RTL, status separation, dates, amounts, empty/loading/error/offline states and 320/360/400 dp behavior. The row-action presentation trigger remains open rather than inventing a gesture or menu. Owner visual review is pending.
- **Current handoff status:** no main implementation handoff is authorized by this backlog. Main implementation remains blocked until: (1) the owner completes the remaining UX-06 review — page-by-page visual application of the Package and the bounded open items (the original 22-surface disposition review is recorded in Package §16; structure/behavior for all 25 surfaces was owner-approved on 2026-11-25); (2) the owner explicitly approves the D-130 audit report; (3) all Blockers (none recorded by the audit) and project-wide Major findings are resolved or explicitly dispositioned; (4) PR #13 is merged into `main` with the owner's explicit merge authorization.
- **CI status (checked 2026-11-25 on head `2f79adf8ad6a046c765a60854544d6d583ac07c6`):** workflow runs `45488304401` (Dart database layer) and `45488304410` (SQLite database verification) both concluded `failure`; jobs `138779509179` (`dart-tests`) and `138779508750` (`sqlite-schema-tests`) again show `runner_id: 0`, zero steps, and ~1–2 s runtimes; `android-compile`/`android-database-tests` skipped. The documented hosted-runner assignment/startup failure therefore persists on the current head; no test command was executed and no assertion failure is claimed. CI remains unverifiable through available permissions beyond this evidence; owner-side Actions/billing checks remain necessary. No tests were run locally; no merge was performed.


## 8. Agent handoff — chat.z.ai staged completion

**Task status:** Ready to assign to `chat.z.ai` as a staged repository task. The first assignment is UX documentation completion only. This is not authorization for main application implementation.

### Objective
Prepare oniShop for safe Stage 1 implementation by completing the remaining UX-06 reconciliation in `ui-screen-inventory.md` and its owning UX artifacts, then perform the mandatory read-only D-130 audit. Main application implementation is a later, separately gated phase; it must not start merely because this handoff exists.

### Required inputs
- `AGENTS.md` and this project's `docs/project/project-operating-instructions.md` (read both in full before work)
- `docs/product/design.md`, `docs/development/stages.md`
- `skills/store-business-rules/SKILL.md` and only the matching references for each affected domain
- `docs/decisions/decisions.md` through D-148
- `docs/ux/design-workflow.md`, `docs/ux/design-system-stage1.md`, `docs/ux/ui-screen-inventory.md`
- The exact owning UX/domain artifacts linked in each incomplete Inventory row

### Phase A — UX-06 design completion (only initial executable scope)
- Work only on rows in the Stage 1 Screen Inventory whose owning artifact explicitly records a missing structural composition/wireframe, behavior-to-screen mapping, visual application, required state coverage, acceptance traceability, or owner-review status.
- Complete Wireframe → Behavior → Visual UI in that order for each affected screen, preserving every approved composition and decision.
- Apply D-146 tokens; do not create a second skin or a theme selector.
- Keep all screen-specific status dimensions separate. Do not mark a screen Approved or Implementation-ready without the required evidence and approval record.
- For source-listed unresolved product/financial/legal or engineering dependencies, document the exact blocker and its owner/reference. Do not invent a policy or silently close it.
- Update the Screen Inventory and this backlog only as the corresponding owning artifact is actually completed.

### Explicit exclusions for Phase A
- No application code, database schema, migrations, tests, dependency installation, or production configuration.
- No new features, Stage 2 scope, new screen families, or new product/financial decisions.
- No reopening D-131 through D-148 or any earlier approved decision.
- No changes to existing domain lifecycle, accounting, stock, payment, security, or backup invariants.

### Acceptance for Phase A
- Every in-scope inventory row has a correct source reference and an evidence-backed status for requirement, UX spec, wireframe, behavior/states, visual UI, acceptance criteria, and handoff.
- Every created/updated screen artifact follows the approved three-stage workflow and references its owning domain rules.
- All previously approved decisions and compositions remain intact.
- Every unresolved source-listed dependency remains explicit and is not disguised as a completed UX screen.
- A final diff/status report identifies files, exact screen rows closed, remaining blockers, and verification not performed.

### Phase B — D-130 audit (after Phase A only)
After UX-06 is genuinely complete, stop and perform the read-only D-130 audit using `pre-implementation-design-audit.md`. Include the skill inventory actually available/used in the `chat.z.ai` environment. Do not edit product decisions or UX documents to hide audit findings. Deliver the full report and stop for owner review.

### Phase C — main implementation (not authorized by this handoff)
Do not start coding the main application until all of the following are true: (1) Phase A is complete with evidence; (2) Phase B produces Go or Conditional Go with no unresolved project-wide Blocker and all Major findings resolved or explicitly bounded to later modules; (3) the owner explicitly approves the audit report; (4) PR #13 documentation has been integrated into the current `main` through the owner's explicit merge authorization. Then create a fresh implementation branch from the updated `main` and execute only the approved Stage 1 scope. Keep each module behind its own approved UX/UI gate and resolve its listed engineering dependencies before implementation.

### Required reporting back to owner
At the end of each phase, report: repository/branch/SHA; exact files changed; screen rows completed and still open; decision IDs preserved; unresolved product/financial/security/technical dependencies; audit findings and evidence; commands/tests actually run and their raw outcomes; CI status. Never report a skipped/unexecuted test as passed. Do not merge, close PRs, alter repository settings, or modify branch protection without explicit authorization.

## 9. Repository and CI snapshot — 2026-11-25

- Repository: `onimeno62/onishop3`; default branch: `main`; current PR: #13, open, non-draft, unmerged.
- Current documentation branch: `docs/ux-product-inventory-continuation`. At the last compare before this backlog snapshot refresh, the branch was 394 commits ahead and 1 commit behind main; PR metadata reported mergeable=true. The single behind commit is the already documented reference-image commit. No rebase, merge, or main update was performed.
- Visual-stage commits added after head `c0f41eb`: `8f3b4bd` adds the first sales-invoice-list visual draft and `aefc271` records owner approval of structure/behavior for all 25 UX-06 surfaces in the screen inventory. The current head before this snapshot refresh is `90699149fdfdcb3a62ace686ee1980356973a3f8`.
- Latest PR-triggered CI runs observed on head `90699149fdfdcb3a62ace686ee1980356973a3f8`: SQLite workflow `45575740566` and Dart workflow `45575740588` both concluded `failure`. Jobs `139073110260` (`sqlite-schema-tests`) and `139073110408` (`dart-tests`) returned empty step lists; Android compile/database jobs `139073124991` and `139073125592` were skipped. No test execution or assertion failure is evidenced. The precise latest runner failure cause is not exposed by the connector.
- No local tests were run; the changes are documentation-only. No green CI or successful test execution is claimed. PR #13 remains open and unmerged; Phase C remains unauthorized.

- **CI snapshot refreshed 2026-11-25 on head `886b5f85658e5522656753f666e65ef150983a38` (post visual-approval pass):** check-runs report `dart-tests` failure (workflow run `45594104425`, Dart database layer) and `sqlite-schema-tests` failure (workflow run `45594104442`, SQLite database verification), both with `runner_id: 0`, zero step lists, and ~1 s runtimes (started 10:20:53Z, completed 10:20:54Z); `android-compile`/`android-database-tests` skipped. This is the same documented hosted-runner assignment/startup failure pattern; no test command executed and no assertion failure is evidenced. The repository also remains without a verified green test run.


- **Visual UI continuation (2026-11-25):** the owner approved the sales-invoice list visual direction with «خوبه ادامه بده» (Package §2.6). This approval is bounded to the list's D-146 visual direction/representative RTL treatment; the exact trigger/presentation of its three row quick actions remains open, so the inventory visual status stays Draft until that detail is settled. The next page, sales-invoice draft editor, now has a screen-specific Light/Dark/System visual draft in Package §2.7 derived from the owner-approved §2.2 wireframe and §2.4 behavior. No payment controls or unresolved tax/discount/backdating rules were invented. Owner visual review of the editor is pending; no implementation readiness is implied.


- **Repository/CI refresh after the visual continuation (2026-11-25):** PR #13 remains open, non-draft, and unmerged. The branch head at this refresh is 212e6128e1e875e47fd6956d878b2c4705ce0dd3; compare against main reports 400 commits ahead and 1 behind, mergeable=true. Current PR-triggered runs for this head: SQLite workflow 45586214385 and Dart workflow 45586214427 both concluded failure; corresponding jobs 139108361963 and 139108362690 returned no step details, and Android compile/database jobs 139108381312 and 139108380444 were skipped. No test execution or assertion failure can be established from these payloads. No local tests were run. This is a documentation-only change; no application code, tests, migrations, or workflows were changed. No rebase, merge, or main update was performed.


- **UX-06 visual coverage pass (2026-11-25):** completed Draft visual applications for all remaining owner-approved UX-06 surfaces in `stage1-ux06-screen-compositions.md` §18.1–§18.11: purchase invoices, sales orders, fulfillment/history, customer returns, supplier returns, category/tag/attribute/variant management, people list/form, connected POS, inventory receipt, inter-warehouse transfer dispatch/receipt/discrepancy, and purchase orders. Existing §2.6 sales-invoice list direction approval, §2.7 sales-invoice editor Draft and §2.8 finalized invoice-details Draft were preserved. The 25 structural/behavior surfaces now have visual specifications, but only the §2.6 list direction has owner visual approval; all other Visual UI statuses remain Draft pending owner review. Open items in §14 and Proposed lifecycle labels were not resolved or visually represented as approved. No implementation handoff or Phase C authorization is implied.

- **Sales invoice details visual completion (2026-11-25):** added Package §2.8 for the finalized, immutable invoice-detail page, including separate document/payment states, historical line snapshots, linked payment/fulfillment/return/correction records and distinct approved actions. It remains Draft pending owner visual review; correction taxonomy and the §2.6 list quick-action trigger remain open.

- **Owner visual approval (2026-11-25):** the owner approved the visual specifications in UX-06 Package §§2.7–2.8 and §§18.1–18.11. The matching 16 Screen Inventory rows now record Vis=Approved. The previously approved §2.6 list direction remains approved, but its quick-action trigger remains open and its row is not marked visually complete. §18.12 Android rendering/accessibility verification remains outstanding; Proposed lifecycle labels and all domain/engineering open items remain unchanged. This is visual-specification approval only, not implementation handoff or Phase C authorization.

- **Product List visual draft (2026-11-25):** added `product-list.md` §12, applying the approved D-146 system to the already-approved D-142/D-143/D-144/D-147 structure and behavior. Visual status remains Draft pending owner review. No product, stock, pricing, or invoice rule changed.
- **Reconciliation close-out pass (2026-11-25, chat.z.ai agent):** verified the §7 register counts by script (94 rows; Vis = 16 Approved / 55 Draft / 23 Missing; 34 rows whose only remaining gap is owner visual review) and corrected the stale §7.I tallies (previously 96/38/5). Fixed the two rows whose evidence text contradicted their owner-approved Vis column (Category/tag/attribute management; Sales invoice details), clarified that the Transfer dispatch/destination-receipt row stays Vis=Draft pending owner review while the 16-row visual approval list is preserved unchanged, and updated Package §18 intro, §15(3) and the §16 counting note to record the owner's §§2.7–2.8 and §§18.1–18.11 visual approval. Preserved all 22 §16 dispositions, the 25-surface structural/behavior approval, and every open item. The Android small-screen/RTL/accessibility/rendering requirements are specified per §18.12, D-146 and `persian-ui.md`; actual device rendering QA remains outstanding and is not claimed as done. The historical D-130 audit report is preserved unchanged; a new dated audit refresh and the implementation handoff package were added (`docs/development/reports/2026-11-25-stage1-d130-pre-implementation-design-audit-v2.md`, `docs/project/stage1-implementation-handoff.md`).


## ۱۰. Visual application continuation — 2026-11-25

A D-146 visual-application pass added screen-specific Draft specifications to the owning artifacts for **32 of the 34** inventory rows whose requirement/spec/wireframe/behavior/acceptance dimensions are complete and whose Visual UI dimension was Draft. The two intentionally unclosed rows are Product List and Sales Invoice List: each retains an unresolved row quick-action presentation trigger, so no gesture, menu, or trigger was invented.

The 32 drafted rows cover: main bottom navigation; product quick-add/create/edit and seven Product Details areas; warehouse-context entry points; transfer dispatch/destination receipt; stocktake create/count/review; inventory correction; current-stock/movement/alert reports; POS cart and checkout summary/action bar; four sales-report views; purchase receipt from invoice; purchase-report views; cash/bank and cheque views; financial-dashboard drill-down; and D-097 simple cash expense.

All new visual applications use D-146 tokens and preserve the owning wireframes, behavior, approved decisions and business invariants. Every new page-specific specification remains **Draft pending owner visual review**. No Screen Inventory Visual status was advanced to Approved; no implementation-ready status was created. The D-097 expense remains implementation-blocked by §10 financial/engineering gates. The 23 rows with Visual UI=Missing and rows with incomplete upstream UX remain outside this visual-only pass.

No new decision ID was created. No product code, schema, migration, test, CI workflow, or production configuration was changed. No local tests were run. See docs/development/reports/2026-11-25-ux06-visual-application-continuation.md for the file-by-file record and validation boundary.


- **UX-06 onboarding composition pass (2026-11-25):** added screen-level structural wireframes and behavior mappings for the five onboarding inventory rows in onboarding-stage1.md §9, covering launch/recovery, intro carousel, optional demo selection/creation, demo deletion preview/confirmation, Guided Setup steps, summary and Home resume card. The pass is derived from Product design §27 and D-062/D-063; it creates no new decision or feature. WF/Beh remain Draft pending owner review, Visual UI remains Missing, and no implementation readiness is implied. Demo-data isolation, spreadsheet import, app-lock security and safe post-setup profile changes remain explicit domain/engineering dependencies. No code or tests changed.


## ۱۱. Visual Batch 0 + Batch 1 reconciliation — 2026-11-25 (chat.z.ai agent)

Visual-design-only pass on isolated branch `docs/stage1-visual-application` (cut from PR #13 head `2e3f929d`; no PR #13 modification, no merge, no code). Batch 0 produced `docs/ux/stage1-visual-eligibility-manifest.md`: all 94 §7 rows classified by script (16 visual-approved / 32 D-146-drafted / 2 unresolved quick-action trigger / 21 draft with partial upstream / 23 visual-missing with incomplete or blocked upstream); zero new screens were eligible beyond the 32 already drafted by the owner's continuation pass, so no new visual specification was invented. Batch 1 reconciled the 32 existing D-146 drafts against the inventory: owning-artifact link audit passed (every cited section exists), section-numbering audit found only pre-existing stylistic top-level sub-numbering (§5.5/§6.1/§11.5, unchanged), and the 32 drafts were verified for D-146 token use, shared component/state conventions, RTL/LTR isolation, 320dp rules, Light/Dark/System coverage, 48dp targets and explicit owner-review boundaries with no invented triggers or sample data. Corrections made: 16 stale §2-table statements that still described owner-approved visuals as Draft were aligned with the §7 register and the 2026-11-25 approval record (incl. the purchase-invoice editor row now correctly citing Package §18.1 instead of §2.7/§2.8, and the purchase-receipt-from-invoice row no longer claiming the composition is unapproved); the pricing-row citation «§7 open rules» was clarified to the 7-item open-rules list (the document has no numbered §7). D-146 verification evidence added to `design-system-stage1.md` §2.3: measured token pairs pass in dark mode; light `textSecondary` on `surfaceSecondary` = 4.33:1 and dark text on `accent` fill = 4.47:1 are recorded for owner/component review; no token value changed. No Screen Inventory Visual status was advanced; no approval was claimed; no decision ID was created. No Flutter/Android rendering was available, so no screenshots exist and none are claimed. See `docs/development/reports/2026-11-25-stage1-visual-batch0-batch1-reconciliation.md`.

## 12. Owner approval and visual-stage close-out — 2026-11-26

- D-149 records the owner's group approval of all 32 Class B D-146 visual drafts plus Product List §12. The Screen Inventory records 33 corresponding rows as Vis=Approved; the remaining visual/trigger-only row is Sales Invoice List.
- Product List uses only its existing D-143 separate 48dp cart action; no new gesture is introduced. Sales Invoice List remains open because its already-approved §2.1 row actions (receipt, return, correction) still lack an approved presentation trigger. No action is added or removed by this close-out.
- The two measured contrast findings are dispositioned without changing D-146 tokens: use textPrimary on light surfaceSecondary for normal text; do not place normal-size text on dark Accent-filled surfaces.
- **Batch 0 + Batch 1 visual application is closed for the approved scope.** Batch 2 is not started: the remaining manifest classes have incomplete upstream UX, owner-bounded decisions or explicit domain/security/engineering blockers. Onboarding §9 still requires owner review; payment-dialogs §9, pricing open rules, warehouse-details §10, more-menu §8, settings §13, home §8, reports-landing §8, assistant §8, backup/app-lock/debtors/D-097 gates remain as previously recorded.
- Android rendering/accessibility QA (including TalkBack, font scaling, 320/360/400dp and older devices) remains unperformed. D-130 must not be run as a substitute for missing UX approval; the main implementation handoff remains blocked until the audit entry criteria and owner approval are satisfied.
- No code, schema, migration, tests, CI workflow or production configuration changed. No merge or implementation authorization is implied.

- **Final-head CI refresh (2026-11-26):** on the visual branch's final recorded head before this note, `0b5206af6b73cac4f1129becc06f85c16ee713cc`, `dart-tests` and `sqlite-schema-tests` failed with empty step lists; `android-compile` and `android-database-tests` were skipped. Failed-job log retrieval returned 404 `BlobNotFound`; no test command/assertion failure is evidenced. No green CI or local test execution is claimed. The PR remains documentation-only.

## 13. UX-06 open-items register and reconciliation pass — 2026-11-27 (Issue #16 Phase 1)

- Branch `docs/stage1-ux06-closeout` cut from PR #15 head `5341f70b294edc7c3f01cab64f49e3c29c510cd4`; PR #13/#15 untouched, no merge, documentation only.
- **New unified register:** [stage1-ux06-open-items-register.md](stage1-ux06-open-items-register.md) records every currently open UX-06 item with exactly one disposition: **8 A** (closed by already-approved sources with citations: settings module list A-1, home secondary indicators/trend A-2/A-3 by design §13, saved-reports capability A-4 by design §18, history-deletion policy A-5 by SKILL rule 4 + owning rules, internal-move history A-6 by approved warehouse rules, debtors aging A-7 by D-145, cheque classification A-8 by D-006/D-007), **5 B** (completed this pass as Drafts in owning artifacts), **16 C** (owner decisions with options/consequences/suggestion/one precise question each), **11 D** (engineering/security/QA dependencies with gates and exit criteria). No item was closed to raise a progress percentage; no decision ID was created.
- **B-work completed (Draft, pending owner review C-15):** home-dashboard-stage1.md §11 (2×2 metric grid per DS §8.1, quick-action density, secondary today-cards row per design §13, trend chart below the fold); settings-stage1.md §14 (group-detail wireframes composing only approved controls, module matrix per A-1, Proposed SKU block limits, safe post-setup profile-change flow); warehouse-details.md §10.1–§10.2 (approved-core-only filters/density, tree presentation, transfer-form field order/confirmation copy/error presentation on the approved §9.1); more-menu-stage1.md §9 (derived Stage 1 destination list — nothing invented beyond approved scope; C-7/C-8 remain owner decisions); reports-landing-stage1.md §9 (documented route-integration verification; device tests remain D-7).
- **Inventory reconciliation:** §7 rows re-verified row-by-row; out-of-vocabulary dimension values normalized to the closest honest §1 value with no approval advanced (8 WF "Partial"/"Complete"/"Proposed" → Draft; 10 Beh "Draft" → Complete-as-drafted or Partial per row evidence); rows whose items were B-drafted moved Spec/Beh/AC to Complete-as-drafted (Home, 8 Settings rows, 3 warehouse rows); warehouse-overview stays Partial (D-11/C-6 genuinely open). **Vis totals unchanged: 49 Approved / 22 Draft / 23 Missing of 94; 0 Implementation-ready; 6 Blocked.**
- **Locks honored:** onboarding §9 untouched (C-1); Sales Invoice List trigger untouched (C-2); no financial/security/architecture policy invented (C-3/C-11); infra-dependent items recorded as dependencies only (D-3/D-4/D-8/D-9/D-11). The D-130 v2 report of 2026-11-25 is preserved verbatim; a new read-only refresh was produced as `docs/development/reports/2026-11-27-stage1-d130-pre-implementation-design-audit-v3.md`.
- No code, schema, migration, test, CI workflow or production configuration changed; no local test was run; no merge was performed. Main implementation remains blocked pending owner review of the register/B-drafts (C-15), the D-130 refresh, one real green CI run (D-1), and the explicit merge authorization.


## 14. D-150 owner-delegated close-out update — 2026-11-29

- Canonical decision D-150 and its source reconciliation are recorded in `docs/decisions/decisions.md`.
- Four B-drafts (Home, warehouse presentation, More destinations, report route verification) are approved within their scopes. Settings B-3 is partially approved; proposed SKU limits and safe profile migration remain open.
- Closed by D-150 / approved sources: onboarding WF/Beh review, Sales Invoice List action trigger, partial cheque collection deferral, warehouse overflow exclusion, reconciled More destinations, offline-help boundary, end-of-day report composition, bounded Assistant scope/settings, Settings search per product design §20, person-account §4 composition. The 22 Visual-Draft rows remain open for review.
- Remaining C items: C-3a/b, C-4, C-5, C-11, C-12, and C-15 (visual review). Remaining D dependencies are unchanged. Visual totals remain 49/22/23; zero Implementation-ready rows.
- The D-130 v3 report remains a read-only audit artifact; its Conditional Go conditions are not waived. CI is not green and implementation/merge remain unauthorized.


## 14. Batch 2 visual review close-out — 2026-11-29

The 22 remaining Draft-Vis rows have been reviewed one-to-one in [Stage 1 Visual Application — Batch 2 Review](stage1-visual-application-batch2.md). Seventeen rows received a bounded D-146 visual application in their owning specialist artifact; five remain held for incomplete upstream behavior or data/financial decisions. All 22 remain Vis=Draft pending owner review. The inventory totals remain 49 Approved / 22 Draft / 23 Missing; no Implementation-ready row is created. D-7 QA, D-1 CI, remaining owner decisions and D-130 owner approval are still separate gates.


## 15. D-151 visual-review disposition — 2026-11-29

Delegated visual review approved 11 of the 17 Batch 2 applications: Home, Warehouse inventory/tree/internal transfer, Sales Invoice List, all five Person Account surfaces, and Reports landing. Six other visual applications remain Draft because their full visual treatment depends on unresolved payment, bank-import or hardware details; five rows remain held before visual application. Current Vis totals are 60 Approved / 11 Draft / 23 Missing. D-7 QA and the D-130/CI gates remain open.


## 16. D-152 onboarding and More visual close-out — 2026-11-29

The five onboarding inventory surfaces and the More/grouped-destinations landing now have D-146 visual specifications approved under delegated D-152. This closes their Visual UI dimension only. Demo-data isolation/deletion, import internals, app-lock, profile migration, backup security and D-7 QA remain separate. Current Vis totals: 66 Approved / 11 Draft / 17 Missing; zero Implementation-ready rows.


## 17. D-153 Assistant UX close-out — 2026-11-29

The four Assistant inventory rows now have approved Stage 1 scope, WF/Beh and D-146 visual specifications under D-153. The implementation contract remains local, rule-based and read-only. Battery/CPU scheduling, message persistence/technical contract, and D-7 QA remain open. Current Vis totals: 70 Approved / 11 Draft / 13 Missing; zero Implementation-ready.


## 18. D-154 Settings visual close-out — 2026-11-29

Regional display, optional module toggles, navigation/Home customization and Theme/appearance are approved under D-154, using only existing product-approved controls and D-146 tokens. Settings landing/groups has a landing-only visual Draft; detailed group wireframes remain partial under B-3. SKU limits, profile migration, app lock and backup security remain open. Current Vis totals: 74 Approved / 12 Draft / 8 Missing.


## 19. Eight Visual-Missing rows triaged — 2026-11-29

All eight remaining Visual=Missing rows were checked one-by-one and recorded in [stage1-visual-missing-triage.md](stage1-visual-missing-triage.md). They remain Missing because of D-2 backup security, C-5 SKU limits, Stage 1 scope exclusion, D-3 historical debtor balance, C-11 app-lock security or B-3 profile-migration safety. No visual status was advanced without a complete upstream contract. Current totals remain 74/12/8; zero Implementation-ready.
