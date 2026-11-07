# گزارش بازبینی کامل پروژه — ۲۰۲۶-۱۱-۰۷

گزارش‌دهنده: ایجنت z.ai
دامنه: کل مخزن — `lib/`، `test/`، `tool/`، `database/`، `docs/`، گردش‌کارهای CI
دستور مالک: «کل پروژه را با کمک اسکیل‌ها بررسی کن و هر اصلاحی که لازم است انجام بده»

## ۱. روش بازبینی

Skillهای بارگذاری‌شده و اجراشده در همین جلسه: `store-business-rules` (سنجه اجباری قواعد کسب‌وکار)، `dart-run-static-analysis`، `flutter-apply-architecture-best-practices`، `antislop-code` و `flutter-setup-localization`. معماری مصوب پروژه (SQL مخزن = تنها منبع حقیقت، Drift فقط مجری) مقدم بر قالب عمومی skill معماری سنجیده شد. خط پایه راستی‌آزمایی در شروع: ۵۰/۵۰ تست Python لوکال + CI سبز روی `51f9d91`.

## ۲. یافته‌ها — موارد منطبق (بدون تغییر)

| حوزه | بررسی | نتیجه |
|---|---|---|
| پول | `lib/core/money/rial.dart` | فقط integer؛ محدوده safe-integer (D-121) هم در دامنه و هم در triggerها؛ تبدیل دقیق Toman↔Rial؛ ورودی double مردود |
| معماری | `app_database.dart`، `migration_runner.dart` | بسته SQL از `database/` تولید و در CI بازتولید/مقایسه می‌شود؛ migration runner دقیقاً طبق پروتکل README (BEGIN IMMEDIATE هر migration، ثبت نسخه در همان تراکنش، foreign_key_check/integrity_check، fail-closed روی دیتابیس جدیدتر) |
| تراکنش | `transactional_usecase.dart` | الگوی Use Case تراکنشی با Result مهر‌شده (sealed)؛ هر خطا کل نوشتن را rollback می‌کند |
| بوت‌استرپ | `bootstrap_service.dart` | اتمیک؛ مشتری نقدی بدون حساب؛ استخر WAC مشترک D-111؛ دوره مالی + شماره‌گذاری سال‌محور D-125؛ ماژول‌های اختیاری خاموش؛ نمودار D-123 فقط DRAFT و فعال‌سازی اکشن صریح مالک |
| لایه داده | `lib/features/*/data/` | Repositoryهای فقط‌خواندنی روی viewهای مشتق‌شده؛ هیچ موجودی/مانده کش‌شده‌ای وجود ندارد |
| بهداشت کامنت | `lib/`، `test/`، `tool/` | چک‌لیست antislop-code کامل پاس — کامنت‌ها قید/محدودیت می‌گویند نه روایت کد؛ هیچ جداکننده تزئینی، روایت خط‌به‌خط یا TODO مبهم وجود ندارد |
| SQL | `database/migrations`، `database/seeds` | اسکن float/real برای پول: فقط دو hit متنی (کامنت double-entry)؛ ۱۵۹ رخداد STRICT؛ ۵۰/۵۰ تست Python سبز |

## ۳. یافته‌ها — اصلاحات انجام‌شده (۴ کامیت)

### A. رشته فارسی هاردکد در `main.dart` — نقض قاعده صریح مالک
قاعده: «همه رشته‌های UI کاربر-نمایان فارسی و از فایل localization؛ هرگز هاردکد در ویجت». رشته صفحه placeholder مستقیماً در ویجت بود.
اصلاح (کامیت `699d5c0`): زیرساخت استاندارد l10n — `flutter_localizations` + `intl` + `generate: true` + `l10n.yaml` + `lib/l10n/app_fa.arb` (فارسی = locale الگو). فایل generated در مخزن commit شده تا `flutter analyze` بدون مرحله build هم import را resolve کند؛ بازتولید CI آن را با API یکسان بازنویسی می‌کند. مصرف رشته از ویجتی انجام می‌شود که کانتکستش زیر `MaterialApp` است (نکته: `AppLocalizations.of` از کانتکست بالای MaterialApp همیشه null برمی‌گرداند).

### B. سند وضعیت منسوخ `database/IMPLEMENTATION_PROGRESS.md`
سربرگ هنوز شاخه `chore/project-scaffold` و PR #3 و سطر «Application integration: Not in scope — این شاخه هیچ Flutter/Dart/UI ندارد» را می‌گفت؛ در تناقض مستقیم با ضمیمه انتهای همان سند.
اصلاح (کامیت `e5e8fb9`): سربرگ → `feat/flutter-database-integration` / PR #4؛ سطرها به‌روز (لایه داده Dart تحویل‌شده + ارجاع به گزارش نهایی + مجموعه Dart در CI)؛ جملات تاریخی دوران PR #3 صریحاً «historical» علامت خوردند. همچنین `__pycache__/` و `*.pyc` به `.gitignore` اضافه شدند (پوشه‌های بایت‌کد Python به‌عنوان untracked ظاهر می‌شدند).

### C. تحلیل‌گر در حد کامل سخت‌گیر نبود
طبق گردش‌کار dart-run-static-analysis، `strict-inference` و `strict-raw-types` به `strict-casts` موجود اضافه شد (کامیت `80ce475`).
نتیجه فوری: CI قرمز شد — دقیقاً همان چیزی که سخت‌گیری باید می‌گرفت: raw generic واقعی `Iterable<TableInfo>` در override مربوط به `allTables` در `lib/core/database/app_database.dart`. اصلاح شد به `Iterable<TableInfo<Table, dynamic>>` (کامیت `9ae00d2`). پس از آن هر سه چک CI سبز.

### D. جزئیات فرمت
جداسازی بلوک import از نخستین doc comment در `app_database.dart` (همان کامیت l10n).

## ۴. گردش CI

- Push اول (`80ce475`): `dart-tests` قرمز — `flutter analyze` یک warning strict_raw_type گرفت (اثبات عملی ارزش سخت‌گیری جدید). `sqlite-schema-tests` سبز.
- Push دوم (`9ae00d2`): هر سه چک سبز — `dart-tests` (شامل بازتولید bundle، analyze سخت‌گیرانه، بیلد SQLite bundled و SQLCipher spike، و `flutter test` کامل)، `sqlite-schema-tests`، `android-compile` (ساخت APK).

## ۵. موارد مشاهده‌شده که عمداً تغییر داده نشد

- الگوی N+1 در `PersonRepository.all()` (دو کوئری به‌ازای هر شخص): در مقیاس فعلی بی‌ضرر است؛ بهینه‌سازی آن الان gold-plating روی کد تست‌شده است و موقع رسیدن UI (مرحله بعد) انجام می‌شود.
- Flutter SDK لوکال در sandbox موجود نیست (محیط بین جلسات بازیابی می‌شود)؛ راستی‌آزمایی دارت طبق روال از طریق CI انجام شد که gate همان مخزن است.
- هیچ قابلیت جدیدی اضافه نشد (نظم مرحله‌ای: فقط Stage 1).

## ۶. وضعیت نهایی مخزن (۲۰۲۶-۱۱-۰۷)

- PR #4 (۹ کامیت) با تأیید مالک به `main` مرج شد — کامیت مرج `eb62d48`.
- شاخه `feat/flutter-database-integration` هم از ریموت و هم لوکال حذف شد؛ فقط `main` باقی است و درخت کاری تمیز است.
- گزارش‌های این بازبینی و گزارش نصب Skillها در همین پوشه ثبت شده‌اند: [`2026-11-07-skill-installation-report.md`](2026-11-07-skill-installation-report.md).

گام بعدی پیشنهادی طبق `docs/development/stages.md`: use caseهای finalize اسناد (فروش/خرید/پرداخت) با محاسبه WAC و تراکنش اتمیک، سپس لایه UI فارسی RTL.
