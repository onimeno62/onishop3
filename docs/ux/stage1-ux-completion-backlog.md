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

## 3. Remaining Stage 1 design work

### P0 — App foundation and shared design
- Stage 1 visual direction is now defined by D-133: reference image 5 for the Persian retail dashboard structure and image 6 for the calm, natural visual language. This approves the reference direction only—not exact palette values, typography, radii or final screen visuals.
- Treat the four comparison variants as palette options only, not separate skins. Stage 1 has one shared skin; real multi-skin customization (typography, corner radius, elevation, card/control/icon style and density/spacing) is deferred to a later stage. Current restrained elevation is sufficient; do not add stronger or more numerous shadows.
- Onboarding and first-run screen-by-screen package: intro, store type, optional demo environment, demo deletion confirmation, guided setup, skip/resume and failure/recovery states.
- Home dashboard: final mobile wireframe, metric/alert drill-down destinations, empty/stale/offline states and responsive behavior.
- Shared Design System: color tokens, typography, spacing, surfaces, cards, fields, buttons, navigation, status semantics, dialogs, sheets, empty/error/loading states, RTL and accessibility rules.
- Main navigation and More: finish exact Stage 1 destination visibility and final component states; preserve D-131/D-132.

### P1 — Remaining screen-level operational UX
- Products: reconcile existing product list/form/details/pricing/category/variant specifications into one-to-one screen inventory; complete only missing wireframes, state coverage and acceptance criteria.
- Inventory: complete connected screen flows for opening stock, receipt, transfer, stocktake and correction using existing domain rules; include partial receipt, in-transit, discrepancy, damaged/inspection and safe correction states.
- POS and sales: connect existing checkout/payment patterns to product search/scan, cart, discounts, mixed settlement, finalization, receipt and return; cover duplicate submission, interrupted payment and final-document states.
- Purchasing: connect order, invoice, physical receipt, supplier return and payment allocation screens; preserve separation of order, invoice and physical stock receipt.
- People and finance: complete list/form/detail screen packages for persons, cashboxes, banks, cheques and reconciliation only where absent from the inventory.

### P2 — Supporting and reporting UX
- Settings: complete the exact Stage 1 control inventory and screen states; keep backup operation out of Settings.
- Backup Center: complete create/history/validate/restore/result flows and dependency/error states; security and restore-engine dependencies must remain explicit.
- App lock: complete setup/unlock/timeout/recovery/privacy-cover states subject to the security policy.
- Smart Assistant: complete list/detail/history/preferences states, source provenance, insufficient-data and duplicate-alert behavior; rules-first, offline and read-only.
- Reports: finish landing and navigation/drill-down integration; preserve approved report definitions. Resolve debtors-report aging basis before marking ready.
- Simple cash expense: only the D-097 fully-paid-from-cashbox Stage 1 path.
- Barcode/receipt peripherals: finish visual states and fallback/retry behavior; real hardware validation remains a separate implementation validation item.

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

1. Reconcile the inventory and this backlog; fix stale status labels and links.
2. Complete onboarding + dashboard + shared Design System + More/Settings.
3. Complete product and inventory screen gaps without reopening their domain rules.
4. Complete POS/sales/purchase connected flows using existing approved patterns.
5. Complete people/finance/report/supporting screens.
6. Run one-to-one inventory reconciliation and D-130 audit.
7. Resolve blockers, obtain owner approval, then prepare the coding-agent handoff package.

**Efficiency rule:** Work in coherent screen packages. Do not stop for confirmation on already-approved behavior. Ask the owner only when a genuine unresolved product decision materially blocks the next screen or conflicts with an existing approval.

## 7. Progress log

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
