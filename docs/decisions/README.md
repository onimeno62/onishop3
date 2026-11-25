# Decision records

The canonical decision history is [decisions.md](decisions.md), currently recorded through D-148. Keep this file concise as a chronological record and index; maintain the current operational rule in its relevant specialist document.

## Where current rules live

Keep the structure intentionally small. Do not create one file or folder per decision.

- [Product design](../product/design.md): product scope, feature behavior, and user-facing requirements.
- [Calculations](../../skills/store-business-rules/references/calculations.md): money, rounding, invoice totals, installment allocation, cost, profit, and pricing.
- [Stock and accounts](../../skills/store-business-rules/references/ledger.md): stock movements, warehouses, persons, payments, cheques, expenses, and document lifecycle.
- [Security](../../skills/store-business-rules/references/security.md): local data protection, backup/restore, app lock, privacy, and permissions.
- [Persian UI](../../skills/store-business-rules/references/persian-ui.md): RTL, Jalali dates, Persian formatting, and localization.

The decision log preserves the complete chronological record. The linked specialist documents hold the current operational rules. Update the relevant existing document when a decision changes; add a new specialist document only when none of these can reasonably own the subject.

## Maintenance

- Preserve decision IDs and approved wording.
- Add new decisions with the next unused ID.
- Mark superseded decisions explicitly; do not delete historical decisions.
- Link decisions to affected product, architecture, business-rule, and UX documents.
- **Index note (2026-11-25):** the progress header inside `decisions.md` still names D-143 as the latest recorded decision, while the log itself records through D-148 (verified 2026-11-25). The next edit of `decisions.md` should correct that one line to the actual latest ID. No decision was reopened or changed by this note.
