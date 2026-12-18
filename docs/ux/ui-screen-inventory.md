# Stage 1 UI Screen Inventory — Baseline

**Status:** Working screen register; historical status labels are not proof of current incompleteness or completion. Reconcile each row against its owning artifact before handoff. Owner-approved scopes remain closed.  
**Platform:** Android-first, mobile-first, Persian RTL  
**Source of truth:** Product design, development stages, approved decisions, and linked UX artifacts  
**Purpose:** Track one-to-one screen coverage and evidence before the D-130 pre-implementation audit. Do not reopen approved decisions or compositions.

**Execution baseline:** Use [Stage 1 UX Completion Backlog](stage1-ux-completion-backlog.md) to prioritize only missing design work. Existing approved decisions and domain UX specifications must not be reopened. This inventory remains the screen-level status register; the backlog does not replace it.

**Visual baseline (D-133/D-146):** Stage 1 uses one shared primary skin guided by reference images 5 and 6 in `docs/` on `main` (image 5 for the Persian retail dashboard composition; image 6 for the calm, natural visual language). The four comparison variants are palette variations, not separate skins. Exact shared color tokens, typography and component measurements are approved by D-146 and maintained in `design-system-stage1.md`; per-screen application, component-state verification, Android device review and owner approval of each screen remain independently tracked. Current restrained elevation is sufficient. Real multi-skin customization is deferred to a later stage.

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
| App launch / initial loading and recovery | onboarding-stage1.md §§2, 4.1, 5–7; Product design §27; architecture/security requirements | First-launch, normal-launch, interrupted-setup and initialization-failure states are specified in onboarding-stage1.md §§4.1, 5 and 9.1. WF/Beh are approved under D-150; visual specification is approved under D-152. Lower-level database recovery remains an engineering/security dependency. |
| Intro / onboarding pages | onboarding-stage1.md; Product design §27; D-062/D-063 | WF/Beh are approved under D-150; visual specification is approved under D-152. |
| Optional demo environment selection and confirmation | onboarding-stage1.md; Product design §27 | Demo choice, store-type selection, explicit creation confirmation and Demo Home state are mapped in onboarding-stage1.md §§4.3–4.4 and 9.3; WF/Beh are approved under D-150 and visual specification under D-152. Demo-data isolation remains a domain/engineering gate. |
| Demo data deletion preview and confirmation | onboarding-stage1.md; Product design §27 | Preview, separate confirmation, unsafe-dependency blocking, failure recovery and direct transition to Guided Setup are mapped in onboarding-stage1.md §§4.5 and 9.4; WF/Beh are approved under D-150 and visual specification under D-152. Atomic deletion/recovery remains a domain/engineering gate. |
| Guided store setup wizard | onboarding-stage1.md; Product design §27 | Wizard frame, five setup steps, summary/finish and Home resume card are mapped in onboarding-stage1.md §§4.6–4.7 and 9.5–9.6; WF/Beh are approved under D-150 and visual specification under D-152. Import, app-lock and post-setup profile migration remain separately gated. |
| Home dashboard | home-dashboard-stage1.md; dashboard-and-navigation.md; financial-dashboard-and-reports.md | Structural composition and behavior in home-dashboard-stage1.md §11.1–§11.4 are approved under D-150; visual specification is approved under D-151. Four financial cards and semantics remain fixed; no new metric or action was added. |
| Smart assistant card / alerts | dashboard-and-navigation.md; smart-assistant-stage1.md | Stage 1 message scope, card/page wireframe, behavior and visual application are approved under D-150/D-153 in `smart-assistant-stage1.md` §§13–14; battery/CPU scheduling, message persistence and D-7 QA remain technical gates. |
| Main bottom navigation | dashboard-and-navigation.md | Five-slot model and configurable fourth destination are approved; apply the shared Design System and preserve the no-duplicate destination rule. No navigation redesign is open. |
| More / grouped destinations | more-menu-stage1.md; dashboard-and-navigation.md; D-132 | Independent destinations and IA direction are approved; the reconciled Stage 1 destination list and grouping in `more-menu-stage1.md` §9 are approved under D-150; visual specification is approved under D-152. More-local-search is deferred; help is limited to About/intro replay. |
| More — Backup Center entry and destination | backup-restore-stage1.md; more-menu-stage1.md; D-132 | Independent destination is approved. Detailed backup/restore flow remains Draft and implementation-blocked by the safety/security dependencies in `backup-restore-stage1.md`; see §2.G. |
| More — Smart Assistant destination | smart-assistant-stage1.md; dashboard-and-navigation.md; D-132 | Independent More destination, Stage 1 scope and destination-row visual are approved under D-150/D-153; no chat or write action is included. |
| Smart Assistant — dedicated page | smart-assistant-stage1.md; D-132 | Local modular architecture is approved under D-132; Stage 1 scope and WF/Beh/Visual are approved under D-150/D-153. Technical scheduling/persistence and D-7 QA remain open. |
| Settings — Smart Assistant controls | settings-stage1.md; smart-assistant-stage1.md; D-132 | Settings placement and the bounded control inventory/WF/Beh/Visual are approved under D-150/D-153 in `settings-stage1.md` §§14.10/14.13; D-7 QA remains. |
| Settings — SKU custom text-block builder | product-form.md; settings-stage1.md; D-132 | Capability direction and bounded custom text blocks are approved; exact character/line/block limits remain open in `settings-stage1.md` §13. |
| Global search and notifications, if included in Stage 1 | Product design and decisions | Not confirmed as Stage 1 destinations in the current approved scope. Do not create or count these as active screens; in-app search within Products/More and dashboard/assistant alert entry points remain distinct. |

### B. Products and pricing

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Product list | product-list.md; D-142; D-143 | Structural wireframe and Behavior/state/acceptance package are approved under D-142/D-143; D-144 adds the fixed invoice-summary bar and D-147 closes the remaining §11.4 interaction details. Shared tokens are approved under D-146; screen-specific visual application and owner visual review remain separate from structural/behavior approval. |
| Product quick-add | product-form.md §§1, 9; product-list.md | Four-field quick-add is an approved distinct path (name, category, base unit, default sale price); it must not be merged into the full form. Verify only its explicit entry/exit integration and visual application. |
| Product create form | product-form.md; D-134; smart-input-interaction.md; design-system-stage1.md; D-133 | Full-form information order, structural wireframe and behavior approved by owner (2026-11-14); visual UI proposal drafted and awaiting owner review; apply approved shared tokens from D-146 |
| Product edit form | product-form.md; D-134; smart-input-interaction.md; design-system-stage1.md; D-133 | Full-form information order, shared structural wireframe and behavior approved by owner (2026-11-14); shared visual UI proposal drafted and awaiting owner review; apply approved shared tokens from D-146 |
| Product details — overview | product-details.md; D-135 | Page frame and overview composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — inventory | product-details.md; product-inventory-entry-points.md; D-136 | Inventory composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — prices | product-details.md; product-pricing.md; D-137 | Prices composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — units and barcodes | product-details.md; product-form.md; D-138 | Units/barcodes composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — variants | product-details.md; product-categories-variants-warehouses.md; product-pricing.md; D-139 | Variants composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — movements | product-details.md; product-inventory-entry-points.md; D-140 | Stock-movements composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Product details — related documents/history | product-details.md; D-135; D-141 | Related-documents/history composition approved. Remaining work is limited to the enumerated details in product-details.md §§20.3–20.5; do not reopen the approved composition. |
| Category / tag / attribute management | product-categories-variants-warehouses.md §§1–4, 6–7 | The source rules and §8 screen compositions/behavior are owner-reviewed; visual specification in Package §18.6 was owner-approved on 2026-11-25. Preserve all approved rules. C-5 §7-1/§7-2 were closed by D-163/D-164 on 2026-12-17; §7-4 variant select/scan UX remains open for Module 5 and §7-5 location-based reporting remains outside approved Stage 1 scope. |
| Price selection during sale | product-pricing.md; sales-and-purchase-invoices.md | Three-level model, default precedence, customer-group/quantity rule priority and base-unit threshold behavior are documented. The selector must show the resolved price without duplicating calculation; the seven C-4 rules are closed by D-156…D-162. WF/Vis remain Draft pending separate composition and visual review. |

### C. Warehouses and inventory operations

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Warehouse context selection in stock workflows | product-inventory-entry-points.md §§2–6; inventory-receipt-and-warehouse-transfer.md | Product- and warehouse-origin context selection, preselection, validation, unavailable states and return-context preservation are specified. A standalone warehouse list/full warehouse-management navigation UX is explicitly out of scope in `product-inventory-entry-points.md` §10; do not track it as a missing Stage 1 screen. |
| Warehouse details — overview | warehouse-details.md §§2–5, 8, 10 | The warehouse-detail destination and five-tab model are the approved baseline. Remaining bounded UX details are the exact definitions of optional summary metrics and overflow-menu actions/confirmations (`§10`); visual tokens are shared UX-05 work. Do not reopen the approved tab/navigation model. |
| Warehouse details — inventory | warehouse-details.md §§4.2, 7–8, 10 | Core search, approved stock filters, row density, and product/variant presentation are approved under D-150 §10.1; no advanced filter is added. Shared visual tokens are tracked once in UX-05. |
| Warehouse locations tree and management | warehouse-details.md §§4.3, 5, 8–10 | Hierarchy, location selection/breadcrumb context, create/edit, safe move, deactivate/reactivate and deletion safeguards are specified. Tree expand/collapse, search-result path behavior and node metadata/density remain proposals to complete only within `§10`; shared visual tokens are UX-05. |
| Internal location transfer form | warehouse-details.md §§9.1, 10 | The canonical document workflow and §10.2 field order, confirmation copy, and validation-error presentation are approved under D-150; transfer semantics remain unchanged. Visual styling is shared UX-05. |
| Inventory receipt form | inventory-receipt-and-warehouse-transfer.md | Stage 1 receipt lifecycle/domain rules and §11 structural/behavior mapping were included in the owner's 2026-11-25 approval of 25 UX-06 surfaces; visual specification in Package §18.9 was owner-approved on 2026-11-25. Technical ledger/atomicity clarifications are separate. |
| Inter-warehouse transfer form | inventory-receipt-and-warehouse-transfer.md | Two-step dispatch/receipt lifecycle and §12 structural/behavior mapping were included in the owner's 2026-11-25 approval of 25 UX-06 surfaces; visual specification in Package §18.10 was owner-approved on 2026-11-25 (the dispatch/destination/discrepancy presentation row remains Draft pending owner review). Status labels/layout remain Proposed; technical in-transit/atomicity clarifications remain separate. |
| Transfer dispatch / destination receipt | inventory-receipt-and-warehouse-transfer.md | Structural wireframes and behavior/state mappings were owner-approved on 2026-11-25 as part of UX-06 §12; visual specification was owner-approved in Package §18.10 on 2026-11-25. Technical in-transit ledger representation and status-label/layout proposals remain open. |
| Stocktake creation and counting | stocktake-and-adjustment.md | Stage 1 stocktake UX is approved; detailed visual styling is explicitly outside that artifact and is applied through the shared Design System. Remaining clarifications are domain/implementation, not an open product workflow. |
| Stocktake review and finalization | stocktake-and-adjustment.md | Review, difference handling and finalization safeguards are approved UX; implementation/domain clarifications remain with engineering and domain owners. |
| Inventory correction / reversal | inventory-document-corrections.md | Stage 1 correction/reversal UX and product decisions are approved; implementation/domain clarifications remain. Visual styling is explicitly outside the owning artifact. |
| Inventory report — current stock | inventory-report.md | Stage 1 report UX baseline approved; visual application follows the shared Design System. |
| Inventory report — movements | inventory-report.md | Stage 1 report UX baseline approved; visual application follows the shared Design System. |
| Inventory report — alerts | inventory-report.md | Stage 1 report UX baseline approved; visual application follows the shared Design System. |

### D. Sales, POS, invoices, and fulfillment

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Sales entry / POS | product design; collapsible-checkout-bar.md | Connected POS screen flow and integrated state mapping were owner-approved within the 25 UX-06 surfaces on 2026-11-25; visual specification in Package §18.8 was owner-approved on 2026-11-25. Preserve the approved collapsible payment summary/fixed action bar; do not close payment-dialogs §9 cases. |
| POS product search / barcode scan | product-list.md; barcode-and-receipt-device-states-stage1.md | Product-list search and add behavior is approved under D-143; scanner permission/fallback/error interactions remain Draft in the device-state UX. Map the handoff without changing product-list behavior. |
| POS cart and line editing | collapsible-checkout-bar.md; sales-and-purchase-invoices.md | Approved checkout pattern covers collapsible payment summary and fixed action bar. Cart line-editing and invoice-draft integration must be reconciled with the approved invoice workflow; do not duplicate payment logic. |
| Checkout summary and fixed action bar | collapsible-checkout-bar.md | Behavior is approved: collapsible payment summary and persistent final-action bar above bottom navigation. Only shared Design System application remains; do not reopen its structure or behavior. |
| Payment and mixed settlement dialogs | payment-dialogs.md | Shared receipt/payment patterns and allocation behavior are documented. POS integration remains to map; open cases are only those named in `payment-dialogs.md` §9 (including partial cheque collection and supplier advance/accounting naming). |
| Sales invoice draft / create | sales-and-purchase-invoices.md §§3–9 | The ten workflow decisions in §9 are the approved baseline, including direct invoices, order linkage/cardinality, timing, quantity caps, payment allocation and historical price snapshots; do not treat the legacy questions in §2 as still-open where §9 resolves them. Editor visual specification (Package §2.7) and finalized details visual specification (§2.8) were owner-approved on 2026-11-25. Statutory fields, correction taxonomy, backdating, discount/tax/rounding and payment edge cases remain open in §9. |
| Sales invoice details | sales-and-purchase-invoices.md §§4–9 | Finalized detail composition and behavior were owner-approved on 2026-11-25; visual specification in Package §2.8 was owner-approved on 2026-11-25. Preserve §9 and do not invent tax or legal correction-document fields. |
| Sales invoice list / search / filters | sales-and-purchase-invoices.md §§2, 6–8; product design | List composition and behavior were owner-approved on 2026-11-25; D-150 selects a trailing per-row overflow menu for the three existing actions. Visual specification/review remains pending; preserve source navigation and separate invoice/payment statuses. |
| Sales order list / create / details | purchase-and-sales-orders.md §§2, 4–7 | Screen-level list/create/details compositions and behavior were owner-approved on 2026-11-25; visual specification in Package §18.2 was owner-approved on 2026-11-25. Preserve the approved order lifecycle and proposed status-label boundary. |
| Fulfillment / delivery form | sales-fulfillment-and-delivery.md §§2–9 | Form/history compositions and behavior were owner-approved on 2026-11-25; visual specification in Package §18.3 was owner-approved on 2026-11-25. Preserve single-stock-source, atomic posting and POS handover boundaries. |
| Partial fulfillment and history | sales-fulfillment-and-delivery.md §§3–9; purchase-and-sales-orders.md §4 | History/detail presentation and behavior were owner-approved on 2026-11-25; visual specification in Package §18.3 was owner-approved on 2026-11-25. Preserve cumulative caps and stock-posting rules. |
| Customer sales return | purchase-and-sales-returns.md §§2, 4–8 | Create/review/result compositions and behavior were owner-approved on 2026-11-25; visual specification in Package §18.4 was owner-approved on 2026-11-25. Preserve the separation from financial settlement and do not add automatic refunds. |
| Sales report — overview | sales-report.md | Complete mobile-first wireframe, six metrics, filters, behavior and conditional-profit presentation approved by owner (2026-11-13); shared visual tokens are tracked in Design System. |
| Sales report — invoices | sales-report.md | Invoice view and behavior are included in the owner-approved Sales Report package; apply shared visual tokens without reopening the report decisions. |
| Sales report — products | sales-report.md | Product view and behavior are included in the owner-approved Sales Report package; apply shared visual tokens without reopening the report decisions. |
| Sales report — customers | sales-report.md | Customer view and behavior are included in the owner-approved Sales Report package; apply shared visual tokens without reopening the report decisions. |

### E. Purchases and supplier workflows

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Purchase order list / create / details | purchase-and-sales-orders.md §§2–3, 5–7 | List/create/details structure and behavior were owner-approved on 2026-11-25 (Package §17); visual specification in §18.11 was owner-approved on 2026-11-25. Lifecycle labels in orders §3.3 remain Proposed; preserve multi-receipt and quantity rules. |
| Purchase invoice draft / create | sales-and-purchase-invoices.md §§3–9 | The ten workflow decisions in §9 are the approved baseline, including direct invoices, order linkage/cardinality, timing, quantity caps, payment allocation and historical price snapshots; do not treat the legacy questions in §2 as still-open where §9 resolves them. Visual specification was owner-approved on 2026-11-25 in Package §18.1. Statutory fields, correction taxonomy, backdating, discount/tax/rounding and payment edge cases remain open in §9. |
| Purchase invoice details / list | sales-and-purchase-invoices.md §§2–9 | Purchase invoice list/details compositions and behavior were owner-approved on 2026-11-25; visual specification in Package §18.1 was owner-approved on 2026-11-25. Preserve §9 decisions; do not infer tax/legal document fields. |
| Purchase receipt from invoice | inventory-receipt-and-warehouse-transfer.md | Receipt lifecycle supports multiple partial receipts and is approved at domain level; the receipt composition/behavior was included in the owner's 2026-11-25 approval of the 25 UX-06 surfaces (Package §11), and the purchase-receipt-from-invoice visual application is drafted in inventory-receipt-and-warehouse-transfer.md §7.1 and remains Draft. The partial-receipt document model and opening-inventory reason codes remain open. |
| Supplier return | purchase-and-sales-returns.md §§2–3, 5–8 | Supplier-return create/review/result compositions and behavior were owner-approved on 2026-11-25; visual specification in Package §18.5 was owner-approved on 2026-11-25. Do not infer supplier payment or credit settlement from stock return. |
| Purchase payment / allocation | payment-dialogs.md; person-account-ledger-and-reconciliation.md | Supplier-payment dialog and person-ledger classifications are documented; exact supplier entry route, allocation review and resulting cash/bank/ledger navigation remain to be mapped. Source-listed payment questions stay open. |
| Purchase report — overview | purchase-report.md | Stage 1 purchase-report UX baseline approved; visual application uses the shared Design System. |
| Purchase report — invoice / receipt / product views | purchase-report.md | Views and reporting behavior are covered by the approved Stage 1 purchase-report UX baseline; apply shared visual tokens without reopening report semantics. |

### F. People, accounts, payments, and cheques

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| People list / search / filters | person-account.md §§2.1, 3 | People-list wireframe and behavior were owner-approved on 2026-11-25; visual specification in Package §18.7 was owner-approved on 2026-11-25. Preserve role model; contact sync/reminders remain unapproved proposals. |
| Person create / edit form | person-account.md §2.2; Product design §§14–15; D-165 | Person-form wireframe and field-level behavior were owner-approved on 2026-11-25; visual specification in Package §18.7 was owner-approved on 2026-11-25. Preserve one-time contact selection; contact linking/sync and reminders remain out of Stage 1 scope. Opening balance is the D-165 one-time financial event (at creation or the one-time no-activity action), never an ordinary editable profile field. |
| Person account — statement | person-account.md §§3–4.3, §10; person-account-ledger-and-reconciliation.md §§2–4, 8–10 | Structural composition is approved under D-150 and visual specification is approved under D-151. The eight ledger/reconciliation decisions and authoritative-balance, date-basis, filter, chronology, empty/stale/error and source-link rules remain closed; financial AC and D-7 device/accessibility QA remain separate gates. |
| Person account — invoices | person-account.md §§4.4, 10; person-account-ledger-and-reconciliation.md §§5, 8–10 | Structural composition is approved under D-150 and visual specification is approved under D-151. Preserve invoice row fields, settlement states, payment links, role-separated customer/supplier context and source-document drill-down; financial AC and D-7 device/accessibility QA remain separate gates. |
| Person account — installments | person-account.md §§4.5, 10; payment-dialogs.md §§4, 8.2, 9–10 | Structural composition is approved under D-150 and visual specification is approved under D-151. Preserve schedule summary, status/due-date filters, installment row values and preselected «دریافت قسط» flow; partial cheque collection remains unavailable under C-3c. Financial AC and D-7 device/accessibility QA remain separate gates. |
| Person account — cheques | person-account.md §§4.6, 10; cash-bank-checks-and-reconciliation.md §§6, 9–11; D-006/D-007/D-122/D-127 | Structural composition is approved under D-150 and visual specification is approved under D-151. Preserve received/issued separation, cheque lifecycle vs debt-settlement status, source links, current holder, event history and effective-policy snapshot. Do not add partial collection or alter supplier-endorsement treatment; D-7 device/accessibility QA remains open. |
| Person account — profile/info | person-account.md §§2.2, 4.7, 10; D-165 | Structural composition is approved under D-150 and visual specification is approved under D-151. Preserve profile fields, roles, contacts, notes, default price/credit limit, archive state and period-scoped summaries; a posted D-165 opening balance and financial history are not directly editable or deletable from profile — corrections use the linked auditable path. Contact linking/sync and configurable reminders remain outside Stage 1. D-7 device/accessibility QA remains open. |
| General receipt dialog / flow | payment-dialogs.md §§2–3, 6–8.1, 9–10; person-account-ledger-and-reconciliation.md §§5–6 | Shared form, visible/revisable oldest-due allocation, review/confirmation and mobile wireframe are already documented. D-110/D-115 classifications and approved cheque policy remain closed. Only the source-listed partial-cheque-collection question applies to this receipt surface; the cashbox insufficiency and supplier-overpayment questions belong to the supplier-payment surface. |
| Installment receipt dialog / flow | payment-dialogs.md §§4, 6–8.2, 9–10; person-account.md §4.5 | Specific installment preselection, suggested remaining amount, partial receipt, excess handling, check-policy snapshot, mobile wireframe and resulting account/instalment behavior are documented. D-110/D-115 are not open decisions. The only relevant unresolved case is partial cheque collection; keep it unavailable/undecided until separately approved. |
| Supplier payment dialog / flow | payment-dialogs.md §§5–8.3, 9–10; person-account-ledger-and-reconciliation.md §§5–6 | Supplier-payment form, proposed advance/independent-overpayment classification, oldest-due allocation, review and mobile wireframe are documented. Preserve D-115's supplier-advance distinction. Remaining source-listed questions are exact naming/accounting mapping for independent supplier overpayment, insufficient cashbox balance for cash payment, and partial cheque collection; do not present any unresolved mapping as approved. |
| Cashbox and bank account management | cash-bank-checks-and-reconciliation.md | Stage 1 Finance navigation, account contexts and twelve UX decisions are approved; individual screen visual application remains to be mapped to the shared Design System. |
| Cheque lifecycle and events | cash-bank-checks-and-reconciliation.md; D-006; D-007; D-122; D-127 | Stage 1 cheque lifecycle UX and policy boundaries are approved; do not reopen them. Validate each listed state against the owning spec during screen-level mapping. |
| Bank reconciliation | cash-bank-checks-and-reconciliation.md | Stage 1 manual reconciliation behavior and immutable snapshot safeguards are approved; supported import format and implementation compatibility remain engineering/domain dependencies. |

### G. Reports, backup, and app security

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Reports destination / category landing | reports-landing-stage1.md §§2–8; financial-dashboard-and-reports.md §§4–7; D-131 | Landing grouping and destination are approved. Sales, purchase and inventory report specs already define their views, filters, source drill-down and return behavior; do not recreate those details here. Remaining landing-level gaps are cross-report entry/return integration verification, whether Stage 1 has an independent cash-flow report or only financial-dashboard drill-down, and whether recent/saved reports are supported by the existing shared infrastructure. Debtor aging remains separately bounded by UX-02. |
| Debtors report — overview, aging groups, customer list and person drill-down | debtors-report-stage1.md; product design §18; person-account-ledger-and-reconciliation.md | UX remains Draft. UX-02 owner decision is limited to aging basis/instalment behavior; historical balance source is a financial/technical dependency. Do not show definitive overdue-day buckets until both are resolved. |
| Financial dashboard drill-down destinations | financial-dashboard-and-reports.md | Four financial summary cards and their drill-down semantics are approved; map each card to its canonical cash/bank/check holding screen and preserve the metric scope. No new financial metric is implied. |
| Manual backup — configuration, encryption choice, destination, progress and result | backup-restore-stage1.md §§1–4, 6–10; Product design §21; D-023/D-113; D-132 | The configuration, per-file encryption choice and warning, destination/note, progress/result, history and failure states already have a text wireframe and acceptance criteria. The independent Backup Center destination is approved; do not treat the flow as absent. Remaining status is Draft pending owner review/shared UX-05 visual application, with implementation blocked by the exact security/engineering dependencies in §10 (format/versioning, Argon2id/AES-GCM, integrity validation, and safe recovery). |
| Backup restore — file selection, temporary validation, conflict preview, emergency backup, atomic replacement and result | backup-restore-stage1.md §§5–10; Product design §21; D-023/D-025 | The restore sequence, temporary validation, full/selected scope, conflict preview, emergency backup, atomic replacement, result and failure states are already specified in the text wireframe and acceptance criteria. Remaining status is Draft pending owner review/shared UX-05 visual application; implementation remains blocked by the §10 security/engineering dependencies, including conflict policy, key handling, integrity validation and atomic recovery tests. |
| App lock — setup, unlock, timeout, privacy cover and recovery/error states | app-lock-stage1.md; D-057; Product design §21 | UX draft exists; owner decisions on failed-attempt/recovery policy and scope of privacy masking remain open, alongside Android security/lifecycle validation. |
| Settings landing and groups | settings-stage1.md §§2–14; D-131/D-132 | Overall grouping and landing structure are approved. B-3 group-detail composition is partially approved under D-150; Settings search is included per product design §20; assistant controls are bounded by D-150. SKU limits remain Proposed and profile migration remains Draft/Blocked; device checks remain D-7. Preserve the approved landing structure and do not add settings or modules beyond the source. |
| Store profile and basic information settings | settings-stage1.md; Product design §27; D-063 | Post-setup profile changes must not be exposed as an unrestricted simple form. Migration impact preview and safe transition behavior remain blocked pending explicit design/approval. |
| Regional display settings (currency, language, calendar, digits) | settings-stage1.md; D-011/D-056/D-103 | Approved controls, WF/Beh and D-146 visual specification are recorded in settings-stage1.md §§14.4/14.14 under D-154. Stored monetary/date values are never rewritten; D-7 QA remains. |
| Optional module toggles and dependency states | settings-stage1.md; Product design §5; D-063 | Approved Stage 1 module list, dependency behavior and D-146 visual specification are in settings-stage1.md §§14.7/14.15 under D-150/D-154; SKILL rule 9 remains mandatory. Do not infer new modules. |
| Navigation slot and home dashboard customization | settings-stage1.md; financial-dashboard-and-reports.md; Product design §13 | Configurable fourth navigation destination is approved; detailed setting controls and safe preview/apply/cancel behavior remain Draft. Preserve the fixed Home/Sales/Products/More destinations. |
| Theme and appearance settings | settings-stage1.md; D-055; D-133 | Light/Dark/System behavior and one-skin Stage 1 boundary are approved. The single D-146 Skin and Light/Dark/System visual specification are approved under D-154; no palette selector or custom color is available in Stage 1. D-7 QA remains. |

### H. Stage 1 minimal expense capability and peripherals

| Screen / surface | Source artifact | Current evidence / bounded follow-up |
|---|---|---|
| Simple cash expense entry (D-097 only) | simple-cash-expense-stage1.md §§1–10; D-097; development/stages.md | The single cash-paid expense flow, text wireframe, validation, preview, posting result, correction and failure states are documented; keep the full expense module in Stage 2. Remaining §10 gates are the authoritative available-cash definition, balanced D-114 mapping, atomic/idempotent expense+payment+cash movement, approved Stage 1 categories, local attachment/backup handling and D-115 closed-period correction. Owner review and shared visual application remain; implementation is blocked until those gates are resolved. |
| Barcode scan interaction / permission / fallback | barcode-and-receipt-device-states-stage1.md §§1–3, 7–9; Product design §22; D-030 | Camera and keyboard-wedge scan flows, permission denial/permanent denial, unavailable camera, low light, unknown/ambiguous/duplicate barcode, archived product, repeated scan, focus and interrupted-session states are specified in the text wireframe. Remaining §9 work is real-device permission/USB/Bluetooth validation and checking external-scanner behavior across the named Stage 1 flows; final owner review remains. Do not add unsupported scanner integrations. |
| Receipt preview / print options | barcode-and-receipt-device-states-stage1.md §§1, 4–9; Product design §22 | Receipt preview, 58/80 mm selection, Bluetooth/USB ESC/POS flow, progress/result, reprint safety and optional drawer behavior are specified. Remaining §9 items are real printer model/protocol tests, Android permission/background compatibility, exact receipt/label content and layout, saved/default printer policy, and the driver-level definition of an unknown print result. Final owner review remains; do not imply live POS/PSP integration. |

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

1. D-131 through D-148 are approved within their recorded scopes. Do not list those approved scopes as unfinished or request the same approval again.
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
| Warehouse context selection in stock workflows | product-inventory-entry-points.md §§2–6; inventory-receipt-and-warehouse-transfer.md |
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
| Sales order/fulfillment | Create order → details → partial/full fulfillment → remaining balance/history → close/cancel remainder | Order and fulfillment route mapping/behavior were owner-approved 2026-11-25; visual applications drafted in Package §18.2–§18.3 remain Draft. Do not change approved lifecycle rules. |
| Sales return | Original invoice → select eligible lines/quantities → disposition → financial settlement route → finalize → linked history | Return lifecycle and product decisions are documented. Connect original invoice, return, disposition, finalization and linked history screens under UX-06; financial settlement remains a separate approved action, not an automatic refund. |
| Purchase/order/receipt | Supplier → purchase order → purchase invoice → one or more physical receipts → payment/allocation → source history | Purchase/order, invoice, receipt and payment rules are documented in their owning artifacts. UX-06 must connect list/create/detail, one-to-many receipts, allocation and source history; do not infer that a domain spec alone approves each screen composition. |
| Supplier return | Original purchase/receipt → eligible lines and disposition → financial adjustment → finalize → linked history | Supplier-return source selection, eligible lines, disposition, finalization and linked history were owner-approved 2026-11-25; visual application drafted in Package §18.5 remains Draft. Preserve stock/settlement separation. |
| Receive customer payment | Person/invoice/installment → receive dialog → method(s)/allocation → finalize → account/cheque history | General and installment receipt fields, allocation preview/revision, mobile text wireframes and account-ledger reconciliation rules are documented. Map the three existing entry contexts to the same shared dialog and preserve source links. The account-page composition remains proposed; partial cheque collection is the only receipt-specific open policy case. Do not reopen D-110/D-115 or the approved cheque policy. |
| Pay supplier | Supplier obligation → payment method(s)/allocation → finalize → supplier ledger and bank/cash effect | Supplier-payment fields, allocation/review sequence, mobile text wireframe and ledger/cash-bank trace are documented. Map the existing supplier-obligation entry to that flow. Preserve D-115; the remaining source-listed open questions are independent-overpayment naming/accounting mapping, insufficient cashbox balance for cash payment, and partial cheque collection. |
| Cheque lifecycle | Register/receive → pending → clearance/transfer/bounce events → reversal where valid → event history | Stage 1 cheque lifecycle UX and policy boundaries are approved in `cash-bank-checks-and-reconciliation.md` and linked decisions. Reconcile the register/list, detail, event and confirmation surfaces in §2; do not reopen lifecycle semantics. |
| Cash/bank control | Cashbox/bank overview → transfer or count/reconciliation → review/post → traceable ledger result | Preserve the approved account, paired-transfer, cash-count, check and reconciliation safeguards in `cash-bank-checks-and-reconciliation.md` §§2–11. The remaining UX-06 work is one-to-one mapping of the cash/bank/transfer/reconciliation screens and dashboard entry/return routes to those specified behaviors, followed by shared UX-05 visual application. A supported bank-statement import format remains a separate technical dependency; do not add live bank feeds. |
| Reports and drill-down | Reports landing → select report/period/date basis → metric/list → exact source records → return preserving context | Landing structure is approved under D-131. Sales report drill-down/return behavior is owner-approved; purchase and inventory reports already define source records and view behavior. B-5 route/return integration is verified in reports-landing-stage1.md §9; «پایان روز» is included per product design §18 and D-150. Saved-report infrastructure remains D-4; device verification remains D-7. Debtor aging remains separately bounded by UX-02; do not redesign report metrics or views. |
| Simple cash expense | Authorized entry point → amount/reason/cashbox/date → review → atomic finalization → expense and cash movement trace | The single D-097 flow has a text wireframe, validation, review, correction and failure states. Owner review and the exact §10 dependencies remain: authoritative available-cash definition, D-114 mapping, atomic/idempotent expense+payment+cash posting, approved categories, local attachment/backup handling and D-115 correction. Full Expenses remains Stage 2. |
| Backup/restore | More → Backup Center → create/history/validate → select/validate backup → explicit restore confirmation → safe result/recovery | Independent Backup Center destination is approved under D-132. Create/history/restore flows, text wireframe, conflict preview, emergency backup, atomic replacement and failure states are documented; owner review/shared UX-05 visual application remain. Implementation is blocked by the security/engineering gates in `backup-restore-stage1.md` §10; do not treat those technical gates as missing screens. |
| App protection | Setup lock → unlock → timeout/re-entry → recovery/error handling | Setup, unlock, timeout, privacy cover and failure states have a text wireframe and acceptance criteria. Remaining owner decisions are failed-attempt/temporary-lock and recovery policy, exact masking scope, and whether an extra password for sensitive operations is Stage 1; Android Keystore/biometric/lifecycle and brute-force-resistance checks remain technical security gates. |
| Receipt/scan peripherals | Request permission → operate → success/no match/denied/unavailable → manual fallback or retry → print result | Camera/keyboard-wedge scan and receipt-print flows, exception states and text wireframes are documented. Remaining source-listed work is owner review; real ESC/POS model and Android permission/USB/Bluetooth tests; receipt/label content/layout; saved/default printer policy; unknown-print-result definition; and scanner behavior across the named flows. Do not imply unsupported device compatibility or live POS/PSP integration. |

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
2. Apply the already-approved shared visual baseline from D-146 to each screen that lacks its screen-specific visual specification; verify component states and device constraints without reopening shared tokens or creating additional skins.
3. Continue the one-to-one screen reconciliation under UX-06 using §2, this supplemental surface index, and each owning artifact. Correct only demonstrably stale statuses; mark rows Ready/Closed where no source-backed gap exists.
4. Treat the cross-module reconciliation in [Stage 1 end-to-end workflow map](stage1-end-to-end-workflow-map.md) §10 as closed under UX-07. Continue mapping connected screen paths under UX-06; do not reopen the seven resolved questions.
5. Run the read-only D-130 audit only after its entry criteria are met, then present its evidence-based Go / Conditional Go / No-Go result for owner review.
6. No main implementation handoff before Blockers are resolved/dispositioned and the owner explicitly approves the final audit report.

## 7. UX-06 one-to-one reconciliation register (2026-11-25 pass)

**Status:** Working register produced under the delegated UX-06 reconciliation task; recorded per §1 vocabulary for every in-scope row. Evidence basis: each row's owning artifact as read on this branch, plus the new screen-level package [Stage 1 UX-06 Screen Compositions](stage1-ux06-screen-compositions.md) (short name: **UX-06 Package**) covering the source-listed missing compositions. Rows linked to the UX-06 Package have their structural wireframe and behavior/state mapping in the cited package section. On 2026-11-25 the owner approved those two dimensions for all 25 surfaces covered by Package §§2–12 and §17. On 2026-11-25 the owner approved the visual specifications in Package §§2.7–2.8 and §§18.1–18.11 (16 rows). On 2026-11-26, D-149 records owner approval of all 32 Class B D-146 visual drafts plus Product List §12; the 33 corresponding rows below now record Vis=Approved. Sales Invoice List remains Draft because its approved actions now have a selected trigger (D-150), but the corresponding visual specification/review is still pending. The §18.12 device rendering/accessibility checks remain outstanding. The original 22-surface delegated dispositions and preserved open items are recorded in [Stage 1 UX-06 Screen Compositions §16](stage1-ux06-screen-compositions.md). These approvals do not approve implementation readiness. Where a row's gap is an owner decision or engineering/security dependency, it stays Open/Blocked with the exact source reference.

Status codes: Req = Product requirement; Spec = UX specification; WF = Structural wireframe; Beh = Behavior and states; Vis = Visual UI; AC = Acceptance criteria; HO = Implementation handoff. Values use §1 vocabulary; `Pkg §n` in the evidence column points to the corresponding UX-06 Package section. For the 25 surfaces in §§2–12 and §17, WF and Beh are Approved by the owner (2026-11-25). Vis is Approved for the original 16 rows (Package §§2.7–2.8 and 18.1–18.11) plus the 33 rows approved under D-149 on 2026-11-26; Sales Invoice List remains Draft pending visual specification/review of the D-150 per-row overflow-menu trigger. Other Draft/Missing rows retain their exact upstream or owner-decision dependencies.

### 7.A App shell, onboarding, and home

| Screen / surface | Req | Spec | WF | Beh | Vis | AC | HO | Evidence / remaining gap |
|---|---|---|---|---|---|---|---|---|
| App launch / initial loading and recovery | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | onboarding-stage1.md §§4.1, 5 and 9.1; WF/Beh approved D-150; visual approved D-152; DB recovery remains engineering/security dependency |
| Intro / onboarding pages | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | onboarding-stage1.md §§4.2 and 9.2; WF/Beh approved D-150; visual approved D-152; D-7 QA remains |
| Demo environment selection/confirmation | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | onboarding-stage1.md §§4.3–4.4 and 9.3; WF/Beh approved D-150; visual approved D-152; D-7 QA remains |
| Demo data deletion preview/confirmation | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | onboarding-stage1.md §§4.5 and 9.4; WF/Beh approved D-150; visual approved D-152; domain deletion safety remains separate |
| Guided store setup wizard | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | onboarding-stage1.md §§4.6–4.7 and 9.5–9.6; WF/Beh approved D-150; visual approved D-152; profile/import/app-lock gates remain |
| Home dashboard | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | home-dashboard-stage1.md §11.1–§11.4 approved for structure/behavior under D-150; D-146 visual specification approved under D-151 in §12; D-7 QA remains; no new metrics/actions |
| Smart assistant card / alerts | Approved | Partial | Approved | Approved | Approved | Partial | Not ready | smart-assistant-stage1.md §§13–14; D-150 message scope and D-153 WF/Beh/Visual approved; battery/CPU/message persistence and D-7 remain |
| Main bottom navigation | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | dashboard-and-navigation.md §7; D-146 visual application drafted; five-slot structure preserved; owner visual approval 2026-11-26 (D-149). |
| More / grouped destinations | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | more-menu-stage1.md §§9–10; destination set/behavior approved D-150; visual approved D-152; no More search or Stage 2 destinations |
| More — Backup Center entry | Approved | Complete | Draft | Complete | Missing | Partial | Blocked | backup flows have text wireframe + AC (§2.G); Beh normalized "Draft"→Complete-as-drafted; §10 security/engineering gates (D-2) |
| More — Smart Assistant destination | Approved | Partial | Approved | Approved | Approved | Partial | Not ready | more-menu-stage1.md §10 and smart-assistant-stage1.md §13; D-150 route/scope and D-153 WF/Beh/Visual approved; no chat or write action |
| Smart Assistant — dedicated page | Approved | Partial | Approved | Approved | Approved | Partial | Not ready | smart-assistant-stage1.md §§13–14; D-150 scope and D-153 WF/Beh/Visual approved; technical schedule/persistence and D-7 remain |
| Settings — Smart Assistant controls | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | settings-stage1.md §§14.10/14.13; D-150 control scope, D-153 WF/Beh/Visual approved; D-7 QA remains |
| Settings — SKU custom text-block builder | Approved | Complete | Draft | Complete | Missing | Complete | Not ready | settings-stage1.md §14.5 drafted 2026-11-27 (register B-3); proposed limits (3 blocks × 12 chars, 2–6 digit sequence, 24 total) are explicitly Proposed and non-final until owner approval |
| Global search / notifications | Open | Missing | Missing | Missing | Missing | Missing | Not ready | Not confirmed as Stage 1 destinations; excluded from scope until product scope confirms |

### 7.B Products and pricing

| Screen / surface | Req | Spec | WF | Beh | Vis | AC | HO | Evidence / remaining gap |
|---|---|---|---|---|---|---|---|---|
| Product list | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | D-142/D-143/D-144/D-147 preserved; visual §12 owner-approved 2026-11-26 (D-149); existing 48dp cart action is explicit; no new gesture. |
| Product quick-add | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | product-form.md §§1,9,12.2; D-146 visual application drafted; preserve the separate four-field path; owner visual approval 2026-11-26 (D-149). |
| Product create form | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | D-134 structure/behavior preserved; D-146 visual application in product-form.md §12; owner visual approval 2026-11-26 (D-149). |
| Product edit form | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | shared D-134 form and D-146 visual application in product-form.md §12; owner visual approval 2026-11-26 (D-149). |
| Product details — overview | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | D-135 composition preserved; D-146 visual application in product-details.md §21.2; owner visual approval 2026-11-26 (D-149). |
| Product details — inventory | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | D-136 composition preserved; D-146 visual application in product-details.md §21.3; owner visual approval 2026-11-26 (D-149). |
| Product details — prices | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | D-137 composition preserved; D-146 visual application in product-details.md §21.4; owner visual approval 2026-11-26 (D-149). |
| Product details — units and barcodes | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | D-138 composition preserved; D-146 visual application in product-details.md §21.5; owner visual approval 2026-11-26 (D-149). |
| Product details — variants | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | D-139 composition preserved; D-146 visual application in product-details.md §21.6; owner visual approval 2026-11-26 (D-149). |
| Product details — movements | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | D-140 composition preserved; D-146 visual application in product-details.md §21.7; owner visual approval 2026-11-26 (D-149). |
| Product details — related documents/history | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | D-141 composition preserved; D-146 visual application in product-details.md §21.8; owner visual approval 2026-11-26 (D-149). |
| Category / tag / attribute management | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | domain rules and screen behavior approved; visual specification in Package §18.6 owner-approved 2026-11-25; C-5 §7-1/§7-2 closed by D-163/D-164 (2026-12-17); §7-4 variant select/scan remains open for Module 5; §7-5 location-based reporting remains outside approved Stage 1 scope; deletion policy and internal-move-history closed by A-5/A-6 |
| Price selection during sale | Approved | Complete | Draft | Complete | Draft | Partial | Not ready | C-4's seven pricing rules are closed by D-156…D-162 (2026-12-17); WF remains Draft because the owning spec's text wireframe is not separately composition-approved, and Vis remains Draft pending its separate visual review |

### 7.C Warehouses and inventory operations

| Screen / surface | Req | Spec | WF | Beh | Vis | AC | HO | Evidence / remaining gap |
|---|---|---|---|---|---|---|---|---|
| Warehouse context selection in stock workflows | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | product-inventory-entry-points.md §§2–6, 11; D-146 visual application drafted; owner visual approval 2026-11-26 (D-149). |
| Warehouse details — overview | Approved | Partial | Approved | Partial | Draft | Partial | Not ready | §10 metric-definition contract remains engineering dependency (D-11); warehouse overflow excluded under D-150; row stays Partial only for D-11 |
| Warehouse details — inventory | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | §10.1 approved under D-150: approved core filters only, row density and tree presentation; §12 visual specification Approved under D-151; D-7 QA remains |
| Warehouse locations tree and management | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | tree expand/search/node presentation approved under D-150; §12 visual application Draft pending owner review |
| Internal location transfer form | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | field order, confirmation copy and error presentation approved under D-150 on approved §9.1 semantics; §12 visual application Draft pending owner review |
| Inventory receipt form | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | lifecycle/domain rules and §11 wireframe/behavior approved 2026-11-25; visual specification owner-approved on 2026-11-25 in Package §18.9.; opening-inventory reason codes + partial-receipt model remain open |
| Inter-warehouse transfer form | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | two-step lifecycle and §12 wireframes/behavior approved 2026-11-25; visual specification owner-approved on 2026-11-25 in Package §18.10.; ledger representation §5.5.1 remains open |
| Transfer dispatch / destination receipt | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | inventory-receipt-and-warehouse-transfer.md §7.2; dispatch/destination/discrepancy visual draft; lifecycle labels and ledger clarifications remain open; owner visual approval 2026-11-26 (D-149). |
| Stocktake creation and counting | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | stocktake-and-adjustment.md §9; D-146 visual application drafted; owner visual approval 2026-11-26 (D-149); domain/implementation clarifications remain. |
| Stocktake review and finalization | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | stocktake-and-adjustment.md §9; review/result visual application drafted; owner visual approval 2026-11-26 (D-149). |
| Inventory correction / reversal | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | inventory-document-corrections.md §11; visual draft preserves linked reversal/reason/audit boundaries; owner visual approval 2026-11-26 (D-149). |
| Inventory report — current stock | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | inventory-report.md §10.2; D-146 visual application drafted; owner visual approval 2026-11-26 (D-149). |
| Inventory report — movements | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | inventory-report.md §10.3; D-146 visual application drafted; owner visual approval 2026-11-26 (D-149). |
| Inventory report — alerts | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | inventory-report.md §10.4; D-146 visual application drafted; owner visual approval 2026-11-26 (D-149). |

### 7.D Sales, POS, invoices, and fulfillment

| Screen / surface | Req | Spec | WF | Beh | Vis | AC | HO | Evidence / remaining gap |
|---|---|---|---|---|---|---|---|---|
| Sales entry / POS | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | connected POS flow and integrated behavior approved 2026-11-25; visual specification owner-approved on 2026-11-25 in Package §18.8.; payment-dialogs §9 cases remain open |
| POS product search / barcode scan | Approved | Complete | Approved | Partial | Draft | Partial | Not ready | D-143 approved; scanner §9 device validation engineering/QA |
| POS cart and line editing | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | collapsible-checkout-bar.md §11; D-146 visual application drafted; payment-dialogs §9 cases remain open; owner visual approval 2026-11-26 (D-149). |
| Checkout summary and fixed action bar | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | collapsible-checkout-bar.md §11; visual draft applies D-146 to approved collapsible summary/action pattern; owner visual approval 2026-11-26 (D-149). |
| Payment and mixed settlement dialogs | Approved | Complete | Draft | Complete | Draft | Partial | Not ready | payment-dialogs.md §9 named cases dispositioned 2026-11-27 as owner/financial decisions C-3a (insufficient cashbox), C-3b (supplier overpayment naming/mapping), C-3c (partial cheque collection); WF normalized from out-of-vocabulary "Complete" to Draft |
| Sales invoice draft / create | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | §9 ten decisions approved baseline; editor visual specification owner-approved on 2026-11-25 in Package §2.7; statutory/tax/backdating/discount clarifications remain open |
| Sales invoice details | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | same; visual specification in Package §2.8 owner-approved 2026-11-25; correction taxonomy open per §9.5 |
| Sales invoice list / search / filters | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | Owner approved visual direction on 2026-11-25 (Package §2.6); D-150 selects the per-row overflow menu for the three existing actions; visual specification Approved under D-151 in §11; D-7 QA remains |
| Sales order list / create / details | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | list/create/details structure and behavior approved 2026-11-25; visual specification owner-approved on 2026-11-25 in Package §18.2.; lifecycle labels remain Proposed |
| Fulfillment / delivery form | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | form/history structure and behavior approved 2026-11-25; visual specification owner-approved on 2026-11-25 in Package §18.3. |
| Partial fulfillment and history | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | history presentation and behavior approved 2026-11-25; visual specification owner-approved on 2026-11-25 in Package §18.3. |
| Customer sales return | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | create/review/result structure and behavior approved 2026-11-25; visual specification owner-approved on 2026-11-25 in Package §18.4. |
| Sales report — overview | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | sales-report.md §11; D-146 visual application drafted; six approved metrics and conditional profit preserved; owner visual approval 2026-11-26 (D-149). |
| Sales report — invoices | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | sales-report.md §11; invoice view visual draft; approved filters/date basis preserved; owner visual approval 2026-11-26 (D-149). |
| Sales report — products | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | sales-report.md §11; product view visual draft; purchased/fulfilled identity and quantity distinctions preserved; owner visual approval 2026-11-26 (D-149). |
| Sales report — customers | Approved | Complete | Approved | Approved | Approved | Complete | Not ready | sales-report.md §11; customer view visual draft; finalized sales/receipts/receivables distinctions preserved; owner visual approval 2026-11-26 (D-149). |

### 7.E Purchases and supplier workflows

| Screen / surface | Req | Spec | WF | Beh | Vis | AC | HO | Evidence / remaining gap |
|---|---|---|---|---|---|---|---|---|
| Purchase order list / create / details | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | Package §17 structure/behavior owner-approved 2026-11-25; lifecycle labels remain Proposed in orders §3.3; visual specification owner-approved (2026-11-25) |
| Purchase invoice draft / create | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | purchase invoice visual specification owner-approved on 2026-11-25 in Package §18.1.; §9 clarifications open |
| Purchase invoice details / list | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | same |
| Purchase receipt from invoice | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | inventory-receipt-and-warehouse-transfer.md §7.1; purchase-reference receipt visual draft; financial/cost fields remain excluded; owner visual approval 2026-11-26 (D-149). |
| Supplier return | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | create/review/result structure and behavior approved 2026-11-25; visual specification owner-approved on 2026-11-25 in Package §18.5. |
| Purchase payment / allocation | Approved | Complete | Draft | Complete | Draft | Partial | Not ready | payment-dialogs §9 supplier-relevant cases C-3a/C-3b/C-3c open; WF normalized from out-of-vocabulary "Complete" to Draft |
| Purchase report — overview | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | purchase-report.md §10; D-146 visual application drafted; separate invoice/receipt/payment date bases preserved; owner visual approval 2026-11-26 (D-149). |
| Purchase report — invoice / receipt / product views | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | purchase-report.md §10; three report-view visual applications drafted; invoice/receipt/stock distinctions preserved; owner visual approval 2026-11-26 (D-149). |

### 7.F People, accounts, payments, and cheques

| Screen / surface | Req | Spec | WF | Beh | Vis | AC | HO | Evidence / remaining gap |
|---|---|---|---|---|---|---|---|---|
| People list / search / filters | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | list structure/behavior approved 2026-11-25; visual specification owner-approved on 2026-11-25 in Package §18.7.; contact sync/reminders remain proposals |
| Person create / edit form | Approved | Complete | Approved| Approved| Approved | Complete | Not ready | form structure/behavior approved 2026-11-25; visual specification owner-approved on 2026-11-25 in Package §18.7.; contact linking/sync and reminders remain proposals |
| Person account — statement | Approved | Complete | Approved | Complete | Approved | Partial | Not ready | §4 structural composition approved under D-150; visual specification Approved under D-151 in §10; financial AC gates remain |
| Person account — invoices | Approved | Complete | Approved | Complete | Approved | Partial | Not ready | §4 structural composition approved under D-150; visual specification Approved under D-151 in §10; financial AC gates remain |
| Person account — installments | Approved | Complete | Approved | Complete | Approved | Partial | Not ready | §4 structural composition approved under D-150; visual specification Approved under D-151 in §10; partial cheque collection remains unavailable (C-3c); financial AC gates remain |
| Person account — cheques | Approved | Complete | Approved | Complete | Approved | Partial | Not ready | §4 structural composition approved under D-150; visual specification Approved under D-151 in §10; lifecycle rules unchanged; financial AC gates remain |
| Person account — profile/info | Approved | Complete | Approved | Complete | Approved | Partial | Not ready | §4 structural composition approved under D-150; visual specification Approved under D-151 in §10; financial AC gates remain |
| General receipt dialog / flow | Approved | Complete | Approved | Complete | Draft | Partial | Not ready | payment-dialogs.md §11 visual shell Draft; cashbox overdraw C-3a and partial-cheque C-3c remain open |
| Installment receipt dialog / flow | Approved | Complete | Approved | Complete | Draft | Partial | Not ready | payment-dialogs.md §11 visual shell Draft; partial cheque collection unavailable under C-3c |
| Supplier payment dialog / flow | Approved | Complete | Approved | Complete | Draft | Partial | Not ready | payment-dialogs.md §11 visual shell Draft; supplier-overpayment mapping C-3b remains open |
| Cashbox and bank account management | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | cash-bank-checks-and-reconciliation.md §13.1; visual application drafted; authoritative balance and masked identifiers preserved; owner visual approval 2026-11-26 (D-149). |
| Cheque lifecycle and events | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | cash-bank-checks-and-reconciliation.md §13.2; lifecycle/settlement visual separation drafted; no partial clearance added; owner visual approval 2026-11-26 (D-149). |
| Bank reconciliation | Approved | Complete | Approved | Complete | Draft | Partial | Not ready | cash-bank-checks-and-reconciliation.md §14 visual draft; import format remains D-9 |

### 7.G Reports, backup, and app security

| Screen / surface | Req | Spec | WF | Beh | Vis | AC | HO | Evidence / remaining gap |
|---|---|---|---|---|---|---|---|---|
| Reports destination / category landing | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | D-131 approved; B-5 route integration verified in reports-landing-stage1.md §9; «پایان روز» included per product design §18 and D-150; §10 visual specification Approved under D-151; saved-report infrastructure D-4 and device QA D-7 remain |
| Debtors report — overview/list/drill-down | Approved | Partial | Draft | Partial | Missing | Partial | Blocked | UX Draft; aging closed by D-145; historical balance source financial/technical dependency; definitive buckets presentation pending both |
| Financial dashboard drill-down destinations | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | financial-dashboard-and-reports.md §9; scope-preserving drill-down visual draft; owner visual approval 2026-11-26 (D-149). |
| Manual backup — configuration → result | Approved | Complete | Draft | Complete | Missing | Complete | Blocked | text wireframe + AC documented; owner review + §10 security/engineering gates |
| Backup restore — selection → result | Approved | Complete | Draft | Complete | Missing | Complete | Blocked | same restore sequence; §10 gates incl. conflict policy/key handling |
| App lock — setup/unlock/recovery | Approved | Partial | Draft | Partial | Missing | Partial | Not ready | failed-attempt/recovery policy and masking scope owner decisions; Android security gates |
| Settings landing and groups | Approved | Complete | Draft | Complete | Draft | Complete | Not ready | settings-stage1.md §14.18 visual draft for landing/index only; detailed group WF remains partial under B-3; SKU/profile controls excluded |
| Store profile and basic information settings | Approved | Complete | Draft | Complete | Missing | Complete | Blocked | safe-change flow drafted in settings-stage1.md §14.12 on 2026-11-27 (register B-3); stays Blocked pending owner approval of the flow and §10 security gates |
| Regional display settings | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | settings-stage1.md §14.14; approved controls/WF/Beh and D-146 visual spec under D-150/D-154; no stored date/money rewrite |
| Optional module toggles | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | settings-stage1.md §14.15; approved module list and SKILL rule 9; visual spec approved under D-154; D-7 QA remains |
| Navigation slot and home customization | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | settings-stage1.md §14.16; three fixed + one configurable slot and More; visual spec approved under D-154 |
| Theme and appearance settings | Approved | Complete | Approved | Complete | Approved | Complete | Not ready | settings-stage1.md §14.17; single D-146 Skin, Light/Dark/System only; visual spec approved under D-154 |

### 7.H Stage 1 minimal expense capability and peripherals

| Screen / surface | Req | Spec | WF | Beh | Vis | AC | HO | Evidence / remaining gap |
|---|---|---|---|---|---|---|---|---|
| Simple cash expense entry (D-097) | Approved | Complete | Approved | Complete | Approved | Complete | Blocked | simple-cash-expense-stage1.md §11; visual specification owner-approved 2026-11-26 (D-149); D-097 §10 financial/engineering gates remain; implementation Blocked. |
| Barcode scan interaction / permission / fallback | Approved | Complete | Approved | Complete | Draft | Partial | Not ready | barcode-and-receipt-device-states-stage1.md §10.1 visual draft; D-6 hardware and D-7 device QA remain |
| Receipt preview / print options | Approved | Complete | Approved | Complete | Draft | Partial | Not ready | barcode-and-receipt-device-states-stage1.md §10.2 visual draft; D-6 printer/content decisions and D-7 QA remain |

### 7.I Register summary and counting

Counts below were verified by script parsing of the family tables (9-column data rows) on 2026-11-25, superseding the earlier 96/38/5 tallies recorded before the owner's visual-approval pass.

- Register coverage: **94 screen rows** reconciled across families 7.A–7.H against their owning artifacts (family tables above).
- Visual UI (Vis) totals: **74 Approved** — 49 prior approvals plus 11 D-151, 6 D-152, 4 D-153 and 4 D-154 visual specifications — plus **12 Draft** and **8 Missing**.
- Draft-Vis rows whose **only** remaining gap is visual review (Draft Vis with Spec/WF/Beh/AC complete): **0 rows**. Sales Invoice List's visual specification was approved under delegated D-151; remaining Draft rows have explicit upstream or technical dependencies.
- Visual application disposition as of 2026-11-26: the owner approved all **32 Class B D-146 drafts** (D-149); the existing Product List visual §12 was also approved, with its already-specified separate 48dp cart action under D-143 and no new gesture. Thus 33 of the 34 rows whose only remaining gap was visual review are now Vis=Approved. Sales Invoice List remains Draft because the D-150 overflow-menu trigger still needs a visual specification/review; no new gesture or action is added.
- Rows with **package-drafted compositions**: **20 rows** map to the package's **25 screen surfaces** (several rows cover several package surfaces; see the counting note in Package §16). All 22 originally delegated surfaces carry their review dispositions ([Package §16](stage1-ux06-screen-compositions.md)); the three purchase-order surfaces are drafted in §17.
- The purchase-order row's prior `Pkg §4` label was corrected on 2026-11-25; list/create/details are drafted in Package §17 with owner-approved structure/behavior and visual specification (§18.11). Their lifecycle labels remain Proposed per the owning specification.
- Rows **Blocked by explicit engineering/security/financial gates** (More→Backup Center entry, manual backup, backup restore, debtors balance source, store-profile safe-change flow, D-097 expense gates): **6 rows**.
- Rows with **owner-bounded item gaps** (warehouse §10, more-menu §8, settings §13, home §8, reports-landing §8, assistant scope, pricing §7, categories §7): remaining item counts are cited per row in the tables and in the Package §14 open register.
- Approval state (refreshed 2026-11-26, D-149): WF and Beh are owner-Approved for the 25 package surfaces; Vis is owner-Approved for 49 rows; no row is Implementation-ready and every HO value stays "Not ready" or "Blocked" pending the owner's audit approval and the remaining visual/device review.
- **2026-11-27 reconciliation pass (Issue #16 Phase 1):** every §7 row was re-verified against its owning artifact and the new unified open-items register [stage1-ux06-open-items-register.md](stage1-ux06-open-items-register.md). Results: (1) every currently open UX-06 item now carries exactly one A/B/C/D disposition in that register (8 A closed-by-approved-source, 5 B completed as Drafts this pass, 16 C owner decisions, 11 D engineering/security/QA dependencies); (2) B-drafts were written into the owning artifacts (home-dashboard-stage1.md §11, settings-stage1.md §14, warehouse-details.md §10.1–§10.2, more-menu-stage1.md §9, reports-landing-stage1.md §9) with no approved status advanced anywhere; (3) ten rows carried out-of-vocabulary dimension values (8 WF "Partial"/"Complete"/"Proposed"; 10 Beh "Draft", two rows counted in both sets) and were normalized to the closest honest §1 value without advancing any approval (onboarding/More/backup behavior mappings that are complete as drafts became Beh=Complete; assistant rows whose §8 contract is only proposed became Beh=Partial); (4) rows whose open items were B-drafted this pass moved their Spec/Beh/AC dimensions to Complete-as-drafted (Home, 8 Settings rows, 3 warehouse rows); the warehouse-overview row stays Partial because its metric-contract (D-11) and overflow (C-6) items genuinely remain open; (5) Vis totals are unchanged: **49 Approved / 22 Draft / 23 Missing** across 94 rows; 0 rows Implementation-ready; the 6 Blocked rows stay Blocked. Onboarding §9 and the Sales Invoice List trigger were not modified (owner locks C-1/C-2).

**Register maintenance rule:** this §7 register is corrected only from owning-artifact evidence. A row advances from Draft to Approved only when the owner's approval of that row's package is recorded in the decision log or an owning document.

**Owner-delegated UX disposition (D-150, 2026-11-29):** onboarding WF/Beh are approved (Vis remains Missing); Home WF/Beh are approved (Vis remains Draft); More structure/behavior is approved (Vis remains Missing); warehouse inventory/tree/internal-transfer behavior is approved (Vis remains Draft); person-account §4 WF is approved (Vis remains Draft). Sales Invoice List's trigger is selected but its Vis status remains Draft until its visual specification is updated and reviewed. No row is Implementation-ready by this disposition.


**D-150 reconciliation (2026-11-29):** onboarding WF/Beh, Home WF/Beh, More WF/Beh, warehouse list/tree/transfer behavior, and person-account §4 WF are approved within their recorded scopes. Sales Invoice List's action trigger is selected but its visual specification remains Draft. Reports landing acceptance is Complete after the approved «پایان روز» composition. Settings search remains included per product design §20. No row is Implementation-ready; Visual totals remain 49 Approved / 22 Draft / 23 Missing.


**Batch 2 visual review (2026-11-29):** all 22 Draft-Vis rows were individually classified in `stage1-visual-application-batch2.md`. Seventeen received bounded D-146 applications; five remain held at upstream WF/Beh/AC or domain gates. Under delegated D-151, 11 visual specifications are now Approved; the remaining 11 stay Draft. Current totals: **60 Approved / 11 Draft / 23 Missing**; 0 Implementation-ready.


**D-151 visual status update (2026-11-29):** Home dashboard; Warehouse inventory; Warehouse locations tree; Internal location transfer; Sales Invoice List; all five Person Account surfaces; and Reports landing are Vis=Approved under delegated visual review. Bank reconciliation, barcode scan interaction, receipt preview/print and the three payment-dialog shells remain Draft; five additional Draft rows remain held by upstream gaps. D-7 QA is still mandatory and separate from visual-specification approval.


**D-152 visual status update (2026-11-29):** the five onboarding inventory surfaces and More/grouped destinations now have Visual UI Approved under delegated D-152. D-7 device/accessibility QA remains mandatory; demo-data isolation/deletion, import internals, app-lock, profile migration and backup security gates are unchanged. Current totals: **66 Approved / 11 Draft / 17 Missing**; zero Implementation-ready.


**D-153 Assistant update (2026-11-29):** Smart assistant card/alerts, More Assistant destination, dedicated Assistant page and Assistant Settings controls now have approved Stage 1 scope, WF/Beh and D-146 visual specification. D-7 QA and technical message scheduling/persistence remain separate. Current totals: **70 Approved / 11 Draft / 13 Missing**; zero Implementation-ready.


**D-154 Settings update (2026-11-29):** Regional display, optional module toggles, navigation/Home customization and Theme/appearance now have WF and D-146 visual specifications Approved under D-150/D-154. Settings landing/groups received a bounded landing-only visual Draft in §14.18; detailed group WF remains partial. Current totals: **74 Approved / 12 Draft / 8 Missing**; zero Implementation-ready.


**Visual-Missing triage (2026-11-29):** all eight remaining Visual=Missing rows and their exact upstream gates are documented in stage1-visual-missing-triage.md. No Missing row was promoted without a complete approved WF/Beh/security/data contract.


**2026-12-17 Module 3 gate update:** C-4 is closed by D-156…D-162; C-5 §7-1/§7-2 are closed by D-163/D-164. The Category/Tag/Attribute screen remains at its existing Approved visual status. Price Selection remains WF=Draft, Vis=Draft, AC=Partial and HO=Not ready; closing the domain decisions does not approve its unfinished composition/visual specification or advance implementation readiness. C-5 §7-4 remains attached to Module 5; §7-5 remains outside the approved Stage 1 scope.
