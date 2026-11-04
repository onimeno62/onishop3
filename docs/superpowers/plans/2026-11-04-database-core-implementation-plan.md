> **Scope amendment (2026-11-04, owner clarification):** This original cross-layer plan is superseded for execution by `database/IMPLEMENTATION_PLAN.md`. In this workstream, implement only SQLite schema, SQL migrations, reference seeds, database constraints/views, and database tests. The z.ai agent owns all Dart/Flutter application code and database integration. Do not execute the Dart/Flutter tasks below in this branch.

# برنامه اجرایی هسته دیتابیس SQLite — Stage 1

> **برای مجریان عامل‌محور:** زیرمهارت الزامی برای اجرا: از `superpowers:subagent-driven-development` (پیشنهادی) یا `superpowers:executing-plans` استفاده کنید. گام‌ها با چک‌باکس `- [ ]` برای پیگیری نوشته شده‌اند.

**Goal:** ایجاد هسته پایدار و آزمون‌پذیر SQLite برای نسخه اول فروشگاه، شامل schema رابطه‌ای، migration نسخه‌دار، seedهای پایه و آزمون قیود و تراکنش‌ها؛ بدون ساخت UI یا فعال‌سازی قابلیت‌های خارج از Stage 1.

**Architecture:** دیتابیس به‌صورت یک بسته Pure Dart و مستقل از Flutter آغاز می‌شود تا schema و منطق تراکنش‌ها در SQLite واقعی آزمون‌پذیر باشند. Drift لایه دسترسی نوع‌دار و migrationها را مدیریت می‌کند؛ قیدهای رابطه‌ای در SQLite و قواعد چندردیفی در مرز تراکنش اعمال می‌شوند. ریشه‌های `documents` و `document_lines` از `business_events` جدا می‌مانند؛ دفتر موجودی، منشأ FIFO و ارزش‌گذاری WAC نیز سه مسئولیت مستقل خواهند بود.

**Tech Stack:** Dart؛ SQLite؛ Drift و کد تولیدشده آن پس از بررسی سازگاری؛ بسته‌های آزمون Dart؛ SQLite in-memory/native برای آزمون migration و constraint. انتخاب SQLCipher، رمزنگاری backup و هر dependency پلتفرمی در این برنامه نهایی نمی‌شود.

**Spec:** `docs/superpowers/specs/2026-11-04-database-core-design.md`

## Global Constraints

- فقط Stage 1 و حالت تک‌کاربره، تک‌شعبه و آفلاین پیاده‌سازی شود.
- رکوردهای دامنه شناسه UUID و زمان‌های سیستمی UTC مستقل از تاریخ سند دارند؛ داده‌های master دارای created/updated و version هستند و فقط در موارد مجاز archive می‌شوند.
- مبلغ در پایگاه داده INTEGER ریال است؛ REAL/FLOAT برای مبلغ و محاسبات پولی ممنوع است.
- مقدار کالا INTEGER مقیاس‌شده با دقت تعریف‌شده برای کالا/واحد است؛ گردکردن پنهان ممنوع است.
- تاریخ کسب‌وکاری به‌صورت اجزای date-only شمسی و زمان رخداد سیستمی جداگانه به UTC epoch microseconds ذخیره شود.
- موجودی از مجموع حرکت‌های قطعی به دست می‌آید؛ موجودی منفی در Stage 1 غیرفعال است.
- میانگین موزون (WAC) در یک pool مشترک کل فروشگاه و تمام انبارها محاسبه می‌شود.
- FIFO فقط منشأ مقداری کالا و مقدار واجد شرایط برگشت خرید را ردیابی می‌کند؛ FIFO مبنای ارزش‌گذاری یا COGS نیست.
- سند قطعی، رویداد، حرکت موجودی، پرداخت قطعی و journal posted حذف یا درجا بازنویسی نمی‌شوند؛ اصلاح با رویداد/سند معکوس یا اصلاحی مرتبط انجام می‌شود.
- نهایی‌سازی سند و تمام اثرهای موجودی، تسویه، حساب شخص و دفترکل در یک تراکنش اتمیک انجام می‌شود.
- تمام روابط فروشگاه‌محور باید FK مرکب `(store_id,id)` داشته باشند؛ ارجاع polymorphic از نوع `source_type/source_id` مجاز نیست.
- journal قطعی باید متوازن باشد و بدون mapping معتبر و نسخه‌دار قابل ثبت نیست.
- پیش‌نویس و پیش‌فاکتور هیچ اثر موجودی، مالی، حساب شخص یا دفترکل ندارند.
- حساب نگهداری وجه (`financial_accounts`) از سرفصل دفترکل (`ledger_accounts`) جدا است.
- هیچ قابلیت Stage 2/3، همگام‌سازی، چندکاربره، چندشعبه‌ای یا فعال‌سازی موجودی منفی وارد این تحویل نشود.
- انتخاب Drift/SQLCipher و پارامترهای امنیتی فقط با شواهد سازگاری و آزمون فنی انجام شود؛ SQLCipher در این تحویل فعال نمی‌شود.

## Review Focus

1. ارجاع بین دو فروشگاه یا رکورد والد ناموجود: آزمون FK مرکب و `PRAGMA foreign_key_check` باید عملیات را رد کند.
2. مبلغ/مقدار خارج از محدوده یا با precision بیش از حد: آزمون overflow، تبدیل واحد غیرقابل‌تقسیم و مرزهای integer باید خطای صریح بدهد، نه مقدار مخدوش.
3. تاریخ شمسی نامعتبر یا تاریخ ناقص: آزمون روز نامعتبر، کبیسه، و اجزای NULL ناقص باید رد شود.
4. retry، ثبت هم‌زمان یا شکست میان مراحل posting: آزمون idempotency و rollback باید از اثر تکراری یا تراکنش نیمه‌کاره جلوگیری کند.
5. اختلاط FIFO با WAC یا برگشت بیش از مقدار اصلی: آزمون منشأ مقدار و ارزش‌گذاری باید جداگانه اثبات کند که COGS از WAC می‌آید و سقف برگشت رعایت می‌شود.

---

## دروازه تصمیم‌های مالک پیش از اجرای بخش‌های وابسته

طراحی کلان تأیید شده است، اما تأیید طراحی به معنی بسته‌شدن همه تصمیم‌های باز سند نیست. قبل از اجرای Taskهای وابسته، موارد زیر باید در دفتر تصمیمات تعیین تکلیف شوند:

- **OPEN-01:** ترتیب قطعی رخدادهای WAC در یک تاریخ مؤثر؛ پیشنهاد فعلی تاریخ مؤثر، sequence نهایی‌سازی پایدار، سپس شناسه است.
- **OPEN-02:** الگوریتم خرید با تاریخ گذشته، preview، نقطه شروع replay و ثبت اختلاف با اسناد/دفترکل قطعی.
- **OPEN-03:** فرمول دقیق ارزش برگشت خرید از موجودی مخلوط با لحاظ هزینه حمل، تخفیف و مالیات؛ مقدار مجاز برگشت همچنان با FIFO provenance محدود می‌شود.
- **OPEN-04:** مبنای ارزش‌گذاری و حساب مقابل تعدیل مثبت موجودی.
- **OPEN-05:** سقف precision و bounds عددی قابل اثبات برای SQLite و Dart و مسیر آینده Web؛ شش رقم اعشار مصوب نیست.
- **OPEN-06:** دامنه Stage 1 برای واگذاری/ظهرنویسی چک؛ Stage 1 مدیریت چک دارد اما دامنه گردش‌کار endorsement با اسناد قبلی تعارض دارد.
- **OPEN-07:** کدینگ پایه حساب‌ها و mapping نسخه‌دار تمام رویدادهای Stage 1.
- **OPEN-08:** حداقل قرارداد ثبت و تسویه دستی تراکنش کارت‌خوان در Stage 1.
- **OPEN-09:** سیاست reset شماره اسناد؛ شماره نهایی و باطل‌شده در هر حالت هرگز دوباره استفاده نمی‌شود.
- **OPEN-10 در این برنامه مسدودکننده نیست:** تخصیص پیش‌فرض بدهی‌ها به قدیمی‌ترین مورد و امکان انتخاب دستی، در مرجع قواعد دفترکل تأیید شده است؛ اگر دامنه‌ای خارج از آن قاعده باشد، جداگانه سؤال شود.

تا زمان تصمیم مالک، می‌توان زیرساخت عمومی و schema مستقل از این قواعد را آماده کرد؛ اما نباید برای موارد باز، seed حسابداری یا رفتار مالی فرضی تولید کرد. Taskهای WAC replay، ارزش برگشت خرید، تعدیل مثبت، endorsement و seed نهایی mapping تا بسته‌شدن تصمیم مربوطه متوقف می‌مانند.

## نقشه فایل‌ها

- Create: `pubspec.yaml` — بسته Pure Dart و dependencyهای pin‌شده.
- Create: `analysis_options.yaml` — قواعد تحلیل ایستا.
- Create: `lib/core/database/app_database.dart` — اتصال Drift، schemaVersion و نقطه دسترسی دیتابیس.
- Create: `lib/core/database/tables/` — تعریف جدول‌ها به تفکیک store/catalog/documents/inventory/payments/accounting/audit.
- Create: `lib/core/database/migrations.dart` — migrationهای افزایشی و اجرای trigger/indexهای سفارشی.
- Create: `drift_schemas/1.json` و snapshotهای بعدی — snapshot نسخه‌های schema برای آزمون migration.
- Create: `lib/core/database/transaction_runner.dart` — helper تراکنش اتمیک و مرز خطا/rollback.
- Create: `lib/core/database/seeds/` — seedهای مرجع و bootstrap؛ mapping حسابداری فقط پس از OPEN-07.
- Create: `test/database/schema_constraints_test.dart` — FK، CHECK، UNIQUE، index و immutability.
- Create: `test/database/migration_test.dart` — ایجاد DB خالی، ارتقا از نسخه قبلی و حفظ داده.
- Create: `test/database/transaction_runner_test.dart` — commit/rollback و idempotency پایه.
- Create: `test/database/inventory_provenance_test.dart` — FIFO origin و سقف برگشت مقداری.
- Create: `test/database/wac_ledger_test.dart` — دفتر رخداد ارزش‌گذاری و invariantهای WAC پس از تصمیم‌های OPEN-01..03.
- Create: `test/database/accounting_ledger_test.dart` — توازن و immutability دفترکل پس از OPEN-07.
- Create: `test/database/payment_accounts_test.dart` — تفکیک ابزار پرداخت، حساب نگهداری وجه و allocation.
- Create: `test/fixtures/` — داده‌های کوچک و قطعی برای سناریوهای آزمون.
- Modify: `.gitignore` — خروجی‌های Dart/Drift و فایل‌های محلی؛ هیچ DB واقعی یا secret وارد Git نشود.

---

### Task 1: ایجاد بسته Pure Dart و تثبیت ابزار آزمون

**Files:**
- Create: `pubspec.yaml`
- Create: `analysis_options.yaml`
- Create: `lib/core/database/app_database.dart`
- Test: `test/database/package_smoke_test.dart`

**Interfaces:**
- Produces: بسته قابل آزمون Dart؛ `AppDatabase` به‌عنوان نقطه ساخت دیتابیس، بدون import از Flutter.
- Consumes: هیچ ماژول دامنه‌ای؛ این task زیرساخت آزمون‌های بعدی است.

- [ ] **Step 1: ابتدا تست smoke را بنویس** — `package_smoke_test.dart` باید بتواند دیتابیس in-memory بسازد، `PRAGMA foreign_keys` را فعال بودنش تأیید کند و اتصال را ببندد.
- [ ] **Step 2: تست را اجرا کن و شکست اولیه را ثبت کن** — `dart test test/database/package_smoke_test.dart`؛ انتظار: FAIL چون بسته و AppDatabase هنوز وجود ندارند.
- [ ] **Step 3: بسته Pure Dart و dependencyها را بساز** — نسخه‌های پایدار سازگار Dart/Drift را در زمان اجرا بررسی و دقیق pin کن؛ `pubspec.lock` را commit کن. نسخه یا بسته SQLCipher را در این task اضافه نکن.
- [ ] **Step 4: حداقل AppDatabase را پیاده کن** — constructor تست‌پذیر با executor تزریق‌پذیر، schemaVersion اولیه و foreign keys فعال در هر اتصال.
- [ ] **Step 5: تست را دوباره اجرا کن** — همان دستور باید PASS شود؛ سپس `dart analyze` و `dart format --output=none --set-exit-if-changed .` باید بدون خطا باشند.
- [ ] **Step 6: Commit** — `chore: bootstrap pure dart database package`.

### Task 2: قراردادهای نوع داده و جداول پایه فروشگاه

**Files:**
- Create: `lib/core/database/tables/store_tables.dart`
- Create: `lib/core/database/tables/catalog_tables.dart`
- Create: `test/database/schema_constraints_test.dart`
- Modify: `lib/core/database/app_database.dart`

**Interfaces:**
- Produces: `stores`, `warehouses`, `products`, `categories`, `brands`, `units`, `product_unit_conversions`, `product_barcodes`, `product_prices` و تنظیمات/ماژول‌های فروشگاه.
- قرارداد ستون‌ها: UUID به TEXT؛ مبلغ‌ها INTEGER *_rial؛ مقدارها INTEGER *_qty؛ تاریخ شمسی به اجزای عددی؛ زمان UTC به INTEGER.

- [ ] **Step 1: تست‌های شکست‌خورده بنویس** — `rejectsCrossStoreForeignKeys`, `rejectsDuplicateBarcodeWithinStore`, `rejectsInvalidMoneyAndQuantitySigns`, `rejectsIncompleteJalaliDate`, `rejectsNonIntegralUnitConversion`.
- [ ] **Step 2: تست‌ها را اجرا کن** — `dart test test/database/schema_constraints_test.dart`؛ انتظار FAIL برای جدول‌ها و constraintهای تعریف‌نشده.
- [ ] **Step 3: جدول‌های پایه را تعریف کن** — همه روابط فروشگاه‌محور با UNIQUE(store_id,id) و FK مرکب؛ جداول global مرجع فقط برای داده واقعاً مشترک. precision محصول/واحد ذخیره شود ولی سقف نهایی تا OPEN-05 hard-code نشود.
- [ ] **Step 4: constraintها و indexها را اضافه کن** — CHECKهای محلی، uniqueهای scoped، indexهای lookup و triggerهای لازم؛ اعتبار تقویمی کامل در value object/domain بعدی enforce می‌شود و DB فقط اجزای ناقص/محدوده نامعتبر را رد می‌کند.
- [ ] **Step 5: تست‌ها و PRAGMAها را اجرا کن** — تمام تست‌های Task 2 باید PASS؛ `PRAGMA foreign_key_check` باید صفر ردیف برگرداند.
- [ ] **Step 6: Commit** — `feat(db): add store and catalog schema`.

### Task 3: اسناد، ردیف‌ها، رخدادهای کسب‌وکار و audit

**Files:**
- Create: `lib/core/database/tables/document_tables.dart`
- Create: `lib/core/database/tables/event_tables.dart`
- Create: `lib/core/database/tables/audit_tables.dart` — audit و attachment metadata با لینک‌های FK صریح.
- Modify: `lib/core/database/app_database.dart`
- Test: `test/database/document_event_constraints_test.dart`

**Interfaces:**
- Produces: ریشه‌های `documents`, `document_lines`, `business_events`، جزئیات نوعی اسناد، شماره‌گذاری، تاریخچه اصلاح و audit.
- `business_events.document_id` به سند مربوط با FK واقعی متصل می‌شود؛ سند و event دو ریشه مستقل با رابطه صریح‌اند.
- هر جدول effect در taskهای بعدی فقط به business_event و document_line از طریق FK واقعی ارجاع می‌دهد.

- [ ] **Step 1: تست‌های شکست‌خورده بنویس** — `draftHasNoPostingEventOrFinalNumber`, `rejectsDuplicateIdempotencyKey`, `rejectsCrossStoreDocumentLine`, `postedDocumentCannotBeDeletedOrMutated`, `voidedNumberIsNeverReused`.
- [ ] **Step 2: تست را اجرا کن** — `dart test test/database/document_event_constraints_test.dart`؛ انتظار FAIL پیش از schema.
- [ ] **Step 3: ریشه‌ها و subtypeها را تعریف کن** — اسناد فروش، خرید، برگشت، انتقال و هزینه نقدی حداقلی به documents متصل شوند؛ همه خطوط عملیاتی از document_lines عبور کنند؛ جدول موازی sales_lines/purchase_lines منبع دوم ردیف نشود.
- [ ] **Step 4: event lifecycle و audit را enforce کن** — idempotency key scoped، event sequence، effective Jalali date، recorded UTC timestamp، reversal link و version/checksum؛ draft/proforma بدون اثر.
- [ ] **Step 5: تست و FK check را اجرا کن** — تمام تست‌های Task 3 PASS و هیچ polymorphic source reference بدون FK در این بخش باقی نماند.
- [ ] **Step 6: Commit** — `feat(db): add document and business event roots`.

### Task 4: دفتر حرکت موجودی و منشأ مقداری FIFO

**Files:**
- Create: `lib/core/database/tables/inventory_tables.dart`
- Create: `test/database/inventory_provenance_test.dart`
- Modify: `lib/core/database/app_database.dart`

**Interfaces:**
- Produces: `stock_movements`, `inventory_origin_layers`, `inventory_origin_allocations`، انتقال و تعدیل موجودی.
- API دامنه بعدی باید بتواند مقدار باقی‌مانده یک purchase line را از receipt/allocations/reversals بازسازی کند؛ cache مانده فقط مشتق‌شده است.

- [ ] **Step 1: تست‌های شکست‌خورده بنویس** — `onHandIsSumOfPostedMovements`, `fifoConsumesOldestEligibleOriginFirst`, `transferPreservesOriginAcrossWarehouses`, `supplierReturnCannotExceedRemainingPurchaseOrigin`, `salesReturnCannotExceedOriginalSoldQuantity`, `openingStockIsNotSupplierReturnable`.
- [ ] **Step 2: تست را اجرا کن** — `dart test test/database/inventory_provenance_test.dart`؛ انتظار FAIL پیش از پیاده‌سازی.
- [ ] **Step 3: دفتر حرکت و origin را تعریف کن** — همه stock effects به business_event و document_line واقعی FK داشته باشند؛ opening/positive adjustment originهای غیرقابل‌برگشت به تأمین‌کننده بسازند مگر purchase source معتبر وجود داشته باشد.
- [ ] **Step 4: allocation و انتقال را enforce کن** — FIFO بر اساس کلید مرتب‌سازی مصوب پس از OPEN-01؛ انتقال، تخصیص منشأ را حفظ کند؛ برگشت فروش allocation اصلی را restore کند.
- [ ] **Step 5: تست‌ها را اجرا کن** — همه invariantهای مقداری PASS؛ هیچ ستون cost از origin layer در محاسبه COGS استفاده نشود.
- [ ] **Step 6: Commit** — `feat(db): add stock ledger and fifo provenance`.

### Task 5: دفتر رخداد بهای تمام‌شده WAC

**Files:**
- Create: `lib/core/database/tables/stock_cost_tables.dart`
- Create: `test/database/wac_ledger_test.dart`
- Modify: `lib/core/database/app_database.dart`

**Interfaces:**
- Produces: `stock_cost_pools`, `stock_cost_events`, `stock_cost_snapshots`؛ یک pool فعال مشترک برای کل فروشگاه در Stage 1.
- هر فروش قطعی costAtSale را روی ردیف اصلی snapshot می‌کند؛ replay مجاز به تغییر in-place آن یا journal posted نیست.

- [ ] **Step 1: تست‌های شکست‌خورده WAC بنویس** — `storeHasSingleSharedCostPool`, `purchaseReceiptUpdatesWeightedAverageExactly`, `saleUsesCurrentWeightedAverage`, `salesReturnRestoresOriginalCostAtSale`, `replayDoesNotRewritePostedSaleCostOrJournal`, `backdatedPurchaseRequiresPreviewAndControlledAdjustment`.
- [ ] **Step 2: تست را اجرا کن** — `dart test test/database/wac_ledger_test.dart`؛ انتظار FAIL.
- [ ] **Step 3: جدول‌های WAC را بساز** — exact numerator/denominator یا representation صحیح معادل؛ quantity/value deltas، effective date، recorded UTC، sequence، algorithm version، source event و reversal link.
- [ ] **Step 4: الگوریتم ترتیب/replay را فقط پس از OPEN-01 و OPEN-02 پیاده کن** — تا پیش از آن، schema و ثبت eventهای غیرمبهم آماده می‌شود اما posting backdated یا replay مالی فعال نمی‌شود.
- [ ] **Step 5: ارزش برگشت خرید را فقط پس از OPEN-03 ببند** — هیچ fallback به FIFO layer cost مجاز نیست.
- [ ] **Step 6: تست‌ها را اجرا کن** — تمام مثال‌های مرجع WAC، برگشت فروش و replay PASS؛ costAtSale و posted journal تاریخی immutable باقی بمانند.
- [ ] **Step 7: Commit** — `feat(db): add weighted average cost event ledger`.

### Task 6: حساب‌ها، پرداخت‌ها، تخصیص و دفترکل دوطرفه

**Files:**
- Create: `lib/core/database/tables/person_tables.dart`
- Create: `lib/core/database/tables/payment_tables.dart`
- Create: `lib/core/database/tables/accounting_tables.dart`
- Create: `lib/core/database/tables/person_tables.dart`
- Create: `test/database/payment_accounts_test.dart`
- Create: `test/database/accounting_ledger_test.dart`
- Modify: `lib/core/database/app_database.dart`

**Interfaces:**
- Produces: `payments`, `payment_components`, `payment_allocations`, `payment_settlement_events`, `financial_accounts`, `ledger_accounts`, `account_mappings`, `journal_entries`, `journal_lines`, `financial_periods` و حساب اشخاص.
- `financial_accounts` محل نگهداری وجه است؛ `ledger_accounts` سرفصل حسابداری است. هیچ‌کدام جایگزین دیگری نیست.
- هر journal به business_event، period و mapping version با FK واقعی وصل می‌شود.

- [ ] **Step 1: تست‌های شکست‌خورده پرداخت را بنویس** — `cardReceiptPostsToClearingNotCashbox`, `chequeReceiptUsesReceivableInstrument`, `allocationCannotExceedComponentAmount`, `overpaymentIsNotRevenue`, `bouncedChequeReopensCustomerDebtWithoutReversingSale`.
- [ ] **Step 2: تست‌های شکست‌خورده دفترکل را بنویس** — `postedJournalMustBalance`, `postedJournalIsImmutable`, `missingAccountMappingRejectsFinalization`, `closedPeriodRejectsNormalPosting`, `reopenRequiresReasonAndAudit`.
- [ ] **Step 3: هر دو گروه تست را اجرا کن** — انتظار FAIL تا پیش از تعریف schema و transaction constraints.
- [ ] **Step 4: جداول و FKها را تعریف کن** — split payment، allocation، settlement events، cheque lifecycle و person subledger؛ کارت‌خوان ابتدا clearing، چک دریافتنی دارایی مستقل، اضافه‌پرداخت مطابق D-110.
- [ ] **Step 5: journal و period constraints را اضافه کن** — debit/credit مثبت و متقابل، توازن پیش از posted، immutability پس از posted، versioned mapping و کنترل دوره.
- [ ] **Step 6: seed کدینگ و mapping را فقط پس از OPEN-07 اضافه کن** — اگر تصمیم حسابداری هنوز باز است، migration می‌تواند schema خالی این جداول را بسازد اما هیچ mapping ساختگی seed نشود.
- [ ] **Step 7: endorsement و card settlement را فقط پس از OPEN-06 و OPEN-08 تکمیل کن** — قابلیت خارج از تصمیم مصوب وارد Stage 1 نشود.
- [ ] **Step 8: تست‌ها را اجرا کن** — تمام سناریوهای پرداخت و دفترکل PASS؛ journalهای نهایی متوازن و immutable باشند.
- [ ] **Step 9: Commit** — `feat(db): add payment and double entry ledgers`.

### Task 7: هزینه نقدی حداقلی، شماره‌گذاری، seed و bootstrap

**Files:**
- Create: `lib/core/database/seeds/reference_seeds.dart`
- Create: `lib/core/database/seeds/bootstrap_store.dart`
- Create: `test/database/bootstrap_seed_test.dart`
- Modify: `lib/core/database/tables/document_tables.dart`
- Modify: `lib/core/database/migrations.dart`

**Interfaces:**
- Produces: bootstrap یک store، انبار پیش‌فرض، واحدهای مرجع، مشتری نقدی سیستمی، تنظیمات پایه و sequenceهای سند.
- Stage 1 فقط هزینه ساده، قطعی و پرداخت‌شده از صندوق انتخاب‌شده را seed/پشتیبانی می‌کند؛ ماژول کامل هزینه‌ها Stage 2 است.

- [ ] **Step 1: تست‌های شکست‌خورده بنویس** — `bootstrapIsIdempotent`, `createsOneDefaultWarehouse`, `cashCustomerHasNoPersonAccount`, `numberingNeverReusesVoidedNumber`, `cashExpenseRequiresSufficientCashAndBalancedPosting`.
- [ ] **Step 2: تست را اجرا کن** — انتظار FAIL پیش از bootstrap و seed.
- [ ] **Step 3: seedهای مرجع را بساز** — شناسه‌های ثابت/قابل‌بازتولید برای seedهای global؛ bootstrap فروشگاه با UUID تولیدشده و transaction واحد.
- [ ] **Step 4: شماره‌گذاری را پیاده کن** — allocation اتمیک و عدم استفاده مجدد؛ reset فقط پس از OPEN-09 و با حفظ یکتایی تاریخی.
- [ ] **Step 5: هزینه نقدی حداقلی را به posting مشترک وصل کن** — از مسیر موازی cashbox-only استفاده نشود؛ مانده نقدی ناکافی باید عملیات را رد کند.
- [ ] **Step 6: تست‌ها را اجرا کن** — bootstrap دوباره‌اجراپذیر، بدون duplicate و هزینه با journal متوازن.
- [ ] **Step 7: Commit** — `feat(db): add stage one bootstrap and cash expense`.

### Task 8: migration نسخه‌دار، آزمون ارتقا و ایمنی بازیابی

**Files:**
- Modify: `lib/core/database/migrations.dart`
- Create: `drift_schemas/1.json` و snapshotهای بعدی
- Create: `test/database/migration_test.dart`

**Interfaces:**
- Produces: migration افزایشی immutable، schema snapshot و آزمون ارتقای نسخه قبلی.
- Migrationهای اجراشده هرگز ویرایش یا حذف نمی‌شوند؛ اصلاح schema با migration جدید است.

- [ ] **Step 1: تست migration را بنویس** — `createsFreshDatabaseAtLatestVersion`, `failedMigrationRollsBackCompletely`, `foreignKeyCheckIsCleanAfterUpgrade`. چون هنوز نسخه اجرایی قبلی در مخزن وجود ندارد، ارتقای v1 به v2 در نخستین تغییر بعدی schema با fixture نسخه v1 اضافه می‌شود؛ در این مرحله ادعای مهاجرت از نسخه قدیمی موجود نکن.
- [ ] **Step 2: تست را اجرا کن** — انتظار FAIL تا snapshot و migration وجود ندارند.
- [ ] **Step 3: migration افزایشی را پیاده کن** — schemaVersion، beforeOpen checks، index/trigger سفارشی و migration transaction؛ هیچ migration قدیمی بازنویسی نشود.
- [ ] **Step 4: fixture نسخه 1 را تثبیت کن** — دیتابیس v1 با داده نمونه و مبالغ/تاریخ‌های شمسی به‌عنوان مبنای آزمون migrationهای بعدی ذخیره شود؛ آزمون ارتقای واقعی نسخه‌ای در اولین migration افزایشی بعدی اضافه خواهد شد.
- [ ] **Step 5: rollback و FK validation را تست کن** — شکست عمدی وسط migration نباید DB نیمه‌ارتقایافته باقی بگذارد.
- [ ] **Step 6: آزمون‌های Drift schema verifier را اجرا کن** — اختلاف snapshot و schema باید fail شود.
- [ ] **Step 7: Commit** — `feat(db): add versioned sqlite migrations`.

### Task 9: مرز تراکنش، idempotency و آزمون یکپارچگی

**Files:**
- Create: `lib/core/database/transaction_runner.dart`
- Create: `test/database/transaction_runner_test.dart`
- Create: `test/database/integration_posting_test.dart`

**Interfaces:**
- Produces: `Future<T> runAtomic<T>(Future<T> Function() action)` یا API معادل Drift با rollback تضمین‌شده؛ خطا بدون بلعیدن به فراخواننده برمی‌گردد.
- تمام سرویس‌های posting آینده باید از یک transaction واحد و یک idempotency key برای فرمان نهایی‌سازی استفاده کنند.

- [ ] **Step 1: تست‌های شکست‌خورده بنویس** — `commitsAllWritesOnSuccess`, `rollsBackAllWritesOnFailure`, `sameIdempotencyKeyDoesNotDuplicateEffects`, `sameKeyWithDifferentPayloadFailsAsConflict`, `concurrentFinalizationCannotOversellStock`.
- [ ] **Step 2: تست‌ها را اجرا کن** — انتظار FAIL تا helper و constraints پیاده شوند.
- [ ] **Step 3: transaction runner را پیاده کن** — action در transaction واقعی Drift اجرا شود؛ nested transaction فقط طبق semantics مستند Drift مجاز باشد.
- [ ] **Step 4: سناریوی یکپارچه فروش را بساز** — سند، event، stock movement، origin allocation، WAC event، payment/receivable و journal در یک transaction ثبت شوند؛ تزریق failure در هر مرحله باید کل عملیات را rollback کند.
- [ ] **Step 5: سناریوهای خرید/برگشت/انتقال را اضافه کن** — هر سناریو invariantهای مقدار، ارزش، تسویه و journal را با هم کنترل کند؛ مسیرهای باز OPEN تا تصمیم مالک غیرفعال بمانند.
- [ ] **Step 6: آزمون رقابت را اجرا کن** — دو finalize هم‌زمان برای آخرین موجودی نباید هر دو موفق شوند؛ SQLite locking/busy policy با رفتار واقعی تست شود.
- [ ] **Step 7: Commit** — `test(db): verify atomic posting and idempotency`.

### Task 10: بازبینی نهایی، کیفیت و مستندات توسعه

**Files:**
- Modify: `README.md`
- Modify: `docs/architecture/README.md`
- Create: `docs/architecture/sqlite-database-operations.md`
- Modify: `docs/superpowers/specs/2026-11-04-database-core-design.md` فقط برای ارجاع وضعیت اجرا؛ متن مصوب طراحی بدون تأیید مالک تغییر نکند.

- [ ] **Step 1: کل مجموعه را اجرا کن** — `dart format --output=none --set-exit-if-changed .`
- [ ] **Step 2: تحلیل ایستا را اجرا کن** — `dart analyze`؛ انتظار: بدون error و warning جدید.
- [ ] **Step 3: همه تست‌ها را اجرا کن** — `dart test`؛ انتظار: PASS.
- [ ] **Step 4: migration و integrity را روی SQLite واقعی اجرا کن** — `PRAGMA integrity_check` باید `ok` و `PRAGMA foreign_key_check` باید خالی باشد.
- [ ] **Step 5: مرور امنیت و صحت انجام بده** — جست‌وجوی REAL/FLOAT در ستون‌های پول، FKهای تک‌ستونی store-scoped، source_type/source_id، cascade روی تاریخچه قطعی، و هر استفاده FIFO برای valuation؛ همه موارد ممنوع باید صفر باشند یا با استثنای مستند و تأیید مالک تعیین تکلیف شوند.
- [ ] **Step 6: گزارش محدودیت محیط را ثبت کن** — اگر Flutter/Android SDK یا ابزار اجرای تست در محیط موجود نیست، تست اجراشده ادعا نشود؛ خروجی قابل‌تکرار و تست‌های اجرا‌نشده صریحاً فهرست شوند.
- [ ] **Step 7: Commit** — `docs(db): document sqlite core verification`.

## معیار خروج

این برنامه زمانی تکمیل است که:
- migration از DB خالی و نسخه قبلی با حفظ داده اجرا شود.
- تمام FKهای فروشگاه‌محور مرکب و تمام FKها قابل‌اعتبارسنجی باشند.
- مبلغ‌ها integer Rial و مقدارها integer-scaled باشند؛ هیچ float یا rounding پنهان وجود نداشته باشد.
- اسناد، رخدادها، موجودی، منشأ FIFO، WAC، پرداخت و دفترکل ریشه‌های مستقل و روابط صریح داشته باشند.
- نهایی‌سازی و reversal اتمیک و idempotent باشند.
- موجودی منفی در Stage 1 ناممکن باشد.
- برگشت خرید و فروش از سقف منشأ/فروش اصلی عبور نکنند.
- WAC ارزش‌گذاری را انجام دهد و FIFO فقط مقدار منشأ را تخصیص دهد.
- journalهای posted متوازن و immutable باشند.
- هیچ mapping حسابداری یا سیاست باز محصولی بدون تصمیم مالک seed/فعال نشده باشد.
- format، analyze، تمام تست‌ها، integrity_check و foreign_key_check با خروجی ثبت‌شده پاس شوند.

**خارج از این برنامه:** UI Flutter، اتصال دستگاه کارت‌خوان، SQLCipher و secure storage، رمزنگاری backup، Web/Windows packaging، sync، multi-user/branch، ماژول جامع هزینه‌ها و قابلیت‌های Stage 2/3.
