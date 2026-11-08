# Skillهای نصب‌شده (STEP 0)

- تاریخ نصب: 2026-11-06
- الزام: بخش «STEP 0: Install skills» از دستورالعمل پروژه — نصب قبل از هر کدنویسی
- نتیجه: **۶ ردیف جدول مالک، همگی نصب موفق — ۰ شکست** (شامل هر ۳ ردیف Critical → شرط STOP برآورده نشد)
- روش نصب: `npx skills` CLI نسخه 1.7.6 (ردیف‌های ۱، ۲، ۶)، `npx ui-ux-pro-max-cli` نسخه 2.15.0 (ردیف ۵)، clone دستی + کپی پوشه (ردیف‌های ۳ و ۴ طبق دستور «copy the folder» خود جدول)
- مکان نصب: `.agents/skills/` در ریشه workspace (project scope) + کپی یکسان در `skills/` (رجیستری runtime این محیط ایجنت). مجموع جدید: **۴۳ skill** + `store-business-rules`
- کلون‌های منبع برای حسابرسی نگه‌داری شده‌اند: `.skill-sources/`

## جدول راستی‌آزمایی (طبق قالب درخواستی مالک)

| # | بسته | منبع دقیق | نسخه / hash (HEAD لحظه نصب) | بحرانی؟ | وضعیت | تعداد |
|---|---|---|---|---|---|---|
| 1 | Flutter رسمی | `github.com/flutter/agent-plugins` | `b7d5a0be4195b82fe073620fb52f594b0809eacf` | **بله** | ✅ نصب — ۱۰ skill `flutter-*` بایت‌به‌بایت مطابق منبع (diff) | ۱۰ |
| 2 | Dart رسمی | `github.com/dart-lang/skills` | `fa691671fda391ea1d1f8c7ae61bddc03348ec85` | **بله** | ✅ نصب — ۱۵ skill `dart-*` بایت‌به‌بایت مطابق منبع (diff) | ۱۵ |
| 3 | Store business rules (مال ما) | این مخزن: `skills/store-business-rules/` | کامیت `930361c2bc60de6a66ae3dbbd8b1c611c94c164e` | **بله** | ✅ نصب — کپی از نسخه canonical مخزن؛ diff یکسان؛ `INSTALL_META.md` + اسکریپت همگام‌سازی `scripts/install_store_skill.sh` (سمت workspace) | ۱ |
| 4 | Superpowers (فقط زیرمجموعه) | `github.com/obra/superpowers` پوشه `skills/` | `22f0b463e7a5e579904dd6211a520321035526f7` | خیر | ✅ نصب — فقط پوشه‌های مجاز کپی شد | ۷ |
| 5 | UI UX Pro Max | npm `ui-ux-pro-max-cli@2.15.0` (مخزن: `github.com/nextlevelbuilder/ui-ux-pro-max-skill` `b7d5353e0130feb8c5574ef1251f8a1db1873ccb`) | CLI 2.15.0 | خیر | ✅ نصب — بسته کامل (زیرمجموعه‌ای برای این ردیف تعیین نشده بود) | ۷ |
| 6 | Anti Slop (فقط زیرمجموعه) | `github.com/miqdadbadjuber/anti-slop` | `9504989f162a92b1996853eccbb3d8a86e73df68` | خیر | ✅ نصب — ۴ مورد مجاز نگه داشته شد؛ ۲ مورد (antislop-ui، antislop-copywriting) حذف شد | ۴ از ۶ |

## فهرست نام‌ها

- **ردیف ۱ (Flutter):** flutter-add-integration-test، flutter-add-widget-preview، flutter-add-widget-test، flutter-apply-architecture-best-practices، flutter-build-responsive-layout، flutter-fix-layout-issues، flutter-implement-json-serialization، flutter-setup-declarative-routing، flutter-setup-localization، flutter-use-http-package
- **ردیف ۲ (Dart):** dart-add-unit-test، dart-build-cli-app، dart-collect-coverage، dart-fix-runtime-errors، dart-generate-test-mocks، dart-migrate-to-checks-package، dart-resolve-package-conflicts، dart-run-static-analysis، dart-setup-ffi-assets، dart-use-doc-examples، dart-use-ffigen، dart-use-path-package، dart-use-pattern-matching، dart-use-primary-constructors، dart-write-documentation
- **ردیف ۳:** store-business-rules (SKILL.md + مراجع: calculations، ledger، security، persian-ui)
- **ردیف ۴ (Superpowers):** writing-plans، test-driven-development، verification-before-completion، systematic-debugging، requesting-code-review، executing-plans + `subagent-driven-development` (افزوده شد چون این محیط واقعاً subagent دارد — مجاز طبق جدول). `brainstorming` طبق دستور مالک **نصب نشد**.
- **ردیف ۵ (UI UX Pro Max):** ui-ux-pro-max + همراهان بسته: banner-design، brand، design، design-system، slides، ui-styling
- **ردیف ۶ (Anti Slop):** antislop (core)، antislop-human، antislop-layoutmobile، antislop-code

## طبق دستور مالک نصب نشد

- `impeccable` (متمرکز بر وب — به مرحله وب موکول شده)
- `brainstorming` از Superpowers
- هر skill خارج از جدول (بدون اجازه مالک چیزی افزوده نشد)

## بازبینی امنیتی (الزام: خواندن SKILL.md قبل از فعال‌سازی)

- هیچ دستوری برای غیرفعال‌سازی ایمنی، دور زدن بررسی‌ها یا ارسال پنهان داده پروژه به بیرون یافت نشد (grep سیستماتیک روی همه SKILL.mdها).
- هیچ endpoint تلومتری/تحلیلی در فایل‌های نصب‌شده نیست.
- هیچ hook یا اسکریپت دانلودکننده باینری نصب/اجرا نشد — فقط پوشه‌های skill کپی شدند.
- یافته‌های شفاف (همه پیش‌فرض غیرفعال‌اند و فقط با فراخوانی skill اجرا می‌شوند):
  1. `design` (بسته UI UX Pro Max): قابلیت اختیاری تولید لوگو/آیکون با `pip install google-genai pillow` — نیازمند API key مالک است؛ در صورت استفاده، درخواست به API گوگل می‌رود. استفاده نشده.
  2. `design-system/scripts/fetch-background.py`: در صورت نیاز، عکس عمومی از `images.pexels.com` می‌گیرد (فقط خروجی، بدون ارسال داده پروژه).
  3. `dart-setup-ffi-assets` (رسمی Dart): برای بیلد native بند FFI، نصب `build-essential` را مستند کرده — اجرا نشد و در صورت نیاز جداگانه با مالک هماهنگ می‌شود.
  4. `ui-styling`: نصب معمولی `tailwindcss` برای کار وب — به مرحله وب مربوط است؛ الان بی‌اثر.
- تلومتری: `SUPERPOWERS_DISABLE_TELEMETRY=1` هنگام نصب فعال بود؛ چون محیط بین جلسات ریست می‌شود، هنگام کار با Superpowers دوباره تنظیم شود (فقط skillها کپی شده‌اند و هیچ hook خودکاری از این بسته نصب نشده است).

## نکته هم‌نامی Dart

مخزن `flutter/agent-plugins` نیز ۱۵ skill هم‌نام `dart-*` دارد. نصب ردیف ۲ (dart-lang/skills) پس از آن انجام شد و محتوای نهایی همه ۱۵ مورد با `dart-lang/skills@fa691671` بایت‌به‌بایت یکسان است (diff تأییدشده) — یعنی منبع نهایی همان ردیف ۲ جدول مالک است.

## یادداشت رجیستری

فهرست Skillهای در دسترس ایجنت در ابتدای هر جلسه ساخته می‌شود؛ skillهای جدید از جلسه بعد در Skill tool ظاهر می‌شوند. تا آن زمان محتوای آن‌ها مستقیماً از `.agents/skills/<name>/SKILL.md` قابل خواندن است.
