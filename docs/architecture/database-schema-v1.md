# طراحی تفصیلی پایگاه داده — نسخه ۱


> **وضعیت و تقدم اسناد — 2026-11-06:** این سند بخشی از بسته طراحی تاریخی PR #2 است و به‌تنهایی مشخصات اجرایی جاری محسوب نمی‌شود. تصمیم‌های مالک در `docs/decisions/decisions.md`، به‌ویژه D-117 تا D-126، بر هر پیشنهاد یا «تصمیم باز» قدیمی در این سند مقدم‌اند. مبنای فعلی ساختار و قیود SQLite، migrationهای شماره‌گذاری‌شده `database/migrations/0001` تا `0020` و راهنمای `database/README.md` است. مواردی از این سند که با تصمیم‌های مصوب یا migrationهای فعلی ناسازگارند، صرفاً سابقه طراحی‌اند و نباید مبنای پیاده‌سازی قرار گیرند. به‌طور مشخص، گردش‌کار پایه واگذاری/ظهرنویسی چک دریافتی در Stage 1 طبق D-122 در دامنه است؛ پیشنهاد قدیمیِ خارج‌دانستن آن از Stage 1 منسوخ است. مسئولیت‌های محاسباتی و تراکنشی باقی‌مانده در مستندات تحویل دیتابیس ثبت شده‌اند.


- تاریخ: 2026-11-04
- وضعیت: **پیشنهاد فنی برای بازبینی و تأیید مالک محصول؛ هنوز مبنای تولید migration اجرایی نیست.**
- شاخه: `design/database-schema-v1`
- دامنه: مدل منطقی و قراردادهای SQLite برای Stage 1؛ جداول توسعه‌های Stage 2/3 فقط در حدی آمده‌اند که مانع طراحی بن‌بست‌دار شوند.
- مبنا: تصمیم‌های مصوب `docs/decisions/decisions.md`، طراحی محصول، مراحل توسعه، قواعد کسب‌وکار و معماری فنی موجود.

## 1. هدف و مرز این سند

سند معماری موجود موجودیت‌ها را شناسایی کرده بود، اما DDL، کلیدها، قیود، ایندکس‌ها و مرز تراکنش‌ها را نهایی نمی‌کرد. این سند آن خلأ را با یک طرح رابطه‌ای قابل تبدیل به Drift schema و migration پر می‌کند.

این سند:
- منبع حقیقت هر داده و روابط اصلی را تعیین می‌کند.
- فیلدهای لازم برای تاریخ شمسی، پول ریالی، مقدار مقیاس‌شده و منشأ عملیات را استاندارد می‌کند.
- قواعدی را مشخص می‌کند که باید در SQLite constraint، trigger یا تراکنش Application enforce شوند.
- طرح حسابداری، انبار، اسناد و پرداخت را طوری به هم متصل می‌کند که اثرهای یک عملیات قطعی جدا از هم commit نشوند.

این سند **هنوز**:
- migration یا کد Flutter/Drift تولید نمی‌کند.
- انتخاب نهایی بسته SQLCipher یا روش ذخیره کلید را انجام نمی‌دهد.
- حساب‌های قانونی/مالیاتی یا کدینگ اجباری یک صنف خاص را فرض نمی‌کند.
- موجودی منفی، چندکاربره، چندشعبه‌ای، همگام‌سازی یا گزارش‌گیری مالیاتی رسمی را در Stage 1 فعال نمی‌کند.

## 2. قواعد پایه و قرارداد نوع داده

### 2.1 شناسه و مالکیت

- شناسه همه رکوردهای دامنه: UUID به شکل TEXT، تولیدشده در برنامه.
- همه جداول دامنه‌ای فروشگاه‌محور دارای `store_id TEXT NOT NULL` هستند؛ جداول global seed مانند `units` و `industry_profiles` می‌توانند بدون آن باشند.
- برای جلوگیری از ارجاع بین فروشگاه‌ها، کلیدهای خارجی مرکب به‌کار می‌روند: والد دارای `UNIQUE(store_id,id)` و فرزند دارای `FOREIGN KEY(store_id,parent_id) REFERENCES parent(store_id,id)`.
- در نسخه اول یک فروشگاه فعال وجود دارد؛ وجود `store_id` از مهاجرت پرهزینه آینده جلوگیری می‌کند، نه اینکه چندفروشگاهی را در UI فعال کند.
- حذف فیزیکی فقط برای داده مرجع فاقد وابستگی و تاریخچه مجاز است. اسناد قطعی، ردیف‌های آن‌ها، حرکت موجودی، پرداخت ثبت‌شده و سند دفترکل حذف یا soft-delete نمی‌شوند.

### 2.2 پول و نرخ

- تمام مبالغ پولی: `INTEGER` و واحد ذخیره‌سازی **ریال**.
- تومان فقط واحد نمایش/ورودی قابل تنظیم است؛ تبدیل تومان به ریال در مرز UI و با کنترل overflow انجام می‌شود.
- نام ستون مبلغ باید واحد را روشن کند؛ قرارداد پیشنهادی پسوند `_rial` است، مانند `total_rial` و `debit_rial`.
- `REAL`، `DOUBLE` و محاسبات پولی floating point ممنوع‌اند.
- درصد/نرخ با زوج صحیح `numerator` و `denominator` یا integer-scaled به‌همراه precision مشخص نگهداری می‌شود؛ مقدار صفر/مخرج صفر نامعتبر است.
- جمع، ضرب و تخصیص در Domain با کنترل overflow انجام می‌شود. محدودیت عدد امن JavaScript نیز پیش از فعال‌سازی Web جداگانه enforce خواهد شد.

### 2.3 مقدار کالا

- مقدار موجودی به شکل integer-scaled ذخیره می‌شود؛ مقدار واقعی = `quantity_scaled / 10^precision`.
- `products.quantity_precision` دقت مجاز پایه کالا را تعیین می‌کند. مقدار هر ردیف و حرکت در همان مقیاس پایه ذخیره می‌شود.
- نسبت تبدیل واحد به شکل numerator/denominator صحیح است. تبدیل فقط وقتی پذیرفته می‌شود که حاصل دقیقاً با precision کالا قابل نمایش باشد؛ گردکردن پنهانی ممنوع.
- ستون‌ها با پسوند `_qty` نام‌گذاری می‌شوند و مقدارشان scaled است؛ واحد مقیاس در محصول تعریف می‌شود.

### 2.4 تاریخ شمسی و زمان رخداد

- تاریخ کسب‌وکاری date-only شمسی است؛ هیچ timezone یا ساعت در آن دخالت ندارد.
- هر تاریخ با سه ستون nullable/required ذخیره می‌شود: `<field>_jy`, `<field>_jm`, `<field>_jd`. مثال: `document_jy`, `document_jm`, `document_jd`.
- هر سه جزء تاریخ یا همگی NULL هستند یا همگی مقدار دارند. CHECK عمومی ماه 1..12 و روز 1..31 را enforce می‌کند؛ اعتبار روز نسبت به ماه و کبیسه در value object `PersianDate` در Domain enforce می‌شود.
- برای بازه‌ها، شروع نباید بعد از پایان باشد؛ مقایسه بر اساس tuple عددی (سال، ماه، روز) انجام می‌شود.
- زمان سیستمی مستقل است: UTC epoch microseconds در INTEGER، با نام‌هایی مثل `created_at_utc_us`, `posted_at_utc_us`.
- تاریخ سند، تاریخ مؤثر، سررسید، تاریخ مالیاتی و تاریخ ثبت سیستم معنای جدا دارند و هرگز در یک ستون ادغام نمی‌شوند.

### 2.5 فیلدهای استاندارد

برای جداول mutable/master:
- `id TEXT PRIMARY KEY`
- `store_id TEXT NOT NULL`
- `created_at_utc_us INTEGER NOT NULL`
- `updated_at_utc_us INTEGER NOT NULL`
- `created_by TEXT NULL`, `updated_by TEXT NULL`
- `version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0)`
- `is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0,1))` فقط در masterهایی که آرشیو می‌شوند.

برای اسناد قطعی و رخدادهای append-only، `updated_at` و `is_deleted` جایگزین تاریخچه نمی‌شوند؛ اصلاح فقط با سند/رخداد جدید است. `created_by` در نسخه تک‌کاربره می‌تواند شناسه actor محلی یا NULL سیستم باشد.

### 2.6 قرارداد وضعیت

وضعیت‌ها TEXT با مقدارهای محدود و CHECK هستند. مقدارهای وضعیت در Domain enum متناظر دارند. نام‌گذاری status به‌جای چند boolean متناقض استفاده می‌شود.

## 3. نقشه رابطه‌ای سطح بالا

```text
stores
 ├─ store_settings / store_modules / numbering_sequences
 ├─ warehouses ───────────────┐
 ├─ products ─ product_units  │
 │    ├─ barcodes             │
 │    └─ product_prices       │
 ├─ persons ─ person_roles    │
 ├─ documents                │
 │    ├─ sales_documents ─ sales_lines ─┐
 │    ├─ purchase_documents ─ purchase_lines
 │    ├─ returns / transfers / expenses
 │    └─ document_revisions             │
 ├─ stock_movements ◄───────────────────┘
 ├─ payments ─ payment_components ─ payment_allocations
 ├─ accounts ─ journal_entries ─ journal_lines
 ├─ cashboxes ─ cash_movements
 ├─ financial_periods
 └─ audit_events / attachments
```

قاعده مرکزی: سند عملیاتی ریشه ارتباطی اثرهای مالی/انبار است؛ دفترکل و حرکت موجودی ثبت‌های مستقل و قابل تطبیق‌اند، اما بدون سند عملیاتی معتبر ایجاد نمی‌شوند.

## 4. جداول هسته فروشگاه و پیکربندی

### 4.1 `stores`

| ستون | نوع | قاعده |
|---|---|---|
| id | TEXT PK | UUID |
| name | TEXT NOT NULL | نام فروشگاه |
| default_warehouse_id | TEXT NULL | FK به انبار پیش‌فرض؛ در bootstrap پس از ایجاد انبار تنظیم می‌شود |
| base_currency_code | TEXT NOT NULL DEFAULT 'IRR' | Stage 1 فقط IRR |
| display_money_unit | TEXT NOT NULL DEFAULT 'TOMAN' | TOMAN یا RIAL |
| created_at_utc_us / updated_at_utc_us | INTEGER NOT NULL | UTC |

### 4.2 `store_settings`

`(store_id, setting_key)` کلید یکتا. ستون‌ها: `value_type`, `value_text`, `value_integer`, `value_json`, `updated_at_utc_us`, `version`. دقیقاً یکی از ستون‌های value متناسب با value_type پر باشد. فقط تنظیمات غیرحساس اینجا نگهداری شوند؛ کلید رمزنگاری و گذرواژه backup هرگز در این جدول نیستند.

### 4.3 `store_modules`

ستون‌ها: `id`, `store_id`, `module_key`, `is_enabled`, `config_json`, `config_version`, timestamps. UNIQUE(`store_id,module_key`). غیرفعال‌سازی فقط دسترسی به عملیات جدید را می‌بندد؛ داده تاریخی را حذف نمی‌کند. Use Case باید وضعیت ماژول را مجدداً کنترل کند.

### 4.4 `numbering_sequences`

ستون‌ها: `id`, `store_id`, `document_type`, `prefix`, `next_number`, `number_width`, `reset_policy`, `last_reset_jy/jm`, timestamps. UNIQUE(`store_id,document_type`). شماره نهایی در تراکنش finalize تخصیص می‌یابد. شماره تخصیص‌یافته و سپس باطل‌شده هرگز دوباره مصرف نمی‌شود. سیاست reset و شکاف شماره‌ها پیش از migration اجرایی باید نهایی شود.

### 4.5 `app_metadata`

کلید/مقدار برای `schema_version`, `app_version`, `minimum_reader_version`, `installation_id`, `backup_generation`. این جدول تنظیمات کسب‌وکاری نیست.

## 5. پروفایل صنفی و قابلیت‌ها

### 5.1 جداول

- `industry_profiles(id, profile_key, display_name, is_builtin)` — داده مرجع عمومی.
- `industry_profile_versions(id, profile_id, version, definition_json, checksum, published_at_utc_us)` — نسخه immutable از پیشنهادها؛ UNIQUE(profile_id,version).
- `store_profile_assignments(id,store_id,profile_version_id,effective_jy,jm,jd,created_at_utc_us)` — تاریخچه انتخاب پروفایل.
- `store_profile_snapshots(id,store_id,profile_version_id,settings_json,checksum,created_at_utc_us)` — snapshot تنظیمات مؤثر.
- `store_feature_overrides(id,store_id,feature_key,is_enabled,config_json,updated_at_utc_us)` — override کاربر؛ UNIQUE(store_id,feature_key).

پروفایل نمی‌تواند قواعد پول، دفترکل، بهای تمام‌شده، موجودی منفی، تراکنش یا امنیت را override کند. تعریف JSON باید schema_version داشته باشد و فقط برای پیکربندی انعطاف‌پذیر است، نه داده تراکنشی.

## 6. کالا، دسته، واحد و قیمت

### 6.1 `categories`

`id, store_id, parent_id NULL, name, code NULL, sort_order, is_archived, timestamps`. FK مرکب parent در همان store. UNIQUE جزئی روی کد غیر NULL در فروشگاه. حذف والد دارای فرزند ممنوع؛ آرشیو مجاز. عمق درخت در DB محدود نشود، UI مرحله اول دو سطح نمایش می‌دهد.

### 6.2 `brands`

`id, store_id, name, is_archived, timestamps`. نام نرمال‌شده در فروشگاه unique پیشنهادی است؛ ادغام برند تکراری فقط با مهاجرت ارجاع‌ها.

### 6.3 `units` و `product_unit_conversions`

`units(id, unit_key, name, symbol, is_global)` مرجع واحد. `product_unit_conversions(id,store_id,product_id,unit_id,numerator,denominator,valid_from_jy/jm/jd,is_active)`. نسبت باید مثبت و denominator>0 باشد. واحد پایه هر محصول conversion=1/1 است. هر conversion باید برای precision محصول دقیق باشد.

### 6.4 `products`

| ستون | نوع/قاعده |
|---|---|
| id, store_id | TEXT PK و مالکیت |
| internal_code | TEXT NULL؛ در فروشگاه unique اگر مقدار دارد |
| name | TEXT NOT NULL |
| category_id, brand_id | FK nullable |
| base_unit_id | FK NOT NULL |
| quantity_precision | INTEGER NOT NULL CHECK 0..6؛ سقف ۶ پیشنهاد فنی و نیازمند spike دامنه |
| default_min_stock_qty | INTEGER NOT NULL DEFAULT 0 CHECK >=0 |
| notes | TEXT NULL |
| status | TEXT CHECK IN ('active','archived') |
| created_at_utc_us, updated_at_utc_us | INTEGER |

کالا با سابقه فقط archive می‌شود. precision بعد از ایجاد حرکت موجودی نباید بی‌واسطه عوض شود؛ تغییر آن نیازمند تبدیل کنترل‌شده کل تاریخچه یا ممنوعیت تغییر است. پیشنهاد این نسخه: پس از اولین حرکت قطعی، precision قفل شود.

### 6.5 `product_barcodes`

`id,store_id,product_id,barcode,barcode_type,is_primary,created_at_utc_us`. UNIQUE(`store_id,barcode`)، یک primary برای هر کالا با partial unique index. بارکد خالی/فاصله‌ای ممنوع؛ یک کالا می‌تواند چند بارکد داشته باشد.

### 6.6 قیمت

- `product_prices(id,store_id,product_id,price_slot,amount_rial,is_active,valid_from_jy/jm/jd)` — price_slot مانند 1،2،3؛ مبلغ >=0.
- `product_price_history(id,store_id,product_id,price_slot,old_amount_rial,new_amount_rial,effective_jy/jm/jd,changed_at_utc_us,reason)` — append-only.
- `product_warehouse_settings(id,store_id,product_id,warehouse_id,min_stock_qty,location_text)` — UNIQUE(store_id,product_id,warehouse_id).

قیمت در ردیف سند snapshot می‌شود. تغییر قیمت جاری هیچ فاکتور نهایی را تغییر نمی‌دهد.

### 6.7 مشخصات دسته‌بندی

`attribute_definitions(id,store_id,category_id,key,label,value_type,selection_mode,is_required,inherit_to_children,sort_order)`; `attribute_options(id,store_id,definition_id,value,label,sort_order)`; `product_attribute_values(id,store_id,product_id,definition_id,option_id NULL,value_text NULL,value_integer NULL)`. برای مقدار چندانتخابی چند ردیف ایجاد می‌شود. قید دقیقاً یک نوع value باید در هر ردیف پر باشد. اعتبارسنجی ارث‌بری و نوع داده در Domain.

## 7. انبار و بهای تمام‌شده

### 7.1 `warehouses`

`id,store_id,name,kind CHECK IN ('shop','warehouse'),address,phone,notes,status CHECK IN ('active','archived'),is_default,created_at_utc_us,updated_at_utc_us`. حداکثر یک انبار پیش‌فرض فعال در هر فروشگاه با partial unique index. انبار دارای تاریخچه حذف نمی‌شود.

### 7.2 `stock_movements` — دفتر حرکت موجودی

| ستون | نوع/قاعده |
|---|---|
| id, store_id | UUID و مالکیت |
| product_id, warehouse_id | FK |
| movement_type | opening, purchase_in, sale_out, sale_return_in, supplier_return_out, transfer_in, transfer_out, adjustment_in, adjustment_out |
| quantity_delta | INTEGER؛ مقدار پایه scaled، صفر ممنوع |
| effective_jy/jm/jd | تاریخ مؤثر شمسی NOT NULL |
| source_document_id, source_line_id | FK منطقی به سند/ردیف |
| status | posted فقط برای ledger قطعی؛ draft movement درج نمی‌شود |
| unit_cost_rial | INTEGER NULL؛ بهای واحد به‌صورت scaled/rational باید دقیقاً مستند شود |
| total_cost_rial | INTEGER NULL؛ ارزش کل حرکت |
| cost_pool_id | FK |
| created_at_utc_us | زمان ثبت |

قواعد:
- موجودی = SUM(quantity_delta) برای کالا/انبار، فقط حرکت‌های قطعی.
- نوع حرکت و علامت quantity_delta باید هم‌خوان باشند؛ در Domain و trigger محافظ enforce شود.
- برای هر source line و نوع اثر، unique idempotency key وجود دارد تا retry دوباره حرکت نسازد.
- موجودی منفی در Stage 1: در finalize فروش، مجموع موجودی قابل‌مصرف کنترل و فروش رد می‌شود؛ کنترل در همان تراکنش انجام می‌شود.
- انتقال انبار دقیقاً دو حرکت با مقدار برابر و علامت مخالف می‌سازد؛ هر دو دارای transfer_line مرجع مشترک‌اند.
- حرکت قطعی update/delete نمی‌شود؛ اصلاح با حرکت معکوس و حرکت جایگزین ثبت می‌شود.

### 7.3 انتقال و تعدیل

- `stock_transfers(id,store_id,document_id,from_warehouse_id,to_warehouse_id,status)`
- `stock_transfer_lines(id,store_id,transfer_id,product_id,quantity_qty,source_movement_id,destination_movement_id)`
- `stock_adjustments(id,store_id,document_id,warehouse_id,reason_code,reason_text)`
- `stock_adjustment_lines(id,store_id,adjustment_id,product_id,system_qty,counted_qty,delta_qty,movement_id)`

مبدأ و مقصد انتقال باید متفاوت باشند. تعدیل با delta صفر ممنوع و reason اجباری است.

### 7.4 بهای تمام‌شده میانگین موزون

- `stock_cost_pools(id,store_id,pool_key,name)` — در Stage 1 دقیقاً یک pool فعال مشترک برای کل فروشگاه.
- `stock_cost_events(id,store_id,pool_id,product_id,source_document_id,source_line_id,event_type,effective_jy/jm/jd,quantity_delta,cost_delta_rial,sequence_no,created_at_utc_us)` — رخدادهای ورودی/خروجی موثر بر بهای کالا.
- `stock_cost_snapshots(id,store_id,pool_id,product_id,as_of_jy/jm/jd,quantity_qty,total_cost_rial,average_cost_numerator,average_cost_denominator,calculation_version,created_at_utc_us)`.

موجودی فیزیکی به انبار تفکیک می‌شود، اما cost pool پیش‌فرض در سطح فروشگاه مشترک است. انتقال بین انبارها pool و میانگین کل را تغییر نمی‌دهد. هنگام finalize فروش، بهای تمام‌شده تخصیص‌یافته در ردیف فروش و رخداد خروج snapshot می‌شود. الگوریتم بازپردازش خرید تاریخ‌گذشته و تأثیر آن بر فروش‌های بعدی باید قبل از فعال‌سازی backdating گسترده، جداگانه طراحی و آزمون شود؛ این سند با ذخیره event و sequence زمینه لازم را می‌سازد اما الگوریتم نهایی را ادعا نمی‌کند.

## 8. اشخاص و حساب تفصیلی

### 8.1 `persons`

`id,store_id,display_name,company_name,national_id NULL,address NULL,notes NULL,status CHECK IN ('active','archived'),is_system_cash_customer,created_at_utc_us,updated_at_utc_us`. شخص می‌تواند هم‌زمان مشتری و تأمین‌کننده باشد. شخص نقدی سیستمی شناسه ثابت داخلی دارد، قابل حذف/آرشیو نیست و حساب تفصیلی ندارد.

### 8.2 `person_roles` و `person_phones`

`person_roles(id,store_id,person_id,role CHECK IN ('customer','supplier'),created_at_utc_us)` با UNIQUE(store_id,person_id,role). `person_phones(id,store_id,person_id,phone,label,is_primary)`; چند شماره مجاز، شماره primary یکتا در هر شخص.

### 8.3 افتتاحیه حساب

`person_opening_entries(id,store_id,person_id,direction CHECK IN ('receivable','payable'),amount_rial,opening_jy/jm/jd,journal_entry_id,created_at_utc_us)`. فقط یک افتتاحیه برای هر شخص و نوع حساب مگر اینکه گردش‌کار تفصیلی چند افتتاحیه تصویب شود. پس از posting قابل ویرایش نیست؛ اصلاح با سند معکوس.

مانده شخص از journal_lines و تخصیص‌های تسویه استخراج می‌شود؛ ستون balance قابل‌ویرایش یا منبع حقیقت وجود ندارد.

## 9. اسناد عملیاتی

### 9.1 `documents` — ریشه مشترک

| ستون | نوع/قاعده |
|---|---|
| id, store_id | UUID |
| document_type | sale, purchase, sales_return, supplier_return, transfer, stock_adjustment, cash_expense, receipt, payment, correction |
| document_number | TEXT NULL در draft؛ پس از finalize یکتا و immutable |
| sequence_id | FK nullable تا finalize |
| status | draft, proforma, finalized, cancelled, reversed |
| document_jy/jm/jd | تاریخ سند شمسی |
| effective_jy/jm/jd | تاریخ اثر شمسی؛ در صورت تفاوت |
| due_jy/jm/jd | سررسید در صورت کاربرد |
| person_id | FK nullable |
| warehouse_id | FK nullable |
| source_document_id | FK nullable؛ سند مبنا/مرجع |
| reversal_of_document_id | FK nullable؛ سندی که این سند معکوس می‌کند |
| profile_snapshot_id | FK nullable |
| subtotal_rial, discount_rial, tax_rial, total_rial | INTEGER NOT NULL DEFAULT 0 |
| note, reason | TEXT nullable |
| finalized_at_utc_us, created_at_utc_us | UTC |

قید:
- UNIQUE جزئی روی `store_id,document_type,document_number` برای document_number غیر NULL.
- draft/proforma نباید stock movement، payment posting یا journal قطعی داشته باشد.
- finalized/cancelled/reversed تغییر مستقیم اثرهای مالی/انبار ندارند.
- سند قطعی لغو یا اصلاح‌شده، رکورد اولیه را نگه می‌دارد و سند معکوس مرتبط می‌سازد.
- سند شماره‌دار باطل، شماره را نگه می‌دارد و شماره مجدداً مصرف نمی‌شود.
- ستون‌های مبلغ سربرگ باید با جمع ردیف‌ها و اجزای تخفیف/مالیات در Domain تطبیق داده شوند.

### 9.2 جداول جزئیات

- `sales_documents(document_id PK/FK,store_id,customer_id,warehouse_id,price_list_key NULL,final_discount_mode,final_discount_value,final_discount_rial,tax_enabled,tax_rate_num,tax_rate_den)`.
- `sales_lines(id,store_id,document_id,line_no,product_id,description_snapshot,unit_id,quantity_qty,unit_price_rial,gross_rial,line_discount_mode,line_discount_value,line_discount_rial,allocated_document_discount_rial,tax_rial,net_rial,cost_total_rial,cost_calculation_version)`.
- `purchase_documents(document_id PK/FK,store_id,supplier_id,warehouse_id,invoice_reference NULL)`.
- `purchase_lines(id,store_id,document_id,line_no,product_id,description_snapshot,unit_id,quantity_qty,unit_cost_rial,discount_rial,allocated_landed_cost_rial,line_total_rial)`.

UNIQUE(`store_id,document_id,line_no`). مقدار هر ردیف مثبت است. جمع مبلغ‌ها و تخفیف کل در Domain دقیق محاسبه می‌شود. شرح، قیمت، تخفیف و مشخصات مؤثر روی سند snapshot هستند؛ تغییر master data نباید سند قبلی را تغییر دهد.

### 9.3 تخفیف‌ها و مالیات

تخفیف ردیف در همان sales_lines snapshot می‌شود. تخفیف کل فاکتور در سربرگ و سهم تخصیص‌یافته آن در هر ردیف ذخیره می‌شود تا برگشت جزئی بتواند مبلغ برگشت متناسب با تخصیص اصلی را محاسبه کند. روش تخصیص باقیمانده ریالی باید deterministic باشد (باقیمانده به ردیف آخر بر اساس ترتیب پایدار line_no). مالیات در Stage 1 فقط وقتی فعال است که تنظیم فروشگاه آن را روشن کرده باشد؛ نرخ و مبلغ محاسبه‌شده در سند snapshot می‌شوند.

### 9.4 برگشت فروش و تأمین‌کننده

- `sales_return_lines(id,store_id,return_document_id,original_sales_line_id,product_id,quantity_qty,returned_net_rial,returned_discount_rial,returned_tax_rial,cost_reversal_rial,stock_movement_id)`.
- `supplier_return_lines(id,store_id,return_document_id,original_purchase_line_id,product_id,quantity_qty,returned_cost_rial,stock_movement_id)`.

هر برگشت به سند و ردیف اصلی متصل است. مجموع مقدار برگشتی قطعی نباید از مقدار قابل برگشت اصلی بیشتر شود. برگشت، قیمت جاری را نمی‌خواند؛ snapshot اصلی مبناست. برگشت فروش به موجودی و برگشت بهای تمام‌شده/دفترکل با هم و اتمیک انجام می‌شوند.

### 9.5 تغییرات سند

`document_revisions(id,store_id,document_id,revision_no,reason,previous_snapshot_json,new_snapshot_json,created_at_utc_us,actor_id)`. فقط تاریخچه تغییرات و تشخیص تفاوت؛ منبع حقیقت اثر مالی نیست. UNIQUE(store_id,document_id,revision_no).

## 10. پرداخت، تخصیص و اقساط

### 10.1 `payments`

`id,store_id,document_id NULL,payment_direction CHECK IN ('in','out'),person_id NULL,payment_jy/jm/jd,amount_rial,status CHECK IN ('draft','confirmed','reversed'),note,confirmed_at_utc_us,created_at_utc_us`. پرداخت قطعی حذف نمی‌شود. `payment_direction` از نقش شخص مستقل است.

### 10.2 `payment_components`

هر پرداخت یک یا چند جزء دارد: `id,store_id,payment_id,method CHECK IN ('cash','card_terminal','bank_transfer','cheque','credit','other'),amount_rial,cashbox_id NULL,bank_account_id NULL,cheque_id NULL,reference_text NULL,terminal_label_snapshot NULL`. مجموع اجزا باید دقیقاً برابر payments.amount_rial باشد. برای Stage 1 cash/card/bank transfer/cheque/credit طبق قابلیت‌های فعال. هر جزء غیرنقدی نباید به صندوق نقدی اضافه شود.

### 10.3 `payment_allocations`

`id,store_id,payment_id,target_document_id NULL,target_installment_id NULL,allocation_type CHECK IN ('invoice','installment','account_credit','overpayment_pending','supplier_advance'),amount_rial,created_at_utc_us`. دقیقاً یکی از target_document_id و target_installment_id یا allocation_type حسابی باید انتخاب شود. مجموع allocationها از مبلغ پرداخت بیشتر نمی‌شود؛ مبلغ تخصیص‌نیافته باید در overpayment/advance مشخص شود، نه در خلأ.

### 10.4 اضافه‌پرداخت

`overpayment_cases(id,store_id,payment_id,person_id,choice CHECK IN ('person_credit','separate_pending'),amount_rial,status CHECK IN ('open','partially_settled','settled','refunded','reversed'),created_at_utc_us)`. پرداخت مبدأ اجباری و immutable. اعتبار شخص بدهی/اعتبار مربوط به شخص است؛ overpayment مستقل یک بدهی قابل تسویه/بازپرداخت است و هرگز درآمد نیست. تخصیص بعدی/بازپرداخت، رویداد و سند جداگانه دارد.

### 10.5 اقساط

- `installment_plans(id,store_id,document_id,principal_rial,down_payment_rial,finance_charge_rial,total_payable_rial,method_key,rate_num,rate_den,created_at_utc_us)`.
- `installments(id,store_id,plan_id,sequence_no,amount_rial,due_jy,due_jm,due_jd,status CHECK IN ('due','partially_paid','paid','cancelled'),created_at_utc_us)`.

CHECK و Domain validation: مجموع amount_rial اقساط = total_payable_rial - down_payment_rial. طبق D-107 تقسیم با دقت ریالی انجام و کل باقیمانده به قسط آخر افزوده می‌شود. تغییر دستی اقساط قبل از تأیید قرارداد مجاز است؛ پس از نهایی‌سازی، تغییر فقط با adjustment ثبت‌شده و تاریخچه. اقساط فقط برای شخص ثبت‌شده، نه مشتری نقدی.

### 10.6 چک‌ها

- `cheques(id,store_id,direction CHECK IN ('received','issued'),person_id,number,bank_name,branch_name,amount_rial,due_jy,due_jm,due_jd,status CHECK IN ('pending','deposited','cashed','bounced','endorsed','cancelled'),photo_attachment_id NULL,created_at_utc_us)`.
- `cheque_events(id,store_id,cheque_id,event_type,event_jy/jm/jd,note,related_payment_id NULL,related_document_id NULL,created_at_utc_us)`.

شماره/مشخصات چک با وضعیت حذف نمی‌شود. برگشت چک دریافتی، اثر تسویه قبلی را از طریق سند معکوس برمی‌گرداند و بدهی مشتری را بازمی‌گرداند؛ کارمزد بانک جداست. ماژول خاموش یعنی جلوگیری از عملیات جدید از UI و Domain، نه حذف رکوردهای تاریخی.

## 11. حسابداری و دفترکل دوطرفه

### 11.1 `accounts`

`id,store_id,parent_account_id NULL,code,name,account_type CHECK IN ('asset','liability','equity','income','expense'),normal_balance CHECK IN ('debit','credit'),is_control_account,is_system,is_active,created_at_utc_us`. UNIQUE(store_id,code). کدینگ باید نسخه seed قابل توسعه داشته باشد؛ حساب دارای سابقه حذف نمی‌شود. حساب تفصیلی اشخاص با person_id در journal_lines نگهداری می‌شود، نه ایجاد حساب مستقل غیرقابل‌کنترل برای هر تراکنش.

### 11.2 `account_mapping_versions` و `account_mappings`

`account_mapping_versions(id,store_id,version_no,status,effective_jy/jm/jd,created_at_utc_us)`; `account_mappings(id,store_id,mapping_version_id,event_key,debit_account_id,credit_account_id,conditions_json)`. UNIQUE(mapping_version_id,event_key,conditions_key)؛ conditions باید canonical باشد. هر رویداد مالی تنها در صورت نگاشت معتبر و فعال finalize می‌شود. هر journal نسخه نگاشت مصرف‌شده را snapshot می‌کند.

### 11.3 `journal_entries`

`id,store_id,entry_number,document_id NULL,source_event_type,source_event_id,period_id,entry_jy,entry_jm,entry_jd,description,status CHECK IN ('draft','posted','reversed'),mapping_version_id,posted_at_utc_us,created_at_utc_us`. UNIQUE(store_id,source_event_type,source_event_id) برای idempotency. سند posted immutable است.

### 11.4 `journal_lines`

`id,store_id,journal_entry_id,line_no,account_id,person_id NULL,debit_rial,credit_rial,warehouse_id NULL,product_id NULL,description`. CHECK: debit>=0، credit>=0 و دقیقاً یکی از دو طرف برای هر خط مثبت باشد. UNIQUE(store_id,journal_entry_id,line_no). مجموع بدهکار = مجموع بستانکار و هر دو >0 باید پیش از posted شدن در transaction بررسی شود. trigger می‌تواند insert/update/delete روی خطوط journal posted را رد کند.

### 11.5 دوره مالی

- `financial_periods(id,store_id,name,start_jy/jm/jd,end_jy/jm/jd,status CHECK IN ('open','closed'),closed_at_utc_us,closed_by,created_at_utc_us)`.
- `period_close_checks(id,store_id,period_id,check_key,status,details_json,checked_at_utc_us)`.
- `period_reopen_events(id,store_id,period_id,reason,authorized_by,created_at_utc_us)`.

بازه‌های دوره نباید هم‌پوشانی داشته باشند. دوره پیش‌فرض ماهانه است؛ بازه سفارشی مجاز. بسته‌شدن فقط پس از کنترل توازن، عملیات نیمه‌تمام و مغایرت‌ها. اصلاح دوره بسته پیش‌فرض در اولین دوره باز با سند مرتبط ثبت می‌شود؛ بازگشایی نیازمند مجوز، دلیل و audit است.

## 12. صندوق و هزینه نقدی Stage 1

### 12.1 `cashboxes`

`id,store_id,name,status CHECK IN ('active','archived'),is_default,created_at_utc_us`. حداکثر یک صندوق پیش‌فرض فعال.

### 12.2 `cash_movements`

`id,store_id,cashbox_id,movement_type CHECK IN ('receipt','payment','expense','transfer_in','transfer_out','opening','adjustment'),amount_rial,document_id,payment_component_id NULL,effective_jy/jm/jd,created_at_utc_us`. مقدار مثبت و جهت از movement_type مشخص می‌شود؛ جمع مانده از رخدادها به‌دست می‌آید. موجودی نقدی منفی مجاز نیست. جزء پرداخت غیرنقدی نباید cash_movement بسازد.

### 12.3 هزینه نقدی

- `cash_expenses(document_id PK/FK,store_id,category_key,description,counterparty_person_id NULL,receipt_attachment_id NULL,cashbox_id,payment_id)`.
- هزینه Stage 1 فقط وقتی قطعی می‌شود که از صندوق موجود وجه کافی داشته باشد. ثبت هزینه، cash movement خروجی و journal متوازن در یک transaction است. ماژول جامع هزینه‌های پرداخت‌نشده/جزئی/تکرارشونده Stage 2 است.

## 13. ضمیمه و audit

### 13.1 `attachments`

`id,store_id,relative_path,mime_type,size_bytes,sha256,original_name,created_at_utc_us`. بایت فایل خارج SQLite، مسیر نسبی در sandbox برنامه و checksum در DB. رابطه چندبه‌چند با `attachment_links(id,store_id,attachment_id,entity_type,entity_id,role)`. حذف فایل فقط پس از بررسی عدم ارجاع و retention مجاز. backup باید DB و فایل‌ها را با manifest مشترک پوشش دهد.

### 13.2 `audit_events`

`id,store_id,actor_id NULL,event_key,entity_type,entity_id,reason NULL,before_json NULL,after_json NULL,correlation_id,occurred_at_utc_us`. فقط رویدادهای مهم دامنه/امنیتی ثبت شوند؛ هر کلیک UI audit نیست. payload نباید رمز، کلید، PIN یا داده حساس کارت داشته باشد. جدول append-only است.

## 14. قیود و ایندکس‌های الزامی

### 14.1 ایندکس‌ها

حداقل:
- همه FKها در سمت فرزند index شوند، چون SQLite برای FK خودکار index نمی‌سازد.
- `products(store_id,internal_code)` unique جزئی وقتی کد NULL نیست.
- `product_barcodes(store_id,barcode)` unique.
- `stock_movements(store_id,product_id,warehouse_id,effective_jy,effective_jm,effective_jd)`.
- `stock_movements(store_id,source_document_id,source_line_id,movement_type)` unique برای اثر idempotent متناسب با نوع.
- `documents(store_id,document_type,document_jy,document_jm,document_jd,status)`.
- unique جزئی `documents(store_id,document_type,document_number)` برای شماره non-NULL.
- `sales_lines(store_id,document_id,line_no)` unique؛ `sales_lines(store_id,product_id,document_id)`.
- `payments(store_id,payment_jy,payment_jm,payment_jd,status)`.
- `payment_allocations(store_id,target_document_id)` و `payment_allocations(store_id,target_installment_id)`.
- `journal_entries(store_id,entry_jy,entry_jm,entry_jd,status)`.
- `journal_lines(store_id,account_id,journal_entry_id)`, `journal_lines(store_id,person_id,journal_entry_id)`.
- `installments(store_id,status,due_jy,due_jm,due_jd)`.
- `audit_events(store_id,entity_type,entity_id,occurred_at_utc_us)`.

ایندکس‌های تاریخ شمسی بر اساس اجزای عددی‌اند، نه رشته نمایشی. برای فیلتر تاریخ از tuple comparison استفاده شود.

### 14.2 CHECK و trigger

- تمام booleanها INTEGER با CHECK IN (0,1).
- همه مبلغ‌ها >=0 مگر ستون صریحاً signed باشد؛ `quantity_delta` و `cost_delta_rial` signed هستند.
- date triple یا تماماً NULL یا تماماً non-NULL.
- FKها با `PRAGMA foreign_keys=ON` در هر اتصال.
- trigger جلوگیری از UPDATE/DELETE روی journal posted و stock movement قطعی.
- trigger جلوگیری از تغییر اسناد finalized، جز فیلدهای lifecycle که صرفاً با Use Case مشخص و audit شده مجازند.
- کنترل مجموع خطوط journal، پرداخت و اقساط در Application transaction؛ CHECK row-level به‌تنهایی برای جمع چند ردیف کافی نیست.

## 15. مرز تراکنش‌های اتمیک

تمام عملیات زیر باید در یک تراکنش SQLite باشند. محاسبات سنگین قبل از transaction فقط به‌صورت preview انجام می‌شوند؛ قبل از commit، داده و versionها دوباره بررسی می‌شوند.

### 15.1 Finalize sale

1. بارگذاری draft، نسخه کالا/قیمت/پروفایل و وضعیت ماژول.
2. اعتبارسنجی کالا، واحد، تخفیف، مالیات، مشتری، اعتبار، انبار و تاریخ.
3. محاسبه totals و تخصیص deterministic تخفیف و بهای تمام‌شده.
4. آغاز transaction؛ کنترل دوباره موجودی و version پیش‌نویس.
5. تخصیص شماره نهایی؛ ثبت status finalized.
6. ثبت sales lines snapshot؛ ایجاد stock movement خروج برای هر ردیف.
7. ثبت payment، components، allocation و overpayment/receivable در صورت لزوم.
8. ساخت journal متوازن از mapping version فعال؛ ثبت cash movement برای اجزای نقدی.
9. ثبت audit و profile snapshot reference.
10. بررسی invariantها؛ commit. هر شکست => rollback کامل.

### 15.2 Finalize purchase

در یک transaction: finalize سند، شماره، stock movement ورودی، landed costهای مجاز، cost event و میانگین موزون، پرداخت/بدهی تأمین‌کننده، journal و audit. تغییر خریدی که کالاهایش فروخته شده‌اند نیازمند preview اثرات و مسیر اصلاح کنترل‌شده است.

### 15.3 Receipt/payment

تأیید دریافت/پرداخت، اجزای split، تخصیص به بدهی/قسط، اضافه‌پرداخت یا پیش‌پرداخت، cash/bank/cheque effect و journal باید یکجا commit شوند. تخصیص oldest-first فقط وقتی کاربر تخصیص خاص انتخاب نکرده باشد؛ ترتیب با تاریخ سند و سپس شناسه پایدار تعیین شود.

### 15.4 Return

کنترل مقدار قابل برگشت، اتصال به ردیف اصلی، snapshot قیمت/تخفیف/مالیات و cost reversal، stock movement، تسویه/refund و journal در یک transaction.

### 15.5 Transfer

ساخت سربرگ/ردیف انتقال و دو stock movement متقارن در یک transaction؛ مجموع موجودی فروشگاه ثابت می‌ماند و pool مشترک تغییر نمی‌کند.

### 15.6 Cash expense

کنترل مانده صندوق، ثبت سند هزینه، پرداخت نقدی، cash movement خروج، journal و audit در یک transaction. موجودی صندوق منفی ممنوع.

### 15.7 Close period

اجرای checkها، قفل دوره، ذخیره نتایج check و audit در یک transaction. هر posting باید پیش از درج journal، period باز را کنترل کند.

## 16. الگوهای ثبت حسابداری — سطح رویداد

این جدول الگوی حسابداری است؛ حساب‌های واقعی از account mapping نسخه‌دار resolve می‌شوند و این سند کدینگ نهایی را تحمیل نمی‌کند.

| رویداد | بدهکار | بستانکار |
|---|---|---|
| فروش نقدی/کارت | صندوق/بانک/وجوه در راه | درآمد فروش و مالیات پرداختنی در صورت فعال |
| فروش نسیه | حساب دریافتنی مشتری | درآمد فروش و مالیات پرداختنی در صورت فعال |
| بهای کالای فروش‌رفته | بهای تمام‌شده کالای فروش‌رفته | موجودی کالا |
| خرید نسیه | موجودی و حساب‌های هزینه/مالیات مجاز | پرداختنی تأمین‌کننده |
| خرید نقدی | موجودی و حساب‌های هزینه/مالیات مجاز | صندوق/بانک |
| دریافت از مشتری | صندوق/بانک/چک دریافتنی | حساب دریافتنی مشتری |
| پرداخت به تأمین‌کننده | حساب پرداختنی تأمین‌کننده | صندوق/بانک |
| هزینه نقدی Stage 1 | هزینه مربوط | صندوق |
| اضافه‌پرداخت مستقل | صندوق/بانک | بدهی اضافه‌پرداخت به پرداخت‌کننده |
| اعتبار مشتری | صندوق/بانک | اعتبار/پیش‌دریافت مشتری |
| برگشت فروش | برگشت از فروش/مالیات برگشتی طبق mapping | وجه قابل‌پرداخت/دریافتنی مشتری؛ و معکوس بهای تمام‌شده در journal مستقل مرتبط |

هیچ رویداد قطعی بدون mapping version معتبر و journal متوازن مجاز نیست. برگشت چک، برگشت کالا و ابطال هر کدام event و journal معکوس مرتبط دارند.

## 17. Migration و ترتیب ساخت schema

پیشنهاد ترتیب migration:
1. metadata، stores، settings، modules، sequences.
2. profiles و snapshots.
3. units، categories، brands، products، barcodes، prices، attributes.
4. warehouses و product warehouse settings.
5. persons، roles، phones.
6. accounts، mapping versions، periods.
7. documents و sales/purchase detail tables.
8. stock movements، transfers، adjustments، cost pools/events/snapshots.
9. payments، components، allocations، overpayment، installments، cheques.
10. journal entries/lines و cashboxes/cash movements/expenses.
11. attachments، audit، reporting indexes/views.

این ترتیب فقط migration dependency order است؛ هر release باید یک migration افزایشی versioned داشته باشد. migration اجراشده هرگز ویرایش نمی‌شود. برای تغییر ساختاری مخرب: backup، جدول موقت، انتقال داده، کنترل count/checksum/FK، سپس swap اتمیک. برنامه قدیمی‌تر نباید DB با schema جدیدتر را بازنویسی کند.

## 18. Viewها و داده‌های مشتق‌شده

Viewهای پیشنهادی:
- `v_stock_on_hand_by_warehouse`: مجموع حرکت قطعی به‌ازای کالا/انبار.
- `v_stock_on_hand_by_store`: مجموع همه انبارها.
- `v_person_ledger_balance`: مانده از journal lines و dimension شخص.
- `v_installment_outstanding`: مبلغ قسط منهای allocations معتبر.
- `v_cashbox_balance`: مجموع cash movements.
- `v_trial_balance`: جمع بدهکار/بستانکار journal posted به‌ازای حساب و دوره.

هر cache/materialized summary باید قابل حذف و بازسازی از رخدادهای اصلی باشد. هیچ balance cache منبع حقیقت یا قابل ویرایش دستی نیست. برای گزارش‌های سنگین، cache باید با نسخه/زمان آخرین rebuild علامت‌گذاری شود.

## 19. آزمون‌های پذیرش دیتابیس

### ساختار و یکپارچگی
- تمام FKها، unique indexها، CHECKها و triggerها در تست واقعی SQLite بررسی شوند.
- درج ردیف با store_id متفاوت از والد رد شود.
- اسناد finalized، journal posted و stock movements قطعی در برابر update/delete مستقیم محافظت شوند.
- retry یک Use Case اثر تکراری ایجاد نکند.

### دقت
- مبلغ ریالی بدون float؛ مرزهای overflow، جمع، ضرب، تخفیف، مالیات و تقسیم اقساط.
- مبلغ تومان ورودی به ریال دقیق تبدیل شود.
- quantity scaled و تبدیل واحد در precision محصول؛ مقدار غیرقابل‌تقسیم رد شود.
- اعتبارسنجی تاریخ شمسی، پایان ماه و کبیسه؛ timezone هیچ اثری بر روز سند نگذارد.

### حسابداری و عملیات
- مجموع debit=credit در هر journal.
- سند فروش/خرید/پرداخت/هزینه/مرجوعی/انتقال یا همه اثرها را commit کند یا هیچ‌کدام را.
- فروش بیش از موجودی در رقابت دو finalize رد شود؛ موجودی منفی ایجاد نشود.
- مانده صندوق منفی نشود.
- تخصیص پرداخت از مبلغ پرداخت تجاوز نکند؛ اضافه‌پرداخت حتماً یکی از دو انتخاب D-110 را داشته باشد.
- مجموع اقساط با مبلغ قرارداد دقیقاً reconcile شود؛ باقیمانده به قسط آخر.
- برگشت تجمعی از مقدار قابل برگشت سند اصلی بیشتر نشود.
- انتقال انبار مقدار کل فروشگاه و cost pool مشترک را تغییر ندهد.
- بستن دوره، posting عادی را مسدود کند و correction در دوره باز قابل ردیابی باشد.

### Migration و بازیابی
- migration از نسخه قبلی روی fixture واقعی‌نما.
- قطع برنامه/خرابی در میانه migration باعث حفظ DB قبلی شود.
- backup/restore شامل DB و attachments؛ پس از restore FK، journal و stock reconciliation موفق باشند.
- DB با schema جدید توسط نسخه قدیمی بازنویسی نشود.

## 20. موارد نیازمند تصمیم یا spike پیش از DDL نهایی

موارد زیر را نباید با فرض پنهان قطعی کرد:

1. **precision کالا:** سقف ۰..۶ در این سند صرفاً پیشنهاد است؛ باید با کالاهای اعشاری واقعی و واحدهای رایج اعتبارسنجی شود.
2. **بهای میانگین موزون و تاریخ مؤثر:** الگوریتم قطعی بازپردازش خرید backdated، برگشت و خریدی که بخشی از آن فروخته شده، باید جداگانه طراحی و آزمون شود.
3. **هزینه‌های قابل تخصیص به خرید:** اقلام landed cost، روش تخصیص به ردیف‌ها و حسابداری آن‌ها باید با قواعد محصول هماهنگ شود.
4. **شماره‌گذاری:** سیاست reset، پیش‌شماره، تعداد رقم، تخصیص در finalize و نحوه برخورد با شکست/لغو نهایی‌سازی باید نهایی شود.
5. **کدینگ و نگاشت حساب:** seed حساب‌ها و event mapping باید پیش از اولین عملیات مالی قابل استفاده، بازبینی شود؛ این سند حساب قانونی یا مالیاتی خاصی را فرض نمی‌کند.
6. **برگشت چک و زمان تسویه:** اثر دقیق رویدادهای deposit/endorse/bounce و تعامل آن‌ها با پرداخت اولیه در ماتریس state transition جداگانه تکمیل شود.
7. **دقت نرخ/تخفیف/مالیات:** precision، ترتیب محاسبه و سیاست rounding باید با قواعد محاسباتی مصوب و تست مرجع یکسان شود.
8. **Drift و SQLCipher:** spike فنی روی Android باید پیش از انتخاب package و قبل از migration اجرایی انجام شود.
9. **محدوده اندازه شناسه/عدد در Web:** تا Stage 3 و پیش از فعال‌سازی Web آزمون int64/BigInt و serialization لازم است.

## 21. تصمیم‌های معماری که این سند پیشنهاد می‌کند

این موارد پیشنهاد فنی‌اند و صرف درج در این سند به معنی تصویب نیست:
- ریشه مشترک `documents` برای شماره‌گذاری و چرخه عمر.
- زوج `store_id,id` برای FKهای مرکب و جلوگیری از cross-store reference.
- قفل‌کردن precision کالا پس از اولین حرکت قطعی.
- journal lines و stock movements به‌صورت append-only با trigger محافظ.
- جدول event برای cost recalculation و snapshot نسخه‌دار.
- cacheهای گزارش صرفاً مشتق‌شده.
- نگهداری attachment خارج DB با checksum و manifest در backup.

## 22. معیار خروج از مرحله طراحی

این طراحی زمانی آماده تبدیل به migration و کد است که:
- مالک محصول موارد 20 و پیشنهادهای 21 را بازبینی کرده باشد.
- ماتریس state transition برای سند، پرداخت و چک تکمیل باشد.
- الگوریتم میانگین موزون و اصلاح خرید backdated مشخص و تست‌پذیر باشد.
- account mapping اولیه برای تمام رویدادهای Stage 1 تأیید شده باشد.
- spike فنی Drift/SQLite/SQLCipher و نوع‌های عددی انجام شده باشد.
- DDL نهایی شامل تمام FK، CHECK، unique/partial index و triggerها به‌صورت migration قابل آزمون تولید شود.

## 23. مراجع پروژه

- `docs/architecture/technical-architecture-database-design.md`
- `docs/decisions/decisions.md`
- `docs/product/design.md`
- `docs/development/stages.md`
- `skills/store-business-rules/SKILL.md`
- `skills/store-business-rules/references/calculations.md`
- `skills/store-business-rules/references/ledger.md`
