# راهنمای اجرای تست‌های دیتابیس (میزبان و Android)

## ۱. پیش‌نیازها

- Flutter **3.47.9** stable (همان نسخه CI)، Dart 3.13.x
- برای تست‌های موتور باندل‌شده: `gcc` و اتصال شبکه (دانلود amalgamation رسمی SQLite)
- برای تست SQLCipher spike: هدرهای OpenSSL (`libssl-dev`)
- برای اجرای محلی emulator: Android SDK + ابزار emulator + KVM (روی میزبان‌های بدون KVM، emulator بدون شتاب بسیار کند است — توصیه: اجرای emulator فقط در CI)

## ۲. چرخه دستوری رایج

```bash
flutter pub get

# گیت فرمت — فایل‌های generated مستثنا هستند (dart format exclude تحلیل‌گر را نمی‌پذیرد)
find lib test tool integration_test -name '*.dart' ! -path '*generated*' -print0 \
  | xargs -0 dart format --output=none --set-exit-if-changed

# بازتولید bundle از database/ (منبع حقیقت) و بررسی بدون diff
dart run tool/generate_migrations.dart
git diff --exit-code lib/core/database/generated/

flutter analyze

# موتور باندل‌شده + اسپایک SQLCipher برای تست‌های مربوط
tool/build_bundled_sqlite.sh build/sqlite-bundled
tool/build_sqlcipher_spike.sh build/sqlcipher-spike
export ONISHOP_BUNDLED_SQLITE=$PWD/build/sqlite-bundled/libsqlite3bundled.so
export ONISHOP_SQLCIPHER_LIB=$PWD/build/sqlcipher-spike/libsqlcipher.so

flutter test                # کل سویت Dart/Flutter
flutter test integration_test   # (بدون دستگاه: ورودی میزبان E2E)
```

نکته ترتیب: همیشه **اول format، بعد بازتولید bundle** — `dart run tool/generate_migrations.dart` خروجی کانونیکال خودش را می‌نویسد و فرمت‌کردن بعدیِ آن CI را قرمز می‌کند.

## ۳. تست‌های Android واقعی

### CI (منبع حقیقت)
- Job `dart-database.yml → dart-tests`: گیت format، همگامی bundle، analyze، بیلد موتور باندل‌شده و اسپایک SQLCipher، کل سویت + E2E میزبان.
- Job `dart-database.yml → android-database-tests`: emulator شتاب‌یافته با KVM (API 34، x86_64، target google_apis) و اجرای `flutter test integration_test` — همان سناریوهای E2E داخل فرایند اپ با موتور باندل‌شده per-ABI.
- Job `dart-database.yml → android-compile`: بیلد APK debug (شامل موتور باندل‌شده) و آرشیو artifact.
- Job `sqlite-database.yml → sqlite-schema-tests`: ۵۰ تست Python، benchmark smoke، اسکن ممنوعیت float برای پول.

### محلی با emulator (اختیاری)
```bash
# بعد از ساخت AVD و اتصال دستگاه
flutter test integration_test -d emulator-5554 --timeout 25m
```
خروجی موفق، نسخه SQLite زمان اجرا و «all database scenarios passed» را در لاگ چاپ می‌کند.

## ۴. نقشه تست‌ها

| فایل | پوشش |
|---|---|
| `test/migration_and_bootstrap_test.dart` | پروتکل migration، شمارش اشیا (۷۲/۸/۱۷۷/۲۹)، ارتقای جزئی، fail-closed، bootstrap، D-121/D-123 |
| `test/database_lifecycle_test.dart` | مسیرهای شکست چرخه عمر (PRAGMA/migration/beforeOpen) + اعتبارسنجی کامل تاریخچه |
| `test/transactions_backup_test.dart` | تراکنش use-case، idempotency، WAL هم‌زمانی، crash recovery، بکاپ/بازیابی |
| `test/bundled_sqlite_test.dart` | اثبات موتور باندل‌شده (STRICT، اسکیما، bootstrap) روی میزبان |
| `test/sqlcipher_spike_test.dart` | اسپایک سازگاری SQLCipher (بدون فعال‌سازی — D-112) |
| `test/database_e2e_host_test.dart` | E2E کامل روی میزبان (همان سناریوهای دستگاه) |
| `integration_test/database_e2e_test.dart` | E2E کامل داخل اپ روی Android emulator |
| `database/tests/` | ۵۰ تست Python: اسکیما، یکپارچگی، پشتیبان/بازیابی، هم‌زمانی، benchmark |
