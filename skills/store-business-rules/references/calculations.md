# Calculations

Source: design sections 9 (sales), 17 (purchases), 11 (financial tab), 20 (pricing settings), and later owner decisions in `docs/decisions/decisions.md`.

## Money and rounding
- Never use binary floating-point for monetary calculations.
- Persist monetary amounts as integer Rial in the database (D-103). Convert Toman/Rial exactly using 1 Toman = 10 Rial; do not use binary floating-point. Keep intermediate calculations exact using integer/rational or decimal arithmetic. D-011 sets Toman as the default display unit.
- Apply rounding at the final recording stage, to the nearest configured currency unit, in accordance with D-014. Do not round every line or intermediate percentage calculation by default.
- Where a remainder must be distributed across lines or installments, use a deterministic, documented allocation rule and preserve an auditable sum. For installments, allocate any indivisible remainder to the final installment (D-107).

## Sales invoice: fixed order
1. `lineGross = qty * unitPrice` where `unitPrice` is one of the product's three sale prices or a manual override.
2. `lineDiscount` is an amount or a percent of `lineGross`. `lineTotal = lineGross - lineDiscount`.
3. `subtotal = sum(lineTotal)`.
4. Final discount: an amount or a percent of `subtotal`. `taxBase = subtotal - finalDiscount`.
5. Tax only if enabled in settings: `tax = percent(taxBase, rate)`. Otherwise 0.
6. `total = taxBase + tax`, then apply the final-amount rounding setting at the final recording stage.
7. Payments: methods are cash, card reader, card-to-card, cheque. Split payments are allowed.
   `paid = sum(immediate payments)`, `remainder = total - paid`.
8. If `remainder > 0`, credit (nesiyeh) fields activate: a registered customer and a due date are required.
   A credit-limit warning is shown if the customer's limit would be exceeded (warning, not a block).
9. Overselling: setting "warn and allow" or "forbid". Selling below cost also warns.
10. Cash customer (the built-in "cash" person): no account, so no credit and no installments.

Document states: **draft** (no effect), **proforma** (no effect, convertible to final with one action), **final** (stock and accounts change).

## Installment sale
- Only for a registered customer; credit limit is checked.
- Inputs: down payment (optional), number of installments, interval (monthly by default), first due date (Jalali).
- Remainder after the down payment is split equally; any indivisible remainder is added to the final installment (D-107).
- Optional markup: a percent or a fixed amount added to the remainder; default 0. It changes the invoice amount.
- The schedule is shown as a table; amount and date of each installment are editable.
- Installment statuses: unpaid, partial, paid, overdue. Each can be paid in cash or by cheque.

## Purchase invoice
- Supplier required, destination warehouse, optional supplier invoice number.
- Lines: qty, unit purchase price, line discount. Serial items: serial numbers (and warranty end date) per unit.
- Final discount, tax (if enabled), and extra costs (transport, loading, etc.). D-015 and D-105 require allocation by line value, by quantity, or manually. The default is proportional to each invoice line's value; the user may select quantity-based or manual allocation per invoice.
- Payment methods as in sales (including issued cheque); the remainder becomes a debt to the supplier with a due date.

## Weighted-average cost
- On finalizing a purchase: `newAvg = (oldQty*oldAvg + inQty*inLandedUnitCost) / (oldQty + inQty)`, computed per product. Preserve calculation precision; apply the approved rounding policy at the relevant final recording boundary (D-014).
- Stored on every invoice line at the time of sale as `costAtSale`.
- Returns: sale return restores stock at the invoice line's `costAtSale` (D-003); supplier return reduces stock and corrects the supplier account.
- Weighted-average cost is shared across all warehouses of the store by default (D-111). Advanced warehouse groups with independent averages are a conditional future enhancement; do not implement them until transfer, membership-change and historical-cost rules are fully designed.

## Profit
- `netSales = sales - discounts - returns`. `grossProfit = netSales - sum(costAtSale)`.
- `netProfit = grossProfit - expenses` in the same period. Tax is **excluded** from profit.
- Expenses are not tied to a product, so they do not appear in a product's financial tab.

## Pricing: three sale prices per product
Each of the three prices has a method set in settings (and optionally overridden per product):
- **Manual**: the owner types it.
- **Percent**: profit percent on a base. Under D-108, weighted-average cost is the default base; the user may select another supported base, such as last purchase price or manually entered cost.
- **Formula**: built from chips, not free text. Safe custom evaluator; **never use `eval`**.
  - Variables: last purchase price, weighted-average cost, sale price 1, sale price 2, extra cost per unit, tax rate.
  - Operations: `+ - * /`, parentheses, rounding to a multiple.
  - The builder shows a live preview using a sample product and rejects invalid formulas (division by zero, missing variable, cycles such as price 1 depending on price 2).
- Names of the three prices are configurable (for example retail, wholesale, special).
- At purchase finalization, the results are **suggestions**; nothing changes without the owner's confirmation.

## Price input field
- Live thousands separator while typing; separator style is a setting.
- A button next to the field appends three zeros to the number being typed (25 becomes 25,000).
- Optionally show the amount in words under the field to prevent wrong zeros.


## Installment amount allocation (D-107)
- Split the total amount using integer Rial arithmetic; do not use binary floating point.
- Allocate the indivisible remainder to the final installment. For example, 100,000 Rial across three equal installments becomes 33,333, 33,333 and 33,334 Rial.
- Validate that the sum of all installment amounts equals the original allocated total exactly.


## Percentage-based sale pricing (D-108)
- Use the product's weighted-average cost as the default base for percentage-based sale prices.
- Allow the user to select another supported base, including last purchase price or manually entered cost.
- Treat calculated sale prices as suggestions; do not change a product's sale price until the user confirms.
