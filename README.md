# oniShop — Store Management App

oniShop is an offline-first store and warehouse management application. The approved product design specifies Flutter, Android first, followed by Windows and web. (The GitHub repository slug stays `onimeno62/onishop3`; the official product name is **oniShop**.)

## Documentation map

- [Product design](docs/product/design.md)
- [Documentation index](docs/README.md)
- [Architecture notes](docs/architecture/README.md)
- [Business rules and agent skill](skills/store-business-rules/SKILL.md)
- [Decision log and history through D-116](docs/decisions/decisions.md)
- [Development stages](docs/development/stages.md)
- [UX and localization rules](skills/store-business-rules/references/persian-ui.md)
- [Original source archive and import notes](incoming/README.md)

## Project status

The approved product design, staged delivery plan, store-business-rules skill, and decision history through D-116 are maintained in this branch. Business-rule reference documents contain the current operational rules. Open technical details remain subject to design and review before implementation.

## Working principles

1. Preserve approved product decisions; do not silently reinterpret them.
2. Treat the product design, latest approved decisions, and their maintained specialist business-rule documents as the sources of truth.
3. Do not invent requirements to fill gaps; keep unresolved questions visible.
4. Do not claim a feature, test, or integration exists until implemented and verified.
5. Keep secrets, credentials, personal data, generated binaries, and local environment files out of Git.

## Open repository decisions

- **License:** not selected. No license file is added until the owner chooses the intended reuse and distribution terms. Do not assume a license from the repository contents.
- **Automation:** this branch currently contains documentation and project guidance, not a Flutter package or executable test suite. Add CI when there is a stable, repository-owned validation command; avoid a workflow that cannot yet validate the project meaningfully.
