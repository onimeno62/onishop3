# Agent and contributor instructions

## Source of truth
- Treat explicitly approved decision records as authoritative for product and business behavior.
- Do not invent requirements to fill gaps. Mark unknowns as open questions.
- When source documents conflict, preserve both references, describe the conflict, and request or record a resolution; do not silently choose one.
- Do not renumber or rewrite approved decision records without an explicit instruction.

## Documentation organization
- Product intent and scope belong in `docs/product/`.
- Architecture and technical boundaries belong in `docs/architecture/`.
- Business invariants and operational rules belong in `docs/business-rules/`.
- UX, accessibility, RTL, and localization guidance belong in `docs/ux/`.
- Decision history belongs in `docs/decisions/`.
- Milestones and delivery plans belong in `docs/development/`.
- Reusable agent procedures belong in `skills/`.

## Engineering rules
- Confirm the application stack from authoritative project materials before adding framework-specific files or commands.
- Prefer small, reviewable changes with clear commit messages.
- Do not commit secrets, credentials, personal data, local settings, build outputs, or dependency caches.
- Do not claim code, tests, migrations, or integrations were executed unless they were actually run.
- Preserve data integrity, auditability, and financial correctness as first-class constraints when implementing store operations.

## Change workflow
- Work on a feature or chore branch; do not make routine changes directly on `main`.
- Update relevant documentation with implementation changes.
- For behavior changes, identify the affected decision records and business rules.
- Run only the checks supported by the confirmed project stack, and report exactly what passed or was not run.
