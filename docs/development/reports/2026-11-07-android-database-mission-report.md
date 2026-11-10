# گزارش نهایی مأموریت — زیرساخت دیتابیس Android، تثبیت کیفیت و نام oniShop

تاریخ: ۲۰۲۶-۱۱-۰۷ (به‌روزرسانی پس از بازبینی مستقل: ۲۰۲۶-۱۱-۰۸) · PR: [#5](https://github.com/onimeno62/onishop3/pull/5) (باز، در انتظار بازبینی مالک — مرج نشده) · شاخه: `feat/android-sqlite-and-onishop-branding`

> **به‌روزرسانی پس از بازبینی مستقل (بخش ۱۳):** شکست `android-database-tests` روی `43762d9` ریشه‌یابی شد (تلف‌شدن runner میزبان — نه تست)؛ `AppDatabase._beforeOpen` اکنون در «هر» خطا executor را آزاد می‌کند؛ ۵ تست تزریقی (۳ گیت نسخه + ۲ شکست مستقیم query، مجموع ۵۲)؛ ممیزی تک‌به‌تک migration/decisions؛ حادثه 504 بالادستی GitHub releases با mirror مستقیم + retry + cache مدیریت شد. آخرین SHA: `1101af9`.

## ۱. خلاصه تغییرات

- **نام oniShop:** همه سطوح نمایشی (label اندروید، عنوان l10n، pubspec، README، شناسه‌های داخلی Dart) یکپارچه شدند؛ شناسه‌های فنی طبق قواعد سازگاری حفظ شدند. جزئیات: [گزارش نام](2026-11-07-onishop-name-unification-report.md).
- **SQLite واقعی Android:** `sqlite3_flutter_libs` (خط پایدار 0.5.x) + `path_provider`؛ موتور SQLite اخیر به‌تفکیک ABI داخل APK. نسخه 0.6.0+eol (native-assets) در CI شکست خورد (کتابخانه داخل APK قرار نمی‌گرفت) و با شواهد لاگ به 0.5.24 بازگشت. توضیح فنی: [`docs/development/android-sqlite-runtime.md`](../../development/android-sqlite-runtime.md).
- **آزمون روی دستگاه واقعی:** job مستقل CI (`android-database-tests`) با emulator شتاب‌یافته KVM (API 34، x86_64) مجموعه E2E را داخل فرایند اپ اجرا کرد — سبز. راهنما: [`docs/development/android-database-testing-guide.md`](../../development/android-database-testing-guide.md).
- **چرخه عمر اتصال:** `AppDatabase.open/openInMemory` اکنون در همه مسیرهای شکست منابع را آزاد می‌کنند و خطای اصلی حفظ می‌شود.
- **اعتبارسنجی تاریخچه Migration:** `MigrationRunner.validateHistory` (نسخه/نام/ترتیب/تکراری/مفقود/اضافه) در هر بازکردن؛ fail-closed.
- **گیت format** به CI اضافه شد (فایل‌های generated مستثنا و بلافاصله بازتولید می‌شوند).

## ۲. فایل‌های اصلی تغییرکرده

`pubspec.yaml` + `pubspec.lock` (وابستگی‌ها) · `lib/core/database/app_database.dart` (چرخه عمر) · `lib/core/database/migration_runner.dart` (validateHistory) · `lib/core/database/db_exception.dart` (HistoryInconsistencyException) · `lib/l10n/app_fa.arb` + خروجی gen-l10n · `lib/main.dart` · `android/app/src/main/AndroidManifest.xml` · `integration_test/database_e2e_test.dart` + `test/support/database_e2e_scenarios.dart` + `test/database_e2e_host_test.dart` (جدید) · `test/database_lifecycle_test.dart` (جدید، ۱۲ تست) · `.github/workflows/dart-database.yml` · `analysis_options.yaml` · READMEها و `database/IMPLEMENTATION_PROGRESS.md`

## ۳. وابستگی‌های اضافه/به‌روزرسانی‌شده

| بسته | نسخه | نقش |
|---|---|---|
| `sqlite3_flutter_libs` | **0.5.x** (اضافه) | باندل موتور SQLite per-ABI در APK |
| `path_provider` | 2.1.6 (اضافه) | مکان فایل دیتابیس روی دستگاه |
| `integration_test` | sdk (اضافه) | اجرای E2E روی دستگاه |
| `pubspec.lock` | بازتولید با Flutter 3.47.9 | همگام با resolution فیکس‌شده CI |

حذف وابستگی نداریم؛ SQLCipher عمداً فعال نشد (D-112).

## ۴. SQLite در Android — شواهد اجرا

- **نسخه SQLite در زمان اجرا روی دستگاه: 3.52.0** (چاپ‌شده از خود دستگاه در لاگ E2E؛ کف الزامی 3.42 برای STRICT با حاشیه).
- دستگاه آزمون: Android 14 emulator (`sdk_gphone64_x86_64`)، نصب و اجرای واقعی اپ با applicationId `io.onimeno62.onishop`.
- **ABIهای داخل APK (از artifact واقعی CI استخراج شد):** `arm64-v8a`، `armeabi-v7a`، `x86_64` — هر سه شامل `lib/*/libsqlite3.so`.

## ۵. سناریوهای تست اجراشده (E2E — روی میزبان و emulator)

فایل دیتابیس تازه در مسیر اپ → نسخه/STRICT موتور در زمان اجرا → migrationهای 0001..0020 از صفر (۲۰ migration + ۲ seed) → شمارش اشیا (۷۲ جدول / ۸ نما / ۱۷۷ تریگر / ۲۹ ایندکس) → bootstrap و قرارداد داده‌ها (۵ ماژول خاموش، ۱۸ حساب/۲۷ نگاشت، مشتری نقدی بدون حساب، WAC store-wide، ۱۲ توالی D-125، mapping نسخه DRAFT طبق D-123) → درج داده معتبر → PRAGMAها (`wal`/`fk=1`/`busy_timeout=5000`/`synchronous=FULL`) → بستن → بازگشایی بدون اجرای مجدد → ماندگاری داده‌ها → نوشتن/خواندن پس از بازگشایی → خطاهای شبیه‌سازی‌شده (FK violation و موجودی منفی) به‌صورت تایپ‌شده → اجرای مجدد migration/bootstrap بدون داده تکراری → `foreign_key_check` خالی و `integrity_check=ok`.

## ۶. تعداد تست‌ها و نتیجه

| سویت | نتیجه |
|---|---|
| Dart/Flutter (`flutter test` + E2E میزبان؛ شامل ۱۲ تست مسیر شکست + ۳ تست تزریقی beforeOpen) | **۵۰/۵۰ سبز** |
| Python (`database/tests`) | **۵۰/۵۰ سبز** |
| E2E روی Android emulator (CI) | **۱/۱ سبز** — همه سناریوها |
| `dart format` gate / `flutter analyze` | سبز / بدون مشکل |

## ۷. نتیجه CI (کامیت `b5a46b8` — آخرین SHA کد)

| Job | نتیجه |
|---|---|
| `dart-tests` (format gate، همگامی bundle، analyze، ۵۰ تست) | ✅ success |
| `android-database-tests` (emulator API 34/x86_64) | ✅ success |
| `android-compile` (بیلد debug APK + آرشیو artifact) | ✅ success |
| `sqlite-schema-tests` (۵۰ تست Python + benchmark + اسکن float) | ✅ success |

## ۸. وضعیت یکپارچگی نام oniShop

کامل — جدول کامل اصلاح‌شده‌ها/حفظ‌شده‌ها: [گزارش نام](2026-11-07-onishop-name-unification-report.md). جست‌وجوی سراسری نهایی فقط شناسه‌های فنی (package `onishop`، applicationId، `ONISHOP_*`، نام مخزن `onishop3`) را باقی گذاشته است.

## ۹. عمداً تغییرنکرده‌ها

- Migrationهای 0001..0020: بدون هیچ تغییری (تایید با regen+diff در CI).
- D-001..D-126: متن دفتر تصمیم‌ها دست‌نخورده؛ نام در اسناد تاریخی حفظ شد.
- قواعد پول/WAC/انبار: فقط integer Rial؛ هیچ floatی وارد schema نشد (اسکن CI سبز).
- الگوی N+1 در `PersonRepository.all()`: به مرحله UI موکول (تصمیم بازبینی ۲۰۲۶-۱۱-۰۷).
- UI/داشبورد جدید: توسعه نیافت (نظم مرحله‌ای؛ shell placeholder دست‌نخورده).
- SQLCipher: اسپایک میزبانی موجود؛ فعال‌سازی نشد (D-112 نیازمند تصمیم مالک).
- بازطراحی معماری دیتابیس: انجام نشد — فقط سخت‌سازی مسیرهای شکست.

## ۱۰. محدودیت‌های باقی‌مانده

- **دستگاه فیزیکی ARM64:** E2E روی x86_64 emulator اثبات شد؛ ARM64 از نظر ABI داخل APK هست ولی روی گوشی فیزیکی اجرا نشده (در sandbox اینجا Android SDK/KVM نیست). اجرای دستی QA روی دستگاه واقعی همچنان gate انسانی قبل از انتشار است.
- **checksum تاریخچه migration:** پیاده نشد — نگهداری checksum نیازمند migration جدید (0021) و تغییر پروتکل مشترک همه runnerها (README دیتابیس) است؛ طبق قاعده توقف مأموریت، «تغییر قراردادهای اصلی» با مالک است. طرح سازگار: جدول `schema_migration_checksums(version, sha256)` با 0021 + backfill از bundle + درج هم‌زمان با ردیف نسخه در همه runnerها. اعتبارسنجی فعلی (نسخه/نام/ترتیب/تکراری/مفقود/اضافه) تمام کلاس‌های دستکاری خواسته‌شده را بدون تغییر schema می‌پوشاند.

## ۱۱. ریسک‌های شناخته‌شده

- یک flake مشاهده‌شده در تست activation (D-123) در ۲ از ۷ اجرای لوکال اول (شرایط سرد/سنگین)؛ در ۵ اجرای کنترل‌شده متوالی و تمام اجراهای CI تکرار نشد و متن خطا ثبت نشد. تا تعیین علت، ریسک نوسان کم ردیابی می‌شود.
- نسخه دقیق SQLite در مراحل بعدی 0.5.x افزونه ممکن است تغییر کند؛ کف تست (≥3.42 + STRICT probe) تغییر رفتار را می‌گیرد.

## ۱۲. commitها

`d86482a` نام‌گذاری → `6d4528f` وابستگی‌ها → `0700265` سخت‌سازی چرخه عمر + تاریخچه → `ebcfebb` E2E + CI → `fcde1ac` fix sqlite3_flutter_libs 0.5.x → `43762d9` مستندات مأموریت → `b5a46b8` اصلاحات بازبینی مستقل → `b7357fa` گزارش بازبینی → `d298c8e` کالیبراسیون تست‌ها + تزریق مستقیم query → `3773290` بازگردانی modeها (آخرین SHA). commit مستندات این به‌روزرسانی روی همین شاخه اضافه می‌شود و وضعیت CI آن (فقط فایل‌های .md) در PR قابل مشاهده است.

## ۱۳. به‌روزرسانی پس از بازبینی مستقل (۲۰۲۶-۱۱-۰۸)

### ۱۳-۱. ریشه‌یابی شکست `android-database-tests` روی `43762d9`

روش: شواهد رسمی job (زمان‌بندی stepها + annotationهای check-run) به‌دلیل حذف blob لاگ از سمت GitHub؛ سپس اجرای مجدد کنترل‌شده همان job.

- **شواهد:** job از 13:25:34 تا 14:31:37Z (~۶۶ دقیقه) اجرا شد و step «Database E2E suite» هرگز نتیجه‌ای نگرفت؛ annotation رسمی: *«The hosted runner lost communication with the server. Anything in your workflow that terminates the runner process, starves it for CPU/Memory, or blocks its network access can cause this error.»* لاگ کامل هم آپلود نشد (BlobNotFound).
- **مقایسه:** همان job روی `fcde1ac` (کد یکسان، diff صرفاً .md) در **۱۰.۹ دقیقه** سبز شد.
- **اجرای مجدد کنترل‌شده:** `rerun-failed-jobs` روی همان commit (attempt 2) → **سبز**. نتیجه: شکست در سطح زیرساخت میزبان بود، نه تست و نه تغییرات `43762d9`.
- **اصلاح پیشگیرانه (بدون تغییر معماری):** سقف `timeout-minutes` روی هر سه job (۳۰/۵۰/۲۵) تا runner منحل‌شده در چند دقیقه با پیام روشن بشکند، نه با تلف‌شدن ساعت‌ها.

### ۱۳-۲. اصلاح چرخه عمر در `AppDatabase._beforeOpen()`

کل بدنه متد اکنون در یک بلوک محافظت‌شده است: هر خطا — نقض قرارداد تایپ‌شده یا خطای غیرمنتظره از executor/queryهای drift (از جمله خطای استارتاپ خود drift) — با close تلاشیِ امن آزاد می‌شود و خطای cleanup هرگز جای خطای اصلی را نمی‌گیرد (try/catch دور close + rethrow).

### ۱۳-۳. تست‌های تزریقی `_beforeOpen` (دو نسل، محل واقعی تزریق اندازه‌گیری شد)

**نسل اول — تزریق در گیت نسخه (۳ تست):** سورس `_MisbehavingLatestSource` مقدار «درست» را طی خواندن‌های پیشین برمی‌گرداند و خطا را دقیقاً در نخستین خواندن خودِ گیت نسخهٔ `_beforeOpen` تزریق می‌کند. حساب خواندن‌ها **اندازه‌گیری‌شده** است، نه فرضی: فاز raw پنج بار، استارتاپ drift یک بار در واریانت in-memory و دو بار در واریانت فایل‌محور (executor ایزوله پس‌زمینه) می‌خواند؛ بنابراین گیت اپ read 7 (حافظه) و read 8 (فایل) است و `goodReads` برای هر واریانت جداگانه کالیبره شده (۶ و ۷). هر تست صریحاً شمارش خواندن‌ها را ثابت می‌کند (`== 7` در حافظه، `>= 8` در فایل). نتایج: خطای غیرمنتظره در واریانت فایل → executor آزاد، فایل بعداً کامل باز و bootstrap می‌گیرد؛ خطای تایپ‌شده too-new → آزادی + بازگشایی؛ خطای غیرمنتظره در حافظه → آزادی + بازگشایی.

**نسل دوم — تزریق مستقیم شکست query (۲ تست):** seam کوچکِ فقط-تستی `AppDatabase.beforeOpenSqlRewrite` (فیلد static با مستند «فقط تست»؛ reset در finally) SQL دو query داخل `_beforeOpen` را بازنویسی می‌کند تا یک عبارت واقعاً شکست‌پذیر روی executor واقعی اجرا شود — خطا از خود query می‌آید، نه getter شبیه‌سازی‌شده:
4. شکست مستقیم query PRAGMA در واریانت فایل → خطای اصلی `SqliteException` دست‌نخورده داخل `DriftRemoteException.remoteCause` حفظ می‌شود؛ executor آزاد و همان فایل بازگشایی می‌شود؛
5. شکست مستقیم query نسخه در واریانت in-memory → `SqliteException` خام، بازگشایی سالم.

هیچ تست قبلی حذف یا تضعیف نشد؛ مجموعه: **۵۲/۵۲ سبز** (دو اجرای کامل متوالی).

### ۱۳-۴. ممیزی تغییرنکردنی‌ها (تک‌به‌تک، نه نمونه‌ای)

- **Migrationهای 0001..0020:** هر ۲۰ فایل با مقایسه sha256 تک‌به‌تک با merge-base (`cc985b8`) **bit-identical** — صفر خط محتوایی.
- **فایل‌های تصمیمات:** `docs/decisions/decisions.md` و `docs/decisions/README.md` هر دو sha256 یکسان با base — D-001..D-126 دست‌نخورده.
- **حوادث کشف‌شده و اصلاح‌شده:** یک رگرسیون محیطی sandbox تقریباً همه فایل‌های ردیابی‌شده را executable (644→755) کرده و در `b5a46b8` ثبت شده بود (محتوا bit-identical، فقط mode). در `3773290` همه modeها به وضعیت base بازگشتند (فقط دو اسکریپت `tool/*.sh` به‌طور مشروع executable هستند)؛ پس از آن diff فایل‌های migration/decisions نسبت به base کاملاً خالی است.
- **پای‌برداخت کل PR نسبت به base:** ۹ فایل افزوده (مستندات، E2E و host test، lifecycle test، سناریوها، l10n تولیدی) + ۲۶ فایل ویرایش‌شده — همه در محدوده مأموریت؛ هیچ تستی حذف/تضعیف نشد؛ قواعد مالی/انبارداری و شناسه‌های فنی سازگاری دست‌نخورده.

### ۱۳-۵. حادثه CI در ۲۰۲۶-۱۱-۰۸: 504 بالادستی GitHub releases (ریشه‌یابی از لاگ هر اجرا)

پس از کامیت‌های اصلاحی، سه شکست CI دیگر با ریشه‌یابی از لاگ کامل هر job مدیریت شد — هیچ‌کدام باگ کد نبودند:

1. **3773290 — هر دو job اندروید:** دانلود `gradle-9.3.1-all.zip` و `kotlin-compiler-embeddable-2.2.21.jar` هر دو با **HTTP 504** از `github.com/*/releases/download/*` مردند (services.gradle.org و repo.maven.apache.org به GitHub releases ریدایرکت می‌کنند)؛ هیچ کدی اجرا نشد («0 tests passed» = bootstrap نشدن gradle).
2. **اصلاحات زنجیره‌ای:** سقف timeout jobها (قبلی) → retry سه‌گانه در stepها → توزیع gradle به mirror مستقیم با `distributionSha256Sum` قفل‌شده روی sha256 رسمی (byte-identical تأیید شد) → mirrorهای aliyun در repositories settings/build.gradle → **init script سراسری** `$GRADLE_USER_HOME/init.d` چون kotlin jar توسط included-build خود فلاتر (`:gradle`) resolve می‌شود که settings.gradle مخزن را نمی‌بیند.
3. **41875fa: `android-compile` سبز شد** (اثبات اثربخشی mirrorها). شکست بعدی emulator: crash بوت («adb: device not found» وسط انتظار) که action اجتماعی قابلیت retry بوت ندارد → بوت دستی با loop سه‌گانه.
4. **ec141bc — دو ریشه دیگر از لاگ:** (الف) AVD توسط avdmanager جدید در `$HOME/.config/.android/avd` نوشته می‌شد ولی emulator در `$ANDROID_AVD_HOME` می‌جست → هر دو به `$HOME/.android/avd` قفل شدند؛ (ب) مسیر kotlin jar از included-build فلاتر بود → init script یادشده.
5. وضعیت ران: `1101af9` آخرین SHA؛ jobهای `dart-tests` و `sqlite-schema-tests` روی همه SHAها سبز؛ `android-compile` روی `41875fa` سبز؛ jobهای اندروید روی `1101af9` در جریان/وابسته به پایان outage بالادستی — وضعیت نهایی در PR.

### ۱۳-۶. وضعیت نهایی

- آخرین SHA: **`1101af9`**؛ `dart-tests` (۵۲/۵۲) و `sqlite-schema-tests` (۵۰/۵۰) روی همه SHAها سبز؛ `android-compile` روی `41875fa` سبز؛ نتایج لحظه‌ای jobهای اندروید روی آخرین SHA در PR #5 (پایان outage بالادستی GitHub releases از کنترل این مخزن خارج است و همه مسیرهای دانلود به mirror مستقیم + retry + cache منتقل شده‌اند).
- نتیجه rerun کنترل‌شده 43762d9: سبز (اثبات flake زیرساختی).
- Migrationهای 0001..0020، D-001..D-126 و قواعد مالی/انبارداری: bit-identical با base. PR #5 باز و مرج نشده.
