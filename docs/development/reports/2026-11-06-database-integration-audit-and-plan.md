# گزارش ممیزی فنی و طرح اتصال دیتابیس Stage 1 به Flutter — Onishop3

- تاریخ: 2026-11-06
- مبنای ممیزی: `main` در کامیت `1f409b0` (سینک‌شده با origin)
- وضعیت: **پیش‌نویس برای تأیید مالک — هیچ تغییری در کد اعمال نشده است**

---

## بخش اول — گزارش ممیزی

### ۱. وضعیت مخزن

| مورد | وضعیت |
|---|---|
| شاخه main | سینک با origin در کامیت `1f409b0`؛ درخت کاری تمیز |
| PRها | هر سه PR (#1، #2، #3) merge و بسته شده‌اند؛ شاخه‌های `chore/project-scaffold` و `design/database-schema-v1` حذف شده‌اند |
| نشت توکن | هیچ توکنی در `.git/config`، remote URL یا فایل‌های ردیابی‌شده وجود ندارد |
| اجرای تست‌ها (لوکال) | **۵۰/۵۰ پاس** در ۳.۱ ثانیه (Python 3.12.16 / SQLite 3.53.1) |
| اعمال migrationها (لوکال، دیتابیس فایل‌محور تمیز) | ۲۰ migration + ۲ seed بدون خطا؛ `foreign_key_check` = صفر ردیف؛ `integrity_check` = `ok` |

### ۲. وضعیت پروژه Flutter و پلتفرم‌ها — واقعیت فعلی

- **هیچ پروژه Flutter وجود ندارد**: نه `pubspec.yaml`، نه فایل Dart، نه Gradle، نه AndroidManifest، نه پروژه iOS/Windows. تأییدشده با جست‌وجوی کامل درخت فایل.
- سند معماری فنی (تأییدشده مالک) معماری ترکیبی **Flutter + MVVM + Domain Layer** را انتخاب کرده: View/ViewModel → Use Case → Domain خالص Dart → Repository → Drift DAO → SQLite.
- ساختار پوشه‌ای پیشنهادی سند (`lib/app`, `lib/core/database`, `lib/features/<module>/{domain,application,data,presentation}`) با پوشه واقعی `database/` مخزن سازگار است.
- ترتیب پلتفرم‌ها طبق طراحی مصوب: **Android اول**، سپس Windows؛ Web جزو Stage 3 با محدودیت مستندشده بازه امن JavaScript (`±2^53−1`) برای مبالغ int64.
- وضعیت Android: **شروع نشده** (صفر درصد). هیچ claim پیاده‌سازی در این گزارش انجام نمی‌شود.

### ۳. وضعیت دیتابیس — بالغ و باکیفیت

- ۷۲ جدول STRICT، ۱۷۷ تریگر، ۸ view مشتق‌شده (موجودی، مانده اشخاص، مانده حساب‌ها، وضعیت تسویه کارت و …)، ۲۹ index.
- پول: integer Rial در همه‌جا (اسکن CI و ممیزی دستی هر دو تأیید می‌کنند؛ هیچ ستون REAL/FLOAT/DOUBLE وجود ندارد).
- تاریخ کسب‌وکار: tuple عددی شمسی date-only؛ timestamp سیستم: UTC epoch-microseconds؛ کاملاً تفکیک‌شده.
- مالکیت داده با FK مرکب `(store_id,id)`؛ هیچ ارجاع polymorphic بدون FK باقی نمانده (تست اختصاصی دارد).
- اسناد و دفترهای قطعی append-only با تریگر؛ موجودی منفی Stage 1 در سطح DB رد می‌شود.
- **یافته حیاتی برای انتخاب درایور:** ۱۴ از ۲۰ migration از جدول‌های **STRICT** استفاده می‌کنند (نیازمند SQLite ≥ 3.37). هیچ `RETURNING`، window function، generated column یا `WITHOUT ROWID` استفاده نشده → SQLite ≥ 3.37 کافی است. SQLite داخلی اندروید فقط از API 34 به 3.39 می‌رسد؛ بنابراین اپ **باید** SQLite باندل‌شده داشته باشد (`sqlite3_flutter_libs`). این یک قید سخت طراحی است.

### ۴. نقص‌ها و ناهماهنگی‌های یافته‌شده

1. **CI عملاً غیرفعال است:** workflow `sqlite-database.yml` فقط روی push به `chore/project-scaffold` (که حذف شده) و PRهای به main اجرا می‌شود. push عادی به main هیچ CI‌ای اجرا نمی‌کند. فوری‌ترین اصلاح.
2. **مرجع معیوب در `database/README.md`:** پوشه `database/contracts/` معرفی شده اما وجود ندارد. محتوای قراردادی در سند تاریخی `docs/architecture/database-schema-v1-implementation-contract.md` است که سربرگش خودش می‌گوید «مشخصات اجرایی جاری نیست و D-117..D-126 + migrationها + README ملاک‌اند».
3. **`IMPLEMENTATION_PROGRESS.md` قدیمی است:** می‌گوید «PR #3 باز، Draft و merge نشده» در حالی که merge شده و شاخه‌اش حذف شده؛ همچنین می‌گوید شاخه کاری `chore/project-scaffold` است که دیگر وجود ندارد.
4. **زیرساخت تست ارتقا وجود ندارد:** تست‌ها فقط زنجیره کامل را از صفر اعمال می‌کنند. برای آینده (migration 0021 به بعد) آزمون «دیتابیس نسخه N → N+1» با fixture لازم است.
5. **سیاست production حالت journal (`WAL`)، `synchronous` و `busy_timeout` هنوز تصمیم‌گیری نشده** (سند معماری آن را به benchmark موکول کرده). در طرح پیشنهادی داده می‌شود.
6. **انتخاب Drift در سند معماری «پیشنهادِ نیازمند تأیید» است** با شرط spike فنی (§13.1). طرح حاضر این تأیید را از مالک می‌خواهد و spike را به‌عنوان گام صفر تعریف می‌کند.
7. **bootstrap اپ تعریف‌شده ولی پیاده‌سازی‌نشده:** ساخت فروشگاه/انبار پیش‌فرض، مشتری نقدی سیستمی، pool مشترک WAC، دوره‌های مالی، توالی‌های شماره‌گذاری، و کپی/بازبینی/فعال‌سازی کدینگ از seed — همه باید در یک تراکنش اپ انجام شود (قرارداد `database/README.md`). این بزرگ‌ترین تحویل اول اپلیکیشن است.
8. کارهای باقی‌مانده ثبت‌شده در سند پیشرفت (WAC arithmetic/replay executor، void-number workflow، اعتبارسنجی leap year شمسی، تبدیل دقیق واحد) همگی مسئولیت لایه اپ‌اند و در این طرح فازبندی شده‌اند.

### ۵. عدم تکرار و ناهماهنگی اسناد

منبع حقیقت واحد است: `decisions.md` (D-001..D-126) + `database/README.md` + migrationهای `0001..0020`. سند قرارداد معماری دیتابیس (PR #2) صراحتاً تاریخی اعلام شده؛ پیشنهاد می‌شود یک بندهای اصلاح کوچک در README (حذف ارجاع `contracts/`) و به‌روزرسانی progress در همان شاخه کاری جدید اعمال شود — بدون تغییر هیچ migration یا تصمیم مصوب.

---

## بخش دوم — طرح فنی اجرایی اتصال SQLite به Flutter

### ۶. انتخاب فناوری و دلیل

| انتخاب | دلیل مبتنی بر وضعیت واقعی پروژه |
|---|---|
| **Drift + drift_flutter + sqlite3_flutter_libs** | SQLite باندل‌شده (≥3.4x) → الزام STRICT جداول برآورده می‌شود؛ تراکنش صریح و `BEGIN IMMEDIATE` پشتیبانی می‌شود؛ Android و Windows (بعدی) پوشش داده می‌شوند؛ منطق SQL دست‌نخورده می‌ماند؛ Web که Stage 3 است اصلاً در معماری لحظه صفر لحاظ نمی‌شود |
| **عدم استفاده از migration داخلی Drift** (`user_version`/schema export) | قرارداد مخزن نسخه‌بندی را با جدول `schema_migrations` تعریف کرده؛ migrationهای SQL مخزن منبع حقیقت‌اند و باید عیناً اجرا شوند. از Drift فقط به‌عنوان executor و typed query استفاده می‌شود |
| **نوشتن‌ها با SQL صریح** (`customStatement`/`customInsert`) | ۱۷۷ تریگر نگهبان دقیقاً روی همان SQL مخزن کار می‌کنند؛ هر لایه واسط تولیدی که SQL را بازنویسی کند ریسک دورزدن تریگرها دارد. کلاس‌های typed Drift فقط برای SELECT و viewها |
| **SQLCipher = مسیر جدا و اختیاری (D-112)** | اتصال از طریق `sqlcipher_flutter_libs` + `PRAGMA key` در setup؛ `sqlite3_flutter_libs` با یک پارامتر swap می‌شود. چون SQLCipher نسخه SQLite خودش را باندل می‌کند، پشتیبانی STRICT در spike صفر تأیید می‌شود. کلید ۲۵۶ بیتی تصادفی در Android Keystore (`flutter_secure_storage`). پیش‌فرض: خاموش |

### ۷. قرارداد اتصال (per-connection) — بدون ابهام

1. `PRAGMA foreign_keys = ON` و **تأیید بازگشت `1`** (تست reliability خود ریپو نشان داده FK connection-local است) — در هر اتصال، از جمله workerهای پس‌زمینه.
2. `PRAGMA journal_mode = WAL` برای فایل‌محور (خواننده هم‌زمان با نویسنده؛ پیش‌نیاز backup زنده) + `PRAGMA synchronous = FULL` (اولویت مصوب: دوام تراکنش مالی بر سرعت).
3. `PRAGMA busy_timeout = 5000ms` (قابل پیکربندی).
4. هر تراکنش چندبخشی: `BEGIN IMMEDIATE` (نه deferred) برای جلوگیری از deadlock ارتقای قفل؛ commit واحد؛ خطا → rollback کامل.
5. runner migration: در `beforeOpen`، ستون‌های `schema_migrations` خوانده می‌شود؛ migrationهای باقی‌مانده به ترتیب عددی، هرکدام در `BEGIN IMMEDIATE/COMMIT` واحد به‌همراه رکورد `schema_migrations`؛ سپس `foreign_key_check` و `integrity_check` و مقایسه نسخه — **برنامه قدیمی نباید دیتابیس جدیدتر را باز کند** (بررسی نسخه ≤ نسخه پشتیبانی اپ؛ در غیر این صورت fail-closed با پیام).
6. فایل‌های SQL به‌عنوان asset باندل می‌شوند و checksum آن‌ها در تست مقایسه می‌شود تا انحراف مخزن/اپ ممکن نشود.
7. idempotency: کلید پایدار هر finalize در `business_events`؛ تلاش مجدد با همان key و `payload_hash` برابر → همان نتیجه؛ متفاوت → خطای conflict صریح.

### ۸. مدیریت خطا و هم‌زمانی

- طبقه‌بندی خطا: `ConstraintViolation` (نقض تریگر/CHECK → خطای اعتبارسنجی دامنه)، `Conflict` (idempotency/hash)، `Locked` (busy timeout — تلاش مجدد با backoff محدود)، `MigrationFailure` (rollback کامل + عدم بازکردن DB خراب).
- یک نویسنده در لحظه (تک‌کاربره Stage 1): همه نوشتن‌ها از یک executor ترتیبی (`NativeDatabase.createInBackground` + صف تراکنش Drift)؛ خواندن‌ها موازی مجاز (WAL).
- الگوی Use Case اتمیک (قرارداد §10 سند معماری): اعتبارسنجی در Dart → `transaction(() { نهایی‌سازی سند + شماره + حرکت موجودی + WAC + دفتر اشخاص + journal متوازن + audit })` → commit. هیچ مسیر نوشتن خارج از Use Case.
- تست‌های هم‌زمانی معادل harness پایتونی ریپو، این بار روی درایور native: دو اتصال فایل‌محور، busy timeout محدود، kill پروسه با تراکنش باز (نبود ردیف ناقص پس از بازگشایی).

### ۹. حفظ اطلاعات پس از راه‌اندازی مجدد

- دوام با `synchronous=FULL` + WAL و بستن منظم connection در lifecycle اپ (kill تست‌شده).
- تست اختصاصی: commit → kill process → بازگشایی → تطبیق داده و نسخه migration (نسخه پایتونی `test_process_exit_with_open_transaction_recovers_without_partial_rows` به Dart منتقل می‌شود).
- backup اولیه: snapshot از طریق `VACUUM INTO`/backup API درایور native به مسیر کاربر، اعتبارسنجی در DB موقت (integrity + FK + نسخه) و تعویض اتمیک — مطابق D-023/D-025؛ رمزنگاری backup طبق D-113 در فاز جدا.

### ۱۰. تست ارتقا از نسخه قبلی

- زیرساخت fixture: دیتابیس‌های نمونه در نسخه‌های میانی (ابتدا فقط نسخه ۲۰؛ با هر migration آینده، fixture نسخه قبل archive می‌شود) + آزمون «بازکردن fixture نسخه N با اپ فعلی → ارتقا به N+1 → اجرای کل invariantها + foreign_key_check + مقایسه checksum داده کاربر».
- همین حالا یک تست «migration دومرتبه نباید کاری کند» (idempotent بودن runner) و «ناقص‌ماندن migration → rollback و حفظ نسخه قبل» اضافه می‌شود.

### ۱۱. مسیر توسعه بعدی (SQLCipher و پشتیبان رمزنگاری‌شده)

- **فاز spike (گزارش‌ده، بدون claim تولید):** `sqlcipher_flutter_libs` روی Android با کلید Keystore؛ تأیید STRICT و رفتار backup/attach در SQLCipher؛ چرخش کلید طبق D-112 (رمزنگاری مجدد کنترل‌شده + تعویض اتمیک).
- **D-113 (جدا):** AES-256-GCM + Argon2id با پارامتر benchmark شده روی دستگاه هدف، metadata نسخه‌دار (salt/nonce/KDF params)، گذرواژه در برنامه ذخیره نمی‌شود؛ restore فقط در محیط موقت + پشتیبان اضطراری + تعویض اتمیک.
- هیچ‌کدام در schema فعلی فعال نمی‌شوند؛ README دیتابیس صراحتاً می‌گوید رمزنگاری نباید بی‌صدا فعال شود.

### ۱۲. فازبندی اجرا (پس از تأیید مالک) — هر فاز: تست مستقل + CI سبز + گزارش

| فاز | محتوا | معیار پایان |
|---|---|---|
| 0 | شاخه `feat/sqlite-flutter-integration`؛ اصلاح CI (اجرای سوئیت پایتونی روی push به main و PR؛ اضافه شدن job دارت بعد از فاز 1)؛ اصلاح مستندات معیوب (بند ۴-۲ و ۴-۳) | CI روی main سبز؛ docs هم‌راستا با واقعیت |
| 1 | اسکلت Flutter بدون UI: `pubspec` با نسخه‌های pin شده، `lib/core/database/`، لینتیگ و تست runner خالی | `flutter analyze/test` سبز + CI دارت |
| 2 | اتصال Drift + PRAGMAها + runner migration + bootstrap اتمیک (فروشگاه/انبار/مشتری نقدی/pool WAC/دوره/شماره‌گذاری/فعال‌سازی mapping) | تست‌های: راه‌اندازی از صفر، اجرای دوباره بدون تغییر، بقای داده پس از restart، fail روی DB جدیدتر از اپ |
| 3 | typed read repositories (viewها) + الگوی تراکنش Use Case + طبقه‌بندی خطا + idempotency helper | تست‌های تراکنش اتمیک (شکست وسط → rollback کامل) و conflict idempotency |
| 4 | تست‌های هم‌زمانی/crash/backup-restore روی درایور native + زیرساخت fixture ارتقا | معادل کامل harness پایتونی در Dart سبز |
| 5 | گزارش spike SQLCipher + سند طراحی D-113 (بدون ادعای پیاده‌سازی) | سند + نتیجه spike قابل بازبینی |

### ۱۳. محدودیت‌های رعایت‌شده در طرح

- هیچ migration موجودی تغییر نمی‌کند؛ در صورت کشف نقص، فقط گزارش + migration جدید با تأیید مالک.
- هیچ تصمیم مصوب مالی/انبارداری تغییر نمی‌کند؛ مبالغ integer Rial؛ تاریخ شمسی tuple؛ شماره‌گذاری سالانه شمسی D-125؛ تخصیص oldest-due D-126.
- هیچ صفحه/داشبورد/UI ساخته نمی‌شود؛ هیچ قابلیت پیاده‌نشده «انجام‌شده» اعلام نمی‌شود؛ همه کارها روی شاخه مستقل + PR (نه push مستقیم به main).
