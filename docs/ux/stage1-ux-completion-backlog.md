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

### 3.1 Owner decisions genuinely required

| ID | Exact source | Required disposition | Why it remains open | Owner |
|---|---|---|---|---|
| UX-01 | `docs/ux/product-list.md` §11.4; `docs/product/design.md` §12; D-142 | Decide whether to approve the one structural amendment that adds the already-required fixed invoice-summary bar to the D-142 wireframe. | The product requirement exists, but the approved wireframe does not contain it; D-142 explicitly reserves this amendment for separate owner approval. | Product owner |
| UX-02 | `docs/ux/debtors-report-stage1.md` §2 and §10; `docs/product/design.md` §18 | Decide the debt-age basis (invoice date or due date) and how installments are aged. | Without this, age buckets and overdue labels cannot be defined reliably. Do not show definitive overdue days before the decision. | Product owner |

No other owner approval is requested by this backlog unless a new, source-backed conflict is discovered.

### 3.2 UX coordinator deliverables — no reopening of approved compositions

| ID | Exact source | Exact closure output | Dependency / handoff effect |
|---|---|---|---|
| UX-03 | `docs/ux/product-list.md` §11.4 | Complete the listed details: default sort/direction/tie-break; filter behavior after category changes; multi-select entry/exit; multi-add quantity and invalid-item handling; bulk-operation atomic/partial contract; bulk-price base/levels/rounding/history; Excel preview/error/recovery; collapse threshold/scroll retention; narrow-screen text behavior; explicit variant/serial selection route. Keep D-142/D-143-approved structure and behavior unchanged. | Some bulk-operation and pricing details must be checked against their domain references; do not invent financial rules. |
| UX-04 | `docs/ux/product-details.md` §§20.3–20.5 | Resolve the exact overflow-history destination; specify movement/history date filters and pagination; specify paired-transfer presentation under a single-warehouse filter; complete only the enumerated section-specific states and acceptance scenarios. | Blocks handoff only for the affected interactions/states; D-135–D-141 compositions remain approved and closed. |
| UX-05 | `docs/ux/design-system-stage1.md` and D-133 | Prepare one visual review package for exact light/dark tokens, Persian typography, contrast, restrained elevation and shared component states, then submit it for owner review. | Shared visual foundation; no new skin or multi-skin selector. |
| UX-06 | `docs/ux/ui-screen-inventory.md`, `docs/ux/README.md`, and each linked screen artifact | Perform a one-to-one reconciliation: for every in-scope screen, record the actual requirement, UX spec, wireframe, behavior/states, visual status, acceptance evidence and handoff status. Correct stale rows from the source artifact; do not infer completion from a module document or infer incompleteness from an old baseline label. | Required before the D-130 audit. This is an inventory verification task, not a request to redesign every screen. |
| UX-07 | `docs/ux/stage1-end-to-end-workflow-map.md` §10–11 and owning domain references | **Closed for reconciliation.** All seven prior questions are classified in the flow map: invoice/order cardinality and POS handover are resolved by approved UX; receipt-without-purchase is restricted to guided opening inventory; peripheral compatibility and ledger/atomicity are engineering/QA dependencies; the source-precedence rule is already established. Only debtor aging remains an owner decision under UX-02. | No separate cross-module decision backlog remains. The connected wireframes themselves are still tracked per screen in UX-06. |

### 3.3 Mandatory gate — run after the design package is genuinely ready

| ID | Exact source | Required output | Gate |
|---|---|---|---|
| UX-08 | D-130; `docs/ux/pre-implementation-design-audit.md` §§2–8 | Independent, read-only Stage 1 audit with evidence, installed/used skills, Blocker/Major/Minor classification, exact source references, limitations, and Go / Conditional Go / No-Go result. | The coding agent may not start main implementation until all Blockers are resolved/dispositioned and the owner explicitly approves the final audit report. |

### 3.4 Not UX backlog items — track separately

- **Implementation readiness/dependencies:** `docs/development/stages.md` §Implementation gates and the relevant specialist references. These include financial event mappings, closed-period corrections, cheque lifecycle tests, SQLCipher/backup-encryption validation, and hardware compatibility. They are implementation/domain gates, not reasons to mark already-approved UX screens incomplete.
- **Implementation work:** existing Flutter/database foundations, remaining application flows, domain use cases, production backup/restore, and Android validation. These are post-handoff engineering tasks and must not be counted as unfinished UX.
- **Repository/CI hygiene:** PR checks and branch integration are tracked separately below. CI failures do not create new product requirements.

### 3.5 Approval lock — closed scopes

The owner-approved scopes D-131 through D-143 are closed for the scope recorded in each decision. In particular, D-142 structural wireframe and D-143 behavior for Product List are approved; D-135 through D-141 approved Product Details compositions remain approved. Their open, explicitly enumerated details above do not reopen their approved scope. No re-approval is requested for the same decision or composition.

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

1. Complete UX-01 and UX-02 only when the corresponding owner decision is needed; do not block unrelated work on them.
2. Close UX-03 and UX-04 strictly within their cited source scope.
3. Prepare the single shared visual review package (UX-05); preserve D-133 and do not create additional skins.
4. Continue the one-to-one screen inventory reconciliation (UX-06). Cross-module question reconciliation (UX-07) is closed; only its connected screen paths remain in UX-06.
5. Run the D-130 audit (UX-08) only when its entry criteria are met.
6. Present the audit result and any genuine Blocker/Major dispositions to the owner. No main implementation handoff before explicit approval.
7. Keep implementation tasks and CI/repository hygiene outside the UX completion denominator.

**Anti-loop rule:** a closed item stays closed. Reopen it only when new evidence identifies a regression, contradiction, or a previously undiscovered requirement in an authoritative source. A generic wish for more polish is not sufficient.

## 7. Verified progress and repository state

- **Owner-approved and closed:** D-131 through D-143, within each decision's explicit scope. These approvals are not outstanding work.
- **Product List:** D-142 structural wireframe and D-143 behavior/state/acceptance package are approved. Only the exact items in `product-list.md` §11.4 remain; the invoice-summary bar amendment requires separate owner approval under D-142.
- **Product Details:** D-135 through D-141 approved the page frame and seven section compositions. Only the enumerated details in `product-details.md` §§20.3–20.5 remain; approved compositions are not being redesigned.
- **Cross-module workflow reconciliation:** UX-07 is closed. Six of the seven prior questions were resolved or reclassified to existing engineering/QA dependencies; debtor aging remains the one owner decision under UX-02. See `stage1-end-to-end-workflow-map.md` §10.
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
- **Current UX blockers:** the two owner decisions in §3.1; bounded UX deliverables UX-03 through UX-06; then the D-130 audit. No implementation handoff is authorized yet.
- **Repository snapshot checked 2026-11-20:** PR #10 and PR #12 remain open against `main`; PR #13 remains open and stacked on PR #10's branch. No merge was performed. The latest comparison confirmed that PR #13 is ahead of its base with zero commits missing from the base branch.
- **Latest CI snapshot checked 2026-11-20 on PR #13 head `c93f3b070d23cfdd51257b7d55cadded9cc7d4eb`:** `dart-tests` failed (workflow run `44755104213`, job `136352641661`); `sqlite-schema-tests` failed (workflow run `44755104389`, job `136352643532`); `android-compile` (job `136352660578`) and `android-database-tests` (job `136352660702`) were skipped. Raw GitHub Actions job payloads show both failed jobs had `runner_id: 0`, empty `runner_name`, `steps: []`, and completed about one second after creation; no runner was assigned and no test command executed.
- **Isolation evidence:** temporary PR #14 (closed without merge; its branch reset to `main`) ran a bare `echo` job with no checkout/tests on both `ubuntu-latest` and `ubuntu-24.04`. Both failed with `runner_id: 0`, empty runner name and zero steps; logs returned `404 BlobNotFound` and no artifacts were created. Therefore the reported CI failure is a hosted-runner assignment/startup failure, not a Dart/SQLite assertion failure or PR #13 documentation regression. Temporary workflow instrumentation was not retained in PR #13; its two workflow files were restored byte-for-byte from `main`.
- GitHub Status showed **All Systems Operational** and no incidents reported on 2026-11-20 (<https://www.githubstatus.com/>). The repository is private; GitHub documents that private-repository hosted-runner usage draws on the owner account's included compute allowance and may be billed after that allowance (<https://docs.github.com/en/billing/concepts/product-billing/github-actions>). Account/repository-level cause is not exposed through the available API. Owner-side checks remain: Actions usage/billing and spending limit, then repository Settings → Actions → General / runner availability. No source-code or test changes were made to bypass the issue; local tests were not run. A rerun of both failed workflow runs was triggered on 2026-11-24 (attempt 2). Both again terminated before runner assignment: `dart-tests` job `138351405784` and `sqlite-schema-tests` job `138351418615` had empty steps and no downloadable logs (`404 BlobNotFound`). The hosted-runner assignment failure therefore persists; the actual Dart/SQLite tests remain unexecuted.
- **Runner isolation check:** a temporary diagnostic PR (#14, now closed without merge) ran bare `echo` jobs with no checkout, dependencies, or tests on both `ubuntu-latest` and `ubuntu-24.04`; both jobs failed before any step was exposed. The Actions API returned empty step lists, `404 BlobNotFound` for logs, and no artifacts. This shows the failure is not isolated to Dart/SQLite tests or the PR #13 documentation diff. GitHub Status on 2026-11-20 showed Actions Operational and no incidents reported that day (<https://www.githubstatus.com/>). The evidence is consistent with a repository/account-level hosted-runner execution/permission/quota issue, but the exact cause is not visible through the available API. No source-code or test changes were made to mask the failure; local tests were not run.
- **No local test run or merge is claimed.** CI/repository issues are separate from UX completion and do not reopen approved product decisions.
- **Progress percentage:** intentionally not reported. UX-06 has not yet established a verified denominator across every in-scope screen.
