# گزارش نصب Skillهای جدید — ۲۰۲۶-۱۱-۰۷

گزارش‌دهنده: ایجنت z.ai
رکورد خام نصب: [`docs/skills-installed.md`](../../skills-installed.md) (STEP 0، ۲۰۲۶-۱۱-۰۶)
هدف این سند: جمع‌بندی اجرایی نصب + راستی‌آزمایی عملی Skillها در بازبینی کامل پروژه (۲۰۲۶-۱۱-۰۷).

## ۱. نتیجه نصب (STEP 0 — پیش‌نیاز مأموریت)

هر ۶ ردیف جدول مالک نصب شد؛ **۰ شکست** و هر ۳ ردیف Critical کامل است، بنابراین شرط STOP فعال نشد. مجموع نصب‌شده: **۴۳ skill به‌علاوه `store-business-rules` تخصصی پروژه**. کلون‌های منبع برای حسابرسی در `.skill-sources/` نگه‌داری شده‌اند.

| # | بسته | منبع دقیق | نسخه / hash لحظه نصب | بحرانی | تعداد |
|---|---|---|---|---|---|
| ۱ | Flutter رسمی | `github.com/flutter/agent-plugins` | `b7d5a0be4195b82fe073620fb52f594b0809eacf` | بله | ۱۰ |
| ۲ | Dart رسمی | `github.com/dart-lang/skills` | `fa691671fda391ea1d1f8c7ae61bddc03348ec85` | بله | ۱۵ |
| ۳ | قواعد کسب‌وکار فروشگاه | همین مخزن: `skills/store-business-rules/` | کامیت `930361c` | بله | ۱ |
| ۴ | Superpowers (زیرمجموعه مجاز) | `github.com/obra/superpowers` → `skills/` | `22f0b463e7a5e579904dd6211a520321035526f7` | خیر | ۷ |
| ۵ | UI UX Pro Max | `ui-ux-pro-max-cli@2.15.0` (مخزن `b7d5353`) | CLI 2.15.0 | خیر | ۷ |
| ۶ | Anti Slop (زیرمجموعه مجاز) | `github.com/miqdadbadjuber/anti-slop` | `9504989f162a92b1996853eccbb3d8a86e73df68` | خیر | ۴ از ۶ |

روش نصب: `npx skills` 1.7.6 (ردیف‌های ۱، ۲، ۶)، `npx ui-ux-pro-max-cli` 2.15.0 (ردیف ۵)، clone دستی + کپی پوشه (ردیف‌های ۳ و ۴ طبق دستور صریح «copy the folder» جدول مالک). صحت فایل‌ها با diff بایت‌به‌بایت نسبت به منبع تأیید شد؛ نکته هم‌نامی ۱۵ skill `dart-*` بین دو منبع رسمی حل شد و نسخه نهایی مطابق `dart-lang/skills@fa691671` است (ردیف ۲ جدول مالک).

## ۲. عمداً نصب‌نشده‌ها (طبق دستور مالک)

- `impeccable` (متمرکز بر وب — به مرحله وب پروژه موکول شد)
- `brainstorming` از Superpowers
- `antislop-ui` و `antislop-copywriting` از بسته Anti Slop (خارج از زیرمجموعه مجاز)
- هیچ skill خارج از جدول بدون اجازه مالک افزوده نشد. `fullstack-dev` محیطی هست اما طبق قواعد workspace این پروژه فراخوانی نمی‌شود (ساخت full-stack ممنوع).

## ۳. بررسی سلامت محیط (۲۰۲۶-۱۱-۰۶)

هر ۱۸ skill محیطی از نظر وجود `SKILL.md`، سلامت frontmatter و فیلدهای name/description بررسی و PASS شدند. وابستگی‌ها (CLI: `z-ai`، `node`، `npm`، `clawhub`، `agent-browser`؛ Python: openpyxl، reportlab، docx، pptx، matplotlib، PIL، yaml) همگی موجود بودند. جزئیات: لاگ نصب محیط ۱۹ موردی در `download/` workspace (خارج از ریپو).

## ۴. راستی‌آزمایی عملی — بازبینی کامل پروژه (۲۰۲۶-۱۱-۰۷)

نکته رجیستری رکورد STEP 0 («skillهای جدید از جلسه بعد در Skill tool ظاهر می‌شوند») اکنون تأیید شد: همه نصب‌شدنی‌ها در رجیستری موجودند و در بازبینی کامل پروژه، پنج skill به‌صورت واقعی از طریق Skill tool بارگذاری و تا انتها اجرا شدند:

| Skill | نقش در بازبینی | نتیجه |
|---|---|---|
| `store-business-rules` | سنجه اجباری قواعد کسب‌وکار (پول، موجودی، append-only، تراکنش اتمیک، D-111/D-123/D-125) | همه non-negotiableها رعایت‌شده؛ یافته نقض: صفر |
| `dart-run-static-analysis` | سخت‌گیرسازی `analysis_options.yaml` (strict-inference/strict-raw-types) و گردش `dart fix` | ۱ raw generic واقعی در `app_database.dart` گرفت (کامیت `9ae00d2`) |
| `flutter-apply-architecture-best-practices` | بازبینی لایه‌بندی در برابر طراحی مصوب | منطبق؛ SQL مخزن = تنها منبع حقیقت، Drift فقط مجری |
| `antislop-code` | چک‌لیست بهداشت کامنت روی `lib/`، `test/`، `tool/` | هیچ کامنت AI-slop یافت نشد |
| `flutter-setup-localization` | اصلاح نقض قاعده «رشته UI هرگز هاردکد نشود» در `main.dart` | زیرساخت l10n کامل (arb فارسی + gen + commit فایل generated) |

نتیجه کل مأموریت بازبینی: ۴ کامیت اصلاحی، CI قرمز→سبز، جزئیات کامل در [`2026-11-07-project-review-report.md`](2026-11-07-project-review-report.md).

## ۵. جلوگیری از واگرایی store-business-rules

منبع حقیقت نسخه داخل مخزن است (`skills/store-business-rules/`، ۵ فایل، در git ردیابی‌شده). کپی محیط با `INSTALL_META.md` (مسیر منبع + SHA کامیت + تاریخ نصب) برچسب خورده و پس از هر تغییر آینده مخزن، `scripts/install_store_skill.sh` سمت workspace کپی محیط را همگام و با diff راستی‌آزمایی می‌کند.

## ۶. جمع‌بندی بازبینی امنیتی (از رکورد STEP 0)

هیچ دستوری برای غیرفعال‌سازی ایمنی، دور زدن بررسی‌ها یا ارسال پنهان داده پروژه به بیرون در فایل‌های نصب‌شده یافت نشد (grep سیستماتیک روی همه SKILL.mdها). هیچ endpoint تلومتری/تحلیلی نیست؛ تلومتری Superpowers هنگام نصب با `SUPERPOWERS_DISABLE_TELEMETRY=1` غیرفعال بود. هیچ hook یا اسکریپت دانلودکننده باینری نصب/اجرا نشد — فقط پوشه‌های skill کپی شدند. یافته‌های شفاف (همگی پیش‌فرض غیرفعال): قابلیت اختیاری لوگوی `design` (نیازمند API key مالک، استفاده نشد)، `fetch-background.py` design-system (فقط دریافت عکس عمومی)، نیاز مستند‌شده `dart-setup-ffi-assets` به build-essential (اجرا نشد)، و نصب tailwind در `ui-styling` (مربوط به مرحله وب، فعلاً بی‌اثر).
