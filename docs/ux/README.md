# UX and localization

The baseline Persian and RTL rules are already captured in [the business-rules skill reference](../../skills/store-business-rules/references/persian-ui.md), based on the approved product design (sections 13, 19, 20, and 27).

That reference covers directionality, Persian text and digits, Jalali dates, money display, navigation, first-run setup, accessibility, and responsive layouts.

## UX design workflow
- [Stage 1 Design System foundation](design-system-stage1.md): shared visual tokens, typography, components, RTL/accessibility and performance rules; the single Stage 1 skin and exact light/dark tokens are approved under D-146; 32 additional screen visual drafts plus Product List §12 were owner-approved under D-149; device verification remains; real multi-skin customization is deferred.
- [Home dashboard — Stage 1](home-dashboard-stage1.md): structural hierarchy, metric destinations and approved financial-card composition.
- [Home dashboard visual review](home-dashboard-visual-review.md): phone-sized RTL wireframe, responsive constraints, component behavior, and corrections from the first visual mockup.
- [Onboarding and first-run UX — Stage 1](onboarding-stage1.md): screen map and flows for intro, optional demo, safe demo deletion, resumable guided setup and Home completion card.
- [Stage 1 UX completion backlog](stage1-ux-completion-backlog.md): fast-track execution baseline listing only remaining design work, explicit exclusions, completion criteria and approved areas that must not be reopened.

- [UX design workflow](design-workflow.md): approved three-stage process—structural wireframe, behavior and interactions, then visual design—with explicit decision status, scope discipline, and approval traceability.
- [Pre-implementation design audit](pre-implementation-design-audit.md): mandatory D-130 gate requiring a documented, skill-assisted audit of the complete Stage 1 design before main implementation begins.
- [Stage 1 UI screen inventory](ui-screen-inventory.md): expanded Stage 1 screen and workflow register, including missing screen-level entries, end-to-end paths, cross-cutting states, and explicit scope clarifications; individual design approvals are tracked in the screen inventory; 74 of 94 visual rows are approved (12 Draft / 8 Missing) as of D-154/D-155; the product-list wireframe and behavior are approved under D-142/D-143 and its visual specification under D-149.
- [Stage 1 UX-06 screen compositions](stage1-ux06-screen-compositions.md): screen-level wireframes, behavior/state mappings and D-146 visual applications for reconciled Stage 1 flows; includes the 22-surface delegated review matrix (§16) and purchase-order surfaces (§17). Visual approvals for the 32 Class B drafts and Product List are recorded under D-149; Sales Invoice List's existing row-action trigger and other upstream/domain/engineering gates remain open.
- [Stage 1 UX-06 open-items register](stage1-ux06-open-items-register.md): single A/B/C/D disposition register of every currently open UX-06 item (2026-11-27, Issue #16 Phase 1) — closed-by-approved-source citations, Draft clarifications completed in the owning artifacts, owner-decision questions, and engineering/security/QA dependency gates.

## UX interaction standards

- [Smart input and live interaction](smart-input-interaction.md): approved cross-module principles for live calculations, linked fields, focus and keyboard flow, safe one-tap suggestions, and validation.
- [Collapsible checkout summary and fixed action bar](collapsible-checkout-bar.md): approved POS layout and interaction pattern that prioritizes the cart list while keeping the final amount and checkout action available.

Additional detailed UX artifacts—such as wireframes, design tokens, component specifications, and usability findings—can be added here when they are produced and reviewed. Do not mark the imported Persian/RTL guidance as pending.

## UX artifacts
- [نقشه گردش‌های کاری سرتاسری — Stage 1](stage1-end-to-end-workflow-map.md): نقشه اتصال POS، سفارش و فاکتور، تحویل/دریافت فیزیکی، مرجوعی، دریافت/پرداخت، چک، صندوق/بانک و گزارش‌ها؛ قواعد هر ماژول مرجع باقی می‌مانند و پرسش‌های حل‌نشده صریح علامت‌گذاری شده‌اند.
- [اسکن بارکد و وضعیت‌های چاپ رسید — Stage 1](barcode-and-receipt-device-states-stage1.md): پیش‌نویس UX برای اسکن دوربین و اسکنر USB/Bluetooth، مجوزها و خطاهای اسکن، چاپگر ESC/POS، رسید ۵۸/۸۰ میلی‌متر، چاپ مجدد و مرز اتصال دستی/زنده پوز؛ آزمون با سخت‌افزار واقعی باقی است.
- [تنظیمات فروشگاه و برنامه — Stage 1](settings-stage1.md): پیش‌نویس UX برای اطلاعات فروشگاه، تنظیمات منطقه‌ای، کدگذاری/قالب‌ها، ماژول‌ها، ناوبری/خانه، ظاهر، اعلان‌ها، تجهیزات جانبی، امنیت و تنظیمات دستیار؛ مرکز پشتیبان‌گیری مقصد مستقلی در «بیشتر» است.
- [صفحه بیشتر — Stage 1](more-menu-stage1.md): ساختار پیشنهادی مقصدهای دسته‌بندی‌شده شامل گزارش‌ها، دستیار هوشمند، مدیریت فروشگاه، ابزارها، تنظیمات و راهنما؛ مقصد مستقل مرکز پشتیبان‌گیری و دستیار طبق D-132.
- [دستیار هوشمند محلی — Stage 1](smart-assistant-stage1.md): معماری مستقل و آفلاین مبتنی بر قواعد در نسخه اول، تفکیک صفحه دستیار از تنظیمات، محدوده پیشنهادی تحلیل‌ها/هشدارها، ایمنی و موارد باز؛ LLM محلی قابلیت اختیاری آینده است.
- [صفحه فرود گزارش‌ها — Stage 1](reports-landing-stage1.md): پیش‌نویس UX برای گروه‌بندی گزارش‌های فروش، خرید، موجودی، بدهکاران و ورودی‌های مالی؛ شش کارت گزارش فروش و تاریخ‌های مستقل D-129 حفظ شده‌اند و گزارش‌های Stage 2 از فهرست فعال کنار گذاشته شده‌اند.

- [گزارش بدهکاران — Stage 1](debtors-report-stage1.md): پیش‌نویس UX برای مانده مطالبات در تاریخ مبنا، چهار گروه سن بدهی، تفکیک اعتبار/چک/اضافه‌پرداخت و ردیابی تا حساب و سند؛ مبنای سن بدهی بر اساس سررسید هر تعهد/قسط طبق D-145 تعیین شده است؛ منبع معتبر مانده تاریخی همچنان وابستگی فنی است.
- [قفل امنیتی برنامه — Stage 1](app-lock-stage1.md): پیش‌نویس UX برای فعال‌سازی اختیاری PIN/گذرواژه/زیست‌سنجی سیستم‌عامل، قفل خودکار، پوشاندن اطلاعات حساس و حالت‌های بازیابی؛ نیازمند تکمیل سیاست امنیتی و آزمون Android.
- [مرکز پشتیبان‌گیری و بازیابی — Stage 1](backup-restore-stage1.md): پیش‌نویس UX برای مقصد مستقل در «بیشتر»، تهیه پشتیبان کامل، رمزنگاری انتخابی، اعتبارسنجی موقت، پشتیبان اضطراری و بازیابی اتمیک؛ نیازمند تکمیل وابستگی‌های امنیتی و فنی.
- [ثبت ساده هزینه نقدی — Stage 1](simple-cash-expense-stage1.md): پیش‌نویس UX محدود به ثبت و پرداخت کامل نقدی از صندوق؛ پیش‌نویس نیازمند بازبینی مالک و رفع وابستگی‌های مالی/دامنه‌ای است و ماژول جامع هزینه‌ها را به Stage 1 منتقل نمی‌کند.
- [مدیریت هزینه‌ها و هزینه‌های دوره‌ای](expenses-and-recurring-expenses.md): مشخصات UX مصوب برای ماژول کامل هزینه‌ها در Stage 2؛ هر ۱۱ تصمیم UX تصویب شده‌اند، اما این تأیید به معنی انتقال ماژول کامل به Stage 1 نیست. Stage 1 فقط گردش ساده هزینه نقدی طبق D-097 را دارد؛ تسویه جزئی، هزینه‌های دوره‌ای و گزارش‌های کامل هزینه در Stage 2 هستند.
- [صندوق، حساب‌های بانکی، چک‌ها و مغایرت‌گیری](cash-bank-checks-and-reconciliation.md): مشخصات UX مصوب نسخه اول برای مدیریت چند صندوق و حساب بانکی، انتقال داخلی اتمیک، چرخه عمر مستقل چک از تسویه بدهی، شمارش نقدی و ثبت مغایرت، تطبیق دستی صورت‌حساب بانکی، نگهداری تصویر تطبیق و گزارش مانده‌های تفکیک‌شده؛ هر ۱۲ تصمیم محصول و UX تصویب شده‌اند.
- [دفتر حساب و تطبیق گردش مالی اشخاص](person-account-ledger-and-reconciliation.md): مشخصات UX مصوب نسخه اول برای تفکیک حساب مشتری و تأمین‌کننده بدون تهاتر خودکار، نمای ترکیبی اختیاری مانده‌های ناخالص، مبنای تاریخ صورت‌حساب، مانده جاری فقط از منبع مالی معتبر، ردیف مستقل مانده افتتاحیه، تفکیک اعتبارات و مبالغ تخصیص‌نیافته، پنل تطبیق قابل‌ردیابی و خروجی PDF؛ هر هشت تصمیم محصول و UX تصویب شده‌اند.
- [فهرست اشخاص و صفحه حساب شخص](person-account.md): الزامات مصوب محصول، تصمیم‌های UX تأییدشده، وایرفریم مفهومی، قیود مالی و پیشنهادهای باز را با تفکیک وضعیت ثبت می‌کند.

- [پنجره‌های دریافت و پرداخت وجه](payment-dialogs.md): الگوی UX دریافت عمومی، دریافت قسط و پرداخت تأمین‌کننده؛ وضعیت تصمیم‌های تأییدشده و پرسش‌های باز به‌صورت جداگانه مشخص شده‌اند.

- [گزارش موجودی و گردش کالا](inventory-report.md): مشخصات UX مصوب نسخه اول برای سه نمای موجودی فعلی، گردش کالا و هشدارها؛ تفکیک موجودی قابل استفاده، موجودی در راه و کالای آسیب‌دیده؛ گردش‌های قابل ردیابی تا سند مبدأ؛ گزارش ارزش موجودی مستقل؛ و ناوبری عملیاتی از هر هشدار به فهرست مرتبط با فیلتر ازپیش‌فعال، از جمله کالاهای بدون موجودی و کم‌موجود.
- [گزارش فروش](sales-report.md): مشخصات UX مصوب نسخه اول برای گزارش موبایل‌محور با شش کارت اصلی (فروش فاکتورشده، تخفیف، دریافت واقعی، مطالبات، مقدار تحویل‌شده و سود مشروط به داده معتبر)، فیلترهای کامل، چهار نمای کلی/فاکتورها/کالاها/مشتریان، مسیرهای ردیابی تا اسناد مبنا، مبنای تاریخ مستقل هر شاخص طبق D-129 و نمایش سود مشروط در گزارش فروش طبق D-128؛ گزارش مستقل سود و زیان در Stage 2 قرار می‌گیرد؛ وایرفریم کامل در ۲۰۲۶/۱۱/۱۳ تأیید شده است.  
- [گزارش خرید](purchase-report.md): مشخصات UX مصوب نسخه اول برای گزارش مستقل فاکتورهای خرید نهایی‌شده، دریافت فیزیکی کالا و پرداخت تأمین‌کنندگان؛ تفکیک تاریخ فاکتور، تاریخ دریافت و تاریخ پرداخت، نمایش جداگانه مبلغ خرید، پرداخت و بدهی، وضعیت دریافت/پرداخت، مرجوعی‌های متصل، جزئیات کالا و پیوند به اسناد مبنا؛ گزارش صرفاً خواندنی است و قواعد دامنه خرید، انبار و مالی را تغییر نمی‌دهد.
- [داشبورد مالی و ناوبری گزارش‌ها](financial-dashboard-and-reports.md): مشخصات UX مصوب نسخه اول برای چهار کارت مالی بالای داشبورد، هشدارهای مالی، ورود از هر عدد به گردش‌ها و اسناد تشکیل‌دهنده و جایگاه مستقل گزارش‌ها در ناوبری اصلی؛ هر پنج تصمیم محصول و UX تصویب شده‌اند؛ همچنین تفاوت مبنای جریان نقدی واقعی با گزارش درآمد و هزینه ثبت‌شده مشخص شده است.
- [داشبورد، دستیار فروشگاه و ناوبری اصلی](dashboard-and-navigation.md): تصمیم‌های تأییدشده داشبورد، منطق نمایش هشدارهای دستیار، ناوبری پایین قابل تنظیم و وضعیت طراحی صفحه «بیشتر»؛ همچنین مرزبندی نیازمندی‌های محصول کالا با کارهای UX باز.

- [فهرست کالاها](product-list.md): تصمیم‌های تأییدشده درباره نمای فشرده، افزودن سریع به فاکتور، سربرگ، اسکن بارکد، کنترل‌های جمع‌شونده، چیپ‌های فیلتر و رفتار اسکرول.

- [قیمت‌گذاری کالا](product-pricing.md): سه سطح قیمت قابل نام‌گذاری، انتخاب پیش‌فرض فروشگاه و کالا، قیمت‌گذاری موقت، هشدار بازبینی قیمت و قواعد انتخاب قیمت بر اساس نوع مشتری و تعداد؛ همراه با موارد باز.

- [دسته‌بندی، ویژگی‌ها، تنوع کالا و محل نگهداری](product-categories-variants-warehouses.md): ساختار دسته‌بندی و برچسب‌ها، ویژگی‌های ارث‌رسیده، تنوع‌های قابل فروش، قیمت و موجودی تنوع‌ها و ساختار انعطاف‌پذیر محل نگهداری در انبار.

- [فرم ثبت و ویرایش کالا](product-form.md): ثبت سریع چهارفیلدی و ساختار تأییدشده فرم کامل طبق D-134؛ ترتیب اطلاعات، واحدهای چندگانه، بارکدهای نگاشت‌شده به کالا/واحد، خلاصه موجودی فقط‌خواندنی، حداقل موجودی به تفکیک انبار، قیمت خرید مرجع، قیمت فروش اصلی و ذخیره ثابت؛ وایرفریم و رفتار تأیید شده‌اند؛ پیشنهاد طراحی بصری آماده بازبینی مالک است و رنگ/فونت نهایی هنوز قطعی نیست.

- [جزئیات کالا](product-details.md): ساختار و رفتار مصوب صفحه جزئیات کالا؛ قاب بصری در D-135، ترکیب تب موجودی در D-136، قیمت‌ها در D-137، واحدها/بارکدها در D-138، تنوع‌ها در D-139، گردش موجودی در D-140 و اسناد مرتبط/سوابق در D-141 تأیید شده‌اند؛ تکمیل حالت‌های استثنایی، واکنش‌گرایی و توکن‌های مشترک همچنان باقی است.

- [نقاط ورود عملیات موجودی از جزئیات کالا و صفحه انبار](product-inventory-entry-points.md): تصمیم مصوب دسترسی به عملیات از هر دو محل، انتقال با جهت روشن، حفظ زمینه بازگشت، گردش موجودی و معیارهای پذیرش UX.
- [تحویل و خروج کالای فروش](sales-fulfillment-and-delivery.md): قواعد UX مصوب نسخه اول برای تحویل فیزیکی متصل به سفارش/فروش، تحویل جزئی، استفاده از یک مبدأ موجودی در هر سند، ثبت صریح تحویل فوری یا ارسال بعدی در POS، عدم الزام امضا/عکس مشتری، زمان غیرقابل‌ویرایش و اصلاح فقط از مسیر اسناد مرتبط؛ تفکیک تحویل از فاکتور و پرداخت و جلوگیری از کسر دوباره موجودی.
- [فاکتور فروش و فاکتور خرید](sales-and-purchase-invoices.md): قواعد UX مصوب نسخه اول برای چند فاکتور در برابر هر سفارش با یک سفارش مرجع برای هر فاکتور، فاکتور مستقیم بدون سفارش، استقلال زمان صدور از تحویل/دریافت، سقف مقدار بر اساس مانده سفارش، اصلاح اسناد نهایی فقط از مسیر مرتبط، تاریخ سند مستقل از زمان سیستمی، تخفیف و پرداخت جزئی، تخصیص پرداخت و ثبت تصویر تاریخی اقلام؛ الزامات قانونی مالیات، نوع دقیق اسناد اصلاحی و جزئیات قواعد مالی همچنان نیازمند تأیید تخصصی‌اند.
- [سفارش خرید و سفارش فروش](purchase-and-sales-orders.md): قواعد UX مصوب نسخه اول برای تفکیک سفارش از فاکتور/دریافت/تحویل/پرداخت، عدم رزرو موجودی هنگام تأیید سفارش فروش، دریافت و تحویل جزئی، اصلاح دارای سابقه، لغو مانده سفارش، صدور مستقل فاکتور و ثبت پیش‌پرداخت از گردش مالی مرتبط.
- [مرجوعی خرید و مرجوعی فروش](purchase-and-sales-returns.md): قواعد UX مصوب نسخه اول برای مرجوعی متصل به سند اصلی، کنترل مقدار دریافتی و موجودی قابل برگشت، تفکیک کالای قابل فروش/آسیب‌دیده/در انتظار بررسی، جداسازی گردش فیزیکی از تسویه مالی، مرجوعی‌های جزئی متعدد، زمان غیرقابل‌ویرایش و اصلاح اسناد نهایی از مسیر مرتبط.
- [اصلاح و برگشت اسناد نهایی موجودی](inventory-document-corrections.md): قواعد UX مصوب نسخه اول برای اصلاح مرتبط و غیرمخرب اسناد دریافت، انتقال داخلی/بین‌انبار و انبارگردانی؛ اصلاح جزئی کنترل‌شده، جلوگیری از اصلاح کالای مصرف‌شده، دلیل اجباری، برگشت دو مرحله‌ای انتقال و سابقه ممیزی؛ جزئیات دفتر موجودی و تراکنش‌ها برای طراحی دامنه باقی مانده‌اند.
- [انبارگردانی و اصلاح موجودی](stocktake-and-adjustment.md): قواعد UX مصوب نسخه اول برای شمارش در یک فروشگاه/انبار، شمارش کور تا ثبت مقدار فیزیکی، تفکیک شمارش‌نشده از صفر، نهایی‌سازی ردیف‌های شمارش‌شده، تطبیق گردش‌های هم‌زمان، جلوگیری از موجودی منفی، اسناد اصلاح مستقل، نهایی‌سازی اتمیک و سابقه قابل‌ردیابی؛ جزئیات دفتر موجودی، ترتیب رویدادها، تکرارپذیری امن، فراداده ممیزی و ارزش‌گذاری حسابداری برای طراحی دامنه باقی مانده‌اند.
- [فرم دریافت موجودی و انتقال بین انبارها](inventory-receipt-and-warehouse-transfer.md): قواعد مصوب نسخه اول برای دریافت چندمرحله‌ای متصل به فاکتور خرید، جلوگیری از دریافت مازاد، موجودی در راه، ارسال و دریافت دو مرحله‌ای، دریافت ناقص، کسری و کالای آسیب‌دیده، برگشت انتقال، محل مبدأ، کنترل‌های اتمیک و معیارهای پذیرش؛ جزئیات فنی دفتر موجودی و تراکنش‌ها برای طراحی دامنه باقی مانده است.
- [جزئیات انبار](warehouse-details.md): تصمیم‌های UX تأییدشده درباره ساختار صفحه و تب‌ها، نوار تب چسبان و اسکرول مستقل افقی/عمودی، حفظ موقعیت تب‌ها، نمای کلی و معیارهای خلاصه، جست‌وجو و فیلتر موجودی، نمایش گردش‌ها و اسناد و وضعیت آن‌ها؛ همچنین درخت محل‌ها، ایجاد و ویرایش، جابه‌جایی در سلسله‌مراتب، غیرفعال‌سازی/فعال‌سازی و قواعد حذف امن، قواعد سند مستقل انتقال داخلی، فرم انتقال داخلی چندردیفی با مبدأ و مقصد مشترک، کنترل موجودی و نهایی‌سازی اتمیک، و اصل مصوب پشتیبانی از فروشگاه بدون انبار مجزا با «موجودی فروشگاه» سیستمی. جزئیات دقیق فرم‌های دیگر و برخی انتخاب‌های تکمیلی همچنان باز هستند.

- [Product details](product-details.md): accepted structure and behavior; shared page frame and visual compositions for Overview, Inventory, Prices, Units and barcodes, Variants, Stock movements, and Related documents/history approved under D-135 through D-141; exceptional states, responsive refinements, and shared Design System tokens remain in progress.


## 2026-11-29 — Visual application Batch 2

- [Stage 1 Visual Application — Batch 2 Review](stage1-visual-application-batch2.md): one-to-one review of all 22 remaining Draft-Vis rows, with 17 owning-artifact visual drafts and five explicit upstream holds. All remain Draft pending owner review; no new visual approval is implied.


- **Decision update (2026-11-29):** D-151 approves 11 Batch 2 visual specifications under the owner's delegated UX authority. See decisions.md and stage1-visual-application-batch2.md; 11 Draft rows and D-7 QA remain open.


- **D-152 visual update (2026-11-29):** onboarding's five screen surfaces and the More landing screen have approved D-146 visual specifications. Device/accessibility QA and all domain/security gates remain separate.


- **D-153 Assistant update (2026-11-29):** the card/alerts, More destination, dedicated Assistant page and Assistant Settings controls have approved Stage 1 UX/visual specifications. The scope remains local, rule-based and read-only.


- **D-154 Settings update (2026-11-29):** four approved Settings control surfaces received D-146 visual specifications. Settings landing/groups remains a bounded visual Draft; security/profile/SKU gates are unchanged.


- **Visual Missing triage (2026-11-29):** [Stage 1 Visual UI — Missing-row triage](stage1-visual-missing-triage.md) records the eight remaining Missing rows and their exact upstream gates. No row was promoted without evidence.
