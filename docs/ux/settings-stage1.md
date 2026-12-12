# UX: تنظیمات فروشگاه و برنامه — Stage 1

**وضعیت:** ساختار کلی وایرفریم توسط مالک تأیید شده (D-131)؛ تکمیل وایرفریم‌های جزئی و پوشش کامل گزینه‌های Stage 1 در جریان است.
**پلتفرم:** Android-first، mobile-first، فارسی و RTL، آفلاین.
**منابع:** `docs/product/design.md` بخش‌های ۵، ۶، ۱۳، ۲۰، ۲۱ و ۲۷؛ تصمیم‌های D-011، D-055، D-056، D-062، D-063 و D-130؛ اسناد UX مرتبط با ناوبری، قفل برنامه و پشتیبان‌گیری.

## 1. هدف و اصل تفکیک

تنظیمات محل تغییر کنترل‌شده رفتار و نمایش برنامه پس از راه‌اندازی است؛ جایگزین Onboarding یا Setup Wizard نیست.

- Setup Wizard اطلاعات پایه و انتخاب‌های لازم برای شروع کار واقعی را مرحله‌به‌مرحله می‌گیرد و قابل ردکردن است.
- Settings امکان بازبینی و تغییر تنظیمات مجاز را در طول استفاده فراهم می‌کند.
- تنظیمات مالی/نمایشی نباید معنای اسناد تاریخی، موجودی یا محاسبات ثبت‌شده را تغییر دهند.
- تغییرات حساس یا دارای اثر دامنه‌ای باید قبل از اعمال، پیامدها و محدودیت‌ها را روشن کنند؛ تغییرات عادی نمایشی می‌توانند فوری اعمال شوند.
- تنظیمات باید در نسخه اول آفلاین و محلی قابل استفاده باشند.

## 2. ورودی و ساختار صفحه

صفحه اصلی «تنظیمات» از بخش «بیشتر» در دسترس است. صفحه به گروه‌های کوتاه و قابل اسکن تقسیم شود؛ هر گروه تعداد گزینه‌هایش را محدود کند و از فهرست طولانی بدون دسته‌بندی پرهیز شود.

گروه‌های Stage 1:
1. فروشگاه و اطلاعات پایه
2. نمایش و تنظیمات منطقه‌ای
3. فاکتور، شماره‌گذاری و قالب‌ها
4. کالا، کدگذاری و قیمت‌گذاری
5. موجودی و محل‌های نگهداری
6. قابلیت‌ها و ماژول‌ها
7. ناوبری و صفحه خانه
8. اعلان‌ها و هشدارها
9. ظاهر برنامه و پوسته‌ها
10. تجهیزات جانبی
11. امنیت و حریم خصوصی
12. درباره برنامه و راهنما

«مرکز پشتیبان‌گیری و بازیابی» صفحه‌ای مستقل در «بیشتر» است و مقصد عملیاتی آن از این فهرست حذف می‌شود.

فقط گروه‌هایی نمایش داده شوند که در نسخه/مرحله جاری قابل استفاده‌اند. قابلیت‌های مرحله‌های بعد نباید به شکل گزینه فعال یا وعده قطعی در Settings ظاهر شوند.

## 3. فروشگاه و اطلاعات پایه

### فیلدها و رفتار

- نام فروشگاه.
- نام صاحب فروشگاه و نام خطاب، در صورت استفاده در خوشامدگویی صفحه خانه.
- صنف/پروفایل فروشگاه به‌عنوان مبنای پیشنهاد دسته‌بندی، ویژگی‌ها، واحدها و قابلیت‌های مرتبط.
- اطلاعات انبار پیش‌فرض و نام آن، با پیوند به مدیریت انبار.

### قواعد ایمنی

- ویرایش نام و اطلاعات نمایشی فروشگاه باید از تغییر هویت یا مالکیت اسناد جدا باشد.
- تغییر پروفایل صنفی پس از شروع عملیات، یک تغییر ساده ظاهری نیست. اگر بر دسته‌ها، ویژگی‌ها، واحدها، فرم‌ها یا قابلیت‌های فعال اثر دارد، باید پیش‌نمایش، اعتبارسنجی، پشتیبان‌گیری، مهاجرت کنترل‌شده و اتمیک و ثبت سابقه داشته باشد.
- تا زمانی که گردش تغییر پروفایل به‌صورت امن طراحی و تأیید نشده، گزینه تغییر پروفایل پس از شروع کار نباید به‌صورت کنترل ساده و بی‌قید ارائه شود.
- داده‌ها و اسناد تاریخی وابسته به قابلیت خاموش‌شده حذف نمی‌شوند.

## 4. نمایش و تنظیمات منطقه‌ای

### گزینه‌ها

- واحد نمایش مبلغ: تومان پیش‌فرض؛ ریال گزینه قابل انتخاب.
- زبان: فارسی پیش‌فرض؛ انگلیسی قابل انتخاب.
- تقویم: شمسی پیش‌فرض؛ میلادی قابل انتخاب.
- ارقام: فارسی یا لاتین.
- جداکننده هزارگان و قالب نمایش عددی.
- افزودن سریع سه صفر هنگام ورود مبلغ: روشن/خاموش، با پیش‌نمایش واضح مبلغ نهایی.
- اندازه متن و تراکم رابط، فقط در محدوده‌های آزموده‌شده و در صورت پشتیبانی مناسب.

### قواعد

- مبلغ در پایگاه داده به ریال صحیح ذخیره می‌شود؛ واحد ذخیره‌سازی قابل تنظیم کاربر نیست (D-103).
- تومان/ریال فقط واحد نمایش و ورود است؛ تبدیل دقیق است و نباید تبدیل دوباره یا گردکردن پنهان رخ دهد.
- تاریخ‌های سند، زمان ثبت و مقدار واقعی داده‌ها با تغییر تقویم یا زبان عوض نمی‌شوند؛ فقط قالب نمایش تغییر می‌کند.
- در ورودی مبلغ، مقدار نهایی و واحد آن پیش از ثبت روشن باشد؛ افزودن سه صفر نباید چندباره یا بی‌صدا اعمال شود.
- تغییرات این بخش ترجیحاً بلافاصله در کل برنامه اعمال شوند و پس از اجرای مجدد باقی بمانند.
- کنترل‌های عددی باید با RTL، صفحه‌کلید، کپی/چسباندن، مرتب‌سازی و جست‌وجو سازگار باشند.

## 5. قابلیت‌ها و ماژول‌های اختیاری

- فهرست فقط ماژول‌های قابل پیکربندی و قابل استفاده در Stage 1 را نشان دهد.
- وضعیت هر ماژول روشن/خاموش، توضیح کوتاه اثر آن و در صورت نیاز پیوند به تنظیمات داخلی داشته باشد.
- قابلیت‌های وابسته به هم باید وابستگی را آشکار کنند؛ خاموش‌کردن یک ماژول نباید گزینه‌های وابسته را در حالت ناسازگار باقی بگذارد.
- خاموش‌کردن ماژول، مسیرهای ایجاد عملیات جدید را پنهان/مسدود می‌کند؛ داده‌ها و اسناد تاریخی حذف نمی‌شوند و باید در صورت نیاز قابل مشاهده و گزارش‌گیری باقی بمانند.
- اگر اسناد باز یا عملیات ناتمام وجود دارد، پیش از خاموش‌کردن هشدار و پیش‌نمایش اثر نمایش داده شود؛ در صورت خطر یکپارچگی، تغییر مسدود شود.
- روشن‌کردن مجدد، داده‌های قبلی را برمی‌گرداند؛ نباید داده تاریخی تازه یا تراکنش تکراری بسازد.
- مدیریت چک و فروش اقساطی نمونه ماژول‌هایی هستند که وضعیت روشن/خاموش آن‌ها بر روش‌های پرداخت، تب‌ها و میان‌برهای وابسته اثر دارد.
- قابلیت‌های خارج از Stage 1 (مانند هزینه‌های جامع، چندشعبه‌ای و همگام‌سازی) در این صفحه به‌عنوان قابلیت قابل فعال‌سازی نسخه اول نمایش داده نشوند.

## 6. ناوبری و صفحه خانه

### ناوبری اصلی

- سه مقصد ثابت Home، Sales و Products حفظ می‌شوند.
- مقصد چهارم قابل انتخاب از فهرست مقصدهای مجاز است.
- More همچنان مقصد ثابت برای دسترسی به سایر بخش‌هاست.
- Reports مقصد مستقل است و می‌تواند برای جایگاه چهارم انتخاب شود؛ نباید سه مقصد ثابت یا More را حذف کند.
- پیش از ذخیره، پیش‌نمایش نوار پایین با نام و آیکون مقصدها نمایش داده شود.
- انتخاب مقصد نامعتبر/غیرفعال قابل ذخیره نیست؛ در صورت خاموش‌شدن ماژول مقصد انتخاب‌شده، کاربر باید به انتخاب مقصد معتبر هدایت شود و ناوبری بدون مقصد نماند.

### شخصی‌سازی خانه

- کارت‌های داشبورد را می‌توان از تنظیمات روشن/خاموش و جابه‌جا کرد.
- میان‌برهای صفحه خانه از فهرست مجاز روشن/خاموش و مرتب می‌شوند.
- گزینه‌های ناموجود یا غیرفعال در فروشگاه فعلی در فهرست انتخاب نمایش داده نشوند یا با دلیل غیرفعال‌بودن مشخص شوند.
- کارت‌های مالی مصوب و قواعد داده معتبر آن‌ها نباید با شخصی‌سازی، به داده ساختگی یا تعریف متفاوت تبدیل شوند.
- تنظیمات صفحه خانه فقط ترتیب/نمایش را تغییر می‌دهند، نه محاسبه یا ثبت داده‌ها.

## 7. ظاهر برنامه

طبق D-055:
- حالت روشن، تاریک و خودکار مطابق سیستم‌عامل.
- پالت رنگ اصلی از میان گزینه‌های ازپیش‌تعریف‌شده.
- رنگ دلخواه فقط در صورتی ارائه شود که کنتراست، خوانایی و وضعیت‌های معنایی در هر دو تم قابل تضمین باشد.
- پیش‌نمایش قبل از اعمال رنگ دلخواه.
- انتخاب تم و پالت پس از راه‌اندازی مجدد باقی بماند.
- رنگ انتخابی نباید معنای وضعیت‌های موفقیت، هشدار و خطا را مخدوش کند.

### انتخاب پالت و پیش‌نمایش

- جهت بصری فعلیِ انتخاب‌شده توسط مالک: سبز زیتونی و کرم گرم (گزینه ۴). این انتخاب جهت کلی را مشخص می‌کند؛ توکن‌های دقیق روشن/تاریک هنوز تأیید نهایی نشده‌اند.
- صفحه ظاهر باید نمونه زنده‌ای از اجزای واقعی برنامه (کارت، دکمه اصلی، متن، انتخاب‌شده و هشدار) را در تم روشن/تاریک نشان دهد؛ نمونه صرفاً نوار رنگی کافی نیست.
- تغییر حالت روشن/تاریک/خودکار و انتخاب پالت باید پیش‌نمایش قابل بازگشت داشته باشد؛ «اعمال» پس از انتخاب صریح انجام شود و خروج بدون اعمال، انتخاب قبلی را حفظ کند.
- پالت انتخابی باید در هر دو تم، حالت‌های معنایی و کنتراست متن را حفظ کند. انتخاب رنگ دلخواه آزاد در Stage 1 الزام نیست.
- در صورت عدم پشتیبانی/خطای بارگذاری تنظیمات ظاهری، برنامه باید به پالت معتبر پیش‌فرض برگردد؛ نباید با متن کم‌کنتراست یا سطح نامشخص نمایش داده شود.

## 8. تنظیمات دستیار هوشمند

- دسترسی به صفحه مستقل دستیار از «بیشتر» است؛ این گروه فقط کنترل‌های مدیریتی را ارائه می‌کند.
- کنترل‌های Stage 1 باید به قابلیت‌های واقعاً موجود محدود باشند: فعال/غیرفعال‌کردن هشدارهای محلی، انتخاب دسته اعلان‌ها و سطح اطلاع‌رسانی، و کنترل مجوز دسترسی به حوزه‌های داده در صورت تعریف فنی.
- غیرفعال‌کردن دستیار نباید هیچ ماژول اصلی یا داده‌ای را غیرفعال کند؛ هشدارهای ضروری و الزامات ایمنی/مالی سیستم نباید صرفاً به انتخاب دستیار وابسته شوند.
- هر قابلیت مبتنی بر مدل زبانی محلی یا پردازش سنگین تا زمان ارزیابی عملکرد و سازگاری دستگاه، گزینه فعال Stage 1 محسوب نمی‌شود.

## 9. امنیت و حریم خصوصی

- قفل برنامه و روش‌های احراز هویت: طبق [قفل امنیتی برنامه](app-lock-stage1.md).
- پشتیبان‌گیری و بازیابی از Settings خارج و در مرکز مستقل «بیشتر» ارائه می‌شود؛ مرجع UX آن [پشتیبان‌گیری و بازیابی](backup-restore-stage1.md) است.
- تنظیمات امنیتی نباید رمز یا کلید بازیابی را در متن آشکار نمایش دهند. عملیات اصلی پشتیبان‌گیری در صفحه تخصصی انجام می‌شود.

## 10. حالت‌ها و تعاملات

| حالت | رفتار مورد انتظار |
|---|---|
| بارگذاری | نمایش وضعیت کوتاه؛ جلوگیری از تغییر تکراری |
| ذخیره موفق | تأیید روشن و نمایش مقدار نهایی |
| خطای ذخیره | حفظ مقدار قبلی و ورودی کاربر؛ امکان تلاش دوباره |
| تغییر بدون ذخیره | هشدار پیش از خروج و امکان ادامه/انصراف |
| گزینه وابسته | نمایش وابستگی و اثر خاموش/روشن‌کردن |
| اسناد باز وابسته | پیش‌نمایش و هشدار؛ مسدودسازی در صورت تهدید یکپارچگی |
| تنظیمات نامعتبر | توضیح دقیق علت و مقدار مجاز |
| ماژول غیرفعال | پنهان‌سازی عملیات جدید و حفظ دسترسی تاریخی مجاز |
| آفلاین | همه تنظیمات محلی Stage 1 قابل استفاده؛ قابلیت نیازمند سرویس بیرونی نباید وانمود کند فعال است |
| بازنشانی تنظیمات | فقط برای تنظیمات غیرمالی/غیرمخرب و با تأیید؛ داده و سند عملیاتی هرگز بازنشانی نمی‌شود |

## 11. وایرفریم ساختاری متنی

> **محدوده تأیید:** وایرفریم تعاملی اولیه‌ای که مالک بررسی کرد، نمونه‌ای خلاصه برای تأیید گروه‌بندی و مسیر کلی بود، نه فهرست کامل کنترل‌ها. طبق D-131 ساختار کلی تأیید شده است؛ در نسخه تکمیلی باید تمام گزینه‌های مصوب این سند در صفحات جزئی هر گروه نمایش داده شوند. هیچ گزینه‌ای صرفاً به‌دلیل نبودن در نمونه اولیه حذف‌شده تلقی نمی‌شود.

```text
┌────────────────────────────────┐
│ تنظیمات                        │
│ جست‌وجوی تنظیمات               │
├────────────────────────────────┤
│ فروشگاه و اطلاعات پایه       › │
│ نمایش و تنظیمات منطقه‌ای     › │
│ قابلیت‌ها و ماژول‌ها         › │
│ ناوبری و صفحه خانه            › │
│ ظاهر برنامه                   › │
│ امنیت و پشتیبان‌گیری          › │
│ درباره برنامه و راهنما        › │
└────────────────────────────────┘
```

صفحه جزئیات هر گروه باید خلاصه وضعیت فعلی، کنترل‌های مرتبط، توضیح اثر و بازخورد ذخیره را نشان دهد. از نمایش تمام گزینه‌ها در یک صفحه بلند اجتناب شود.

## 12. معیارهای پذیرش UX

1. تنظیمات از More قابل دسترسی است و گروه‌بندی روشن دارد.
2. تنظیمات روزمره از Setup Wizard تفکیک شده‌اند؛ همه موارد قابل تغییر در آینده، اما نه لزوماً با همان جریان راه‌اندازی، در گروه درست قرار دارند.
3. واحد پیش‌فرض نمایش تومان است؛ ریال قابل انتخاب و ذخیره‌سازی همچنان ریال صحیح است.
4. زبان، تقویم و ارقام فقط قالب نمایش را تغییر می‌دهند و تاریخ/مبلغ واقعی را بازنویسی نمی‌کنند.
5. تنظیمات تم روشن/تاریک/خودکار و پالت رنگ با D-055 سازگارند.
6. تغییر ماژول، عملیات جدید را مطابق قواعد وابستگی کنترل می‌کند و داده‌های تاریخی را حذف نمی‌کند.
7. تغییرات پرخطر پروفایل صنفی ساده و بی‌پیش‌نمایش انجام نمی‌شوند.
8. جایگاه چهارم ناوبری قابل تنظیم است؛ سه مقصد ثابت و More حفظ می‌شوند؛ Reports قابل انتخاب است.
9. شخصی‌سازی خانه فقط ترتیب و نمایش را تغییر می‌دهد، نه منطق داده.
10. حالت‌های خطا، ذخیره‌نشده، آفلاین، وابستگی و عملیات مسدودشده طراحی شده‌اند.
11. تمام گزینه‌های نشان‌داده‌شده در Stage 1 واقعاً قابل استفاده‌اند یا وضعیت خارج از دامنه آن‌ها صریح است.

## 13. موارد باز و وابستگی‌ها

تعیین تکلیف هر مورد در [ثبت Unified موارد باز UX-06](stage1-ux06-open-items-register.md) (شناسه‌های A/B/C/D) انجام شده است؛ وضعیت این بخش بدون تأیید مالک تغییر نمی‌کند:

- تعیین فهرست دقیق ماژول‌های قابل خاموش/روشن در Stage 1 و وابستگی‌های هرکدام. → **بسته با منبع مصوب (A-1):** فهرست ماژول‌ها در design.md §20.4 مصوب است (سریال و گارانتی، فروش اقساطی، مدیریت چک) و قواعد رفتار ماژول خاموش در §5 همین سند و SKILL.md قاعده ۹ ثبت شده‌اند؛ ماتریس نمایش کنترل در §14 پیش‌نویس شده است.
- تعیین دامنه دقیق شخصی‌سازی فونت/تراکم و آزمون آن روی دستگاه‌های هدف. → **وابستگی QA (D-7):** آزمون دستگاه هدف مستقل از UX است؛ دامنه کنترل در §14 به محدوده‌های مصوب محدود شده است.
- جست‌وجوی تنظیمات در نسخه اول. → **بسته با منبع مصوب product design §20 و ثبت D-150 (C-13).**
- تکمیل وایرفریم تعاملی همه گروه‌های Settings و نمایش همه کنترل‌ها/گزینه‌های مصوب Stage 1؛ این مورد تأیید ساختار کلی را باز نمی‌کند. → **تکمیل‌شده به‌صورت Draft در این گذار (B-3، §14)؛ در انتظار بازبینی مالک (C-15).**
- تعیین حدود دقیق متن ثابت در سازنده کد کالا و سقف تعداد بلوک‌ها؛ اصل امکان متن دلخواه با محدودیت طبق D-132 تأیید شده است. → **پیش‌نویس مقادیر پیشنهادی در §14 (B-3)؛ مقادیر Proposed است و بدون تأیید مالک قطعی نیست.**
- سطح تنظیمات دستیار در Stage 1. → **بسته با D-150 (C-14): فعال/غیرفعال، دسته‌های پیام پشتیبانی‌شده و ترجیح/وضعیت مجوز اعلان Android؛ بدون کنترل مجوز دامنه‌ای فاقد مدل فنی.**
- طراحی امن تغییر پروفایل صنفی پس از شروع عملیات؛ تا آن زمان Implementation Blocked برای این عملیات خاص. → **گردش امن به‌صورت Draft در §14 طراحی شد (B-3)؛ تا تأیید مالک، HO این عملیات Blocked می‌ماند.**

**وضعیت تحویل:** ساختار کلی طبق D-131 و جهت‌گیری‌های تکمیلی طبق D-132 تأیید شده‌اند؛ جزئیات و پوشش کامل تنظیمات Stage 1 اکنون به‌صورت Draft در §14 پیش‌نویس شده و منتظر بازبینی/تأیید مالک است.

## 14. وایرفریم جزئی گروه‌ها و گردش‌های تکمیلی — Draft (2026-11-27)

**وضعیت:** ترکیب گروه‌ها و کنترل‌های ازقبل‌مصوب تحت D-150 به‌صورت جزئی تأیید شده است. این بخش فقط کنترل‌های مصوب همین سند (§§3–۹) و design.md §20 را ترکیب می‌کند؛ هیچ گزینه یا سیاست جدیدی معرفی نمی‌کند. جزئیات محدودیت SKU در §14.5 همچنان Proposed و گردش تغییر پروفایل در §14.12 همچنان Draft/Blocked است. Visual UI برای این ردیف‌ها Missing باقی می‌ماند.

### 14.1 صفحه فرود تنظیمات

- گروه‌های فعال Stage 1 به ترتیب §2 نمایش داده می‌شوند؛ گروهی که در نسخه جاری قابل استفاده نیست نمایش داده نمی‌شود (قاعده §2).
- هر ردیف گروه: عنوان، توضیح یک‌خطی، خلاصه وضعیت فعلی (مثلاً «تومان، تقویم شمسی») و نشان جهت‌دار RTL؛ هدف لمس کل ردیف ≥48dp.
- جست‌وجوی محلی تنظیمات مطابق product design §20 در سربرگ صفحه فرود ارائه می‌شود؛ جست‌وجو فقط گروه‌ها و کنترل‌های موجود در Settings را پوشش می‌دهد.
- «مرکز پشتیبان‌گیری و بازیابی» در این فهرست نیست؛ مقصد مستقل در «بیشتر» است (قاعده §2).
- حالت‌های §10 (بارگذاری، خطای ذخیره، تغییر بدون ذخیره، آفلاین، بازنشانی) روی فرود و همه صفحات جزئی اعمال می‌شوند.

### 14.2 گروه «فروشگاه و اطلاعات پایه» (§3)

- فیلدها: نام فروشگاه (اجباری)، نام صاحب و نام خطاب، صنف/پروفایل، انبار پیش‌فرض با نام آن.
- ویرایش نام/اطلاعات نمایشی: ذخیره فوری با تأیید روشن و نمایش مقدار نهایی.
- ردیف «تغییر پروفایل صنفی پس از شروع کار» تا تأیید گردش §14.12 به‌صورت کنترل غیرفعال با دلیل نمایش داده می‌شود (قاعده §3: ارائه به‌صورت فرم ساده بی‌قید ممنوع).

### 14.3 گروه «نمایش و تنظیمات منطقه‌ای» (§4)

- کنترل‌ها: واحد نمایش مبلغ (تومان پیش‌فرض/ریال)، زبان (فارسی پیش‌فرض/انگلیسی)، تقویم (شمسی پیش‌فرض/میلادی)، ارقام (فارسی/لاتین)، جداکننده هزارگان، افزودن سریع سه صفر (روشن/خاموش با پیش‌نمایش)، اندازه متن/تراکم در محدوده‌های آزموده‌شده.
- هر کنترل اثر خود را بلافاصله در پیش‌نمایش زنده همان صفحه نشان می‌دهد؛ ذخیره‌سازی ریال صحیح و بازنویسی‌نشدهٔ تاریخ/مبلغ واقعی با یادداشت ثابت زیر گروه حفظ می‌شود.
- اعمال تغییرات نمایشی بلافاصله و پس از اجرای مجدد پایدار است؛ تغییر وابسته به ماژول یا دارای اثر دامنه‌ای از این گروه خارج است.

### 14.4 گروه «فاکتور، شماره‌گذاری و قالب‌ها» (design §20.2)

- شماره‌گذاری: پیشوند، شماره شروع، شروع دوباره هر سال — با نمونه زنده خروجی.
- اندازه چاپ (A4/A5/رسید)، سربرگ و پانویس، نمایش سریال و گارانتی.
- مالیات: روشن/خاموش، نام، نرخ — فقط در محدوده تنظیم عمومی اختیاری مصوب؛ هیچ فیلد مالیات بر ارزش افزوده یا الزام قانونی مصوبی اضافه نمی‌شود (Package §16 ردیف ۲).
- گرد کردن مبلغ نهایی و رفتار فروش بیش از موجودی («هشدار و اجازه ادامه» یا «ممنوع»).
- سیاست پیش‌فرض چک دریافتی («تسویه هنگام دریافت» / «تسویه پس از وصول») با یادداشت snapshot طبق D-006/D-007 و تمایز انتقال چک از پرداخت تأمین‌کننده طبق D-127.

### 14.5 گروه «کالا، کدگذاری و قیمت‌گذاری» (design §20.3–§20.4)

- روش هر یک از سه قیمت فروش: دستی، درصدی روی مبنا، فرمول با چیپ‌های متغیر/عملگر و نمونه زنده روی کالای نمونه؛ فرمول نامعتبر پذیرفته نمی‌شود.
- سازنده فرمول کد داخلی: تکه‌های متن ثابت، کد دسته، شماره ترتیبی با تعداد رقم، نمونه زنده.
- **بلوک‌های متن ثابت کد کالا (D-132) — مقادیر پیشنهادی، Proposed و غیرقطعی تا تأیید مالک:** حداکثر ۳ بلوک متنی در هر کد؛ هر بلوک حداکثر ۱۲ نویسه (حروف فارسی/لاتین، رقم و خط تیره)؛ شماره ترتیبی ۲ تا ۶ رقم؛ طول کل کد حداکثر ۲۴ نویسه؛ نمونه زنده و پیام خطای صریح هنگام عبور از حد.
- پیوند به مدیریت دسته‌ها/ویژگی‌ها به‌عنوان مقصد مستقل (ترکیب صفحه‌ها در Package §8 و سند مرجع خودش باقی می‌ماند).

### 14.6 گروه «موجودی و محل‌های نگهداری»

- روشن/خاموش‌کردن قابلیت انبار مجزا و مدیریت محل‌های دقیق (قابلیت اختیاری مصوب در warehouse-details.md §1)؛ تجربه ساده «موجودی فروشگاه» پیش‌فرض است و راه‌اندازی انبار را تحمیل نمی‌کند.
- نام انبار پیش‌فرض و واژه‌های کمکی موقعیت کالا (قفسه، طبقه، ردیف، راهرو) طبق design §20.5؛ فهرست قابل ویرایش با اعتبارسنجی تکراری‌نبودن.
- هیچ کنترل ویرایش مستقیم موجودی در این گروه وجود ندارد (موجودی مشتق‌شده است).

### 14.7 گروه «قابلیت‌ها و ماژول‌ها» (§5 + A-1)

- ماتریس ماژول‌های Stage 1 بر اساس فهرست مصوب design §20.4: مدیریت چک، فروش اقساطی، سریال و گارانتی.
- هر ردیف: کلید روشن/خاموش، توضیح یک‌خطی اثر، و پیش‌نمایش مسیرهای پنهان‌شده (روش پرداخت چک، تب چک‌ها/اقساط، میان‌برهای وابسته) طبق SKILL قاعده ۹.
- اگر اسناد باز یا عملیات ناتمام به ماژول وابسته است، پیش از خاموش‌کردن هشدار و پیش‌نمایش اثر نمایش داده می‌شود و در خطر یکپارچگی، تغییر مسدود می‌شود (قاعده §5).
- روشن‌کردن مجدد داده‌های تاریخی را برمی‌گرداند؛ هیچ داده‌ای حذف نمی‌شود.

### 14.8 گروه «ناوبری و صفحه خانه» (§6)

- جایگاه چهارم: انتخاب از مقصدهای مجاز (از جمله گزارش‌ها) با پیش‌نمایش نوار پایین پیش از ذخیره؛ انتخاب نامعتبر/غیرفعال قابل ذخیره نیست و در خاموشی ماژول مقصد انتخابی، کاربر به انتخاب معتبر هدایت می‌شود.
- شخصی‌سازی خانه: روشن/خاموش و جابه‌جایی کارت‌ها و میان‌برها از فهرست مجاز؛ کارت‌های مالی مصوب و قواعد داده معتبر آن‌ها تغییر معنا نمی‌پذیرند.

### 14.9 گروه «ظاهر برنامه» (§7)

- حالت روشن/تاریک/خودکار (D-055) با نمونه زنده اجزای واقعی (کارت، دکمه اصلی، متن، انتخاب‌شده، هشدار) در هر دو تم.
- بدون انتخاب‌گر پوسته/پالت در Stage 1 (D-146: یک Skin)؛ جهت مصوب سبز زیتونی/کرم گرم ثابت است.
- پیش‌نمایش قابل بازگشت پیش از «اعمال»؛ خروج بدون اعمال، انتخاب قبلی را حفظ می‌کند؛ در خطای بارگذاری تنظیمات، بازگشت به پالت معتبر پیش‌فرض.

### 14.10 گروه «اعلان‌ها و هشدارها» (design §20.6 — زیرمجموعه Stage 1)

- فعال/غیرفعال‌کردن دستیار محلی Stage 1.
- روشن/خاموش‌کردن دسته‌های پیام مصوب D-150: موجودی کم، کم‌گردش/بی‌گردش، سررسید چک (فقط وقتی ماژول چک روشن است) و عملیات ناقص معتبر.
- ترجیح اعلان Android و نمایش وضعیت مجوز سیستم‌عامل؛ درخواست مجوز فقط پس از فعال‌سازی صریح کاربر.
- زمان‌بندی، ساعت سکوت، پیش‌بینی، پرسش آزاد، مدل زبانی و مجوزهای دسترسی دامنه‌ای در Stage 1 ارائه نمی‌شوند.

### 14.11 گروه «تجهیزات جانبی» و «امنیت و حریم خصوصی» و «درباره» (§9، design §22/§20.9)

- تجهیزات جانبی: نقطه ورود وضعیت/تنظیم چاپگر و اسکنر؛ جزئیات دستگاه تابع `barcode-and-receipt-device-states-stage1.md` است.
- امنیت: قفل برنامه طبق `app-lock-stage1.md`؛ نمایش رمز یا کلید بازیابی در متن آشکار ممنوع؛ پشتیبان‌گیری در این گروه نیست (مقصد مستقل «بیشتر»).
- درباره: نسخه برنامه، پخش دوباره معرفی (design §27)؛ «کاربران و دسترسی‌ها» و «همگام‌سازی با سرور» به‌صورت غیرفعال و رزرو طبق design §20.9 نمایش داده می‌شوند.

### 14.12 گردش امن تغییر پروفایل صنفی پس از شروع کار (§3؛ B-3)

Draft برای بازبینی مالک؛ تا تأیید، HO این عملیات Blocked می‌ماند:

1. ورود: ردیف «تغییر صنف/پروفایل» با توضیح پیامدها (نه فرم ساده بی‌قید).
2. گام الزامی «تهیه پشتیبان» پیش از هر تغییر؛ بدون پشتیبان، ادامه مسدود است.
3. پیش‌نمایش اثر بر دسته‌ها، ویژگی‌ها، واحدها، فرم‌ها و قابلیت‌های فعال بر اساس تفاوت پروفایل فعلی و مقصد.
4. اعتبارسنجی نتایج پیش‌نمایش با گزارش صریح موارد نیازمند تعیین تکلیف؛ در نبود داده کافی، ادامه مسدود است.
5. تأیید صریح کاربر → مهاجرت کنترل‌شده و اتمیک با نشانگر پیشرفت؛ شکست در میانه = بدون تغییر جزئی و با امکان تلاش مجدد.
6. ثبت سابقه تغییر (پروفایل قبلی/جدید، زمان، عامل)؛ snapshot نسخه مؤثر پروفایل در اسناد آینده طبق design §5 (اسناد تاریخی معنای خود را حفظ می‌کنند).

**معیارهای پذیرش §14:** هر صفحه جزئی فقط کنترل‌های مصوب همان گروه را نشان می‌دهد؛ هیچ گزینه‌ای صرفاً به‌دلیل نبود در نمونه اولیه D-131 حذف نشده است؛ حالت‌های §10 روی همه صفحات اعمال شده‌اند؛ هدف لمس ≥48dp و RTL/320dp رعایت شده است؛ هیچ کنترل مالی/امنیتی جدیدی معرفی نشده است.


## Owner disposition — D-150 (2026-11-29)

Settings search is included per approved product design §20 (C-13). The B-3 group-detail composition is approved only for the already-approved controls and settings groups. SKU custom-text-block limits in §14.5 remain Proposed and non-binding; the post-setup store-profile change flow in §14.12 remains Draft and Implementation-Blocked pending its safety, backup, migration, and engineering gates. Assistant settings are limited to enable/disable, supported message categories, and Android notification preference/permission status (C-14); unsupported per-domain permission controls are not included. WF/Beh and Visual are approved under D-153; D-7 QA remains.


## Owner disposition — D-150 source reconciliation (2026-11-29)

Local Settings search is included because approved product design §20 explicitly requires a grouped Settings page with search. Its scope is limited to Settings groups and controls; it is not global search. B-3 approval remains partial: SKU limits are Proposed and the profile-change migration flow remains Draft/Blocked.


**D-150 current boundary:** The Stage 1 Assistant controls above are the complete approved control set. The earlier generic list of reminder timing/quiet hours in §14.10 is superseded; no other Assistant controls are implied.


## 14.13 D-146 visual application — Assistant controls (Draft for delegated review)

- Group the three approved control families under one Settings section: assistant enable/disable, supported message categories, Android notification preference/permission status.
- The master switch is a full-width settings row with title, concise explanation and switch; category controls appear below only when the assistant is enabled.
- Category rows use persistent text labels and supporting descriptions. Cheque reminders are hidden when the cheque module is disabled; do not show disabled cheque controls (SKILL rule 9).
- Android notifications are a separate group with the app preference switch and the current OS permission state. A denied permission shows an explanation and a user-initiated route to Android settings; do not repeatedly prompt.
- Do not display schedule/time-of-day controls, quiet hours, arbitrary threshold editors, per-domain access controls, model selectors, prompts or chat settings.
- Loading and save errors preserve the last valid setting. A disabled assistant is visually distinct from an empty assistant feed. All controls remain ≥48dp at 320/360/400dp and use D-146/D-149 contrast rules.

**Status:** Visual specification Approved under delegated D-153; D-7 rendering, font-scale and TalkBack QA remain.


## 14.14 D-146 visual application — Approved under D-154

- Group the approved controls in the order: currency display, language, calendar, digits, number separators, and the optional three-zero entry helper.
- Each preference is a full-width labeled row with the current value visible; use a native single-select list/bottom sheet for mutually exclusive values. The selected value has both a check indicator and text.
- The Toman/Rial choice includes the approved note that stored money remains integer Rial. Calendar choice includes the approved note that changing display does not rewrite document dates.
- The three-zero helper has a separate switch and a short preview of the resulting entered amount; do not apply the multiplier silently or more than once.
- Language/calendar/digit preferences are independent controls; do not combine them into one ambiguous “region” toggle.
- Apply changes using the existing immediate-persistence behavior in §4; save/error states preserve the prior valid setting. No financial or stored-date mutation is shown.
- D-146 tokens, Persian RTL, mixed-script isolation, ≥48dp targets and 320/360/400dp wrapping apply.

**Status:** Visual specification Approved under delegated D-154; no new regional option or conversion rule is introduced.

## 14.15 D-146 visual application — Approved under D-154

- Present the approved Stage 1 module list from §14.7 as compact settings rows with icon, title, one-line effect description and switch.
- The row's secondary text names the affected entry points (e.g. cheque method/tab/new-cheque entry; installment option/tab) without implying historical data is deleted.
- Before a potentially unsafe disable action, use the existing impact-preview surface from §5: dependent open documents and consequences appear before the final confirmation. If the domain gate blocks the change, replace the switch action with a clear blocked state.
- Enabled/disabled state uses switch position + text, not color alone. Dependencies are grouped directly below the parent module.
- Do not introduce new modules, tiers, or destructive reset controls. Historical records remain accessible as defined by the approved business rules.

**Status:** Visual specification Approved under delegated D-154; behavior remains governed by §5 and SKILL rule 9.

## 14.16 D-146 visual application — Approved under D-154

- Split the page into two clearly titled sections: bottom navigation and Home cards/shortcuts.
- The navigation preview shows the three fixed destinations, the configurable fourth slot and More. Selecting a destination uses the approved destination catalog; the selected destination is removed from More in the preview.
- Destination selection uses a single-select list with title and icon. A disabled/unavailable destination is not selectable. No fifth configurable slot is shown.
- Home customization uses the approved list of cards and shortcuts with visible enable/disable state and reorder affordance only where the existing behavior supports it. Financial cards keep their approved data definitions.
- Apply/Cancel follows the existing preview-and-save behavior; leaving without applying preserves the previous navigation/home configuration. Do not add a new gesture or shortcut.
- D-146 surfaces and spacing, RTL, ≥48dp targets and 320/360/400dp responsive behavior apply.

**Status:** Visual specification Approved under delegated D-154; no navigation or dashboard capability is added.

## 14.17 D-146 visual application — Approved under D-154

- The screen contains only the three approved mode choices: «روشن»، «تاریک»، «مطابق سیستم».
- Use three mutually exclusive option rows with a small, static preview of the same approved Skin; the preview demonstrates background, card, primary action and normal text in that mode.
- Do not show a palette grid, custom color picker, Skin selector, accent editor, wallpaper or animated preview. Stage 1 has one Skin under D-146.
- Selecting a mode updates the preview; Apply commits it. Cancel/back restores the prior mode. System mode follows the OS appearance.
- Error/fallback uses the valid default Skin and readable contrast. D-149 contrast rules apply in both Light and Dark.

**Status:** Visual specification Approved under delegated D-154; D-146 remains the sole Stage 1 visual source.

## 14.18 Settings landing and groups — visual application (Draft, landing only)

- Use a single-column mobile list with the title «تنظیمات», the required local Settings search field, and the 12 approved groups from §2.
- Each group row has a semantic icon, group title, one-line purpose and trailing RTL chevron. No group is presented as an independent bottom-navigation destination.
- Search filters only Settings groups and their approved controls; it is not global search and does not search documents/products.
- Group detail pages show only already-approved controls. SKU limits remain Proposed; post-setup profile migration remains Draft/Blocked; app-lock and backup controls route to their security-owned documents and are not visually represented as approved operations here.
- Empty search results provide a clear reset action. Loading/error preserves the search query and current group list.
- At 320/360/400dp and large text, labels wrap without truncation; all targets remain ≥48dp. Use D-146/D-149 tokens and no extra elevation.

**Status:** Visual application Draft only for the landing/group index. Detailed settings-group wireframes remain partially approved under B-3; no full Settings UI approval is implied.


**D-154 status:** The four visual applications in §§14.14–14.17 are approved. Settings landing/group index in §14.18 remains Draft; SKU limits remain Proposed; profile migration remains Draft/Blocked.
