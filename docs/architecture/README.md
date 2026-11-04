# Architecture documentation

## Approved baseline

The product design records these owner-approved architectural choices:

- Flutter with one codebase; Android first, followed by Windows and web.
- Offline-first operation with a local SQLite database (Drift is an example, not a final package selection).
- UUID identifiers, creation/update timestamps, and soft-delete metadata to support possible future synchronization.
- Inventory balances derived from stock movements rather than directly edited totals.

See [the product design](../product/design.md), especially section 5, and [the decision log](../decisions/decisions.md) for the authoritative scope and later decisions.

## Detailed design draft

See [the technical architecture and database design draft](technical-architecture-database-design.md) for the application architecture and [the detailed database schema proposal](database-schema-v1.md) for tables, relationships, constraints, indexes, and transaction boundaries. Both are awaiting owner review; proposed implementation details in these documents are not approved decisions until accepted.

## Still to be designed

The logical database schema is now documented in a proposal. Executable DDL, migration scripts, synchronization protocol, dependency choices, threat model, and deployment architecture still require review and implementation planning before production use. Do not treat an example library or future sync-readiness as an approved implementation detail.
