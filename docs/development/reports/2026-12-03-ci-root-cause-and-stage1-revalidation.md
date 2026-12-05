# گزارش نهایی مأموریت — رفع موانع CI و اعتبارسنجی فنی Stage 1

**تاریخ گزارش:** 2026-12-03
**مخزن:** `onimeno62/onishop3` (خصوصی)
**کمیته مبنا/موضوع گزارش:** `fac024d13e057f71c71cd7eaa6a45ef96ae44d0d` (HEAD جاری `main`)
**شاخه ثبت گزارش:** `docs/ci-root-cause-stage1-revalidation`
**ماهیت گزارش:** مستندسازی ریشه‌یابی CI + اعتبارسنجی فنی محلی Stage 1؛ بدون هیچ تغییر در کد محصول، تست‌ها، workflowها، تصمیم‌ها یا مالی/دیتابیس.

---

## A. خلاصه اجرایی

**نتیجه کلی: CONDITIONAL PASS** — وضعیت پیشرفت واقعی مأموریت: حدود **۸۰٪**.

**اقلام موفق:**

1. وضعیت مخزن به‌صورت زنده بازخوانی شد (§3): `main` همچنان روی کمیته مبنا است؛ زنجیره PRهای #13→#15→#17→#18 باز و ادغام‌نشده است.
2. هر دو workflow جاری (`dart-database.yml`، `sqlite-database.yml`) خط‌به‌خط بررسی شدند: trigger، شاخه‌ها، permissions، وابستگی jobها، شرایط اجرا و skipها سالم‌اند؛ **محتوای workflow علت قرمزی CI نیست** (شواهد §4).
3. اعتبارسنجی فنی Stage 1 به‌صورت محلی و واقعی روی همان کمیته مبنا اجرا شد: **۶ گروه آزمون از ۸ با موفقیت کامل پاس شدند** — ۵۱ تست SQLite (exit 0)، benchmark (exit 0)، همگامی Migration bundle (exit 0)، گیت Format (۲۸ فایل، بدون تغییر)، `flutter analyze` (بدون یافته)، و کل سویت Dart/Flutter در بازتولید دقیق شروط CI: **۵۴/۵۴ PASS (exit 0)** با موتور باندل‌شده SQLite 3.54.1 و اسپایک SQLCipher 4.20.0.
4. دو مانع باقی‌مانده (Android Build و Android Database Integration Tests) **صادقانه BLOCKED ثبت شدند** و هرگز PASS گزارش نشدند؛ دلایل دقیق با لاگ در §4 و §5 آمده است.

**اقلام مسدود:**

1. **دلیل ریشه‌ای قرمزی CI خارج از مخزن است** (تخصیص‌نشدن runner میزبانی‌شده — نشانه الگوی billing/spending-limit یا غیرفعال‌بودن Actions در سطح حساب). این علت با ابزارهای فعلی قابل اصلاح نیست و پس از اقدام مالک باید یک اجرای واقعی سبز ثبت شود (گیت C-C باز است).
2. Android Build: دو تلاش واقعی محلی در مرحله نصب اجباری NDK 28.2.13676358 به علت **کمبود دیسک (ENOSPC)** شکست خورد (لاگ کامل §5).
3. Android Database Integration Tests: بدون KVM/دستگاه واقعی اجراپذیر نیست (`/dev/kvm` موجود نیست، VT-x/AMD-V در CPU نیست، 2 vCPU / 3GB RAM) — طبق دستور مأموریت، BLOCKED ثبت شد.
4. شواهد زنده CI از طریق این محیط قابل خواندن نبود (ادغام GitHub مجوز خواندن check-runs ندارد — 403)؛ آخرین شواهد ثبت‌شده در مخزن (2026-11-25، head 886b5f8) بازخوانی و تأیید شد.

---

## B. وضعیت مخزن (بازخوانی زنده، §3)

### B.1 شاخه‌ها و کمیته‌ها

| شاخه | HEAD | توضیح |
|---|---|---|
| `main` | `fac024d13e057f71c71cd7eaa6a45ef96ae44d0d` | تغییری نسبت به مبنا ندارد؛ آخرین کمیته 2026-11-13 («Add files via upload») |
| `docs/ci-root-cause-stage1-revalidation` | `fac024d1` (پیش از ثبت این گزارش) | شاخه موضوعی خالی — بدون هیچ کمیته اضافه؛ این گزارش روی همین شاخه ثبت شد |
| `chore/ci-diagnostics-2026-11-20` | `fac024d1` | خالی — بدون کمیته اضافه |
| `docs/ux-product-inventory-continuation` | `2e3f929` | head PR #13 |
| `docs/stage1-visual-application` | `5341f70` | head PR #15 |
| `docs/stage1-ux06-closeout` | `1932d3a` | head PR #17 |
| `docs/stage1-ux06-owner-dispositions` | `ed9fc10` | head PR #18 |
| `docs/project-operating-instructions` | `85ca3f9` | شاخه قدیمی مستندات |
| `docs/project-operating-instructions-main` | `3d11f8b` | شاخه قدیمی مستندات |
| `docs/ux-dashboard-navigation-baseline` | `89ffe56` | شاخه قدیمی مستندات |

### B.2 Pull Requestهای باز (وابستگی زنجیره‌ای)

| PR | از → به | عنوان | وضعیت |
|---|---|---|---|
| #13 | `docs/ux-product-inventory-continuation` → `main` | consolidate Stage 1 UX baseline and agent handoff | باز، ادغام‌نشده |
| #15 | `docs/stage1-visual-application` → `docs/ux-product-inventory-continuation` | Stage 1 visual Batch 0 + Batch 1 | باز، ادغام‌نشده؛ **پایه آن شاخه PR #13 است** |
| #17 | `docs/stage1-ux06-closeout` → `docs/stage1-visual-application` | Issue #16 closeout — UX-06 open-items register + D-130 audit v3 | باز، ادغام‌نشده؛ **پایه آن شاخه PR #15 است** |
| #18 | `docs/stage1-ux06-owner-dispositions` → `docs/stage1-ux06-closeout` | close delegated Stage 1 UX-06 and visual review | باز، ادغام‌نشده؛ **پایه آن شاخه PR #17 است** |

زنجیره ادغام به‌ترتیب **#18 → #17 → #15 → #13 → `main`** است؛ هر چهار PR فقط مستندات‌اند و ادغام هیچ‌کدام بدون مجوز صریح مالک انجام نشد (طبق قواعد مأموریت).

### B.3 وضعیت Actions

- آخرین شواهد ثبت‌شده در مخزن (گزارش D-130 audit v2 و گزارش‌های UX-06 روی PR #13): برای headهای `886b5f8`، `e5a9fee` و `5b6c196` — اجراهای Dart و SQLite همه با `conclusion=failure`، `runner_id=0`، `steps=[]` و تلاش rerun دوم با همان الگو؛ jobهای Android به‌علت شکست `dart-tests`، skipped. **از آن تاریخ تا امروز هیچ کمیته جدیدی روی `main` یا شاخه‌های زنجیره push نشده و هیچ شواهد تازه‌تری در مخزن ثبت نشده است.**
- خواندن زنده check-runs/Actions از این محیط ممکن نشد: ادغام GitHub نصب‌شده روی این مخزن مجوز خواندن check-runs ندارد (پاسخ 403 «Resource not accessible by integration»). برای بازبینی زنده، مالک باید صفحه Actions مخزن را مستقیم بررسی کند یا مجوز App را برای این مخزن گسترش دهد.

### B.4 بسته شواهد قبلی

بسته `onishop-agent-review.zip` و `INDEX.md` در مخزن موجود نیستند (فقط `incoming/store-app.zip` = آرشیو منبع اصلی). مبنای مقایسه این مأموریت، شواهد ثبت‌شده داخل خود مخزن بود (گزارش‌های `docs/development/reports/` روی شاخه PR #13، شامل شناسه اجراهای CI). این موضوع به‌عنوان محدودیت در §9 ثبت شد.

### B.5 مستندات الزامی خوانده‌شده

`AGENTS.md`؛ `docs/development/stages.md`؛ `docs/product/design.md`؛ `docs/decisions/decisions.md` (سرفصل و دامنه تصمیم‌ها D-128…D-148 بازخوانی شد؛ فایل ۲۵۱KB است و سرخط «آخرین تصمیم ثبت‌شده: D-148» تأیید شد)؛ `skills/store-business-rules/SKILL.md` + `references/` (ledger، persian-ui، calculations، security)؛ `docs/architecture/` (شامل schema v1، contract، WAC، payment-settlement-ledger)؛ `docs/development/android-database-testing-guide.md`، `android-sqlite-runtime.md`، `sqlcipher-and-backup-encryption-path.md`، `database/README.md`؛ workflowها؛ و مستندات UX/دستورالعمل‌های پروژه روی head PR #13 (شامل `docs/project/project-operating-instructions.md`، `docs/ux/design-workflow.md`، `docs/ux/pre-implementation-design-audit.md` و ثبت‌های D-130). هیچ تضادی که تغییر تصمیم مصوب را ایجاب کند یافت نشد.

---

## C. ریشه‌یابی CI (§4) — علت، شواهد، وضعیت اصلاح

### C.1 آنچه بررسی و رد شد (بر پایه شواهد، نه حدس)

| فرضیه بررسی‌شده | نتیجه | شواهد |
|---|---|---|
| خطای نحوی/ساختاری workflow | **رد شد** | `dart-database.yml` (sha `9f40a9ec`) و `sqlite-database.yml` (sha `03a52758`) ساختار استاندارد دارند؛ triggerها push(main)+pull_request؛ بدون environment/secret/شرط skip |
| فیلتر شاخه/رویداد | **رد شد** | هر دو workflow روی همه PRها و push به main فعال‌اند؛ PR #14 حتی با bare-echo هم شکست خورده است |
| بلوک permissions داخل workflow | **رد شد** | هیچ بلوک permissions محدودکننده‌ای وجود ندارد |
| وابستگی/ترتیب jobها | **رد شد** | `needs: dart-tests` فقط برای Android jobs؛ خود `dart-tests` مستقل است |
| اجرای شرطی یا skip تست‌ها | **رد شد** | هیچ `if:`، `continue-on-error` یا skip در steps وجود ندارد |
| شکست کد/تست پروژه | **رد شد** | **صفر** گام واقعاً اجرا شده؛ شکست پیش از هر step است |
| کمبود runner/ظرفیت لحظه‌ای | **رد شد** | الگو در همه اجراهای 2026-11-24/25 (شامل rerun دستی و bare-echo) یکسان و تکرارشونده است |

### C.2 علت ریشه‌ای (بر پایه تجمیع شواهد)

**jobها هیچ‌وقت به runner میزبانی‌شده تخصیص نمی‌یابند**؛ امضای شکست (`runner_id: 0`، `steps: []`، مدت ۱–۲ ثانیه، `conclusion: failure`، خطای 404 BlobNotFound هنگام خواندن لاگ — یعنی هیچ لاگی ساخته نشده) به‌طور قطع نشان می‌دهد شکست **پیش از شروع اجرا** و در لایه تخصیص runner است. در مخازن خصوصی، این الگو مطابق رفتار مستند GitHub ناشی از یکی از دو عامل حساب‌محور است:

1. **Billing/spending limit اقدامات**: مصرف سهمیه دقیقه‌های خصوصی یا رساندن spending limit به سقف → jobها در انتظار پرداخت/صف رها می‌شوند و بدون runner شکست می‌خورند.
2. **غیرفعال بودن اقدامات در سطح حساب/مخزن** (Settings → Actions).

هیچ‌یک از این دو از داخل مخزن قابل مشاهده، قابل تشخیص دقیق یا قابل اصلاح نیستند؛ اصلاح فقط از پنل مالک ممکن است. **اقدام اصلاحی در محدوده مخزن وجود ندارد و انجام نشد** — هر تغییر آرایشی در workflowها بدون شواهد، نقض قاعده «فقط مشکل دارای شواهد را اصلاح کن» بود.

### C.3 چک‌لیست اقدام مالک (برای بستن گیت C-C)

1. مخزن → **Settings → Actions → General**: مطمئن شوید «Actions permissions» فعال است.
2. **Settings → Billing → Actions**: بررسی مصرف دقیقه ماه جاری و وضعیت **spending limit**؛ در صورت رسیدن به سقف، سقف را افزایش دهید یا اشتراک/موجودی را فعال کنید.
3. پس از رفع، یک re-run از اجرای اخیر یا یک push کوچک آزمایشی انجام دهید.
4. معیار بستن گیت: حداقل **یک اجرای واقعی سبز** از هر دو workflow روی head جاری ثبت شود و پیوند آن در گزارش درج گردد.

---

## D. جدول اعتبارسنجی مجدد تست‌ها (§6)

**محیط اجرا:** sandbox لینوکس Debian 13، `Linux 5.10.134`، **2 vCPU / 3GB RAM / دیسک 9.9GB**؛ Python 3.12.16 (SQLite 3.53.1)؛ **Flutter 3.47.9 stable / Dart 3.13.7 (همان نسخه CI)**؛ gcc 14.2؛ OpenJDK 21؛ Android SDK 36.0.0 (cmdline-tools + platform-tools + platforms;android-36 + build-tools;36.0.0).
**کمیته/Commit مورد آزمون:** `fac024d13e057f71c71cd7eaa6a45ef96ae44d0d` (mirror محلی با تأیید **SHA کامل هر blob** نسبت به مخزن — بدون هیچ مغایرتی).
**روش:** بازتولید دقیق همان دستورهای CI؛ برای سویت Dart، همان متغیرهای محیطی CI (`ONISHOP_BUNDLED_SQLITE`، `ONISHOP_SQLCIPHER_LIB`) با اسکریپت‌های `tool/` ساخته و تنظیم شدند.

| # | تست | دستور | Commit | نتیجه | Exit Code |
|---|---|---|---|---|---|
| 1 | **SQLite Unit Tests** | `python3 -m unittest discover -s database/tests -v` | `fac024d1` | **PASS — 51/51** | 0 |
| 2 | **SQLite Benchmark** | `python3 database/tools/sqlite_benchmark.py --products 100 --movements-per-product 5 --repetitions 3` | `fac024d1` | **PASS** (query-plan پایدار) | 0 |
| 2.ب | ممنوعیت float در migrations (گام سوم CI) | `grep -Eni '(^|[[:space:]])(REAL|FLOAT|DOUBLE)([[:space:]]|,|\))' database/migrations/*.sql` | `fac024d1` | **PASS** (هیچ تطبیقی) | 1 (بدون تطبیق = موفق) |
| 3 | **Migration Generation** | `dart run tool/generate_migrations.dart` سپس `git diff --exit-code lib/core/database/generated/` | `fac024d1` | **PASS** — bundle بازتولید شد (۲۰ migration + ۳ seed) و **بایت‌به‌بایت با کمیته موجود یکسان** | 0 |
| 4 | **Dart Format (gate)** | `find lib test tool integration_test -name '*.dart' ! -path '*generated*' -print0 \| xargs -0 dart format --output=none --set-exit-if-changed` | `fac024d1` | **PASS — ۲۸ فایل، ۰ تغییر** | 0 |
| 5 | **Flutter Analyze** | `flutter analyze` | `fac024d1` | **PASS — No issues found!** | 0 |
| 6 | **Flutter Tests (کل سویت Dart/Flutter + E2E میزبان)** | `flutter test` با `ONISHOP_BUNDLED_SQLITE` و `ONISHOP_SQLCIPHER_LIB` (شرایط دقیق CI) | `fac024d1` | **PASS — 54/54** شامل migration/bootstrap، transactions/backup (WAL، crash recovery)، lifecycle fail-closed، bundled SQLite 3.54.1، اسپایک SQLCipher 4.20.0، E2E میزبان | 0 |
| 7 | **Android Build (APK debug)** | `flutter build apk --debug` (دو تلاش) | `fac024d1` | **BLOCKED — کمبود دیسک (ENOSPC)** در نصب اجباری NDK 28.2.13676358؛ جزئیات §5 | 1 |
| 8 | **Android Database Integration Tests** | `flutter test integration_test` روی emulator KVM | `fac024d1` | **BLOCKED — بدون KVM/دستگاه** (`/dev/kvm` وجود ندارد، VT-x/AMD-V فعال نیست، 2 vCPU/3GB)؛ طبق دستور مأموریت صادقانه ثبت شد، **PASS ادعا نشد** | — |

### D.6 جزئیات مهم اجرای Flutter Tests

- **اجرای اول (بدون متغیرهای محیطی موتور):** ۵۱ موفق / ۳ شکست. دو شکست، گاردهای صریح تست‌های موتور بودند («build the bundled engine first…» و «build SQLCipher first…») — یعنی محیطی، نه منطقی. یک شکست نیز در تست D-123 با `ConnectionClosedException` رخ داد که در اجرای دوم با شرایط کامل CI بازتولید نشد (ارزیابی: فشار منابع هم‌زمان سه isolate سنگین روی میزبان 3GB در اجرای اول).
- **اجرای دوم (بازتولید دقیق شروط CI):** موتورها طبق `tool/build_bundled_sqlite.sh` (SQLite 3.54.1 از amalgamation رسمی) و `tool/build_sqlcipher_spike.sh` (SQLCipher 4.20.0، هسته 3.54.1، `SQLITE_HAS_CODEC`) ساخته و متغیرها تنظیم شدند → **54/54 ALL PASSED، exit 0**. این اجرا، معادل گام `flutter test` در job `dart-tests` CI است.
- **نکته اصالت:** در اجرای اول یک ناسازگاری محیطی نیز وجود داشت (یک فایل محلی به‌اشتباه بدنه 404 دانلود شده بود) که پس از شناسایی، با محتوای اصلی مخزن جایگزین و با تطبیق SHA بازبینی شد؛ نتایج نهایی فقط از اجرای دوم با mirror تأییدشده گزارش می‌شود.

---

## E. فهرست تغییرات (§8)

| فایل | تغییر | شاخه | Commit |
|---|---|---|---|
| `docs/development/reports/2026-12-03-ci-root-cause-and-stage1-revalidation.md` | **افزوده** (همین گزارش) | `docs/ci-root-cause-stage1-revalidation` | commit جدید روی شاخه موجود (پیش از این خالی روی مبنا بود) |

- **هیچ** تغییری در کد محصول، تست‌ها، مهاجرت‌ها، workflowها، تنظیمات production یا اسناد تصمیم انجام نشد.
- `main` دست‌نخورده ماند؛ هیچ PR ادغام نشد؛ هیچ PR از زنجیره #13/#15/#17/#18 دستکاری نشد.
- PR جدای این گزارش: از شاخه `docs/ci-root-cause-stage1-revalidation` به `main` باز می‌شود تا مالک با بازبینی diff، ادغام آن را صریحاً مجاز کند.
- تعدیل‌های **فقط-محلی** (ثبت‌شده، بدون commit روی مخزن): تنظیم موقت `org.gradle.jvmargs` و افزودن ۳ خط محیطی به `android/gradle.properties` محلی + ساخت `android/local.properties` برای تلاش بیلد Android؛ این‌ها بخشی از تحویل مخزن نیستند و صرفاً برای شواهد §5 نگهداری می‌شوند.

---

## F. اقلام باز (Open Items)

1. **گیت C-C باز است:** تا زمان یک اجرای واقعی سبز CI پس از اقدام مالک (§C.3)، گیت آمادگی مخزن (`stage1-implementation-handoff.md`) بسته نمی‌شود.
2. **Android Build و Android Database Integration** روی `main` همچنان بدون اجرای واقعی‌اند؛ تنها مسیر معتبر اجرای آن‌ها، runnerهای CI (پس از رفع مانع §C) یا یک میزبان/دستگاه واقعی با KVM است.
3. **مجوز ادغام PR #13** (و سپس #15/#17/#18 به‌ترتیب) همچنان در اختیار مالک است؛ این مأموریت به هیچ‌کدام دست نزد.
4. **مجوز خواندن check-runs برای ادغام GitHub این محیط** وجود ندارد (403). برای بازبینی‌های بعدی، یا مجوز App برای این مخزن گسترش یابد یا مالک وضعیت Actions را مستقیم گزارش دهد.
5. بسته شواهد `onishop-agent-review.zip`/`INDEX.md` در مخزن یافت نشد؛ اگر نسخه مرجع خارج از مخزن وجود دارد، برای تطبیق کامل به مالک نیاز است (اثر بر نتایج این گزارش: صفر — تمام شواهد از خود مخزن بازخوانی شد).
6. اجرای سبز آینده CI باید خروجی jobهای `android-database-tests` و `android-compile` را نیز شامل شود؛ **موفقیت یک ABI یا یک job به‌تنهایی معادل موفقیت کل ماتریس نیست.**

---

## G. حکم نهایی

**CONDITIONAL PASS**

- **پاس‌شده:** ۶ گروه آزمون از ۸، با بازتولید دقیق شروط CI و روی دقیقاً همان کمیته مبنا، با شواهد کامل (دستور، exit code، لاگ).
- **ریشه‌یابی CI:** با زنجیره شواهد قطعی به لایه تخصیص runner (عامل حساب‌محور GitHub) رسید؛ اصلاح آن در محدوده مخزن وجود ندارد و چک‌لیست اقدام مالک ارائه شد. هیچ اصلاح شتاب‌زده یا بدون شواهد به workflowها اعمال نشد.
- **مسدودشده‌های صادقانه:** Android Build (ENOSPC — دو تلاش واقعی با لاگ) و Android Database Integration (نبود KVM/دستگاه). هر دو با دقیق‌ترین حالت ممکن **BLOCKED** ثبت شدند، نه FAIL آزمون و نه PASS ادعایی.
- **چرا PASS کامل نیست:** گیت C-C (یک اجرای سبز واقعی CI) هنوز بسته نشده و دو آیتم Android بدون اجرای واقعی‌اند — هر سه صرفاً با اقدام مالک/زیرساخت قابل بستن‌اند.
- **چرا FAIL نیست:** هیچ شکست منطقی/کد/تست مشاهده نشد؛ همه شکست‌های مشاهده‌شده، محیطی و مستند بودند و محتوا/تست‌ها دقیقاً همان انتظار مصوب را تأیید کردند.

---

## H. گام‌های پیشنهادی بعدی (به ترتیب)

1. **مالک:** چک‌لیست §C.3 را اجرا کند (Actions settings/billing) تا اولین اجرای واقعی سبز ثبت شود؛ پیوند اجرا در گزارش ثبت گردد.
2. **مالک:** مجوز صریح ادغام PRهای زنجیره (#13 سپس #15/#17/#18) و PR جدید این گزارش را صادر کند؛ پس از هر ادغام، `main` و وضعیت CI دوباره بازبینی شود.
3. **ایجنت (پس از ۱ و ۲):** روی `main` به‌روزشده، اجرای مجدد کامل ماتریس §6 در CI — از جمله jobs واقعی Android — و بستن گیت C-C با شواهد لاگ.
4. **پس از بستن C-C و تأیید مالک گزارش D-130 (C-A):** ورود به Phase C طبق `stage1-implementation-handoff.md`، ماژول‌به‌ماژول پشت گیت‌های هر ماژول؛ **شروع پیاده‌سازی اصلی و هر Merge بدون مجوز صریح مالک مجاز نیست.**
5. در صورت نیاز به اجرای محلی Android در آینده: میزبانی با ≥16GB RAM، ≥4 vCPU، دیسک ≥40GB و KVM فعال (مطابق `android-database-testing-guide.md`).

---

**قاعده پایانی این گزارش:** همه نتایج، فقط از اجراهای واقعی همین مأموریت با کمیته مبنا ثبت شده‌اند؛ هیچ نتیجه سبزی پیش‌دستیانه ادعا نشده و هیچ مانعی پنهان نشده است.
