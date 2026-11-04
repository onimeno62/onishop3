# Architecture documentation

## Approved baseline

The product design records these owner-approved architectural choices:

- Flutter with one codebase; Android first, followed by Windows and web.
- Offline-first operation with a local SQLite database (Drift is an example, not a final package selection).
- UUID identifiers, creation/update timestamps, and soft-delete metadata to support possible future synchronization.
- Inventory balances derived from stock movements rather than directly edited totals.

See [the product design](../product/design.md), especially section 5, and [the decision log](../decisions/decisions.md) for the authoritative scope and later decisions.

## Detailed design draft

See [the technical architecture and database design draft](../superpowers/specs/2026-11-04-technical-architecture-database-design.md). It is awaiting owner approval; proposed implementation details in that document are not approved decisions until accepted.

## Still to be designed

Detailed module boundaries, application layers, database schema and migrations, synchronization protocol, dependency choices, threat model, and deployment architecture must be specified and reviewed before implementation. Do not treat an example library or future sync-readiness as an approved implementation detail.
