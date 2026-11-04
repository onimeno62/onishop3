# Unified Database Core Design — Stage 1

- Date: 2026-11-04
- Status: **Owner-approved logical design (2026-11-04). Executable database work is authorized within the database-only scope recorded in `database/IMPLEMENTATION_PLAN.md`; unresolved decisions remain gated.**
- Scope: Logical SQLite core for the single-store, single-user, offline-first Stage 1.
- Sources of truth: approved product design, development stages, decision log, and mandatory store-business-rules references.
- Input: technical proposals in PR #2, branch design/database-schema-v1. Those proposals do not override owner decisions.

## 1. Intent

Create one coherent relational model connecting operational documents, stock, purchase/sales returns, payments, person accounts, and double-entry accounting. The design reconciles the earlier documents/typed-lines model with the later business-events/document-lines contract. It also separates quantity provenance from financial valuation.

**Core invariant:** one finalized operation has one immutable operational document and a traceable posting event. Its stock, settlement, person-account, and journal effects commit in one SQLite transaction. Balances are derived from immutable entries, never edited directly.

## 2. Goals and non-goals

### Goals
- One canonical document root and one canonical line root, with typed extensions for document-specific fields.
- A separate immutable business-event root for finalization, reversal, idempotency, and effect linkage.
- Real foreign keys, including composite store ownership keys; no polymorphic source_type/source_id references.
- Exact Rial money, scaled integer quantities, Jalali business dates, and separate UTC system timestamps.
- Store-wide weighted-average cost (WAC) across warehouses, as required by D-111.
- FIFO quantity provenance solely to identify the origin and remaining returnable quantity of purchased goods. FIFO is not the costing method.
- Atomic, idempotent posting; immutable posted journals; reversal/correction instead of destructive edits.
- Stage 1 negative stock disabled (D-116).

### Non-goals
Multi-branch operation, synchronization, negative stock, independent warehouse cost pools, multi-currency, full Stage 2 expense management, automatic bank reconciliation, and UI implementation.

### Anti-goals
- No editable stock/person/cash/account balance columns as sources of truth.
- No cashbox posting for card, cheque, card-clearing, or in-transit funds.
- No FIFO valuation or FIFO-derived COGS.
- No in-place rewrite of finalized documents, posted journals, or historical costAtSale.
- No REAL/FLOAT for money or exact stock quantities.

## 3. Approaches considered

1. **Separate table per document type plus polymorphic references:** rejected because the database cannot enforce real foreign keys across source_type/source_id.
2. **Shared documents and document_lines roots, typed detail tables, and a separate business_events root:** recommended. It gives lifecycle and effect records stable FK targets without duplicating line sources of truth.
3. **Independent domain tables without shared roots:** rejected because numbering, audit, idempotency, correction, and cross-domain links become repetitive and fragile.

For supplier returns, two models were considered:
- FIFO as the valuation method: rejected because it conflicts with approved WAC.
- FIFO only for quantity-origin tracking, with WAC retained for value: **approved by the user in this conversation**.

## 4. Approved invariants

| Area | Contract |
|---|---|
| Money | INTEGER Rial in storage; Toman default display; no floating point (D-103, D-011) |
| Financial rounding | Preserve precision until final recording; deterministic remainder allocation (D-014, D-107) |
| Quantity | Integer-scaled, precision per product/unit; reject excess fractional digits without hidden rounding (D-104) |
| Dates | Jalali date-only business dates; separate UTC system timestamps (D-106) |
| Costing | WAC shared across all store warehouses by default (D-111) |
| Sales return | Link original sale line and restore at its original costAtSale (D-003) |
| Supplier return | Link original purchase; return basis must respect original purchase terms (D-016) |
| Quantity provenance | FIFO only for tracking purchase-origin quantities and return eligibility; WAC remains valuation method (owner confirmation in this conversation) |
| Negative stock | Disabled in Stage 1, no UI switch (D-116) |
| Accounting | Every finalized financial event posts a balanced journal atomically (D-114) |
| Periods | Monthly default; controlled correction/reopen with audit (D-115) |
| Deletion | Posted documents, movements, payments, and journals are reversed, never deleted |
| Local DB security | Optional, off by default; SQLCipher and random 256-bit key in secure storage if enabled (D-109/D-112) |
| Backup | Independently optional encryption; AES-256-GCM and Argon2id target (D-113) |

## 5. Proposed logical model

### 5.1 Store and master data
- stores, warehouses.
- products, categories, brands, units, product_unit_conversions, product_barcodes, product_prices.
- persons and person_roles; one person may be both customer and supplier. The built-in cash customer has no person account.
- store_modules, feature overrides, versioned industry profiles, and effective configuration snapshots. Disabling a module hides/rejects new operations but never deletes history.

### 5.2 Documents and lines
- **documents** is the sole operational-document root: store_id, document type, lifecycle status, final number, Jalali document/effective dates, counterparty, warehouse, source/correction/reversal links, totals, and provenance.
- **document_lines** is the sole operational-line root: document_id, optional product, scaled quantity, unit and conversion snapshot, price, discount/tax/cost allocations, Rial amounts, and required historical snapshots.
- One-to-one typed detail tables (for example sales_document_details, purchase_document_details, return_document_details, transfer_document_details, expense_document_details) hold fields specific to each document type.
- Any specialized line table references document_lines by a real FK; parallel sales_lines/purchase_lines must not become duplicate sources of truth.
- Final document numbers are allocated atomically at finalization. Voided numbers are retained and never reused.

### 5.3 Business events and effects
- **business_events** is an append-only root for finalization, reversal, and correction: store_id, document_id, event type, stable event sequence, idempotency key, effective date, recorded UTC timestamp, actor, schema/algorithm version, reversal_of_event_id, and checksum.
- Drafts/proformas create no business event and no stock, account, or journal effects.
- Effect tables reference business_events and, where needed, document_lines using real FKs.
- Finalization event and all its effects commit in one transaction. A unique idempotency key prevents duplicate posting on retry.

### 5.4 Stock ledger and FIFO origin provenance
- **stock_movements** is the append-only physical quantity ledger by product and warehouse. On-hand is derived from posted movement sums.
- **inventory_origin_layers** records quantity provenance. A purchase layer references the original purchase line. Opening stock and positive adjustments may also create origin layers, but they are not supplier-returnable unless linked to an eligible purchase line.
- **inventory_origin_allocations** records quantity assigned from a layer to an outbound/consuming movement. Sales and negative adjustments consume eligible layers in FIFO order: effective receipt date, then stable finalization sequence, then unique ID as tie-break.
- Warehouse transfer creates equal/opposite movements and transfers origin allocations from source warehouse to destination warehouse atomically; it does not erase purchase provenance.
- A sales return restores the origin allocations consumed by the original sale line. Cumulative returned quantity cannot exceed the original sold quantity net of prior returns.
- A supplier return may consume only the remaining eligible quantity of layers linked to the same purchase line. Previously sold/consumed or already returned quantity is not returnable again.
- Origin layers are a **quantity ledger only**. Their acquisition unit cost must never be used as FIFO COGS or valuation. Financial value is calculated by WAC events.
- Remaining layer quantities must be reconstructible from receipts, consumption, sales returns, transfers, and supplier returns. Any cached remaining quantity is derived and rebuildable.

### 5.5 WAC cost ledger
- **stock_cost_pools**: exactly one active shared pool per store in Stage 1.
- **stock_cost_events**: append-only quantity/value deltas with effective Jalali date, recorded UTC timestamp, stable sequence, source business event, algorithm version, and reversal link.
- **stock_cost_snapshots**: rebuildable snapshots of quantity, total cost, exact average numerator/denominator, and calculation version.
- Sale finalization stores costAtSale on the original sales line. Later WAC replay must not mutate historical costAtSale or posted journals in place.
- Sales returns restore inventory value using original costAtSale.
- Supplier-return value must follow an approved WAC cost-event rule linked to the original purchase and its allocations; it must not use FIFO layer cost.

### 5.6 Payments, custody accounts, and general ledger
These are three separate concepts:
1. **payments/payment_components:** receipt/payment instruction, amount, method, reference, status, and split components.
2. **financial_accounts:** actual custody/settlement locations such as cashbox, bank, card clearing, cheque receivable/payable, and in-transit. A cashbox is a specific financial-account type.
3. **ledger_accounts/journal_entries/journal_lines:** accounting chart and double-entry postings. Financial accounts map to ledger accounts through versioned mappings; they are not the same entity.

- payment_allocations link components to invoices, installments, or other obligations.
- Overpayment follows D-110: customer credit or separate pending liability, never revenue.
- Card-reader receipt first enters card clearing; bank settlement is a separate transfer. It is never cashbox money.
- Received cheque is a separate receivable instrument. Receipt may settle the invoice, while bank collection is a separate event. A bounced cheque reverses settlement and reopens customer debt; it does not delete the sale.
- Issued cheque remains an obligation until bank settlement.
- Versioned account_mappings map event types/roles to ledger accounts. Finalization is rejected if no valid mapping exists.
- Posted journal entries/lines are immutable; total debit_rial must equal total credit_rial.

### 5.7 Person accounts, periods, numbering, audit
- Person balances are derived from ledger entries and allocations; no editable balance source exists.
- financial_periods hold non-overlapping Jalali date ranges and open/closed status. Reopening requires authority, reason, and audit.
- numbering_sequences allocate numbers atomically during finalization.
- audit_events capture important before/after values, actor, time, and reason. Audit is not a substitute for business_events or journals.
- Attachments use explicit link tables with real FKs, not polymorphic source references.

## 6. Data and relationship rules

- UUID identifiers stored as TEXT; all store-scoped domain tables include store_id.
- Parent tables expose UNIQUE(store_id,id); child references use composite FOREIGN KEY(store_id,parent_id).
- Polymorphic source_type/source_id references are prohibited. Use explicit FKs or dedicated link tables with a constraint that validates the selected target.
- Money uses INTEGER Rial and *_rial column names. REAL/FLOAT is prohibited.
- Quantity uses scaled INTEGER with per-product/unit precision and exact numerator/denominator conversion snapshots. No fixed six-decimal cap is approved.
- Business dates are Jalali year/month/day fields with range checks and full calendar validation in the PersianDate domain type.
- System timestamps are UTC epoch microseconds in INTEGER.
- Posted ledgers are append-only. Master data uses archive and optimistic versioning.
- Local invariants use CHECK, UNIQUE, partial indexes, and protective triggers. Cross-row and atomic invariants are enforced in transaction services and tests.

## 7. Required atomic transaction boundaries

Each operation below is one transaction; any failure rolls back every effect:

1. **Finalize sale:** validate module/period/number; enforce non-negative stock; create business event; finalize document; write stock movements, FIFO origin allocations, WAC issue, costAtSale, receivable/payment allocations, and journal.
2. **Finalize purchase:** create event; write stock movement and purchase origin layer; write WAC receipt using landed cost; write payable/payment and journal.
3. **Sales return:** enforce cumulative return cap; link original sale; restore original origin allocations and costAtSale; post account/journal effects.
4. **Supplier return:** enforce remaining quantity in the original purchase-origin layers; write stock exit, WAC value event, supplier payable/credit/refund, tax/cost reversals, and journal.
5. **Warehouse transfer:** write equal/opposite movements and transfer origin allocations atomically; shared WAC pool does not change.
6. **Receipt/payment:** write payment, components, allocations, financial-account movement, person ledger, and journal.
7. **Cheque bounce:** record bounce event, reverse settlement, reopen customer debt; preserve original sale.
8. **Period close/reopen:** serialize against finalization; record reconciliation snapshot and audit.
9. **Correction/cancellation:** create linked reversal event and inverse effects; retain original document/event/journal.

## 8. Technical proposals (not owner decisions)

- SQLite with foreign_keys enabled, short transactions, and a deliberate busy-timeout/WAL policy validated against backup requirements.
- Composite store_id foreign keys on all store-owned relationships.
- Append-only FIFO provenance allocations; any remaining-quantity cache is derived and rebuildable.
- Exact integer/rational arithmetic and overflow checks; rounding only at the D-014 recording boundary.
- Protective triggers for immutable ledgers and simple local invariants; cross-row logic in domain transaction services.
- Drift, SQLCipher, crypto packages, and Argon2id parameters are selected only after Android technical spikes. This document does not claim a final package selection.

## 9. Owner decisions — approved 2026-11-04

All ten decision gates below were explicitly approved by the owner and recorded as D-117 through D-126 in `docs/decisions/decisions.md`. Approval closes the product-policy questions; it does **not** mean the corresponding calculations, seeds, or database behaviors have already been implemented or verified.

| Former gate | Approved rule | Decision |
|---|---|---|
| OPEN-01 | WAC order: effective Jalali date, stable finalization sequence, unique ID tie-breaker | D-117 |
| OPEN-02 | Backdated purchase requires dependency preview; never silently rewrite posted costAtSale/journals; linked adjustment in open period | D-118 |
| OPEN-03 | FIFO limits eligible return quantity only; WAC values the return; reverse original allocated discounts/landed costs proportionally and handle recoverable tax separately | D-119 |
| OPEN-04 | Positive adjustment uses current pool WAC; if no valid pool cost exists, user supplies unit cost and reason; post to mapped adjustment account | D-120 |
| OPEN-05 | Per-product/unit precision, scaled integers, reject excess precision/overflow; no fixed six-decimal cap until cross-platform technical validation | D-121 |
| OPEN-06 | Simple traceable cheque transfer/endorsement is in Stage 1; complex multi-intermediary/bank automation is deferred | D-122 |
| OPEN-07 | Seed a generic, versioned, configurable Stage 1 chart and event mappings; no industry-specific financial rules or invented tax rates | D-123 |
| OPEN-08 | Manual card settlement in Stage 1 through clearing account; gross, net, fee, partial and aggregated settlements are explicit | D-124 |
| OPEN-09 | Numbering resets annually by store + document type + Jalali year; finalized/void numbers are never reused | D-125 |
| OPEN-10 | Default allocation is oldest due first, with deterministic tie-breaks and user override; never mix customer and supplier obligations | D-126 |

### Implementation gates still required

- D-117..D-126 must be translated into executable transaction rules, schema constraints/seeds where appropriate, and automated tests.
- D-121's numeric ceiling remains a technical validation task; do not invent a maximum or silently clamp values.
- D-123 requires a reviewed generic chart/mapping seed before financial finalization can be enabled.
- D-122 and D-124 require end-to-end lifecycle and settlement tests; the current schema being able to store events is not proof that workflows are complete.
- D-118 replay/correction must preserve immutable historical postings and respect D-115 closed-period controls.

## 10. Risks and controls

- **FIFO over-allocation:** concurrent or duplicate returns could over-consume a layer. Enforce in the same transaction with idempotency and aggregate eligibility checks.
- **FIFO/WAC confusion:** provenance quantities and valuation amounts live in separate tables and APIs; no FIFO layer cost may feed COGS.
- **Historical rewrite:** replay never edits posted journals or historical costAtSale; it emits linked adjustments.
- **Cross-store references:** composite foreign keys cover every store-owned relationship.
- **Retry duplication:** unique idempotency keys protect business events and source effects.
- **Unbalanced journals:** reject finalization without a valid mapping and balanced journal.
- **Numeric precision:** exact integer/rational arithmetic; reject overflow before persistence.
- **Period race:** serialize close against finalization and test competing transactions.

## 11. Design acceptance criteria

Before DDL, verify that:
- One document and one line root serve every operational document type.
- Draft/proforma create no stock, receivable/payable, settlement, or journal effects.
- Finalization and reversal are atomic and idempotent.
- Stock is derived from movements and cannot go negative in Stage 1.
- FIFO is used only for origin quantity; WAC remains the valuation method.
- Supplier returns cannot exceed unconsumed eligible quantity from the original purchase; sales returns cannot exceed the original sale.
- Sales returns restore original costAtSale.
- Every posted journal is balanced and immutable.
- Card/cheque funds are not misclassified as cash; overpayments are not revenue.
- All store-scoped relationships use composite foreign keys.
- Per-product/unit precision and Jalali calendar validity are enforced.
- Schema versioning and safe migration/backup compatibility are specified and separately tested.

## 12. Next steps

1. Owner reviews and approves this design and its open decisions.
2. After approval, write a separate implementation plan and request plan review.
3. After plan approval, implement SQLite DDL, initial migration, seeds, and constraint/transaction tests using TDD.
4. Run migrations and tests against real SQLite; then perform Android spikes for Drift/SQLCipher and precision.
5. Do not claim Flutter, Drift, SQLCipher, or Android validation until those checks are actually run.

**Design decision status: owner-approved on 2026-11-04.** Implementation and verification remain separate work items.
