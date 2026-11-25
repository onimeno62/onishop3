# UX specification: sales report

**Status:** Approved UX baseline for Stage 1. The complete mobile-first report wireframe, six overview metrics, filter set, view structure, drill-down behavior, independent metric date bases, and conditional profit presentation were explicitly approved by the owner on 2026-11-13.
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.
**Scope:** Sales invoices, discounts, returns, receipts, fulfillment, customer balances, product sales, and conditional profit presentation. This is a read-only reporting specification and does not replace sales, inventory, payment, or accounting domain rules. The sales report and its conditional profit metric are Stage 1; the independent full Profit and Loss report approved by D-128 is Stage 2, consistent with `docs/development/stages.md`.

## 1. Purpose and reporting boundaries

The sales report must distinguish:
1. Gross value of finalized sales invoices, before invoice discounts and before returns/credit adjustments.
2. Discounts recorded on those invoices, shown separately from gross invoice value.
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

Approved overview metrics:
- **Finalized invoice sales (gross):** gross value of finalized sales invoice lines before invoice discounts and before sales returns/credit adjustments. Draft, voided, and non-finalized invoices are excluded. This card is based on invoice document date.
- **Discounts:** invoice-level and line-level discounts recorded on finalized sales invoices, allocated to lines according to the approved discount rules and reported on invoice document date.

**Returns and net sales semantics:** Sales returns and credit adjustments are separate negative sales events, not silently netted into the gross finalized-invoice card or the discount card. They are reported in the relevant detail/drill-down using the return/adjustment document date, as required by D-129. Net sales for a selected event period is a derived breakdown: gross finalized invoice sales for that period, minus invoice discounts for that period, minus finalized sales returns/credit adjustments dated in that period. Because D-129 assigns independent date bases, this is an event-period view, not a restatement of the original invoice cohort. The UI must expose the components and their date bases whenever it presents a net-sales figure.
- **Actual receipts:** payments/receipts actually registered and attributable under authoritative allocation rules.
- **Outstanding receivables:** authoritative customer balance at the report cutoff; do not calculate it as a simple subtraction unless the financial domain confirms that equivalence.
- **Fulfilled quantity:** physical quantities delivered according to finalized fulfillment records; this is a separate operational metric, not a second sales amount.
- **Profit:** show the approved profit measures only when authoritative cost data and the applicable method are available.

The six overview cards remain exactly: gross Finalized invoice sales, Discounts, Actual receipts, Outstanding receivables, Fulfilled quantity, and conditional Profit. Returns/credit adjustments are visible in the sales detail and drill-down, not as a seventh card. Any net-sales figure is a clearly labeled derived breakdown, never an ambiguous relabeling of gross invoice sales. Finalized invoice count is supporting information in the invoice view and must not become a seventh overview card.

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

- Show invoiced quantity and gross finalized invoice sales by product/variant.
- Show invoice discounts and returns/credit adjustments as separate values using their own event-date bases; if net sales is shown, expose the gross, discount, and return components and label it as an event-period derived value.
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
- Profit information within the Stage 1 sales report, conditional on valid cost data and a defined, reliable calculation method.
- A separate Stage 2 Profit and Loss report as an independent analytical destination.

The sales report may show the approved profit measures already defined in D-008:
1. Simple profit: sales price compared with the applicable purchase-price basis.
2. Gross/actual profit: net sales after invoice discounts and applicable sales returns/credit adjustments, less actual cost of goods sold, including attributable allocable costs according to the approved costing rules and D-129 date treatment.

These measures must be labeled distinctly and must not be conflated. If cost data, allocation, or the calculation method is incomplete or unreliable, do not show a definitive or misleading estimated profit. Explain why it is unavailable. Later purchase-cost corrections, sales returns, and other authoritative adjustments may affect historical profit under the existing domain rules while preserving audit history.

The independent Profit and Loss report provides the broader income, cost, and expense analysis and is scheduled for Stage 2. Stage 1 includes only the conditional profit metric within the sales report. Net cash flow must never be used as a proxy for profit.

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
- Stage 1 supports conditional profit in the sales report; the separate Profit and Loss report is a Stage 2 deliverable.
- The report is read-only and does not recalculate authoritative balances in the UI.
- Missing, stale, offline, and incomplete data states are explicit.

## 9. Approved mobile-first wireframe and interaction specification

**Owner approval:** 2026-11-13. The owner approved the complete proposed report wireframe with six overview cards, all proposed filters, and profit both within the sales report (conditionally) and in a separate Profit and Loss report.

### 9.1 Overview layout

The mobile overview follows this order:
1. Report title and entry context.
2. Jalali reporting-period selector: today, this week, current month, current year, and custom range.
3. Six metric cards in a compact two-column grid: finalized invoice sales, discounts, actual receipts, outstanding receivables, fulfilled quantity, and profit.
4. Sales trend chart, based by default on finalized invoice document date.
5. Profit analysis area, showing the approved profit measures only when reliable cost data exists, with a direct route to the independent Profit and Loss report.
6. Filter controls, accessible without permanently consuming the screen's vertical space.
7. Four report views: Overview, Invoices, Products, and Customers.

Cards must display the metric value, a concise date-basis/cutoff label, and a clear drill-down affordance. On narrow screens they remain readable without horizontal scrolling. No illustrative/demo amount may be presented as actual store data; empty, loading, stale, offline, and incomplete states must be explicit.

### 9.2 Filters

The owner approved the full proposed filter set:
- Jalali period presets and custom date range.
- Customer selection, including customer type where applicable.
- Invoice status: all, finalized, draft, and return/credit adjustment where applicable.
- Payment status: all, settled, partially paid, unpaid.
- Fulfillment status: all, fully fulfilled, partially fulfilled, not fulfilled.
- Product and variant filters where applicable.

Filters are presented in a compact expandable/filter panel. Active filters remain visible as removable chips or an equivalent compact summary. Provide clear-all and apply behavior where needed. Filter combinations must preserve each metric's independent date basis under D-129; the UI must never silently change the date semantics of unrelated metrics.

### 9.3 Views and navigation

The four approved views are Overview, Invoices, Products, and Customers. They may be implemented as compact tabs or equivalent mobile navigation, provided all four destinations are discoverable, the selected view is evident, and report context is preserved when moving between views.

- Invoice rows expose invoice number, customer, document date, finalized amount, discount, payment status, and fulfillment status.
- Product rows distinguish invoiced quantity from fulfilled quantity and preserve variant identity.
- Customer rows distinguish finalized sales, actual receipts, and outstanding receivables.
- Invoice count is secondary supporting information, not a seventh overview card.

### 9.4 Drill-down and return behavior

Every metric, chart segment, and relevant row is actionable. A drill-down opens the canonical source record when there is one result, or a filtered source list when there are multiple results. The destination must carry the relevant metric-specific date basis, report period, customer/product scope, and applicable status filters. Returning to the report should restore the prior view, filters, and scroll position where feasible. If a destination or filter cannot be honored, explain the limitation rather than navigating to an unrelated screen.

### 9.5 Profit and independent Profit and Loss report

The owner approved conditional profit presentation in the Stage 1 sales report and a separate independent Profit and Loss report under D-128. To align with the staged delivery plan, the sales-report profit metric is Stage 1; the independent full Profit and Loss report is Stage 2. Profit must not be shown as a definitive value when cost data or method is incomplete. Simple profit and gross/actual profit remain separately labeled according to D-008 and existing costing decisions. The sales report's profit area may show a Stage 2 destination preview/link only when that destination is available; it must not imply the independent Profit and Loss report is implemented in Stage 1. Neither report may use net cash flow as a proxy for profit.

### 9.6 Read-only behavior and state preservation

The report remains read-only. Corrections, returns, receipts, fulfillment, and invoice changes must be performed in their canonical workflows. Returning from a source workflow should restore the report context where feasible. Offline or stale figures must be identified as such, and missing source coverage must never be represented as a valid zero.

## 10. Approval record

- **2026-11-13:** Owner approved the complete sales report wireframe and its interaction structure.
- Approved overview: exactly six cards—finalized invoice sales, discounts, actual receipts, outstanding receivables, fulfilled quantity, and conditional profit.
- Approved filters: full proposed set, including Jalali period, customer, invoice, payment, fulfillment, product, and variant filters where applicable.
- Approved profit presentation: conditional profit within the Stage 1 sales report; separate independent Profit and Loss report in Stage 2, aligned with the staged delivery plan.
- D-128 and D-129 remain the governing product decisions for profit reporting and independent metric date bases.


## ۱۱. اعمال بصری گزارش فروش — Draft برای بازبینی مالک

- قاب گزارش با عنوان، بازه شمسی و تاریخ مبنای داده شروع شود. شش کارت مصوب دقیقاً در شبکه دو ستونه و با اولویت برابر نمایش داده شوند؛ کارت سود فقط وقتی داده بهای تمام‌شده معتبر است مقدار قطعی نشان دهد.
- هر کارت شامل عنوان کوتاه، مقدار و واحد، برچسب تاریخ مبنا/محدوده و affordance ورود به جزئیات است. مقادیر طولانی با ارقام tabular و چندخطی‌شدن کنترل‌شده نمایش داده شوند؛ واحد حذف نشود.
- نمودار روند فروش از سطح Surface و خطوط/نقاط ساده استفاده کند؛ رنگ Primary برای سری اصلی و رنگ‌های معنایی فقط برای وضعیت‌های واقعی. از گرادیان و افکت تزئینی استفاده نشود. محور، بازه و تاریخ مبنا روشن باشند.
- بخش تحلیل سود از سایر شاخص‌ها جدا باشد؛ برچسب‌های «سود ساده» و «سود واقعی/ناخالص» طبق منبع حفظ شوند و داده ناقص به‌صورت هشدار/عدم دسترسی نمایش داده شود، نه صفر.
- فیلترها در پنل جمع‌شونده/Bottom Sheet قرار گیرند؛ فیلترهای فعال به شکل چیپ با امکان حذف نمایش داده شوند. چهار نمای Overview/Invoices/Products/Customers با کنترل تب یا Segmented Control قابل تشخیص باشند.
- ردیف فاکتور، کالا و مشتری هرکدام ترتیب اطلاعات اختصاصی §9.3 را حفظ کنند؛ تعداد فاکتور شاخص مستقل هفتم ساخته نشود.
- نمودار/کارت/ردیف قابل ورود باید همان بازه و فیلتر معتبر را به مقصد منتقل کند. نمایش بدون نتیجه، صفر واقعی، داده قدیمی، آفلاین، ناقص و خطا از هم متمایز باشند.
- در عرض 320dp کارت‌ها در دو ستون فقط اگر مقدار و برچسب خوانا بماند؛ در غیر این صورت چیدمان تک‌ستونه بدون حذف شاخص‌ها استفاده شود. Light/Dark/System، RTL، ارقام و تاریخ طبق D-146 و قواعد فارسی رعایت شوند.
- این پیش‌نویس تعداد/تعریف شاخص، مبنای تاریخ، سود یا Stage 2 را تغییر نمی‌دهد؛ وضعیت Draft تا بازبینی مالک باقی می‌ماند.
