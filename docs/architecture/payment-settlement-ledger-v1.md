# طراحی پرداخت، ابزار دریافت/پرداخت و تسویه دفترکل — نسخه ۱


> **وضعیت و تقدم اسناد — 2026-11-06:** این سند بخشی از بسته طراحی تاریخی PR #2 است و به‌تنهایی مشخصات اجرایی جاری محسوب نمی‌شود. تصمیم‌های مالک در `docs/decisions/decisions.md`، به‌ویژه D-117 تا D-126، بر هر پیشنهاد یا «تصمیم باز» قدیمی در این سند مقدم‌اند. مبنای فعلی ساختار و قیود SQLite، migrationهای شماره‌گذاری‌شده `database/migrations/0001` تا `0020` و راهنمای `database/README.md` است. مواردی از این سند که با تصمیم‌های مصوب یا migrationهای فعلی ناسازگارند، صرفاً سابقه طراحی‌اند و نباید مبنای پیاده‌سازی قرار گیرند. به‌طور مشخص، گردش‌کار پایه واگذاری/ظهرنویسی چک دریافتی در Stage 1 طبق D-122 در دامنه است؛ پیشنهاد قدیمیِ خارج‌دانستن آن از Stage 1 منسوخ است. مسئولیت‌های محاسباتی و تراکنشی باقی‌مانده در مستندات تحویل دیتابیس ثبت شده‌اند.


- تاریخ: 2026-11-04
- وضعیت: پیشنهاد فنی تکمیلی برای بازبینی؛ تصمیمات مالی مصوب D-110 و D-114 حفظ می‌شوند.
- دامنه: Stage 1، تک‌فروشگاه، آفلاین، SQLite، ریال صحیح، تاریخ کسب‌وکاری شمسی.
- اسناد مرتبط: `database-schema-v1.md`، `database-schema-v1-review.md`، D-103، D-110، D-114، D-115.

## 1. مسئله و اصل طراحی

سه مفهوم باید مستقل باشند:

1. **Payment instruction / transaction**: دریافت یا پرداختی که کاربر ثبت کرده است؛ جهت، مبلغ، تاریخ و طرف حساب دارد.
2. **Instrument / channel**: شیوه یا ابزار اجرای وجه؛ نقد، کارت‌خوان، انتقال بانکی، چک، اعتبار/تهاتر و غیره.
3. **Settlement account / custody account**: محل حسابداری وجه در هر مرحله؛ صندوق نقد، بانک، وجوه در راه کارت‌خوان، چک دریافتنی/پرداختنی، اعتبار شخص یا حساب واسط.

روش پرداخت به‌تنهایی تعیین نمی‌کند وجه در کدام حساب بنشیند. هر جزء پرداخت باید دقیقاً یک حساب/مسیر تسویه معتبر داشته باشد. «کارت‌خوان» صندوق نقدی نیست؛ تا زمان تسویه بانکی در حساب وجوه در راه می‌ماند. ابزار پرداخت نیز با allocation به بدهی/قسط یکی نیست.

## 2. واژگان و invariantها

- Payment: رخداد دریافت/پرداخت با مبلغ کل و جهت.
- Component: جزء مستقل یک پرداخت ترکیبی.
- Instrument: ابزار/کانال اجرای جزء.
- Settlement account: حساب دارایی/بدهی‌ای که وضعیت وجه را نشان می‌دهد.
- Allocation: تخصیص مبلغ پرداخت به فاکتور، قسط، حساب اعتباری یا پیش‌پرداخت.
- Settlement event: رویداد انتقال وجه از یک وضعیت/حساب به وضعیت دیگر.
- Journal: ثبت دوطرفه immutable متناظر با رخداد مالی.

Invariantهای الزامی:

1. مجموع componentهای تأییدشده دقیقاً برابر مبلغ payment است.
2. مجموع allocation و مانده تخصیص‌نیافته دقیقاً برابر مبلغ payment است؛ هیچ جزء مبلغی گم یا دوباره تخصیص داده نمی‌شود.
3. جمع allocationهای یک payment از مبلغ همان payment بیشتر نیست.
4. یک component در هر لحظه فقط یک وضعیت تسویه جاری دارد؛ تغییر وضعیت با event جدید است، نه overwrite تاریخچه.
5. انتقال از clearing به bank، درآمد یا دریافت جدید نیست؛ فقط جابه‌جایی بین حساب‌های دارایی است.
6. دریافت/پرداخت به طرف حساب، بدهی/مطالبه را تسویه می‌کند؛ allocation به فاکتور مشخص می‌کند کدام بدهی تسویه شده است.
7. ثبت وجه، allocation و journal متناظر در یک تراکنش اتمیک انجام می‌شود؛ هر failure کل عملیات را rollback می‌کند.
8. هر journal posted متوازن، immutable و idempotent است.
9. هیچ جزء غیرنقدی cash movement تولید نمی‌کند.
10. اضافه‌پرداخت طبق D-110 اعتبار شخص یا بدهی مستقل فروشگاه است و هرگز درآمد نیست.

## 3. مدل داده پیشنهادی

### 3.1 پرداخت و جزء پرداخت

`payments` حداقل:
- `id, store_id, document_id NULL, direction(in|out), person_id NULL`
- `payment_jy/jm/jd, amount_rial, status(draft|confirmed|reversed)`
- `idempotency_key, payload_checksum, confirmed_at_utc_us, created_at_utc_us`

`payment_components`:
- `id, store_id, payment_id, line_no`
- `instrument_type(cash|card_terminal|bank_transfer|cheque|credit|other)`
- `amount_rial, currency_code='IRR'`
- `source_account_id` یا `initial_settlement_account_id` اجباری بر اساس نوع ابزار
- `instrument_reference, terminal_id_snapshot, bank_reference`
- `cheque_id NULL, status`
- UNIQUE(`store_id,payment_id,line_no`)

قیدهای Domain:
- component amount مثبت باشد.
- برای cash، cashbox مشخص و فعال باشد.
- برای card_terminal، terminal/merchant profile و حساب clearing مقصد مشخص باشد.
- برای bank_transfer، حساب بانکی/مرجع تراکنش مشخص باشد.
- برای cheque، cheque record و جهت received/issued با جهت payment سازگار باشد.
- credit فقط در صورت وجود مانده اعتباری قابل مصرف و با ثبت کاهش همان مانده مجاز باشد.
- `other` بدون mapping صریح حسابی اجازه finalize نداشته باشد.

### 3.2 حساب‌های نگهداری/تسویه

`financial_accounts` (یا گسترش accounts با subtype):
- `id, store_id, account_code, display_name`
- `kind(cashbox|bank|card_clearing|cheques_receivable|cheques_payable|person_credit|supplier_advance|overpayment_liability|other_clearing)`
- `ledger_account_id` FK به accounts
- `is_active, created_at_utc_us`

هر حساب مالی به یک حساب دفترکل نگاشت می‌شود. مانده قابل‌نمایش از journal posted یا event ledger قابل reconcile محاسبه می‌شود؛ مانده دستی منبع حقیقت نیست.

`bank_accounts`:
- `id, store_id, financial_account_id, bank_name, account_holder_snapshot, account_number_ciphertext_or_token, iban_ciphertext_or_token, is_active`
- داده حساس بانکی نباید در audit payload یا log درج شود. در صورت عدم وجود نیاز واقعی به نگهداری شماره کامل، فقط نام مستعار و چهار رقم پایانی ذخیره شود.

`cashboxes` همچنان صندوق فیزیکی است و به financial_account متناظر متصل می‌شود. کارت‌خوان به صندوق وصل نمی‌شود.

### 3.3 تخصیص پرداخت

`payment_allocations`:
- `id, store_id, payment_id, payment_component_id NULL`
- `target_type(invoice|installment|person_credit|overpayment_pending|supplier_advance|unapplied)`
- FK اختصاصی به target یا root registry enforceable؛ از polymorphic reference بدون FK واقعی پرهیز شود.
- `amount_rial, created_at_utc_us, reverses_allocation_id NULL`

اگر target_type برابر invoice/installment است، سند/قسط و شخص باید با جهت پرداخت سازگار باشند. تخصیص به یک قسط نباید از مانده قسط پس از کسر تخصیص‌های قطعی تجاوز کند. تخصیص به فاکتور نیز نباید از مانده قابل‌تسویه بیشتر شود مگر مازاد به‌طور صریح با D-110 تعیین تکلیف شود.

مبلغ تخصیص‌نیافته نباید صرفاً با نبود allocation نمایش داده شود؛ باید به یکی از انواع اعتبار/پیش‌پرداخت/اضافه‌پرداخت/مانده تخصیص‌نیافته مجاز تبدیل و حساب مقابل آن ثبت شود.

### 3.4 رویدادهای تسویه

`payment_settlement_events` append-only:
- `id, store_id, component_id, event_type`
- `from_financial_account_id NULL, to_financial_account_id NULL`
- `amount_rial, effective_jy/jm/jd, recorded_at_utc_us`
- `source_reference, idempotency_key, journal_entry_id`
- `reverses_event_id NULL`

برای هر انتقال، حساب مبدأ و مقصد مشخص و مبلغ مثبت است. مجموع انتقال‌ها نباید از مانده component در حساب مبدأ تجاوز کند. رویداد برگشت/اصلاح با event معکوس جدید ثبت می‌شود.

## 4. حسابداری ابزارها و جریان وجه

### 4.1 دریافت نقدی مشتری

هنگام تأیید:
- بدهکار: صندوق نقد
- بستانکار: دریافتنی مشتری یا حساب مقصد allocation (بسته به الگوی posting پرداخت)

فروش و دریافت وجه دو رویداد مستقل‌اند: فروش درآمد و دریافتنی/وجه را ثبت می‌کند؛ پرداخت بعدی فقط دریافتنی را تسویه می‌کند. اگر فروش نقدی در یک فرمان ثبت شود، دو journal event می‌توانند در همان transaction ساخته شوند، اما باید source event و idempotency مستقل و رابطه سندی روشن داشته باشند.

### 4.2 دریافت کارت‌خوان

هنگام تأیید تراکنش کارت:
- بدهکار: وجوه در راه کارت‌خوان (clearing)
- بستانکار: دریافتنی مشتری

هنگام تسویه بانکی:
- بدهکار: بانک
- بستانکار: وجوه در راه کارت‌خوان

کارمزد پذیرنده:
- بدهکار: هزینه کارمزد بانکی
- بستانکار: بانک یا clearing طبق صورتحساب و زمان کسر واقعی.

مبلغ تسویه خالص باید با مبلغ ناخالص تراکنش و کارمزد reconcile شود. تسویه جزئی چند تراکنش در یک واریز بانکی باید با چند settlement allocation به همان bank batch قابل ردیابی باشد.

### 4.3 انتقال بانکی

در صورت مشاهده و تأیید تراکنش:
- بدهکار: بانک مقصد
- بستانکار: دریافتنی مشتری (برای دریافت) یا بانک/صندوق مبدأ (برای پرداخت).
اگر انتقال در وضعیت pending ثبت شود، ابتدا در حساب انتقال در راه ثبت و هنگام تأیید بانک به مقصد منتقل شود. برنامه نباید انتقال صرفاً واردشده توسط کاربر را بدون وضعیت/مدرک به‌عنوان تسویه قطعی بانکی فرض کند.

### 4.4 چک دریافتی

هنگام دریافت چک:
- بدهکار: چک‌های دریافتنی
- بستانکار: دریافتنی مشتری یا حساب مقصد allocation.

وضعیت‌های پیشنهادی و انتقال‌های مجاز:
- received/pending → deposited (تحویل برای وصول)
- deposited → cleared/cashed (وصول موفق)
- received/deposited → bounced (برگشت)
- received → endorsed (واگذاری به شخص ثالث، فقط در صورت فعال بودن قابلیت)
- pending → cancelled فقط پیش از تحویل/مصرف و با دلیل.

در زمان واریز چک به بانک، انتقال حسابداری:
- بدهکار: چک‌های در جریان وصول/وجوه در راه بانکی
- بستانکار: چک‌های دریافتنی.

پس از وصول:
- بدهکار: بانک
- بستانکار: چک‌های در جریان وصول.

در برگشت چک:
- حساب وجه وصول‌نشده دوباره به چک دریافتنی/مطالبه از مشتری برمی‌گردد؛ دریافتنی مشتری با سند معکوس مرتبط باز می‌شود.
- کارمزد برگشت جداگانه ثبت می‌شود.
- برگشت چک نباید فروش را معکوس کند؛ فقط تسویه وجه را برمی‌گرداند.

### 4.5 چک صادره

هنگام صدور:
- بدهکار: پرداختنی تأمین‌کننده یا بدهی هدف
- بستانکار: چک‌های پرداختنی.

هنگام پاس‌شدن:
- بدهکار: چک‌های پرداختنی
- بستانکار: بانک.

هنگام برگشت/عدم پرداخت:
- بدهکار: چک‌های پرداختنی یا حساب بدهی بازشده طبق سند معکوس
- بستانکار: پرداختنی تأمین‌کننده/حساب مربوط؛ هزینه بانکی جدا.

صدور چک به معنی خروج وجه از بانک نیست؛ تا پاس‌شدن در چک‌های پرداختنی باقی می‌ماند.

### 4.6 اعتبار شخص، پیش‌پرداخت و اضافه‌پرداخت

- مصرف اعتبار مشتری: بدهکار بدهی اعتبار مشتری، بستانکار دریافتنی فاکتور.
- ایجاد اعتبار از دریافت اضافه: بدهکار وجه/clearing، بستانکار اعتبار مشتری.
- پیش‌پرداخت به تأمین‌کننده: بدهکار پیش‌پرداخت تأمین‌کننده، بستانکار وجه/clearing.
- مصرف پیش‌پرداخت در خرید: بدهکار پرداختنی تأمین‌کننده، بستانکار پیش‌پرداخت.
- اضافه‌پرداخت مستقل: بدهکار وجه/clearing، بستانکار بدهی اضافه‌پرداخت مستقل.
- بازپرداخت مازاد: بدهکار بدهی اضافه‌پرداخت، بستانکار وجه.
- هیچ یک از موارد بالا درآمد یا هزینه نیستند مگر رویداد اقتصادی مستقل و mapping مصوب وجود داشته باشد.

## 5. چرخه عمر و state machine چک

هر cheque باید یک وضعیت جاری مشتق‌شده از eventهای append-only داشته باشد؛ وضعیت جاری cache است و با event history تطبیق داده می‌شود.

فیلدهای تکمیلی:
- `direction, person_id, cheque_number, bank_key, branch_snapshot, amount_rial`
- `due_jy/jm/jd, received_or_issued_jy/jm/jd`
- `current_status, last_event_id, linked_payment_component_id`
- `reversal_of_cheque_id NULL`

قواعد:
1. received و issued دو جریان جدا هستند و stateهای مجازشان متفاوت است.
2. هر تغییر وضعیت actor/زمان/تاریخ مؤثر/reason و سند مرتبط دارد.
3. transition نامعتبر رد می‌شود؛ مثلاً cheque cashed نمی‌تواند دوباره deposited شود.
4. برگشت، رویداد جدید و سند حسابداری معکوس دارد؛ تاریخچه قبلی حذف نمی‌شود.
5. cheque amount، شماره و direction پس از صدور/دریافت قطعی immutable هستند؛ اصلاح با ابطال/چک جایگزین.
6. شماره چک به‌تنهایی unique سراسری نیست؛ uniqueness باید بر اساس بانک/شخص/حساب و در محدوده‌ای که محصول تعریف می‌کند اعمال شود.
7. endorsement تنها در صورت طراحی دریافت‌کننده، مسئولیت برگشت و زنجیره مالکیت فعال شود؛ در غیر این صورت در Stage 1 غیرفعال بماند.

## 6. پروتکل posting دفترکل

### 6.1 ورودی posting

هر فرمان posting باید شامل:
- `idempotency_key` پایدار
- `source_event_type + source_event_id`
- تاریخ مؤثر شمسی و تاریخ ثبت UTC
- `mapping_version_id`
- payload checksum
- actor و دلیل در عملیات اصلاحی.

### 6.2 الگوریتم اتمیک

1. اعتبارسنجی ساختاری draft و فعال‌بودن ماژول.
2. شروع SQLite write transaction؛ برای SQLite، serialization نویسنده و retry محدود برای SQLITE_BUSY با همان idempotency key.
3. خواندن دوباره نسخه draft، مانده هدف، allocationها، مانده حساب مالی و دوره مالی باز.
4. کنترل idempotency: اگر key قبلاً با همان checksum posted شده، نتیجه قبلی برگردد؛ اگر checksum متفاوت است conflict.
5. کنترل period open، account mapping فعال و مجاز، حساب‌های مقصد و ابعاد.
6. درج journal header در حالت draft و journal lines.
7. کنترل line count، debit total = credit total و مجموع > 0 با محاسبات integer و overflow guard.
8. درج payment component، allocation و settlement eventهای مرتبط و source links.
9. درج cash movement فقط برای component نقدی؛ ثبت clearing/bank/cheque در حساب‌های مالی و journal متناظر.
10. ثبت audit و شماره قطعی در همان تراکنش.
11. تبدیل journal به posted و payment به confirmed؛ triggerها پس از posted شدن تغییر خطوط/سرآیند را منع کنند.
12. commit؛ هر خطا rollback کامل.

هیچ journal posted ناقص یا نامتوازن نباید حتی برای لحظه‌ای قابل مشاهده باشد. قید توازن چندردیفی را نمی‌توان با CHECK ساده تضمین کرد؛ یک posting service واحد و trigger محافظ برای immutability لازم است.

### 6.3 ابطال و اصلاح

- journal posted حذف/ویرایش نمی‌شود.
- اصلاح با journal reversal و journal replacement در یک تراکنش یا workflow staging با commit نهایی اتمیک انجام می‌شود.
- سند اصلاحی به سند اصلی و journal اصلی ارجاع دارد و reason اجباری است.
- در دوره بسته، D-115 اعمال می‌شود: اصلاح در اولین دوره باز با پیوند به دوره/سند اصلی؛ بازگشایی فقط با مجوز مدیر و audit.
- idempotency key برای reversal مستقل است و به event اصلی لینک می‌شود؛ reversal تکراری ممنوع.

## 7. ماتریس سناریوهای مرجع

| سناریو | ثبت/انتظار حسابداری |
|---|---|
| فروش نسیه | Dr دریافتنی / Cr درآمد و مالیات؛ سپس Dr COGS / Cr موجودی |
| دریافت نقد برای فاکتور | Dr صندوق / Cr دریافتنی |
| دریافت کارت‌خوان | Dr کارت‌خوان در راه / Cr دریافتنی |
| تسویه کارت‌خوان | Dr بانک / Cr کارت‌خوان در راه |
| کارمزد کارت‌خوان | Dr هزینه کارمزد / Cr بانک یا clearing مطابق مدرک |
| دریافت چک | Dr چک دریافتنی / Cr دریافتنی |
| واریز چک | Dr چک در جریان وصول / Cr چک دریافتنی |
| وصول چک | Dr بانک / Cr چک در جریان وصول |
| برگشت چک | reversal تسویه؛ بازگشت دریافتنی مشتری |
| صدور چک | Dr پرداختنی / Cr چک پرداختنی |
| پاس چک صادره | Dr چک پرداختنی / Cr بانک |
| مصرف اعتبار مشتری | Dr اعتبار مشتری / Cr دریافتنی فاکتور |
| پیش‌پرداخت تأمین‌کننده | Dr پیش‌پرداخت / Cr وجه |
| اضافه‌پرداخت مستقل | Dr وجه / Cr بدهی اضافه‌پرداخت |
| بازپرداخت اضافه‌پرداخت | Dr بدهی اضافه‌پرداخت / Cr وجه |
| پرداخت ترکیبی | هر component به حساب ابزار خودش؛ مجموع برابر payment؛ allocation مستقل |
| برگشت بخشی از تخصیص | reversal allocation و journal متناسب، بدون حذف پرداخت مبدأ |

## 8. مواردی که در Stage 1 باید محدود شوند

- Endorsement چک و زنجیره انتقال مالکیت تا تکمیل طراحی حقوقی/عملیاتی غیرفعال بماند.
- تسویه گروهی کارت‌خوان و کارمزد پیچیده می‌تواند ابتدا با ثبت دستی batch و reconciliation ساده عرضه شود؛ import خودکار بانک مرحله بعد.
- ابزار `other` بدون account mapping مشخص نباید قابل finalize باشد.
- پرداخت چندارزی خارج از Stage 1؛ همه مبالغ IRR.
- پرداخت زمان‌بندی‌شده/درگاه آنلاین و پرداخت recurring خارج از Stage 1.
- هزینه‌های پرداخت‌نشده و workflow کامل AP خارج از Stage 1 طبق D-097؛ ولی حساب پرداختنی خرید و پرداخت به تأمین‌کننده لازم است.

## 9. معیارهای پذیرش

1. componentها دقیقاً با payment total برابر باشند؛ عدم توازن مانع finalize شود.
2. جمع allocation و باقیمانده تخصیص‌نیافته دقیقاً با مبلغ پرداخت reconcile شود.
3. allocation تکراری یا بیش از مانده invoice/installment رد شود؛ رقابت هم‌زمان نیز کنترل شود.
4. card terminal به cashbox movement منجر نشود.
5. دریافت کارت و تسویه بانکی دو event و دو journal قابل تطبیق باشند.
6. چک دریافتی هنگام دریافت وجه نقد محسوب نشود؛ فقط با وصول به bank balance منتقل شود.
7. برگشت چک، دریافتنی مشتری را بازگرداند، نه اینکه فروش را حذف کند.
8. چک صادره هنگام صدور مانده بانک را کم نکند؛ هنگام پاس‌شدن کم کند.
9. credit، supplier advance و overpayment هرگز به درآمد نگاشت نشوند.
10. retry با key/payload یکسان هیچ payment، allocation، settlement یا journal تکراری نسازد.
11. key یکسان با payload متفاوت conflict ایجاد کند.
12. journal posted متوازن و immutable باشد؛ مستقیم UPDATE/DELETE رد شود.
13. posting در دوره بسته رد شود، مگر مسیر مجاز D-115.
14. هر component و settlement event تا سند و journal source قابل trace باشد.
15. هر حساب مالی با مانده دفترکل reconcile شود؛ اختلاف گزارش شود و با دستکاری balance پنهان نشود.

## 10. شکاف‌های schema که باید پیش از DDL بسته شوند

1. افزودن financial_accounts و اتصال cashboxes/bank accounts به ledger accounts.
2. تفکیک instrument_type از initial/settlement account.
3. افزودن settlement events برای انتقال بین clearing، bank و cheque accounts.
4. افزودن idempotency key و payload checksum به payment commands و posting sources.
5. جایگزینی allocation polymorphic با FKهای واقعی/target tables یا root registry.
6. کامل‌کردن cheque state machine و تعریف جداگانه stateهای received/issued.
7. افزودن batch reconciliation برای تسویه کارت‌خوان.
8. افزودن posting batches و trigger/guardهای journal posted.
9. تعیین mapping seed اولیه و شرایط debit/credit برای هر event key.
10. روشن‌کردن whether payment document و receipt/payment source event یک root document واحدند تا source uniqueness و reversal بدون ابهام enforce شود.

## 11. پرسش‌های لازم برای تصمیم مالک محصول

این سند عمداً موارد زیر را مصوب نمی‌کند:
1. در Stage 1، تسویه کارت‌خوان به‌صورت ثبت دستی و تطبیق با واریز بانکی کافی است؟
2. endorsement چک در نسخه اول لازم است یا می‌توان آن را به Stage 2 موکول کرد؟
3. چک‌های دریافتی/صادره باید در گزارش سررسید و هشدارهای سررسید از روز اول پوشش داده شوند؟ (پیشنهاد فنی: بله، چون داده پایه و state machine در Stage 1 ثبت می‌شوند.)
4. هنگام ثبت پرداخت ترکیبی، تخصیص به فاکتور/قسط به‌صورت خودکار oldest-first پیش‌فرض باشد و امکان اصلاح دستی پیش از تأیید فراهم بماند؟ این با طرح موجود هم‌راستاست، اما باید در UI و Domain دقیق شود.

