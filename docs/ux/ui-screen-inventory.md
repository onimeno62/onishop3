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

| Screen / surface | Source artifact | Initial design status |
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

| Screen / surface | Source artifact | Initial design status |
|---|---|---|
| Product list | product-list.md; D-142; D-143 | Structural wireframe and Behavior/state/acceptance package are approved. Only the explicit §11.4 follow-ups remain; invoice-summary bar amendment requires separate owner approval under D-142. Visual UI is a separate status and must not reopen the approved structure/behavior. |
| Product quick-add | product-form.md; product-list.md | Requirements documented; standalone flow/wireframe to verify |
| Product create form | product-form.md; D-134; smart-input-interaction.md; design-system-stage1.md; D-133 | Full-form information order, structural wireframe and behavior approved by owner (2026-11-14); visual UI proposal drafted and awaiting owner review; exact shared color/font tokens remain provisional |
| Product edit form | product-form.md; D-134; smart-input-interaction.md; design-system-stage1.md; D-133 | Full-form information order, shared structural wireframe and behavior approved by owner (2026-11-14); shared visual UI proposal drafted and awaiting owner review; exact shared color/font tokens remain provisional |
| Product details — overview | product-details.md; D-135 | Page frame and overview composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — inventory | product-details.md; product-inventory-entry-points.md; D-136 | Inventory composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — prices | product-details.md; product-pricing.md; D-137 | Prices composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — units and barcodes | product-details.md; product-form.md; D-138 | Units/barcodes composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — variants | product-details.md; product-categories-variants-warehouses.md; product-pricing.md; D-139 | Variants composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — movements | product-details.md; product-inventory-entry-points.md; D-140 | Stock-movements composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — related documents/history | product-details.md; D-135; D-141 | Related-documents/history composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Category / tag / attribute management | product-categories-variants-warehouses.md | Product rules documented; individual screen inventory required |
| Price selection during sale | product-pricing.md; sales-and-purchase-invoices.md | Rules documented; integrated interaction/UI to complete |

### C. Warehouses and inventory operations

| Screen / surface | Source artifact | Initial design status |
|---|---|---|
| Warehouse list / selection | warehouse-details.md; product design | Screen-level specification to verify |
| Warehouse details — overview | warehouse-details.md | Structure documented; final UI incomplete |
| Warehouse details — inventory | warehouse-details.md | Structure documented; final UI incomplete |
| Warehouse locations tree and management | warehouse-details.md | UX decisions documented; individual forms/states to verify |
| Internal location transfer form | warehouse-details.md | Interaction specification documented; visual UI to complete |
| Inventory receipt form | inventory-receipt-and-warehouse-transfer.md | Stage 1 receipt lifecycle/domain rules approved; compact interaction proposal documented; screen-level structural wireframe, visual composition and complete state coverage remain pending |
| Inter-warehouse transfer form | inventory-receipt-and-warehouse-transfer.md | Two-step dispatch/receipt lifecycle and Stage 1 discrepancy rules approved; form interaction proposal documented; screen-level structural wireframe, visual composition and complete state coverage remain pending |
| Transfer dispatch / destination receipt | inventory-receipt-and-warehouse-transfer.md | Lifecycle and partial/damaged/shortage/excess rules approved; screen/dialog wireframes and full exceptional-state coverage remain pending |
| Stocktake creation and counting | stocktake-and-adjustment.md | Workflow documented; visual UI to complete |
| Stocktake review and finalization | stocktake-and-adjustment.md | Safeguards documented; visual UI to complete |
| Inventory correction / reversal | inventory-document-corrections.md | Flow documented; detailed screen and state coverage to verify |
| Inventory report — current stock | inventory-report.md | UX specification approved; full screen UI to verify |
| Inventory report — movements | inventory-report.md | UX specification approved; full screen UI to verify |
| Inventory report — alerts | inventory-report.md | UX specification approved; full screen UI to verify |

### D. Sales, POS, invoices, and fulfillment

| Screen / surface | Source artifact | Initial design status |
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
| Sales report — overview | sales-report.md | Full mobile-first wireframe approved; final visual UI to complete |
| Sales report — invoices | sales-report.md | View and behavior specified; final visual UI to complete |
| Sales report — products | sales-report.md | View and behavior specified; final visual UI to complete |
| Sales report — customers | sales-report.md | View and behavior specified; final visual UI to complete |

### E. Purchases and supplier workflows

| Screen / surface | Source artifact | Initial design status |
|---|---|---|
| Purchase order list / create / details | purchase-and-sales-orders.md | Workflow documented; screen-level wireframes/UI to verify |
| Purchase invoice draft / create | sales-and-purchase-invoices.md | Workflow documented; final screen UI incomplete |
| Purchase invoice details / list | sales-and-purchase-invoices.md | Screen-level specification to verify |
| Purchase receipt from invoice | inventory-receipt-and-warehouse-transfer.md | Workflow documented; visual UI to complete |
| Supplier return | purchase-and-sales-returns.md | Workflow documented; visual UI to complete |
| Purchase payment / allocation | payment-dialogs.md; person-account-ledger-and-reconciliation.md | Shared payment patterns documented; integrated screens to verify |
| Purchase report — overview | purchase-report.md | UX specification approved; final visual UI to verify |
| Purchase report — invoice / receipt / product views | purchase-report.md | Views specified; final visual UI to verify |

### F. People, accounts, payments, and cheques

| Screen / surface | Source artifact | Initial design status |
|---|---|---|
| People list / search / filters | person-account.md | Requirements and UX decisions documented; screen-level UI to complete |
| Person create / edit form | person-account.md | Requirements documented; final UI incomplete |
| Person account — statement | person-account.md; person-account-ledger-and-reconciliation.md | Structure and financial rules documented; visual UI to complete |
| Person account — invoices | person-account.md | Structure proposed; detailed states/UI to verify |
| Person account — installments | person-account.md; payment-dialogs.md | Rules documented; detailed UI to verify |
| Person account — cheques | person-account.md; cash-bank-checks-and-reconciliation.md | Rules documented; detailed UI to verify |
| Person account — profile/info | person-account.md | Structure proposed; final UI incomplete |
| General receipt dialog / flow | payment-dialogs.md | UX pattern documented; complete state coverage to verify |
| Installment receipt dialog / flow | payment-dialogs.md | UX pattern documented; complete state coverage to verify |
| Supplier payment dialog / flow | payment-dialogs.md | UX pattern documented; complete state coverage to verify |
| Cashbox and bank account management | cash-bank-checks-and-reconciliation.md | UX specification approved; individual screens/UI to verify |
| Cheque lifecycle and events | cash-bank-checks-and-reconciliation.md | UX rules documented; screen-level state coverage to verify |
| Bank reconciliation | cash-bank-checks-and-reconciliation.md | UX specification approved; final UI to verify |

### G. Reports, backup, and app security

| Screen / surface | Source artifact | Initial design status |
|---|---|---|
| Reports destination / category landing | reports-landing-stage1.md; financial-dashboard-and-reports.md | UX draft created; Stage 1 groups and scope boundaries documented; landing wireframe and end-to-end links require owner review |
| Debtors report — overview, aging groups, customer list and person drill-down | debtors-report-stage1.md; product design §18; person-account-ledger-and-reconciliation.md | UX draft created; aging basis and historical financial source remain open; implementation blocked |
| Financial dashboard drill-down destinations | financial-dashboard-and-reports.md | Entry and drill-down rules documented; target screen coverage to verify |
| Manual backup — configuration, encryption choice, destination, progress and result | backup-restore-stage1.md; Product design §21; D-023/D-113 | UX draft created; security and restore-engine dependencies remain; implementation blocked |
| Backup restore — file selection, temporary validation, conflict preview, emergency backup, atomic replacement and result | backup-restore-stage1.md; Product design §21; D-023/D-025 | UX draft created; security and restore-engine dependencies remain; implementation blocked |
| App lock — setup, unlock, timeout, privacy cover and recovery/error states | app-lock-stage1.md; D-057; Product design §21 | UX draft created; security policy and Android lifecycle dependencies remain; implementation blocked |
| Settings landing and groups | settings-stage1.md; Product design §§5, 6, 20, 21, 27; D-055/D-056/D-062/D-063 | Structural IA approved (D-131); settings state patterns documented; per-group wireframes and exact toggle inventory remain Draft |
| Store profile and basic information settings | settings-stage1.md; Product design §27; D-063 | Scope documented; safe post-setup profile-change workflow remains blocked pending migration/preview design |
| Regional display settings (currency, language, calendar, digits) | settings-stage1.md; D-011/D-056/D-103 | UX draft created; display/storage separation documented; detailed field states and validation UI to complete |
| Optional module toggles and dependency states | settings-stage1.md; Product design §5; D-063 | UX draft created; exact Stage 1 module/dependency matrix remains open |
| Navigation slot and home dashboard customization | settings-stage1.md; financial-dashboard-and-reports.md; Product design §13 | UX draft created; configurable fourth destination and home personalization documented; visual UI to complete |
| Theme and appearance settings | settings-stage1.md; D-055 | Approved product behavior documented; screen-level wireframe and contrast states to complete |

### H. Stage 1 minimal expense capability and peripherals

| Screen / surface | Source artifact | Initial design status |
|---|---|---|
| Simple cash expense entry (D-097 only) | expenses-and-recurring-expenses.md; development/stages.md | Scope constrained to simple finalized cash expense; dedicated screen/entry point to verify |
| Barcode scan interaction / permission / fallback | barcode-and-receipt-device-states-stage1.md; Product design §22; D-030 | UX draft created; camera/external scanner, unknown/ambiguous barcode, permission and recovery states documented; hardware validation pending |
| Receipt preview / print options | barcode-and-receipt-device-states-stage1.md; Product design §22 | UX draft created; 58/80 mm preview, ESC/POS, Bluetooth/USB and print status/failure states documented; printer compatibility testing pending |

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

The following entries were hidden inside broader rows or were not explicit enough in the first pass. Track each independently during wireframing and review.

| Screen / surface | Source artifact | Coverage status |
|---|---|---|
| Product category and subcategory list/form | product-categories-variants-warehouses.md; product design §10 | Product rules exist; screen-level UX/UI incomplete |
| Product attribute/value management | product-categories-variants-warehouses.md | Rules exist; screen-level UX/UI incomplete |
| Product barcode add/edit and duplicate handling | product-form.md; product-list.md | Partial interaction rules; dedicated states incomplete |
| Product archive/reactivate confirmation | product-details.md; product design §10–12 | Lifecycle rule exists; confirmation and blocked-selection states incomplete |
| Warehouse list and create/edit | warehouse-details.md | Structure/decisions exist; individual forms and empty states to verify |
| Warehouse location create/edit/reorder/disable | warehouse-details.md | Rules exist; individual screens and confirmation states incomplete |
| Internal location move confirmation/result | warehouse-details.md | Flow documented; result/error states to verify |
| Inventory receipt — select purchase reference / direct opening | inventory-receipt-and-warehouse-transfer.md | Workflow documented; entry variants to wireframe |
| Inventory receipt — line quantity, condition and destination | inventory-receipt-and-warehouse-transfer.md | Workflow documented; detailed interaction states incomplete |
| Transfer — draft/review/dispatch | inventory-receipt-and-warehouse-transfer.md | Lifecycle documented; separate states/screens to verify |
| Transfer — destination receipt, partial receipt and discrepancy | inventory-receipt-and-warehouse-transfer.md | Lifecycle documented; separate states/screens to verify |
| Stocktake — start/select scope and blind count | stocktake-and-adjustment.md | Rules documented; screen-level UI incomplete |
| Stocktake — review differences and finalize | stocktake-and-adjustment.md | Safeguards documented; screen-level UI incomplete |
| Inventory document correction — select original / reason / review | inventory-document-corrections.md | Flow documented; step-by-step UI incomplete |
| Sales order — list, create/edit draft, details and close/cancel balance | purchase-and-sales-orders.md | Workflow documented; separate screens/states incomplete |
| Sales invoice — list, draft editor, proforma/preview, final detail | sales-and-purchase-invoices.md | Workflow documented; screen boundaries and UI incomplete |
| Sales invoice — edit/cancel reason and history | sales-and-purchase-invoices.md | Domain safeguards documented; dialogs/history presentation incomplete |
| Sales fulfillment — select source, quantities, warehouse and finalize | sales-fulfillment-and-delivery.md | Rules documented; detailed wireframe incomplete |
| Sales return — select original lines, disposition, review and finalize | purchase-and-sales-returns.md | Rules documented; detailed wireframe incomplete |
| Purchase order — list, create/edit, details and cancel remaining quantity | purchase-and-sales-orders.md | Workflow documented; separate screens/states incomplete |
| Purchase invoice — list, draft editor, preview and final detail | sales-and-purchase-invoices.md | Workflow documented; screen boundaries and UI incomplete |
| Purchase invoice — edit/cancel reason and history | sales-and-purchase-invoices.md | Domain safeguards documented; dialogs/history presentation incomplete |
| Purchase return — select original lines, disposition, review and finalize | purchase-and-sales-returns.md | Rules documented; detailed wireframe incomplete |
| Person account — customer/supplier role and balance summary | person-account.md; person-account-ledger-and-reconciliation.md | Financial rules documented; screen-level UX incomplete |
| Person account — statement filters/date basis and reconciliation panel | person-account-ledger-and-reconciliation.md | UX specification approved; visual UI and all states incomplete |
| Person account — opening balance / unallocated credit explanation | person-account-ledger-and-reconciliation.md | Rules documented; row/detail presentation to verify |
| Installment schedule — list, detail, due/overdue and receive action | person-account.md; payment-dialogs.md | Rules documented; screen-level UI incomplete |
| Cheque — register/list, detail, event history and action confirmation | cash-bank-checks-and-reconciliation.md | Lifecycle rules documented; individual screens/states incomplete |
| Cashbox/bank — list, create/edit, detail and transfer | cash-bank-checks-and-reconciliation.md | UX baseline approved; individual screens/UI incomplete |
| Cash count — enter count, review difference and post | cash-bank-checks-and-reconciliation.md | Rules documented; screen-level UI incomplete |
| Bank reconciliation — import/enter lines, match, resolve and close | cash-bank-checks-and-reconciliation.md | UX baseline approved; screen-level UI incomplete |
| Debtors report — overview/list, filters and person drill-down | debtors-report-stage1.md; product design §18; person-account-ledger-and-reconciliation.md | UX draft created; aging basis and historical financial source remain open; implementation blocked |
| Financial dashboard — cash/bank/check cards and each drill-down | financial-dashboard-and-reports.md | Four-card and drill-down rules approved; target screens need one-to-one mapping |
| Reports — category landing and report navigation | reports-landing-stage1.md; financial-dashboard-and-reports.md | UX draft created; Stage 1 grouping and scope boundaries documented; landing wireframe and route integration require owner review |
| Simple cash expense — entry, cashbox selection, review and result | D-097; development/stages.md | Stage 1 minimum confirmed; do not expand to full Expenses module |
| Backup — choose scope/options, destination, progress and result | Product design §21; backup UX/domain docs | Product requirements exist; screen/state inventory incomplete |
| Restore — choose backup, inspect/validate, confirm and recover/failure result | Product design §21; backup UX/domain docs | Safety requirements exist; screen/state inventory incomplete |
| App lock — setup, unlock, timeout and recovery/blocked state | Product design §21 and §27 | Product requirement exists; screen/state inventory incomplete |
| Settings — store profile, currency/date/number display and feature toggles | settings-stage1.md; Product design; D-011/D-055/D-056/D-063/D-103 | UX draft created; settings/setup separation and display/storage rules documented; wireframe and exact toggle matrix require review |
| Settings — navigation slot customization | settings-stage1.md; financial-dashboard-and-reports.md | UX draft created; configurable fourth destination and Home customization documented; wireframe/UI incomplete |
| Receipt — preview, printer selection, print progress and failure/retry | barcode-and-receipt-device-states-stage1.md; Product design §22 | UX draft created; printer selection, preview, progress, retry and duplicate-print safeguards documented; real hardware validation pending |
| Barcode — permission denied, unavailable camera, no match and multiple matches | barcode-and-receipt-device-states-stage1.md; Product design §22; product-list.md | UX draft created; camera permission, fallback, unknown/ambiguous and duplicate scan states documented |

### 6.2 Stage 1 workflow coverage matrix

Use [Stage 1 end-to-end workflow map](stage1-end-to-end-workflow-map.md) as the connected-flow companion to this screen register. It links sales/POS, orders, fulfillment, purchasing, receipts, returns, payments, cheques, cash/bank control and report drill-down while preserving the owning domain specifications.

A workflow is not complete merely because its start screen exists. The design package must cover the entry point, normal path, alternate path, final state, source-record traceability and failure/recovery behavior.

| Workflow | Required path and terminal state | Current design coverage |
|---|---|---|
| First run | Launch → onboarding → optional demo or guided setup → store configuration → Home; skip/resume setup | Product flow defined; consolidated screen wireframes and states missing |
| Product lifecycle | Product list/search/scan → quick add or full form → save → details → edit/archive/reactivate | Several module specs exist; end-to-end wireframe and states incomplete |
| Initial stock | Create product → opening receipt → choose warehouse/location → review → finalize → stock/movement trace | Product rule exists; complete linked UX path to verify |
| Inventory receipt | Purchase reference/direct source → line quantities/condition → warehouse/location → review → finalize → receipt detail | Workflow rules exist; wireframe incomplete |
| Internal transfer | Select source/destination → lines → review → dispatch → in-transit → destination receipt/discrepancy → close | Rules exist; full state path and screens incomplete |
| Stocktake/correction | Start count → blind entry → review differences → finalize adjustment → history/correction if needed | Rules exist; wireframe and exceptional states incomplete |
| Quick sale | Home/Product list → search or scan → active cart → line/price/discount → checkout → payment → finalize → receipt | POS patterns exist; complete integration and final UI incomplete |
| Mixed settlement | Checkout → cash/card/cheque/credit components → validate sum and customer requirements → finalize → allocations/receipt | Dialog patterns exist; integrated flow and edge cases incomplete |
| Sales order/fulfillment | Create order → details → partial/full fulfillment → remaining balance/history → close/cancel remainder | Domain UX exists; screen-level end-to-end path incomplete |
| Sales return | Original invoice → select eligible lines/quantities → disposition → financial settlement route → finalize → linked history | Domain UX exists; integrated UX incomplete |
| Purchase/order/receipt | Supplier → purchase order → purchase invoice → one or more physical receipts → payment/allocation → source history | Domain UX exists; integrated path and screen UI incomplete |
| Supplier return | Original purchase/receipt → eligible lines and disposition → financial adjustment → finalize → linked history | Domain UX exists; integrated UX incomplete |
| Receive customer payment | Person/invoice/installment → receive dialog → method(s)/allocation → finalize → account/cheque history | Dialog and ledger rules exist; integrated UX incomplete |
| Pay supplier | Supplier obligation → payment method(s)/allocation → finalize → supplier ledger and bank/cash effect | Dialog and ledger rules exist; integrated UX incomplete |
| Cheque lifecycle | Register/receive → pending → clearance/transfer/bounce events → reversal where valid → event history | Domain rules extensive; screen/state sequence incomplete |
| Cash/bank control | Cashbox/bank overview → transfer or count/reconciliation → review/post → traceable ledger result | UX specification exists; detailed screen package incomplete |
| Reports and drill-down | Reports landing → select report/period/date basis → metric/list → exact source records → return preserving context | Sales/purchase/inventory reports specified; reports landing and debtors report drafts created; aging basis and final route integration remain open |
| Simple cash expense | Authorized entry point → amount/reason/cashbox/date → review → atomic finalization → expense and cash movement trace | D-097 scope confirmed; screen UX missing |
| Backup/restore | More → Backup Center → create/history/validate → select/validate backup → explicit restore confirmation → safe result/recovery | Independent More destination approved (D-132); detailed UX and security/restore dependencies remain incomplete |
| App protection | Setup lock → unlock → timeout/re-entry → recovery/error handling | Product requirement exists; detailed UX missing |
| Receipt/scan peripherals | Request permission → operate → success/no match/denied/unavailable → manual fallback or retry → print result | Dedicated UX draft created; device compatibility and final visual states remain pending |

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

1. Validate the real-store end-to-end workflows against representative retail scenarios and record unresolved domain questions.
2. Review and reconcile the [Stage 1 end-to-end workflow map](stage1-end-to-end-workflow-map.md) against each owning domain specification; convert its connected paths into approved screen-to-screen wireframes without overriding source decisions.
3. Review the existing drafts for simple cash expense, backup/restore, app lock, debtors report, settings, reports landing and barcode/receipt device states; resolve their documented dependencies before marking them complete.
4. Complete one-to-one screen coverage, structural wireframes, interaction/state specifications and acceptance/test scenarios for every Stage 1 screen.
5. Approve structural wireframes and behavior/state specifications before visual styling.
6. Create and approve the shared Design System, then apply it to each Stage 1 screen.
7. Reconcile every row and workflow against this inventory before running D-130.

