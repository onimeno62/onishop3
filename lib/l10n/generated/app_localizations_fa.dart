// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appTitle => 'oniShop';

  @override
  String get databaseCoreReadyMessage =>
      'هسته دیتابیس آماده است — رابط کاربری در مرحله بعدی توسعه';

  @override
  String get stateLoadingTitle => 'در حال بارگذاری…';

  @override
  String get stateEmptyTitle => 'موردی برای نمایش نیست';

  @override
  String get stateOfflineTitle => 'حالت آفلاین';

  @override
  String get stateOfflineExplanation =>
      'داده‌های محلی در دسترس است؛ داده تازه با بازگشت اتصال به‌روزرسانی می‌شود.';

  @override
  String get stateErrorTitle => 'خطا';

  @override
  String get stateDisabledTitle => 'غیرفعال';

  @override
  String get retryAction => 'تلاش دوباره';

  @override
  String get launchPreparing => 'در حال آماده‌سازی';

  @override
  String get launchChecking => 'بررسی اطلاعات محلی برنامه';

  @override
  String get launchErrorTitle => 'آماده‌سازی انجام نشد';

  @override
  String get launchErrorExplanation =>
      'اطلاعات قبلی حفظ شده‌اند. می‌توانید تلاش دوباره کنید.';

  @override
  String get introSkip => 'رد کردن';

  @override
  String get introNext => 'بعدی';

  @override
  String get introBack => 'قبلی';

  @override
  String get introTitle => 'معرفی برنامه';

  @override
  String get introPage1Title => 'فروش سریع';

  @override
  String get introPage1Body => 'اسکن کالا، فاکتور و پرداخت ترکیبی.';

  @override
  String get introPage2Title => 'انبار زیر کنترل';

  @override
  String get introPage2Body => 'موجودی هر انبار و هشدار کمبود.';

  @override
  String get introPage3Title => 'حساب مشتری‌ها';

  @override
  String get introPage3Body => 'بدهی، اقساط و چک‌ها.';

  @override
  String get introPage4Title => 'همه‌چیز آفلاین و امن';

  @override
  String get introPage4Body => 'بدون اینترنت کار می‌کند و پشتیبان‌گیری دارد.';

  @override
  String get demoChoiceTitle => 'آشنایی عملی با فروشگاه';

  @override
  String get demoChoiceExplanation =>
      'می‌توانید محیط نمونه را امتحان کنید یا مستقیم فروشگاه واقعی را تنظیم کنید. داده‌های نمونه واقعی نیستند.';

  @override
  String get demoChoiceDemo => 'انتخاب محیط آزمایشی';

  @override
  String get demoChoiceDemoTag => 'آزمایشی';

  @override
  String get demoChoiceReal => 'شروع تنظیم فروشگاه واقعی';

  @override
  String get demoStoreTypeTitle => 'نوع فروشگاه برای نمونه';

  @override
  String get demoStoreTypeUnavailableTitle =>
      'محیط آزمایشی در این نسخه فعال نیست';

  @override
  String get demoStoreTypeUnavailableExplanation =>
      'سرویس دامنه ایزوله‌سازی و حذف امن داده نمونه در این نسخه ارائه نشده است؛ برای جلوگیری از ورود داده آزمایشی به گزارش‌های واقعی، ایجاد محیط آزمایشی مسدود است. می‌توانید مستقیم فروشگاه واقعی را تنظیم کنید.';

  @override
  String get demoUnavailableRealSetup => 'شروع تنظیم فروشگاه واقعی';

  @override
  String get setupTitle => 'راه‌اندازی فروشگاه';

  @override
  String setupStepOf(int n, int total) {
    return 'مرحله $n از $total';
  }

  @override
  String get wizardWelcome =>
      'مراحل را می‌توانید اکنون کامل کنید یا بعداً از صفحه خانه ادامه دهید.';

  @override
  String get wizardContinue => 'ادامه';

  @override
  String get wizardBack => 'قبلی';

  @override
  String get wizardSkip => 'رد کردن';

  @override
  String get wizardFinish => 'پایان و ورود به فروشگاه';

  @override
  String get wizardSummaryTitle => 'خلاصه راه‌اندازی';

  @override
  String get wizardSummarySavedValues => 'مقادیر ذخیره‌شده';

  @override
  String get wizardSummarySkipped => 'مراحل ردشده/ناتمام';

  @override
  String get wizardSummaryNoSkipped => 'مرحله‌ای رد نشده است.';

  @override
  String get stepStoreProfileTitle => 'مشخصات فروشگاه';

  @override
  String get stepStoreProfileExplanation =>
      'نام فروشگاه برای ساخت فضای کاری لازم است.';

  @override
  String get storeNameLabel => 'نام فروشگاه';

  @override
  String get storeNameRequired => 'نام فروشگاه الزامی است.';

  @override
  String get ownerNameLabel => 'نام صاحب فروشگاه';

  @override
  String get addressNameLabel => 'نام خطاب';

  @override
  String get storeTypeLabel => 'صنف فروشگاه';

  @override
  String get storeTypeValueUnset => 'تعیین نشده';

  @override
  String get storeTypeUnavailableReason =>
      'کاتالوگ پروفایل صنف در این نسخه ارائه نشده است؛ تعیین صنف بدون ایجاد پروفایل ساختگی به بعد موکول می‌شود.';

  @override
  String get stepRegionalTitle => 'نمایش و تنظیمات منطقه‌ای';

  @override
  String get currencyLabel => 'واحد نمایش مبلغ';

  @override
  String get currencyToman => 'تومان';

  @override
  String get currencyRial => 'ریال';

  @override
  String get languageLabel => 'زبان';

  @override
  String get languagePersian => 'فارسی';

  @override
  String get languageEnglish => 'انگلیسی';

  @override
  String get languageEnglishDisabledReason =>
      'ترجمه رابط انگلیسی در این نسخه ارائه نشده است.';

  @override
  String get calendarLabel => 'تقویم';

  @override
  String get calendarJalali => 'شمسی';

  @override
  String get calendarGregorian => 'میلادی';

  @override
  String get digitsLabel => 'ارقام';

  @override
  String get digitsPersian => 'فارسی';

  @override
  String get digitsLatin => 'لاتین';

  @override
  String get noteStorageRial =>
      'مبلغ در پایگاه داده همیشه به ریال صحیح ذخیره می‌شود؛ تغییر واحد نمایش چیزی را بازنویسی نمی‌کند.';

  @override
  String get noteCalendarNoRewrite =>
      'تغییر تقویم فقط قالب نمایش را عوض می‌کند؛ تاریخ اسناد تغییر نمی‌کند.';

  @override
  String get stepLocationTitle => 'محل نگهداری پیش‌فرض موجودی';

  @override
  String get locationDefaultLabel => 'نام محل پیش‌فرض';

  @override
  String get locationDefaultName => 'موجودی فروشگاه';

  @override
  String get locationNote =>
      'برای فروشگاه ساده، انبار جداگانه لازم نیست؛ محل پیش‌فرض خود فروشگاه است.';

  @override
  String get stepProductStartTitle => 'نقطه شروع داده کالا';

  @override
  String get productStartImport => 'ورود از فایل صفحه‌گسترده';

  @override
  String get productStartAddLater => 'بعداً کالا اضافه می‌کنم';

  @override
  String get productStartEmpty => 'شروع با فهرست خالی';

  @override
  String get productStartImportUnavailableReason =>
      'سرویس واردسازی و اعتبارسنجی فایل در این نسخه ارائه نشده است؛ ورود بدون بازبینی و تأیید انجام نمی‌شود.';

  @override
  String get productStartNote =>
      'ورود کالا به‌تنهایی موجودی اولیه نمی‌سازد؛ ثبت موجودی فقط از مسیر کنترل‌شده اسناد انجام می‌شود.';

  @override
  String get homeSetupResumeTitle => 'تکمیل راه‌اندازی';

  @override
  String get homeSetupResumeExplanation => 'چند مرحله هنوز باقی مانده است.';

  @override
  String get homeSetupResumeStepPrefix => 'ادامه';

  @override
  String get homeFinancialOverviewTitle => 'نمای مالی';

  @override
  String get homeNeedsAttentionTitle => 'نیازمند توجه';

  @override
  String get cardCash => 'موجودی صندوق';

  @override
  String get cardBank => 'موجودی بانک';

  @override
  String get cardReceivedCheques => 'چک‌های دریافتی وصول‌نشده';

  @override
  String get cardIssuedCheques => 'چک‌های صادره تسویه‌نشده';

  @override
  String get metricNoSourceShort => 'منبع هنوز تنظیم نشده';

  @override
  String get metricNoSourceExplanation =>
      'حساب مرتبط با این شاخص هنوز از ماژول مالک آن فراهم نشده است؛ مقدار ساختگی نمایش داده نمی‌شود.';

  @override
  String get metricMaskedShort => 'پنهان‌شده';

  @override
  String metricStaleLabel(String time) {
    return 'داده قدیمی — آخرین به‌روزرسانی: $time';
  }

  @override
  String get assistantCardTitle => 'دستیار فروشگاه';

  @override
  String assistantLastCheck(String time) {
    return 'آخرین بررسی: $time';
  }

  @override
  String get assistantCalmMessage => 'فعلاً مورد فوری برای پیگیری پیدا نکردم.';

  @override
  String get assistantOpenAction => 'مشاهده';

  @override
  String get assistantPageTitle => 'دستیار فروشگاه';

  @override
  String get assistantFilterAll => 'همه';

  @override
  String get assistantFilterStock => 'موجودی';

  @override
  String get assistantFilterCheque => 'چک';

  @override
  String get assistantFilterOperations => 'عملیات';

  @override
  String get assistantEmptyTitle => 'پیام فعالی وجود ندارد';

  @override
  String get assistantEmptyExplanation =>
      'پیام‌ها فقط از داده معتبر ماژول مالک ساخته می‌شوند؛ هیچ پیام ساختگی تولید نمی‌شود.';

  @override
  String get assistantDisabledTitle => 'دستیار غیرفعال است';

  @override
  String get assistantDisabledExplanation =>
      'فعال‌سازی دستیار از تنظیمات اعلان‌ها و هشدارها انجام می‌شود.';

  @override
  String get assistantSourceLabel => 'منبع';

  @override
  String get assistantTimeLabel => 'زمان/بازه';

  @override
  String get assistantReasonLabel => 'دلیل';

  @override
  String get assistantValidityLabel => 'اعتبار';

  @override
  String get validityActive => 'فعال';

  @override
  String get validityResolved => 'رفع‌شده';

  @override
  String get validityStale => 'قدیمی';

  @override
  String get validitySourceUnavailable => 'منبع در دسترس نیست';

  @override
  String get assistantViewSource => 'مشاهده منبع';

  @override
  String get navHome => 'خانه';

  @override
  String get navSales => 'فروش';

  @override
  String get navProducts => 'کالاها';

  @override
  String get navFourthUnset => 'انتخاب مقصد';

  @override
  String get navMore => 'بیشتر';

  @override
  String get moduleNotAvailableTitle => 'این بخش در این نسخه در دسترس نیست';

  @override
  String get moduleNotAvailableExplanation =>
      'این مقصد با ماژول خودش در مرحله بعدی پیاده‌سازی می‌شود؛ هیچ داده یا صفحه ساختگی ارائه نشده است.';

  @override
  String get moreTitle => 'بیشتر';

  @override
  String get moreGroupAssistant => 'دستیار هوشمند';

  @override
  String get moreRowAssistant => 'تحلیل و پیشنهادهای فروشگاه';

  @override
  String get moreRowAssistantSubtitle =>
      'پیام‌های محلی، قانون‌محور و فقط‌خواندنی';

  @override
  String get moreGroupSettings => 'تنظیمات';

  @override
  String get moreRowSettings => 'تنظیمات فروشگاه و برنامه';

  @override
  String get moreRowSettingsSubtitle => 'گروه‌های کنترل مصوب';

  @override
  String get moreGroupHelp => 'راهنما و پشتیبانی';

  @override
  String get moreRowAbout => 'درباره برنامه';

  @override
  String get moreRowAboutSubtitle => 'نسخه برنامه و پخش دوباره معرفی';

  @override
  String get settingsTitle => 'تنظیمات';

  @override
  String get settingsSearchHint => 'جست‌وجوی تنظیمات';

  @override
  String get settingsSearchEmptyTitle => 'نتیجه‌ای پیدا نشد';

  @override
  String get settingsSearchEmptyExplanation =>
      'جست‌وجو فقط گروه‌ها و کنترل‌های موجود در تنظیمات را می‌پوشاند.';

  @override
  String get settingsSearchReset => 'پاک‌کردن جست‌وجو';

  @override
  String get groupRegional => 'نمایش و تنظیمات منطقه‌ای';

  @override
  String get groupRegionalSubtitle => 'واحد مبلغ، تقویم، ارقام';

  @override
  String get groupModules => 'قابلیت‌ها و ماژول‌ها';

  @override
  String get groupModulesSubtitle => 'مدیریت چک و فروش اقساطی';

  @override
  String get groupNavigation => 'ناوبری و صفحه خانه';

  @override
  String get groupNavigationSubtitle => 'جایگاه چهارم و شخصی‌سازی خانه';

  @override
  String get groupAppearance => 'ظاهر برنامه';

  @override
  String get groupAppearanceSubtitle => 'حالت روشن، تاریک و مطابق سیستم';

  @override
  String get groupNotifications => 'اعلان‌ها و هشدارها';

  @override
  String get groupNotificationsSubtitle => 'دستیار محلی و دسته پیام‌ها';

  @override
  String get groupAbout => 'درباره برنامه و راهنما';

  @override
  String get groupAboutSubtitle => 'نسخه و معرفی مجدد';

  @override
  String get regionalPageTitle => 'نمایش و تنظیمات منطقه‌ای';

  @override
  String get thousandSeparatorLabel => 'جداکننده هزارگان';

  @override
  String get threeZeroHelperLabel => 'افزودن سریع سه صفر';

  @override
  String threeZeroHelperPreview(String preview) {
    return 'پیش‌نمایش: $preview';
  }

  @override
  String get onOption => 'روشن';

  @override
  String get offOption => 'خاموش';

  @override
  String get modulesPageTitle => 'قابلیت‌ها و ماژول‌ها';

  @override
  String get moduleChequesTitle => 'مدیریت چک';

  @override
  String get moduleChequesEffect =>
      'با خاموش‌شدن، روش پرداخت چک و مسیرهای ثبت چک جدید از همه مسیرها پنهان می‌شود؛ داده‌های تاریخی حذف نمی‌شوند.';

  @override
  String get moduleInstallmentsTitle => 'فروش اقساطی';

  @override
  String get moduleInstallmentsEffect =>
      'با خاموش‌شدن، گزینه اقساط و مسیرهای وابسته پنهان می‌شود؛ داده‌های تاریخی حذف نمی‌شوند.';

  @override
  String get moduleDisableConfirmTitle => 'خاموش‌کردن ماژول';

  @override
  String get moduleDisableConfirmBody =>
      'مسیرهای ایجاد عملیات جدید این ماژول پنهان می‌شوند و داده تاریخی باقی می‌ماند. ادامه می‌دهید؟';

  @override
  String get cancelAction => 'انصراف';

  @override
  String get confirmAction => 'تأیید';

  @override
  String get navigationPageTitle => 'ناوبری و صفحه خانه';

  @override
  String get navSectionBottomNav => 'ناوبری پایین';

  @override
  String get fourthSlotSettingLabel => 'مقصد جایگاه چهارم';

  @override
  String get fourthSlotUnsetValue => 'تنظیم نشده';

  @override
  String get navPreviewLabel => 'پیش‌نمایش نوار پایین';

  @override
  String get homeCustomizationSection => 'شخصی‌سازی خانه';

  @override
  String get greetingToggleLabel => 'نمایش خوشامد با نام خطاب';

  @override
  String get shortcutsCatalogLabel => 'میان‌برهای صفحه خانه';

  @override
  String get shortcutNewSale => 'فروش جدید';

  @override
  String get shortcutAddProduct => 'افزودن کالا';

  @override
  String get shortcutReceive => 'دریافت وجه';

  @override
  String get shortcutScan => 'اسکن';

  @override
  String get shortcutUnavailableReason =>
      'مسیر عملیات در این نسخه فعال نشده است.';

  @override
  String get appearancePageTitle => 'ظاهر برنامه';

  @override
  String get appearanceModeLight => 'روشن';

  @override
  String get appearanceModeDark => 'تاریک';

  @override
  String get appearanceModeSystem => 'مطابق سیستم';

  @override
  String get appearancePreviewTitle => 'پیش‌نمایش پوسته فعلی';

  @override
  String get appearancePreviewCardLabel => 'نمونه کارت';

  @override
  String get appearancePreviewPrimaryLabel => 'دکمه اصلی';

  @override
  String get appearanceApply => 'اعمال';

  @override
  String get assistantSettingsTitle => 'اعلان‌ها و هشدارها';

  @override
  String get assistantEnableLabel => 'دستیار محلی';

  @override
  String get assistantEnableSubtitle =>
      'فعال/غیرفعال‌کردن تحلیل محلی قانون‌محور';

  @override
  String get assistantCategoriesLabel => 'دسته پیام‌های پشتیبانی‌شده';

  @override
  String get categoryLowStock => 'موجودی کم';

  @override
  String get categoryLowMovement => 'کالای کم‌گردش یا بدون گردش';

  @override
  String get categoryDueCheque => 'چک سررسیدشده';

  @override
  String get categoryDueChequeRequiresModule =>
      'فقط وقتی ماژول چک فعال است نمایش داده می‌شود.';

  @override
  String get categoryIncompleteOps => 'یادآوری عملیات ناتمام معتبر';

  @override
  String get notificationsGroupLabel => 'اعلان سیستم (اندروید)';

  @override
  String get notificationsPrefLabel => 'ترجیح اعلان اندروید';

  @override
  String get notificationsPermissionLabel => 'وضعیت مجوز اعلان';

  @override
  String get notificationsPermissionUnset => 'در این نسخه تنظیم نشده است';

  @override
  String get assistantSettingsNote =>
      'خاموش‌کردن دستیار، داده یا ماژول اصلی را غیرفعال نمی‌کند؛ پیام‌های دستیار فقط‌خواندنی‌اند.';

  @override
  String get aboutPageTitle => 'درباره برنامه';

  @override
  String get aboutVersionLabel => 'نسخه';

  @override
  String get aboutReplayIntro => 'پخش دوباره معرفی';

  @override
  String get aboutReservedUsers => 'کاربران و دسترسی‌ها';

  @override
  String get aboutReservedSync => 'همگام‌سازی با سرور';

  @override
  String get aboutReservedNote => 'غیرفعال و رزرو (خارج از دامنه نسخه اول).';

  @override
  String moduleDisabledRowSuffix(String reason) {
    return 'غیرفعال — $reason';
  }

  @override
  String get themeLoadErrorFallback => 'بازگشت به پوسته معتبر پیش‌فرض';

  @override
  String get saveSuccessGeneric => 'ذخیره شد';

  @override
  String get settingsSaveFailed => 'ذخیره انجام نشد؛ مقدار قبلی حفظ شد.';

  @override
  String get selectionSheetTitle => 'انتخاب';

  @override
  String get selectedIndicator => 'انتخاب‌شده';

  @override
  String get productListTitle => 'کالاها';

  @override
  String get productListExcelImport => 'ورود از اکسل';

  @override
  String get productListNewProduct => 'کالای جدید';

  @override
  String get productListQuickAdd => 'ثبت سریع کالا';

  @override
  String get productListSearchHint => 'جست‌وجو بر اساس نام، کد یا بارکد';

  @override
  String get productListScanAction => 'اسکن بارکد';

  @override
  String get productListScanUnavailable =>
      'اسکن با دوربین پس از تأیید ماتریس دستگاهی (D-6) فعال می‌شود؛ جست‌وجوی دستی در دسترس است.';

  @override
  String productListSummaryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count کالا',
      zero: 'کالایی نیست',
    );
    return '$_temp0';
  }

  @override
  String get productListSummaryValue => 'ارزش موجودی به قیمت خرید';

  @override
  String get productListStatusAll => 'همه';

  @override
  String get productListStatusInStock => 'موجود';

  @override
  String get productListStatusOut => 'تمام‌شده';

  @override
  String get productListStatusBelowMin => 'زیر حداقل';

  @override
  String get productListAllWarehouses => 'همه انبارها';

  @override
  String get productListSortPanelTitle => 'مرتب‌سازی و فیلتر';

  @override
  String get productListSortName => 'نام کالا';

  @override
  String get productListSortStock => 'موجودی';

  @override
  String get productListSortPrice => 'قیمت';

  @override
  String get productListSortNewest => 'جدیدترین';

  @override
  String get productListSortBestSelling => 'پرفروش‌ترین';

  @override
  String get productListSortLastSold => 'آخرین فروش';

  @override
  String get productListManageCategories => 'مدیریت دسته‌ها';

  @override
  String get productListManageTags => 'مدیریت برچسب‌ها';

  @override
  String get productListCategoryFilter => 'دسته و زیرگروه';

  @override
  String get productListApplyFilter => 'اعمال';

  @override
  String get productListClearFilter => 'پاک‌کردن';

  @override
  String get productListEmptyTitle => 'هنوز کالایی ثبت نشده است';

  @override
  String get productListEmptyExplanation =>
      'با «کالای جدید» اولین کالا را ثبت کنید یا با «ثبت سریع کالا» در چهار فیلد شروع کنید.';

  @override
  String get productListNoResults => 'نتیجه‌ای برای این جست‌وجو/فیلتر نیست';

  @override
  String get productListClearSearch => 'پاک‌کردن عبارت جست‌وجو';

  @override
  String get productListArchivedBadge => 'آرشیو';

  @override
  String get productListLowStockLabel => 'زیر حداقل';

  @override
  String get productListOutOfStockLabel => 'تمام‌شده';

  @override
  String get productListAddToInvoice => 'افزودن به فاکتور';

  @override
  String get productListInvoiceUnavailable =>
      'گردش فروش در این نسخه ارائه نشده است؛ افزودن به فاکتور با ماژول فاکتور فعال می‌شود. داده کالا دست‌نخورده ماند.';

  @override
  String get productListViewCompact => 'فشرده';

  @override
  String get productListViewCard => 'کارتی';

  @override
  String get productListViewGrid => 'شبکه‌ای';

  @override
  String get productListViewTable => 'جدولی';

  @override
  String productListSelectionCount(int count) {
    return '$count کالا انتخاب شده';
  }

  @override
  String get productListCancelSelection => 'لغو انتخاب';

  @override
  String get productListBulkArchive => 'آرشیو';

  @override
  String get productListBulkActivate => 'فعال‌سازی';

  @override
  String productListBulkArchiveConfirm(int count) {
    return 'آرشیو $count کالای انتخابی؟ سوابق حفظ می‌شود و این کالاها در فروش جدید قابل انتخاب نیستند.';
  }

  @override
  String get productListNeedsPrice => 'نیازمند تعیین قیمت';

  @override
  String get productLoadFailed => 'خواندن داده کالا ناموفق بود.';

  @override
  String get productSaveFailed =>
      'ذخیره کالا انجام نشد؛ داده‌های واردشده حفظ شدند.';

  @override
  String get productQuickAddTitle => 'ثبت سریع کالا';

  @override
  String get productQuickAddNameLabel => 'نام کالا';

  @override
  String get productQuickAddCategoryLabel => 'دسته‌بندی';

  @override
  String get productQuickAddUnitLabel => 'واحد پایه';

  @override
  String get productQuickAddPriceLabel => 'قیمت پیش‌فرض فروش';

  @override
  String get productQuickAddSave => 'ذخیره کالا';

  @override
  String get productQuickAddContinue => 'تکمیل اطلاعات کالا';

  @override
  String get productFormTitleNew => 'کالای جدید';

  @override
  String get productFormTitleEdit => 'ویرایش کالا';

  @override
  String get productFormSave => 'ذخیره کالا';

  @override
  String get productFormSaveChanges => 'ذخیره تغییرات';

  @override
  String get productFormCodeLabel => 'کد داخلی کالا';

  @override
  String get productFormCodeAuto => 'تولید خودکار در زمان ذخیره';

  @override
  String get productFormArchiveToggle => 'کالای بایگانی‌شده';

  @override
  String get productFormArchiveConfirm =>
      'با آرشیو، این کالا در فروش جدید قابل انتخاب نیست اما سوابق و اسناد قبلی حفظ می‌شوند.';

  @override
  String get productFormImageSection => 'تصویر کالا';

  @override
  String get productFormImageAdd => 'افزودن تصویر';

  @override
  String get productFormImagePrimary => 'تصویر اصلی';

  @override
  String get productFormNameLabel => 'نام کالا';

  @override
  String get productFormCategoryLabel => 'دسته‌بندی';

  @override
  String get productFormCategoryUncategorized => 'دسته‌بندی‌نشده';

  @override
  String get productFormUnitsSection => 'واحدها';

  @override
  String get productFormBaseUnitLabel => 'واحد پایه';

  @override
  String get productFormAddSubUnit => 'افزودن واحد فرعی';

  @override
  String get productFormSubUnitLabel => 'واحد فرعی';

  @override
  String get productFormConversionLabel => 'ضریب تبدیل به واحد پایه';

  @override
  String get productFormBarcodesSection => 'بارکدها';

  @override
  String get productFormAddBarcode => 'افزودن بارکد';

  @override
  String get productFormBarcodeProduct => 'بارکد کالا';

  @override
  String get productFormBarcodeUnit => 'بارکد واحد';

  @override
  String get productFormStockSection => 'موجودی';

  @override
  String get productFormStockNotRecorded => 'موجودی هنوز ثبت نشده است';

  @override
  String get productFormMinStockSection => 'حداقل موجودی';

  @override
  String get productFormAddMinStock => 'افزودن آستانه برای انبار';

  @override
  String get productFormPurchaseRefLabel => 'قیمت خرید مرجع';

  @override
  String get productFormPurchaseRefHint => 'اطلاعاتی؛ بهای واقعی موجودی نیست';

  @override
  String get productFormSalePriceLabel => 'قیمت فروش اصلی';

  @override
  String get productFormPriceDetails => 'جزئیات قیمت';

  @override
  String productFormPriceLevel(int level) {
    return 'سطح $level';
  }

  @override
  String get productFormDefaultLevel => 'پیش‌فرض';

  @override
  String get productFormMinimumSalePrice => 'حداقل قیمت فروش';

  @override
  String get productFormMethodManual => 'دستی';

  @override
  String get productFormMethodPercent => 'درصد';

  @override
  String get productFormMethodFormula => 'فرمول';

  @override
  String get productFormPercentBase => 'مبنای درصد';

  @override
  String get productFormPercentBaseWac => 'میانگین موزون';

  @override
  String get productFormPercentBaseLastPurchase => 'آخرین قیمت خرید';

  @override
  String get productFormPercentBaseManualCost => 'بهای دستی';

  @override
  String get productFormPercentValue => 'درصد سود';

  @override
  String get productFormFormulaInvalid =>
      'فرمول نامعتبر است؛ فقط متغیرها و عملگرهای مجاز قابل استفاده‌اند.';

  @override
  String get productFormSuggestedPrice => 'پیشنهاد محاسبه‌شده';

  @override
  String get productFormRulesSection => 'قواعد قیمت گروه مشتری و تعداد';

  @override
  String get productFormAddRule => 'افزودن قاعده';

  @override
  String get productFormRuleGroup => 'گروه مشتری';

  @override
  String get productFormRuleMinQty => 'حداقل تعداد (واحد پایه)';

  @override
  String get productFormRuleTargetLevel => 'سطح قیمت هدف';

  @override
  String get productFormRuleCombined => 'ترکیبی';

  @override
  String get productFormRuleGroupOnly => 'گروه مشتری';

  @override
  String get productFormRuleQtyOnly => 'آستانه تعداد';

  @override
  String get productFormNoGroups =>
      'گروهی تعریف نشده است؛ مدیریت گروه مشتریان با ماژول اشخاص ارائه می‌شود.';

  @override
  String get productFormTemporarySection => 'قیمت موقت';

  @override
  String get productFormStartTemporary => 'شروع قیمت موقت';

  @override
  String get productFormTemporaryLevel => 'سطح';

  @override
  String get productFormTemporaryDefault => 'تغییر سطح پیش‌فرض';

  @override
  String get productFormTemporaryFixed => 'مبلغ ثابت';

  @override
  String get productFormTemporaryFormula => 'فرمولی/درصدی';

  @override
  String get productFormTemporaryStart => 'تاریخ شروع';

  @override
  String get productFormTemporaryEnd => 'تاریخ پایان';

  @override
  String get productFormTemporaryReason => 'دلیل';

  @override
  String get productFormEndTemporary => 'پایان دادن به قیمت موقت';

  @override
  String get productFormTemporaryActiveNotice =>
      'یک قیمت موقت فعال روی این سطح است؛ با پایان دوره، تنظیمات قبلی از snapshot بازگردانده می‌شود.';

  @override
  String get productFormMoreSection => 'اطلاعات تکمیلی';

  @override
  String get productFormTagsLabel => 'برچسب‌ها';

  @override
  String get productFormAttributesLabel => 'ویژگی‌ها';

  @override
  String get productFormVariantsLabel => 'تنوع‌ها';

  @override
  String get productFormVariantsEnable => 'فعال‌سازی قابلیت تنوع';

  @override
  String get productFormAddVariantAxis => 'افزودن ویژگی تنوع';

  @override
  String get productFormAddCombination => 'افزودن ترکیب قابل فروش';

  @override
  String get productFormVariantSharedPrice => 'قیمت مشترک';

  @override
  String get productFormVariantIndependentPrice => 'قیمت مستقل';

  @override
  String get productFormUnsavedChangesTitle => 'خروج از فرم؟';

  @override
  String get productFormUnsavedChangesBody =>
      'تغییرات ذخیره‌نشده از بین می‌رود.';

  @override
  String get productFormLeave => 'خروج بدون ذخیره';

  @override
  String get productFormStay => 'ادامه ویرایش';

  @override
  String get productFormRequiredField => 'این فیلد الزامی است';

  @override
  String get productFormDuplicateCode =>
      'این کد قبلاً برای کالای دیگری ثبت شده است';

  @override
  String get productFormDuplicateBarcode =>
      'این بارکد قبلاً به کالای دیگری اختصاص یافته است';

  @override
  String get productCategoryMovePreviewTitle => 'پیش‌نمایش انتقال دسته';

  @override
  String get productCategoryMoveCompatible => 'مقادیر سازگار حفظ می‌شوند';

  @override
  String get productCategoryMoveIncompatible =>
      'مقادیر ناسازگار — تعیین تکلیف لازم است';

  @override
  String get productCategoryMoveMap => 'نگاشت به ویژگی مقصد';

  @override
  String get productCategoryMoveKeepLegacy => 'نگهداری به‌عنوان مقدار قدیمی';

  @override
  String get productCategoryMoveRemove => 'حذف از مشخصات فعال';

  @override
  String get productCategoryMoveApply => 'اعمال انتقال';

  @override
  String get productDetailsTitle => 'جزئیات کالا';

  @override
  String get productDetailsEdit => 'ویرایش';

  @override
  String get productDetailsOverview => 'نمای کلی';

  @override
  String get productDetailsInventory => 'موجودی';

  @override
  String get productDetailsPrices => 'قیمت‌ها';

  @override
  String get productDetailsUnitsBarcodes => 'واحدها و بارکدها';

  @override
  String get productDetailsVariants => 'تنوع‌ها';

  @override
  String get productDetailsMovements => 'گردش موجودی';

  @override
  String get productDetailsDocuments => 'اسناد و سوابق';

  @override
  String get productDetailsArchiveAction => 'آرشیو';

  @override
  String get productDetailsReactivateAction => 'فعال‌سازی مجدد';

  @override
  String get productDetailsCopyCode => 'کپی کد';

  @override
  String get productDetailsCopied => 'کپی شد';

  @override
  String get productDetailsReceiveStock => 'ورود موجودی';

  @override
  String get productDetailsTransfer => 'انتقال بین انبارها';

  @override
  String get productDetailsStocktake => 'انبارگردانی';

  @override
  String get productDetailsMovementsLink => 'گردش‌ها';

  @override
  String get productDetailsPurchaseRefNote =>
      'قیمت خرید مرجع — اطلاعاتی؛ نه بهای واقعی موجودی';

  @override
  String get productDetailsMinSalePriceNote => 'حداقل قیمت فروش';

  @override
  String get productDetailsNoMovements => 'گردشی ثبت نشده است';

  @override
  String get productDetailsNoDocuments => 'سند مرتبطی وجود ندارد';

  @override
  String get productDetailsNoHistory => 'تغییری ثبت نشده است';

  @override
  String get productDetailsDocumentsGroup => 'اسناد عملیاتی مرتبط';

  @override
  String get productDetailsHistoryGroup => 'تاریخچه تغییر ویژگی‌های کالا';

  @override
  String get productDetailsVariantActive => 'فعال';

  @override
  String get productDetailsVariantInactive => 'غیرفعال';

  @override
  String get categoryPageTitle => 'مدیریت دسته‌ها';

  @override
  String get categoryAddGroup => 'افزودن دسته';

  @override
  String get categoryAddSubgroup => 'افزودن زیرگروه';

  @override
  String get categoryRename => 'تغییر نام';

  @override
  String get categoryMove => 'جابه‌جایی';

  @override
  String get categoryDeactivate => 'غیرفعال‌سازی';

  @override
  String get categoryProtected => 'دسته پیش‌فرض — قابل حذف یا جابه‌جایی نیست';

  @override
  String get categoryHasDependencies =>
      'این دسته کالا یا زیرگروه دارد و حذف آن مجاز نیست';

  @override
  String get tagPageTitle => 'مدیریت برچسب‌ها';

  @override
  String get tagAdd => 'برچسب جدید';

  @override
  String get tagDeactivate => 'غیرفعال‌سازی';

  @override
  String get tagInactiveNote =>
      'برچسب غیرفعال برای کالاهای جدید قابل انتخاب نیست؛ ارتباط‌های قبلی حفظ می‌شود.';

  @override
  String get attributePageTitle => 'ویژگی‌های دسته';

  @override
  String get attributeInherited => 'ارث‌رسیده';

  @override
  String get attributeOwn => 'مخصوص این دسته';

  @override
  String get attributeAdd => 'افزودن ویژگی';

  @override
  String get attributeTypeText => 'متن';

  @override
  String get attributeTypeNumber => 'عدد';

  @override
  String get attributeTypeSelect => 'انتخابی';

  @override
  String get attributeTypeDate => 'تاریخ';

  @override
  String get attributeRequired => 'اجباری';

  @override
  String get attributeOptional => 'اختیاری';

  @override
  String get attributeOptionsLabel => 'گزینه‌ها';

  @override
  String get attributeHideInherited => 'عدم نمایش در این زیرگروه';

  @override
  String get attributeShowInherited => 'نمایش در این زیرگروه';

  @override
  String get productDeletedPriceState => 'قیمت معتبر ثبت نشده است';

  @override
  String get productCategoryMoveChangedNotice =>
      'با تغییر دسته، ویژگی‌های ناسازگار باید تعیین تکلیف شوند؛ هیچ داده‌ای بی‌صدا حذف نمی‌شود.';

  @override
  String get stateEmptyCategories => 'دسته‌ای ثبت نشده است';

  @override
  String get stateEmptyTags => 'برچسبی ثبت نشده است';

  @override
  String get stateEmptyAttributes => 'برای این دسته ویژگی‌ای تعریف نشده است';
}
