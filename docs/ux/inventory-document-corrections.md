# UX: finalized inventory document corrections and reversals

**Status:** Approved UX for Stage 1 — all product decisions in section 8 are approved; remaining details are implementation/domain clarifications.  
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.  
**Scope:** Shared correction principles and user flows for finalized inventory documents. This proposal does not define database schema, accounting postings, or visual styling.

## 1. Purpose

Finalized inventory documents must remain immutable. When a finalized operation is wrong or must be undone, the app must preserve the original record and create a traceable compensating document or correction workflow.

This proposal establishes shared UX rules across:
- Purchase receipts.
- Inter-warehouse transfers (dispatch and destination receipt stages).
- Internal location transfers.
- Stocktakes and their adjustment documents.
- Future inventory return and disposition workflows, when separately approved.

The correction type must match the original operation. A generic direct stock edit or unrestricted “undo” action is not allowed.

## 2. Shared principles

1. Draft documents may be edited or cancelled under their own workflow rules.
2. Finalized documents and posted movements are immutable; no hard delete or silent rewrite.
3. Every correction references the original document and, where relevant, the exact affected line/stage.
4. The correction records a reason, system timestamp, operator identity/context, and a human-readable note when supplied.
5. The app previews the exact stock effect before confirmation.
6. The domain layer validates current stock, location status, document state, and correction eligibility.
7. Corrections are atomic across all submitted lines: all eligible effects post, or none do.
8. Repeated submission/retry must not duplicate a correction.
9. Historical views show the original and its linked correction(s), with clear status and navigation in both directions.
10. A correction never rewrites prior sales, purchase, payment, or document snapshots.

## 3. Entry points and discovery

Provide correction actions from:
- Finalized document details, through a clearly named action such as **Create correction** or the operation-specific action.
- Relevant product/warehouse/location movement history, opening the source document before correction.

Do not expose correction actions from generic product quantity fields or unrelated shortcuts.

The source document detail must show:
- Finalized status and original reference.
- Whether it has already been fully or partially corrected.
- Linked correction documents and their statuses.
- Remaining correctable quantity or stage, supplied by domain logic.

## 4. Proposed correction flow

### Step 1 — Select correction type

The system derives eligible correction types from the original document and its current state. The user must not choose an arbitrary stock movement type.

Examples:
- Receipt correction: a linked reverse receipt / receipt correction.
- Internal location transfer correction: a linked reverse internal transfer.
- Inter-warehouse transfer after dispatch: linked return transfer with dispatch and destination receipt stages; ordinary cancellation is unavailable.
- Stocktake correction: linked correction/reversal document preserving the original stocktake and adjustment movements.

If no safe correction is supported for the current state, explain why and do not offer a misleading action.

### Step 2 — Identify affected lines and quantities

- Show original lines, units, locations, and finalized quantities as read-only reference.
- Let the user select eligible lines and enter the quantity to correct only where partial correction is supported.
- Never prefill a quantity in a way that implies the entire original quantity must be reversed without making that explicit.
- Prevent correction beyond the remaining correctable quantity.
- Require exact variant and location identity where the original movement used them.
- Display already corrected and remaining quantities separately.

### Step 3 — Reason and review

Require a correction reason from a controlled list supplied by product/domain rules; allow an optional note.

Before confirmation, show:
- Original document and stage.
- Correction type and reason.
- Affected products/variants and quantities.
- Source/destination locations or warehouses.
- Expected stock effect by affected stock-holding context.
- Any blocked line and the reason it cannot be corrected.

The user must explicitly confirm the operation.

### Step 4 — Post and navigate

- Revalidate eligibility and current stock immediately before posting.
- Apply all correction lines atomically.
- Keep the original document unchanged.
- Create a permanent link between original and correction.
- Refresh product, warehouse/location, movement, and document views.
- Return to the original document or originating context and show the correction reference and result.
- On failure, post no partial effect and preserve entered correction data where possible.

## 5. Operation-specific boundaries

### 5.1 Purchase receipt

A receipt correction must not alter the purchase invoice or supplier payable by itself. It corrects the physical stock receipt through a linked inventory document. If the correction affects purchase received/remaining quantities, the purchase domain must validate and update those derived figures consistently.

Approved Stage 1: partial correction is allowed only when the domain can validate the remaining correctable quantity. If received stock has already been sold, transferred, or consumed, block correction until that quantity is returned/recovered through a valid workflow. Do not force negative stock or rewrite downstream documents.

### 5.2 Internal location transfer

Correction must reverse the actual source/destination movement and preserve the original location history. It must not be represented as an unrelated stock decrease/increase.

Approved Stage 1: partial line/quantity correction is allowed only when the workflow can validate the remaining correctable quantity; otherwise require full-document reversal.

### 5.3 Inter-warehouse transfer

Before dispatch, the draft may be cancelled under the transfer workflow. After dispatch, ordinary cancellation remains prohibited. A return/reverse transfer must follow explicit dispatch and destination receipt stages. In-transit, received, damaged, and unresolved discrepancy quantities must remain distinct.

Approved Stage 1: after dispatch, return uses a linked return transfer with dispatch and destination receipt stages; ordinary cancellation is unavailable. Returned quantities and unresolved discrepancies remain distinct.

### 5.4 Stocktake and adjustment

A finalized stocktake and its adjustment movements remain immutable. A correction document links to the stocktake and identifies the adjustment lines being compensated. It must not rewrite the physical count or original expected quantity.

Approved Stage 1: correction targets only the specific adjustment lines/quantities being corrected, where supported. The original count is never rewritten; current stock and the no-negative-stock rule are revalidated.

## 6. States and exceptional cases

- **No correction available:** explain state/eligibility reason.
- **Already fully corrected:** show linked correction; disable further correction.
- **Partially corrected:** show original, corrected, and remaining quantities.
- **Insufficient current stock:** block a stock-decreasing correction; identify affected lines and current availability.
- **Stock moved since original operation:** validate against current authoritative ledger; do not assume original stock remains at its original location.
- **Inactive location/warehouse:** preserve historical reference; correction must use an explicitly valid destination or an approved exception workflow.
- **Original document unavailable/stale:** block posting until authoritative source data is refreshed.
- **Concurrent/repeated submission:** enforce atomicity and idempotent retry.
- **Offline:** allow a local draft only if supported; do not report a correction as posted unless the authoritative local transaction succeeds.
- **Failure:** no partial stock effect; preserve input and provide a safe retry path.

## 7. Acceptance criteria

- Finalized inventory documents cannot be edited or deleted.
- Correction actions are available only when the original document state supports a safe correction.
- Every correction is linked to the original document and affected lines/stages.
- The original remains visible and unchanged.
- Correction reason and audit context are retained.
- The user reviews the exact stock effect before confirmation.
- Current stock and eligibility are revalidated at posting.
- No correction can create negative stock.
- Posting is atomic and retry-safe.
- Partial corrections, where supported, cannot exceed the remaining correctable quantity.
- Original and correction records link to each other from document and movement history.
- Failure never leaves a partial correction.

## 8. Approved Stage 1 product decisions

1. **Correction model:** approved — the shared linked-correction model and prohibit direct editing/deletion of finalized inventory documents.
2. **Partial corrections:** approved — partial line/quantity corrections only where the specific workflow can validate remaining correctable quantity; otherwise require full-document reversal.
3. **Receipt correction after downstream use:** approved — if received stock has already been sold, transferred, or consumed, block the correction until the quantity is returned/recovered through a valid workflow; do not force stock negative or rewrite downstream documents.
4. **Reason and audit:** approved — require a correction reason for every finalized correction; optional explanatory note; system-generated timestamp and operator context.
5. **Inter-warehouse return:** approved — after dispatch, use a linked return transfer with dispatch and destination receipt stages; do not use ordinary cancellation.
6. **Stocktake correction:** approved — target only the specific adjustment lines/quantities being corrected, where supported; never rewrite the original count.

## 9. Remaining implementation/domain clarifications

These details must be resolved during domain design without reopening the approved user-facing rules:

1. Exact document types and ledger event representation for each correction workflow.
2. Controlled correction reason catalog and required audit metadata fields.
3. Transaction boundaries and idempotency keys for correction posting and retries.
4. Exact derivation of remaining correctable quantities across linked partial corrections.
5. Handling of location/warehouse deactivation when historical corrections still reference them.
6. Accounting treatment of correction documents and any related supplier/customer financial documents.

## 10. Out of scope

- Visual detail beyond the bounded §11 addendum; shared tokens are governed by D-146.
- Database schema, ledger event structure, and accounting journal implementation.
- Supplier credit notes, customer returns, payment reversals, and sales invoice correction workflows; these require their own domain rules.
- Multi-user approval and segregation-of-duties workflows.


## ۱۱. اعمال بصری اصلاح و برگشت اسناد موجودی — Draft برای بازبینی مالک

- صفحه اصلاح از سربرگ خواندنی سند قطعی مبدأ شروع شود: نوع سند، شماره LTR، تاریخ، انبار/طرف مرتبط و وضعیت فعلی. هویت سند اصلی از سند اصلاحی جدید با سطح و عنوان جدا نمایش داده شود.
- گام انتخاب نوع اصلاح و ردیف‌های متأثر در گروه‌های جدا قرار گیرند. مقدار اصلی، مقدار اصلاحی و مقدار اثرگذار باید در صورت وجود در منبع، جدا و با واحد روشن نمایش داده شوند؛ از ادغام آن‌ها در یک عدد مبهم پرهیز شود.
- فیلد دلیل اصلاح اجباری و از نظر بصری برجسته باشد؛ اما تا زمان تعیین‌تکلیف قواعد منبع، گزینه یا علت آماده جدید ساخته نشود.
- صفحه بازبینی، سند مبدأ، دامنه ردیف‌ها، دلیل و اثر مورد انتظار را در خلاصه قابل اسکن نشان دهد. اقدام قطعی با دکمه Primary و تأیید صریح مشخص شود؛ لغو/بازگشت اقدام ثانویه و ایمن باشد.
- نتیجه موفق باید پیوند سند اصلاحی و سند مبدأ را حفظ کند. تاریخچه هرگز به‌صورت حذف/ویرایش درجا نمایش داده نشود.
- حالت سند غیرقابل اصلاح، سند مبدأ ناموجود، دسترسی ناکافی، دوره بسته، داده قدیمی، شکست اعتبارسنجی یا ثبت و تکرار درخواست باید با برچسب و پیام روشن مشخص شوند؛ هیچ اقدام نامعتبر شبیه دکمه فعال طراحی نشود.
- از همان توکن‌های D-146، هدف لمسی 48×48dp، تاریخ شمسی، ارقام تنظیم‌شده و شناسه‌های LTR استفاده شود.
- این بخش فقط ظاهر گردش تعریف‌شده در §4 را مشخص می‌کند؛ Proposed بودن بخش‌هایی از گردش، ابهام‌های §9 و مرزهای اسناد مالی/فروش/بازگشت همچنان باز هستند. وضعیت Draft باقی می‌ماند.
