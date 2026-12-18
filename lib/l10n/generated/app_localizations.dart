import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('fa')];

  /// No description provided for @appTitle.
  ///
  /// In fa, this message translates to:
  /// **'oniShop'**
  String get appTitle;

  /// No description provided for @databaseCoreReadyMessage.
  ///
  /// In fa, this message translates to:
  /// **'هسته دیتابیس آماده است — رابط کاربری در مرحله بعدی توسعه'**
  String get databaseCoreReadyMessage;

  /// No description provided for @stateLoadingTitle.
  ///
  /// In fa, this message translates to:
  /// **'در حال بارگذاری…'**
  String get stateLoadingTitle;

  /// No description provided for @stateEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'موردی برای نمایش نیست'**
  String get stateEmptyTitle;

  /// No description provided for @stateOfflineTitle.
  ///
  /// In fa, this message translates to:
  /// **'حالت آفلاین'**
  String get stateOfflineTitle;

  /// No description provided for @stateOfflineExplanation.
  ///
  /// In fa, this message translates to:
  /// **'داده‌های محلی در دسترس است؛ داده تازه با بازگشت اتصال به‌روزرسانی می‌شود.'**
  String get stateOfflineExplanation;

  /// No description provided for @stateErrorTitle.
  ///
  /// In fa, this message translates to:
  /// **'خطا'**
  String get stateErrorTitle;

  /// No description provided for @stateDisabledTitle.
  ///
  /// In fa, this message translates to:
  /// **'غیرفعال'**
  String get stateDisabledTitle;

  /// No description provided for @retryAction.
  ///
  /// In fa, this message translates to:
  /// **'تلاش دوباره'**
  String get retryAction;

  /// No description provided for @launchPreparing.
  ///
  /// In fa, this message translates to:
  /// **'در حال آماده‌سازی'**
  String get launchPreparing;

  /// No description provided for @launchChecking.
  ///
  /// In fa, this message translates to:
  /// **'بررسی اطلاعات محلی برنامه'**
  String get launchChecking;

  /// No description provided for @launchErrorTitle.
  ///
  /// In fa, this message translates to:
  /// **'آماده‌سازی انجام نشد'**
  String get launchErrorTitle;

  /// No description provided for @launchErrorExplanation.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعات قبلی حفظ شده‌اند. می‌توانید تلاش دوباره کنید.'**
  String get launchErrorExplanation;

  /// No description provided for @introSkip.
  ///
  /// In fa, this message translates to:
  /// **'رد کردن'**
  String get introSkip;

  /// No description provided for @introNext.
  ///
  /// In fa, this message translates to:
  /// **'بعدی'**
  String get introNext;

  /// No description provided for @introBack.
  ///
  /// In fa, this message translates to:
  /// **'قبلی'**
  String get introBack;

  /// No description provided for @introTitle.
  ///
  /// In fa, this message translates to:
  /// **'معرفی برنامه'**
  String get introTitle;

  /// No description provided for @introPage1Title.
  ///
  /// In fa, this message translates to:
  /// **'فروش سریع'**
  String get introPage1Title;

  /// No description provided for @introPage1Body.
  ///
  /// In fa, this message translates to:
  /// **'اسکن کالا، فاکتور و پرداخت ترکیبی.'**
  String get introPage1Body;

  /// No description provided for @introPage2Title.
  ///
  /// In fa, this message translates to:
  /// **'انبار زیر کنترل'**
  String get introPage2Title;

  /// No description provided for @introPage2Body.
  ///
  /// In fa, this message translates to:
  /// **'موجودی هر انبار و هشدار کمبود.'**
  String get introPage2Body;

  /// No description provided for @introPage3Title.
  ///
  /// In fa, this message translates to:
  /// **'حساب مشتری‌ها'**
  String get introPage3Title;

  /// No description provided for @introPage3Body.
  ///
  /// In fa, this message translates to:
  /// **'بدهی، اقساط و چک‌ها.'**
  String get introPage3Body;

  /// No description provided for @introPage4Title.
  ///
  /// In fa, this message translates to:
  /// **'همه‌چیز آفلاین و امن'**
  String get introPage4Title;

  /// No description provided for @introPage4Body.
  ///
  /// In fa, this message translates to:
  /// **'بدون اینترنت کار می‌کند و پشتیبان‌گیری دارد.'**
  String get introPage4Body;

  /// No description provided for @demoChoiceTitle.
  ///
  /// In fa, this message translates to:
  /// **'آشنایی عملی با فروشگاه'**
  String get demoChoiceTitle;

  /// No description provided for @demoChoiceExplanation.
  ///
  /// In fa, this message translates to:
  /// **'می‌توانید محیط نمونه را امتحان کنید یا مستقیم فروشگاه واقعی را تنظیم کنید. داده‌های نمونه واقعی نیستند.'**
  String get demoChoiceExplanation;

  /// No description provided for @demoChoiceDemo.
  ///
  /// In fa, this message translates to:
  /// **'انتخاب محیط آزمایشی'**
  String get demoChoiceDemo;

  /// No description provided for @demoChoiceDemoTag.
  ///
  /// In fa, this message translates to:
  /// **'آزمایشی'**
  String get demoChoiceDemoTag;

  /// No description provided for @demoChoiceReal.
  ///
  /// In fa, this message translates to:
  /// **'شروع تنظیم فروشگاه واقعی'**
  String get demoChoiceReal;

  /// No description provided for @demoStoreTypeTitle.
  ///
  /// In fa, this message translates to:
  /// **'نوع فروشگاه برای نمونه'**
  String get demoStoreTypeTitle;

  /// No description provided for @demoStoreTypeUnavailableTitle.
  ///
  /// In fa, this message translates to:
  /// **'محیط آزمایشی در این نسخه فعال نیست'**
  String get demoStoreTypeUnavailableTitle;

  /// No description provided for @demoStoreTypeUnavailableExplanation.
  ///
  /// In fa, this message translates to:
  /// **'سرویس دامنه ایزوله‌سازی و حذف امن داده نمونه در این نسخه ارائه نشده است؛ برای جلوگیری از ورود داده آزمایشی به گزارش‌های واقعی، ایجاد محیط آزمایشی مسدود است. می‌توانید مستقیم فروشگاه واقعی را تنظیم کنید.'**
  String get demoStoreTypeUnavailableExplanation;

  /// No description provided for @demoUnavailableRealSetup.
  ///
  /// In fa, this message translates to:
  /// **'شروع تنظیم فروشگاه واقعی'**
  String get demoUnavailableRealSetup;

  /// No description provided for @setupTitle.
  ///
  /// In fa, this message translates to:
  /// **'راه‌اندازی فروشگاه'**
  String get setupTitle;

  /// No description provided for @setupStepOf.
  ///
  /// In fa, this message translates to:
  /// **'مرحله {n} از {total}'**
  String setupStepOf(int n, int total);

  /// No description provided for @wizardWelcome.
  ///
  /// In fa, this message translates to:
  /// **'مراحل را می‌توانید اکنون کامل کنید یا بعداً از صفحه خانه ادامه دهید.'**
  String get wizardWelcome;

  /// No description provided for @wizardContinue.
  ///
  /// In fa, this message translates to:
  /// **'ادامه'**
  String get wizardContinue;

  /// No description provided for @wizardBack.
  ///
  /// In fa, this message translates to:
  /// **'قبلی'**
  String get wizardBack;

  /// No description provided for @wizardSkip.
  ///
  /// In fa, this message translates to:
  /// **'رد کردن'**
  String get wizardSkip;

  /// No description provided for @wizardFinish.
  ///
  /// In fa, this message translates to:
  /// **'پایان و ورود به فروشگاه'**
  String get wizardFinish;

  /// No description provided for @wizardSummaryTitle.
  ///
  /// In fa, this message translates to:
  /// **'خلاصه راه‌اندازی'**
  String get wizardSummaryTitle;

  /// No description provided for @wizardSummarySavedValues.
  ///
  /// In fa, this message translates to:
  /// **'مقادیر ذخیره‌شده'**
  String get wizardSummarySavedValues;

  /// No description provided for @wizardSummarySkipped.
  ///
  /// In fa, this message translates to:
  /// **'مراحل ردشده/ناتمام'**
  String get wizardSummarySkipped;

  /// No description provided for @wizardSummaryNoSkipped.
  ///
  /// In fa, this message translates to:
  /// **'مرحله‌ای رد نشده است.'**
  String get wizardSummaryNoSkipped;

  /// No description provided for @stepStoreProfileTitle.
  ///
  /// In fa, this message translates to:
  /// **'مشخصات فروشگاه'**
  String get stepStoreProfileTitle;

  /// No description provided for @stepStoreProfileExplanation.
  ///
  /// In fa, this message translates to:
  /// **'نام فروشگاه برای ساخت فضای کاری لازم است.'**
  String get stepStoreProfileExplanation;

  /// No description provided for @storeNameLabel.
  ///
  /// In fa, this message translates to:
  /// **'نام فروشگاه'**
  String get storeNameLabel;

  /// No description provided for @storeNameRequired.
  ///
  /// In fa, this message translates to:
  /// **'نام فروشگاه الزامی است.'**
  String get storeNameRequired;

  /// No description provided for @ownerNameLabel.
  ///
  /// In fa, this message translates to:
  /// **'نام صاحب فروشگاه'**
  String get ownerNameLabel;

  /// No description provided for @addressNameLabel.
  ///
  /// In fa, this message translates to:
  /// **'نام خطاب'**
  String get addressNameLabel;

  /// No description provided for @storeTypeLabel.
  ///
  /// In fa, this message translates to:
  /// **'صنف فروشگاه'**
  String get storeTypeLabel;

  /// No description provided for @storeTypeValueUnset.
  ///
  /// In fa, this message translates to:
  /// **'تعیین نشده'**
  String get storeTypeValueUnset;

  /// No description provided for @storeTypeUnavailableReason.
  ///
  /// In fa, this message translates to:
  /// **'کاتالوگ پروفایل صنف در این نسخه ارائه نشده است؛ تعیین صنف بدون ایجاد پروفایل ساختگی به بعد موکول می‌شود.'**
  String get storeTypeUnavailableReason;

  /// No description provided for @stepRegionalTitle.
  ///
  /// In fa, this message translates to:
  /// **'نمایش و تنظیمات منطقه‌ای'**
  String get stepRegionalTitle;

  /// No description provided for @currencyLabel.
  ///
  /// In fa, this message translates to:
  /// **'واحد نمایش مبلغ'**
  String get currencyLabel;

  /// No description provided for @currencyToman.
  ///
  /// In fa, this message translates to:
  /// **'تومان'**
  String get currencyToman;

  /// No description provided for @currencyRial.
  ///
  /// In fa, this message translates to:
  /// **'ریال'**
  String get currencyRial;

  /// No description provided for @languageLabel.
  ///
  /// In fa, this message translates to:
  /// **'زبان'**
  String get languageLabel;

  /// No description provided for @languagePersian.
  ///
  /// In fa, this message translates to:
  /// **'فارسی'**
  String get languagePersian;

  /// No description provided for @languageEnglish.
  ///
  /// In fa, this message translates to:
  /// **'انگلیسی'**
  String get languageEnglish;

  /// No description provided for @languageEnglishDisabledReason.
  ///
  /// In fa, this message translates to:
  /// **'ترجمه رابط انگلیسی در این نسخه ارائه نشده است.'**
  String get languageEnglishDisabledReason;

  /// No description provided for @calendarLabel.
  ///
  /// In fa, this message translates to:
  /// **'تقویم'**
  String get calendarLabel;

  /// No description provided for @calendarJalali.
  ///
  /// In fa, this message translates to:
  /// **'شمسی'**
  String get calendarJalali;

  /// No description provided for @calendarGregorian.
  ///
  /// In fa, this message translates to:
  /// **'میلادی'**
  String get calendarGregorian;

  /// No description provided for @digitsLabel.
  ///
  /// In fa, this message translates to:
  /// **'ارقام'**
  String get digitsLabel;

  /// No description provided for @digitsPersian.
  ///
  /// In fa, this message translates to:
  /// **'فارسی'**
  String get digitsPersian;

  /// No description provided for @digitsLatin.
  ///
  /// In fa, this message translates to:
  /// **'لاتین'**
  String get digitsLatin;

  /// No description provided for @noteStorageRial.
  ///
  /// In fa, this message translates to:
  /// **'مبلغ در پایگاه داده همیشه به ریال صحیح ذخیره می‌شود؛ تغییر واحد نمایش چیزی را بازنویسی نمی‌کند.'**
  String get noteStorageRial;

  /// No description provided for @noteCalendarNoRewrite.
  ///
  /// In fa, this message translates to:
  /// **'تغییر تقویم فقط قالب نمایش را عوض می‌کند؛ تاریخ اسناد تغییر نمی‌کند.'**
  String get noteCalendarNoRewrite;

  /// No description provided for @stepLocationTitle.
  ///
  /// In fa, this message translates to:
  /// **'محل نگهداری پیش‌فرض موجودی'**
  String get stepLocationTitle;

  /// No description provided for @locationDefaultLabel.
  ///
  /// In fa, this message translates to:
  /// **'نام محل پیش‌فرض'**
  String get locationDefaultLabel;

  /// No description provided for @locationDefaultName.
  ///
  /// In fa, this message translates to:
  /// **'موجودی فروشگاه'**
  String get locationDefaultName;

  /// No description provided for @locationNote.
  ///
  /// In fa, this message translates to:
  /// **'برای فروشگاه ساده، انبار جداگانه لازم نیست؛ محل پیش‌فرض خود فروشگاه است.'**
  String get locationNote;

  /// No description provided for @stepProductStartTitle.
  ///
  /// In fa, this message translates to:
  /// **'نقطه شروع داده کالا'**
  String get stepProductStartTitle;

  /// No description provided for @productStartImport.
  ///
  /// In fa, this message translates to:
  /// **'ورود از فایل صفحه‌گسترده'**
  String get productStartImport;

  /// No description provided for @productStartAddLater.
  ///
  /// In fa, this message translates to:
  /// **'بعداً کالا اضافه می‌کنم'**
  String get productStartAddLater;

  /// No description provided for @productStartEmpty.
  ///
  /// In fa, this message translates to:
  /// **'شروع با فهرست خالی'**
  String get productStartEmpty;

  /// No description provided for @productStartImportUnavailableReason.
  ///
  /// In fa, this message translates to:
  /// **'سرویس واردسازی و اعتبارسنجی فایل در این نسخه ارائه نشده است؛ ورود بدون بازبینی و تأیید انجام نمی‌شود.'**
  String get productStartImportUnavailableReason;

  /// No description provided for @productStartNote.
  ///
  /// In fa, this message translates to:
  /// **'ورود کالا به‌تنهایی موجودی اولیه نمی‌سازد؛ ثبت موجودی فقط از مسیر کنترل‌شده اسناد انجام می‌شود.'**
  String get productStartNote;

  /// No description provided for @homeSetupResumeTitle.
  ///
  /// In fa, this message translates to:
  /// **'تکمیل راه‌اندازی'**
  String get homeSetupResumeTitle;

  /// No description provided for @homeSetupResumeExplanation.
  ///
  /// In fa, this message translates to:
  /// **'چند مرحله هنوز باقی مانده است.'**
  String get homeSetupResumeExplanation;

  /// No description provided for @homeSetupResumeStepPrefix.
  ///
  /// In fa, this message translates to:
  /// **'ادامه'**
  String get homeSetupResumeStepPrefix;

  /// No description provided for @homeFinancialOverviewTitle.
  ///
  /// In fa, this message translates to:
  /// **'نمای مالی'**
  String get homeFinancialOverviewTitle;

  /// No description provided for @homeNeedsAttentionTitle.
  ///
  /// In fa, this message translates to:
  /// **'نیازمند توجه'**
  String get homeNeedsAttentionTitle;

  /// No description provided for @cardCash.
  ///
  /// In fa, this message translates to:
  /// **'موجودی صندوق'**
  String get cardCash;

  /// No description provided for @cardBank.
  ///
  /// In fa, this message translates to:
  /// **'موجودی بانک'**
  String get cardBank;

  /// No description provided for @cardReceivedCheques.
  ///
  /// In fa, this message translates to:
  /// **'چک‌های دریافتی وصول‌نشده'**
  String get cardReceivedCheques;

  /// No description provided for @cardIssuedCheques.
  ///
  /// In fa, this message translates to:
  /// **'چک‌های صادره تسویه‌نشده'**
  String get cardIssuedCheques;

  /// No description provided for @metricNoSourceShort.
  ///
  /// In fa, this message translates to:
  /// **'منبع هنوز تنظیم نشده'**
  String get metricNoSourceShort;

  /// No description provided for @metricNoSourceExplanation.
  ///
  /// In fa, this message translates to:
  /// **'حساب مرتبط با این شاخص هنوز از ماژول مالک آن فراهم نشده است؛ مقدار ساختگی نمایش داده نمی‌شود.'**
  String get metricNoSourceExplanation;

  /// No description provided for @metricMaskedShort.
  ///
  /// In fa, this message translates to:
  /// **'پنهان‌شده'**
  String get metricMaskedShort;

  /// No description provided for @metricStaleLabel.
  ///
  /// In fa, this message translates to:
  /// **'داده قدیمی — آخرین به‌روزرسانی: {time}'**
  String metricStaleLabel(String time);

  /// No description provided for @assistantCardTitle.
  ///
  /// In fa, this message translates to:
  /// **'دستیار فروشگاه'**
  String get assistantCardTitle;

  /// No description provided for @assistantLastCheck.
  ///
  /// In fa, this message translates to:
  /// **'آخرین بررسی: {time}'**
  String assistantLastCheck(String time);

  /// No description provided for @assistantCalmMessage.
  ///
  /// In fa, this message translates to:
  /// **'فعلاً مورد فوری برای پیگیری پیدا نکردم.'**
  String get assistantCalmMessage;

  /// No description provided for @assistantOpenAction.
  ///
  /// In fa, this message translates to:
  /// **'مشاهده'**
  String get assistantOpenAction;

  /// No description provided for @assistantPageTitle.
  ///
  /// In fa, this message translates to:
  /// **'دستیار فروشگاه'**
  String get assistantPageTitle;

  /// No description provided for @assistantFilterAll.
  ///
  /// In fa, this message translates to:
  /// **'همه'**
  String get assistantFilterAll;

  /// No description provided for @assistantFilterStock.
  ///
  /// In fa, this message translates to:
  /// **'موجودی'**
  String get assistantFilterStock;

  /// No description provided for @assistantFilterCheque.
  ///
  /// In fa, this message translates to:
  /// **'چک'**
  String get assistantFilterCheque;

  /// No description provided for @assistantFilterOperations.
  ///
  /// In fa, this message translates to:
  /// **'عملیات'**
  String get assistantFilterOperations;

  /// No description provided for @assistantEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'پیام فعالی وجود ندارد'**
  String get assistantEmptyTitle;

  /// No description provided for @assistantEmptyExplanation.
  ///
  /// In fa, this message translates to:
  /// **'پیام‌ها فقط از داده معتبر ماژول مالک ساخته می‌شوند؛ هیچ پیام ساختگی تولید نمی‌شود.'**
  String get assistantEmptyExplanation;

  /// No description provided for @assistantDisabledTitle.
  ///
  /// In fa, this message translates to:
  /// **'دستیار غیرفعال است'**
  String get assistantDisabledTitle;

  /// No description provided for @assistantDisabledExplanation.
  ///
  /// In fa, this message translates to:
  /// **'فعال‌سازی دستیار از تنظیمات اعلان‌ها و هشدارها انجام می‌شود.'**
  String get assistantDisabledExplanation;

  /// No description provided for @assistantSourceLabel.
  ///
  /// In fa, this message translates to:
  /// **'منبع'**
  String get assistantSourceLabel;

  /// No description provided for @assistantTimeLabel.
  ///
  /// In fa, this message translates to:
  /// **'زمان/بازه'**
  String get assistantTimeLabel;

  /// No description provided for @assistantReasonLabel.
  ///
  /// In fa, this message translates to:
  /// **'دلیل'**
  String get assistantReasonLabel;

  /// No description provided for @assistantValidityLabel.
  ///
  /// In fa, this message translates to:
  /// **'اعتبار'**
  String get assistantValidityLabel;

  /// No description provided for @validityActive.
  ///
  /// In fa, this message translates to:
  /// **'فعال'**
  String get validityActive;

  /// No description provided for @validityResolved.
  ///
  /// In fa, this message translates to:
  /// **'رفع‌شده'**
  String get validityResolved;

  /// No description provided for @validityStale.
  ///
  /// In fa, this message translates to:
  /// **'قدیمی'**
  String get validityStale;

  /// No description provided for @validitySourceUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'منبع در دسترس نیست'**
  String get validitySourceUnavailable;

  /// No description provided for @assistantViewSource.
  ///
  /// In fa, this message translates to:
  /// **'مشاهده منبع'**
  String get assistantViewSource;

  /// No description provided for @navHome.
  ///
  /// In fa, this message translates to:
  /// **'خانه'**
  String get navHome;

  /// No description provided for @navSales.
  ///
  /// In fa, this message translates to:
  /// **'فروش'**
  String get navSales;

  /// No description provided for @navProducts.
  ///
  /// In fa, this message translates to:
  /// **'کالاها'**
  String get navProducts;

  /// No description provided for @navFourthUnset.
  ///
  /// In fa, this message translates to:
  /// **'انتخاب مقصد'**
  String get navFourthUnset;

  /// No description provided for @navMore.
  ///
  /// In fa, this message translates to:
  /// **'بیشتر'**
  String get navMore;

  /// No description provided for @moduleNotAvailableTitle.
  ///
  /// In fa, this message translates to:
  /// **'این بخش در این نسخه در دسترس نیست'**
  String get moduleNotAvailableTitle;

  /// No description provided for @moduleNotAvailableExplanation.
  ///
  /// In fa, this message translates to:
  /// **'این مقصد با ماژول خودش در مرحله بعدی پیاده‌سازی می‌شود؛ هیچ داده یا صفحه ساختگی ارائه نشده است.'**
  String get moduleNotAvailableExplanation;

  /// No description provided for @moreTitle.
  ///
  /// In fa, this message translates to:
  /// **'بیشتر'**
  String get moreTitle;

  /// No description provided for @moreGroupAssistant.
  ///
  /// In fa, this message translates to:
  /// **'دستیار هوشمند'**
  String get moreGroupAssistant;

  /// No description provided for @moreRowAssistant.
  ///
  /// In fa, this message translates to:
  /// **'تحلیل و پیشنهادهای فروشگاه'**
  String get moreRowAssistant;

  /// No description provided for @moreRowAssistantSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'پیام‌های محلی، قانون‌محور و فقط‌خواندنی'**
  String get moreRowAssistantSubtitle;

  /// No description provided for @moreGroupSettings.
  ///
  /// In fa, this message translates to:
  /// **'تنظیمات'**
  String get moreGroupSettings;

  /// No description provided for @moreRowSettings.
  ///
  /// In fa, this message translates to:
  /// **'تنظیمات فروشگاه و برنامه'**
  String get moreRowSettings;

  /// No description provided for @moreRowSettingsSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'گروه‌های کنترل مصوب'**
  String get moreRowSettingsSubtitle;

  /// No description provided for @moreGroupHelp.
  ///
  /// In fa, this message translates to:
  /// **'راهنما و پشتیبانی'**
  String get moreGroupHelp;

  /// No description provided for @moreRowAbout.
  ///
  /// In fa, this message translates to:
  /// **'درباره برنامه'**
  String get moreRowAbout;

  /// No description provided for @moreRowAboutSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'نسخه برنامه و پخش دوباره معرفی'**
  String get moreRowAboutSubtitle;

  /// No description provided for @settingsTitle.
  ///
  /// In fa, this message translates to:
  /// **'تنظیمات'**
  String get settingsTitle;

  /// No description provided for @settingsSearchHint.
  ///
  /// In fa, this message translates to:
  /// **'جست‌وجوی تنظیمات'**
  String get settingsSearchHint;

  /// No description provided for @settingsSearchEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'نتیجه‌ای پیدا نشد'**
  String get settingsSearchEmptyTitle;

  /// No description provided for @settingsSearchEmptyExplanation.
  ///
  /// In fa, this message translates to:
  /// **'جست‌وجو فقط گروه‌ها و کنترل‌های موجود در تنظیمات را می‌پوشاند.'**
  String get settingsSearchEmptyExplanation;

  /// No description provided for @settingsSearchReset.
  ///
  /// In fa, this message translates to:
  /// **'پاک‌کردن جست‌وجو'**
  String get settingsSearchReset;

  /// No description provided for @groupRegional.
  ///
  /// In fa, this message translates to:
  /// **'نمایش و تنظیمات منطقه‌ای'**
  String get groupRegional;

  /// No description provided for @groupRegionalSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'واحد مبلغ، تقویم، ارقام'**
  String get groupRegionalSubtitle;

  /// No description provided for @groupModules.
  ///
  /// In fa, this message translates to:
  /// **'قابلیت‌ها و ماژول‌ها'**
  String get groupModules;

  /// No description provided for @groupModulesSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'مدیریت چک و فروش اقساطی'**
  String get groupModulesSubtitle;

  /// No description provided for @groupNavigation.
  ///
  /// In fa, this message translates to:
  /// **'ناوبری و صفحه خانه'**
  String get groupNavigation;

  /// No description provided for @groupNavigationSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'جایگاه چهارم و شخصی‌سازی خانه'**
  String get groupNavigationSubtitle;

  /// No description provided for @groupAppearance.
  ///
  /// In fa, this message translates to:
  /// **'ظاهر برنامه'**
  String get groupAppearance;

  /// No description provided for @groupAppearanceSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'حالت روشن، تاریک و مطابق سیستم'**
  String get groupAppearanceSubtitle;

  /// No description provided for @groupNotifications.
  ///
  /// In fa, this message translates to:
  /// **'اعلان‌ها و هشدارها'**
  String get groupNotifications;

  /// No description provided for @groupNotificationsSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'دستیار محلی و دسته پیام‌ها'**
  String get groupNotificationsSubtitle;

  /// No description provided for @groupAbout.
  ///
  /// In fa, this message translates to:
  /// **'درباره برنامه و راهنما'**
  String get groupAbout;

  /// No description provided for @groupAboutSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'نسخه و معرفی مجدد'**
  String get groupAboutSubtitle;

  /// No description provided for @regionalPageTitle.
  ///
  /// In fa, this message translates to:
  /// **'نمایش و تنظیمات منطقه‌ای'**
  String get regionalPageTitle;

  /// No description provided for @thousandSeparatorLabel.
  ///
  /// In fa, this message translates to:
  /// **'جداکننده هزارگان'**
  String get thousandSeparatorLabel;

  /// No description provided for @threeZeroHelperLabel.
  ///
  /// In fa, this message translates to:
  /// **'افزودن سریع سه صفر'**
  String get threeZeroHelperLabel;

  /// No description provided for @threeZeroHelperPreview.
  ///
  /// In fa, this message translates to:
  /// **'پیش‌نمایش: {preview}'**
  String threeZeroHelperPreview(String preview);

  /// No description provided for @onOption.
  ///
  /// In fa, this message translates to:
  /// **'روشن'**
  String get onOption;

  /// No description provided for @offOption.
  ///
  /// In fa, this message translates to:
  /// **'خاموش'**
  String get offOption;

  /// No description provided for @modulesPageTitle.
  ///
  /// In fa, this message translates to:
  /// **'قابلیت‌ها و ماژول‌ها'**
  String get modulesPageTitle;

  /// No description provided for @moduleChequesTitle.
  ///
  /// In fa, this message translates to:
  /// **'مدیریت چک'**
  String get moduleChequesTitle;

  /// No description provided for @moduleChequesEffect.
  ///
  /// In fa, this message translates to:
  /// **'با خاموش‌شدن، روش پرداخت چک و مسیرهای ثبت چک جدید از همه مسیرها پنهان می‌شود؛ داده‌های تاریخی حذف نمی‌شوند.'**
  String get moduleChequesEffect;

  /// No description provided for @moduleInstallmentsTitle.
  ///
  /// In fa, this message translates to:
  /// **'فروش اقساطی'**
  String get moduleInstallmentsTitle;

  /// No description provided for @moduleInstallmentsEffect.
  ///
  /// In fa, this message translates to:
  /// **'با خاموش‌شدن، گزینه اقساط و مسیرهای وابسته پنهان می‌شود؛ داده‌های تاریخی حذف نمی‌شوند.'**
  String get moduleInstallmentsEffect;

  /// No description provided for @moduleDisableConfirmTitle.
  ///
  /// In fa, this message translates to:
  /// **'خاموش‌کردن ماژول'**
  String get moduleDisableConfirmTitle;

  /// No description provided for @moduleDisableConfirmBody.
  ///
  /// In fa, this message translates to:
  /// **'مسیرهای ایجاد عملیات جدید این ماژول پنهان می‌شوند و داده تاریخی باقی می‌ماند. ادامه می‌دهید؟'**
  String get moduleDisableConfirmBody;

  /// No description provided for @cancelAction.
  ///
  /// In fa, this message translates to:
  /// **'انصراف'**
  String get cancelAction;

  /// No description provided for @confirmAction.
  ///
  /// In fa, this message translates to:
  /// **'تأیید'**
  String get confirmAction;

  /// No description provided for @navigationPageTitle.
  ///
  /// In fa, this message translates to:
  /// **'ناوبری و صفحه خانه'**
  String get navigationPageTitle;

  /// No description provided for @navSectionBottomNav.
  ///
  /// In fa, this message translates to:
  /// **'ناوبری پایین'**
  String get navSectionBottomNav;

  /// No description provided for @fourthSlotSettingLabel.
  ///
  /// In fa, this message translates to:
  /// **'مقصد جایگاه چهارم'**
  String get fourthSlotSettingLabel;

  /// No description provided for @fourthSlotUnsetValue.
  ///
  /// In fa, this message translates to:
  /// **'تنظیم نشده'**
  String get fourthSlotUnsetValue;

  /// No description provided for @navPreviewLabel.
  ///
  /// In fa, this message translates to:
  /// **'پیش‌نمایش نوار پایین'**
  String get navPreviewLabel;

  /// No description provided for @homeCustomizationSection.
  ///
  /// In fa, this message translates to:
  /// **'شخصی‌سازی خانه'**
  String get homeCustomizationSection;

  /// No description provided for @greetingToggleLabel.
  ///
  /// In fa, this message translates to:
  /// **'نمایش خوشامد با نام خطاب'**
  String get greetingToggleLabel;

  /// No description provided for @shortcutsCatalogLabel.
  ///
  /// In fa, this message translates to:
  /// **'میان‌برهای صفحه خانه'**
  String get shortcutsCatalogLabel;

  /// No description provided for @shortcutNewSale.
  ///
  /// In fa, this message translates to:
  /// **'فروش جدید'**
  String get shortcutNewSale;

  /// No description provided for @shortcutAddProduct.
  ///
  /// In fa, this message translates to:
  /// **'افزودن کالا'**
  String get shortcutAddProduct;

  /// No description provided for @shortcutReceive.
  ///
  /// In fa, this message translates to:
  /// **'دریافت وجه'**
  String get shortcutReceive;

  /// No description provided for @shortcutScan.
  ///
  /// In fa, this message translates to:
  /// **'اسکن'**
  String get shortcutScan;

  /// No description provided for @shortcutUnavailableReason.
  ///
  /// In fa, this message translates to:
  /// **'مسیر عملیات در این نسخه فعال نشده است.'**
  String get shortcutUnavailableReason;

  /// No description provided for @appearancePageTitle.
  ///
  /// In fa, this message translates to:
  /// **'ظاهر برنامه'**
  String get appearancePageTitle;

  /// No description provided for @appearanceModeLight.
  ///
  /// In fa, this message translates to:
  /// **'روشن'**
  String get appearanceModeLight;

  /// No description provided for @appearanceModeDark.
  ///
  /// In fa, this message translates to:
  /// **'تاریک'**
  String get appearanceModeDark;

  /// No description provided for @appearanceModeSystem.
  ///
  /// In fa, this message translates to:
  /// **'مطابق سیستم'**
  String get appearanceModeSystem;

  /// No description provided for @appearancePreviewTitle.
  ///
  /// In fa, this message translates to:
  /// **'پیش‌نمایش پوسته فعلی'**
  String get appearancePreviewTitle;

  /// No description provided for @appearancePreviewCardLabel.
  ///
  /// In fa, this message translates to:
  /// **'نمونه کارت'**
  String get appearancePreviewCardLabel;

  /// No description provided for @appearancePreviewPrimaryLabel.
  ///
  /// In fa, this message translates to:
  /// **'دکمه اصلی'**
  String get appearancePreviewPrimaryLabel;

  /// No description provided for @appearanceApply.
  ///
  /// In fa, this message translates to:
  /// **'اعمال'**
  String get appearanceApply;

  /// No description provided for @assistantSettingsTitle.
  ///
  /// In fa, this message translates to:
  /// **'اعلان‌ها و هشدارها'**
  String get assistantSettingsTitle;

  /// No description provided for @assistantEnableLabel.
  ///
  /// In fa, this message translates to:
  /// **'دستیار محلی'**
  String get assistantEnableLabel;

  /// No description provided for @assistantEnableSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'فعال/غیرفعال‌کردن تحلیل محلی قانون‌محور'**
  String get assistantEnableSubtitle;

  /// No description provided for @assistantCategoriesLabel.
  ///
  /// In fa, this message translates to:
  /// **'دسته پیام‌های پشتیبانی‌شده'**
  String get assistantCategoriesLabel;

  /// No description provided for @categoryLowStock.
  ///
  /// In fa, this message translates to:
  /// **'موجودی کم'**
  String get categoryLowStock;

  /// No description provided for @categoryLowMovement.
  ///
  /// In fa, this message translates to:
  /// **'کالای کم‌گردش یا بدون گردش'**
  String get categoryLowMovement;

  /// No description provided for @categoryDueCheque.
  ///
  /// In fa, this message translates to:
  /// **'چک سررسیدشده'**
  String get categoryDueCheque;

  /// No description provided for @categoryDueChequeRequiresModule.
  ///
  /// In fa, this message translates to:
  /// **'فقط وقتی ماژول چک فعال است نمایش داده می‌شود.'**
  String get categoryDueChequeRequiresModule;

  /// No description provided for @categoryIncompleteOps.
  ///
  /// In fa, this message translates to:
  /// **'یادآوری عملیات ناتمام معتبر'**
  String get categoryIncompleteOps;

  /// No description provided for @notificationsGroupLabel.
  ///
  /// In fa, this message translates to:
  /// **'اعلان سیستم (اندروید)'**
  String get notificationsGroupLabel;

  /// No description provided for @notificationsPrefLabel.
  ///
  /// In fa, this message translates to:
  /// **'ترجیح اعلان اندروید'**
  String get notificationsPrefLabel;

  /// No description provided for @notificationsPermissionLabel.
  ///
  /// In fa, this message translates to:
  /// **'وضعیت مجوز اعلان'**
  String get notificationsPermissionLabel;

  /// No description provided for @notificationsPermissionUnset.
  ///
  /// In fa, this message translates to:
  /// **'در این نسخه تنظیم نشده است'**
  String get notificationsPermissionUnset;

  /// No description provided for @assistantSettingsNote.
  ///
  /// In fa, this message translates to:
  /// **'خاموش‌کردن دستیار، داده یا ماژول اصلی را غیرفعال نمی‌کند؛ پیام‌های دستیار فقط‌خواندنی‌اند.'**
  String get assistantSettingsNote;

  /// No description provided for @aboutPageTitle.
  ///
  /// In fa, this message translates to:
  /// **'درباره برنامه'**
  String get aboutPageTitle;

  /// No description provided for @aboutVersionLabel.
  ///
  /// In fa, this message translates to:
  /// **'نسخه'**
  String get aboutVersionLabel;

  /// No description provided for @aboutReplayIntro.
  ///
  /// In fa, this message translates to:
  /// **'پخش دوباره معرفی'**
  String get aboutReplayIntro;

  /// No description provided for @aboutReservedUsers.
  ///
  /// In fa, this message translates to:
  /// **'کاربران و دسترسی‌ها'**
  String get aboutReservedUsers;

  /// No description provided for @aboutReservedSync.
  ///
  /// In fa, this message translates to:
  /// **'همگام‌سازی با سرور'**
  String get aboutReservedSync;

  /// No description provided for @aboutReservedNote.
  ///
  /// In fa, this message translates to:
  /// **'غیرفعال و رزرو (خارج از دامنه نسخه اول).'**
  String get aboutReservedNote;

  /// No description provided for @moduleDisabledRowSuffix.
  ///
  /// In fa, this message translates to:
  /// **'غیرفعال — {reason}'**
  String moduleDisabledRowSuffix(String reason);

  /// No description provided for @themeLoadErrorFallback.
  ///
  /// In fa, this message translates to:
  /// **'بازگشت به پوسته معتبر پیش‌فرض'**
  String get themeLoadErrorFallback;

  /// No description provided for @saveSuccessGeneric.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره شد'**
  String get saveSuccessGeneric;

  /// No description provided for @settingsSaveFailed.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره انجام نشد؛ مقدار قبلی حفظ شد.'**
  String get settingsSaveFailed;

  /// No description provided for @selectionSheetTitle.
  ///
  /// In fa, this message translates to:
  /// **'انتخاب'**
  String get selectionSheetTitle;

  /// No description provided for @selectedIndicator.
  ///
  /// In fa, this message translates to:
  /// **'انتخاب‌شده'**
  String get selectedIndicator;

  /// No description provided for @productListTitle.
  ///
  /// In fa, this message translates to:
  /// **'کالاها'**
  String get productListTitle;

  /// No description provided for @productListExcelImport.
  ///
  /// In fa, this message translates to:
  /// **'ورود از اکسل'**
  String get productListExcelImport;

  /// No description provided for @productListNewProduct.
  ///
  /// In fa, this message translates to:
  /// **'کالای جدید'**
  String get productListNewProduct;

  /// No description provided for @productListQuickAdd.
  ///
  /// In fa, this message translates to:
  /// **'ثبت سریع کالا'**
  String get productListQuickAdd;

  /// No description provided for @productListSearchHint.
  ///
  /// In fa, this message translates to:
  /// **'جست‌وجو بر اساس نام، کد یا بارکد'**
  String get productListSearchHint;

  /// No description provided for @productListScanAction.
  ///
  /// In fa, this message translates to:
  /// **'اسکن بارکد'**
  String get productListScanAction;

  /// No description provided for @productListScanUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'اسکن با دوربین پس از تأیید ماتریس دستگاهی (D-6) فعال می‌شود؛ جست‌وجوی دستی در دسترس است.'**
  String get productListScanUnavailable;

  /// No description provided for @productListSummaryCount.
  ///
  /// In fa, this message translates to:
  /// **'{count, plural, =0{کالایی نیست} other{{count} کالا}}'**
  String productListSummaryCount(int count);

  /// No description provided for @productListSummaryValue.
  ///
  /// In fa, this message translates to:
  /// **'ارزش موجودی به قیمت خرید'**
  String get productListSummaryValue;

  /// No description provided for @productListStatusAll.
  ///
  /// In fa, this message translates to:
  /// **'همه'**
  String get productListStatusAll;

  /// No description provided for @productListStatusInStock.
  ///
  /// In fa, this message translates to:
  /// **'موجود'**
  String get productListStatusInStock;

  /// No description provided for @productListStatusOut.
  ///
  /// In fa, this message translates to:
  /// **'تمام‌شده'**
  String get productListStatusOut;

  /// No description provided for @productListStatusBelowMin.
  ///
  /// In fa, this message translates to:
  /// **'زیر حداقل'**
  String get productListStatusBelowMin;

  /// No description provided for @productListAllWarehouses.
  ///
  /// In fa, this message translates to:
  /// **'همه انبارها'**
  String get productListAllWarehouses;

  /// No description provided for @productListSortPanelTitle.
  ///
  /// In fa, this message translates to:
  /// **'مرتب‌سازی و فیلتر'**
  String get productListSortPanelTitle;

  /// No description provided for @productListSortName.
  ///
  /// In fa, this message translates to:
  /// **'نام کالا'**
  String get productListSortName;

  /// No description provided for @productListSortStock.
  ///
  /// In fa, this message translates to:
  /// **'موجودی'**
  String get productListSortStock;

  /// No description provided for @productListSortPrice.
  ///
  /// In fa, this message translates to:
  /// **'قیمت'**
  String get productListSortPrice;

  /// No description provided for @productListSortNewest.
  ///
  /// In fa, this message translates to:
  /// **'جدیدترین'**
  String get productListSortNewest;

  /// No description provided for @productListSortBestSelling.
  ///
  /// In fa, this message translates to:
  /// **'پرفروش‌ترین'**
  String get productListSortBestSelling;

  /// No description provided for @productListSortLastSold.
  ///
  /// In fa, this message translates to:
  /// **'آخرین فروش'**
  String get productListSortLastSold;

  /// No description provided for @productListManageCategories.
  ///
  /// In fa, this message translates to:
  /// **'مدیریت دسته‌ها'**
  String get productListManageCategories;

  /// No description provided for @productListManageTags.
  ///
  /// In fa, this message translates to:
  /// **'مدیریت برچسب‌ها'**
  String get productListManageTags;

  /// No description provided for @productListCategoryFilter.
  ///
  /// In fa, this message translates to:
  /// **'دسته و زیرگروه'**
  String get productListCategoryFilter;

  /// No description provided for @productListApplyFilter.
  ///
  /// In fa, this message translates to:
  /// **'اعمال'**
  String get productListApplyFilter;

  /// No description provided for @productListClearFilter.
  ///
  /// In fa, this message translates to:
  /// **'پاک‌کردن'**
  String get productListClearFilter;

  /// No description provided for @productListEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'هنوز کالایی ثبت نشده است'**
  String get productListEmptyTitle;

  /// No description provided for @productListEmptyExplanation.
  ///
  /// In fa, this message translates to:
  /// **'با «کالای جدید» اولین کالا را ثبت کنید یا با «ثبت سریع کالا» در چهار فیلد شروع کنید.'**
  String get productListEmptyExplanation;

  /// No description provided for @productListNoResults.
  ///
  /// In fa, this message translates to:
  /// **'نتیجه‌ای برای این جست‌وجو/فیلتر نیست'**
  String get productListNoResults;

  /// No description provided for @productListClearSearch.
  ///
  /// In fa, this message translates to:
  /// **'پاک‌کردن عبارت جست‌وجو'**
  String get productListClearSearch;

  /// No description provided for @productListArchivedBadge.
  ///
  /// In fa, this message translates to:
  /// **'آرشیو'**
  String get productListArchivedBadge;

  /// No description provided for @productListLowStockLabel.
  ///
  /// In fa, this message translates to:
  /// **'زیر حداقل'**
  String get productListLowStockLabel;

  /// No description provided for @productListOutOfStockLabel.
  ///
  /// In fa, this message translates to:
  /// **'تمام‌شده'**
  String get productListOutOfStockLabel;

  /// No description provided for @productListAddToInvoice.
  ///
  /// In fa, this message translates to:
  /// **'افزودن به فاکتور'**
  String get productListAddToInvoice;

  /// No description provided for @productListInvoiceUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'گردش فروش در این نسخه ارائه نشده است؛ افزودن به فاکتور با ماژول فاکتور فعال می‌شود. داده کالا دست‌نخورده ماند.'**
  String get productListInvoiceUnavailable;

  /// No description provided for @productListViewCompact.
  ///
  /// In fa, this message translates to:
  /// **'فشرده'**
  String get productListViewCompact;

  /// No description provided for @productListViewCard.
  ///
  /// In fa, this message translates to:
  /// **'کارتی'**
  String get productListViewCard;

  /// No description provided for @productListViewGrid.
  ///
  /// In fa, this message translates to:
  /// **'شبکه‌ای'**
  String get productListViewGrid;

  /// No description provided for @productListViewTable.
  ///
  /// In fa, this message translates to:
  /// **'جدولی'**
  String get productListViewTable;

  /// No description provided for @productListSelectionCount.
  ///
  /// In fa, this message translates to:
  /// **'{count} کالا انتخاب شده'**
  String productListSelectionCount(int count);

  /// No description provided for @productListCancelSelection.
  ///
  /// In fa, this message translates to:
  /// **'لغو انتخاب'**
  String get productListCancelSelection;

  /// No description provided for @productListBulkArchive.
  ///
  /// In fa, this message translates to:
  /// **'آرشیو'**
  String get productListBulkArchive;

  /// No description provided for @productListBulkActivate.
  ///
  /// In fa, this message translates to:
  /// **'فعال‌سازی'**
  String get productListBulkActivate;

  /// No description provided for @productListBulkArchiveConfirm.
  ///
  /// In fa, this message translates to:
  /// **'آرشیو {count} کالای انتخابی؟ سوابق حفظ می‌شود و این کالاها در فروش جدید قابل انتخاب نیستند.'**
  String productListBulkArchiveConfirm(int count);

  /// No description provided for @productListNeedsPrice.
  ///
  /// In fa, this message translates to:
  /// **'نیازمند تعیین قیمت'**
  String get productListNeedsPrice;

  /// No description provided for @productLoadFailed.
  ///
  /// In fa, this message translates to:
  /// **'خواندن داده کالا ناموفق بود.'**
  String get productLoadFailed;

  /// No description provided for @productSaveFailed.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره کالا انجام نشد؛ داده‌های واردشده حفظ شدند.'**
  String get productSaveFailed;

  /// No description provided for @productQuickAddTitle.
  ///
  /// In fa, this message translates to:
  /// **'ثبت سریع کالا'**
  String get productQuickAddTitle;

  /// No description provided for @productQuickAddNameLabel.
  ///
  /// In fa, this message translates to:
  /// **'نام کالا'**
  String get productQuickAddNameLabel;

  /// No description provided for @productQuickAddCategoryLabel.
  ///
  /// In fa, this message translates to:
  /// **'دسته‌بندی'**
  String get productQuickAddCategoryLabel;

  /// No description provided for @productQuickAddUnitLabel.
  ///
  /// In fa, this message translates to:
  /// **'واحد پایه'**
  String get productQuickAddUnitLabel;

  /// No description provided for @productQuickAddPriceLabel.
  ///
  /// In fa, this message translates to:
  /// **'قیمت پیش‌فرض فروش'**
  String get productQuickAddPriceLabel;

  /// No description provided for @productQuickAddSave.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره کالا'**
  String get productQuickAddSave;

  /// No description provided for @productQuickAddContinue.
  ///
  /// In fa, this message translates to:
  /// **'تکمیل اطلاعات کالا'**
  String get productQuickAddContinue;

  /// No description provided for @productFormTitleNew.
  ///
  /// In fa, this message translates to:
  /// **'کالای جدید'**
  String get productFormTitleNew;

  /// No description provided for @productFormTitleEdit.
  ///
  /// In fa, this message translates to:
  /// **'ویرایش کالا'**
  String get productFormTitleEdit;

  /// No description provided for @productFormSave.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره کالا'**
  String get productFormSave;

  /// No description provided for @productFormSaveChanges.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره تغییرات'**
  String get productFormSaveChanges;

  /// No description provided for @productFormCodeLabel.
  ///
  /// In fa, this message translates to:
  /// **'کد داخلی کالا'**
  String get productFormCodeLabel;

  /// No description provided for @productFormCodeAuto.
  ///
  /// In fa, this message translates to:
  /// **'تولید خودکار در زمان ذخیره'**
  String get productFormCodeAuto;

  /// No description provided for @productFormArchiveToggle.
  ///
  /// In fa, this message translates to:
  /// **'کالای بایگانی‌شده'**
  String get productFormArchiveToggle;

  /// No description provided for @productFormArchiveConfirm.
  ///
  /// In fa, this message translates to:
  /// **'با آرشیو، این کالا در فروش جدید قابل انتخاب نیست اما سوابق و اسناد قبلی حفظ می‌شوند.'**
  String get productFormArchiveConfirm;

  /// No description provided for @productFormImageSection.
  ///
  /// In fa, this message translates to:
  /// **'تصویر کالا'**
  String get productFormImageSection;

  /// No description provided for @productFormImageAdd.
  ///
  /// In fa, this message translates to:
  /// **'افزودن تصویر'**
  String get productFormImageAdd;

  /// No description provided for @productFormImagePrimary.
  ///
  /// In fa, this message translates to:
  /// **'تصویر اصلی'**
  String get productFormImagePrimary;

  /// No description provided for @productFormNameLabel.
  ///
  /// In fa, this message translates to:
  /// **'نام کالا'**
  String get productFormNameLabel;

  /// No description provided for @productFormCategoryLabel.
  ///
  /// In fa, this message translates to:
  /// **'دسته‌بندی'**
  String get productFormCategoryLabel;

  /// No description provided for @productFormCategoryUncategorized.
  ///
  /// In fa, this message translates to:
  /// **'دسته‌بندی‌نشده'**
  String get productFormCategoryUncategorized;

  /// No description provided for @productFormUnitsSection.
  ///
  /// In fa, this message translates to:
  /// **'واحدها'**
  String get productFormUnitsSection;

  /// No description provided for @productFormBaseUnitLabel.
  ///
  /// In fa, this message translates to:
  /// **'واحد پایه'**
  String get productFormBaseUnitLabel;

  /// No description provided for @productFormAddSubUnit.
  ///
  /// In fa, this message translates to:
  /// **'افزودن واحد فرعی'**
  String get productFormAddSubUnit;

  /// No description provided for @productFormSubUnitLabel.
  ///
  /// In fa, this message translates to:
  /// **'واحد فرعی'**
  String get productFormSubUnitLabel;

  /// No description provided for @productFormConversionLabel.
  ///
  /// In fa, this message translates to:
  /// **'ضریب تبدیل به واحد پایه'**
  String get productFormConversionLabel;

  /// No description provided for @productFormBarcodesSection.
  ///
  /// In fa, this message translates to:
  /// **'بارکدها'**
  String get productFormBarcodesSection;

  /// No description provided for @productFormAddBarcode.
  ///
  /// In fa, this message translates to:
  /// **'افزودن بارکد'**
  String get productFormAddBarcode;

  /// No description provided for @productFormBarcodeProduct.
  ///
  /// In fa, this message translates to:
  /// **'بارکد کالا'**
  String get productFormBarcodeProduct;

  /// No description provided for @productFormBarcodeUnit.
  ///
  /// In fa, this message translates to:
  /// **'بارکد واحد'**
  String get productFormBarcodeUnit;

  /// No description provided for @productFormStockSection.
  ///
  /// In fa, this message translates to:
  /// **'موجودی'**
  String get productFormStockSection;

  /// No description provided for @productFormStockNotRecorded.
  ///
  /// In fa, this message translates to:
  /// **'موجودی هنوز ثبت نشده است'**
  String get productFormStockNotRecorded;

  /// No description provided for @productFormMinStockSection.
  ///
  /// In fa, this message translates to:
  /// **'حداقل موجودی'**
  String get productFormMinStockSection;

  /// No description provided for @productFormAddMinStock.
  ///
  /// In fa, this message translates to:
  /// **'افزودن آستانه برای انبار'**
  String get productFormAddMinStock;

  /// No description provided for @productFormPurchaseRefLabel.
  ///
  /// In fa, this message translates to:
  /// **'قیمت خرید مرجع'**
  String get productFormPurchaseRefLabel;

  /// No description provided for @productFormPurchaseRefHint.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعاتی؛ بهای واقعی موجودی نیست'**
  String get productFormPurchaseRefHint;

  /// No description provided for @productFormSalePriceLabel.
  ///
  /// In fa, this message translates to:
  /// **'قیمت فروش اصلی'**
  String get productFormSalePriceLabel;

  /// No description provided for @productFormPriceDetails.
  ///
  /// In fa, this message translates to:
  /// **'جزئیات قیمت'**
  String get productFormPriceDetails;

  /// No description provided for @productFormPriceLevel.
  ///
  /// In fa, this message translates to:
  /// **'سطح {level}'**
  String productFormPriceLevel(int level);

  /// No description provided for @productFormDefaultLevel.
  ///
  /// In fa, this message translates to:
  /// **'پیش‌فرض'**
  String get productFormDefaultLevel;

  /// No description provided for @productFormMinimumSalePrice.
  ///
  /// In fa, this message translates to:
  /// **'حداقل قیمت فروش'**
  String get productFormMinimumSalePrice;

  /// No description provided for @productFormMethodManual.
  ///
  /// In fa, this message translates to:
  /// **'دستی'**
  String get productFormMethodManual;

  /// No description provided for @productFormMethodPercent.
  ///
  /// In fa, this message translates to:
  /// **'درصد'**
  String get productFormMethodPercent;

  /// No description provided for @productFormMethodFormula.
  ///
  /// In fa, this message translates to:
  /// **'فرمول'**
  String get productFormMethodFormula;

  /// No description provided for @productFormPercentBase.
  ///
  /// In fa, this message translates to:
  /// **'مبنای درصد'**
  String get productFormPercentBase;

  /// No description provided for @productFormPercentBaseWac.
  ///
  /// In fa, this message translates to:
  /// **'میانگین موزون'**
  String get productFormPercentBaseWac;

  /// No description provided for @productFormPercentBaseLastPurchase.
  ///
  /// In fa, this message translates to:
  /// **'آخرین قیمت خرید'**
  String get productFormPercentBaseLastPurchase;

  /// No description provided for @productFormPercentBaseManualCost.
  ///
  /// In fa, this message translates to:
  /// **'بهای دستی'**
  String get productFormPercentBaseManualCost;

  /// No description provided for @productFormPercentValue.
  ///
  /// In fa, this message translates to:
  /// **'درصد سود'**
  String get productFormPercentValue;

  /// No description provided for @productFormFormulaInvalid.
  ///
  /// In fa, this message translates to:
  /// **'فرمول نامعتبر است؛ فقط متغیرها و عملگرهای مجاز قابل استفاده‌اند.'**
  String get productFormFormulaInvalid;

  /// No description provided for @productFormSuggestedPrice.
  ///
  /// In fa, this message translates to:
  /// **'پیشنهاد محاسبه‌شده'**
  String get productFormSuggestedPrice;

  /// No description provided for @productFormRulesSection.
  ///
  /// In fa, this message translates to:
  /// **'قواعد قیمت گروه مشتری و تعداد'**
  String get productFormRulesSection;

  /// No description provided for @productFormAddRule.
  ///
  /// In fa, this message translates to:
  /// **'افزودن قاعده'**
  String get productFormAddRule;

  /// No description provided for @productFormRuleGroup.
  ///
  /// In fa, this message translates to:
  /// **'گروه مشتری'**
  String get productFormRuleGroup;

  /// No description provided for @productFormRuleMinQty.
  ///
  /// In fa, this message translates to:
  /// **'حداقل تعداد (واحد پایه)'**
  String get productFormRuleMinQty;

  /// No description provided for @productFormRuleTargetLevel.
  ///
  /// In fa, this message translates to:
  /// **'سطح قیمت هدف'**
  String get productFormRuleTargetLevel;

  /// No description provided for @productFormRuleCombined.
  ///
  /// In fa, this message translates to:
  /// **'ترکیبی'**
  String get productFormRuleCombined;

  /// No description provided for @productFormRuleGroupOnly.
  ///
  /// In fa, this message translates to:
  /// **'گروه مشتری'**
  String get productFormRuleGroupOnly;

  /// No description provided for @productFormRuleQtyOnly.
  ///
  /// In fa, this message translates to:
  /// **'آستانه تعداد'**
  String get productFormRuleQtyOnly;

  /// No description provided for @productFormNoGroups.
  ///
  /// In fa, this message translates to:
  /// **'گروهی تعریف نشده است؛ مدیریت گروه مشتریان با ماژول اشخاص ارائه می‌شود.'**
  String get productFormNoGroups;

  /// No description provided for @productFormTemporarySection.
  ///
  /// In fa, this message translates to:
  /// **'قیمت موقت'**
  String get productFormTemporarySection;

  /// No description provided for @productFormStartTemporary.
  ///
  /// In fa, this message translates to:
  /// **'شروع قیمت موقت'**
  String get productFormStartTemporary;

  /// No description provided for @productFormTemporaryLevel.
  ///
  /// In fa, this message translates to:
  /// **'سطح'**
  String get productFormTemporaryLevel;

  /// No description provided for @productFormTemporaryDefault.
  ///
  /// In fa, this message translates to:
  /// **'تغییر سطح پیش‌فرض'**
  String get productFormTemporaryDefault;

  /// No description provided for @productFormTemporaryFixed.
  ///
  /// In fa, this message translates to:
  /// **'مبلغ ثابت'**
  String get productFormTemporaryFixed;

  /// No description provided for @productFormTemporaryFormula.
  ///
  /// In fa, this message translates to:
  /// **'فرمولی/درصدی'**
  String get productFormTemporaryFormula;

  /// No description provided for @productFormTemporaryStart.
  ///
  /// In fa, this message translates to:
  /// **'تاریخ شروع'**
  String get productFormTemporaryStart;

  /// No description provided for @productFormTemporaryEnd.
  ///
  /// In fa, this message translates to:
  /// **'تاریخ پایان'**
  String get productFormTemporaryEnd;

  /// No description provided for @productFormTemporaryReason.
  ///
  /// In fa, this message translates to:
  /// **'دلیل'**
  String get productFormTemporaryReason;

  /// No description provided for @productFormEndTemporary.
  ///
  /// In fa, this message translates to:
  /// **'پایان دادن به قیمت موقت'**
  String get productFormEndTemporary;

  /// No description provided for @productFormTemporaryActiveNotice.
  ///
  /// In fa, this message translates to:
  /// **'یک قیمت موقت فعال روی این سطح است؛ با پایان دوره، تنظیمات قبلی از snapshot بازگردانده می‌شود.'**
  String get productFormTemporaryActiveNotice;

  /// No description provided for @productFormMoreSection.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعات تکمیلی'**
  String get productFormMoreSection;

  /// No description provided for @productFormTagsLabel.
  ///
  /// In fa, this message translates to:
  /// **'برچسب‌ها'**
  String get productFormTagsLabel;

  /// No description provided for @productFormAttributesLabel.
  ///
  /// In fa, this message translates to:
  /// **'ویژگی‌ها'**
  String get productFormAttributesLabel;

  /// No description provided for @productFormVariantsLabel.
  ///
  /// In fa, this message translates to:
  /// **'تنوع‌ها'**
  String get productFormVariantsLabel;

  /// No description provided for @productFormVariantsEnable.
  ///
  /// In fa, this message translates to:
  /// **'فعال‌سازی قابلیت تنوع'**
  String get productFormVariantsEnable;

  /// No description provided for @productFormAddVariantAxis.
  ///
  /// In fa, this message translates to:
  /// **'افزودن ویژگی تنوع'**
  String get productFormAddVariantAxis;

  /// No description provided for @productFormAddCombination.
  ///
  /// In fa, this message translates to:
  /// **'افزودن ترکیب قابل فروش'**
  String get productFormAddCombination;

  /// No description provided for @productFormVariantSharedPrice.
  ///
  /// In fa, this message translates to:
  /// **'قیمت مشترک'**
  String get productFormVariantSharedPrice;

  /// No description provided for @productFormVariantIndependentPrice.
  ///
  /// In fa, this message translates to:
  /// **'قیمت مستقل'**
  String get productFormVariantIndependentPrice;

  /// No description provided for @productFormUnsavedChangesTitle.
  ///
  /// In fa, this message translates to:
  /// **'خروج از فرم؟'**
  String get productFormUnsavedChangesTitle;

  /// No description provided for @productFormUnsavedChangesBody.
  ///
  /// In fa, this message translates to:
  /// **'تغییرات ذخیره‌نشده از بین می‌رود.'**
  String get productFormUnsavedChangesBody;

  /// No description provided for @productFormLeave.
  ///
  /// In fa, this message translates to:
  /// **'خروج بدون ذخیره'**
  String get productFormLeave;

  /// No description provided for @productFormStay.
  ///
  /// In fa, this message translates to:
  /// **'ادامه ویرایش'**
  String get productFormStay;

  /// No description provided for @productFormRequiredField.
  ///
  /// In fa, this message translates to:
  /// **'این فیلد الزامی است'**
  String get productFormRequiredField;

  /// No description provided for @productFormDuplicateCode.
  ///
  /// In fa, this message translates to:
  /// **'این کد قبلاً برای کالای دیگری ثبت شده است'**
  String get productFormDuplicateCode;

  /// No description provided for @productFormDuplicateBarcode.
  ///
  /// In fa, this message translates to:
  /// **'این بارکد قبلاً به کالای دیگری اختصاص یافته است'**
  String get productFormDuplicateBarcode;

  /// No description provided for @productCategoryMovePreviewTitle.
  ///
  /// In fa, this message translates to:
  /// **'پیش‌نمایش انتقال دسته'**
  String get productCategoryMovePreviewTitle;

  /// No description provided for @productCategoryMoveCompatible.
  ///
  /// In fa, this message translates to:
  /// **'مقادیر سازگار حفظ می‌شوند'**
  String get productCategoryMoveCompatible;

  /// No description provided for @productCategoryMoveIncompatible.
  ///
  /// In fa, this message translates to:
  /// **'مقادیر ناسازگار — تعیین تکلیف لازم است'**
  String get productCategoryMoveIncompatible;

  /// No description provided for @productCategoryMoveMap.
  ///
  /// In fa, this message translates to:
  /// **'نگاشت به ویژگی مقصد'**
  String get productCategoryMoveMap;

  /// No description provided for @productCategoryMoveKeepLegacy.
  ///
  /// In fa, this message translates to:
  /// **'نگهداری به‌عنوان مقدار قدیمی'**
  String get productCategoryMoveKeepLegacy;

  /// No description provided for @productCategoryMoveRemove.
  ///
  /// In fa, this message translates to:
  /// **'حذف از مشخصات فعال'**
  String get productCategoryMoveRemove;

  /// No description provided for @productCategoryMoveApply.
  ///
  /// In fa, this message translates to:
  /// **'اعمال انتقال'**
  String get productCategoryMoveApply;

  /// No description provided for @productDetailsTitle.
  ///
  /// In fa, this message translates to:
  /// **'جزئیات کالا'**
  String get productDetailsTitle;

  /// No description provided for @productDetailsEdit.
  ///
  /// In fa, this message translates to:
  /// **'ویرایش'**
  String get productDetailsEdit;

  /// No description provided for @productDetailsOverview.
  ///
  /// In fa, this message translates to:
  /// **'نمای کلی'**
  String get productDetailsOverview;

  /// No description provided for @productDetailsInventory.
  ///
  /// In fa, this message translates to:
  /// **'موجودی'**
  String get productDetailsInventory;

  /// No description provided for @productDetailsPrices.
  ///
  /// In fa, this message translates to:
  /// **'قیمت‌ها'**
  String get productDetailsPrices;

  /// No description provided for @productDetailsUnitsBarcodes.
  ///
  /// In fa, this message translates to:
  /// **'واحدها و بارکدها'**
  String get productDetailsUnitsBarcodes;

  /// No description provided for @productDetailsVariants.
  ///
  /// In fa, this message translates to:
  /// **'تنوع‌ها'**
  String get productDetailsVariants;

  /// No description provided for @productDetailsMovements.
  ///
  /// In fa, this message translates to:
  /// **'گردش موجودی'**
  String get productDetailsMovements;

  /// No description provided for @productDetailsDocuments.
  ///
  /// In fa, this message translates to:
  /// **'اسناد و سوابق'**
  String get productDetailsDocuments;

  /// No description provided for @productDetailsArchiveAction.
  ///
  /// In fa, this message translates to:
  /// **'آرشیو'**
  String get productDetailsArchiveAction;

  /// No description provided for @productDetailsReactivateAction.
  ///
  /// In fa, this message translates to:
  /// **'فعال‌سازی مجدد'**
  String get productDetailsReactivateAction;

  /// No description provided for @productDetailsCopyCode.
  ///
  /// In fa, this message translates to:
  /// **'کپی کد'**
  String get productDetailsCopyCode;

  /// No description provided for @productDetailsCopied.
  ///
  /// In fa, this message translates to:
  /// **'کپی شد'**
  String get productDetailsCopied;

  /// No description provided for @productDetailsReceiveStock.
  ///
  /// In fa, this message translates to:
  /// **'ورود موجودی'**
  String get productDetailsReceiveStock;

  /// No description provided for @productDetailsTransfer.
  ///
  /// In fa, this message translates to:
  /// **'انتقال بین انبارها'**
  String get productDetailsTransfer;

  /// No description provided for @productDetailsStocktake.
  ///
  /// In fa, this message translates to:
  /// **'انبارگردانی'**
  String get productDetailsStocktake;

  /// No description provided for @productDetailsMovementsLink.
  ///
  /// In fa, this message translates to:
  /// **'گردش‌ها'**
  String get productDetailsMovementsLink;

  /// No description provided for @productDetailsPurchaseRefNote.
  ///
  /// In fa, this message translates to:
  /// **'قیمت خرید مرجع — اطلاعاتی؛ نه بهای واقعی موجودی'**
  String get productDetailsPurchaseRefNote;

  /// No description provided for @productDetailsMinSalePriceNote.
  ///
  /// In fa, this message translates to:
  /// **'حداقل قیمت فروش'**
  String get productDetailsMinSalePriceNote;

  /// No description provided for @productDetailsNoMovements.
  ///
  /// In fa, this message translates to:
  /// **'گردشی ثبت نشده است'**
  String get productDetailsNoMovements;

  /// No description provided for @productDetailsNoDocuments.
  ///
  /// In fa, this message translates to:
  /// **'سند مرتبطی وجود ندارد'**
  String get productDetailsNoDocuments;

  /// No description provided for @productDetailsNoHistory.
  ///
  /// In fa, this message translates to:
  /// **'تغییری ثبت نشده است'**
  String get productDetailsNoHistory;

  /// No description provided for @productDetailsDocumentsGroup.
  ///
  /// In fa, this message translates to:
  /// **'اسناد عملیاتی مرتبط'**
  String get productDetailsDocumentsGroup;

  /// No description provided for @productDetailsHistoryGroup.
  ///
  /// In fa, this message translates to:
  /// **'تاریخچه تغییر ویژگی‌های کالا'**
  String get productDetailsHistoryGroup;

  /// No description provided for @productDetailsVariantActive.
  ///
  /// In fa, this message translates to:
  /// **'فعال'**
  String get productDetailsVariantActive;

  /// No description provided for @productDetailsVariantInactive.
  ///
  /// In fa, this message translates to:
  /// **'غیرفعال'**
  String get productDetailsVariantInactive;

  /// No description provided for @categoryPageTitle.
  ///
  /// In fa, this message translates to:
  /// **'مدیریت دسته‌ها'**
  String get categoryPageTitle;

  /// No description provided for @categoryAddGroup.
  ///
  /// In fa, this message translates to:
  /// **'افزودن دسته'**
  String get categoryAddGroup;

  /// No description provided for @categoryAddSubgroup.
  ///
  /// In fa, this message translates to:
  /// **'افزودن زیرگروه'**
  String get categoryAddSubgroup;

  /// No description provided for @categoryRename.
  ///
  /// In fa, this message translates to:
  /// **'تغییر نام'**
  String get categoryRename;

  /// No description provided for @categoryMove.
  ///
  /// In fa, this message translates to:
  /// **'جابه‌جایی'**
  String get categoryMove;

  /// No description provided for @categoryDeactivate.
  ///
  /// In fa, this message translates to:
  /// **'غیرفعال‌سازی'**
  String get categoryDeactivate;

  /// No description provided for @categoryProtected.
  ///
  /// In fa, this message translates to:
  /// **'دسته پیش‌فرض — قابل حذف یا جابه‌جایی نیست'**
  String get categoryProtected;

  /// No description provided for @categoryHasDependencies.
  ///
  /// In fa, this message translates to:
  /// **'این دسته کالا یا زیرگروه دارد و حذف آن مجاز نیست'**
  String get categoryHasDependencies;

  /// No description provided for @tagPageTitle.
  ///
  /// In fa, this message translates to:
  /// **'مدیریت برچسب‌ها'**
  String get tagPageTitle;

  /// No description provided for @tagAdd.
  ///
  /// In fa, this message translates to:
  /// **'برچسب جدید'**
  String get tagAdd;

  /// No description provided for @tagDeactivate.
  ///
  /// In fa, this message translates to:
  /// **'غیرفعال‌سازی'**
  String get tagDeactivate;

  /// No description provided for @tagInactiveNote.
  ///
  /// In fa, this message translates to:
  /// **'برچسب غیرفعال برای کالاهای جدید قابل انتخاب نیست؛ ارتباط‌های قبلی حفظ می‌شود.'**
  String get tagInactiveNote;

  /// No description provided for @attributePageTitle.
  ///
  /// In fa, this message translates to:
  /// **'ویژگی‌های دسته'**
  String get attributePageTitle;

  /// No description provided for @attributeInherited.
  ///
  /// In fa, this message translates to:
  /// **'ارث‌رسیده'**
  String get attributeInherited;

  /// No description provided for @attributeOwn.
  ///
  /// In fa, this message translates to:
  /// **'مخصوص این دسته'**
  String get attributeOwn;

  /// No description provided for @attributeAdd.
  ///
  /// In fa, this message translates to:
  /// **'افزودن ویژگی'**
  String get attributeAdd;

  /// No description provided for @attributeTypeText.
  ///
  /// In fa, this message translates to:
  /// **'متن'**
  String get attributeTypeText;

  /// No description provided for @attributeTypeNumber.
  ///
  /// In fa, this message translates to:
  /// **'عدد'**
  String get attributeTypeNumber;

  /// No description provided for @attributeTypeSelect.
  ///
  /// In fa, this message translates to:
  /// **'انتخابی'**
  String get attributeTypeSelect;

  /// No description provided for @attributeTypeDate.
  ///
  /// In fa, this message translates to:
  /// **'تاریخ'**
  String get attributeTypeDate;

  /// No description provided for @attributeRequired.
  ///
  /// In fa, this message translates to:
  /// **'اجباری'**
  String get attributeRequired;

  /// No description provided for @attributeOptional.
  ///
  /// In fa, this message translates to:
  /// **'اختیاری'**
  String get attributeOptional;

  /// No description provided for @attributeOptionsLabel.
  ///
  /// In fa, this message translates to:
  /// **'گزینه‌ها'**
  String get attributeOptionsLabel;

  /// No description provided for @attributeHideInherited.
  ///
  /// In fa, this message translates to:
  /// **'عدم نمایش در این زیرگروه'**
  String get attributeHideInherited;

  /// No description provided for @attributeShowInherited.
  ///
  /// In fa, this message translates to:
  /// **'نمایش در این زیرگروه'**
  String get attributeShowInherited;

  /// No description provided for @productDeletedPriceState.
  ///
  /// In fa, this message translates to:
  /// **'قیمت معتبر ثبت نشده است'**
  String get productDeletedPriceState;

  /// No description provided for @productCategoryMoveChangedNotice.
  ///
  /// In fa, this message translates to:
  /// **'با تغییر دسته، ویژگی‌های ناسازگار باید تعیین تکلیف شوند؛ هیچ داده‌ای بی‌صدا حذف نمی‌شود.'**
  String get productCategoryMoveChangedNotice;

  /// No description provided for @stateEmptyCategories.
  ///
  /// In fa, this message translates to:
  /// **'دسته‌ای ثبت نشده است'**
  String get stateEmptyCategories;

  /// No description provided for @stateEmptyTags.
  ///
  /// In fa, this message translates to:
  /// **'برچسبی ثبت نشده است'**
  String get stateEmptyTags;

  /// No description provided for @stateEmptyAttributes.
  ///
  /// In fa, this message translates to:
  /// **'برای این دسته ویژگی‌ای تعریف نشده است'**
  String get stateEmptyAttributes;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
