# UX specification: purchase report

**Status:** Approved UX baseline for Stage 1.
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.
**Scope:** Purchase reporting across finalized purchase invoices, physical goods receipts, supplier payments, purchase returns/credit adjustments, and product/supplier summaries. This document defines reporting and navigation behavior; it does not replace the owning purchase, inventory, payment, or accounting domain rules.

## 1. Purpose

Provide a traceable view of purchasing activity while keeping three independent facts distinct:

1. **Purchase documents:** finalized purchase invoices and their recorded amounts.
2. **Physical receipt:** quantities actually received into inventory through finalized receipt records.
3. **Settlement:** payments actually registered against supplier obligations.

These values may differ in amount and timing. A report must never infer physical receipt from an invoice or infer a purchase invoice from a payment or purchase order.

## 2. Report entry and structure

- Purchase report is available from the Reports destination under the Purchases group.
- The report opens with a summary view and provides drill-down to invoices, physical receipt records, and product-level purchasing details.
- The selected period, date basis, filters, and generation/update state remain visible.
- Opening a detail from a metric or chart preserves the applicable scope and filters.
- Reports are read-only. Corrections, payments, receipts, and returns must open their canonical workflows.

## 3. Period and date basis

Provide period presets for today, this week, current month, and current year, plus a custom date range.

The user must be able to select and clearly see the date basis:
- **Purchase invoice date:** date recorded on the purchase invoice.
- **Physical receipt date:** date of the finalized goods receipt.
- **Payment registration date:** date the supplier payment was registered.

Changing the date basis changes which event dates qualify for the report; it must not silently change the meaning of the metric. Where a metric is not applicable to the selected basis, explain or disable the incompatible combination rather than presenting a misleading total.

## 4. Summary metrics

The overview may present these separate metrics:
- **Finalized purchase invoice amount:** amount from finalized purchase invoices in scope, with applicable linked purchase returns/credit adjustments shown distinctly and reflected only according to their authoritative document rules.
- **Paid amount:** supplier payments actually registered and attributable to the in-scope obligations under the payment allocation rules.
- **Outstanding supplier payable:** authoritative unpaid balance for the in-scope purchase obligations, including partial settlement state.
- **Finalized purchase invoice count:** count of finalized purchase invoices; drafts are excluded.

Metric definitions, cutoff, filters, and inclusion of returns/adjustments must be explicit. Do not derive paid amount from invoice totals or calculate outstanding payable as a simple subtraction unless the authoritative financial domain calculation confirms that relationship.

## 5. Filters

Support relevant filters where data and screen space permit:
- Supplier.
- Purchase invoice status (all, finalized, draft, and purchase return/adjustment where applicable).
- Physical receipt status (all, fully received, partially received, not received).
- Payment status (all, settled, partially paid, unpaid).
- Product, when viewing product-level details.

Filters must compose predictably, show active selections, and be clearable. Draft documents must remain visibly separate from finalized purchase totals.

## 6. Report sections

### 6.1 Overview

- Show the summary metrics defined in Section 4.
- Provide a purchasing trend visualization for the selected date basis.
- Label sample, incomplete, stale, or unavailable data states clearly.
- Selecting a metric or chart segment opens the exact contributing records.

### 6.2 Purchase invoices

- List purchase invoices with supplier, document number/date, finalized amount, payment status, and receipt status where available.
- Open the source invoice and its linked payment and receipt records.
- Keep drafts outside finalized purchase totals and label them as drafts.
- Show purchase returns/credit adjustments linked to their original purchase document and preserve traceability.

### 6.3 Physical receipt records

- List finalized receipt records with their purchase reference, receipt date, received quantities, and warehouse context.
- Support multiple partial receipts against one purchase reference.
- Show remaining expected quantities only where the owning purchase/receipt rules provide an authoritative value.
- Do not count an invoice as a stock increase. Only finalized receipt records affect inventory under the inventory domain rules.
- Do not imply that an unpaid invoice has not been purchased or that a paid invoice has been physically received.

### 6.4 Product purchasing details

- Summarize purchased and physically received quantities separately.
- Allow drill-down to the contributing purchase invoice lines and receipt lines.
- Preserve product/variant identity and unit precision from the source records.
- Do not infer stock on hand from purchase-report quantities; current stock belongs to the inventory reporting domain.

## 7. Domain and integrity rules

- A purchase order alone is not a finalized purchase invoice and does not create a stock movement.
- A finalized purchase invoice does not automatically increase inventory; receipt is a separate workflow.
- A purchase invoice may be unpaid, partially paid, or fully settled without changing whether it is a finalized purchase.
- One purchase reference may have multiple partial physical receipts, subject to the owning receipt rules.
- Over-receipt remains blocked according to the approved inventory receipt rules; the report must not imply otherwise.
- Purchase returns and credit adjustments remain linked to the original purchase document and must be traceable.
- Costs attributed to inventory valuation must not be silently mixed into operating-expense reporting. Their treatment in purchase cost and inventory valuation follows the approved purchase-cost allocation rules.
- Supplier balances and payment allocations must come from authoritative financial domain logic, not UI arithmetic.
- Historical finalized documents and their line snapshots remain unchanged by later edits to current product or supplier details.
- If source records are incomplete or cannot reconcile to a displayed metric, show an explicit incomplete-data state rather than a fabricated or silently adjusted total.

## 8. Acceptance criteria

- Users can access the purchase report from Reports > Purchases.
- The report supports the defined period presets and custom range.
- The selected date basis is explicit and can distinguish invoice, physical receipt, and payment registration dates.
- Finalized invoice amount, paid amount, outstanding payable, and invoice count are separate metrics.
- Draft invoices are not included in finalized purchase totals.
- Invoice, physical receipt, and payment records remain distinct and each metric drills down to its contributing authoritative records.
- Multiple partial receipts are represented without treating the invoice as a stock movement.
- Purchase returns/adjustments remain traceable to their original purchase documents.
- Product-level views distinguish purchased quantity from physically received quantity.
- Inventory-attributable purchase costs are not silently reported as operating expenses.
- Reports are read-only and do not mutate purchase, inventory, or financial records.
- Missing, stale, offline, and incomplete source data are represented explicitly.

## 9. Out of scope

- Defining purchase invoice legal/tax requirements.
- Changing purchase, receipt, payment, return, or inventory valuation domain rules.
- Recalculating supplier balances in the UI.
- Direct stock editing or stock-on-hand calculation inside the purchase report.
- Additional visual detail beyond the bounded §10 addendum and D-146 shared tokens; implementation details.


## ۱۰. اعمال بصری گزارش خرید — Draft برای بازبینی مالک

- سربرگ گزارش، دوره شمسی و تاریخ مبنای انتخاب‌شده را همواره آشکار نگه دارد. مبناهای تاریخ فاکتور خرید، رسید فیزیکی و ثبت پرداخت باید به‌صورت انتخاب‌گر صریح و با عنوان کامل نمایش داده شوند.
- چهار شاخص مصوب (مبلغ فاکتورهای قطعی، مبلغ پرداخت‌شده، مانده بدهی تأمین‌کننده و تعداد فاکتور قطعی) در کارت‌های مستقل قرار گیرند؛ مقدارها از دامنه معتبر می‌آیند و UI تفریق/جمع مستقل انجام نمی‌دهد.
- روند خرید بر اساس تاریخ مبنای انتخابی برچسب بخورد. فیلترهای تأمین‌کننده، وضعیت فاکتور، وضعیت رسید، وضعیت پرداخت و کالا در پنل فیلتر گروه‌بندی شوند؛ فیلترهای فعال چیپ قابل حذف داشته باشند.
- نمای فاکتورها، رسیدهای فیزیکی و جزئیات خرید کالا با تب/انتخاب‌گر مشخص از هم جدا شوند. در ردیف فاکتور، وضعیت پرداخت و رسید دو نشانگر جدا باشند.
- در رسید فیزیکی، مقدار دریافت‌شده و مقدار باقیمانده از مقدار فاکتور/سفارش جدا نمایش داده شوند؛ یک فاکتور با رسید کالا یکی نشود.
- بازگشت از جزئیات، فیلترها و جایگاه فهرست را حفظ کند. پیوندهای Drill-down به سند مرجع می‌روند؛ گزارش هیچ عملیات اصلاح/پرداخت/رسید را مستقیماً اجرا نمی‌کند.
- حالت صفر واقعی، بدون سند، بدون نتیجه فیلتر، داده ناقص، آفلاین/قدیمی و خطا با متن و نشانه مجزا نمایش داده شوند. شناسه‌ها LTR و تاریخ‌ها شمسی باشند.
- در عرض 320dp کارت‌ها تک‌ستونه می‌شوند؛ جدول فقط در عرض مناسب استفاده شود. Light/Dark/System و توکن‌های D-146 رعایت شوند. وضعیت Draft تا تأیید مالک حفظ می‌شود.
