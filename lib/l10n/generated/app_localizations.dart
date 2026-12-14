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
