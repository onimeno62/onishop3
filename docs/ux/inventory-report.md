# UX specification: inventory and stock movement reports

**Status:** Approved UX baseline for Stage 1.
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.
**Scope:** Current stock, stock movements, stock alerts, warehouse/location filtering, and traceable drill-down to source documents. Inventory valuation is a separate report and must use the approved valuation domain rules.

## 1. Purpose and reporting model

The inventory reporting area separates three related but distinct views:

1. **Current stock:** authoritative quantity available in each warehouse and, where assigned, each storage location.
2. **Stock movements:** finalized receipts, sales/fulfillments, transfers, returns, and adjustments recorded in the inventory ledger.
3. **Stock alerts:** actionable conditions such as low stock, zero stock, in-transit quantities, and unresolved transfer/stock document issues.

Reports are read-only. They must not directly edit stock or create inventory movements. All quantities must come from authoritative inventory domain data, not UI-side arithmetic.

## 2. Report structure and filters

The inventory report provides three primary views:
- Current stock.
- Stock movements.
- Alerts.

Shared filters should include:
- Warehouse (all warehouses or a specific warehouse).
- Date range for movement-based views: today, this week, current month, current year, and custom range.
- Product search by name or internal code.
- Product/variant identity where applicable.

The selected warehouse, date range, search, and other applicable filters must remain visible and be preserved when opening a detail and returning to the report.

## 3. Current stock view

The current-stock view may show:
- Number of products with stock.
- Number of low-stock products.
- Number of zero-stock products.
- Product rows with name, code, quantity, unit, warehouse context, and stock status.

Rules:
- Stock is independently tracked per warehouse.
- Where exact storage location is enabled, show the location; otherwise show the warehouse-level unallocated quantity distinctly.
- Variants have independent identities and quantities; do not merge distinct sellable variants into one stock figure unless the user explicitly selects a product-level aggregate.
- Quantity precision follows the product's configured unit precision.
- Archived products remain historically viewable but cannot be selected for new transactions under the product lifecycle rules.
- Zero stock must not be confused with inactive/archived status, missing data, or an unconfigured product.
- Do not infer stock on hand from purchase invoices, purchase report quantities, sales orders, or payments.

## 4. Stock movement view

The movement view lists authoritative finalized stock events, including:
- Purchase receipts and other authorized receipts.
- Sales/fulfillment stock issues.
- Internal transfers.
- Purchase/customer returns where their disposition changes stock.
- Stocktake and other authorized adjustments.
- Reversals or corrective documents linked to the original event.

Movement filters should distinguish:
- All movements.
- Inbound.
- Outbound.
- Transfers.
- Adjustments/returns where supported.

Each movement row should identify the movement type, quantity and unit, date/time, warehouse/location context, document reference, and status as applicable. Selecting a movement opens its source document and related records.

Transfer display rules:
- Show source and destination context clearly.
- A dispatched inter-warehouse transfer decreases source stock and increases in-transit stock; in-transit quantity is not available stock at the destination until receipt.
- Internal transfers must not be double-counted as net stock creation or consumption at store level.
- Partial destination receipts and unresolved shortages/damaged quantities must remain distinguishable.
- A correction or reversal must remain linked to the original transfer/document.

## 5. Alerts view and actionable navigation

The alerts view may include:
- **Low-stock products:** products whose authoritative available quantity is below their configured minimum stock threshold.
- **Zero-stock products:** products with authoritative available quantity equal to zero within the selected scope.
- **In-transit stock:** quantities dispatched but not yet received at destination.
- **Documents requiring resolution:** unresolved transfer shortages, damaged goods, or other supported inventory exceptions.

Every alert row is an actionable navigation entry:
- Tapping an alert opens the relevant destination module/list, not a dead-end summary.
- The destination opens with the corresponding filter already applied.
- The destination title and active filter must make the reason for navigation clear.
- Example: tapping **Zero-stock products** opens the Products list with the **Zero stock** filter active.
- Example: tapping **Low-stock products** opens the Products list with the **Below minimum stock** filter active.
- Example: tapping **In-transit stock** opens the transfer list with **Awaiting destination receipt** active.
- Example: tapping **Documents requiring resolution** opens the relevant inventory document list with **Requires action / unresolved** active.
- Where an alert is warehouse-specific, carry the warehouse scope into the destination.
- Where an alert represents multiple records, open the filtered list; where it represents one record, open that record's detail.
- Returning from the destination should restore the prior report view, filters, and scroll position where feasible.
- If the target list or filter is unavailable, show a clear explanation and do not silently navigate to an unrelated screen.

Alert counts and quantities must be based on authoritative data. Stale/offline information must be visibly identified. Alerts must not perform stock adjustments or other mutations.

## 6. Inventory valuation

Inventory valuation is a separate report from physical quantity and stock movement reporting.
- Never use sales price as inventory value.
- Show valuation only when the approved costing method and authoritative cost data are available.
- Make valuation method, cutoff, currency, and data limitations visible.
- Do not invent a valuation or silently substitute a different costing method.
- Costs attributed to inventory follow the approved purchase-cost allocation rules.

## 7. Integrity and presentation rules

- In-transit quantities are not available stock at the destination.
- Damaged or pending-inspection quantities remain separate from saleable stock.
- Warehouse-level unallocated stock remains included in warehouse totals and must not disappear merely because no exact location is assigned.
- Internal transfers must not inflate total store stock.
- Finalized stock documents remain immutable; corrections use the approved linked correction/reversal workflows.
- A report total must be drillable to its contributing movement records and source documents.
- If records cannot explain a displayed value, show an explicit incomplete-data state.
- Distinguish zero, empty, unavailable, stale, offline, and error states.
- Sample figures in design prototypes are not production data.

## 8. Acceptance criteria

- Users can access Current stock, Stock movements, and Alerts from the inventory reporting area.
- Current stock can be filtered by warehouse and product search.
- Product variants and quantity precision are preserved.
- Stock movements can be filtered by movement type and date range and open their source documents.
- Inter-warehouse transfers distinguish source, destination, in-transit, partial receipt, and unresolved quantities.
- Low-stock and zero-stock alerts navigate to the Products list with the corresponding filter active.
- In-transit alerts navigate to the transfer list with awaiting-receipt filtering active.
- Unresolved-document alerts navigate to the relevant list with an actionable unresolved filter.
- Alert navigation preserves relevant warehouse scope and restores the previous report context on return where feasible.
- Reports are read-only and use authoritative inventory data.
- Inventory valuation is separate and only appears when an authoritative costing basis is available.

## 9. Out of scope

- Defining inventory ledger implementation, costing algorithms, or accounting recognition.
- Direct stock editing from reports.
- New stock movement types or exceptions not approved in the owning domain specifications.
- Additional visual detail beyond the bounded §10 addendum and D-146 shared tokens; implementation details.


## ۱۰. اعمال بصری گزارش‌های موجودی — Draft برای بازبینی مالک

### ۱۰.۱ قاب و فیلترهای مشترک

- عنوان گزارش و انتخاب نمای جاری در بالای صفحه؛ بازه شمسی و انبار در کنترل‌های فشرده و قابل مشاهده قرار گیرند.
- فیلترهای تکمیلی در Bottom Sheet مشترک باز شوند؛ چیپ‌های فیلتر فعال با امکان حذف جداگانه زیر نوار فیلتر دیده شوند.
- مقدارهای شاخص فقط از داده معتبر دامنه نمایش داده شوند. حالت صفر واقعی، بدون نتیجه فیلتر، داده قدیمی/آفلاین و خطای دریافت از نظر متن و آیکون متفاوت باشند.

### ۱۰.۲ موجودی فعلی

- خلاصه موجودی در کارت‌های محدود و هم‌عرض نشان داده شود؛ سپس فهرست کالاها با نام، کد LTR، انبار، مقدار و واحد، وضعیت موجودی و محل در صورت وجود.
- مقدار تجمیعی و مقدار هر انبار از یکدیگر جدا باشند. برای تنوع‌ها، هویت و مقدار هر تنوع حفظ شود.
- هشدار کمبود با برچسب و آیکون در ردیف همان کالا/انبار نمایش داده شود؛ هیچ دکمه ویرایش مستقیم موجودی در گزارش وجود ندارد.

### ۱۰.۳ گردش موجودی

- هر ردیف شامل نوع گردش، تاریخ سند، مقدار علامت‌دار، انبار و مرجع سند باشد؛ ترتیب زمانی جدیدترین ابتدا مطابق منبع.
- گردش‌های انتقالی با پیوند مشترک قابل تشخیص باشند؛ مقدار خروج و ورود به انبارهای جدا منتسب شوند.
- فیلتر نوع گردش و بازه تاریخ در سطح کنترل‌های فشرده بمانند؛ پیوند سند به صفحه جزئیات فقط‌خواندنی برود.

### ۱۰.۴ هشدارها

- هشدارهای کمبود، اتمام یا موارد عملیاتی فقط وقتی نمایش داده شوند که منبع معتبر آن‌ها را پشتیبانی کند.
- شدت با رنگ معنایی، آیکون و متن توضیحی مشخص شود؛ هشدارهای مشابه بر اساس منبع گروه‌بندی شوند، نه اینکه چند کارت تکراری ساخته شود.
- هر هشدار به مقصد عملیاتی مصوب می‌رود؛ گزارش به‌تنهایی موجودی یا سند را تغییر نمی‌دهد.

### ۱۰.۵ پاسخ‌گویی و مرز بازبینی

- در 320dp کارت‌ها تک‌ستونه یا ردیف‌های فشرده می‌شوند؛ جدول چندستونه فقط در عرض کافی و طبق ساختار مصوب استفاده شود.
- شناسه‌ها LTR، تاریخ‌ها شمسی و ارقام/واحدها مطابق تنظیم فروشگاه باشند. Light/Dark/System از D-146 پیروی کنند.
- این پیش‌نویس رنگ و چیدمان را تعیین می‌کند، نه محاسبه موجودی، بهایابی، انواع گردش یا آستانه هشدار را. وضعیت Draft تا تأیید مالک باقی می‌ماند.
