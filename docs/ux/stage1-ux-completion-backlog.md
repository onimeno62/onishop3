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
| UX-07 | `docs/ux/stage1-end-to-end-workflow-map.md` §10–11 and owning domain references | Reconcile only the seven explicitly listed cross-module questions against the canonical domain decisions; record each as resolved by an existing decision, an implementation dependency, or a genuine owner question. Do not turn the flow map into a new product specification. | Required to establish traceability and prevent conflicting screen flows. |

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
4. Reconcile the screen inventory and workflow traceability (UX-06/UX-07) from actual artifacts.
5. Run the D-130 audit (UX-08) only when its entry criteria are met.
6. Present the audit result and any genuine Blocker/Major dispositions to the owner. No main implementation handoff before explicit approval.
7. Keep implementation tasks and CI/repository hygiene outside the UX completion denominator.

**Anti-loop rule:** a closed item stays closed. Reopen it only when new evidence identifies a regression, contradiction, or a previously undiscovered requirement in an authoritative source. A generic wish for more polish is not sufficient.

## 7. Verified progress and repository state

- **Owner-approved and closed:** D-131 through D-143, within each decision's explicit scope. These approvals are not outstanding work.
- **Product List:** D-142 structural wireframe and D-143 behavior/state/acceptance package are approved. The invoice-summary bar discrepancy and the exact items in §11.4 remain the only listed follow-ups for this screen.
- **Product Details:** D-135 through D-141 approved the page frame and seven section compositions. Only the specific details in `product-details.md` §§20.3–20.5 remain; the approved compositions are not being redesigned.
- **Current UX blockers:** the two owner decisions in §3.1; the bounded UX deliverables in §3.2; then the D-130 audit. The screen inventory still needs a genuine one-to-one reconciliation before an overall readiness claim is defensible.
- **Repository snapshot checked 2026-11-16:** PR #10 is open against `main`; PR #12 is open against `main`; PR #13 is open against PR #10's branch. No PR was merged. PR #13 head is `37374a2a3057f2eabe54c753595c185fa2fd2c5d`; the anti-loop rule is present in this backlog.
- **CI evidence:** the current PR #13 head has failing `dart-tests` and `sqlite-schema-tests`; `android-compile` and `android-database-tests` were skipped. The same two workflow families also failed on the PR #10 base commit. This does not establish that the documentation PR caused the failures. Workflow logs could not be retrieved in this pass, so root cause remains unverified.
- **No local test run or merge is claimed.** These CI/repository items are separate from UX completion and do not reopen approved product decisions.
- **Progress percentage:** intentionally not reported. The one-to-one inventory reconciliation has not yet established a reliable denominator.



- **Dashboard visual pass:** created `home-dashboard-visual-review.md` with an RTL phone wireframe, responsive rules (320/360/400 dp), metric/alert/quick-action/assistant specifications, state coverage, and explicit corrections to the first generated mockup. Expanded `design-system-stage1.md` with concrete shared component specifications and semantic token roles. Both remain drafts pending owner review; no exact palette, typography, or layout measurement was silently approved.

- **Completed in this pass:** first-run/onboarding structural UX draft created at `onboarding-stage1.md`; Home dashboard structural hierarchy and state map created at `home-dashboard-stage1.md`; shared Design System foundation proposed at `design-system-stage1.md`; inventory rows and UX index updated.
- **Visual direction follow-up (D-133):** owner selected reference images 5 and 6 as the Stage 1 visual direction. The four comparison variants are palette variations only, not separate skins. One primary skin is in scope for Stage 1; true multi-skin customization is deferred. Current restrained elevation is sufficient. Exact color tokens, typography and component measurements remain open for visual review.
- **More menu follow-up:** `more-menu-stage1.md` now specifies search, empty, disabled-destination, offline, small-screen, RTL row interaction and return-state behavior. Exact Stage 1 destination list and offline help content remain open.
- **Settings/Assistant follow-up:** `settings-stage1.md` now records the selected olive/cream direction as a previewable candidate, including apply/cancel and safe fallback behavior. `smart-assistant-stage1.md` now drafts message lifecycle, provenance, duplicate suppression, stale-source and supported-question behavior; the exact rule catalog and technical message contract still require domain/technical validation.
- **Consistency fix:** `docs/development/stages.md` aligned with D-132: Stage 1 contains only a limited, lightweight, offline rules-based assistant foundation; advanced/real AI remains future-stage scope. Exact Stage 1 capabilities still require UX approval.
- **Product Details consistency pass (2026-11-14):** reconciled the page-level status with D-135–D-141, separated the seven composition approvals from remaining state/responsive work, and documented cross-section navigation, read-only boundaries, source-document traceability, authoritative-data constraints, open overflow/history and transfer-filter details, and acceptance scenarios in product-details.md. The Product Details screen is not yet implementation-ready; product list/form/category management and the broader inventory package remain separate work.
- **Product list and inventory consistency pass (2026-11-14):** added a Draft structural wireframe, behavior outline, state matrix and acceptance criteria to `product-list.md`, preserving approved list interactions and leaving row metrics/fields, advanced filters and sorting open. Reconciled receipt/transfer wording with approved Stage 1 domain lifecycles. Product form's D-134 approval and pending visual proposal were preserved.
- **Product list wireframe approval and source alignment (D-142, 2026-11-15):** owner approved the structural wireframe in section 10 of `product-list.md`. Cross-check against approved product design §12 showed that summary metrics, row fields, filters, sorting, invoice-summary bar and bulk actions are already product requirements, not open product decisions. The fixed invoice-summary bar is missing from the approved wireframe and requires owner approval before the structural amendment. D-116 supersedes the older insufficient-stock continuation text: Stage 1 must block negative stock.
- **Product list Behavior approval (D-143, 2026-11-15):** owner approved section 11 of `product-list.md`, including core behavior, exceptional-state matrix and acceptance criteria. The explicitly listed items in section 11.4 remain open for UX completion or separate owner decisions; they are not silently resolved by this approval. The fixed invoice-summary strip remains a product requirement but adding it to the D-142-approved wireframe still requires separate owner approval. Visual UI has not started.
- **Still pending:** exact light/dark color tokens and Persian typography review; final component/radius/spacing/elevation validation; More/Settings/Assistant detailed screen coverage; operational screen packages; one-to-one inventory reconciliation; unresolved product/domain questions; D-130 audit and explicit owner approval.
