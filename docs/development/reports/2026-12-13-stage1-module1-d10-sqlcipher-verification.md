# گواهی D-10 — راستی‌آزمایی پکیج SQLCipher و رفتار کلید (Module 1)

**تاریخ:** 2026-12-13
**دامنه:** Module 1 (Core foundations) — گیت D-10 رجیستر UX-06 §6
**وضعیت:** گزارش شواهد فنی. هیچ مجوزی نمی‌دهد؛ هیچ تصمیم جدیدی ثبت نمی‌کند؛ هیچ وضعیت تأییدی را تغییر نمی‌دهد. رمزنگاری دیتابیس مطابق D-109/D-112 **اختیاری و پیش‌فرض خاموش** باقی می‌ماند و در این کار فعال نشده است.

## 1. مرجع و معیار خروج D-10

رجیستر UX-06 §6 (ردیف D-10): «انتخاب/راستی‌آزمایی پکیج SQLCipher، رفتار ایجاد/چرخش/عدم‌دسترس‌پذیری کلید (گیت پیاده‌سازی stages.md؛ D-109/D-112) — Blocks module 1/12 security work — معیار خروج: **Package verified and tested; key behavior documented**».

مراجع تصمیم: D-109/D-112 (رمزنگاری اختیاری، SQLCipher، کلید ۲۵۶-بیتی تصادفی فقط در فضای امن سیستم‌عامل)، `stages.md` گیت پیاده‌سازی، `skills/store-business-rules/references/security.md` (انتخاب پکیج فقط پس از بازبینی نگهداشت، مجوز، سازگاری Android و پشتیبانی واقعی SQLCipher)، و سند مسیر `docs/development/sqlcipher-and-backup-encryption-path.md`.

## 2. بازبینی پکیج‌ها (pub.dev — بازبینی‌شده در 2026-12-12)

| پکیج | نسخه بازبینی‌شده | یافته کلیدی | داوری فنی |
|---|---|---|---|
| `sqlcipher_flutter_libs` | `0.7.0+eol` (نشانه EOL)؛ آخرین نسخه عملیاتی `0.6.8` (≈۱۶ ماه پیش) | از `0.7.0` «این پکیج دیگر هیچ کاری نمی‌کند»؛ خط `0.6.x` مخصوص `package:sqlite3` نسخه 2.x است؛ مجوز Pixar/MIT/BSD-3-Clause-HP؛ پلتفرم‌ها شامل Android | برای خط وابستگی فعلی مخزن (`sqlite3: ^2.4.0`) مسیر بسته‌محور فقط `0.6.8` است که **منجمد/EOL** است؛ برای فعال‌سازی تولیدی قابل اتکای بلندمدت نیست |
| `sqlite3` (Dart) | `3.9.3` | در خط 3.x، پشتیبانی SQLCipher/SQLite3MultipleCiphers درونی شده (hook options) و پکیج‌های `*_flutter_libs` جدا منسوخ شده‌اند | مسیر ارتقای آینده: ارتقای `sqlite3`/`drift` به خط 3.x، پشتیبانی رمزنگاری درونی — نیازمند تغییر وابستگی‌ها و بازبینی مالک |
| `sqlite3_flutter_libs` | خط `0.5.x` فعلی در pubspec (`^0.5.24`) | نسخه `0.6.0+eol` نشانه EOL برای گذار به sqlite3 3.x | وضعیت فعلی کافی است؛ تغییر داده نشد |
| `flutter_secure_storage` | `11.2.0` (BSD-3) | «AES key cipher stores the key directly in Android KeyStore» + پشتیبانی بیومتریک اختیاری | واجد شرط «فضای امن سیستم‌عامل» در D-109/D-112 برای نگهداری کلید؛ **در این کار استفاده نشد** |

**نتیجه:** موتور اثبات‌شده این مخزن، SQLCipher **v4.20.0** بیلدشده از سورس رسمی (`sqlcipher/sqlcipher`) با هسته SQLite **3.54.1** است که `tool/build_sqlcipher_spike.sh` آن را می‌سازد و CI (workflow `dart-database.yml`) پیش از `flutter test` می‌سازد و با `ONISHOP_SQLCIPHER_LIB` به تست‌ها می‌دهد. انتخاب نهایی مسیر فعال‌سازی تولیدی (0.6.8 منجمد / ارتقا به sqlite3 3.x / بیلد از سورس برای Android مشابه `build_bundled_sqlite.sh`) یک **تصمیم پیاده‌سازی D-112** است که فقط با تأیید مالک در ماژول 12 ثبت می‌شود؛ این گزارش آن را پیش‌دستی نمی‌کند.

## 3. رفتار کلید — شواهد تست واقعی (`test/sqlcipher_spike_test.dart`)

چهار تست spike روی موتور واقعی SQLCipher اجرا می‌شوند (سه مورد اول در این کار توسعه یافت؛ تست اصلی حفظ شد):

| # | تست | رفتار اثبات‌شده |
|---|---|---|
| 1 | `SQLCipher spike: full schema, STRICT and key handling` (موجود — بدون تغییر) | ایجاد کلید روی فایل تازه (`PRAGMA key`)؛ اجرای کامل 0001..0020 + seedها روی فایل رمزنگاری‌شده؛ STRICT؛ بازگشایی با کلید درست؛ کلید غلط fail-closed؛ تریگرهای نگهبان فعال |
| 2 | `SQLCipher D-10: rekey rotation keeps data and kills the old key` (جدید) | **چرخش کلید**: `PRAGMA rekey` روی اتصال احرازشده فایل را مجدد رمزنگاری می‌کند؛ خواندن/نوشتن روی همان اتصال پس از rekey کار می‌کند؛ بازگشایی با کلید جدید داده را می‌خواند؛ **کلید قبلی پس از چرخش fail-closed رد می‌شود** |
| 3 | `SQLCipher D-10: a missing or empty key fails closed` (جدید) | **کلید ناموجود**: باز کردن فایل رمزنگاری‌شده بدون `PRAGMA key` در اولین خواندن fail-closed می‌شود و هیچ دیتابیس خالیِ بی‌صدا ساخته نمی‌شود؛ **کلید خالی** هم معتبر نیست — SQLCipher 4.20.0 آن را در همان `PRAGMA key` رد می‌کند («PRAGMA key requires a key of one or more characters») و تست هر دو رفتار را می‌پوشاند |
| 4 | `SQLCipher D-10: keyless files stay plaintext (opt-in only)` (جدید) | **پیش‌فرض خاموش**: فایلی که بدون کلید ساخته می‌شود یک دیتابیس SQLite معمولی و بدون کلید قابل خواندن می‌ماند — رمزنگاری فقط با تصمیم صریح کاربر فعال می‌شود |

**مرز تفسیر:** تست 2 فقط قابلیت موتور (`PRAGMA rekey`) را اثبات می‌کند؛ جریان تولیدی چرخش کلید طبق `sqlcipher-and-backup-encryption-path.md` §۲.۴ (re-encrypt کنترل‌شده با `sqlcipher_export` + اعتبارسنجی + تعویض اتمیک + نگهداری نسخه قبلی تا موفقیت) هنوز پیاده‌سازی نشده و به ماژول 12 تعلق دارد. کلیدهای داخل تست‌ها ساختگی و مخصوص spike هستند؛ کلید واقعی تولیدی باید تصادفی ۲۵۶-بیتی از CSPRNG سیستم و فقط در Android Keystore نگهداری شود.

## 4. اجرای واقعی تست‌ها

| اجرا | دستور واقعی | نتیجه واقعی |
|---|---|---|
| محلی (Dart SDK 3.14.3، بدون Flutter؛ بسته مستقل با همان وابستگی‌های pubspec و موتور SQLCipher 4.20.0 بیلدشده از سورس با `tool/build_sqlcipher_spike.sh`) | `dart test test/sqlcipher_spike_test.dart` با `ONISHOP_SQLCIPHER_LIB=/tmp/sqlcipher-build/libsqlcipher.so` | **4/4 پاس** |
| محلی — کل مجموعه Module 1 | `dart test test/core_value_objects_test.dart test/sqlcipher_spike_test.dart test/transactions_backup_test.dart` | **34/34 پاس** (12 + 4 + 18) |
| CI (مرجع الزامی) | workflow `dart-database.yml`: بیلد SQLCipher → `flutter test` روی PR | در این PR اجرا می‌شود؛ نتیجه با لینک run در توضیحات PR ثبت می‌شود |

`flutter analyze`، `flutter test` یکپارچه و مسیر شبیه‌ساز Android در محیط محلی اجرا نشدند (Flutter/Android SDK موجود نیست) — پوشش آن‌ها فقط در CI است و در گزارش تحویل به‌عنوان «اجرانشده محلی» ثبت شده است.

## 5. آنچه عمداً انجام نشد

- فعال‌سازی هر نوع رمزنگاری در schema یا اپ (D-112: پیش‌فرض خاموش؛ نیازمند تصمیم و UI مالک).
- افزودن هر پکیج جدید به pubspec (انتخاب پکیج فعال‌سازی به ماژول 12 و تأیید مالک).
- پیاده‌سازی مسیر تولیدی مدیریت کلید (`flutter_secure_storage`/Keystore) یا جریان تولیدی چرخش.
- هر تغییر در workflows، decisions.md، رجیستر یا Screen Inventory.

هر گواهی در این سند فقط پوشش «سازگاری فنی» است؛ ادعای امنیت عملیاتی منوط به پیاده‌سازی کامل مسیر D-112 و تست روی دستگاه واقعی است.
