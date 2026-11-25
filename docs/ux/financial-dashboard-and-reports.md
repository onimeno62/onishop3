# UX specification: financial dashboard and reports navigation

**Status:** Approved UX baseline for Stage 1. The four decisions in Section 6 are approved.
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.
**Scope:** Financial dashboard summary, financial alerts, drill-down from financial metrics, and a dedicated reports destination in primary navigation. This document complements the approved cash/bank/check, expense, person-account, payment, and invoice UX specifications.

## 1. Purpose

Provide a concise financial overview without turning the dashboard into a full accounting screen. Every displayed total must be traceable to authoritative financial records and open its underlying movements and source documents.

## 2. Dashboard structure

The financial dashboard should present, in order:

1. Four distinct financial summary cards at the top.
2. Financial alerts and items requiring attention.
3. Shortcuts to common finance operations.
4. Selected trends and summaries, where reliable data is available.
5. Recent financial activity, subject to screen space and user value.

The four cards are:
- **Cash balance:** authoritative total of active cash registers.
- **Bank balance:** authoritative book balance across active bank accounts.
- **Received checks not yet collected:** shown separately as non-spendable funds.
- **Issued checks not yet cleared:** shown separately as outstanding payment commitments.

Rules:
- Never combine uncollected checks with available cash or bank funds.
- Keep cash, bank, received checks, and issued checks visually and semantically distinct.
- Use the configured currency display convention (Rial storage; Toman display by default).
- Never show unknown or stale values as zero.
- Loading, empty, zero, stale, offline, and error states must be distinguishable.
- Apply the product's approved privacy/masking behavior to amounts.

## 3. Financial alerts

Show financial alerts on the dashboard when actionable or time-sensitive items exist, such as:
- Checks approaching due date, overdue, returned, or awaiting collection.
- Unmatched bank statement lines or unresolved reconciliation differences.
- Unsettled payment items or other finance workflow exceptions.
- Upcoming or missed recurring-expense review items, where applicable.

Each alert must:
- Identify its source and severity.
- Explain briefly what requires attention.
- Show a meaningful count or amount only when authoritative.
- Open the relevant filtered list or source detail when selected.
- Avoid fabricated, duplicate, or non-actionable warnings.
- Respect offline/stale-data status and show when the information was last updated where useful.

Alerts are navigation and prioritization aids; they must not create, settle, or alter financial records by themselves.

## 4. Metric drill-down

Selecting any financial summary number/card opens a detail view containing:
- The exact account, check-state, or scope represented by the selected metric.
- The authoritative movements and records that contribute to the displayed total.
- Source-document references (payment, receipt, transfer, check, expense, invoice, or reconciliation record as applicable).
- Relevant date range and filters.
- A clear distinction between posted, pending, cleared, returned, and unreconciled records.

The detail view must preserve the metric's scope and cutoff. It must not silently substitute a different date basis or include unrelated financial states. If the underlying records cannot fully explain the displayed value, show an explicit incomplete-data state rather than a misleading drill-down.

## 5. Reports in primary navigation

- Reports is a distinct module/destination in the app's primary navigation architecture, not merely a dashboard card or a subsection buried inside an unrelated finance screen.
- The reports landing page groups available reports by domain (financial, sales, purchases, inventory, and people/accounts) according to enabled Stage 1 capabilities.
- The existing bottom-navigation model remains intact: Home, Sales, Products, a user-configurable fourth destination, and More. Reports is available as a first-class destination through primary navigation and may be selected for the configurable fourth slot; it must not displace the three fixed destinations or More.
- A report opened from a dashboard card or alert should retain its relevant scope and filters.
- Reports must disclose date basis, filters, generation time, and source limitations where relevant.
- Reports are read-only; any corrective or financial action must route to its canonical workflow.

## 6. Approved product and UX decisions

1. **Four financial cards:** Keep the four financial summary cards at the top of the financial dashboard: cash, bank, received uncollected checks, and issued uncleared checks.
2. **Financial alerts:** Display actionable financial alerts on the dashboard.
3. **Dedicated reports destination:** Reports is a separate destination/module in primary navigation, while preserving the existing configurable bottom-navigation structure.
4. **Metric drill-down:** Selecting any financial number opens the movements and source documents that make up that number, with the same scope and cutoff.
5. **Separate reporting bases:** Cash flow is reported separately from recorded income and expenses; neither is used as a substitute or proxy for the other.



## 6.1 Cash flow versus recorded income and expenses

The cash-flow report and the income/expense reports are separate reporting views and must not be conflated:

- **Cash flow** represents actual movements of funds through cash registers and bank accounts, using the applicable posted financial movements.
- **Recorded income and expenses** represent income and expense records under their own recognition and document rules; they are not inferred merely from cash received or paid.
- A sale or expense may be recorded without being fully paid, and a payment may settle an earlier obligation. Therefore, the two views can legitimately differ in amount and timing.
- Internal transfers between the store's own cash and bank accounts are movements between accounts, not store-level income or expense.
- Received checks awaiting collection remain distinct from spendable cash and bank funds, consistent with the approved check and cash/bank rules.

The report UI must label the selected basis clearly and provide drill-down to the authoritative movements or source documents. It must not label cash receipts as income, cash payments as expenses, or calculate profit from net cash flow.

## 7. Acceptance criteria

- The four approved financial cards appear at the top of the financial dashboard.
- The four financial categories remain separate; uncollected checks are never counted as spendable cash/bank.
- Actionable financial alerts appear when valid source data supports them; no synthetic warnings are shown.
- Selecting a card or metric opens its contributing movements and source documents.
- Drill-down preserves scope, date basis, and cutoff and exposes incomplete data.
- Reports is independently discoverable in primary navigation and can be assigned to the configurable fourth bottom-navigation slot.
- Reports and dashboard summaries use authoritative domain data and never mutate financial records.
- Cash-flow totals are based on actual cash/bank movements; recorded income and expenses follow their own document/recognition rules.
- Internal transfers do not inflate store-level income, expenses, or net cash flow; received uncollected checks are not presented as spendable cash/bank.
- Unknown, stale, offline, zero, and empty states are represented distinctly.

## 8. Out of scope

- Financial formulas, accounting recognition, or settlement rules not already approved in their owning domain specifications.
- New financial transaction types or direct balance editing.
- Additional visual detail beyond the bounded §9 addendum and D-146 shared tokens; animations and implementation details.
- Full statutory/accounting reports or tax compliance requirements not yet approved.


## ۹. اعمال بصری Drill-down داشبورد مالی — Draft برای بازبینی مالک

- صفحه مقصد باید عنوان شاخص انتخاب‌شده، محدوده دقیق، تاریخ مبنا/برش زمانی و حساب یا وضعیت چک مربوط را در سربرگ قابل مشاهده نگه دارد.
- چهار گروه پولی مصوب (صندوق، بانک، چک دریافتی وصول‌نشده، چک صادره وصول‌نشده) در جزئیات نیز از هم جدا بمانند؛ چک وصول‌نشده هرگز با وجه قابل خرج ادغام نشود.
- خلاصه شاخص در یک سطح خنثی و فهرست گردش‌ها در ردیف‌های قابل اسکن نمایش داده شوند. هر ردیف نوع گردش، تاریخ، مبلغ، حساب/صندوق، وضعیت و مرجع سند را فقط در صورت دسترس‌بودن منبع معتبر نشان دهد.
- فیلتر تاریخ و وضعیت، در صورت مرتبط‌بودن با شاخص، در ناحیه فشرده قرار گیرند؛ دامنه/برش شاخص بدون تغییر به Drill-down منتقل شود.
- وضعیت‌های ثبت‌شده، در انتظار، وصول‌شده، برگشتی و تطبیق‌نیافته مطابق دامنه و منبع خود جدا نمایش داده شوند؛ هیچ برچسب تازه‌ای برای بازتعریف وضعیت مالی ساخته نشود.
- اگر اسناد مبنا کامل نیستند، پیام «اطلاعات برای توضیح کامل این مانده کافی نیست» یا متن معادل نمایش داده شود و مقدار به‌عنوان صفر/قطعی بازنمایی نشود.
- پیوند سند به جزئیات فقط‌خواندنی و مسیر برگشت به داشبورد با حفظ فیلتر و زمینه باشد. هیچ اقدام مالی از صفحه گزارش/Drill-down مستقیماً اجرا نشود.
- Light/Dark/System، RTL، تاریخ شمسی، واحد پول و ماسک اطلاعات حساس از D-146 و اسناد امنیتی پیروی کنند. وضعیت Draft تا بازبینی مالک باقی می‌ماند.
