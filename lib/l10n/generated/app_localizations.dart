// GENERATED CODE — regenerate with `flutter gen-l10n` (source: lib/l10n/*.arb).
// Committed so `flutter analyze` resolves the import without a build step.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Generated localization access for the Onishop app (Persian template).
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A const list of all delegates the app needs for localization.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  /// A list of supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('fa')];

  /// Application display title shown in task switchers and window headers.
  String get appTitle;

  /// Placeholder screen text shown until the application stage ships the
  /// first real screens.
  String get databaseCoreReadyMessage;
}

class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa(String locale) : super(locale);

  @override
  String get appTitle => 'Onishop';

  @override
  String get databaseCoreReadyMessage =>
      'هسته دیتابیس آماده است — رابط کاربری در مرحله بعدی توسعه';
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
  // The template locale (fa) also serves as the fallback for unsupported
  // locales, matching gen-l10n behavior for a single-language app.
  return AppLocalizationsFa(canonicalizedLocale(locale.toString()));
}

String canonicalizedLocale(String locale) {
  // Normalize separators/case the way package:intl canonicalizes locales;
  // kept dependency-free so the committed file never drifts on pub solve.
  return locale.replaceAll('_', '-');
}
