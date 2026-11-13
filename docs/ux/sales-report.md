# UX specification: sales report

**Status:** Proposed UX baseline for Stage 1. The date-basis rule in Section 4.2 and the profit-reporting rule referenced by D-128 are approved; the complete report wireframe and remaining interaction details are awaiting owner approval.
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.
**Scope:** Sales invoices, discounts, returns, receipts, fulfillment, customer balances, product sales, and conditional profit presentation. This is a read-only reporting specification and does not replace sales, inventory, payment, or accounting domain rules.

## 1. Purpose and reporting boundaries

The sales report must distinguish:
1. Finalized sales invoices and their net sales value.
2. Discounts recorded on those invoices.
3. Sales returns and linked credit adjustments.
4. Actual receipts/payments registered against customer obligations.
5. Customer receivables and remaining balances.
6. Physical goods fulfillment/delivery.
7. Profit metrics, only when the approved costing basis and calculation method are reliable.

A sales order alone is not a finalized sale. A finalized invoice does not prove that goods were delivered or payment was collected. A delivery does not create a second sale. A receipt against an older debt is not a new sale.

## 2. Entry point and report structure

- Sales report is available from Reports > Sales.
- Proposed views: Overview, Invoices, Products, and Customers.
- The report is read-only. Any correction, return, receipt, fulfillment, or invoice action must open its canonical workflow.
- Opening a metric, chart segment, product, customer, or invoice preserves relevant report filters and scope.
- Report rows and totals must drill down to the authoritative source records that constitute them.

## 3. Period and filters

Provide period presets for today, this week, current month, current year, and a custom Jalali date range.

Proposed filters:
- Customer.
- Invoice status: all, finalized, draft, and return/credit adjustment where applicable.
- Payment status: all, settled, partially paid, unpaid.
- Fulfillment status: all, fully fulfilled, partially fulfilled, not fulfilled.
- Product and variant in product detail views.

Filters must compose predictably, show active selections, and be clearable. Draft invoices must remain separate from finalized sales totals. Drafts may be visible in a dedicated list/filter but must never be mixed into finalized sales metrics.

## 4. Metric definitions and date behavior

### 4.1 Summary metrics

Proposed overview metrics:
- **Finalized invoice sales:** value from finalized sales invoices in scope, with returns/credit adjustments identified and reflected according to authoritative document rules.
- **Discounts:** discounts recorded on finalized sales documents, with invoice-level discounts allocated to lines according to the approved discount rules.
- **Actual receipts:** payments/receipts actually registered and attributable under authoritative allocation rules.
- **Outstanding receivables:** authoritative customer balance at the report cutoff; do not calculate it as a simple subtraction unless the financial domain confirms that equivalence.
- **Finalized invoice count:** count of finalized invoices, excluding drafts.
- **Fulfilled quantity/value:** physical quantities delivered according to finalized fulfillment records; this is a separate operational metric, not a second sales amount.
- **Profit:** show the approved profit measures only when authoritative cost data and the applicable method are available.

Metric definitions, date basis, cutoff, filters, return treatment, and source limitations must be explicit. If the source records cannot explain a displayed total, show an incomplete-data state rather than a fabricated value.

### 4.2 Approved date-basis rule

**Approved by the owner on 2026-11-13 and recorded as D-129.**

A report may use one shared reporting period, but the date basis of each metric must remain independent and explicit. Selecting a date basis for one metric must not silently redefine another metric.

| Metric/event | Date basis |
|---|---|
| Finalized sales invoice amount and invoice discounts | Invoice document date |
| Sales return/credit adjustment | Return/adjustment document date |
| Physically fulfilled quantity | Finalized fulfillment/delivery date |
| Actual receipts | Payment/receipt registration date |
| Outstanding receivables | Authoritative balance at the report end cutoff |
| Profit from sales | Sales recognition/invoice basis, with valid linked cost and subsequent authoritative adjustments applied under the approved costing rules |

Where the user needs detail, the relevant date basis must be selectable or inspectable for that metric. The UI must identify the date used and must not apply the selected date basis indiscriminately to all cards. If a metric cannot be meaningfully filtered by a selected date basis, explain or disable that combination instead of showing a misleading total.

Document date, effective date, and system registration timestamp remain distinct wherever the domain rules require them.

## 5. Report views

### 5.1 Overview

- Show the summary metrics from Section 4.1.
- Provide a sales trend based on finalized invoice dates by default; label any alternative event-date series explicitly.
- Show clear status breakdowns for invoices, payment, and fulfillment.
- Selecting any metric or chart element opens the exact contributing records with the correct metric-specific date basis and filters.

### 5.2 Invoices

- List invoice number, customer, document date, finalized amount, discount, payment status, and fulfillment status.
- Draft invoices are clearly labeled and excluded from finalized sales totals.
- Open the source invoice and linked receipts, fulfillment records, returns, and corrections.
- Multiple invoices may relate to one sales order under the approved order/invoice rules.
- Returns and credit adjustments remain linked to the original invoice and are traceable.

### 5.3 Products

- Show sold quantity and net sales amount by product/variant.
- Show discounts and returns separately or as clearly defined net values.
- Show fulfilled quantity separately from invoiced quantity.
- Preserve product/variant identity and configured quantity precision.
- Product-level profit is shown only when the authoritative cost allocation supports it.

### 5.4 Customers

- Show finalized sales, actual receipts, outstanding receivables, invoice count, and return/credit adjustments as distinct measures.
- Customer and supplier roles must not be automatically netted against each other.
- Customer balances come from the authoritative person-account/financial domain, not UI arithmetic.
- Drill-down opens the customer account or the filtered contributing invoices/receipts.

## 6. Profit presentation

The owner approved both:
- Profit information within the sales report, conditional on valid cost data and a defined, reliable calculation method.
- A separate Profit and Loss report as an independent analytical destination.

The sales report may show the approved profit measures already defined in D-008:
1. Simple profit: sales price compared with the applicable purchase-price basis.
2. Gross/actual profit: net sales after discounts less actual cost of goods sold, including attributable allocable costs according to the approved costing rules.

These measures must be labeled distinctly and must not be conflated. If cost data, allocation, or the calculation method is incomplete or unreliable, do not show a definitive or misleading estimated profit. Explain why it is unavailable. Later purchase-cost corrections, sales returns, and other authoritative adjustments may affect historical profit under the existing domain rules while preserving audit history.

The independent Profit and Loss report provides the broader income, cost, and expense analysis. Net cash flow must never be used as a proxy for profit.

## 7. Domain and integrity rules

- A sales order alone is not a finalized sale and must not contribute to finalized invoice sales.
- A draft invoice is excluded from finalized sales and profit.
- Invoice finalization, physical fulfillment, and payment are independent events.
- Partial fulfillment is reported by actual finalized fulfillment records; do not infer delivery from invoiced quantity.
- A receipt can settle an older obligation and must not create a new sale.
- Customer receivables must come from authoritative financial records and allocation rules.
- Sales returns reference the original finalized invoice and preserve the relationship to original lines and allocated discounts.
- Returned saleable goods may affect stock under the return workflow; damaged or pending-inspection goods must not be counted as saleable stock.
- Profit uses the approved cost method and authoritative cost data; never substitute sales price or a fabricated cost for missing cost.
- Inventory transfers do not create sales.
- Internal cash/bank transfers are not sales or expenses.
- Reports are read-only and must not mutate invoices, inventory, payments, or account balances.
- If data is incomplete, stale, offline, or unreconciled, label that state and avoid presenting a false zero or definitive total.

## 8. Acceptance criteria for the proposed design

- Users can access the sales report from Reports > Sales.
- Period presets and a custom Jalali date range are available.
- Each metric uses its own approved date basis, visible to the user.
- Finalized invoice sales, discounts, receipts, receivables, fulfillment, and profit remain distinct.
- Draft invoices are excluded from finalized sales totals.
- Orders alone do not count as finalized sales.
- Invoice, fulfillment, return, and payment records are independently traceable.
- Product and customer views drill down to authoritative source records.
- Profit is shown only when reliable cost data and method exist; otherwise the reason is explained.
- Both sales-report profit and a separate Profit and Loss report are supported.
- The report is read-only and does not recalculate authoritative balances in the UI.
- Missing, stale, offline, and incomplete data states are explicit.

## 9. Items still awaiting UX approval

- Complete wireframe layout and ordering of overview cards.
- Final chart type and sales trend presentation.
- Exact filter placement and compact mobile interaction.
- Whether the invoice/product/customer views use tabs, subpages, or another navigation pattern.
- Export actions and supported formats for the sales report.
- Final row density, summary breakdowns, and visual hierarchy.

These items remain proposals until the owner explicitly approves the complete report wireframe.
