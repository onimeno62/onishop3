---
name: store-business-rules
description: Mandatory business rules and invariants for the store and warehouse management app in this repository (money, invoices, discounts, tax, stock, weighted-average cost, profit, person accounts, cheques, installments, pricing formulas, Persian/RTL UI, security). Use this skill whenever you write, change, review or test ANY code, database schema, calculation, report, screen or UI text in this project, even for a small change. Read the matching reference file before touching that area.
---

# Store business rules

These rules come from the owner's approved design (`docs/product/design.md`) and later explicit decisions (`docs/decisions/decisions.md`). They protect against the errors that cost real money.
Apply later explicit owner decisions where their scope is clear, then the approved product design, then this skill's operational guidance. If the conflict or scope is unclear, **ask the owner**; do not guess. Record answers in `docs/decisions/decisions.md`.

## Non-negotiables

1. **Money calculations must be exact.** Never use binary floating-point for money, prices, discounts or tax. Persist monetary amounts as integer Rial in the database (D-103). Convert Toman/Rial exactly (1 Toman = 10 Rial); never use binary floating-point. Preserve intermediate precision. Apply rounding at the final recording stage in accordance with D-014.
2. **Stock is derived**, never edited. Quantity on hand = sum of stock movements per warehouse. Opening stock is an "initial entry" movement. Manual corrections are "adjustment" movements with a reason.
3. **Only final documents count.** Drafts and proformas change nothing: not stock, not accounts, not reports. Cancelled documents are excluded from reports.
4. **Nothing with history is deleted.** Invoices, purchases, expenses and persons are cancelled or archived, never deleted. Every cancel and edit needs a reason and keeps a change history.
5. **Cancel or edit of a final document = reverse its effects, then (for edit) register again.** Stock and accounts must return exactly to the previous state. This must be covered by tests.
6. **Every invoice line stores the cost at the time of sale.** Profit of old invoices never changes when prices change later.
7. **Calculation order is fixed** (see `references/calculations.md`): line discount, subtotal, final discount, tax on the discounted amount, rounding, payments, remainder.
8. **Prices are suggested, never silently applied.** When a purchase changes cost, new sale prices are suggested by the pricing method of each price; the owner confirms.
9. **Modules can be off.** If the cheque module is off, the "cheque" payment method, cheques tab and "new cheque" shortcut are hidden everywhere. If the installment module is off, the installment option and the installments tab are hidden. Data is kept and returns when the module is turned on again.
10. **Sync-ready data**: UUID ids, `created_at`, `updated_at`, soft-delete flag on every record.
11. **Business logic lives in pure Dart** (no Flutter imports) and is unit-tested first.

## Which reference to read

| You are touching | Read |
|---|---|
| Invoice totals, discounts, tax, payments, pricing formulas, profit | `references/calculations.md` |
| Stock, warehouses, cost, purchases, person accounts, cheques, installments, document lifecycle | `references/ledger.md` |
| Any screen, text, input field, date, number display | `references/persian-ui.md` |
| Storage, backup, permissions, contacts, app lock, exports | `references/security.md` |

## Stage discipline

Build only the stage you are in (`docs/development/stages.md`). Do not pull stage-2 or stage-3 features into stage 1.

## Decisions and unresolved assumptions

The canonical decision log is `docs/decisions/decisions.md`. Later explicit owner decisions in that log supersede earlier assumptions where their scope is clear. Do not implement an unresolved assumption as if it were approved.

### Approved decisions that supersede earlier assumptions

- **D-003 — Sales returns:** restore returned goods at the cost recorded for the original sold item; link the return to the original invoice line.
- **D-011 — Display currency:** the default displayed unit is **Toman**.
- **D-103 — Money storage unit:** persist monetary amounts as integer **Rial**. Convert exactly at the UI boundary (1 Toman = 10 Rial); D-014 continues to govern final-stage rounding.
- **D-104 — Quantity precision:** configure precision per product and unit of measure. Reject excess fractional digits rather than silently rounding; preserve exact quantity arithmetic. Examples are illustrative, not universal defaults.
- **D-014 — Financial rounding:** retain full calculation precision as far as practical and apply rounding at the final recording stage. Do not apply the old A2 half-up rounding at every line.
- **D-015 / D-105 — Purchase extra costs:** support allocation by line value, by quantity, or manually. The default is proportional to each invoice line's value; users may choose quantity-based or manual allocation per invoice.
- **D-106 — Dates and exports:** Jalali is the default calendar for business documents, due dates, tax dates and financial periods. Financial exports default to Jalali dates; Gregorian equivalents or destination-specific formats are optional. System event timestamps remain distinct from document dates; exact timestamp/timezone implementation is a technical design detail.
- **D-107 — Installment allocation:** calculate installment amounts using integer Rial. If the total is not evenly divisible, add the indivisible remainder to the final installment. The sum of installments must exactly equal the allocated total.
- **D-108 — Percentage pricing:** weighted-average cost is the default base for percentage-based sale pricing. Users may choose another supported base, such as last purchase price or manually entered cost. Calculated prices remain suggestions until confirmed by the user.
- **D-109 / D-112 — Local database security:** database encryption is optional and off by default. If the user enables it, use SQLCipher with a random 256-bit key held only in operating-system secure storage; see `references/security.md`. D-112 supersedes the original "encrypt at rest" wording of D-109.
- **D-113 — Backup encryption:** the user chooses per backup; the target is AES-256-GCM with Argon2id. An unencrypted backup is allowed only after a clear warning.
- **D-110 — Overpayment:** at payment time, let the user choose whether an excess becomes a credit on the person's account or a separate overpayment pending settlement/refund.
- **D-111 — Multi-warehouse cost:** weighted-average cost is shared across all warehouses by default. Advanced independent warehouse groups are conditional on a safe, understandable design.

Keep unresolved implementation details visible in the relevant specialist reference and decision log. Do not treat a decision as implemented merely because it has been documented.
