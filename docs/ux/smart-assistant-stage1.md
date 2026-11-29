# UX: دستیار هوشمند محلی — Stage 1

**وضعیت:** جهت‌گیری معماری طبق D-132 تأیید شده؛ دامنه دقیق قابلیت‌ها و وایرفریم صفحه Draft است.
**پلتفرم:** Android-first، آفلاین‌محور، فارسی و RTL.
**منابع:** D-128، D-129، D-130، D-132، `dashboard-and-navigation.md` و اسناد گزارش/فروش/موجودی/مالی.

## 1. جایگاه محصول

دستیار هوشمند یک ماژول مستقل است، نه مجموعه‌ای از قابلیت‌های پراکنده یا یک چت‌بات تزئینی.

- صفحه مستقل دستیار از «بیشتر» قابل دسترسی است.
- کارت داشبورد خلاصه وضعیت و ورودی سریع به همان صفحه است.
- تنظیمات مدیریتی دستیار در Settings قرار می‌گیرد.
- خاموش‌کردن دستیار نباید فروش، موجودی، حسابداری، ثبت سند یا اعلان‌های ضروری سیستم را از کار بیندازد.
- دستیار منبع مستقل حقیقت مالی/موجودی نیست؛ فقط داده معتبر ماژول مالک را می‌خواند و توضیح می‌دهد.

## 2. معماری نسخه اول

نسخه اول بر موتور قواعد محلی و تحلیل داده ساخت‌یافته تکیه می‌کند:
- آفلاین و بدون نیاز به حساب یا سرویس ابری کار می‌کند.
- محاسبه مالی یا موجودی را در UI یا موتور دستیار دوباره پیاده‌سازی نمی‌کند؛ نتیجه را از ماژول مالک دریافت می‌کند.
- پیام هر هشدار/پیشنهاد باید منبع، زمان، اولویت، دلیل و مقصد اقدام داشته باشد.
- موتور قواعد باید قابل تست، نسخه‌بندی و مستقل از رابط کاربری باشد.
- مدل زبانی محلی (LLM) در Stage 1 قابلیت الزامی یا پیش‌فرض نیست؛ افزودن آن در آینده به ارزیابی حافظه، CPU، فضای ذخیره‌سازی، باتری و سازگاری گوشی نیاز دارد.
- اتصال احتمالی آینده به مدل ابری فقط با رضایت صریح، توضیح داده‌های ارسالی و کنترل حریم خصوصی قابل بررسی است؛ پیش‌فرض آفلاین باقی می‌ماند.

## 3. قابلیت‌های پیشنهادی Stage 1

این فهرست دامنه پیشنهادی برای اعتبارسنجی است؛ هر مورد فقط در صورت وجود داده معتبر و موتور مالک فعال می‌شود:

| قابلیت | رفتار و محدودیت |
|---|---|
| هشدار موجودی کم | از آستانه معتبر کالا/محل نگهداری؛ پیوند به فهرست فیلترشده |
| کالاهای بدون گردش/کم‌گردش | فقط با تعریف دوره و داده گردش معتبر؛ به‌عنوان پیشنهاد، نه هشدار قطعی |
| خلاصه پرفروش‌ها | از گزارش فروش معتبر و با بازه زمانی آشکار |
| چک‌های سررسید/برگشتی/در انتظار وصول | بر اساس وضعیت چرخه عمر چک و تاریخ معتبر |
| مغایرت و داده ناقص | فقط مواردی که ماژول مالک صریحاً به‌عنوان مغایرت/نیازمند بررسی علامت‌گذاری کرده است |
| یادآوری عملیات ناتمام | فقط بر اساس اسناد پیش‌نویس/عملیات باز قابل بازیابی |
| پرسش درباره داده فروشگاه | در Stage 1 فقط پرسش‌های محدود و ازپیش‌تعریف‌شده یا پاسخ‌های مبتنی بر گزارش‌های معتبر؛ مکالمه آزاد نیازمند ارزیابی جداگانه است |

پیش‌بینی فروش، پیشنهاد سفارش خرید مبتنی بر پیش‌بینی، تولید متن آزاد با LLM و اجرای فرمان طبیعی در دامنه پایه Stage 1 نیستند.

## 4. صفحه مستقل دستیار

### ساختار پیشنهادی

1. سربرگ «دستیار هوشمند» همراه با وضعیت فعال/غیرفعال و زمان آخرین تحلیل.
2. خلاصه وضعیت فروشگاه و شمار موارد نیازمند توجه.
3. فیلتر/تب‌های هشدارها، یادآوری‌ها و پیشنهادها.
4. فهرست پیام‌ها با دلیل، منبع و تاریخ.
5. اقدام مرتبط مانند «مشاهده کالاها»، «مشاهده چک» یا «بازکردن گزارش».
6. بخش پرسش‌های سریع فقط برای پرسش‌های پشتیبانی‌شده و داده‌های معتبر Stage 1.

### کارت پیام

هر پیام حداقل شامل:
- نوع: هشدار، یادآوری، پیشنهاد یا اطلاع‌رسانی؛
- عنوان کوتاه و توضیح روشن؛
- اولویت و زمان تولید/آخرین بررسی؛
- منبع داده و دلیل تشخیص؛
- بازه زمانی/مبنای عددی در صورت ارتباط؛
- اقدام مرتبط و مقصد واقعی.

پیام فاقد منبع معتبر یا مقصد عملیاتی نباید به‌صورت توصیه قطعی نمایش داده شود.

## 5. ایمنی، مجوز و حریم خصوصی

- دستیار در Stage 1 فقط خواندن داده‌های موردنیاز و تولید پیام/پیشنهاد را انجام می‌دهد.
- ثبت فاکتور، دریافت/پرداخت، تغییر قیمت، تغییر موجودی، حذف داده یا نهایی‌سازی سند از طریق پیام دستیار مجاز نیست.
- اگر در آینده عملیات از طریق دستیار اضافه شد، باید پیش‌نمایش اثر، نمایش سند/مقادیر و تأیید صریح در گردش اصلی عملیات الزامی باشد.
- دسترسی دستیار به حوزه‌های داده باید حداقلی و قابل توضیح باشد.
- داده حساس در متن اعلان سیستم‌عامل یا صفحه قفل بدون رعایت تنظیمات حریم خصوصی نمایش داده نشود.
- هیچ داده‌ای برای پردازش بیرونی ارسال نشود مگر در قابلیت آینده‌ای که جداگانه طراحی و با رضایت آگاهانه فعال شده باشد.

## 6. تنظیمات دستیار در Settings

تنظیمات پیشنهادی (فقط موارد قابل پشتیبانی Stage 1):
- فعال/غیرفعال‌کردن دستیار؛
- انتخاب دسته پیام‌ها: هشدار، یادآوری، پیشنهاد و اطلاع‌رسانی؛
- سطح اعلان و ترجیح دریافت اعلان سیستم‌عامل، با رعایت مجوز Android؛
- کنترل دسترسی به حوزه‌های داده در صورت وجود مدل مجوزدهی فنی؛
- نمایش زمان آخرین تحلیل و وضعیت آخرین اجرا؛
- بازگردانی تنظیمات دستیار به پیش‌فرض.

خاموش‌کردن یک دسته پیشنهاد نباید هشدارهای ضروری یا کنترل‌های ایمنی سیستم را خاموش کند. مجوز Android برای اعلان‌ها مستقل از فعال‌بودن موتور تحلیل است.

## 7. حالت‌ها

- فعال با پیام‌ها؛
- فعال بدون موارد قابل توجه؛
- غیرفعال توسط کاربر؛
- داده ناکافی یا منبع در دسترس نیست؛
- تحلیل قدیمی/نیازمند به‌روزرسانی؛
- خطای تحلیل با حفظ داده‌های اصلی؛
- اعلان Android مجاز نیست؛
- قابلیت خارج از دامنه/سازگاری دستگاه پشتیبانی نمی‌شود.

در نبود پیام معتبر، پیام آرام و واقعی نمایش داده شود؛ دستیار نباید برای پرکردن صفحه پیشنهاد یا هشدار ساختگی تولید کند.

## 8. قرارداد تعامل و چرخه عمر پیام — پیش‌نویس

این بخش یک قرارداد UX پیشنهادی برای تکمیل صفحه است؛ تعریف نهایی موتور قواعد و مدل داده باید در طراحی دامنه/فنی تأیید شود.

### وضعیت پیام

| وضعیت | نمایش و رفتار |
|---|---|
| جدید | نشانگر جدید همراه با زمان تولید؛ با ورود کاربر به جزئیات یا مشاهده پیام، به‌عنوان دیده‌شده ثبت شود. |
| دیده‌شده | پیام همچنان تا رفع علت یا پایان اعتبار قابل مشاهده است؛ دیده‌شدن به معنی رفع هشدار نیست. |
| فعال/نیازمند اقدام | منبع هنوز شرط هشدار را برقرار می‌کند؛ مقصد و اقدام مرتبط در دسترس باشد. |
| رفع‌شده | شرط هشدار دیگر برقرار نیست یا منبع مالک آن را بسته است؛ در تاریخچه با زمان رفع قابل مشاهده بماند. |
| منقضی/قدیمی | بازه اعتبار گذشته یا داده منبع بیش از حد قدیمی است؛ پیام نباید به‌عنوان وضعیت فعلی ارائه شود. |
| منبع نامعتبر/در دسترس نیست | پیام قطعی نمایش داده نشود؛ علت ناتوانی در بررسی و زمان آخرین داده معتبر توضیح داده شود. |

### جلوگیری از تکرار و ردیابی منبع

- برای هر پیام، شناسه قاعده، شناسه موجودیت/سند مرتبط، بازه زمانی، نسخه قاعده و زمان آخرین ارزیابی باید قابل ردیابی باشد.
- اجرای مجدد یک قاعده برای همان موجودیت و همان بازه نباید پیام تکراری بسازد؛ پیام موجود به‌روزرسانی شود.
- اگر علت رفع شده و بعداً دوباره رخ دهد، رویداد جدید باید از رخداد قبلی قابل تشخیص باشد؛ سابقه قبلی بازنویسی نشود.
- هر پیام باید نام منبع مالک، زمان/بازه داده، دلیل تولید و مقصد دقیق را در جزئیات نشان دهد.
- اگر مقصد دیگر معتبر نیست (مثلاً سند حذف/بایگانی یا ماژول خاموش شده)، اقدام مستقیم غیرفعال و دلیل آن روشن شود.
- «دیده‌شده» یا بستن کارت نباید سند، هشدار منبع یا الزام مالی/ایمنی را تغییر دهد.

### پرسش‌های سریع

- پرسش‌های سریع باید نمونه‌های محدود و صریح از پرسش‌های پشتیبانی‌شده باشند؛ ورودی آزاد نباید القا کند که دستیار به همه داده‌ها یا زبان طبیعی دسترسی دارد.
- پاسخ باید بازه زمانی، مبنای گزارش و منبع را نشان دهد و در صورت امکان به همان گزارش/اسناد پیوند دهد.
- داده ناقص یا بازه نامعتبر باید به پاسخ «اطلاعات کافی نیست» منجر شود، نه تخمین.
- پاسخ دستیار نباید محاسبه‌ای را که ماژول مالک ارائه نکرده، خودش بسازد.

## 9. Historical proposal — superseded by D-150

```text
┌──────────────────────────────────┐
│ دستیار هوشمند             [⋯]    │
│ آخرین بررسی: ...                 │
├──────────────────────────────────┤
│ خلاصه وضعیت                      │
│  ۲ هشدار  •  ۳ یادآوری           │
├──────────────────────────────────┤
│ [همه] [هشدارها] [یادآوری‌ها]     │
│ [پیشنهادها]                      │
├──────────────────────────────────┤
│ هشدار موجودی کم                  │
│ ۴ کالا زیر حداقل موجودی          │
│ منبع: موجودی فروشگاه             │
│ [مشاهده کالاها]                  │
├──────────────────────────────────┤
│ چک نزدیک سررسید                  │
│ ۲ مورد برای پیگیری               │
│ منبع: چرخه عمر چک                │
│ [مشاهده چک‌ها]                   │
├──────────────────────────────────┤
│ پرسش‌های پشتیبانی‌شده            │
│ [فروش این هفته چقدر بود؟]        │
└──────────────────────────────────┘
```

این وایرفریم و پرسش سریع فقط پیشنهاد تاریخی است؛ مواردی که با D-150 تعارض دارند (پرسش آزاد/سریع، دسته‌های پیام گسترده و پیشنهادهای پیش‌بینی‌محور) برای Stage 1 معتبر نیستند. مقادیر نمونه نمایشی‌اند.

## 11. معیارهای پذیرش

1. دستیار صفحه مستقل و ورودی مستقل از «بیشتر» دارد.
2. کارت داشبورد به همان صفحه متصل است و داده/قواعد جداگانه تولید نمی‌کند.
3. هر پیام منبع و مقصد معتبر دارد.
4. دستیار بدون اینترنت و بدون LLM می‌تواند قابلیت‌های قواعدی تأییدشده را اجرا کند.
5. محاسبه مالی/موجودی خارج از ماژول مالک تکرار نمی‌شود.
6. نبود داده معتبر به پیام «داده کافی نیست» منجر می‌شود، نه حدس یا عدد ساختگی.
7. دستیار هیچ عملیات مالی/موجودی حساس را بدون گردش و تأیید مستقل انجام نمی‌دهد.
8. خاموش‌کردن دستیار داده تاریخی را حذف نمی‌کند و عملکرد هسته را مختل نمی‌سازد.
9. تنظیمات اعلان با مجوز Android و سیاست حریم خصوصی هماهنگ است.
10. عملکرد و مصرف منابع روی گوشی‌های ضعیف‌تر ارزیابی می‌شود.

## 12. وابستگی‌ها و موارد باز

- دامنه قابلیت‌های Stage 1 با D-150 محدود شده است؛ فقط زمان‌بندی تحلیل، کنترل مصرف باتری/CPU، قرارداد فنی پیام و QA آن باقی است.
- تعریف قرارداد ساخت‌یافته پیام‌ها، سطح‌بندی اولویت و حذف تکرار.
- تعریف دوره تحلیل، زمان‌بندی اجرا و مصرف باتری/CPU؛ تحلیل سنگین پیوسته ممنوع است.
- تعیین مجوزهای داده و حریم خصوصی و اثر تنظیمات قفل/پوشاندن مبلغ.
- پرسش آزاد یا پرسش سریع در Stage 1 ارائه نمی‌شود (D-150).
- طراحی تعاملی و آزمون usability؛ وایرفریم حاضر هنوز تأیید نشده است.

**وضعیت تحویل:** معماری محلی طبق D-132 و دامنه محدود قابلیت‌ها طبق D-150 تعیین شده‌اند؛ جزئیات فنی زمان‌بندی/مصرف منابع، قرارداد پیام و UX اجرایی هنوز نیازمند طراحی و آزمون است و implementation مجاز نیست.


## Owner disposition — D-150 (2026-11-29)

Stage 1 scope is limited to local, rule-based, read-only insights from authoritative modules: low-stock and low/no-movement signals only where valid source data and thresholds exist; due-cheque reminders only when cheque management is enabled; and incomplete-operation reminders only for valid open records. No forecast, free-form chat, LLM dependency, natural-language command execution, or financial/stock write action is in Stage 1. Message source, time, reason, validity, and destination remain mandatory. Settings are limited to enable/disable, supported message categories, and Android notification preference/permission status. The contract still requires technical design and testing; this disposition does not authorize implementation.


## 13. D-150 approved Stage 1 contract — wireframe and behavior

**Status:** WF/Beh Approved within D-150. This section supersedes conflicting proposals in §§3, 8–12 for Stage 1 only. D-132 local modular architecture remains unchanged.

### 13.1 Allowed message classes and data sources
Only these local, rule-based, read-only messages are in Stage 1:
1. Low-stock signals, only where the product's approved threshold and authoritative available-stock source exist.
2. Low/no-movement signals, only where the approved movement window and valid movement data exist.
3. Due-cheque reminders, only when cheque management is enabled and the cheque record is valid.
4. Incomplete-operation reminders, only for valid open/incomplete records that have an approved owner module and actionable destination.

No sales/profit forecast, free-form chat, quick questions, natural-language commands, LLM dependency, autonomous action, or financial/stock write operation is in Stage 1. Do not generate a message when the required source data, threshold, date range or destination is missing.

### 13.2 Card and dedicated page wireframe

~~~text
┌────────────────────────────────────┐
│ دستیار فروشگاه             [مشاهده]│
│ آخرین بررسی: [زمان واقعی]          │
│ [تعداد هشدار معتبر]  [یادآوری معتبر]│
├────────────────────────────────────┤
│ فیلتر: [همه] [موجودی] [چک] [عملیات]│
├────────────────────────────────────┤
│ [آیکون] عنوان پیام                 │
│ دلیل: [علت مبتنی بر منبع]          │
│ منبع: [ماژول / سند]                │
│ زمان/بازه: [زمان واقعی داده]       │
│ اعتبار: [فعال / رفع‌شده / قدیمی]   │
│ [مشاهده منبع]                      │
└────────────────────────────────────┘
~~~

The dashboard card is a compact summary and entry point only. The dedicated page lists the same source-owned messages; it must not calculate a second balance, stock total or financial metric.

### 13.3 Required message contract
Every message carries and displays, in its details:
- Stable message/rule identity and message category.
- Source module and source record/entity.
- Actual observation time and applicable date range.
- Reason/condition that triggered the rule.
- Validity state: active, resolved, stale/expired, or source unavailable.
- Exact destination route; if the route is no longer valid, the action is unavailable with an explanation.

Repeated evaluation of the same rule/source/window updates the existing message rather than creating duplicates. A resolved event is retained in history; a later recurrence is a distinct event. Read/open state must not mutate the source record.

### 13.4 Behavior and safety
- All evaluation is local and offline. It reads through authoritative module services; no direct database writes or independent financial/stock calculation.
- Card counts include only valid current messages. A stale or unavailable source is not counted as an active alert and is not represented as zero.
- Opening a message navigates to its source with the relevant context/filter. It never performs the suggested operation.
- If cheque management is disabled, cheque reminders and entry points are hidden (SKILL rule 9).
- If the assistant is disabled, no analysis or Android notification is generated. The user's setting is preserved.
- Android notification preference is separate from the in-app card. Permission is requested only when the user explicitly enables notifications; denied permission is reported without blocking in-app messages.
- Empty, loading, stale, source-unavailable, permission-denied and evaluation-error states are explicit. No fake counts or success state.
- Battery/CPU scheduling and message persistence implementation remain technical dependencies; no continuous heavy analysis is implied.

### 13.5 Settings controls
The Stage 1 settings surface contains only:
- Assistant enable/disable.
- Toggles for the supported message categories above, subject to source-module availability.
- Android notification preference and current OS permission status.

No per-domain data-access permission matrix, arbitrary notification schedule, quiet-hours policy, chat history, model selector or prompt controls are added.

## 14. D-146 visual application — Draft for delegated review

- Dashboard card uses a compact Surface/SurfaceSecondary container, title + last-check time, counts only for valid current alerts/reminders, and one «مشاهده» action. It remains subordinate to the four financial cards and never becomes a second hero panel.
- Dedicated page uses a single-column list. Category filters are compact segmented chips; each message row shows icon + title, reason summary, source label and actual timestamp. Validity is a separate text label and icon; never color alone.
- Message detail groups reason, source record, observed time/range and validity, then provides one source-navigation action. No dismiss/execute/resolve control is introduced.
- The More destination uses the approved list-row pattern from more-menu-stage1.md §10; no chat bubble or conversational input is shown.
- Settings uses grouped switches for enable/disable and supported categories; Android notification preference and permission status are a separate group. Disabled categories remain visible only where their source module is enabled.
- Light/Dark/System use D-146 tokens and D-149 contrast rules. Persian RTL, tabular counts, minimum 48dp controls and 320/360/400dp wrapping apply.

**Status:** Visual application Draft pending delegated review. D-7 rendering, font-scale, TalkBack and older-device QA remain separate.
