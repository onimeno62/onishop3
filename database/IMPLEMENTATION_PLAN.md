# برنامه اجرایی دیتابیس Stage 1 — محدوده مستقل از برنامه

**مالک برنامه کاربردی:** ایجنت z.ai  
**مالک این شاخه:** فقط SQLite schema، migration، seed، constraint، view و آزمون دیتابیس  
**مبنای طراحی:** `docs/superpowers/specs/2026-11-04-database-core-design.md`  
**قرارداد تحویل:** `database/README.md`

## محدوده صریح

این برنامه هیچ کد Flutter/Dart، UI، ViewModel، Repository، Use Case یا سرویس برنامه تولید نمی‌کند. ایجنت z.ai برنامه را می‌سازد و باید schema این پوشه را مصرف کند. اینجا فقط لایه ذخیره‌سازی مستقل آماده می‌شود.

## کارهای دیتابیس

1. **Core & catalog:** store، warehouse، settings، module flags، categories، brands، units، products، barcodes، unit conversions، prices و persons.
2. **Document/event roots:** documents، document_lines، typed details، business_events، idempotency، revisions، numbering و financial periods.
3. **Inventory:** stock movements، FIFO origin layers/allocations/transfers، non-negative stock و derived views.
4. **WAC:** shared cost pools، immutable cost events، snapshots و recalculation run metadata؛ بدون اختراع الگوریتم OPEN-01..04.
5. **Payments & obligations:** payments، split components، allocations، installments، cheques، settlement events، custody accounts و person ledger؛ migrations `0012` و `0013` enforce D-126 allocation ordering/direction/party caps, card settlement amounts, cheque transfer chain with audit actor/date validation and explicit latest-transfer links for collection/bounce/return events.
6. **Accounting:** chart/mapping version schema، journal entries/lines، balance trigger، period controls؛ seed عمومی نسخه ۱ در `database/seeds/0002_generic_chart_templates.sql` آمده؛ bootstrap فروشگاه و فعال‌سازی mapping کامل باید در تراکنش برنامه انجام شود؛ migration `0019` approval timestamp، یکتایی mapping فعال و effective date را در سطح دیتابیس کنترل می‌کند.
7. **History and attachments:** audit، revisions، attachments و link tables با FK واقعی.
8. **Seed & bootstrap contract:** global reference units/modules؛ store-specific bootstrap در تراکنش برنامه، توسط ایجنت z.ai.
9. **Executable verification:** Python standard-library tests against SQLite, foreign_key_check, integrity_check, and schema scans.
10. **Handoff:** document every DB invariant, migration rule, unresolved owner decision and application integration requirement.

## روش اجرا

- TDD برای تست‌های schema/constraint: تست یا fixture ابتدا، اجرای شکست مورد انتظار، سپس migration/trigger و اجرای مجدد.
- Migrationها forward-only هستند؛ بعد از انتشار/اعمال، فایل قدیمی تغییر نمی‌کند.
- هر migration مستقل و transaction-atomic است.
- هر اتصال باید `PRAGMA foreign_keys=ON` داشته باشد.
- پایان هر مرحله: اجرای کل تست دیتابیس و `PRAGMA foreign_key_check` و `PRAGMA integrity_check`.
- هیچ migration روی دیتابیس کاربر/تولید اجرا نمی‌شود؛ فقط دیتابیس in-memory و CI.
- هیچ migration یا seed نباید فرض مالیاتی، کدینگ حسابداری یا سیاست باز محصولی را به‌جای مالک تعیین کند.

## وضعیت تصمیم‌ها و کارهای وابسته

مالک در 2026-11-04 همه ده دروازه OPEN-01 تا OPEN-10 را با تصمیم‌های D-117 تا D-126 تأیید کرد. متن مرجع در `docs/decisions/decisions.md` و خلاصه handoff در `database/README.md` است.

تأیید سیاست معادل تکمیل پیاده‌سازی نیست. کارهای باقی‌مانده: WAC ordering/replay و correction tests، supplier-return WAC valuation و allocation tests، positive-adjustment posting، cheque transfer-to-collection/bounce lifecycle links، generic chart/mapping seeds، manual card settlement، annual Jalali numbering scope، oldest-due allocation tests و numeric-range validation. تا تکمیل هر مسیر و تست آن، نهایی‌سازی وابسته باید fail-closed بماند.

## معیار تحویل به z.ai

- ترتیب migration و روش اجرای آن مستند باشد.
- تمام روابط فروشگاه‌محور FK مرکب داشته باشند.
- هیچ source_type/source_id یا entity_type/entity_id بدون FK باقی نماند.
- پول integer Rial، مقدار integer-scaled و تاریخ تجاری Jalali date-only باشد.
- سند و دفترهای قطعی append-only باشند و اصلاح با reversal/correction انجام شود.
- موجودی منفی در Stage 1 توسط DB رد شود.
- FIFO فقط مقدار provenance و سقف برگشت خرید را کنترل کند؛ WAC تنها دفتر ارزش باشد.
- پرداخت، حساب نگهداری وجه و دفترکل مستقل باشند.
- journal posted متوازن، متصل به mapping version فعال و دوره باز باشد.
- تست‌های SQLite و integrity check با خروجی ثبت‌شده PASS باشند.
- هیچ فایل Flutter/Dart یا UI در این deliverable وجود نداشته باشد.
