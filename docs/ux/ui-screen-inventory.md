# Stage 1 UI Screen Inventory — Baseline

**Status:** Working screen register; historical status labels are not proof of current incompleteness or completion. Reconcile each row against its owning artifact before handoff. Owner-approved scopes remain closed.  
**Platform:** Android-first, mobile-first, Persian RTL  
**Source of truth:** Product design, development stages, approved decisions, and linked UX artifacts  
**Purpose:** Track one-to-one screen coverage and evidence before the D-130 pre-implementation audit. Do not reopen approved decisions or compositions.

**Execution baseline:** Use [Stage 1 UX Completion Backlog](stage1-ux-completion-backlog.md) to prioritize only missing design work. Existing approved decisions and domain UX specifications must not be reopened. This inventory remains the screen-level status register; the backlog does not replace it.

**Visual baseline (D-133):** Stage 1 uses one shared primary skin guided by reference images 5 and 6 in `docs/` on `main` (image 5 for the Persian retail dashboard composition; image 6 for the calm, natural visual language). The four comparison variants are palette variations, not separate skins. Exact color tokens, typography and component measurements remain provisional until owner review. Current restrained elevation is sufficient. Real multi-skin customization is deferred to a later stage.

## 1. Status vocabulary

Each individual screen—not merely each module—must eventually receive these independent status values:

| Dimension | Allowed status |
|---|---|
| Product requirement | Approved / Proposed / Open / Out of scope |
| UX specification | Missing / Partial / Complete |
| Structural wireframe | Missing / Draft / Approved |
| Behavior and states | Missing / Partial / Complete / Approved |
| Visual UI | Missing / Draft / Review / Approved |
| Acceptance criteria | Missing / Partial / Complete |
| Implementation handoff | Not ready / Ready / Blocked |

Do not infer an approved wireframe or final UI from the existence of a UX document. A screen is implementation-ready only when all required dimensions are complete and approved.

## 2. Stage 1 screen families

The following is the initial scope map derived from the current Stage 1 definition and UX documents. It is a coverage baseline, not a claim that every listed screen has already been designed.

### A. App shell, onboarding, and home

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| App launch / initial loading and recovery | Product design; architecture | Screen-level UX/UI inventory required |
| Intro / onboarding pages | onboarding-stage1.md; Product design §27; D-062/D-063 | Structural screen flow drafted; visual UI and owner review pending |
| Optional demo environment selection and confirmation | onboarding-stage1.md; Product design §27 | Structural flow and confirmation states drafted; visual UI and owner review pending |
| Demo data deletion preview and confirmation | onboarding-stage1.md; Product design §27 | Scope preview, dependency block and recovery states drafted; visual UI and owner review pending |
| Guided store setup wizard | onboarding-stage1.md; Product design §27 | Step sequence, skip/resume and core states drafted; visual UI and owner review pending |
| Home dashboard | home-dashboard-stage1.md; dashboard-and-navigation.md; financial-dashboard-and-reports.md | Structural hierarchy and state map drafted; final visual layout and owner review pending |
| Smart assistant card / alerts | dashboard-and-navigation.md | Behavior principles defined; screen states and final UI to verify |
| Main bottom navigation | dashboard-and-navigation.md | Navigation rule approved; final visual component/UI to verify |
| More / grouped destinations | more-menu-stage1.md; dashboard-and-navigation.md; D-132 | IA direction approved; interaction/state matrix drafted; exact Stage 1 destination list and owner review remain open |
| More — Backup Center entry and destination | backup-restore-stage1.md; more-menu-stage1.md; D-132 | Independent destination approved; restore UX and safety dependencies remain Draft/Blocked |
| More — Smart Assistant destination | smart-assistant-stage1.md; dashboard-and-navigation.md; D-132 | Independent destination approved; entry placement fixed; capability list and detailed interaction Draft |
| Smart Assistant — dedicated page | smart-assistant-stage1.md; D-132 | Local modular architecture approved; exact Stage 1 capability scope and screen states Draft |
| Settings — Smart Assistant controls | settings-stage1.md; smart-assistant-stage1.md; D-132 | Settings placement approved; control matrix and detailed UI Draft |
| Settings — SKU custom text-block builder | product-form.md; settings-stage1.md; D-132 | Custom text blocks with bounded limits approved; exact numerical limits remain open |
| Global search and notifications, if included in Stage 1 | Product design and decisions | Stage boundary and screen design to verify |

### B. Products and pricing

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Product list | product-list.md; D-142; D-143 | Structural wireframe and Behavior/state/acceptance package are approved. Only the explicit §11.4 follow-ups remain; invoice-summary bar amendment requires separate owner approval under D-142. Visual UI is a separate status and must not reopen the approved structure/behavior. |
| Product quick-add | product-form.md §§1, 9; product-list.md | Four-field quick-add is an approved distinct path (name, category, base unit, default sale price); it must not be merged into the full form. Verify only its explicit entry/exit integration and visual application. |
| Product create form | product-form.md; D-134; smart-input-interaction.md; design-system-stage1.md; D-133 | Full-form information order, structural wireframe and behavior approved by owner (2026-11-14); visual UI proposal drafted and awaiting owner review; exact shared color/font tokens remain provisional |
| Product edit form | product-form.md; D-134; smart-input-interaction.md; design-system-stage1.md; D-133 | Full-form information order, shared structural wireframe and behavior approved by owner (2026-11-14); shared visual UI proposal drafted and awaiting owner review; exact shared color/font tokens remain provisional |
| Product details — overview | product-details.md; D-135 | Page frame and overview composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — inventory | product-details.md; product-inventory-entry-points.md; D-136 | Inventory composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — prices | product-details.md; product-pricing.md; D-137 | Prices composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — units and barcodes | product-details.md; product-form.md; D-138 | Units/barcodes composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — variants | product-details.md; product-categories-variants-warehouses.md; product-pricing.md; D-139 | Variants composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — movements | product-details.md; product-inventory-entry-points.md; D-140 | Stock-movements composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — related documents/history | product-details.md; D-135; D-141 | Related-documents/history composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Category / tag / attribute management | product-categories-variants-warehouses.md | Core category/tag/attribute behavior is documented with approved decisions; the remaining screen-level forms and exact open validation/deletion rules in §7 must be tracked separately, without reopening approved core rules. |
| Price selection during sale | product-pricing.md; sales-and-purchase-invoices.md | Three-level price model and price-resolution boundaries are approved; verify the in-sale selector against the invoice workflow and only the source-listed open pricing rules. Do not create new pricing behavior in the inventory row. |

### C. Warehouses and inventory operations

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Warehouse list / selection | warehouse-details.md | Warehouse page context and selection rules are covered by the approved warehouse UX; verify only any specific destination not represented in its screen inventory. |
| Warehouse details — overview | warehouse-details.md | Page structure, information hierarchy and core behavior are approved; apply the shared Stage 1 Design System when its tokens are approved. |
| Warehouse details — inventory | warehouse-details.md | Inventory browsing, movement/document context and warehouse-level stock presentation are within the approved warehouse UX; shared visual tokens are tracked once in Design System. |
| Warehouse locations tree and management | warehouse-details.md §§9.2, 10 | Location hierarchy and create/edit/move/deactivate/reactivate behavior are approved; only source-listed open UX decisions in §10 remain, if applicable. |
| Internal location transfer form | warehouse-details.md §9.1 | Internal-location transfer UX and form interactions are approved; visual styling is governed by the shared Design System, not a separate new workflow. |
| Inventory receipt form | inventory-receipt-and-warehouse-transfer.md | Stage 1 receipt lifecycle/domain rules approved; compact interaction proposal documented; screen-level structural wireframe, visual composition and complete state coverage remain pending |
| Inter-warehouse transfer form | inventory-receipt-and-warehouse-transfer.md | Two-step dispatch/receipt lifecycle and Stage 1 discrepancy rules approved; form interaction proposal documented; screen-level structural wireframe, visual composition and complete state coverage remain pending |
| Transfer dispatch / destination receipt | inventory-receipt-and-warehouse-transfer.md | Lifecycle and partial/damaged/shortage/excess rules approved; screen/dialog wireframes and full exceptional-state coverage remain pending |
| Stocktake creation and counting | stocktake-and-adjustment.md | Stage 1 stocktake UX is approved; detailed visual styling is explicitly outside that artifact and is applied through the shared Design System. Remaining clarifications are domain/implementation, not an open product workflow. |
| Stocktake review and finalization | stocktake-and-adjustment.md | Review, difference handling and finalization safeguards are approved UX; implementation/domain clarifications remain with engineering and domain owners. |
| Inventory correction / reversal | inventory-document-corrections.md | Stage 1 correction/reversal UX and product decisions are approved; implementation/domain clarifications remain. Visual styling is explicitly outside the owning artifact. |
| Inventory report — current stock | inventory-report.md | Stage 1 report UX baseline approved; visual application follows the shared Design System. |
| Inventory report — movements | inventory-report.md | Stage 1 report UX baseline approved; visual application follows the shared Design System. |
| Inventory report — alerts | inventory-report.md | Stage 1 report UX baseline approved; visual application follows the shared Design System. |

### D. Sales, POS, invoices, and fulfillment

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Sales entry / POS | product design; collapsible-checkout-bar.md | Initial wireframe/pattern exists; full flow and visual UI to complete |
| POS product search / barcode scan | product-list.md; product design | Entry behavior documented in part; integrated states to verify |
| POS cart and line editing | collapsible-checkout-bar.md; invoice UX | Shared pattern documented; full interaction coverage to verify |
| Checkout summary and fixed action bar | collapsible-checkout-bar.md | UX pattern documented; final visual UI to verify |
| Payment and mixed settlement dialogs | payment-dialogs.md | UX patterns documented; integrated POS flow and edge cases to verify |
| Sales invoice draft / create | sales-and-purchase-invoices.md | Workflow documented; final screen UI incomplete |
| Sales invoice details | sales-and-purchase-invoices.md | Requirements documented; detail-screen inventory to complete |
| Sales invoice list / search / filters | sales-and-purchase-invoices.md; product design | Screen-level specification to verify |
| Sales order list / create / details | purchase-and-sales-orders.md | Workflow documented; screen-level wireframes/UI to verify |
| Fulfillment / delivery form | sales-fulfillment-and-delivery.md | Workflow documented; visual UI to complete |
| Partial fulfillment and history | sales-fulfillment-and-delivery.md | States documented; screen coverage to verify |
| Customer sales return | purchase-and-sales-returns.md | Workflow documented; visual UI to complete |
| Sales report — overview | sales-report.md | Complete mobile-first wireframe, six metrics, filters, behavior and conditional-profit presentation approved by owner (2026-11-13); shared visual tokens are tracked in Design System. |
| Sales report — invoices | sales-report.md | Invoice view and behavior are included in the owner-approved Sales Report package; apply shared visual tokens without reopening the report decisions. |
| Sales report — products | sales-report.md | Product view and behavior are included in the owner-approved Sales Report package; apply shared visual tokens without reopening the report decisions. |
| Sales report — customers | sales-report.md | Customer view and behavior are included in the owner-approved Sales Report package; apply shared visual tokens without reopening the report decisions. |

### E. Purchases and supplier workflows

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Purchase order list / create / details | purchase-and-sales-orders.md | Workflow documented; screen-level wireframes/UI to verify |
| Purchase invoice draft / create | sales-and-purchase-invoices.md | Workflow documented; final screen UI incomplete |
| Purchase invoice details / list | sales-and-purchase-invoices.md | Screen-level specification to verify |
| Purchase receipt from invoice | inventory-receipt-and-warehouse-transfer.md | Workflow documented; visual UI to complete |
| Supplier return | purchase-and-sales-returns.md | Workflow documented; visual UI to complete |
| Purchase payment / allocation | payment-dialogs.md; person-account-ledger-and-reconciliation.md | Shared payment patterns documented; integrated screens to verify |
| Purchase report — overview | purchase-report.md | Stage 1 purchase-report UX baseline approved; visual application uses the shared Design System. |
| Purchase report — invoice / receipt / product views | purchase-report.md | Views and reporting behavior are covered by the approved Stage 1 purchase-report UX baseline; apply shared visual tokens without reopening report semantics. |

### F. People, accounts, payments, and cheques

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| People list / search / filters | person-account.md | Requirements and recorded UX decisions exist; confirm exact list/filter screen boundaries and visual application against the owning artifact before marking handoff-ready. |
| Person create / edit form | person-account.md | Product requirements exist; verify form-specific structure, behavior and visual coverage in the owning artifact. No new fields or workflow are implied by this inventory row. |
| Person account — statement | person-account.md; person-account-ledger-and-reconciliation.md | Stage 1 account-ledger UX baseline and eight decisions are approved; remaining visual styling is shared Design System work, not an open ledger behavior decision. |
| Person account — invoices | person-account.md; person-account-ledger-and-reconciliation.md | Invoice view is part of the account context; confirm only missing view-specific states/navigation against the approved account-ledger rules. |
| Person account — installments | person-account.md; payment-dialogs.md | Installment visibility and receipt behavior are governed by the existing account/payment specifications; verify the exact view and entry-point mapping without changing allocation rules. |
| Person account — cheques | person-account.md; cash-bank-checks-and-reconciliation.md | Check context and lifecycle rules are approved in the owning specifications; verify account-level presentation and source navigation only. |
| Person account — profile/info | person-account.md | Profile information is specified in the person-account UX baseline; confirm exact screen coverage and shared visual application. Do not add contact sync or reminders from the separately marked proposals. |
| General receipt dialog / flow | payment-dialogs.md; person-account-ledger-and-reconciliation.md | Shared receipt pattern and account allocation rules are documented; verify remaining dialog-specific cases against §9 open questions and do not duplicate payment logic per entry point. |
| Installment receipt dialog / flow | payment-dialogs.md; person-account.md | Shared installment-receipt pattern is documented; verify only installment-specific validation and navigation states against the owning documents. |
| Supplier payment dialog / flow | payment-dialogs.md; person-account-ledger-and-reconciliation.md | Shared supplier-payment pattern and allocation distinctions are documented; verify remaining cases against the source's open-question list, without changing approved payment rules. |
| Cashbox and bank account management | cash-bank-checks-and-reconciliation.md | Stage 1 Finance navigation, account contexts and twelve UX decisions are approved; individual screen visual application remains to be mapped to the shared Design System. |
| Cheque lifecycle and events | cash-bank-checks-and-reconciliation.md; D-006; D-007; D-122; D-127 | Stage 1 cheque lifecycle UX and policy boundaries are approved; do not reopen them. Validate each listed state against the owning spec during screen-level mapping. |
| Bank reconciliation | cash-bank-checks-and-reconciliation.md | Stage 1 manual reconciliation behavior and immutable snapshot safeguards are approved; supported import format and implementation compatibility remain engineering/domain dependencies. |

### G. Reports, backup, and app security

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Reports destination / category landing | reports-landing-stage1.md; financial-dashboard-and-reports.md; D-131 | Overall landing structure and grouping are approved under D-131. Remaining work is the exact destination/detail mapping and route integration from owning report specs; do not request approval of the same landing structure again. |
| Debtors report — overview, aging groups, customer list and person drill-down | debtors-report-stage1.md; product design §18; person-account-ledger-and-reconciliation.md | UX draft exists. Aging basis/instalment behavior requires owner decision; authoritative historical balance source is a financial/technical dependency. Until resolved, do not present definitive overdue-age buckets. |
| Financial dashboard drill-down destinations | financial-dashboard-and-reports.md | Entry and drill-down rules documented; target screen coverage to verify |
| Manual backup — configuration, encryption choice, destination, progress and result | backup-restore-stage1.md; Product design §21; D-023/D-113 | UX draft exists; security, file-encryption and backup-engine dependencies in §10 remain. D-132 only approved the independent destination, not the detailed backup flow. |
| Backup restore — file selection, temporary validation, conflict preview, emergency backup, atomic replacement and result | backup-restore-stage1.md; Product design §21; D-023/D-025 | UX draft exists; restore conflict policy, atomic recovery, encryption/key handling and corruption testing remain security/engineering dependencies before implementation. |
| App lock — setup, unlock, timeout, privacy cover and recovery/error states | app-lock-stage1.md; D-057; Product design §21 | UX draft exists; owner decisions on failed-attempt/recovery policy and scope of privacy masking remain open, alongside Android security/lifecycle validation. |
| Settings landing and groups | settings-stage1.md; Product design §§5, 6, 20, 21, 27; D-131 | Overall structure is approved. Complete only the per-group Stage 1 control inventory and detailed wireframes required by settings-stage1.md; preserve D-131 and D-132 boundaries. |
| Store profile and basic information settings | settings-stage1.md; Product design §27; D-063 | Scope documented; safe post-setup profile-change workflow remains blocked pending migration/preview design |
| Regional display settings (currency, language, calendar, digits) | settings-stage1.md; D-011/D-056/D-103 | UX draft created; display/storage separation documented; detailed field states and validation UI to complete |
| Optional module toggles and dependency states | settings-stage1.md; Product design §5; D-063 | UX draft created; exact Stage 1 module/dependency matrix remains open |
| Navigation slot and home dashboard customization | settings-stage1.md; financial-dashboard-and-reports.md; Product design §13 | UX draft created; configurable fourth destination and home personalization documented; visual UI to complete |
| Theme and appearance settings | settings-stage1.md; D-055; D-133 | Light/Dark/System behavior and one-skin Stage 1 boundary remain approved; exact shared tokens and contrast are reviewed once in Design System, not separately per screen. |

### H. Stage 1 minimal expense capability and peripherals

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Simple cash expense entry (D-097 only) | simple-cash-expense-stage1.md; D-097; development/stages.md | Dedicated Stage 1 UX draft exists; owner review and financial/domain dependencies in §10 remain. Full expense module stays Stage 2. |
| Barcode scan interaction / permission / fallback | barcode-and-receipt-device-states-stage1.md; Product design §22; D-030 | Interaction and exception-state draft exists; final UX review remains. Device/Android compatibility is a separate engineering QA dependency. |
| Receipt preview / print options | barcode-and-receipt-device-states-stage1.md; Product design §22 | Print interaction and failure-state draft exists; final UX review remains. Actual printer/protocol compatibility is an engineering QA dependency. |

## 3. Explicit Stage 1 exclusions

Do not accidentally pull these into the Stage 1 screen inventory as implementation commitments:

- Comprehensive expenses, unpaid/partial/multi-stage expenses, recurring schedules, and expense analytics — Stage 2.
- Independent full Profit & Loss report — Stage 2; Stage 1 may show conditional profit in the sales report under D-128.
- Advanced pricing formulas — Stage 2.
- Rule-based assistant beyond the approved Stage 1 local/basic behavior — follow stage scope.
- PSP file reconciliation and live POS integration — later stages.
- Multi-store, multi-user, cloud synchronization, Windows, and web — later stages.

## 4. Status interpretation and known reconciliation requirement

This inventory began as a broad coverage baseline. Its original status labels and observations are historical working notes, not fresh verification and not owner decisions. Some rows may now be stale because later UX documents and decisions have advanced.

Apply these rules during reconciliation:

1. D-131 through D-143 are approved within their recorded scopes. Do not list those approved scopes as unfinished or request the same approval again.
2. For Product List, use D-142/D-143 and `product-list.md` §§10–11 as the current approval record. The §11.4 items and the invoice-summary-bar discrepancy are bounded follow-ups, not grounds to redesign the list.
3. For Product Details, use D-135 through D-141 and `product-details.md` §§20.3–20.5. The seven compositions remain approved; only the explicitly enumerated remaining interactions/states may be tracked.
4. A row is marked incomplete only after checking its owning artifact and identifying the exact missing output. Generic labels such as “responsive refinement”, “exceptional states”, “consistency”, or “final polish” are insufficient without a cited, applicable requirement.
5. Keep product approval, UX specification, wireframe, behavior, visual approval, acceptance evidence, and implementation readiness as separate dimensions.
6. If a row has no source-backed gap, mark it Ready/Closed for its applicable scope. Do not preserve an old “pending” label merely because it appears in this baseline.

The active one-to-one reconciliation is tracked as UX-06 in `stage1-ux-completion-backlog.md`. It is a verification and status-correction task, not a new design phase.
 
## 5. Completion rule

A Stage 1 screen may be marked **Implementation-ready** only when:

- Its requirement and stage are confirmed.
- The structural wireframe is approved.
- All important interactions and states are specified.
- Its visual design uses the approved Design System.
- Business/domain dependencies and navigation are clear.
- Acceptance criteria and test scenarios exist.
- The owner has approved the relevant design package.

After the inventory is reviewed and all in-scope screens meet the required status, run the mandatory D-130 audit. Do not infer 100% completion from document count or module-level approvals.


## 6. Second-pass coverage: individual destinations and workflow paths

This pass compares the baseline against the approved Stage 1 boundary in `docs/development/stages.md`, product sections 9–22 and 27, and the UX artifact index. It refines coverage; it does not approve new product scope.

### 6.1 Additional screen-level entries to track separately

The following entries break broad module rows into traceable screen surfaces. This is a coverage index, not a declaration that every listed surface is incomplete. Current status must be taken from the owning artifact and the primary status table in §2; use UX-06 to record only a source-backed gap.

| Screen / surface | Source artifact |
|---|---|
| Product category and subcategory list/form | product-categories-variants-warehouses.md; product design §10 |
| Product attribute/value management | product-categories-variants-warehouses.md |
| Product barcode add/edit and duplicate handling | product-form.md; product-list.md |
| Product archive/reactivate confirmation | product-details.md; product design §10–12 |
| Warehouse list and create/edit | warehouse-details.md |
| Warehouse location create/edit/reorder/disable | warehouse-details.md |
| Internal location move confirmation/result | warehouse-details.md |
| Inventory receipt — select purchase reference / direct opening | inventory-receipt-and-warehouse-transfer.md |
| Inventory receipt — line quantity, condition and destination | inventory-receipt-and-warehouse-transfer.md |
| Transfer — draft/review/dispatch | inventory-receipt-and-warehouse-transfer.md |
| Transfer — destination receipt, partial receipt and discrepancy | inventory-receipt-and-warehouse-transfer.md |
| Stocktake — start/select scope and blind count | stocktake-and-adjustment.md |
| Stocktake — review differences and finalize | stocktake-and-adjustment.md |
| Inventory document correction — select original / reason / review | inventory-document-corrections.md |
| Sales order — list, create/edit draft, details and close/cancel balance | purchase-and-sales-orders.md |
| Sales invoice — list, draft editor, proforma/preview, final detail | sales-and-purchase-invoices.md |
| Sales invoice — edit/cancel reason and history | sales-and-purchase-invoices.md |
| Sales fulfillment — select source, quantities, warehouse and finalize | sales-fulfillment-and-delivery.md |
| Sales return — select original lines, disposition, review and finalize | purchase-and-sales-returns.md |
| Purchase order — list, create/edit, details and cancel remaining quantity | purchase-and-sales-orders.md |
| Purchase invoice — list, draft editor, preview and final detail | sales-and-purchase-invoices.md |
| Purchase invoice — edit/cancel reason and history | sales-and-purchase-invoices.md |
| Purchase return — select original lines, disposition, review and finalize | purchase-and-sales-returns.md |
| Person account — customer/supplier role and balance summary | person-account.md; person-account-ledger-and-reconciliation.md |
| Person account — statement filters/date basis and reconciliation panel | person-account-ledger-and-reconciliation.md |
| Person account — opening balance / unallocated credit explanation | person-account-ledger-and-reconciliation.md |
| Installment schedule — list, detail, due/overdue and receive action | person-account.md; payment-dialogs.md |
| Cheque — register/list, detail, event history and action confirmation | cash-bank-checks-and-reconciliation.md |
| Cashbox/bank — list, create/edit, detail and transfer | cash-bank-checks-and-reconciliation.md |
| Cash count — enter count, review difference and post | cash-bank-checks-and-reconciliation.md |
| Bank reconciliation — import/enter lines, match, resolve and close | cash-bank-checks-and-reconciliation.md |
| Debtors report — overview/list, filters and person drill-down | debtors-report-stage1.md; product design §18; person-account-ledger-and-reconciliation.md |
| Financial dashboard — cash/bank/check cards and each drill-down | financial-dashboard-and-reports.md |
| Reports — category landing and report navigation | reports-landing-stage1.md; financial-dashboard-and-reports.md |
| Simple cash expense — entry, cashbox selection, review and result | D-097; development/stages.md |
| Backup — choose scope/options, destination, progress and result | Product design §21; backup UX/domain docs |
| Restore — choose backup, inspect/validate, confirm and recover/failure result | Product design §21; backup UX/domain docs |
| App lock — setup, unlock, timeout and recovery/blocked state | Product design §21 and §27 |
| Settings — store profile, currency/date/number display and feature toggles | settings-stage1.md; Product design; D-011/D-055/D-056/D-063/D-103 |
| Settings — navigation slot customization | settings-stage1.md; financial-dashboard-and-reports.md |
| Receipt — preview, printer selection, print progress and failure/retry | barcode-and-receipt-device-states-stage1.md; Product design §22 |
| Barcode — permission denied, unavailable camera, no match and multiple matches | barcode-and-receipt-device-states-stage1.md; Product design §22; product-list.md |

### 6.2 Stage 1 workflow coverage matrix

Use [Stage 1 end-to-end workflow map](stage1-end-to-end-workflow-map.md) as the connected-flow companion to this screen register. It links sales/POS, orders, fulfillment, purchasing, receipts, returns, payments, cheques, cash/bank control and report drill-down while preserving the owning domain specifications.

A workflow is not complete merely because its start screen exists. The design package must cover the entry point, normal path, alternate path, final state, source-record traceability and failure/recovery behavior.

| Workflow | Required path and terminal state | Source-backed coverage / exact remaining work |
|---|---|---|
| First run | Launch → onboarding → optional demo or guided setup → store configuration → Home; skip/resume setup | `onboarding-stage1.md` contains a structural UX draft, approved product constraints, screen flow and acceptance criteria. Visual treatment and owner review remain; see §2 for individual onboarding surfaces. |
| Product lifecycle | Product list/search/scan → quick add or full form → save → details → edit/archive/reactivate | Product List structure/Behavior and Product Details seven compositions are approved; quick-add and full-form structure/behavior are approved. Remaining items are only those explicitly listed in `product-list.md` §11.4 and `product-details.md` §§20.3–20.5, plus route reconciliation under UX-06. |
| Initial stock | Create product → opening receipt → choose warehouse/location → review → finalize → stock/movement trace | Opening-inventory lifecycle is defined in `inventory-receipt-and-warehouse-transfer.md`; compact interaction proposal exists, but its screen-level structural wireframe and visual composition are not owner-approved. Connect product, receipt and movement destinations under UX-06. |
| Inventory receipt | Purchase reference/direct source → line quantities/condition → warehouse/location → review → finalize → receipt detail | Stage 1 receipt lifecycle/domain rules are approved; compact form interactions are a proposal. Screen-level structural wireframe and visual composition remain unapproved. |
| Internal transfer | Select source/destination → lines → review → dispatch → in-transit → destination receipt/discrepancy → close | Two-step dispatch/receipt lifecycle and discrepancy rules are approved; compact interaction proposal exists. Dispatch, destination receipt and discrepancy screen/dialog wireframes remain unapproved. |
| Stocktake/correction | Start count → blind entry → review differences → finalize adjustment → history/correction if needed | `stocktake-and-adjustment.md` and `inventory-document-corrections.md` define approved Stage 1 UX and safeguards. Remaining items are domain/implementation clarifications, not a new UX workflow; visual styling is shared Design System work. |
| Quick sale | Home/Product list → search or scan → active cart → line/price/discount → checkout → payment → finalize → receipt | Product search/add behavior and collapsible checkout/payment patterns are documented, but the connected POS screen sequence and integrated screen states are not yet approved as one flow. Preserve D-116 and the approved product-list behavior. |
| Mixed settlement | Checkout → cash/card/cheque/credit components → validate sum and customer requirements → finalize → allocations/receipt | `payment-dialogs.md` documents shared payment patterns and approved allocation behavior. POS integration must be mapped; unresolved cases remain only those explicitly listed in that source (including partial cheque collection). |
| Sales order/fulfillment | Create order → details → partial/full fulfillment → remaining balance/history → close/cancel remainder | Order and fulfillment domain flows are documented. Screen-level list/create/detail/fulfillment route mapping and visual compositions remain to be reconciled against the owning specs under UX-06; do not change approved lifecycle rules. |
| Sales return | Original invoice → select eligible lines/quantities → disposition → financial settlement route → finalize → linked history | Return lifecycle and product decisions are documented. Connect original invoice, return, disposition, finalization and linked history screens under UX-06; financial settlement remains a separate approved action, not an automatic refund. |
| Purchase/order/receipt | Supplier → purchase order → purchase invoice → one or more physical receipts → payment/allocation → source history | Purchase/order, invoice, receipt and payment rules are documented in their owning artifacts. UX-06 must connect list/create/detail, one-to-many receipts, allocation and source history; do not infer that a domain spec alone approves each screen composition. |
| Supplier return | Original purchase/receipt → eligible lines and disposition → financial adjustment → finalize → linked history | Supplier-return lifecycle is documented. Map source selection, eligible lines, disposition, finalization and linked history; preserve the approved separation between stock return and supplier settlement. |
| Receive customer payment | Person/invoice/installment → receive dialog → method(s)/allocation → finalize → account/cheque history | Payment dialogs and the person-account ledger UX baseline are documented/approved for their scopes. Reconcile entry routes from person, invoice and installment contexts, preserving allocation rules and cheque policy; source-listed open cases remain open. |
| Pay supplier | Supplier obligation → payment method(s)/allocation → finalize → supplier ledger and bank/cash effect | Supplier-payment dialog and account-ledger rules are documented. Map the supplier obligation entry, allocation review, finalization and ledger/cash-bank destinations; do not alter approved advance/overpayment classifications. |
| Cheque lifecycle | Register/receive → pending → clearance/transfer/bounce events → reversal where valid → event history | Stage 1 cheque lifecycle UX and policy boundaries are approved in `cash-bank-checks-and-reconciliation.md` and linked decisions. Reconcile the register/list, detail, event and confirmation surfaces in §2; do not reopen lifecycle semantics. |
| Cash/bank control | Cashbox/bank overview → transfer or count/reconciliation → review/post → traceable ledger result | Stage 1 cash/bank/check UX is approved, including transfer, count and manual reconciliation safeguards. Remaining work is individual screen/route and visual-token mapping; supported bank import format remains an engineering dependency. |
| Reports and drill-down | Reports landing → select report/period/date basis → metric/list → exact source records → return preserving context | Reports landing structure is approved under D-131; Sales Report wireframe/behavior is owner-approved; purchase and inventory report baselines are approved. Map exact report destinations and source drill-downs under UX-06. Debtor aging remains the sole owner decision under UX-02. |
| Simple cash expense | Authorized entry point → amount/reason/cashbox/date → review → atomic finalization → expense and cash movement trace | Dedicated Stage 1 UX draft exists. Owner review and the financial/domain dependencies listed in `simple-cash-expense-stage1.md` remain. Scope stays within D-097; the full Expenses module remains Stage 2. |
| Backup/restore | More → Backup Center → create/history/validate → select/validate backup → explicit restore confirmation → safe result/recovery | Independent Backup Center destination is approved under D-132. Detailed backup/restore UX remains Draft; encryption, conflict policy, atomic replacement, recovery and corruption handling remain security/engineering dependencies in `backup-restore-stage1.md`. |
| App protection | Setup lock → unlock → timeout/re-entry → recovery/error handling | Dedicated Stage 1 UX draft exists. Owner review, failed-attempt/recovery policy, privacy-masking scope and Android security/lifecycle validation remain; see `app-lock-stage1.md`. |
| Receipt/scan peripherals | Request permission → operate → success/no match/denied/unavailable → manual fallback or retry → print result | Dedicated interaction/exception-state UX draft exists. Owner review and visual states remain; printer/protocol/camera compatibility is separate engineering QA, not a UX approval dependency. |

### 6.3 Cross-cutting states required on applicable screens

Do not duplicate these as independent destinations unless they have a real navigation purpose. Include them in the owning screen/flow specification:

- Loading, refresh, empty-first-use, empty-after-filter, zero-value, unavailable and stale/offline data.
- Validation error, save failure, retry, duplicate submission, interrupted operation and safe recovery.
- Read-only/finalized/archived/disabled states and permission/module-disabled states.
- Unsaved changes, draft autosave, discard confirmation and interrupted-draft recovery.
- Long names, large quantities, decimal precision, Persian/Latin digits, Jalali date selection and RTL keyboard/focus order.
- Confirmation and reason capture for irreversible or financially consequential actions.
- Success state with reference number and direct navigation to the resulting source record.
- Accessibility: touch target, contrast, screen-reader labels and dynamic text sizing.

### 6.4 Scope clarifications from this pass

- **Debtors report is Stage 1.** It must be designed as a dedicated report, not assumed to be covered by the person-account statement.
- **The four financial dashboard cards are entry metrics, not four standalone reports.** Each must map to its canonical ledger/record destination and preserve the metric's scope.
- **Simple cash expense is Stage 1 only under D-097.** It is a narrow cashbox-paid finalized transaction, not a new full Expenses navigation module.
- **Global search and a standalone notifications inbox are not yet confirmed as Stage 1 destinations.** Search inside Products and the assistant/dashboard alert entry points are documented; do not add a global screen until the product scope explicitly confirms it.
- **Product financial tab and product-level interactive charts are Stage 2** under the approved stage boundary, even though the broad product design document describes them.
- **Advanced pricing formulas, full Expenses, independent Profit & Loss, PSP reconciliation and live POS integration remain excluded** as already listed above.

### 6.5 Next design sequence

1. Complete UX-03 and UX-04 only within the exact open items cited in their owning documents; preserve all approved compositions and behaviors.
2. Prepare the single shared visual review package under UX-05 and D-133. Do not create additional skins or duplicate screen-specific token work.
3. Continue the one-to-one screen reconciliation under UX-06 using §2, this supplemental surface index, and each owning artifact. Correct only demonstrably stale statuses; mark rows Ready/Closed where no source-backed gap exists.
4. Treat the cross-module reconciliation in [Stage 1 end-to-end workflow map](stage1-end-to-end-workflow-map.md) §10 as closed under UX-07. Continue mapping connected screen paths under UX-06; do not reopen the seven resolved questions.
5. Run the read-only D-130 audit only after its entry criteria are met, then present its evidence-based Go / Conditional Go / No-Go result for owner review.
6. No main implementation handoff before Blockers are resolved/dispositioned and the owner explicitly approves the final audit report.

