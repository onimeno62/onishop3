# بستهٔ تکمیل بازبینی مستقل — PR #5 (گرد دوم، ۲۰۲۶-۱۱-۰۸)

PR: باز و **مرج نشده** · شاخه: `feat/android-sqlite-and-onishop-branding` · آخرین SHA محتوایی: **`67c1a69`** (فیکس رگرسیون ۲۰۲۶-۱۱-۱۰؛ این پیوست در کامیت docs بلافاصله پس از آن ثبت می‌شود)

## چه انجام شد (ارتباط با کامنت مالک)

1. **اصلاح تست‌های lifecycle:** injection حالا دقیقاً در گیت نسخهٔ `_beforeOpen` است؛ محل واقعی تزریق **اندازه‌گیری شد**، نه فرض: فاز raw پنج خواندن، استارتاپ drift یک خواندن (in-memory) و دو خواندن (فایل‌محور)؛ گیت = read 7 (حافظه) / read 8 (فایل). `goodReads` برای هر واریانت جدا کالیبره شد (۶ و ۷) و هر تست شمارش گیت را صریحاً ثابت می‌کند (`== 7` حافظه، `>= 8` فایل). نام‌ها، توضیح‌ها و §۱۳-۳ گزارش هماهنگ شد.
2. **تزریق مستقیم شکست query:** seam کوچک فقط‌تستی `AppDatabase.beforeOpenSqlRewrite` (static، reset در finally) دو query داخل `_beforeOpen` را روی executor واقعی به عبارت شکست‌پذیر هدایت می‌کند. دو تست: فایل‌محور (`DriftRemoteException.remoteCause` اصل `SqliteException` را حفظ می‌کند) و in-memory (`SqliteException` خام). executor آزاد و بازگشایی همان فایل/حافظه اثبات می‌شود. مجموعه: **۵۲/۵۲ سبز** (دو اجرای کامل متوالی لوکال).
3. **ممیزی یکپارچه:** کل PR نسبت به base (`cc985b8`): ۹ افزوده + ۲۶ ویرایش، همه در محدوده مأموریت. **Migrationهای 0001..0020: هر ۲۰ فایل sha256 bit-identical با base** و `docs/decisions/decisions.md` + `README.md` هم bit-identical. قواعد مالی/انبارداری و شناسه‌های فنی دست‌نخورده.
4. **حوادثه کشف‌شده و اصلاح‌شده:** رگرسیون محیطی sandbox تقریباً همه فایل‌ها را executable کرده بود و در `b5a46b8` ثبت شده بود (محتوا bit-identical، فقط mode). در `3773290` همه modeها به وضعیت base بازگشت (فقط دو اسکریپت `tool/*.sh` مشروعاً executable).
5. **اعتبارسنجی:** format gate ✓، analyze بدون مشکل ✓، Dart/Flutter ۵۲/۵۲ ✓ (×۲)، Python ۵۰/۵۰ ✓، bundle in sync ✓.

## حادثه CI ۲۰۲۶-۱۱-۰۸ (504 بالادستی) و ریشه‌یابی‌ها از لاگ

- `43762d9` emulator: تلف‌شدن runner میزبان (annotation رسمی؛ ۶۶ دقیقه در برابر ۱۰.۹ سبز؛ rerun همان job **سبز**).
- `3773290` هر دو job اندروید: **HTTP 504** از `github.com/*/releases/download/*` برای `gradle-9.3.1-all.zip` و `kotlin-compiler-embeddable-2.2.21.jar` (مقاصد ریدایرکت services.gradle.org و maven central) — قبل از اجرای هر کدی.
- **اصلاحات زنجیره‌ای (کامیت‌ها):** سقف timeout (۳۰/۵۰/۲۵) → retry سه‌گانه stepها (`a4f33c3`) → توزیع gradle از mirror مستقیم با `distributionSha256Sum` قفل روی sha256 رسمی، byte-identical تأیید‌شده (`d3946f3`) → mirrorهای aliyun در settings/build.gradle → **`41875fa`: android-compile سبز شد** → بوت دستی emulator با retry سه‌گانه (`ec141bc`) → دو ریشه نهایی از لاگ `ec141bc`: AVD home ناهم‌خوان (پین به `$HOME/.android/avd`) و kotlin jar از included-build فلاتر که settings.gradle مخزن را نمی‌بیند → **init script سراسری `$GRADLE_USER_HOME/init.d` با mirror مستقیم** (`1101af9`).

## وضعیت CI در لحظهٔ ثبت (از API، نه حافظه)

- `sqlite-schema-tests`: سبز روی همه SHAها · `dart-tests` (۵۲/۵۲): سبز روی همه SHAها · `android-compile`: **سبز روی `41875fa`** · emulator E2E: سبز روی `b7357fa`/کدهای پیشین؛ روی `1aa046a` در جریان.
- در لحظه قطع جلسه، run سرِ SHA `1aa046a` هنوز در جریان بود (اسنپ‌شات: sqlite سبز، بقیه در جریان). هر شکست بعدی اگر رخ دهد، لاگ و ریشه آن در ادامهٔ این پرونده ثبت می‌شود؛ همه مسیرهای دانلود اندروید اکنون mirror مستقیم + retry + cache هستند و وابستگی به نقطه 504 باقی نمی‌ماند.

## ریسک‌های باقی‌مانده

- outage پایدار `github.com/*/releases/download/*` در ۲۰۲۶-۱۱-۰۸ از کنترل مخزن خارج است؛ با init script/mirror/rerun مدیریت می‌شود.
- boot نوسانی emulator: با retry سه‌گانه بوت پوشش داده شد؛ شمار حوادث: ۱ crash در ~۹ اجرا.
- flake سند D-123 (۱ مورد در این نوبت، در اجرای بعدی سبز) طبق §۱۱ گزارش همچنان ردیابی می‌شود.

## پیوست ۲۰۲۶-۱۱-۱۰ — رگرسیون اعتبارسنجی بازه در `run()` و سبزی کامل CI

- **رگرسیون (`ea5ed55`، سرِ `d1481b8`):** اعتبارسنجی جدید بازه نسخه هدف، `_source.latestSchemaVersion` را در شرط برای بار دوم می‌خواند و هر دو خواندن را قبل از فاز pragma برده بود؛ کاریوگرافی کالیبره‌شدهٔ §۱ (۵ خواندن فاز raw، همه بعد از pragmas) به ۶ خواندن رسید و خواندن هشتم به داخل `beforeOpen` ایزولیت سرور درفت افت — StateError تزریق‌شده در `DriftRemoteException` پیچیده شد. نتیجه: dart-tests **۱/۵۴ قرمز** (`database_lifecycle_test`) و دو job اندروید به‌دلیل `needs: dart-tests` خودکار skip.
- **تشخیص از لاگ CI** (کامنت PR: `6762555430`) و **دستور مالک** (کامنت: `6765965940`): فقط گزینه ۱ سمت production؛ matcher تغییر نکند.
- **فیکس (`67c1a69`):** در `MigrationRunner.run` اول `_pragmas.apply`، سپس خواندن واحد getter در `latest`، اعتبارسنجی `0..latest` روی مقدار محلی با همان `RangeError.range`؛ بقیه خواندن‌های کالیبره (گیت DatabaseTooNew، validateHistory، fullyMigrated و چک نهایی) دست‌نخورده. قرارداد «رد هدف نامعتبر پیش از هر mutation» همچنان برقرار است و توسط تست موجود pin شده (pragmas جدول/سطری نمی‌سازند).
- **راست‌آزمایی لوکال (همان نسخه CI، Flutter 3.47.9):** pub get، format gate، bundle sync، analyze، build bundled-sqlite و sqlcipher spike، و کل مجموعه **۵۴/۵۴ سبز** شامل همان تست قبلاً قرمز.
- **CI روی `67c1a69` (از API):** هر چهار چک **سبز کامل**: `dart-tests` ✓، `sqlite-schema-tests` ✓، `android-compile` ✓، `android-database-tests` ✓ — اولین سبزی کامل job ایزولیت E2E پس از زنجیرهٔ حادثهٔ ۲۰۲۶-۱۱-۰۸.
- Migrationها و `decisions.md`: دست‌نخورده. PR #5 طبق دستور باز و مرج نشده.

## فایل‌های مرتبط

- گزارش کامل: `docs/development/reports/2026-11-07-android-database-mission-report.md` (§۱۳ بازنویسی‌شده؛ همین مخزن)
- این سند در مخزن: `docs/development/reports/` (همین فایل)
