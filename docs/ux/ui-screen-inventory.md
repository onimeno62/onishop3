# Stage 1 UI Screen Inventory — Baseline

**Status:** Initial inventory; requires screen-by-screen verification and owner approval  
**Platform:** Android-first, mobile-first, Persian RTL  
**Source of truth:** Product design, development stages, approved decisions, and linked UX artifacts  
**Purpose:** Establish complete screen coverage before final visual design and the D-130 pre-implementation audit.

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
| Intro / onboarding pages | Product design §27; D-062/D-063 | Product flow defined; screen-level wireframes/UI to verify |
| Optional demo environment selection and confirmation | Product design §27 | Product flow defined; screen-level states to verify |
| Demo data deletion preview and confirmation | Product design §27 | Safety rules defined; screen-level UX/UI to verify |
| Guided store setup wizard | Product design §27 | Product requirements defined; screen-level UX/UI to verify |
| Home dashboard | dashboard-and-navigation.md | Structure and key decisions approved; detailed wireframe/UI incomplete |
| Smart assistant card / alerts | dashboard-and-navigation.md | Behavior principles defined; screen states and final UI to verify |
| Main bottom navigation | dashboard-and-navigation.md | Navigation rule approved; final visual component/UI to verify |
| More / grouped destinations | dashboard-and-navigation.md | Structure partly defined; detailed screen and states to complete |
| Global search and notifications, if included in Stage 1 | Product design and decisions | Stage boundary and screen design to verify |

### B. Products and pricing

| Screen / surface | Source artifact | Initial design status |
|---|---|---|
| Product list | product-list.md | UX decisions documented; full approved wireframe/UI to verify |
| Product quick-add | product-form.md; product-list.md | Requirements documented; standalone flow/wireframe to verify |
| Product create form | product-form.md | Form structure and decisions documented; final UI incomplete |
| Product edit form | product-form.md | Shared form rules documented; edit-specific states to verify |
| Product details — overview | product-details.md | Structure and behavior documented; visual UI incomplete |
| Product details — inventory | product-details.md | Section behavior documented; visual UI incomplete |
| Product details — prices | product-details.md; product-pricing.md | Requirements documented; final UI incomplete |
| Product details — units and barcodes | product-details.md | Section behavior documented; final UI incomplete |
| Product details — variants | product-details.md; product-categories-variants-warehouses.md | Requirements documented; final UI incomplete |
| Product details — movements and related documents | product-details.md | Section behavior documented; final UI incomplete |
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
| Inventory receipt form | inventory-receipt-and-warehouse-transfer.md | Workflow documented; visual UI to complete |
| Inter-warehouse transfer form | inventory-receipt-and-warehouse-transfer.md | Workflow documented; visual UI to complete |
| Transfer dispatch / destination receipt | inventory-receipt-and-warehouse-transfer.md | States documented; screen/dialog coverage to verify |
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
| Reports destination / category landing | financial-dashboard-and-reports.md; dashboard-and-navigation.md | Navigation decision approved; landing screen UI to verify |
| Debtors report | Stage 1 scope; person-account-ledger-and-reconciliation.md | Screen-specific UX artifact/coverage to verify |
| Financial dashboard drill-down destinations | financial-dashboard-and-reports.md | Entry and drill-down rules documented; target screen coverage to verify |
| Manual backup creation | Product design §21 | Product requirements defined; screen UI incomplete |
| Backup restore and safety confirmation | Product design §21 | Safety requirements defined; screen UI incomplete |
| App lock / unlock | Product design §21 and §27 | Product requirements defined; screen UI incomplete |
| Settings relevant to Stage 1 | Product design; dashboard/navigation | Screen inventory and visual UI incomplete |

### H. Stage 1 minimal expense capability and peripherals

| Screen / surface | Source artifact | Initial design status |
|---|---|---|
| Simple cash expense entry (D-097 only) | expenses-and-recurring-expenses.md; development/stages.md | Scope constrained to simple finalized cash expense; dedicated screen/entry point to verify |
| Barcode scan interaction / permission / fallback | Product design §22 | Product capability defined; UI states to verify |
| Receipt preview / print options | Product design §22 | Product requirement defined; screen and error states to verify |

## 3. Explicit Stage 1 exclusions

Do not accidentally pull these into the Stage 1 screen inventory as implementation commitments:

- Comprehensive expenses, unpaid/partial/multi-stage expenses, recurring schedules, and expense analytics — Stage 2.
- Independent full Profit & Loss report — Stage 2; Stage 1 may show conditional profit in the sales report under D-128.
- Advanced pricing formulas — Stage 2.
- Rule-based assistant beyond the approved Stage 1 local/basic behavior — follow stage scope.
- PSP file reconciliation and live POS integration — later stages.
- Multi-store, multi-user, cloud synchronization, Windows, and web — later stages.

## 4. Initial observations and known gaps

1. The UX repository contains many substantial module specifications, but the documents vary in maturity: some define approved behavior, some contain proposals/open questions, and some contain a complete mobile wireframe.
2. The sales report is explicitly recorded as having an approved full mobile-first wireframe. This does not mean its final visual UI is complete.
3. Dashboard and navigation decisions are approved, but the detailed dashboard wireframe and final UI remain incomplete.
4. POS has an initial pattern/wireframe, but the complete end-to-end flow—including mixed settlement and all exceptional states—still requires consolidation.
5. Settings, backup/restore, app lock, reports landing, debtors report, and several list/detail/form surfaces need explicit screen-level inventory and design.
6. The current UX index is a module-document index, not a verified one-to-one screen register. The next pass must split multi-screen artifacts into individually trackable screens and confirm each one against Stage 1.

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
