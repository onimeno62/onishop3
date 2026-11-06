# گزارش جامع اجرا — اتصال دیتابیس Stage 1 به Flutter (بسته‌های ۱ تا ۳)

- تاریخ: 2026-11-06
- PR: **https://github.com/onimeno62/onishop3/pull/4** (`feat/flutter-database-integration` → `main`)
- SHA کامیت نهایی: `49746197f3408b13de26f6a3740c10f712d5cf09` (۳ کامیت، ۵۶ فایل، ۴۶۴۰ سطر افزوده)
- وضعیت CI: **هر سه چک سبز** — `sqlite-schema-tests` ✅ · `dart-tests` ✅ · `android-compile` ✅
- شاخه‌بندی: تمام کارها روی شاخه مستقل + PR؛ هیچ push مستقیمی به main نشده است.

---

## بخش Skillها (مرحله صفر)

| Skill | وضعیت | محل | نحوه استفاده در این اجرا |
|---|---|---|---|
| **store-business-rules** (skill مصوب پروژه) | نصب/فعال — راستی‌آزمایی شد | `onishop3/skills/store-business-rules/` (SKILL.md + ۴ مرجع: calculations، ledger، security، persian-ui) | خوانده و در اجرا اعمال: پول integer Rial (D-103)، موجودی مشتق‌شده، append-only بودن قطعی‌ها، اتمیک بودن عملیات چنددفتری، رمزنگاری اختیاری/خاموش (D-109/D-112)، backup رمزنگاری per-backup (D-113)، ماژول‌های اختیاری خاموش (قاعده ۹)، تاریخ شمسی با پکیج معتبر. در تست‌ها و bootstrap مستقیماً لحاظ شد. |
| ۱۸ Skill محیط ایجنت (docx، pdf، charts، xlsx، pptx، ASR/TTS/VLM/LLM، image-*، video-understand، agent-browser، skill-creator، skill-finder-cn، task-review، fullstack-dev) | نصب (همگی SKILL.md سالم) | `/home/z/my-project/skills/<name>/` | برای این مأموریت (توسعه Flutter/DB) کاربردی نبودند؛ `fullstack-dev` (Next.js) صراحتاً خارج از دامنه است و استفاده نشد. `task-review` در پایان مأموریت طبق توصیف خودش قابل فراخوانی است. |
| کپی skill داخل `incoming/store-app.zip` | **منسوخ — تعمداً بارگیری نشد** | آرشیو تاریخی برای traceability | طبق `incoming/README.md`، نسخه داخل zip فرضیات منسوخ A2/A3 را دارد و نباید دنبال شود؛ نسخه canonical همان پوشه `skills/` مخزن است (تفاوت فایل‌ها تأیید و مستند شد). |

بررسی تعارض: SKILL.md مرجع پروژه، خودش تقدم تصمیم‌های بعدی مالک (D-003…D-113 و D-117…D-126 در `decisions.md`) را اعلام می‌کند؛ تعارضی با تصمیم‌های مصوب یا migrationها یافت نشد. برای جلوگیری از نسخه دومِ قابل انحراف، skill در محل canonical خود (مخزن) فعال دنبال شد و در پوشه skills محیط کپی نشد.

---

## ۱. معماری پیاده‌سازی‌شده

```
lib/
  core/
    date_time/persian_date.dart     # value object شمسی (shamsi_date، اعتبارسنجی تقویمی/کبیسه)
    money/rial.dart                 # integer Rial + محدوده امن D-121 (±2^53−1)
    ids/ids.dart                    # UUID v4
    database/
      migrations_source.dart        # قرارداد منبع SQL
      generated/migrations_bundle.dart  # تولیدی از database/migrations + seeds با SHA-256
      migration_runner.dart         # پروتکل README مخزن
      connection_pragmas.dart       # FK verified + WAL + synchronous=FULL + busy_timeout
      app_database.dart             # Drift فقط executor/typed-read؛ beforeOpen fail-closed
      db_access.dart                # helperهای exec/query + unwrap/mapping خطاهای drift
      db_exception.dart             # تاکسونومی خطا (MigrationFailed، DatabaseTooNew، ...)
      bootstrap_service.dart        # bootstrap اتمیک + MappingActivationService
      idempotency_service.dart      # کلید پایدار + payload hash روی business_events
      backup_service.dart           # VACUUM INTO + validate + restore فقط به فایل جدید
    usecase/transactional_usecase.dart  # الگوی Use Case تراکنشی + Result
  features/
    inventory/data/  people/data/  accounting/data/   # Repositoryهای viewمحور + نمونه write
test/          # ۳۴ تست دارت + crash probe
tool/          # generate_migrations، build_bundled_sqlite، build_sqlcipher_spike
.github/workflows/dart-database.yml  # CI جدید دارت + APK اندروید
```

اصل کلیدی: **فایل‌های SQL مخزن تنها منبع حقیقت‌اند.** Drift هیچ جدولی نمی‌سازد و migrate نمی‌کند؛ نوشتن‌ها با SQL صریح انجام می‌شود تا هر ۱۷۷ تریگر نگهبان عیناً اجرا شوند؛ CI با تولید مجدد bundle و `git diff` انحراف را می‌گیرد.

## ۲. قابلیت‌های واقعاً پیاده‌سازی‌شده (بسته به بسته)

**بسته اول — زیرساخت دیتابیس ✅**
- اثبات عملی سازگاری: موتور SQLite باندل‌شده از سورس رسمی (3.54.1 — رویکرد sqlite3_flutter_libs) + Drift + درایور native؛ STRICT، کل زنجیره migration و bootstrap روی همین موتور تست شد. (اجرای روی دستگاه اندروید واقعی = گیت QA دستی؛ CI فقط کامپایل APK را اثبات می‌کند.)
- اجرای migrationهای 0001..0020 و seeds **از فایل‌های اصلی مخزن** (بدون کپی مستقل).
- FK verified per-connection، تراکنش‌های IMMEDIATE، WAL، synchronous=FULL، busy_timeout، طبقه‌بندی خطا و unwrap خطاهای isolate.
- bootstrap اتمیک کامل قرارداد README (فروشگاه/انبار/مشتری نقدی بدون حساب/pool WAC/دوره شمسی/شماره‌گذاری سالانه D-125 با scope_key الزامی `jalali:<سال>`/ماژول‌های خاموش/کدینگ D-123 به‌صورت DRAFT؛ فعال‌سازی صریح با رخداد idempotent و audit append-only).
- تست‌ها: راه‌اندازی از صفر، اجرای مجدد بدون اثر، بقای داده پس از restart، رد دیتابیس جدیدتر و تاریخچه دستکاری‌شده، ارتقای جزئی ۲→۲۰.
- اصلاح CI: اجرای سوئیت پایتونی روی main و PRها (قبلاً روی شاخه حذف‌شده بود = CI مرده) + job دارت + build APK.

**بسته دوم — هسته عملیاتی و قابلیت اطمینان ✅**
- الگوی Use Case تراکنشی با Result تایپ‌دار؛ Repositoryهای خواندن روی هر ۵ view اصلی + PersonRepository به‌عنوان نمونه write محافظت‌شده.
- Idempotency کامل (همان کلید+همان payload → همان رخداد؛ payload متفاوت → conflict).
- تست‌های rollback (شکست پس از نوشتن اول → هیچ‌چیز ذخیره نمی‌شود)، SIGKILL با تراکنش باز (بدون ردیف ناقص)، هم‌زمانی دو اتصال (WAL snapshot isolation + busy_timeout)، backup/restore امن (اعتبارسنجی، رد مقصد موجود، رد فایل خراب، backup قبل از bootstrap قابل restore)، زیرساخت fixture ارتقا.

**بسته سوم — بررسی امنیت ✅ (بدون فعال‌سازی)**
- SQLCipher v4.20.0 واقعی از سورس (هسته SQLite 3.54.1): کل schema روی فایل رمزنگاری‌شده، STRICT، تریگرها، بازگشایی با کلید درست، کلید غلط = fail-closed (`error decrypting page 1`).
- سند مسیر D-112/D-113: `docs/development/sqlcipher-and-backup-encryption-path.md` (Keystore، ترتیب PRAGMA key، چرخش کلید، قالب AES-256-GCM+Argon2id، بنچمارک KDF).
- **رمزنگاری فعال نشده** و هیچ ادعای امنیت عملیاتی نشده است.

## ۳. نتایج تست‌ها و CI

| مجموعه | نتیجه |
|---|---|
| `flutter analyze` | بدون هیچ issue |
| `flutter test` (دارت، روی موتور باندل + SQLCipher) | **34/34 پاس** |
| `python -m unittest discover -s database/tests` | **50/50 پاس** (بدون هیچ تغییری در تست‌های موجود) |
| اسکن REAL/FLOAT/DOUBLE در migrationها | پاس |
| CI روی PR #4 | `sqlite-schema-tests` ✅ · `dart-tests` ✅ · `android-compile` ✅ (APK debug اندروید ساخته و artifact شد) |

## ۴. محدودیت‌ها و کارهای باقی‌مانده

- **روی-device Android** (دستگاه/امولاتور واقعی، Keystore، چرخه حیات اپ) تست نشده — گیت QA دستی؛ CI کامپایل APK را اثبات می‌کند.
- Use Caseهای نهایی‌سازی سند (فروش/خرید/برگشت/پرداخت/تسویه کارت/چک/WAC arithmetic و replay، پرش شمسی دقیق، تبدیل دقیق واحد) هنوز وجود ندارند — طبق قرارداد، finalize تا داشتن mapping فعال fail-closed است.
- جایگزینی زنده دیتابیس هنگام restore (با پشتیبان اضطراری و تأیید کاربر) عمداً پیاده نشده — فقط restore به فایل جدید.
- Windows/Web: خارج از این مأموریت (ترتیب مصوب Android → Windows → Web در Stage 3).
- drift نسخه pin شده روی محدوده `^2.20` است؛ هنگام شروع UI، pin دقیق + بازبینی changelog طبق سند معماری توصیه می‌شود.

## ۵. موارد نیازمند تصمیم مالک

1. **Merge پذیرفتن PR #4** به main.
2. **D-112**: تصمیم به ارائه رمزنگاری دیتابیس (مسیر و پیش‌نیازها در سند spike؛ فعال‌سازی فقط با تأیید و در مرحله UI).
3. **D-113**: انتخاب پکیج رمزنگاری پشتیبان + تأیید پارامترهای KDF پس از بنچمارک روی دستگاه هدف.
4. **سیاست اجرای QA اندروید روی دستگاه**: چه کسی/کجا APK artifact را روی دستگاه واقعی تأیید کند.
5. **اولویت بسته بعد**: Use Caseهای نهایی‌سازی سند (فروش/خرید/پرداخت) یا ادامه طبق نقشه راه.

## ۶. اصلاحات مستنداتی که در همین PR انجام شد

- `database/README.md`: ارجاع به پوشه هرگزساخته‌شده `contracts/` حذف و محل واقعی قراردادها اعلام شد.
- `database/IMPLEMENTATION_PROGRESS.md`: پیوضیه وضعیت قدیمی (PR #3 باز/Draft) اصلاح و پیوست این اجرا ثبت شد.
- `.gitignore`: `*.iml` اضافه شد.
