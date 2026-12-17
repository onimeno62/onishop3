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
}
