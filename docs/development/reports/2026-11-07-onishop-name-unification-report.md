# گزارش یکپارچه‌سازی نام رسمی محصول oniShop — ۲۰۲۶-۱۱-۰۷

نام رسمی و قطعی محصول: **oniShop** (بزرگی/کوچکی حروف دقیقاً همین است).
روش: جست‌وجوی سراسری تمام شکل‌های `onishop` (با صرف‌نظر از بزرگی حروف) در کل مخزن، دسته‌بندی هر یافته به «نام نمایشی محصول» یا «شناسه فنی»، اصلاح گروه اول و حفظ گروه دوم طبق قواعد مأموریت.

## ۱. اصلاح‌شده‌ها (نام نمایشی)

| فایل | قبل | بعد |
|---|---|---|
| `android/app/src/main/AndroidManifest.xml` | `android:label="onishop"` | `android:label="oniShop"` (نام نمایشی لانچر) |
| `lib/l10n/app_fa.arb` | `"appTitle": "Onishop"` | `"appTitle": "oniShop"` |
| `lib/l10n/generated/` | فایل دست‌ساز قبلی | خروجی کانونیکال `flutter gen-l10n` (عنوان oniShop) |
| `pubspec.yaml` | `Onishop store and warehouse management app.` | `oniShop store and warehouse management app.` |
| `README.md` | `# Onishop3 — Store Management App` | `# oniShop — Store Management App` + یادداشت نام مخزن |
| `lib/main.dart` | کلاس `OnishopPlaceholderApp` | `OniShopPlaceholderApp` |
| `lib/core/database/db_exception.dart` و همه ارجاع‌ها | `OnishopDbException` | `OniShopDbException` (8 فایل lib/test) |
| `lib/core/database/connection_pragmas.dart`، `backup_service.dart`، `tool/build_sqlcipher_spike.sh` | کامنت/متن `onishop` | `oniShop` |

## ۲. عمداً دست‌نخورده (شناسه فنی — قاعده ۴ و ۵ مأموریت)

| شناسه | دلیل حفظ |
|---|---|
| نام package Dart `onishop` (pubspec `name:`) | تغییر آن همه importها (`package:onishop/...`) را می‌شکند؛ صرفاً شناسه فنی است |
| `applicationId`/`namespace` = `io.onimeno62.onishop` | تغییر، نصب/ارتقای نسخه‌های موجود Android را می‌شکند (قاعده ۷؛ بدون تأیید مالک ممنوع) |
| `MainActivity.kt` و مسیر پکیج Kotlin | باید با applicationId یکی بماند |
| متغیرهای محیطی `ONISHOP_*` (workflowها و تست‌ها) | کلیدهای سازگاری CI/تست؛ تغییر بی‌اثر ولی بی‌دلیل |
| نام artifact CI `onishop-debug-apk` | شناسه artifact است، نمایش محصول نیست |
| پیشوند پوشه تست `onishop_test_` و نام فایل E2E `onishop_e2e_` | شناسه داخلی |
| نام مخزن GitHub `onishop3` | قاعده صریح ۳ مأموریت |

## ۳. اسناد تاریخی

گزارش‌های تاریخ‌دار قبلی (`docs/development/reports/2026-11-06-*.md`، `2026-11-07-project-review-report.md`، `2026-11-07-skill-installation-report.md`) و متن دفتر تصمیم‌ها همان‌گونه که در زمان نگارش ثبت شده‌اند حفظ شدند؛ بازنویسی اسناد تاریخی، سوابق را مخدوش می‌کند. مستندات جاری (README، راهنماهای development، IMPLEMENTATION_PROGRESS) با نام oniShop به‌روز شدند.

## ۴. راستی‌آزمایی نهایی

- جست‌وجوی سراسری نهایی بدون ورودی ناهماهنگ برای نام نمایشی (فقط شناسه‌های فنی بخش ۲ باقی‌اند).
- `flutter analyze`: بدون مشکل؛ `flutter test`: ۴۷/۴۷ سبز؛ بازتولید `flutter gen-l10n` بدون diff.
- تغییر نام نمایشی هیچ اثری بر importها، بیلد، نصب قبلی یا دیتابیس ندارد (label و arb فقط رشته نمایشی‌اند).
