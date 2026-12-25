# Calculations

Source: design sections 9 (sales), 17 (purchases), 11 (financial tab), 20 (pricing settings), and later owner decisions in `docs/decisions/decisions.md`.

## Money and rounding
- Never use binary floating-point for monetary calculations.
- Persist monetary amounts as integer Rial in the database (D-103). Convert Toman/Rial exactly using 1 Toman = 10 Rial; do not use binary floating-point. Keep intermediate calculations exact using integer/rational or decimal arithmetic. D-011 sets Toman as the default display unit.
- Apply rounding at the final recording stage, to the nearest configured currency unit, in accordance with D-014. Do not round every line or intermediate percentage calculation by default.
- Where a remainder must be distributed across lines or installments, use a deterministic, documented allocation rule and preserve an auditable sum. For installments, allocate any indivisible remainder to the final installment (D-107).

## Sales invoice: fixed order
1. `lineGross = qty * unitPrice` where `unitPrice` is one of the product's three sale prices or a manual override.
2. `lineDiscount` is an amount or a percent of `lineGross`, bounded to `0 <= lineDiscount <= lineGross`. `lineTotal = lineGross - lineDiscount`; negative line totals are rejected (D-167).
3. `subtotal = sum(lineTotal)`.
4. Final discount: an amount or a percent of `subtotal`, bounded to `0 <= finalDiscount <= subtotal`. `taxBase = subtotal - finalDiscount`; negative document totals are rejected (D-167).
5. Stage 1 sales tax is disabled and always `0` (D-167/D-094). Do not expose a generic tax toggle or statutory/VAT fields. A later jurisdiction-specific capability requires a separate approved decision.
6. `total = taxBase + tax`, then apply the final-amount rounding setting at the final recording stage.
7. Payments: methods are cash, card reader, card-to-card, cheque. Split payments are allowed.
   `paid = sum(immediate payments)`, `remainder = total - paid`.
8. If `remainder > 0`, credit (nesiyeh) fields activate: a registered customer and a due date are required.
   If the customer's configured credit limit would be exceeded, show the amount of the excess and require the approval path defined by D-045 before finalization. In the Stage 1 single-user flow, this is an explicit manager/owner confirmation step; without that authorized confirmation, reject finalization. A warning alone is not sufficient. The detailed consumed-credit calculation and configurable policy remain subject to the D-045 design gate.
9. Overselling: in Stage 1 negative stock is disabled and no setting is exposed; finalizing a sale with insufficient stock is rejected inside the same transaction (D-116). The configurable "warn and allow" mode of D-009 is a later-stage option that needs the algorithm in the negative-stock section below. Selling below cost still warns.
10. Cash customer (the built-in "cash" person): no account, so no credit and no installments.

Document states: **draft** (no finalized financial or stock effect), **proforma** (no effect, convertible to final with one action), **final** (invoice financial effects and linked immediate payment components are recorded; physical stock is posted by fulfillment, except coordinated POS immediate handover) (D-167).

## Installment sale
- Only for a registered customer; apply the D-045 credit-limit check and require explicit authorized manager/owner approval before finalization when the limit would be exceeded.
- Inputs: down payment (optional), number of installments, interval (monthly by default), first due date (Jalali).
- Remainder after the down payment is split equally; any indivisible remainder is added to the final installment (D-107).
- Stage 1 installment schedules are principal-only; financing markup, interest and fees are disabled until a separately approved financing policy exists (D-167; D-083…D-085).
- The schedule is shown as a table; amount and date of each installment are editable.
- Installment statuses: unpaid, partial, paid, overdue. Each can be paid in cash or by cheque.

## Purchase invoice
- Supplier required, destination warehouse, optional supplier invoice number.
- Lines: qty, unit purchase price, line discount. Serial items: serial numbers (and warranty end date) per unit.
- Final discount, tax (if enabled), and extra costs (transport, loading, etc.). D-015 and D-105 require allocation by line value, by quantity, or manually. The default is proportional to each invoice line's value; the user may select quantity-based or manual allocation per invoice.
- Payment methods as in sales (including issued cheque); the remainder becomes a debt to the supplier with a due date.

## Discount allocation and returns (D-004, D-017)
- Invoice-level sales discounts can be allocated proportionally by line value (store default), equally across lines, or manually. Store the selected method and each line's allocated amount on the finalized invoice.
- Manual allocations must sum exactly to the invoice discount. Allocate any indivisible remainder deterministically and retain the allocation trace.
- Purchase discounts may be entered per line or at invoice level; invoice-level discounts are allocated proportionally or manually. They reduce landed cost. A supplier return uses the original purchase-line discount allocation, not a newly calculated allocation.
- A sales return uses the original invoice line and its original allocated discount; never recompute the discount using current prices (D-003, D-004).

## Purchase landed cost and purchase taxes (D-015, D-018, D-105)
- Landed cost includes the purchase price after discounts plus eligible, non-recoverable costs allocated to the goods. Extra costs may be recorded on the supplier invoice, as a separate linked expense, or for costing only without creating a supplier payable.
- Supported allocation methods: proportional to line value, proportional to quantity, or manual. Proportional-to-line-value is the default; the user may choose another method per invoice.
- Multi-stage freight/handling costs must be linked so the same cost is not counted twice. A later cost linked to an earlier purchase may adjust remaining inventory cost and historical profit through a controlled adjustment; retain prior values and the audit trail.
- Classify purchase tax/charges independently: recoverable tax is a tax asset/credit and excluded from inventory cost; non-recoverable tax is included in landed cost; a tax/charge treated as a separate expense is excluded from item cost. Support line-level or invoice-level amounts and multiple tax types.
- Allocate invoice-level tax only where required. Supplier returns reverse the tax and cost allocations attributable to the returned lines.
- Sales tax rules must remain jurisdiction-configurable and versioned on each final invoice. Tax is calculated on the discounted base; tax collected is not revenue. Tax rates and legal reporting rules are not hard-coded. Detailed sales-tax capability is a later-stage feature (D-067, D-094).

## Negative stock and backdated cost changes (D-009, P-002)
- Negative stock is disabled in Stage 1; do not expose an enable switch in that release (D-116). Any later enablement requires the algorithm and tests below.
- Do not fabricate a definitive cost for a sale quantity that has no available cost basis. Keep the shortage identifiable with its source, timestamp and calculation version until a later receipt supplies a valid cost basis.
- The later-stage allocation/reprocessing algorithm for subsequent and backdated purchases, weighted-average recalculation and finalized dependent sales remains unresolved. Before enablement, test multiple later receipts, backdated purchases, returns, warehouse transfers, purchase corrections after sale and closed periods. Never silently rewrite historical sale-line costs or closed-period results; preview the impact and post controlled, linked adjustment documents.

## Weighted-average cost
- Trigger (D-168): update WAC only when a purchase receipt is finalized against a finalized purchase invoice. Purchase invoice finalization alone does not change stock or WAC.
- For each receipt, if `oldQty == 0`, set `newAvg = landedUnitCost`; otherwise use `newAvg = (oldQty*oldAvg + receivedQty*landedUnitCost) / (oldQty + receivedQty)`, computed per product. `receivedQty` is only the actual quantity in that finalized receipt; unreceived invoice quantity is excluded. The landed unit cost includes eligible allocated costs under D-015/D-105. Preserve exact precision; apply D-014 only at the final recording boundary.
- Stage 1 rejects receipt finalization against an unfinalized purchase invoice; it does not create provisional/uncosted saleable stock. Partial receipts update WAC separately for each actually received quantity.
- Later eligible freight/landed-cost changes use controlled adjustments under D-015/D-105; do not silently rewrite original `costAtSale` snapshots. Closed-period effects follow D-115. Backdated purchase-cost reprocessing beyond this receipt-trigger rule remains outside Stage 1.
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


## Customer pricing and promotions (D-039, D-040, D-079 to D-082)
- A customer may have a default price list. The price list selected for a sale is resolved before discounts; any override is subject to the operator's permissions.
- Keep price history as effective-dated events. A price change never rewrites finalized invoice lines; each line stores the exact price and discount applied at finalization.
- Time-limited prices, event promotions, quantity tiers and customer/group discounts are optional capabilities. Validate effective periods and show the applied rule and resulting price before finalization.
- Do not stack overlapping promotions or apply a discount twice by accident. The precedence/combination policy must be explicit, validated and visible to the user. The approved quantity-tier default is the highest eligible tier, without stacking tiers from the same campaign.
- Store the actual discount amount and basis on the final invoice. Returns use the original invoice's saved price and discount allocations, not current promotion rules.

## Credit sales, financing and customer wallet (D-083 to D-085)
- Credit/installment sales are optional. Before contract confirmation, disclose principal, down payment, financing charge/interest, total payable, calculation method/rate and every installment amount and due date.
- The future financing module must support clearly named, configurable methods (for example flat/simple interest and declining-balance methods), subject to local legal requirements. Do not add hidden fees or assume a financing method that has not been selected.
- Early settlement, partial payments, late payment, contract changes, returns and cancellation need explicit rules for principal, earned/unearned financing charges and future installments before implementation. Preserve the original contract and use controlled adjustment events.
- A customer wallet/advance is a liability owed to the customer, not sales revenue or a credit-limit balance. Charge it only against a confirmed receipt; record every top-up, use, reversal and refund as a separate linked transaction. Never edit the wallet balance directly or allow a sale return to create a double refund.
- Loyalty points are not money. Record earned, redeemed, reversed and expired points as separate events; convert points to discount or wallet credit only under an explicit configured rule.


## Multi-currency transactions (D-068, D-100; later stage)
- Multi-currency is not part of the initial release. When introduced, each transaction must preserve its original currency and amount, the store's base/reporting currency, the applied exchange rate, the converted base-currency amount, the rate source/basis and the effective timestamp.
- The exchange rate used on a finalized document is a snapshot. Later rate updates must not silently rewrite historical document amounts or reports.
- Currency definitions must include a standard code, name/symbol, decimal precision and rounding rules; do not assume every currency has two decimal places.
- Settlement in a different currency requires an explicit applied rate and amount allocation. Any exchange difference, fee or negotiated-rate difference must be separately traceable. Period-end revaluation, rate sources and accounting treatment remain design decisions for the multi-currency stage.
