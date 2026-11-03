---
name: store-business-rules
description: Mandatory business rules and invariants for the store and warehouse management app in this repository (money, invoices, discounts, tax, stock, weighted-average cost, profit, person accounts, cheques, installments, pricing formulas, Persian/RTL UI, security). Use this skill whenever you write, change, review or test ANY code, database schema, calculation, report, screen or UI text in this project, even for a small change. Read the matching reference file before touching that area.
---

# Store business rules

These rules come from the owner's approved design (`docs/product/design.md`). They protect against the errors that cost real money.
If a rule here conflicts with `design.md`, the design wins; tell the owner about the conflict.
If something is not covered, **ask the owner**; do not guess. Record answers in `docs/decisions/decisions.md`.

## Non-negotiables

1. **Money is always an integer.** Never use floating point for money, quantities of money, prices, discounts or tax.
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

## Assumptions awaiting the owner's confirmation

Ask the owner about these one at a time at the start. Until answered, use the default, but keep it easy to change. Record answers in `docs/decisions/decisions.md`.

- **A1** Money is stored in **Rial** as an integer. Toman is a display unit (divide by 10). Default display unit: owner chooses.
- **A2** Percent calculations round **half up to a whole Rial** at each line. The final-amount rounding setting is applied last.
- **A3** Quantities are **integers** in the base unit in stage 1 (no decimals).
- **A4** Extra purchase costs (transport, loading) are spread across lines **proportionally to line amount**.
- **A5** A sale return puts stock back at the **cost stored on the original invoice line**.
- **A6** Dates are stored as UTC ISO timestamps and shown as Jalali.
- **A7** In an installment schedule, the **last installment absorbs the rounding remainder**.
- **A8** Percent pricing uses **weighted-average cost** as the base by default (the owner may switch to last purchase price).
- **A9** Should the local database be **encrypted at rest**? The design only requires app lock and optionally encrypted backups.
- **A10** An invoice cannot be paid for more than its total. Overpayment on a person's account (not on an invoice) is recorded as credit.
