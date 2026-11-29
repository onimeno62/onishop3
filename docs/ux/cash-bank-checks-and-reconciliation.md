# UX specification: cash, bank accounts, checks, and reconciliation

**Status:** Approved UX for Stage 1. All twelve product and UX decisions in Section 10 are approved.  
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.  
**Scope:** Cash registers, bank accounts, cash/bank transactions, check portfolio, account transfers, reconciliation, and financial summaries. This document complements approved payment dialogs, person-account ledger, invoices, and expenses; it does not replace their domain rules.

## 1. Purpose and boundaries

This module gives the store one traceable view of where money and payment instruments are held and how they move.

Principles:
- Cash, bank balances, and checks are distinct asset/holding contexts; a check is never displayed as cash or available bank funds merely because it was received.
- Payments and receipts remain governed by the existing payment workflow. This module provides account-level views and permitted operations, not a parallel payment engine.
- Transfers between cash/bank accounts are internal movements, not income or expense.
- A transfer of a received check to a supplier changes its holder/location but does not by itself settle the supplier payable. Actual collection governs settlement according to the approved financial policy.
- All balances and reconciliation differences come from authoritative financial records; UI must not infer or silently repair them.
- Finalized financial events are immutable and corrected through linked, auditable operations.
- Stage 1 is single-user and offline-first.

## 2. Main structure and navigation

Suggested entry points:
- Main navigation > Finance, with concise sub-sections: Overview, Cash, Bank, Checks, Transfers, Reconciliation.
- Dashboard cards for cash/bank balances, checks requiring attention, and unreconciled differences.
- Payment/receipt details link to the affected cash, bank, or check record.
- Expense and person-account details link to related settlement records.

Keep the default overview simple. Advanced account details and reconciliation controls may be progressively disclosed.

## 3. Cash registers

A cash register represents a distinct physical cash-holding context (for example, main till or secondary till).

List and details should show:
- Account/register name and active status.
- Authoritative current balance.
- Last movement date.
- Recent receipts, payments, and transfers.
- Filterable movement history with date, type, reference, description, inflow, outflow, and balance when authoritative.

Operations:
- Receive/payment actions open the existing shared payment workflow with the selected cash context prefilled.
- Cash count is a physical observation, not a direct balance edit. Any discrepancy must use a separate documented reconciliation/adjustment workflow.
- Opening balance is entered only through guided store setup or an explicitly authorized opening-balance workflow.
- Deactivation is blocked while balance or unresolved transactions remain; historical references remain visible.

## 4. Bank accounts

Each bank account should show its name, bank label, masked account/IBAN details where stored, active status, authoritative book balance, last movement, and movement history.

Rules:
- Do not expose full sensitive account identifiers unnecessarily.
- Deposits, withdrawals, bank fees, and incoming/outgoing payments must link to their source financial event.
- Transfers between the store's own accounts are internal transfers, not income/expense.
- A bank statement import or manual statement entry must not directly mutate book balances.
- Deactivation is blocked while unresolved transactions or a nonzero authoritative balance remain, unless an approved closing workflow handles them.

## 5. Internal cash/bank transfers

A transfer moves value between two store-controlled cash/bank accounts.

- Source and destination must differ.
- Amount must be positive and within transferable source balance.
- Draft creation has no balance effect.
- Finalization posts paired source-outflow and destination-inflow entries atomically, linked by one transfer identity.
- Fees, if any, are recorded separately with an explicit expense/category treatment; never silently reduce the transfer amount.
- A failed save/finalization must not leave only one side posted.
- Finalized transfers are immutable; correction uses a linked reversal/correction workflow.
- Transfer does not create income, expense, customer receipt, or supplier payment.
- Cash-to-bank deposits and bank-to-cash withdrawals may use the same transfer model with clear labels and optional reference/note.

## 6. Check portfolio

The check area is a lifecycle-oriented register, not a cash balance.

Suggested groups:
- Received checks.
- Issued checks.
- Checks transferred/endorsed to another holder.
- Presented/awaiting collection.
- Collected/cleared.
- Returned/rejected.
- Cancelled/voided where the applicable policy allows.

Each check detail should show amount, due date, issuer/drawer, beneficiary, bank/branch/account identifiers as permitted, check number, source document/payment, current holder/location, lifecycle events, and settlement state.

Critical distinctions:
- Check lifecycle and debt settlement are separate dimensions.
- A received check may or may not settle a receivable immediately according to the policy snapshot applied when received.
- A check transferred to a supplier does not settle supplier payable until actual collection; the check remains tracked as transferred and awaiting collection.
- If a transferred check is returned, do not increase supplier payable again when it was never reduced; retain actual holder/location and reverse the asset transfer only if the check physically returns.
- A replacement supplier payment is a separate explicit payment; never auto-create one.
- Issued checks must not be shown as completed bank outflow before the authoritative lifecycle/policy says they have cleared.
- Returned checks require explicit handling and linked financial effects under the approved check policy; never infer a generic effect.

## 7. Reconciliation

### 7.1 Cash count reconciliation

User enters counted physical cash and count time. The app compares it with the authoritative expected balance at the same effective point, accounting for movements during the count where reliable ordering is available.

- Difference is shown explicitly as surplus/shortage.
- No automatic adjustment or silent balance overwrite.
- User must review and confirm a separate reconciliation/adjustment record with a reason.
- If movements cannot be reliably reconstructed, block finalization and explain why.

### 7.2 Bank statement reconciliation

Stage 1 may support manual statement-line entry/import only if a reliable supported format is defined. Each statement line is matched to an existing book movement or marked as an unmatched item for review.

- Matching is explicit and reversible before finalization.
- Duplicate statement lines are detected using available identifiers and amount/date/reference checks; uncertain matches require user review.
- Unmatched bank fees/interest or other events are routed to the appropriate expense/income workflow only after explicit classification.
- Reconciliation must not create or delete financial events silently.
- Show statement closing balance, book balance at the same cutoff, matched lines, unmatched lines, and difference only when all inputs are authoritative.
- Finalized reconciliation preserves its statement snapshot and match history; corrections are linked and auditable.

### 7.3 Check reconciliation

Check reconciliation focuses on lifecycle events and holder/location, not cash count. Outstanding, overdue, returned, and transferred-awaiting-collection checks must be separately filterable.

## 8. Financial overview and reports

Overview should present distinct totals:
- Cash balance.
- Bank balance.
- Received checks not yet collected.
- Issued checks not yet cleared.
- Other check states requiring attention.

Never combine checks with available cash/bank funds into one spendable total. If a broader total is shown, label it clearly as a non-cash-inclusive asset/obligation summary and explain its composition.

Reports:
- Cash/bank movement statement by account and date range.
- Transfers between own accounts, excluded from income/expense totals.
- Check aging and lifecycle status.
- Reconciliation status and unresolved differences.
- Drill-down to source payment, expense, invoice, transfer, or check event.
- Export selected account, date range, and filters; generated timestamp included.

## 9. Errors, offline behavior, and safety states

Handle: stale balance, incomplete movement history, duplicate submission, transfer posting failure, account deactivated during form, check lifecycle conflict, missing statement lines, ambiguous match, offline import failure, reconciliation with concurrent movements, and insufficient permissions.

Safety requirements:
- Disable balance-sensitive actions if authoritative balance is unavailable or stale.
- Preserve user-entered data after recoverable failure.
- Use idempotent finalization to prevent duplicate posting.
- Never present unknown balance as zero.
- Clearly distinguish draft, posted, pending, cleared, returned, and reconciled states.

## 10. Approved product and UX decisions

1. **Finance navigation:** Approve one Finance area with Overview, Cash, Bank, Checks, Transfers, and Reconciliation sub-sections, while dashboard cards deep-link to relevant filtered views.
2. **Cash registers:** Should Stage 1 support multiple named cash registers? Proposal: yes, with one default primary register and optional additional registers.
3. **Bank accounts:** Approve multiple bank accounts, each independently tracked, with masked identifiers and explicit active/deactivated states.
4. **Internal transfers:** Approve one shared transfer workflow for cash↔cash, cash↔bank, and bank↔bank; paired entries post atomically and do not affect income/expense.
5. **Transfer fees:** Approve separate explicit fee recording through the expense workflow; never net fees invisibly from the transferred amount.
6. **Check register:** Approve separate received, issued, transferred, pending collection, cleared, returned, and voided states, preserving the approved check-policy snapshot and separating lifecycle from debt settlement.
7. **Supplier check endorsement:** Approve that transfer/endorsement to supplier does not settle supplier payable until actual collection; a replacement payment must be separately initiated.
8. **Cash count:** Approve physical cash count with explicit surplus/shortage review and a separate reasoned adjustment record; never direct-edit the balance.
9. **Bank reconciliation scope:** For Stage 1, approve manual statement-line entry/import only after a supported format is specified; matching and unmatched items require explicit review, with no silent balance mutation.
10. **Reconciliation finalization:** Approve immutable reconciliation snapshots with linked corrections; block finalization when movement ordering or authoritative balances cannot be reconstructed reliably.
11. **Summary presentation:** Approve showing cash, bank, received checks, and issued checks as separate totals; never include uncollected checks in spendable cash/bank balance.
12. **Opening balances and deactivation:** Approve opening balances only through guided setup/authorized opening workflow; prevent deactivation while nonzero balances or unresolved items remain, retaining historical references.

## 11. Acceptance criteria

- Cash, bank, and checks are distinct holding/asset contexts.
- A check is never represented as available cash/bank before the applicable collection/settlement state.
- Internal transfers create linked paired entries atomically and are excluded from income/expense.
- Transfer fees are separately classified and traceable.
- Check lifecycle events do not implicitly settle or reopen debt contrary to the approved policy.
- Cash counts cannot directly edit balances; differences require a reasoned reconciliation record.
- Bank statement matching never silently creates, deletes, or changes book movements.
- Reconciliation snapshots retain their source lines and match history.
- Unknown or stale balances block safety-critical actions rather than appearing as zero.
- All finalized financial events are immutable and corrected through linked workflows.
- Every summary and report drills down to authoritative source records.

## 12. Out of scope

- Automatic bank API connections or live bank feeds.
- Automated payment execution or bank transfer initiation.
- Full accounting ledger, chart of accounts, and statutory statements.
- Multi-user approvals and role-based authorization workflows beyond Stage 1.
- OCR/AI extraction of bank statements or checks.
- Additional visual detail beyond the bounded §13 addendum and D-146 shared tokens; implementation, database schema, and exact bank import file-format support until a format is selected.


## ۱۳. اعمال بصری صندوق، بانک، چک و مغایرت‌گیری — Draft برای بازبینی مالک

### ۱۳.۱ صندوق و حساب بانکی

- فهرست صندوق‌ها و حساب‌ها از ردیف‌های مستقل با نام، وضعیت فعال/بایگانی، مانده معتبر و تاریخ آخرین گردش تشکیل شود. صندوق و بانک در گروه‌های جدا باقی بمانند.
- جزئیات هر حساب، مانده، شناسه‌های مجاز/ماسک‌شده و فهرست گردش‌ها را نشان دهد. شماره حساب/شبا فقط به میزان مجاز و با ماسک مناسب نمایش داده شود.
- گردش هر ردیف تاریخ، نوع، مرجع، شرح، ورودی، خروجی و مانده معتبر را در سلسله‌مراتب ثابت نشان دهد؛ مبالغ ورودی و خروجی از نظر متن/علامت قابل تشخیص باشند.
- انتقال داخلی با دو طرف مبدأ/مقصد و پیوند مشترک نمایش داده شود؛ به‌عنوان درآمد یا هزینه نشان داده نشود.
- شمارش نقدی به‌صورت «ثبت شمارش فیزیکی» نمایش داده شود، نه ویرایش مانده. اختلاف مثبت/منفی در صفحه بازبینی و همراه دلیل اجباری نشان داده شود.

### ۱۳.۲ دفتر چک

- فهرست چک‌های دریافتی و صادره در دو گروه/تب مجزا قرار گیرند؛ فیلترهای وضعیت چرخه عمر و دارنده/محل نگهداری به‌صورت کنترل‌های فشرده نمایش داده شوند.
- هر ردیف چک مبلغ، شماره LTR، بانک، تاریخ سررسید شمسی، طرف مرتبط و وضعیت چرخه عمر را نشان دهد. وضعیت تسویه بدهی، در صورت نمایش، یک نشانگر جدا از وضعیت چرخه عمر باشد.
- جزئیات چک، مشخصات، سند مبدأ، دارنده فعلی و خط زمانی رویدادهای append-only را از بالا به پایین نمایش دهد. انتقال به تأمین‌کننده با وضعیت دارنده/محل مشخص شود و نباید ظاهر «پرداخت تسویه‌شده» بگیرد.
- وضعیت‌های چرخه عمر مصوب با رنگ معنایی، آیکون و برچسب کامل نمایش داده شوند؛ وضعیت‌های دریافت/تسویه بدهی جدا باقی بمانند. وضعیت‌های نامعلوم/مورد اختلاف باید خنثی و همراه توضیح باشند.
- هیچ گزینه پاک‌کردن، تغییر تاریخچه، تسویه جزئی چک یا تغییر وضعیت ضمنی اضافه نشود. رویدادهای برگشت/وصول فقط از اقدام‌های موجود و مطابق قواعد چک ارائه شوند.

### ۱۳.۳ مغایرت‌گیری و حالت‌های ایمنی

- شمارش صندوق، تطبیق صورت‌حساب بانک و تطبیق چک سه مسیر جدا با سربرگ/نشانه مستقل باشند.
- صورت‌حساب بانک، مانده دفتری، ردیف‌های تطبیق‌یافته، تطبیق‌نیافته و اختلاف در گروه‌های مستقل نمایش داده شوند؛ مورد مبهم به‌عنوان تطبیق قطعی رنگ‌آمیزی نشود.
- داده قدیمی، تاریخچه ناقص، مانده نامعتبر، تراکنش هم‌زمان، دسترسی ناکافی و آفلاین در کنترل‌های حساس باعث وضعیت هشدار/مسدودسازی صریح شوند؛ مانده ناشناخته هرگز صفر نمایش داده نشود.
- شناسه‌ها LTR، تاریخ‌های سند شمسی و مبالغ مطابق تنظیم نمایش باشند. Light/Dark/System از D-146 استفاده کنند؛ وضعیت Draft تا تأیید مالک باقی می‌ماند.
- این بخش هیچ قاعده تسویه چک، نگاشت مالی، فرمت واردکردن صورت‌حساب یا سیاستی را که در سند/تصمیم‌ها باز است حل نمی‌کند.


## 14. Bank reconciliation — D-146 visual application (Draft, Batch 2, 2026-11-29)

- Keep bank account identity and statement period in a compact Surface header; account identifiers remain masked according to the approved security policy.
- Separate statement balance, book balance, matched rows, unmatched statement rows, unmatched book entries, and difference into labeled groups. The difference is a signed amount with an explicit label; do not use color alone.
- A matched row shows both source references and the matched amount. An unmatched row uses a neutral/warning state with the reason where known; never color an unresolved item as successfully reconciled.
- Preserve the existing review/confirmation step before final reconciliation. A finalization control is visually distinct from row selection and cannot be triggered by opening a row.
- The import entry point and file-picker affordance remain visually generic until D-9 selects a supported bank-statement format. Do not name or promise CSV, Excel, OFX, or any other format.
- Offline, stale statement, duplicate import, permission, and mismatch states use the existing §9 safety patterns. Amounts use tabular numerals and source links remain visible.

**Status:** Visual application Draft. D-9 import-format decision and D-7 device/accessibility QA remain; no reconciliation or accounting rule is changed.
