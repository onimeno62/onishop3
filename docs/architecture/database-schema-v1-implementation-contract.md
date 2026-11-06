# قرارداد یکپارچه‌سازی و بستن طراحی دیتابیس Stage 1


> **وضعیت و تقدم اسناد — 2026-11-06:** این سند بخشی از بسته طراحی تاریخی PR #2 است و به‌تنهایی مشخصات اجرایی جاری محسوب نمی‌شود. تصمیم‌های مالک در `docs/decisions/decisions.md`، به‌ویژه D-117 تا D-126، بر هر پیشنهاد یا «تصمیم باز» قدیمی در این سند مقدم‌اند. مبنای فعلی ساختار و قیود SQLite، migrationهای شماره‌گذاری‌شده `database/migrations/0001` تا `0020` و راهنمای `database/README.md` است. مواردی از این سند که با تصمیم‌های مصوب یا migrationهای فعلی ناسازگارند، صرفاً سابقه طراحی‌اند و نباید مبنای پیاده‌سازی قرار گیرند. به‌طور مشخص، گردش‌کار پایه واگذاری/ظهرنویسی چک دریافتی در Stage 1 طبق D-122 در دامنه است؛ پیشنهاد قدیمیِ خارج‌دانستن آن از Stage 1 منسوخ است. مسئولیت‌های محاسباتی و تراکنشی باقی‌مانده در مستندات تحویل دیتابیس ثبت شده‌اند.


- تاریخ: 2026-11-04
- وضعیت: **سند تکمیلی طراحی؛ الزام‌آور برای تبدیل طرح به DDL پس از تأیید موارد تصمیم‌محور مالک محصول**
- شاخه: `design/database-schema-v1`
- اسناد مبنا: `database-schema-v1.md`، `database-schema-v1-review.md`، اسناد WAC و پرداخت/تسویه، `decisions.md`
- هدف: حذف ابهام‌های بین‌سندی، تعیین قرارداد FK و posting و مشخص‌کردن دقیق مرز میان تصمیم فنی و تصمیم محصولی.
- محدودیت: این سند جایگزین تصمیم‌های مصوب D-001 تا D-116 نیست و به‌تنهایی به معنی تصویب موارد باز محصولی نیست.

## 1. نتیجه بازبینی یکپارچه

طرح موجود از نظر دامنه و موجودیت‌های اصلی پوشش مناسبی دارد، اما هنوز برای تولید migration اجرایی آماده نیست. موارد زیر باید در نسخه نهایی schema/DDL رعایت شوند:

1. هیچ ارتباط مالی یا انباری با شناسه polymorphic بدون FK واقعی باقی نماند.
2. همه ارجاع‌های فروشگاه‌محور با کلید مرکب مالکیت فروشگاه enforce شوند.
3. سند عملیاتی، اثر موجودی، پرداخت، تخصیص و journal در یک مرز تراکنشی یا workflow دارای commit نهایی اتمیک ثبت شوند.
4. حساب نگهداری وجه از حساب دفترکل تفکیک شود.
5. برگشت‌ها، اصلاح‌ها و replay فقط با رخداد/سند جدید انجام شوند؛ داده قطعی حذف یا بازنویسی نشود.
6. دوره مالی، idempotency، sequence و concurrency در DB و Domain هر دو کنترل شوند.
7. گزارش‌ها و مانده‌ها از دفترهای رخدادمحور مشتق شوند؛ مانده cached منبع حقیقت نیست.

## 2. مدل ریشه‌ای ارجاع‌ها؛ حذف polymorphic FK

### 2.1 ریشه رخداد

برای هر عملیاتی که می‌تواند اثر قطعی مالی، انباری یا حساب اشخاص ایجاد کند، یک ریشه واحد با نام `business_events` در نظر گرفته شود:

```sql
business_events(
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  event_type TEXT NOT NULL,
  lifecycle_status TEXT NOT NULL
    CHECK (lifecycle_status IN ('draft','finalized','voided')),
  effective_jy INTEGER NOT NULL,
  effective_jm INTEGER NOT NULL CHECK (effective_jm BETWEEN 1 AND 12),
  effective_jd INTEGER NOT NULL CHECK (effective_jd BETWEEN 1 AND 31),
  stable_posting_sequence INTEGER,
  idempotency_key TEXT,
  payload_hash TEXT,
  created_at_utc_us INTEGER NOT NULL,
  finalized_at_utc_us INTEGER,
  UNIQUE(store_id,id),
  UNIQUE(store_id,idempotency_key)
)
```

- `documents` به‌عنوان subtype یک‌به‌یک به `business_events` متصل می‌شود: PK آن همان event id است و FK مرکب `(store_id,id)` به ریشه دارد.
- انواع رویداد غیرسندی مانند تسویه کارت‌خوان، انتقال بین حساب‌ها، افتتاحیه و اصلاح سیستمی نیز subtype مشخص خود را دارند؛ هر subtype با FK واقعی به ریشه متصل است.
- `event_type` نوع subtype مورد انتظار را مشخص می‌کند و سازگاری event_type/subtype در Domain و trigger کنترل می‌شود.
- هر event قطعی فقط یک بار finalize می‌شود. void به‌معنای حذف یا برگشت خودکار اثر نیست؛ اثر معکوس باید event مستقل با `reverses_event_id` باشد.
- کلید idempotency برای فرمان‌های finalize در دامنه store یکتا است. payload hash با همان key باید برابر باشد؛ اختلاف payload با همان key خطای conflict است.

این الگو جایگزین ستون‌هایی نظیر `source_type + source_id` در جداول مالی و انبار است. تمام journalها، stock movements، payment allocations و cost events به `business_event_id` با FK مرکب متصل می‌شوند.

### 2.2 ریشه ردیف سند

برای جلوگیری از FK چندریخت به ردیف‌های فروش/خرید، جدول ریشه `document_lines` تعریف شود:

- PK: `id`؛ مالکیت: `store_id`؛ FK مرکب به `documents(store_id,id)`.
- `line_type`، `line_number`، `created_at_utc_us`.
- جداول تخصصی مانند `sales_lines` و `purchase_lines` با PK مشترک `document_line_id` به `document_lines` FK یک‌به‌یک دارند.
- برگشت فروش به `original_document_line_id` در `document_lines` متصل می‌شود؛ اعتبار اینکه ردیف از نوع فروش است در Domain و trigger بررسی می‌شود.
- برگشت خرید، هزینه جانبی، تخصیص تخفیف و COGS نیز به ریشه line متصل می‌شوند؛ هرگز به یک شناسه آزاد بدون FK متصل نشوند.

### 2.3 قاعده مالکیت فروشگاه

برای هر والد فروشگاه‌محور، `UNIQUE(store_id,id)` تعریف شود. همه فرزندان از FK مرکب استفاده کنند، از جمله:

- product/category/brand/warehouse؛
- document/document_line و تمام subtypeها؛
- person و person role؛
- payment/payment component/allocation/settlement؛
- financial account، journal entry و journal line؛
- financial period، cost pool/event/snapshot؛
- attachment و audit event.

جداول global reference مانند `units` و `industry_profiles` استثنا هستند و FK مستقیم به کلید global دارند. هیچ FK فرزند نباید فقط به UUID والد اشاره کند، اگر والد store-scoped است.

## 3. قواعد FK، حذف و چرخه عمر

| رابطه | ON DELETE | دلیل |
|---|---|---|
| Master به فرزند عملیاتی | RESTRICT | حذف master دارای سابقه ممنوع |
| Document به document_lines | RESTRICT پس از finalize؛ draft فقط حذف کنترل‌شده | حفظ audit و ارجاع |
| Event root به subtype | RESTRICT | ریشه رخداد نباید orphan شود |
| Journal entry به journal lines | RESTRICT؛ حذف فقط برای draft در transaction داخلی | journal قطعی immutable |
| Payment به components/allocations | RESTRICT پس از finalize | پرداخت قطعی حذف نمی‌شود |
| Parent category به child category | RESTRICT | جلوگیری از حذف درخت دارای فرزند |
| Product به barcode/attribute | CASCADE فقط برای master فاقد سابقه یا draft؛ در غیر این صورت RESTRICT | داده مرجع قابل پاکسازی کنترل‌شده |
| Attachment به فایل | DB RESTRICT؛ حذف فیزیکی پس از بررسی reference count | جلوگیری از فایل یتیم |
| Audit/event history | NO ACTION/RESTRICT | تاریخچه هرگز cascade-delete نشود |

- `ON UPDATE CASCADE` برای UUID و کلیدهای هویتی ممنوع؛ شناسه پس از ایجاد تغییر نمی‌کند.
- FK enforcement در هر اتصال SQLite با `PRAGMA foreign_keys=ON` فعال و در startup با query صحت آن بررسی شود.
- تمام تاریخ‌های شمسی علاوه بر CHECK اجزای عددی، در Domain با PersianDate معتبرسنجی شوند.
- جدول‌های append-only با trigger از UPDATE/DELETE محافظت شوند؛ trigger فقط دفاع دوم است و مجوز حذف draft را با مسیر Use Case محدود نمی‌کند.

## 4. تفکیک حساب‌ها و نگاشت حسابداری

### 4.1 دو مفهوم مستقل

- `financial_accounts`: محل نگهداری یا وضعیت تسویه وجه؛ مانند صندوق نقد، بانک، کارت‌خوان در راه، چک دریافتنی، چک پرداختنی، اعتبار شخص و پیش‌پرداخت.
- `ledger_accounts` (یا نام فعلی `accounts`): سرفصل دفترکل دوطرفه؛ مانند موجودی کالا، دریافتنی مشتری، پرداختنی تأمین‌کننده، فروش، تخفیف فروش، COGS، هزینه و مالیات.

این دو جدول نباید ادغام شوند. یک financial account با نقش مشخص به ledger account نگاشت می‌شود؛ مانده آن از رویدادهای تسویه و journal قابل تطبیق است.

### 4.2 نگاشت نسخه‌بندی‌شده

ساختار منطقی:

- `account_mapping_versions(id,store_id,version,status,effective_jy/effective_jm/effective_jd,created_at_utc_us)`
- `account_mappings(id,store_id,mapping_version_id,event_type,posting_role,ledger_account_id,financial_account_type,required,created_at_utc_us)`
- UNIQUE روی `(store_id,mapping_version_id,event_type,posting_role)`.
- FK مرکب به mapping version و ledger account.
- نسخه منتشرشده immutable است؛ تغییر نگاشت، نسخه جدید می‌سازد.
- هر journal entry، شناسه mapping version و checksum آن را snapshot می‌کند.
- finalize در صورت نبود mapping لازم، account غیرفعال، دوره بسته یا حساب ناسازگار باید fail شود؛ fallback به حساب پیش‌فرض خاموش ممنوع است.
- seed اولیه باید برای تمام رویدادهای Stage 1 پوشش کامل داشته باشد؛ هیچ سند مالی نباید به‌صورت silent بدون journal finalize شود.

### 4.3 کنترل journal

- journal ابتدا draft است؛ header و lines در یک transaction ساخته می‌شوند.
- هر line دارای `store_id`، `journal_entry_id`، `ledger_account_id`، `debit_rial`، `credit_rial` و ابعاد اختیاری شخص/کالا/انبار است.
- هر خط دقیقاً یکی از debit یا credit را به مقدار مثبت دارد؛ هر دو صفر یا هر دو مثبت نامعتبر است.
- مجموع بدهکار و بستانکار با integer arithmetic و overflow check برابر باشد.
- journal posted حداقل یک خط بدهکار و یک خط بستانکار داشته باشد.
- پس از posted، header و lines immutable هستند؛ reversal فقط با journal جدید و FK به journal اصلی.
- unique idempotency برای هر posting effect تعریف شود تا یک event نتواند دوبار journal هم‌نوع بسازد.
- هر journal به business_event و financial_period و mapping_version معتبر FK دارد.

## 5. پرداخت، تخصیص و تسویه

### 5.1 مرز داده

- `payments` نماینده دستور دریافت/پرداخت است.
- `payment_components` ابزار یا جزء واقعی پرداخت است: cash، card، bank transfer، cheque، credit.
- `financial_accounts` محل نگهداری/تسویه هر جزء را مشخص می‌کند.
- `payment_allocations` مبلغ را به invoice/installment/debt/credit یا refund تخصیص می‌دهد.
- `payment_settlement_events` تغییر وضعیت تسویه را ثبت می‌کند و append-only است.

هر payment component می‌تواند چند allocation داشته باشد؛ مجموع allocation از مبلغ قابل تخصیص component بیشتر نمی‌شود. مبالغ تخصیص‌نیافته باید به‌صراحت در حساب واسط/اعتبار/اضافه‌پرداخت باقی بمانند و نباید حذف یا درآمد تلقی شوند.

### 5.2 جریان‌های اجباری

| عملیات | بدهکار | بستانکار / اثر |
|---|---|---|
| دریافت نقد مشتری | صندوق نقد | دریافتنی مشتری |
| دریافت کارت | کارت‌خوان در راه | دریافتنی مشتری |
| واریز batch کارت‌خوان | بانک | کارت‌خوان در راه |
| دریافت چک | چک دریافتنی | دریافتنی مشتری |
| وصول چک | بانک | چک دریافتنی |
| برگشت چک دریافتی | دریافتنی مشتری | چک دریافتنی/حساب واسط برگشت |
| پرداخت نقد به تأمین‌کننده | پرداختنی تأمین‌کننده | صندوق نقد |
| صدور چک پرداختی | پرداختنی تأمین‌کننده | چک پرداختنی |
| پاس‌شدن چک صادره | چک پرداختنی | بانک |
| اعتبار مشتری | حساب بدهی/اعتبار مشتری | منبع وجه طبق رویداد |
| پیش‌پرداخت تأمین‌کننده | پیش‌پرداخت تأمین‌کننده | منبع وجه |

جزئیات ثبت برگشت چک و هزینه بانکی باید با event مستقل و mapping صریح انجام شود؛ برگشت چک، فروش اصلی را حذف نمی‌کند. کارت‌خوان هرگز cashbox نیست.

### 5.3 Stage 1 محدودسازی

- تسویه کارت‌خوان در نسخه اول به ثبت دستی batch و ثبت واریز بانکی محدود شود؛ اتصال API بانکی خارج از دامنه است.
- endorsement چک در Stage 1 فعال نشود؛ چک فقط دریافت، واگذاری به بانک/وصول، پاس یا برگشت شود. اگر انتقال چک به شخص ثالث نیاز شد، event مستقل در Stage بعدی اضافه شود.
- اطلاعات سررسید چک از روز اول ذخیره شود؛ گزارش فهرست سررسید و هشدار ساده در دامنه Stage 1 باشد، نه مدیریت پیشرفته وصول.
- تخصیص oldest-first صرفاً پیشنهاد خودکار باشد؛ کاربر پیش از finalize بتواند تخصیص را اصلاح کند. الگوریتم نباید تخصیص را بدون نمایش و تأیید قطعی کند.

این محدودسازی‌ها از اضافه‌شدن integration بانکی و گردش پیچیده چک به هسته نسخه اول جلوگیری می‌کند؛ قواعد حسابداری بالا همچنان برقرارند.

## 6. دوره مالی و تاریخ مؤثر

- قرارداد واحد دوره: بازه بسته `[start_date, end_date]` بر اساس تاریخ شمسی.
- هر period دارای start و end شمسی و status است؛ بازه‌های یک store نباید overlap داشته باشند.
- overlap با trigger و transaction کنترل شود؛ unique index به‌تنهایی کافی نیست.
- هر event مالی با تاریخ مؤثر خود به دقیقاً یک دوره واجد شرایط متصل می‌شود.
- posting و close در transactionهای write-serialized انجام می‌شوند؛ close قبل از commit، نبود posting نیمه‌تمام و تطبیق journal را کنترل می‌کند.
- پس از close، عملیات عادی در آن دوره رد می‌شود.
- اصلاح در نخستین دوره باز با event/journal جدید و ارجاع به دوره و سند اصلی انجام می‌شود (D-115).
- بازگشایی فقط با مجوز، دلیل، actor و audit event مجاز است.
- timestamp سیستمی UTC معیار انتخاب دوره نیست؛ تاریخ مؤثر شمسی معیار است.

## 7. شماره‌گذاری، retry و idempotency

- UUID هویت سند است؛ شماره نمایشی کلید داخلی نیست.
- sequence per store/document_type در همان transaction نهایی‌سازی رزرو و مصرف می‌شود.
- rollback قبل از commit شماره‌ای مصرف نمی‌کند؛ سند شماره‌دار و سپس باطل‌شده شماره را حفظ می‌کند.
- هر فرمان نهایی‌سازی دارای idempotency key پایدار است.
- همان key و payload hash برابر: همان نتیجه قبلی؛ همان key و hash متفاوت: conflict.
- تغییر prefix/width/reset policy نسخه‌بندی شود و شماره‌های قبلی دست‌نخورده بمانند.
- شماره reset‌شده باید دامنه یکتایی مشخص داشته باشد؛ unique constraint روی (store_id, document_type, numbering_period, serial_number) اعمال شود.

**قاعده اجرایی پیشنهادی:** reset خودکار شماره در Stage 1 غیرفعال باشد؛ شماره پیوسته در هر نوع سند با prefix اختیاری و width ثابت کافی است. فعال‌سازی reset سالانه/ماهانه نیازمند تصمیم مستقل و تست migration است.

## 8. قرارداد میانگین موزون (WAC)

### 8.1 محدوده و داده

- cost pool مشترک کل فروشگاه طبق D-111؛ هر انبار در Stage 1 فقط در همان pool است.
- `stock_cost_events` append-only؛ دارای business_event_id، product_id، effective Persian date، stable sequence، quantity/value delta، algorithm_version، reverses_event_id و idempotency key.
- unique sequence در scope `store_id + cost_pool_id + product_id`.
- `stock_cost_snapshots` نسخه‌دار و مشتق‌شده؛ شامل آخرین event، quantity، inventory value، sequence و checksum.
- `stock_cost_recalculation_runs/items` ورودی، بازه، checksum، وضعیت staging/stale/completed، before/after و adjustment reference را نگه می‌دارند.
- quantity/value snapshot پس از هر event باید با replay همان eventها reconcile شود.

### 8.2 ترتیب رخداد

ترتیب پیشنهادی: تاریخ مؤثر شمسی، سپس sequence قطعی زمان finalize، سپس event UUID فقط tie-break دفاعی. Sequence در retry، restore و replay تغییر نمی‌کند. رخداد backdated در تاریخ مؤثر خود قرار می‌گیرد؛ preview باید روشن کند که رخداد هم‌روز دیرثبت‌شده بعد از رخدادهای قبلاً قطعی‌شده همان روز قرار می‌گیرد.

این قرارداد فعلاً **پیشنهاد فنی** است؛ موافقت اولیه گفتگو به‌تنهایی آن را به تصمیم مصوب D تبدیل نمی‌کند.

### 8.3 برگشت و اصلاح

- برگشت فروش به cost_at_sale اصلی متصل است؛ بهای روز برگشت جایگزین نمی‌شود.
- برگشت خرید از موجودی مخلوط، خودکار finalize نمی‌شود تا روش انتساب/ارزش‌گذاری تأیید شود؛ preview باید محدودیت را نمایش دهد.
- تعدیل مثبت بدون خرید تا تعیین ارزش ورودی و حساب مقابل، در مسیر عادی قطعی نشود.
- کاهش موجودی فقط با موجودی کافی و ارزش‌گذاری طبق میانگین جاری مجاز است.
- انتقال بین انبارها دو stock movement متقارن دارد و cost pool کل را تغییر نمی‌دهد.
- خرید backdated یا landed cost دیررس، replay را stale می‌کند؛ snapshot جدید در staging محاسبه می‌شود. journalهای posted قبلی rewrite نمی‌شوند؛ اختلاف با سند تعدیلی در دوره باز ثبت می‌شود.
- replay فقط پس از کنترل checksum ورودی و تأیید preview منتشر می‌شود؛ pointer snapshot فعال و adjustmentها در commit نهایی واحد تغییر می‌کنند.
- موجودی منفی طبق D-116 در Stage 1 ممنوع باقی می‌ماند.

## 9. Precision، rounding و دامنه عددی

- پول: integer Rial؛ هیچ REAL/DOUBLE در محاسبه مالی.
- مقدار کالا: integer scaled با precision قفل‌شده پس از اولین stock movement قطعی.
- سقف precision کالا برای Stage 1 برابر ۶ رقم اعشار به‌عنوان حد فنی اولیه؛ پیش از DDL با کالاهای واقعی (وزنی/طولی/حجمی) benchmark شود. اگر واحدی دقت بیش از ۶ لازم دارد، migration متوقف و precision global افزایش یابد؛ گردکردن بی‌صدا ممنوع.
- conversion ratio به‌صورت numerator/denominator مثبت و canonical (کسر ساده‌شده) ذخیره شود.
- تبدیل واحد فقط در صورت نمایش دقیق در precision پایه پذیرفته شود؛ باقی‌مانده غیرصفر رد شود مگر تصمیم rounding صریح وجود داشته باشد.
- rounding فقط در نقاط تعریف‌شده محاسبه و در سند snapshot می‌شود؛ باقیمانده ریالی اقساط طبق D-107 به قسط آخر تخصیص می‌یابد.
- ضرب، جمع، تقسیم و serialization با overflow check در Domain انجام شود. مقدارهای خارج از دامنه integer پشتیبانی‌شده رد شوند؛ هیچ clamp یا wrap مجاز نیست.
- پیش از Web، مسیر BigInt/decimal string برای اعداد بزرگ باید جداگانه آزمون شود.

## 10. ماتریس مرز تراکنش‌ها

| Use case | داده‌هایی که باید با هم commit شوند |
|---|---|
| Finalize sale | event/document/lines + شماره + stock movements + WAC events/snapshot + COGS + receivable/payment allocations + journal + audit |
| Finalize purchase | event/document/lines + شماره + stock movements + WAC events/snapshot + inventory/landed cost + payable/payment allocations + journal + audit |
| Customer receipt | payment + components + allocations + financial account events + journal + idempotency receipt + audit |
| Supplier payment | payment + components + allocations + settlement events + journal + audit |
| Card batch settlement | settlement event + clearing reduction + bank increase + journal + audit |
| Cheque bounce | cheque state event + reversal/receivable reopen + journal + audit؛ بدون حذف invoice |
| Sales return | return event/lines + original line cumulative cap + stock movement/quarantine destination + cost reversal + refund/credit + journal + audit |
| Purchase return | return event/lines + original purchase cap + stock/WAC reversal + payable/refund + journal + audit |
| Warehouse transfer | transfer root + paired movements + per-warehouse balance validation + audit؛ بدون WAC pool delta |
| Cash expense | expense event + cash component + expense journal + cash movement + audit |
| Period close | period lock + control report/checksum + close audit؛ جلوگیری از race با posting |
| WAC replay publish | verified run + new snapshot pointer + adjustments/journals + audit؛ هیچ partial active state |

برای replay بزرگ، staging می‌تواند چند تراکنش داشته باشد؛ فقط انتشار نسخه فعال و اثرهای مالی در commit نهایی واحد انجام می‌شود. در SQLite باید write serialization و کنترل stale input صریح باشد.

## 11. قیود و ایندکس‌های لازم در DDL

حداقل موارد زیر باید در migration نهایی پیاده شوند:

- تمام FKهای مرکب `(store_id,id)` برای داده store-scoped.
- UNIQUE `(store_id,id)` روی هر parent store-scoped که فرزند به آن ارجاع می‌دهد.
- UNIQUE `(store_id,idempotency_key)` با سیاست NULL صریح و index جزئی برای keyهای غیر NULL.
- UNIQUE برای stable sequence در scope تعریف‌شده.
- UNIQUE برای شماره سند در scope نوع و دوره شماره‌گذاری.
- partial unique index برای یک انبار پیش‌فرض فعال، یک barcode اصلی برای هر کالا، و کد/بارکد غیر NULL.
- CHECK برای وضعیت‌ها، مبلغ مثبت/غیرمنفی، دقیقاً یک سمت بدهکار/بستانکار، numerator/denominator، تاریخ و precision.
- trigger جلوگیری از UPDATE/DELETE روی event، stock movement، payment settlement، journal posted و audit قطعی.
- trigger و transaction برای overlap دوره‌ها، balance/cumulative return و تغییر lifecycle.
- indexهای جست‌وجو بر اساس store/date/status، product/effective date/sequence، person/date، account/date و document number.
- هیچ ON DELETE CASCADE روی رکورد قطعی مالی/انباری/حسابرسی وجود نداشته باشد.

## 12. سیاست‌های Stage 1 که باید در پیاده‌سازی enforce شوند

- موجودی منفی خاموش و بدون کنترل UI برای فعال‌سازی (D-116).
- cost pool مشترک کل فروشگاه (D-111).
- پول integer Rial و نمایش پیش‌فرض تومان (D-103).
- تاریخ تجاری شمسی date-only و UTC برای زمان سیستم (D-106).
- ثبت اضافه‌پرداخت فقط طبق انتخاب صریح D-110؛ درآمد محسوب نمی‌شود.
- ثبت دفترکل دوطرفه برای همه رویدادهای مالی قطعی (D-114).
- دوره ماهانه پیش‌فرض، بازه سفارشی مجاز، اصلاح دوره بسته طبق D-115.
- رمزنگاری DB و backup مطابق D-112/D-113؛ کلید/گذرواژه هرگز در DB تنظیمات یا log قرار نگیرد.
- فقط هزینه نقدی ساده و پرداخت‌شده در Stage 1 طبق D-097؛ ماژول هزینه جامع در Stage 2.

## 13. موارد محصولی/فنی باقیمانده و پیش‌فرض محافظه‌کارانه

این موارد باید در دفتر تصمیم‌ها یا ADR جداگانه تأیید شوند؛ درج پیشنهاد در این سند به معنی تصویب نیست.

| موضوع | پیش‌فرض محافظه‌کارانه برای Stage 1 | شرط بازشدن |
|---|---|---|
| ترتیب رخداد هم‌روز WAC | finalize sequence؛ preview شفاف | تأیید مالک محصول |
| برگشت خرید از موجودی مخلوط | توقف finalize و درخواست تعیین تکلیف دستی | قاعده ارزش‌گذاری مصوب |
| تعدیل مثبت شمارش | draft تا تعیین ارزش و حساب مقابل | mapping و سیاست مصوب |
| اصلاح COGS تاریخی | adjustment در نخستین دوره باز، بدون rewrite journal | تأیید سناریو و گزارش |
| تسویه کارت‌خوان | batch دستی و واریز بانکی دستی | تست تطبیق و workflow |
| endorsement چک | خارج Stage 1 | نیاز محصول و state machine |
| سررسید چک | ذخیره و گزارش ساده Stage 1 | بدون اتصال بانکی |
| تخصیص پرداخت | پیشنهاد oldest-first با امکان اصلاح | تأیید پیش از finalize |
| reset شماره سند | خاموش؛ شماره پیوسته | تصمیم شماره‌گذاری و تست |
| precision > 6 | رد تا بازنگری سراسری precision | داده واقعی و benchmark |
| کالای معیوب/قرنطینه | وضعیت/مقصد جدا؛ هرگز موجودی قابل فروش تلقی نشود (D-003) | طراحی stock status/location |

### 13.1 Spike فنی اجباری

پیش از انتخاب dependency و اجرای migration:

1. آزمون Drift و SQLite روی Android target و حداقل نسخه Android پشتیبانی‌شده.
2. بررسی واقعی SQLCipher: نگهداری، مجوز، سازگاری native، export/backup و rotation کلید.
3. benchmark Argon2id و AES-256-GCM روی دستگاه‌های هدف و فرمت backup versioned.
4. آزمون integer overflow در Dart و SQLite، مقدارهای مرزی و serialization.
5. آزمون crash/kill در میانه migration و restore.
6. آزمون FK enforcement در تمام connectionها و triggerها.
7. آزمون concurrency برای finalize، برگشت، شماره‌گذاری، period close و idempotency.

## 14. ترتیب ساخت migration

1. PRAGMA و app metadata؛ جداول global reference.
2. stores و تنظیمات؛ warehouses؛ persons و products؛ category/unit/brand.
3. business_events، documents، document_lines و subtypeها.
4. financial_periods و numbering_sequences.
5. financial_accounts و ledger_accounts؛ mapping versions.
6. stock movements، cost pools/events/snapshots/recalculation staging.
7. payments/components/allocations/settlement events و cheque state.
8. journal entries/lines و posting guards.
9. attachments/audit events.
10. indexes، CHECKs، partial indexes، triggers و views.
11. seedهای پایه و account mapping نسخه ۱.
12. migration validation، foreign_key_check، integrity_check و reconciliation tests.

هر migration باید نسخه schema را فقط در انتهای موفقیت به‌روزرسانی کند. اجرای مجدد migration باید یا idempotent باشد یا با تشخیص نسخه دقیقاً متوقف شود؛ نیمه‌اجرای migration نباید نسخه جدید را اعلام کند.

## 15. معیار خروج نهایی پیش از کدنویسی

- [ ] همه FKهای polymorphic حذف و ریشه‌های event/line پیاده شده‌اند.
- [ ] همه FKهای store-scoped مرکب‌اند و cross-store reference با تست رد می‌شود.
- [ ] mapping نسخه‌دار برای تمام eventهای Stage 1 seed و validate شده است.
- [ ] ماتریس جریان پرداخت، چک و تسویه به journalهای balanced تبدیل شده است.
- [ ] WAC با سناریوهای A تا G و replay deterministic آزمون شده است.
- [ ] policy برگشت خرید، تعدیل مثبت و same-day ordering تعیین تکلیف شده است.
- [ ] period overlap، close/post race و backdated posting آزمون شده است.
- [ ] numbering، idempotency و retry تحت crash آزمون شده است.
- [ ] DDL کامل شامل CHECK/FK/unique/partial index/trigger آماده است.
- [ ] Drift/SQLite/SQLCipher spike و backup/restore انجام شده است.
- [ ] migration واقعی و تست اجرایی روی fixture اجرا شده است.

## 16. وضعیت اعتبارسنجی این نسخه

- این سند یکپارچگی منطقی و قرارداد پیاده‌سازی را مشخص می‌کند.
- هنوز DDL اجرایی تولید نشده است.
- هنوز migration روی SQLite اجرا نشده است.
- هنوز تست Flutter/Drift/SQLCipher یا benchmark دستگاه اجرا نشده است.
- تا تکمیل معیارهای بخش 15، وضعیت کار «طراحی تکمیلی» است، نه «آماده انتشار».
