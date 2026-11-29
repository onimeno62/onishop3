# UX: صفحه بیشتر — Stage 1

**وضعیت:** معماری اطلاعات و فهرست مقصدهای Stage 1 در §9 تحت D-150 تأیید شده‌اند؛ Visual UI و QA مستقل باقی‌اند.
**پلتفرم:** Android-first، mobile-first، فارسی و RTL، آفلاین.
**منابع:** D-131، D-132، `dashboard-and-navigation.md`، `settings-stage1.md` و اسناد UX ماژول‌های Stage 1.

## 1. هدف و اصل ناوبری

«بیشتر» محل دسترسی به مقصدهای اصلی‌ای است که در نوار ناوبری پایین جایگاه ثابت ندارند یا کاربر آن‌ها را به جایگاه چهارم منتقل نکرده است. این صفحه نباید به فهرستی طولانی و بدون اولویت از تمام تنظیمات و اقدامات تبدیل شود.

- خانه، فروش و کالاها ثابت‌اند؛ جایگاه چهارم قابل تنظیم است؛ «بیشتر» مقصد ثابت باقی می‌ماند.
- مقصدی که کاربر به جایگاه چهارم منتقل کرده، در «بیشتر» تکرار نمی‌شود.
- فقط قابلیت‌های فعال و قابل استفاده در Stage جاری به‌صورت مقصد قابل ورود نمایش داده می‌شوند.
- قابلیت‌های خارج از Stage 1 نباید به‌صورت گزینه فعال، غیرفعالِ فریبنده یا وعده قطعی نمایش داده شوند.
- عنوان دسته‌ها صرفاً گروه‌بندی است؛ هر ردیف مقصد باید به صفحه واقعی مشخصی منتهی شود.
- بازگشت از مقصد باید تا حد ممکن موقعیت قبلی فهرست و زمینه کاربر را حفظ کند.

## 2. گروه‌بندی پیشنهادی

گروه‌ها بر اساس کار کاربر تعریف می‌شوند، نه ساختار فنی داخلی:

1. **گزارش‌ها:** صفحه فرود گزارش‌ها و گزارش‌های Stage 1 فعال.
2. **دستیار هوشمند:** صفحه مستقل تعامل با تحلیل‌ها، هشدارها، یادآوری‌ها و پیشنهادهای محلی.
3. **مدیریت فروشگاه:** مقصدهای فعال مانند اشخاص و محل‌های نگهداری، فقط در صورت وجود دامنه و صفحه Stage 1.
4. **ابزارها:** مرکز پشتیبان‌گیری و بازیابی، تجهیزات جانبی و ابزارهای واقعاً قابل استفاده.
5. **تنظیمات:** تنظیمات فروشگاه و برنامه.
6. **راهنما و پشتیبانی:** راهنمای استفاده و اطلاعات برنامه، مطابق دامنه قابل ارائه آفلاین.

گروه‌بندی فوق جهت طراحی است؛ فهرست دقیق هر گروه باید با Stage 1 و نقشه کامل صفحات تطبیق داده شود. مواردی مانند هزینه‌های جامع یا قابلیت‌های همگام‌سازی آینده نباید به‌عنوان مقصد فعال نسخه اول اضافه شوند.

## 3. مقصدهای مستقل و مرز آن‌ها

- **گزارش‌ها:** از صفحه فرود گزارش‌ها وارد می‌شوند؛ جزئیات هر گزارش تابع سند تخصصی خودش است.
- **دستیار هوشمند:** صفحه مستقل دارد؛ کارت دستیار داشبورد فقط خلاصه و نقطه ورود سریع است.
- **مرکز پشتیبان‌گیری:** صفحه مستقل برای ساخت، فهرست و بازیابی نسخه‌هاست؛ عملیات آن در Settings قرار نمی‌گیرد.
- **تجهیزات جانبی:** نقطه ورود مستقل برای وضعیت و تنظیم دستگاه‌های پشتیبانی‌شده Stage 1 مانند چاپگر و بارکدخوان است. اتصال کارت‌خوان/ترازو فقط وقتی ارائه می‌شود که دامنه و پیاده‌سازی همان مرحله تأیید شده باشد.
- **تنظیمات:** کنترل رفتار و نمایش برنامه؛ تنظیمات دستیار در این بخش قرار می‌گیرد، نه خود صفحه مکالمه/تحلیل دستیار.

## 4. رفتار فهرست بدون جست‌وجوی محلی

- صفحه More در Stage 1 جست‌وجوی محلی ندارد؛ فهرست عمودی و گروه‌بندی‌شده باید با اولویت‌بندی روشن قابل اسکن باشد.
- مقصد جایگاه چهارم در صورت انتخاب، از More حذف می‌شود تا ورودی تکراری ایجاد نشود.
- اگر مقصد به‌علت غیرفعال‌بودن ماژول قابل استفاده نیست، از فهرست فعال حذف می‌شود؛ وضعیت وابستگی در Settings توضیح داده می‌شود.
- فهرست باید در گوشی‌های کوچک قابل اسکن باشد؛ از کارت‌های بزرگ و تزئینی و اسکرول طولانی اجتناب شود.

## 5. وایرفریم ساختاری پیشنهادی

```text
┌──────────────────────────────────┐
│ بیشتر                            │
├──────────────────────────────────┤
│ گزارش‌ها                         │
│  گزارش‌های فروشگاه             › │
├──────────────────────────────────┤
│ دستیار هوشمند                    │
│  تحلیل و پیشنهادهای فروشگاه     › │
├──────────────────────────────────┤
│ مدیریت فروشگاه                   │
│  اشخاص                          › │
│  خرید از تأمین‌کننده             › │
│  چک‌ها (در صورت فعال بودن ماژول) › │
│  انبارها (در صورت فعال بودن)     › │
├──────────────────────────────────┤
│ ابزارها                          │
│  مرکز پشتیبان‌گیری              › │
│  تجهیزات جانبی                  › │
│  هزینه نقدی ساده (در صورت فعال) › │
├──────────────────────────────────┤
│ تنظیمات                          │
│  تنظیمات فروشگاه و برنامه       › │
├──────────────────────────────────┤
│ راهنما و پشتیبانی                │
└──────────────────────────────────┘
```

این وایرفریم، ترکیب تأییدشده مقصدهای §9 را نشان می‌دهد؛ هر ردیف فقط در صورت وجود route واقعی و فعال نمایش داده می‌شود.

## 6. معیارهای پذیرش

1. تمام ردیف‌های قابل لمس مقصد مشخص و معتبر دارند.
2. مقصد جایگاه چهارم در «بیشتر» تکرار نمی‌شود.
3. مرکز پشتیبان‌گیری و دستیار هوشمند مقصدهای مستقل‌اند.
4. تنظیمات دستیار در Settings است؛ عملیات دستیار در صفحه مستقل خودش انجام می‌شود.
5. قابلیت خارج از Stage 1 به‌عنوان مقصد فعال نمایش داده نمی‌شود.
6. جست‌وجوی محلی در More وجود ندارد؛ فهرست گروه‌بندی‌شده بدون آن قابل اسکن است.
7. بازگشت از مقصد، در صورت امکان، موقعیت قبلی فهرست را حفظ می‌کند.
8. صفحه در اندازه‌های کوچک، با RTL و دسترس‌پذیری مناسب قابل استفاده است.

## 7. حالت‌ها و رفتار تعاملی

| حالت | رفتار صفحه |
|---|---|
| ورود عادی | گروه‌های قابل استفاده Stage 1 با ترتیب ثابت و مقصدهای معتبر نمایش داده شوند. |
| ماژول خاموش | مقصد عملیاتی آن ماژول از فهرست فعال حذف شود؛ تنظیم روشن‌کردن در Settings قابل یافتن باشد. |
| وابستگی ناقص/غیرقابل استفاده | مقصدی که هنوز مسیر معتبر ندارد نمایش داده نشود؛ گزینه نمایشیِ بدون عملکرد ممنوع است. |
| بازگشت از مقصد | اسکرول، عبارت جست‌وجو و گروه قبلی در صورت امکان حفظ شوند؛ وضعیت فیلتر ناخواسته پاک نشود. |
| مقصد جایگاه چهارم | از More حذف شود تا دو ورودی به یک مقصد وجود نداشته باشد. |
| گوشی کوچک / متن بزرگ | فهرست تک‌ستونه، ردیف‌های قابل لمس با حداقل هدف ۴۸dp، بدون کارت‌های فشرده یا متن بریده حیاتی. |
| آفلاین | مقصدهای محلی همچنان در دسترس باشند؛ برای قابلیت خارج از دامنه، پیام اتصال ساختگی نمایش داده نشود. |

### قرارداد هر ردیف مقصد

هر ردیف قابل لمس باید عنوان روشن، توضیح کوتاه در صورت نیاز، آیکون قابل فهم، نشانه جهت‌دار RTL و مقصد route مشخص داشته باشد. کل ردیف یک سطح تعاملی واحد باشد؛ ناحیه لمس کوچک آیکون به‌تنهایی کافی نیست. وضعیت انتخاب/فشار/تمرکز صفحه‌کلید باید با رنگ، شکل یا نشانه غیررنگی قابل تشخیص باشد.

## 8. موارد باز

تعیین تکلیف هر مورد در [ثبت Unified موارد باز UX-06](stage1-ux06-open-items-register.md) انجام شده است؛ وضعیت بدون تأیید مالک تغییر نمی‌کند:

- تعیین فهرست دقیق مقصدهای Stage 1 و ترتیب گروه‌ها. → **تأییدشده با D-150 پس از تطبیق با product design §19؛ فهرست جاری در §9 مرجع است.**
- جست‌وجوی محلی صفحه «بیشتر» در نسخه اول. → **در Stage 1 ارائه نمی‌شود (D-150).**
- دامنه راهنمای آفلاین. → **به «درباره برنامه» و پخش دوباره معرفی محدود است (D-150).**
- وایرفریم تعاملی و حالت‌های خالی، ماژول غیرفعال و اندازه‌های مختلف صفحه. → ساختار و حالت‌ها در §§4–7 و فهرست مقصدها در §9 تحت D-150 تعیین تکلیف شده‌اند؛ Visual UI و QA مستقل باقی‌اند.

**وضعیت تحویل:** ترکیب مقصدها و فهرست Stage 1 در §9 تحت D-150 تأیید شده است؛ جست‌وجوی محلی More در Stage 1 ارائه نمی‌شود. Visual UI و QA مستقل همچنان وضعیت جداگانه دارند.

## 9. فهرست مقصدهای Stage 1 — تأییدشده تحت D-150 (2026-11-29)

**وضعیت:** ترکیب مقصدهای Stage 1 تحت D-150 تأیید شده است؛ Visual UI و QA مستقل همچنان وضعیت جداگانه دارند. فهرست با product design §19 و مسیرهای واقعی Stage 1 تطبیق داده شده است.

### گروه‌ها و مقصدهای مشتق‌شده

1. **گزارش‌ها:** صفحه فرود گزارش‌ها (مقصد مستقل مصوب D-131؛ در صورت انتخاب جایگاه چهارم طبق §1 از More حذف می‌شود).
2. **دستیار هوشمند:** صفحه مستقل دستیار (D-132)؛ دامنه قابلیت‌ها مطابق D-150 محدود به تحلیل محلی قاعده‌محور است.
3. **مدیریت فروشگاه:** اشخاص، خرید از تأمین‌کننده و دسترسی انبارها در صورت فعال بودن قابلیت انبار مجزا و وجود مسیر واقعی. مقصدی که در جایگاه چهارم قرار گرفته از More حذف می‌شود.
4. **ابزارها:** مرکز پشتیبان‌گیری و بازیابی (مقصد مستقل D-132؛ پیاده‌سازی تابع D-2)، تجهیزات جانبی، و ثبت هزینه نقدی ساده فقط در صورت فراهم بودن مسیر معتبر D-097.
5. **تنظیمات:** تنظیمات فروشگاه و برنامه.
6. **راهنما و پشتیبانی:** فقط «درباره برنامه» و پخش دوباره معرفی (مصوب design §27)؛ راهنمای گام‌به‌گام آفلاین به مرحله بعد موکول است.

### قواعد اعمال‌شده

- مقصد چک‌ها فقط وقتی نمایش داده می‌شود که ماژول چک روشن باشد؛ در غیر این صورت طبق SKILL قاعده ۹ از تمام مسیرهای ایجاد/عملیات جدید پنهان می‌شود. اقساط فقط در مسیرهای مصوب اشخاص/حساب‌ها ارائه می‌شوند.
- خرید از تأمین‌کننده مقصد مستقل Stage 1 است، مطابق product design §19؛ این مقصد فاکتور خرید و مسیر ثبت خرید مصوب را باز می‌کند.
- مخاطبین فروش در product design §19 به‌عنوان مقصد کلی محصول آمده‌اند، اما خود ماژول طبق stages.md و product design §23 در Stage 2 است؛ بنابراین در منوی Stage 1 نمایش داده نمی‌شود.
- هزینه جامع Stage 2 است؛ فقط گردش ساده هزینه نقدی D-097 در صورت وجود route واقعی و فعال قابل نمایش است. مقصد بدون عملکرد واقعی نمایش داده نمی‌شود.
- گزارش‌ها مستقل باقی می‌مانند؛ اگر Reports در جایگاه چهارم انتخاب شود، از More حذف می‌شود.
- ترتیب گروه‌ها مطابق §§2 و 5 و D-150 قطعی است.
- هیچ مقصد Stage 2 به‌عنوان گزینه فعال نمایش داده نمی‌شود (قاعده §1).
- هر ردیف فقط وقتی نمایش داده می‌شود که مسیر route واقعی و مصوب داشته باشد (§7؛ مقصد بدون عملکرد نمایشی ممنوع).

**معیار پذیرش §9:** مقصدهای More با product design §19، مراحل Stage 1، وضعیت ماژول‌ها و routeهای واقعی هم‌ترازند؛ هیچ مقصد تکراری یا فاقد عملکرد نمایش داده نمی‌شود. جست‌وجوی محلی More در Stage 1 وجود ندارد؛ راهنما به «درباره برنامه» و معرفی مجدد محدود است.


## Owner disposition — D-150 (2026-11-29)

B-4 / §9 is approved within its derived Stage 1 destination set and grouping. Local More-page search is excluded from Stage 1 (C-7). Offline help is limited to app information and replaying the introduction (C-8); a separate step-by-step guide is deferred. No Stage 2 destination or duplicate fourth-navigation destination is added.


## Owner disposition — D-150 source reconciliation (2026-11-29)

The approved More destination set follows product design §19: supplier purchasing, people, cheques when enabled, warehouse access when the separate-warehouse route exists, Backup Center, peripherals, Settings, and the minimal Help/About entry. A simple cash-expense entry is shown only when the D-097 route is actually available; comprehensive expense reporting is not added. Reports remain an independent destination and disappear from More when selected in the configurable fourth slot. The local More search is deferred. No destination without a real Stage 1 route may be shown.


## 10. D-146 visual application — Draft for delegated review (2026-11-29)

**Scope:** More landing screen and its approved Stage 1 destination rows from §9. No destination, search, group or Stage boundary is added.

### Layout
- Use the standard app shell, screen title «بیشتر», 16dp page gutter and a single-column vertical list. Do not use large dashboard-style cards.
- Each approved group title uses SectionTitle. Each destination is a compact Surface row with a 20–24dp semantic icon, clear title, optional one-line explanation and RTL trailing arrow. The entire row is one hit target with a minimum 48dp height.
- Group order follows §9. Use subtle spacing/dividers rather than nested cards or extra shadows. No local search field is present.
- The configurable fourth navigation destination is omitted from More; Reports is shown here only when it is not selected in that slot.
- The Stage 1 list includes the approved Reports, limited Smart Assistant, People, supplier purchasing, cheques when enabled, warehouse access where a real route exists, Backup Center, peripherals, Settings and minimal About/intro replay. Sales contacts remain Stage 2 and are not shown.

### Row and module states
- Module-off destinations are removed from the active list under SKILL rule 9; historical data remains accessible through the approved history routes. Do not show a misleading disabled entry as if it were usable.
- Backup Center may be displayed as an approved destination, but its operations remain blocked until D-2 security/engineering gates pass; do not present an active backup action from More.
- Smart Assistant destination follows the D-150 read-only, local rule-based scope. It must not be styled as a free-form chat entry.
- If an approved destination has no usable route in the current build, it is not presented as an active row.
- Empty/loading/error states use shared list patterns. Offline is a normal state for local destinations; no network-required placeholder is shown.

### Responsive and accessibility
- At 320/360/400dp and large font scaling, group headings and destination labels wrap without truncating meaning. Keep all row targets ≥48dp.
- Selection/focus/pressed states use D-146 Primary/PrimaryContainer and visible non-color indicators. Icons supplement labels and never replace them.
- Light/Dark/System use the approved palette and D-149 contrast dispositions. No extra palette, theme selector, animation or elevation is introduced.

**Status:** Visual specification Draft pending delegated review. D-7 TalkBack, font-scaling and device-width verification remain.
