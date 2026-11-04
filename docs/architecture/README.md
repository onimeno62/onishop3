# Architecture documentation

## Approved baseline

The product design records these owner-approved architectural choices:

- Flutter with one codebase; Android first, followed by Windows and web.
- Offline-first operation with a local SQLite database (Drift is an example, not a final package selection).
- UUID identifiers, creation/update timestamps, and soft-delete metadata to support possible future synchronization.
- Inventory balances derived from stock movements rather than directly edited totals.

See [the product design](../product/design.md), especially section 5, and [the decision log](../decisions/decisions.md) for the authoritative scope and later decisions.

## Detailed design draft

The database design package consists of:

- [Technical architecture and database design](technical-architecture-database-design.md) — application architecture and module boundaries.
- [Detailed database schema proposal](database-schema-v1.md) — logical entities, columns, relationships, constraints, indexes, and transaction boundaries.
- [Database schema review](database-schema-v1-review.md) — identified integrity, accounting, inventory-costing, and lifecycle risks.
- [WAC algorithm proposal](weighted-average-cost-algorithm-v1.md) and [event ordering contract](weighted-average-cost-event-ordering-v1.md) — weighted-average costing, deterministic replay, returns, and backdated events.
- [Payment and settlement ledger](payment-settlement-ledger-v1.md) — payment instruments, custody/settlement accounts, allocations, cheques, and journal posting.
- [Database implementation contract](database-schema-v1-implementation-contract.md) — cross-document decisions for real foreign keys, store ownership, account mapping, transaction boundaries, constraints, and migration order.

These documents are design proposals. Owner decisions in `decisions.md` remain authoritative; a proposal in an architecture document does not silently become a product decision.

## Still to be designed and validated

The logical and cross-module design is documented, but executable DDL and migration scripts have not yet been produced or run. Before production implementation, complete the owner decisions listed in the implementation contract, run the Android SQLite/Drift/SQLCipher technical spikes, create the versioned migrations and seed account mappings, and execute integrity, concurrency, replay, backup/restore, and financial reconciliation tests. Do not treat an unexecuted migration or unrun test as validated.
